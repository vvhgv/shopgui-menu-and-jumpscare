"""Murkhide for Blender: reads the muscle list out of MurkhideSculptor.luau and meshes it finely."""
import os, re
import numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = open(os.path.join(HERE, "..", "MurkhideSculptor.luau"), encoding="utf8").read()
V = lambda x, y, z: np.array([x, y, z], float)
S = 1.28
H = lambda x, y, z: V(0, 7.45, -2.35) + V(x, y, z) * S

# ---- skeleton, same numbers as the game
BONES = [("Root", None, V(0, 5.2, 1.8)), ("Spine", "Root", V(0, 6, 1)), ("Chest", "Spine", V(0, 6.9, 0)),
         ("Neck", "Chest", V(0, 7.5, -1.2)), ("Head", "Neck", V(0, 7.45, -2.4)), ("Jaw", "Head", V(0, 7, -2.8)),
         ("Tail1", "Root", V(0, 5.3, 2.1)), ("Tail2", "Tail1", V(0, 4.7, 3.6)), ("Tail3", "Tail2", V(0, 3.7, 5.1)),
         ("Tail4", "Tail3", V(0, 3, 6.7))]
for n, x in (("R", 1), ("L", -1)):
    for b, p, r in (("Shoulder", "Chest", V(1.5*x, 7.3, -.7)), ("Elbow", "Shoulder"+n, V(2.3*x, 4.9, .4)),
                    ("Hand", "Elbow"+n, V(2.45*x, 2.4, -1.1)), ("Fingers", "Hand"+n, V(2.5*x, 1.6, -1.75)),
                    ("Hip", "Root", V(.8*x, 5.2, 1.7)), ("Knee", "Hip"+n, V(1.25*x, 3.3, .3)),
                    ("Hock", "Knee"+n, V(1.3*x, 1.65, 2.2)), ("Foot", "Hock"+n, V(1.35*x, .45, 1.1))):
        BONES.append((b+n, p, r))
IDX = {b[0]: i for i, b in enumerate(BONES)}
REST = {b[0]: b[2] for b in BONES}

# ---- muscles: the Luau cone()/ball() block is almost Python already
PRIMS = []
def cone(bone, a, ra, b, rb, k=.2, sub=False): PRIMS.append((bone, a, ra, b, rb, k, sub))
def ball(bone, a, r, k=.2, sub=False): cone(bone, a, r, a, r, k, sub)
block = SRC[SRC.index("-- torso\n"):SRC.index("local function smooth")]
py, ind = [], 0
for ln in block.splitlines():
    ln = ln.split("--")[0].strip()
    if not ln: continue
    if ln == "end": ind -= 1; continue
    m = re.match(r"for (\w+) = (-?\d+), (\d+) do", ln)
    if m: py.append(" "*ind + f"for {m[1]} in range({m[2]},{int(m[3])+1}):"); ind += 1; continue
    py.append(" "*ind + ln.replace("local ", "").replace("true", "True"))
exec("\n".join(py))

LAT = np.random.default_rng(5).uniform(-.5, .5, (32, 32, 32)).astype(np.float32)
def noise(x, y, z): return map_coordinates(LAT, [x, y, z], order=1, mode="grid-wrap") * 1.2
def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

def pdist(p, x, y, z):
    _, a, ra, b, rb, _, _ = p
    d = b-a; l2 = d@d
    dx, dy, dz = x-a[0], y-a[1], z-a[2]
    h = np.clip((dx*d[0]+dy*d[1]+dz*d[2])/l2, 0, 1) if l2 > 1e-9 else 0
    return np.sqrt((dx-d[0]*h)**2+(dy-d[1]*h)**2+(dz-d[2]*h)**2) - ra - (rb-ra)*h

def field(sx, y, z, detail=True):
    x = np.abs(sx); d = np.full(np.broadcast(sx, y, z).shape, 1e3, np.float32)
    for p in PRIMS:
        e = pdist(p, x, y, z); k = p[5]
        if p[6]:
            h = np.maximum(k-np.abs(d+e), 0); d = np.maximum(d, -e)+h*h/(4*k)
        else:
            h = np.maximum(k-np.abs(d-e), 0); d = np.minimum(d, e)-h*h/(4*k)
    if detail:
        m = (smooth(.4, .75, x)*(1-smooth(1.15, 1.4, x))*smooth(5.6, 6, y)*(1-smooth(7, 7.45, y))
             * (1-smooth(.8, 1.15, z))*smooth(-1.1, -.7, z))
        d = d-.065*m*np.sin((z*.89-(y-6.7)*.2+x*.25)*17)
        w = noise(sx*1.3, y*1.3, z*1.3); d = d-.05*w
        r = np.abs(noise(sx*3.1+w, y*2.2, z*3.1+7)); d = d+.035*np.maximum(0, .16-r)/.16
        d = d-.016*noise(sx*9, y*9, z*9)
    return d

