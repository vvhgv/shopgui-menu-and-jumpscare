"""The film's sets, camera moves and creature acting. Run: python3 scene.py SHOT OUTDIR [--frames a:b:step] [--w 960] [--spp 16]"""
import argparse, math, os, sys
import bpy, numpy as np
from mathutils import Euler, Matrix, Vector
from scipy.interpolate import PchipInterpolator
import monster
HERE = os.path.dirname(os.path.abspath(__file__)); FPS = 24
DUR = dict(hall=15, cellar=15, night=16, behind=11.5, fallen=12)
ss = lambda a, b, t: float(monster.smooth(a, b, t))
rad = math.radians

def curve(*keys):
    k = np.array(keys, float); f = PchipInterpolator(k[:, 0], k[:, 1:])
    return lambda t: f(min(max(t, k[0, 0]), k[-1, 0]))
def wob(t, s, f=1.): # smooth handheld noise
    return sum(math.sin(t*f*w+s*p)*a for w, p, a in ((1.3, 1.7, .5), (2.9, 4.1, .3), (5.3, 2.3, .15), (11, 3.1, .05)))

# ------------------------------------------------------------ materials
def mat(name, col=(.5, .5, .5), rough=.6, grime=None, scale=3., bump=.0, wet=0, metal=0, emit=None, bscale=40, stretch=(1, 1, 1)):
    m = bpy.data.materials.new(name); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]; b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    geo = N.new("ShaderNodeNewGeometry"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = stretch
    L.new(geo.outputs["Position"], mp.inputs[0])
    if grime:
        n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = 3.5; n.inputs["Roughness"].default_value = .7
        r = N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .36; r.color_ramp.elements[1].position = .64
        r.color_ramp.elements[0].color = (*grime, 1); r.color_ramp.elements[1].color = (*col, 1)
        L.new(mp.outputs[0], n.inputs["Vector"]); L.new(n.outputs[0], r.inputs[0]); L.new(r.outputs[0], b.inputs["Base Color"])
        if wet:
            q = N.new("ShaderNodeValToRGB"); q.color_ramp.elements[0].position = .44; q.color_ramp.elements[1].position = .52
            q.color_ramp.elements[0].color = (.05,)*3+(1,); q.color_ramp.elements[1].color = (rough,)*3+(1,)
            L.new(n.outputs[0], q.inputs[0]); L.new(q.outputs[0], b.inputs["Roughness"])
    if bump:
        n2 = N.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = bscale; n2.inputs["Detail"].default_value = 1.5
        bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = .02
        L.new(mp.outputs[0], n2.inputs["Vector"]); L.new(n2.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
    if emit: b.inputs["Emission Color"].default_value = (*emit[:3], 1); b.inputs["Emission Strength"].default_value = emit[3]
    return m

def link(me, name, m=None):
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    return o
def box(x0, x1, y0, y1, z0, z1, m, bevel=0.):
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    me = bpy.data.meshes.new("box"); me.from_pydata(v, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    o = link(me, "box", m)
    if bevel: b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = 2
    return o
def rod(a, b, r, m, sides=14):
    a, b = Vector(a), Vector(b); d = b-a; q = d.to_track_quat("Z", "Y"); v = []
    for end in (a, b):
        for i in range(sides):
            g = i/sides*2*math.pi; v.append(end+q @ Vector((math.cos(g)*r, math.sin(g)*r, 0)))
    f = [(i, (i+1) % sides, (i+1) % sides+sides, i+sides) for i in range(sides)]+[tuple(range(sides))[::-1], tuple(range(sides, 2*sides))]
    me = bpy.data.meshes.new("rod"); me.from_pydata(v, [], f); o = link(me, "rod", m)
    for p in me.polygons: p.use_smooth = len(p.vertices) == 4
    return o
def sphere(r, m, loc=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=40, ring_count=24, location=loc); o = bpy.context.object
    bpy.ops.object.shade_smooth(); o.data.materials.append(m); return o
def decal(img, corners, rough=.3):
    me = bpy.data.meshes.new("decal"); me.from_pydata(corners, [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new(); [setattr(uv.data[i], "uv", c) for i, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))]
    m = bpy.data.materials.new("decal"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]
    t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(HERE, "assets", img))
    L.new(t.outputs[0], b.inputs["Base Color"]); L.new(t.outputs[1], b.inputs["Alpha"]); b.inputs["Roughness"].default_value = rough
    return link(me, "decal", m)

# ------------------------------------------------------------ sets
def hall():
    wall = mat("paper", (.33, .30, .22), .8, (.10, .085, .06), 1.6, .25); wood = mat("wood", (.13, .065, .035), .42, (.045, .022, .013), 5, .3, bscale=12, stretch=(6, .5, 6))
    trim = mat("trim", (.16, .10, .065), .5, (.06, .035, .025), 4, .2); dark = mat("void", (.002,)*3, 1); brass = mat("brass", (.5, .33, .12), .3, metal=1)
    ceil = mat("ceil", (.32, .31, .28), .9, (.10, .085, .06), 1.2, .2)
    for i in range(14): box(-1+i/7+.004, -1+(i+1)/7-.004, -1, 12, -.05, 0, wood, .004)
    box(-1, 1, -1, 12, -.1, -.03, dark); box(-1, 1, -1, 12, 2.7, 2.8, ceil)
    for s in (-1, 1):
        box(s, s*1.1, -1, 12, 0, 2.7, wall); box(s*.985, s, -1, 12, 0, .95, trim); box(s*.965, s, -1, 12, .95, 1.01, trim, .01); box(s*.965, s, -1, 12, 0, .14, trim, .01)
    def door(s, y):
        box(s*.94, s, y-.52, y+.52, 0, 2.17, trim, .012); box(s*.925, s*.95, y-.43, y+.43, 0, 2.08, wood, .01)
        for z0, z1 in ((.2, .9), (1.05, 1.95)): box(s*.905, s*.93, y-.3, y+.3, z0, z1, trim, .02)
        sphere(.035, brass, (s*.88, y+.34, 1.02))
    for s, y in ((-1, 2.6), (1, 4.6), (-1, 7.2), (1, 9.4)): door(s, y)
    face = mat("canvas", (.11, .08, .055), .35, (.012, .009, .007), 5)
    for s, y, w, tilt in ((1, 2.2, .3, 0), (-1, 4.7, .27, .14), (1, 7.1, .32, -.05), (-1, 9.5, .25, 0)):
        for o in (box(s*.955, s, -w, w, -.38, .38, brass, .01), box(s*.945, s*.96, -w+.06, w-.06, -.32, .32, face)):
            o.rotation_euler = (tilt, 0, 0); o.location = (0, y, 1.62)
    # end wall with a door that is not quite shut
    box(-1, -.45, 12, 12.1, 0, 2.7, wall); box(.45, 1, 12, 12.1, 0, 2.7, wall); box(-.45, .45, 12, 12.1, 2.1, 2.7, wall)
    for x in (-.5, .44): box(x, x+.06, 11.96, 12.05, 0, 2.15, trim)
    box(-.5, .5, 11.96, 12.05, 2.1, 2.17, trim); box(-1.5, 1.5, 16, 16.1, -.1, 3, dark)
    d = [box(0, .87, -.04, 0, .01, 2.09, wood, .008), box(.12, .75, -.055, -.03, .2, .9, trim, .015), box(.12, .75, -.055, -.03, 1.05, 1.95, trim, .015), sphere(.035, brass, (0, 0, 0))]
    for o in d[:3]: o.location = (-.435, 12.0, 0)
    d[3].data.transform(Matrix.Translation((.8, -.09, 1.02)))
    d[3].location = (-.435, 12.0, 0)
    rod((0, 6, 2.7), (0, 6, 2.28), .006, dark); glass = mat("bulb", (1, .8, .5), .3, emit=(1, .55, .2, 30)); bulb = sphere(.04, glass, (0, 6, 2.24))
    l = bpy.data.lights.new("bulb", "POINT"); l.color = (1, .6, .28); l.shadow_soft_size = .05; lo = bpy.data.objects.new("bulb", l); lo.location = (0, 6, 2.16); bpy.context.scene.collection.objects.link(lo)
    ball = sphere(.11, mat("ball", (.45, .02, .015), .25)); band = mat("band", (.7, .65, .5), .3); ball.data.materials.append(band)
    for p in ball.data.polygons: p.material_index = int(abs(p.center.z) < .022)
    return dict(door=d, lamp=l, glass=glass, ball=ball)

def cellar():
    conc = mat("conc", (.24, .225, .20), .85, (.07, .06, .05), .9, .5, bscale=14); flo = mat("floor", (.13, .12, .105), .55, (.03, .027, .024), .8, .15, wet=1, bscale=25)
    rust = mat("rust", (.20, .085, .04), .6, (.05, .025, .018), 6, .4, metal=.4); wood = mat("crate", (.17, .11, .065), .8, (.05, .03, .02), 4, .4)
    cloth = mat("sheet", (.30, .28, .24), .9, (.12, .08, .06), 2, .3)
    box(-5, 5, -1, 14, -.1, 0, flo); box(-5, 5, -1, 14, 3.7, 3.8, conc); box(-5.1, -5, -1, 14, 0, 3.7, conc); box(5, 5.1, -1, 14, 0, 3.7, conc)
    box(-5, 5, 14, 14.1, 0, 3.7, conc); box(-5, 5, -1.1, -1, 0, 3.7, conc)
    for x in (-2.6, 2.6):
        for y in (3, 7.2, 11.2): box(x-.24, x+.24, y-.24, y+.24, 0, 3.7, conc, .03)
    for y in (3, 7.2, 11.2): box(-5, 5, y-.16, y+.16, 3.4, 3.7, conc, .03)
    for x, z, r in ((-4.5, 3.2, .09), (-4.2, 3.3, .05), (4.4, 3.15, .11), (1.1, 3.3, .05)):
        rod((x, -1, z), (x, 14, z), r, rust)
        for y in range(1, 14, 3): rod((x, y, z), (x, y+.09, z), r*1.35, rust)
    rod((4.4, 9.5, 3.15), (4.4, 9.5, 0), .11, rust)
    g = np.random.default_rng(3)
    for x, y, s in ((-4.2, 8.6, .8), (-4.3, 9.6, .6), (-4.2, 8.8, .5), (4.1, 12.6, .9), (3.1, 12.9, .7), (-3.9, 12.8, .9), (4.3, 1.2, .7)):
        z = .8 if s == .5 else 0; o = box(-s/2, s/2, -s/2, s/2, z, z+s, wood, .01); o.location = (x, y, 0); o.rotation_euler = (0, 0, g.uniform(-.4, .4))
    for i in range(5): # hanging chains
        x, y, n = g.uniform(-3.5, 3.5), g.uniform(8.5, 12.5), int(g.integers(9, 18))
        for k in range(n):
            bpy.ops.mesh.primitive_torus_add(major_radius=.045, minor_radius=.011, major_segments=14, minor_segments=6, location=(x, y, 3.66-k*.075), rotation=(rad(90), 0, rad(90*(k % 2))))
            bpy.context.object.data.materials.append(rust); bpy.ops.object.shade_smooth()
    for i in range(70): # rubble
        s = g.uniform(.015, .06); o = box(-s, s, -s*.7, s*.7, 0, s, conc); o.location = (g.uniform(-4.8, 4.8), g.uniform(0, 13.8), 0); o.rotation_euler = (0, 0, g.uniform(0, 6))
    # a chair facing the wall with the writing
    for dx in (-.2, .2):
        for dy in (-.2, .2): rod((-3.6+dx, 6.0+dy, 0), (-3.6+dx, 6.0+dy, 1.0 if dx > 0 else .46), .02, wood)
    box(-3.82, -3.38, 5.78, 6.22, .44, .48, wood, .008); box(-3.415, -3.385, 5.8, 6.2, .68, .98, wood, .008)
    decal("writing.png", [(-4.99, 2.9, .75), (-4.99, 6.9, .75), (-4.99, 6.9, 3.0), (-4.99, 2.9, 3.0)], .95)
    decal("claws.png", [(4.99, 6.6, .7), (4.99, 3.6, .7), (4.99, 3.6, 2.5), (4.99, 6.6, 2.5)], .9)
    slime = mat("slime", (.05, .012, .01), .04); drops = [sphere(.016, slime, (0, 0, -5)) for _ in range(5)]
    for d in drops: d.scale = (.8, .8, 1.7)
    return dict(drops=drops)

# ------------------------------------------------------------ creature
SC = .29
class Creature:
    def __init__(s, cache):
        s.M = monster.load(cache); v, f = s.M["v"], s.M["f"]
        me = s.me = bpy.data.meshes.new("murk"); me.from_pydata([tuple(p) for p in v], [], f.tolist())
        a = me.attributes.new("pig", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[s.M["c"], np.ones(len(v))].astype("f").ravel())
        a = me.attributes.new("rest", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", v.astype("f").ravel())
        s.o = link(me, "murk")
        for i, (ro, sub) in enumerate(((.38, .12), (.3, 0), (.04, 0), (.05, 0))): me.materials.append(s.mat(i, ro, sub))
        me.polygons.foreach_set("material_index", s.M["m"].astype("i")); me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    def mat(s, i, ro, sub):
        m = bpy.data.materials.new(f"murk{i}"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]
        at = N.new("ShaderNodeAttribute"); at.attribute_name = "pig"; L.new(at.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = ro
        if i == 0:
            r = N.new("ShaderNodeAttribute"); r.attribute_name = "rest"; vo = N.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = 19
            no = N.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 5; no.inputs["Detail"].default_value = 2
            mr = N.new("ShaderNodeMapRange"); mr.inputs[2].default_value = .25; L.new(vo.outputs[0], mr.inputs[0])
            ad = N.new("ShaderNodeMath"); L.new(mr.outputs[0], ad.inputs[0]); L.new(no.outputs[0], ad.inputs[1])
            bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .4; bp.inputs["Distance"].default_value = .02
            L.new(r.outputs[1], vo.inputs["Vector"]); L.new(r.outputs[1], no.inputs["Vector"]); L.new(ad.outputs[0], bp.inputs["Height"]); L.new(bp.outputs[0], b.inputs["Normal"])
        if i == 2: s.eye = b; L.new(at.outputs[0], b.inputs["Emission Color"])
        if i == 3: b.inputs["Transmission Weight"].default_value = .8
        return m
    def set(s, turn, shift, place, ground=True):
        p = monster.pose(s.M, turn, shift)
        if ground: p[:, 1] -= p[:, 1].min()
        p = np.c_[p[:, 0], -p[:, 2], p[:, 1]]*SC
        s.me.vertices.foreach_set("co", p.astype("f").ravel()); s.me.update(); s.o.matrix_world = place; s.o.hide_render = False
def add(T, **k):
    for n, r in k.items(): T[n] = tuple(np.array(T.get(n, (0, 0, 0)), float)+r)
    return T
def idle(t):
    b = math.sin(t*1.9)
    T = dict(Chest=(.03*b, 0, 0), Neck=(-.05-.02*b, 0, 0), Jaw=(.45+.05*b, 0, 0)) # jaw mostly shut
    for i in range(1, 5): T[f"Tail{i}"] = (.04, .22*math.sin(t*1.1-i*.8), 0)
    for n, s in (("R", 1), ("L", -1)):
        T["Shoulder"+n] = (.05*b, 0, .06*s); T["Fingers"+n] = (.15*math.sin(t*2.3+s), 0, 0)
    return T
def walk(t, hz=.85, amp=1.):
    T = idle(t); ph = t*hz*2*math.pi
    for n, o, s in (("R", 0, 1), ("L", math.pi, -1)):
        c, l = math.sin(ph+o), max(0, math.cos(ph+o))
        add(T, **{"Hip"+n: (.42*c*amp, 0, 0), "Knee"+n: (-.55*l*amp, 0, 0), "Hock"+n: (.5*l*amp, 0, 0), "Foot"+n: (-.42*c*amp-.1*l, 0, 0),
                  "Shoulder"+n: (-.3*c*amp, 0, 0), "Elbow"+n: (.18*c+.1, 0, 0)})
    return add(T, Root=(0, .07*math.sin(ph), .05*math.sin(ph)), Head=(.05*math.sin(ph*2), -.07*math.sin(ph), 0))
def at(x, y, z=0, yaw=0): return Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z")  # yaw 0 faces +Y

# ------------------------------------------------------------ shots: camera (x y z, yaw pitch roll in degrees) and action
def gait(t, hz, a): return a*abs(math.sin(t*hz*math.pi)), a*.7*math.sin(t*hz*math.pi)
CAM = dict(
    hall=curve((0, .1, .2, 1.55, 0, -4, 0), (3, .05, 2.4, 1.55, 3, -3, 1), (4.6, 0, 3.5, 1.55, 24, 0, 0), (5.6, 0, 3.7, 1.55, 20, 0, 0), (6.3, 0, 3.8, 1.55, -3, -5, 0),
               (9.4, 0, 4.3, 1.5, 0, -13, 0), (10.6, 0, 4.4, 1.45, 0, -26, 0), (11.6, 0, 4.5, 1.5, 0, -3, 0), (15, 0, 8.6, 1.55, 0, -1, 0)),
    cellar=curve((0, 0, .4, 1.6, 8, -12, 0), (2.5, .1, 2.2, 1.55, -10, -3, 0), (4.2, .6, 3.6, 1.55, -50, 0, 0), (5.4, 1.5, 4.7, 1.5, -88, 0, 2), (7.6, 2.0, 5, 1.5, -86, 3, 0),
                 (9, .6, 5, 1.55, 20, -4, 0), (10.2, -.4, 5, 1.55, 84, 1, 0), (13, -1.2, 4.9, 1.55, 90, 5, 0), (15, -1.1, 4.9, 1.55, 88, 4, 0)),
    night=curve((0, -1.1, 4.9, 1.55, 88, 2, 0), (1.5, -.8, 4.9, 1.55, 70, 0, 0), (4, 0, 4.9, 1.55, 2, 0, 0), (5.6, 0, 4.9, 1.55, -38, 0, 0), (6.6, 0, 4.9, 1.55, -40, 0, 0), (7.5, 0, 4.9, 1.55, 2, 1, 0),
                (11.4, 0, 4.7, 1.55, 1, 1, 0), (12, 0, 4.6, 1.55, 0, 0, 0), (12.8, 0, 4.4, 1.55, 48, 0, 3), (13.8, 0, 4.4, 1.55, -45, 2, -4), (14.8, 0, 4.4, 1.55, 10, 3, 2), (16, 0, 4.4, 1.55, -12, 2, 0)),
    behind=curve((0, 0, 5, 1.52, 0, -3, 0), (1.4, 0, 5, 1.52, 14, -3, 0), (2.6, 0, 5, 1.52, -10, -2, 0), (3.6, 0, 5, 1.52, 0, -4, 0), (4.8, 0, 5, 1.5, 0, -48, 0), (6.2, 0, 5, 1.5, 0, -50, 0),
                 (7.2, 0, 5, 1.52, 18, -12, 0), (9, 0, 5, 1.52, 174, 0, 0), (9.6, 0, 5, 1.5, 180, 0, 0), (10.1, 0, 5.05, 1.5, 180, 1, 0), (11.5, 0, 5.3, 1.45, 181, 4, 12)),
    fallen=curve((0, 0, 3.5, .13, 0, 13, 72), (12, 0, 3.5, .13, 0, 13, 72)))
LUNGE = 10.0
def camera(shot, t):
    x, y, z, yaw, pitch, roll = CAM[shot](t)
    if shot == "fallen": # jolted by each step
        q = sum(math.exp(-(t-s)*9)*math.sin((t-s)*60) for s in STEPS if t >= s); z += .004*q; roll += .5*q; 
    else:
        h = {"hall": 1.0, "cellar": 1.0, "night": .9, "behind": .8}[shot]
        v = np.linalg.norm(CAM[shot](t+.1)[:2]-CAM[shot](t-.1)[:2])*5; u, w = gait(t, 1.9, .03*min(v, 1))
        z += u; x += w; yaw += 1.6*h*wob(t, 1); pitch += 1.3*h*wob(t, 2); roll += 1.5*h*wob(t, 3)
        if shot == "night" and t > 11.9 or shot == "behind" and t > 9.3: yaw += 1.2*wob(t, 5, 4); pitch += 1.2*wob(t, 6, 4)
        if shot == "behind" and t > LUNGE: k = 5*ss(LUNGE, LUNGE+.15, t); yaw += k*wob(t, 7, 9); pitch += k*wob(t, 8, 9); roll += k*wob(t, 9, 7)
    return (x, y, z), (rad(90+pitch), rad(roll), rad(yaw))
STEPS = [1.0, 2.15, 3.3, 4.45, 5.5]

def act(shot, t, s, C):
    """Props, lights and creature for time t. Returns flashlight strength."""
    if shot == "hall":
        a = rad(13+62*ss(11.6, 14.6, t)); [setattr(o, "rotation_euler", (0, 0, a)) for o in s["door"]]
        fl = 1 if t < 4.4 else (.15+.85*(math.sin(t*43)+math.sin(t*71) > -.3)) if t < 6.2 else 0
        s["lamp"].energy = 16*fl; s["glass"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 30*fl
        d = 4.9*(1-(1-min(max((t-6.9)/3.4, 0), 1))**1.8); s["ball"].location = (.1-.15*d/5, 11.7-d-.45, .11); s["ball"].rotation_euler = (d/.11, .5, .2)
        C.o.hide_render = True
        if t > 11.4: # something tall is standing behind the door as it opens
            C.eye.inputs["Emission Strength"].default_value = .5
            T = add(idle(t), Head=(-.15, 0, .3*ss(13.4, 14.4, t)), Neck=(-.35, 0, 0), Chest=(-.2, 0, 0)); C.set(T, {}, at(0, 14.3, 0, math.pi))
        return 1
    for i, d in enumerate(s["drops"]): d.location = (0, 0, -5)
    C.o.hide_render = True; C.eye.inputs["Emission Strength"].default_value = .15
    if shot == "cellar": return 1 if t < 13.9 else (1 if math.sin(t*50) > .2 else .1) if t < 14.5 else 0
    if shot == "night":
        if 5.2 < t < 11.95:
            C.eye.inputs["Emission Strength"].default_value = 9
            T = idle(t); add(T, Head=(.05, 0, .55*ss(8.9, 9.25, t)), Neck=(-.1, 0, 0), Jaw=(-.45*ss(10.4, 11.3, t), 0, 0)); C.set(T, {}, at(.25, 11.6, 0, math.pi))
            if t > 11.3: C.set(add(walk(t, 3, 1.3), Chest=(-.35, 0, 0), Neck=(.3, 0, 0), Jaw=(-.45, 0, 0)), {}, at(.25, 11.6-7*(t-11.3), 0, math.pi))
        return .75*(1-.72*ss(11.35, 11.85, t)*(t < 11.95))
    if shot == "behind":
        for i, t0 in enumerate((3.1, 4.9, 5.7)):
            z = 2.4-4.9*(t-t0)**2
            if t > t0 and z > 0: s["drops"][i].location = (.06-.05*i, 5.62+.04*i, z)
        k = ss(LUNGE, LUNGE+.2, t); j = ss(LUNGE-.35, LUNGE+.05, t)
        T = idle(t); add(T, Head=(0, 0, .35*ss(9.1, 9.7, t)*(1-k)), Jaw=(-.5*j-.3*k, 0, 0), Neck=(.15*k, 0, 0)); add(T, Head=(.5*k, 0, 0))
        for n, q in (("R", 1), ("L", -1)): add(T, **{"Shoulder"+n: (.7*k+.2, 0, .35*q*k), "Elbow"+n: (.5*k, 0, 0), "Fingers"+n: (.5*k, 0, 0)})
        sh = .02*wob(t, 4, 14)*k
        # bat-like: feet on the ceiling, head hanging level with the lens
        if t > 6.5: C.set(T, {}, Matrix.Translation((sh, 2.45+.62*k, 3.7+sh-.12*k)) @ Matrix.Rotation(math.pi, 4, "Y"), True)
        return (1 if t > .25 else .3)*(1-.72*ss(7.6, 8.8, t))*(1-.62*k) # the camcorder stops down
    if shot == "fallen":
        w = min(t, 5.5); y = 10.8-.78*w; stop = ss(5.2, 5.8, t); down = ss(6.3, 8.6, t)
        T = walk(t, .44, 1-stop); add(T, Root=(-.5*down, 0, 0), Chest=(-.45*down, 0, 0), Neck=(-.35*down, 0, 0), Head=(.95*down, 0, .9*ss(8.9, 9.6, t)), Jaw=(-.5*ss(9.9, 10.9, t), 0, 0))
        for n in "RL": add(T, **{"Hip"+n: (.1*down+.75*down, 0, 0), "Knee"+n: (-.85*down, 0, 0), "Hock"+n: (.6*down, 0, 0), "Shoulder"+n: (1.0*down, 0, 0), "Elbow"+n: (.3*down, 0, 0)})
        C.eye.inputs["Emission Strength"].default_value = .3
        C.set(T, {}, at(.15, y, 0, math.pi)); fl = math.sin(t*37)+math.sin(t*23.7)
        return 1 if t < 9 else (1 if fl > -.4 else .25)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("shot"); ap.add_argument("out"); ap.add_argument("--frames"); ap.add_argument("--w", type=int, default=640); ap.add_argument("--spp", type=int, default=6)
    ap.add_argument("--threads", type=int, default=0); ap.add_argument("--cache", default="/tmp/murk.npz"); a = ap.parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    if "cycles" not in bpy.context.preferences.addons: bpy.ops.preferences.addon_enable(module="cycles")
    sc.render.engine = "CYCLES"; cy = sc.cycles; cy.samples = a.spp; cy.use_denoising = True; cy.denoiser = "OPENIMAGEDENOISE"; cy.use_adaptive_sampling = False; cy.denoising_prefilter = "FAST"; cy.denoising_quality = "FAST"
    cy.max_bounces = 2; cy.diffuse_bounces = 1; cy.glossy_bounces = 2; cy.transmission_bounces = 2; cy.caustics_reflective = cy.caustics_refractive = False; cy.sample_clamp_indirect = 2
    sc.render.use_persistent_data = True; sc.render.resolution_x, sc.render.resolution_y = a.w, a.w*9//16; sc.render.resolution_percentage = 100
    sc.render.fps = FPS; sc.render.use_motion_blur = True; sc.render.motion_blur_shutter = .5; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
    sc.render.image_settings.file_format = "JPEG"; sc.render.image_settings.quality = 95
    if a.threads: sc.render.threads_mode = "FIXED"; sc.render.threads = a.threads
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1)
    s = hall() if a.shot == "hall" else cellar(); C = Creature(a.cache)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 24; cam.data.clip_start = .02
    fl = bpy.data.lights.new("torch", "SPOT"); fo = bpy.data.objects.new("torch", fl); sc.collection.objects.link(fo); fl.shadow_soft_size = .025; fl.color = (1, .9, .74); fl.spot_size = rad(60); fl.spot_blend = .75
    fill = bpy.data.lights.new("spill", "SPOT"); fo2 = bpy.data.objects.new("spill", fill); sc.collection.objects.link(fo2); fill.spot_size = rad(125); fill.spot_blend = 1; fill.color = (.85, .9, 1); fill.shadow_soft_size = .1
    if a.shot == "night": fl.spot_size = rad(78)
    n = int(DUR[a.shot]*FPS)
    for f in range(-1, n+1): # bake camera so the render has true motion blur
        t = f/FPS; p, e = camera(a.shot, t); cam.location = p; cam.rotation_euler = e; cam.keyframe_insert("location", frame=f); cam.keyframe_insert("rotation_euler", frame=f)
        if a.shot == "fallen": lp, le = (.32, 3.3, .07), (rad(95), 0, rad(3))
        else: _, le = camera(a.shot, t-.09); off = Euler(e).to_matrix() @ Vector((.16, -.14, -.02)); lp = Vector(p)+off; le = (le[0]-rad(1), le[1], le[2]+rad(2))
        for o in (fo, fo2): o.location = lp; o.rotation_euler = le; o.keyframe_insert("location", frame=f); o.keyframe_insert("rotation_euler", frame=f)
    fr = range(n)[slice(*[int(x) if x else None for x in a.frames.split(":")])] if a.frames else range(n)
    os.makedirs(a.out, exist_ok=True)
    E = dict(hall=420, cellar=900, night=1300, behind=800, fallen=900)[a.shot]
    for f in fr:
        path = os.path.join(a.out, f"{a.shot}_{f:04d}.jpg")
        if os.path.exists(path): continue
        sc.frame_set(f); k = act(a.shot, f/FPS, s, C); fl.energy = E*k; fill.energy = E*.11*k
        if k == 0: continue # black: nothing to render
        sc.render.filepath = path; bpy.ops.render.render(write_still=True)
main()