def skin(cell=.05):
    lo, hi = V(-3.3, -.15, -5.7), V(3.3, 9, 8.6)
    ax = [np.arange(lo[i], hi[i], cell, dtype=np.float32) for i in range(3)]
    vol = np.empty([len(a) for a in ax], np.float32)
    for i in range(0, len(ax[0]), 12):
        X, Y, Z = np.meshgrid(ax[0][i:i+12], ax[1], ax[2], indexing="ij")
        vol[i:i+12] = field(X, Y, Z)
    v, f, n, _ = marching_cubes(vol, 0)
    v = v*cell+lo
    return v, f[:, ::-1], n

def weights(v):
    W = np.zeros((len(v), len(BONES)))
    best = np.full((len(v), len(BONES)), 9.)
    for p in PRIMS:
        if p[6]: continue
        names = [(p[0], 1)]
        if p[0][-1] == "R": names = [(p[0], 1), (p[0][:-1]+"L", -1)]
        for nm, s in names:
            j = IDX[nm]; best[:, j] = np.minimum(best[:, j], pdist(p, v[:, 0]*s, v[:, 1], v[:, 2]))
    W = np.exp(-(best-best.min(1, keepdims=True))/.07); W[W < .02] = 0
    return W/W.sum(1, keepdims=True)

def pigment(v, n):
    x, y, z = v.T; ny = n[:, 1]
    n1, n2, n3 = noise(x*.8+3, y*.8, z*.8), noise(x*2.6, y*2.6+9, z*2.6), noise(x*7, y*7, z*7+4)
    c = np.tile([.44, .41, .33], (len(v), 1))
    mix = lambda c, t, a: c+(np.array(t)-c)*a[:, None]
    c = mix(c, [.82, .69, .57], smooth(-.1, .9, -ny*.8+n1*.5+.15))
    c = mix(c, [.2, .21, .18], smooth(.1, .8, ny*.95+n2*.35+n1*.3)*.75)
    c *= (1-.17*smooth(.12, .35, n2+n3*.35))[:, None]
    c = mix(c, [.5, .2, .16], smooth(.2, .45, noise(x*1.7+20, y*1.7, z*1.7))*.5)
    c *= (1-(1-smooth(.3, 2.8, y))*.6)[:, None]
    a, b = H(0, -.62, -.55), H(0, -.98, -1.95); ab = b-a
    h = np.clip((v-a)@ab/(ab@ab), 0, 1); q = v-a-ab*h[:, None]; L = np.linalg.norm(q, axis=1)
    f = smooth(.1, .5, -(q*n).sum(1)/np.maximum(L, 1e-3))*(1-smooth(.5, .72, L))*((z < -2.6) & (y > 5))
    c = mix(c, [.42, .06, .06], f)
    return np.clip(c*(.92+.3*n3)[:, None], 0, 1)**1.6

class Parts:
    def __init__(s): s.v, s.f, s.c, s.w, s.m, s.n = [], [], [], [], [], 0
    def add(s, v, f, c, w, mat):
        s.v.append(v); s.f.append(np.asarray(f)+s.n); s.c.append(c); s.w.append(w); s.m.append(np.full(len(f), mat)); s.n += len(v)
    def rigid(s, v, f, c, bone, mat):
        w = np.zeros((len(v), len(BONES))); w[:, IDX[bone]] = 1; s.add(np.array(v), f, np.array(c), w, mat)

def grid_faces(r, c): # rings r, columns c (wrapping)
    f = []
    for i in range(r-1):
        for s in range(c):
            a, b = i*c+s, i*c+(s+1) % c; f += [(a, b, b+c), (a, b+c, a+c)]
    return f

def spike(P, bone, a, ctrl, tip, r, pal, rings=8, sides=8, ridged=False, mat=1):
    u = (tip-a)/np.linalg.norm(tip-a); up = V(1, 0, 0) if abs(u[1]) > .9 else V(0, 1, 0)
    vs, cs = [], []
    for i in range(rings+1):
        t = i/rings; p = a*(1-t)**2+ctrl*2*t*(1-t)+tip*t*t
        tan = (ctrl-a)*(1-t)+(tip-ctrl)*t; tan /= np.linalg.norm(tan)
        sx = np.cross(tan, up); sx /= np.linalg.norm(sx); sy = np.cross(sx, tan)
        rr = r*(1-t)**.75*(1+(.09*np.sin(i*2.1)*(1-t) if ridged else 0))
        c = pal[0]+(pal[1]-pal[0])*t/.45 if t < .45 else pal[1]+(pal[2]-pal[1])*(t-.45)/.55
        for s in range(sides):
            g = s/sides*2*np.pi; vs.append(p+(sx*np.cos(g)+sy*np.sin(g))*max(rr, .002)); cs.append(c**1.6)
    P.rigid(vs, grid_faces(rings+1, sides), cs, bone, mat)

def drop(x, y, z):
    for _ in range(60):
        d = float(field(np.float64(x), np.float64(y), np.float64(z), False))
        if d < .01: break
        y -= d*.8
    return V(x, y, z)

def build():
    P = Parts(); v, f, n = skin()
    # marching-cubes normals may point either way; the pigment wants outward ones
    if (n*(v-V(0, 6, 1))).sum() < 0: n = -n
    P.add(v, f, pigment(v, n), weights(v), 0)
    rng = np.random.default_rng(41); J = lambda a: rng.uniform(-a, a); U = rng.uniform
    TOOTH = (V(.3, .17, .1), V(.62, .52, .34), V(.82, .76, .6)); HORN = (V(.1, .08, .065), V(.2, .165, .125), V(.5, .43, .32))
    CLAW = (V(.07, .055, .045), V(.13, .1, .08), V(.4, .33, .24))
    for side in (-1, 1):
        M = lambda q: q*V(side, 1, 1); nm = "R" if side > 0 else "L"
        sp = lambda b, a, c, t, r, pal, **k: spike(P, b, M(a), M(c), M(t), r, pal, **k)
        for i in range(10):
            t = i/9; a = H(.41-.24*t, -.45-.15*t, -.88-1.2*t); L = {7: .5, 4: .34, 9: .24}.get(i, U(.13, .25))*S
            sp("Head", a, a+V(.05+J(.03), -L*.6, -.05+J(.03)), a+V(-.02+J(.04), -L, .06+J(.05)), .05+L*.09, TOOTH)
        for i in range(9):
            t = .36+.64*i/8; a = H(.52-.28*t, -.25-1.08*t, -.4-1.35*t)+V(-.02, .09, -.06); L = {7: .46, 4: .3}.get(i, U(.13, .23))*S
            sp("Jaw", a, a+V(.06+J(.03), L*.55, -L*.38), a+V(.01+J(.04), L*.95, -L*.25+J(.04)), .05+L*.09, TOOTH)
        sp("Jaw", H(.09, -1.34, -1.98), H(.1, -1.24, -2.08), H(.1, -1.12, -2.06), .055, TOOTH)
        sp("Head", H(.07, -.6, -2.15), H(.08, -.72, -2.2), H(.07, -.84, -2.15), .055, TOOTH)
        k = dict(rings=40, sides=16, ridged=True)
        sp("Head", H(.42, .38, -.25), H(1.35, 1.25, .15), H(.85, 1.1+.12*side, 1.5), .25, HORN, **k)
        sp("Head", H(.55, .12, -.05), H(1.25, .1, .25), H(1.15, -.2, 1), .15, HORN, **k)
        sp("Head", H(.45, .42, -.8), H(.62, .68, -.75), H(.66, .78, -.45), .09, HORN, **k)
        for i in (-1, 0, 1):
            o = i*i; a = V(2.5+i*.43, .68, -2.68+.12*o)
            sp("Fingers"+nm, a, a+V(0, -.35, -.24), a+V(0, -.65, .12), .095, CLAW)
            q = V(1.35+i*.41, .19, .03+.15*o); sp("Foot"+nm, q, q+V(i*.04, .1, -.28), q+V(i*.06, -.17, -.5), .11, CLAW)
        sp("Hand"+nm, V(1.9, 1.06, -1.87), V(1.87, .75, -2.12), V(1.88, .45, -1.9), .085, CLAW)
        for i in range(4):
            p = drop(.75+i*.24, 9, -.2-i*.18); L = .4-i*.05+J(.08)
            sp("Chest" if i < 3 else "Shoulder"+nm, p-V(0, .06, 0), p+V(.05, L*.6, .05), p+V(.14, L, .3), .1, HORN)
    for i in range(28):
        z = -2+i*.34
        b = next(b for lim, b in ((-1.1, "Neck"), (.7, "Chest"), (1.5, "Spine"), (2.3, "Root"), (3.6, "Tail1"), (5.1, "Tail2"), (6.7, "Tail3"), (99, "Tail4")) if z < lim)
        p = drop(0, 9.5, z); L = (.28+.75*np.exp(-((z-.1)/1.25)**2))*(1-.55*smooth(3, 7.2, z))*U(.75, 1.15)
        if p[1] > 1: spike(P, b, p-V(0, .08, 0), p+V(J(.05), L*.65, L*.15), p+V(J(.1), L*.9, L*.75), .06+L*.1, HORN, rings=14, ridged=True)
    for c0, r0, g0 in ((V(.445, .135, -1.11), .118, V(.62, .02, -.8)), (V(.645, .18, -.71), .078, V(.9, .12, -.45))):
        for side in (-1, 1):
            m = V(side, 1, 1); c = H(*(c0*m)); r = r0*S; fw = g0*m/np.linalg.norm(g0)
            ri = np.cross(fw, V(0, 1, 0)); ri /= np.linalg.norm(ri); up = np.cross(ri, fw); vs, cs = [], []
            for i in range(41):
                th = (i/40)**1.3*2
                for s in range(64):
                    g = s/64*2*np.pi; u, w = np.cos(g)*np.sin(th), np.sin(g)*np.sin(th)
                    vs.append(c+(fw*np.cos(th)+ri*u+up*w)*r*(1+.1*max(0, 1-th/.7)))
                    if abs(u)/.13+(w/.62)**2 < 1: col = V(.004, .002, .001)
                    elif th < .82: col = (V(.95, .72, .25)+(V(.45, .2, .04)-V(.95, .72, .25))*(th/.82)**1.4)*(.8+.3*np.sin(s*2.7)*np.sin(s*1.1))
                    else: col = V(.1, .02, .015)
                    cs.append(np.clip(col, 0, 1))
            P.rigid(vs, grid_faces(41, 64), cs, "Head", 2)
    W = (V(.8, .8, .75),)*3
    for x, z, L in ((.2, -1.95, .75), (-.16, -2.05, .5), (-.27, -1.6, .6), (.3, -1.45, .35)):
        a = H(x, -.62, z); spike(P, "Head", a, a-V(0, L*.5, 0), a-V(.01, L, -.01), .022, W, mat=3)
    for x, L in ((.14, .7), (-.1, .4)):
        a = H(x, -1.45, -1.9); spike(P, "Jaw", a, a-V(0, L*.5, 0), a-V(0, L, 0), .024, W, mat=3)
    return dict(v=np.concatenate(P.v), f=np.concatenate(P.f), c=np.concatenate(P.c), w=np.concatenate(P.w), m=np.concatenate(P.m))

def rot(r):
    (a, b, c), (d, e, f) = np.cos(r), np.sin(r)
    return (np.array([[1, 0, 0], [0, a, -d], [0, d, a]]) @ np.array([[b, 0, e], [0, 1, 0], [-e, 0, b]])
            @ np.array([[c, -f, 0], [f, c, 0], [0, 0, 1]]))

def pose(M, turn, shift={}):
    """Linear-blend skinning, with the game's Sculptor.Pose conventions. Returns studs."""
    spot, A = {}, np.zeros((len(BONES), 3, 4))
    for i, (n, p, r) in enumerate(BONES):
        step = r-(REST[p] if p else 0)+np.array(shift.get(n, (0, 0, 0)))
        R = rot(turn.get(n, (0, 0, 0))); T = step
        if p: Rp, Tp = spot[p]; T = Rp@step+Tp; R = Rp@R
        spot[n] = (R, T); A[i, :, :3] = R; A[i, :, 3] = T-R@r
    B = np.einsum("vb,bij->vij", M["w"], A)
    return np.einsum("vij,vj->vi", B[:, :, :3], M["v"])+B[:, :, 3]

def load(cache):
    if not os.path.exists(cache): np.savez(cache, **build())
    return dict(np.load(cache))
