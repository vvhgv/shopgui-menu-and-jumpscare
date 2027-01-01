// A boy dancing to Murkhide Phonk. Every frame is a pure function of time: window.renderAt(t).
import * as THREE from "three";
import { Reflector } from "three/addons/objects/Reflector.js";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { ShaderPass } from "three/addons/postprocessing/ShaderPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import T from "timing.json";

const W = 720, H = 1280, BEAT = T.bar / 4, FORM = T.form, V = (x, y, z) => new THREE.Vector3(x, y, z);
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), mix = (a, b, k) => a + (b - a) * k;
const smooth = x => { x = clamp(x); return x * x * (3 - 2 * x); };
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;

const renderer = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
renderer.setSize(W, H); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
document.body.style.margin = 0; document.body.append(renderer.domElement);
const scene = new THREE.Scene(); scene.background = new THREE.Color(0x050208); scene.fog = new THREE.FogExp2(0x0b0309, .075);
const camera = new THREE.PerspectiveCamera(40, W / H, .1, 80);

// ---------------------------------------------------------------- the boy
const std = (color, o = {}) => new THREE.MeshStandardMaterial({ color, roughness: .75, ...o });
const M = {
  skin: std(0xc98a66, { roughness: .7 }), hair: std(0x1d1a2a, { roughness: .5 }), hoodie: std(0x42404e), dark: std(0x2c2a35),
  pants: std(0x2f3245), sole: std(0xb8b4bc, { roughness: .6 }), shoe: std(0xa3101c, { roughness: .45 }), mask: std(0x15131b),
  white: std(0xf4f0f0, { roughness: .3, emissive: 0x888080, emissiveIntensity: .25 }), glow: new THREE.MeshStandardMaterial({ color: 0x200004, emissive: 0xff0616, emissiveIntensity: 2.6 }),
};
function mesh(geo, mat, parent, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
  const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.rotation.set(rx, ry, rz); m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}
const box = (x, y, z, r) => new RoundedBoxGeometry(x, y, z, 4, r), ball = (r, a = 24) => new THREE.SphereGeometry(r, a, 18);
const group = (p, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g; };
const lathe = pts => new THREE.LatheGeometry(new THREE.SplineCurve(pts.map(p => new THREE.Vector2(...p))).getPoints(36).map(p => p.set(Math.max(0, p.x), p.y)), 28);

const boy = group(scene), hips = group(boy), chest = group(hips, 0, .1, 0), neck = group(chest, 0, .47, .01), head = group(neck, 0, .06, 0);
mesh(box(.34, .2, .23, .09), M.pants, hips);
{ // hoodie
  const body = mesh(lathe([[.0, -.03], [.175, -.03], [.19, 0], [.185, .04], [.2, .1], [.205, .22], [.215, .34], [.18, .43], [.09, .48], [0, .49]]), M.hoodie, chest); body.scale.z = .72;
  const hem = mesh(new THREE.TorusGeometry(.178, .022, 10, 28), M.dark, chest, 0, -.01, 0, Math.PI / 2); hem.scale.y = .74;
  mesh(box(.23, .11, .05, .02), M.dark, chest, 0, .08, .132, -.05);
  const hood = mesh(new THREE.TorusGeometry(.125, .05, 12, 28), M.hoodie, chest, 0, .455, -.03, Math.PI / 2 + .32); hood.scale.set(1, 1.1, 1.05);
  mesh(ball(.12), M.hoodie, chest, 0, .4, -.135).scale.set(1.05, 1, .6);
  for (const s of [-1, 1]) mesh(new THREE.CapsuleGeometry(.006, .1, 4, 8), M.white, chest, s * .05, .345, .158, -.12);
  // glowing claw marks across the chest
  for (let i = 0; i < 3; i++) mesh(new THREE.CapsuleGeometry(.008, .12 - .02 * Math.abs(i - 1), 4, 8), M.glow, chest, -.05 + i * .05, .225, .152 - .004 * Math.abs(i - 1), -.02, 0, -.35);
}
{ // head
  mesh(new THREE.CylinderGeometry(.056, .066, .2, 18), M.skin, neck, 0, 0, 0);
  const sk = mesh(ball(.165, 32), M.skin, head, 0, .15, 0); sk.scale.set(.94, 1.02, .95);
  mesh(ball(.12), M.skin, head, 0, .075, .035).scale.set(.95, .75, .95);
  const mask = mesh(ball(.13, 32), M.mask, head, 0, .075, .043); mask.scale.set(1.0, .68, 1.0);
  mesh(new THREE.TorusGeometry(.15, .008, 8, 30), M.mask, head, 0, .115, 0, Math.PI / 2 - .05);
  for (let i = 0; i < 5; i++) mesh(new THREE.ConeGeometry(.011, .035, 4), M.white, head, -.048 + i * .024, .078 - .004 * Math.abs(i - 2), .172 - .006 * Math.abs(i - 2) ** 1.5, Math.PI + .1); // painted fangs
  for (const s of [-1, 1]) {
    mesh(ball(.032), M.skin, head, s * .157, .135, 0).scale.set(.55, 1.1, .8);
    const eye = mesh(ball(.034), M.white, head, s * .06, .16, .131); eye.scale.set(.95, 1.1, .5); eye.rotation.y = s * .35;
    mesh(ball(.019), M.glow, head, s * .058, .157, .1455).scale.set(.9, 1.25, .35);
    mesh(box(.072, .014, .02, .006), M.hair, head, s * .062, .204, .15, 0, s * .3, s * .2);
  }
  mesh(ball(.178, 32), M.hair, head, 0, .19, -.03).scale.set(.97, .92, .94);
  const up = V(0, 1, 0);
  for (let i = 0; i < 70; i++) { // messy spikes
    const a = i * 2.39996, e = 1 - i / 70 * 1.12, r = Math.sqrt(Math.max(0, 1 - e * e)), d = V(Math.cos(a) * r, e, Math.sin(a) * r);
    if (d.z > .45 && d.y < .5) continue;
    const c = mesh(new THREE.ConeGeometry(.064, .125 + rnd() * .05, 10), M.hair, head, d.x * .165, .19 + d.y * .155, -.03 + d.z * .16);
    c.quaternion.setFromUnitVectors(up, d.clone().add(V(.45 + rnd() * .3, -.25 * (1 - d.y), .3 - rnd() * .5)).normalize()); c.scale.z = .7;
  }
  for (let i = 0; i < 7; i++) { // fringe
    const x = -.105 + i * .035, c = mesh(new THREE.ConeGeometry(.034, .12 + (i % 3) * .02, 10), M.hair, head, x, .247, .142 - Math.abs(x) * .45);
    c.rotation.set(Math.PI - .28, 0, .28 - i * .05); c.scale.z = .6;
  }
}
// limbs hang down -Y from their group origin; +Z is the side the joint points at
function limb(len, prof, mat, stripe) {
  const g = group(boy); mesh(lathe(prof.map(([r, y]) => [r, -y * len]).reverse()), mat, g);
  if (stripe) for (const s of [-1, 1]) mesh(new THREE.CapsuleGeometry(.007, len * .62, 4, 8), M.glow, g, s * stripe, -len * .5, 0);
  return g;
}
const U = .28, F = .26, TH = .42, SH = .42;
const sides = [1, -1].map(s => {
  const o = { s };
  o.upper = limb(U, [[0, -.25], [.055, -.2], [.076, 0], [.07, .5], [.064, 1], [.04, 1.15], [0, 1.2]], M.hoodie, .071);
  o.fore = limb(F, [[0, -.22], [.045, -.16], [.064, 0], [.07, .5], [.07, .8], [.046, .86], [.046, .96], [0, .97]], M.hoodie, .0685);
  const h = o.hand = group(o.fore, 0, -F - .03, 0);
  mesh(box(.075, .085, .05, .02), M.dark, h);
  for (let i = 0; i < 4; i++) mesh(new THREE.CapsuleGeometry(.0105, .035, 4, 8), M.skin, h, -.028 + i * .0187, -.058, .012, -.5);
  mesh(new THREE.CapsuleGeometry(.012, .035, 4, 8), M.skin, h, -s * .045, -.02, .018, -.3, 0, -s * .5);
  o.thigh = limb(TH, [[0, -.17], [.07, -.12], [.1, 0], [.1, .35], [.088, 1], [.05, 1.12], [0, 1.15]], M.pants, .095);
  o.shin = limb(SH, [[0, -.16], [.055, -.1], [.085, 0], [.09, .45], [.095, .78], [.06, .9], [.05, 1], [0, 1.01]], M.pants, .091);
  const f = o.foot = group(boy);
  mesh(box(.105, .035, .27, .016), M.sole, f, 0, -.07, .055); mesh(box(.098, .07, .25, .034), M.shoe, f, 0, -.035, .05);
  mesh(box(.088, .1, .12, .035), M.shoe, f, 0, .005, -.01); mesh(box(.05, .03, .1, .012), M.white, f, 0, .012, .065, .35);
  return o;
});

const _m = new THREE.Matrix4();
function aim(g, a, b, pole) {
  const y = a.clone().sub(b).normalize(), z = pole.clone().addScaledVector(y, -pole.dot(y)).normalize(), x = V().crossVectors(y, z);
  g.position.copy(a); g.quaternion.setFromRotationMatrix(_m.makeBasis(x, y, z));
}
function ik(a, target, l1, l2, pole) { // returns [joint, end]
  const d = target.clone().sub(a), L = clamp(d.length(), .08, (l1 + l2) * .995); d.normalize();
  const k = (l1 * l1 - l2 * l2 + L * L) / (2 * L), h = Math.sqrt(Math.max(0, l1 * l1 - k * k));
  const p = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  return [a.clone().addScaledVector(d, k).addScaledVector(p, h), a.clone().addScaledVector(d, L)];
}

// ---------------------------------------------------------------- choreography
// h hips, hr hip pitch/yaw/roll, t torso, n head; A = the boy's left, B = right.
// hands are relative to their shoulder (x = outward); feet are on the floor (x signed); pa/pb toe pitch.
const BASE = { h: [0, .87, 0], hr: [0, 0, 0], t: [.08, 0, 0], n: [0, 0, 0], a: [.12, -.42, .12], b: [.12, -.42, .12], fa: [.15, .09, 0], fb: [-.15, .09, 0], pa: [0], pb: [0], y: [0], j: [0] };
const P = o => ({ ...BASE, ...o });
const flip = p => ({ h: [-p.h[0], p.h[1], p.h[2]], hr: [p.hr[0], -p.hr[1], -p.hr[2]], t: [p.t[0], -p.t[1], -p.t[2]], n: [p.n[0], -p.n[1], -p.n[2]], a: p.b, b: p.a,
  fa: [-p.fb[0], p.fb[1], p.fb[2]], fb: [-p.fa[0], p.fa[1], p.fa[2]], pa: p.pb, pb: p.pa, y: [-p.y[0]], j: p.j });
const both = a => [...a, ...a.map(flip)];
const yawed = (a, f) => a.map((p, i) => ({ ...p, y: [f(i)] }));
const pocket = [-.07, -.29, .15];
const MOVES = {
  nod: [1, [P({ a: pocket, b: pocket, n: [.5, 0, 0], h: [.03, .855, 0], hr: [0, 0, .04] }), P({ a: pocket, b: pocket, n: [.42, .1, .05], h: [-.03, .855, 0], hr: [0, 0, -.04] })]],
  wake: [1, both([P({ n: [.3, .15, .1], h: [.07, .82, 0], hr: [0, .1, .08], t: [.12, -.12, -.1], a: [.15, -.25, .32], b: [.15, -.44, -.12], fa: [.2, .09, .04] })])],
  side: [.5, both([ // side-step with swinging shoulders
    P({ h: [.14, .8, 0], hr: [0, .2, .1], t: [.15, -.35, -.18], n: [.1, .15, .1], a: [.3, -.1, .3], b: [.12, -.34, -.22], fa: [.38, .09, .05], fb: [-.16, .09, 0], pb: [.35] }),
    P({ h: [.2, .87, 0], hr: [0, .05, .03], t: [.05, .1, .05], n: [-.05, 0, -.05], a: [.16, -.34, .1], b: [.2, -.2, .25], fa: [.38, .09, .05], fb: [.1, .09, -.02] }),
  ])],
  run: [.5, both([ // running man
    P({ h: [0, .9, -.03], hr: [-.05, .12, 0], t: [.18, -.25, 0], n: [-.05, .1, 0], a: [.08, -.28, -.25], b: [.05, -.08, .33], fa: [.12, .52, .24], fb: [-.13, .09, 0], pa: [.45], j: [.03] }),
    P({ h: [0, .78, .02], hr: [.08, -.1, 0], t: [.25, .2, 0], n: [.1, -.1, 0], a: [.1, -.16, .33], b: [.12, -.3, -.24], fa: [.13, .09, .25], fb: [-.13, .13, -.33], pb: [.6] }),
  ])],
  wave: [.5, [ // arm wave travelling from one hand to the other
    P({ h: [-.08, .83, 0], t: [.05, .1, .14], n: [0, .4, .1], a: [.53, .12, .05], b: [.4, -.3, .1], hr: [0, 0, -.06] }), P({ h: [0, .8, 0], t: [.05, 0, .06], n: [0, .15, 0], a: [.48, -.16, .05], b: [.46, -.15, .05] }),
    P({ h: [.08, .83, 0], t: [.05, -.1, -.14], n: [0, -.4, -.1], a: [.4, -.3, .1], b: [.53, .12, .05], hr: [0, 0, .06] }), P({ h: [0, .74, 0], t: [.3, 0, 0], n: [.35, 0, 0], a: [-.08, -.1, .3], b: [-.08, -.02, .34], fa: [.24, .09, 0], fb: [-.24, .09, 0] }),
  ]],
  kick: [.5, both([ // jumpstyle
    P({ h: [0, .88, -.05], hr: [-.2, 0, 0], t: [.1, -.2, 0], n: [.1, 0, 0], a: [.22, -.3, -.2], b: [.2, -.12, .32], fa: [.1, .42, .62], fb: [-.1, .09, 0], pa: [-.35], j: [.06] }),
    P({ h: [0, .8, .03], hr: [.1, 0, 0], t: [.25, .15, 0], n: [.05, 0, 0], a: [.2, -.1, .3], b: [.22, -.3, -.2], fa: [.12, .3, -.38], fb: [-.1, .09, 0], pa: [1.1], j: [.03] }),
  ])],
  punch: [.5, both([ // wide stance, hammering fists
    P({ h: [.12, .68, .02], hr: [0, .3, .05], t: [.22, .4, -.12], n: [-.15, -.4, 0], a: [.1, .1, .52], b: [.02, -.16, .14], fa: [.42, .09, .08], fb: [-.4, .09, -.05], pb: [.3] }),
    P({ h: [0, .76, 0], t: [.1, 0, 0], n: [.25, 0, 0], a: [.0, -.1, .2], b: [.0, -.1, .2], fa: [.42, .09, .08], fb: [-.42, .09, .08] }),
  ])],
  up: [.5, [ // both fists to the sky, then slam
    P({ h: [0, .9, 0], t: [-.2, 0, 0], n: [-.3, 0, 0], a: [.14, .5, .08], b: [.14, .5, .08], fa: [.3, .09, 0], fb: [-.3, .09, 0], pa: [.3], pb: [.3], j: [.2] }),
    P({ h: [0, .55, -.1], t: [.55, 0, 0], n: [-.1, 0, 0], a: [.12, -.42, .26], b: [.12, -.42, .26], fa: [.36, .09, .05], fb: [-.36, .09, .05] }),
    P({ h: [.1, .8, 0], t: [.1, .25, -.1], n: [0, -.2, .1], a: [.34, .32, .1], b: [-.02, -.12, .24], fa: [.36, .09, 0], fb: [-.3, .09, 0] }),
    P({ h: [-.1, .8, 0], t: [.1, -.25, .1], n: [0, .2, -.1], b: [.34, .32, .1], a: [-.02, -.12, .24], fa: [.3, .09, 0], fb: [-.36, .09, 0] }),
  ]],
  cross: [.5, both([ // crossed feet and elbows
    P({ h: [0, .8, 0], hr: [0, .35, 0], t: [.15, -.3, 0], n: [.05, 0, .1], a: [.42, .02, .12], b: [.42, .02, .12], fa: [-.12, .09, .16], fb: [.12, .09, -.1], pb: [.35], j: [.03] }),
    P({ h: [0, .85, 0], t: [.1, 0, 0], n: [-.05, 0, 0], a: [-.1, .0, .22], b: [-.1, .0, .22], fa: [.32, .09, 0], fb: [-.32, .09, 0], j: [.05] }),
  ])],
  stomp: [1, both([ // half-time: slow and heavy
    P({ h: [-.08, .86, 0], hr: [0, 0, -.1], t: [.1, .2, .15], n: [0, -.1, -.1], a: [.4, .18, .16], b: [.34, -.2, .1], fa: [.4, .42, .12], fb: [-.24, .09, 0] }),
    P({ h: [.08, .62, 0], hr: [.1, 0, .05], t: [.45, -.2, -.05], n: [.3, .1, 0], a: [.24, -.4, .24], b: [.36, -.28, -.1], fa: [.42, .09, .1], fb: [-.34, .09, 0] }),
  ])],
  rise: [8, [P({ h: [0, .5, -.12], t: [.7, 0, 0], n: [.45, 0, 0], a: [.14, -.38, .26], b: [.14, -.38, .26], fa: [.28, .09, .02], fb: [-.28, .09, .02] }),]],
  stare: [2, [P({ h: [0, .88, 0], t: [-.12, 0, 0], n: [-.3, 0, 0], a: [.42, -.14, .1], b: [.42, -.14, .1] }), P({ h: [0, .88, 0], t: [-.25, 0, 0], n: [-.5, 0, .1], a: [.5, .06, .05], b: [.5, .06, .05] }),
    P({ h: [.02, .86, 0], t: [.05, .35, 0], n: [.05, 1.0, .1], a: [.16, -.4, .1], b: [.16, -.4, .1] }), P({ h: [0, .58, -.08], t: [.6, 0, 0], n: [-.35, 0, 0], a: [.16, -.36, .3], b: [.16, -.36, .3], fa: [.34, .09, .1], fb: [-.34, .09, -.12], pb: [.4] })]],
  end: [4, [P({ h: [.03, .87, 0], hr: [0, 0, .05], t: [-.05, 0, 0], n: [.28, 0, .08], a: [-.14, -.17, .2], b: [-.14, -.12, .23], fa: [.24, .09, .04], fb: [-.2, .09, -.02] })]],
};
MOVES.spin = [.5, yawed([MOVES.cross[1][0], MOVES.cross[1][1], MOVES.cross[1][0], MOVES.cross[1][1], MOVES.up[1][0], MOVES.up[1][0], MOVES.up[1][1], MOVES.up[1][1]], i => Math.PI * 2 * smooth((i + 1) / 5))];
MOVES.turnrun = [.5, yawed([...MOVES.run[1], ...MOVES.run[1]], i => [.6, .6, .6, .6, -.6, -.6, -.6, -.6][i])];
MOVES.sidekick = [.5, yawed([...MOVES.kick[1], ...MOVES.kick[1]], i => [.9, .9, .9, .9, -.9, -.9, -.9, -.9][i])];
const DANCE = ("nod nod wake wake " + "side side run run wave wave turnrun run " + "rise rise stare stare " + "kick sidekick punch spin kick cross up spin " +
  "stomp stomp stomp stomp " + "rise rise stare stare " + "punch kick run spin sidekick up cross spin " + "end").split(" ");
function slotAt(beat) { // pose slot covering this beat: [pose, start, length]
  const bar = clamp(Math.floor(beat / 4 + 1e-6), 0, FORM.length - 1), name = DANCE[bar], [len, poses] = MOVES[name];
  let first = bar; if (len * poses.length > 4) while (first > 0 && DANCE[first - 1] === name) first--;
  const local = beat - first * 4, k = Math.floor(local / len + 1e-6); return [poses[k % poses.length], first * 4 + k * len, len];
}
const keys = Object.keys(BASE), TAU = Math.PI * 2;
function poseAt(beat) {
  const [cur, s, len] = slotAt(beat), prev = s > 0 ? slotAt(s - .01)[0] : cur;
  const span = Math.min(len, len > 3 ? 1 : len * .85), u = clamp((beat - s) / span), e = 1 - (1 - u) ** 2.6, out = {};
  for (const k of keys) out[k] = cur[k].map((v, i) => {
    let a = prev[k][i]; if (k === "y") a += Math.round((v - a) / TAU) * TAU; // full turns are the same facing
    return mix(a, v, e);
  });
  for (const [f, q] of [["fa", "pa"], ["fb", "pb"]]) { // a foot that travels is picked up on the way
    const d = Math.hypot(cur[f][0] - prev[f][0], cur[f][2] - prev[f][2]); out[f][1] += Math.sin(Math.PI * e) * Math.min(.1, d * .35);
  }
  out.hop = out.j[0] * Math.sin(Math.PI * clamp((beat - s) / len)); return out;
}

// ---------------------------------------------------------------- the place
const spot = new THREE.SpotLight(0xffeee6, 60, 14, .5, .6, 1.6); spot.position.set(1.4, 5.2, 3.6); spot.target.position.set(0, .8, 0);
spot.castShadow = true; spot.shadow.mapSize.set(1024, 1024); spot.shadow.bias = -.0006; spot.shadow.normalBias = .02; spot.shadow.radius = 5; scene.add(spot, spot.target);
const rimR = new THREE.PointLight(0xff1830, 30, 12, 1.6), rimB = new THREE.PointLight(0x5a4bff, 22, 12, 1.6); rimR.position.set(-2.2, 2.3, -2); rimB.position.set(2.4, 1.8, -1.8);
const fill = new THREE.PointLight(0xff4050, 7, 9, 1.5); fill.position.set(-1.6, 1.1, 3);
scene.add(rimR, rimB, fill, new THREE.HemisphereLight(0x8a7ab0, 0x5a1420, 1.15));

const floor = new Reflector(new THREE.PlaneGeometry(60, 60), { textureWidth: 540, textureHeight: 960, clipBias: .002, shader: {
  name: "Wet", uniforms: { color: { value: null }, tDiffuse: { value: null }, textureMatrix: { value: null }, pulse: { value: 0 }, ring: { value: 0 } },
  vertexShader: `uniform mat4 textureMatrix; varying vec4 vUv; varying vec3 w; void main(){ vUv=textureMatrix*vec4(position,1.); w=(modelMatrix*vec4(position,1.)).xyz; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `uniform sampler2D tDiffuse; uniform float pulse, ring; varying vec4 vUv; varying vec3 w;
    float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    void main(){ vec2 p=w.xz; float d=length(p), wet=smoothstep(.3,.65,n(p*1.1)*.65+n(p*3.1)*.35); vec2 uv=vUv.xy/vUv.w+(vec2(n(p*22.),n(p*22.+9.))-.5)*mix(.03,.005,wet);
      vec3 r=vec3(0.); for(int i=-2;i<=2;i++) r+=texture2D(tDiffuse,uv+vec2(0.,float(i)*mix(.008,.002,wet))).rgb; r/=5.;
      vec3 c=vec3(.018,.012,.02)*(.5+n(p*40.))+r*mix(.2,.6,wet);
      c+=vec3(.9,.03,.07)*exp(-d*1.1)*(.05+.16*pulse);
      c+=vec3(1.,.06,.12)*.55*exp(-pow((d-ring*7.)*5.,2.))*(1.-ring)*step(.001,ring);
      gl_FragColor=vec4(mix(c,vec3(.006,.002,.006),1.-exp(-d*d*.006)),1.);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
    }` } });
floor.rotation.x = -Math.PI / 2; scene.add(floor);
const shade = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.ShadowMaterial({ opacity: .6 })); shade.rotation.x = -Math.PI / 2; shade.position.y = .004; shade.receiveShadow = true; scene.add(shade);

const neon = c => new THREE.MeshBasicMaterial({ color: c, fog: true }), red = neon(0xff1a2e), concrete = std(0x1b1820, { roughness: .95 });
const arches = [];
for (let i = 0; i < 9; i++) { // an endless underpass
  const z = -3.5 - i * 2.6, mat = neon(0xff1a2e); arches.push(mat);
  for (const s of [-1, 1]) { mesh(box(.5, 5, .5, .04), concrete, scene, s * 3.5, 2.5, z); const q = mesh(new THREE.BoxGeometry(.05, 4.2, .05), mat, scene, s * 3.2, 2.2, z + .2); q.castShadow = false; }
  mesh(box(7.5, .5, .5, .04), concrete, scene, 0, 5.1, z); mesh(new THREE.BoxGeometry(6.4, .05, .05), mat, scene, 0, 4.8, z + .2).castShadow = false;
}
const halo = new THREE.Mesh(new THREE.TorusGeometry(1.75, .035, 10, 90), red.clone()); halo.position.set(0, 1.75, -3); scene.add(halo);
const halo2 = new THREE.Mesh(new THREE.TorusGeometry(2.0, .012, 8, 90), neon(0x7a5cff)); halo2.position.copy(halo.position); scene.add(halo2);
const bars = []; for (let i = 0; i < 48; i++) { const a = i / 48 * TAU, b = new THREE.Mesh(new THREE.BoxGeometry(.05, 1, .03), red.clone()); b.userData.a = a; scene.add(b); bars.push(b); }
{ // sign
  const c = document.createElement("canvas"); c.width = 1024; c.height = 256; const g = c.getContext("2d"); g.font = "900 170px sans-serif"; g.textAlign = "center"; g.textBaseline = "middle";
  g.lineWidth = 9; g.strokeStyle = "#fff"; g.strokeText("MURKHIDE", 512, 132, 980); const t = new THREE.CanvasTexture(c);
  var sign = new THREE.Mesh(new THREE.PlaneGeometry(3.3, .82), new THREE.MeshBasicMaterial({ map: t, color: 0xff2238, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); sign.position.set(0, 4.05, -3.1); scene.add(sign);
}
const beams = [-1, 1].map(s => { const m = new THREE.Mesh(new THREE.ConeGeometry(.9, 7, 32, 1, true).translate(0, -3.5, 0), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: 2, blending: THREE.AdditiveBlending, uniforms: { k: { value: 1 } },
  vertexShader: `varying float y; varying vec3 n,v; void main(){ y=-position.y/7.; vec4 p=modelViewMatrix*vec4(position,1.); n=normalMatrix*normal; v=-p.xyz; gl_Position=projectionMatrix*p; }`,
  fragmentShader: `uniform float k; varying float y; varying vec3 n,v; void main(){ float f=pow(abs(dot(normalize(n),normalize(v))),2.5); gl_FragColor=vec4(vec3(1.,.08,.14)*f*pow(1.-y,1.6)*k*.5,1.); }` }));
  m.position.set(s * 2.6, 5, -2.4); m.userData.s = s; scene.add(m); return m; });
// the things that live down here
const monsters = []; for (let i = 0; i < 6; i++) {
  const g = group(scene), m = new THREE.MeshBasicMaterial({ color: 0x010001, fog: false }), e = new THREE.MeshBasicMaterial({ color: 0xff2030, fog: false, transparent: true });
  const b = (geo, ...a) => { const q = mesh(geo, m, g, ...a); q.castShadow = false; return q; };
  b(lathe([[0, 0], [.3, 0], [.2, .6], [.34, 1.5], [.42, 1.95], [.14, 2.2], [0, 2.22]])); b(ball(.21), 0, 2.32, .08).scale.set(.9, 1.25, 1);
  for (const s of [-1, 1]) { b(new THREE.CapsuleGeometry(.055, 1.5, 4, 8), s * .46, 1.2, .05, 0, 0, s * .1); b(new THREE.ConeGeometry(.055, .36, 6), s * .13, 2.66, .03, 0, 0, -s * .35);
    for (let c = -1; c < 2; c++) b(new THREE.ConeGeometry(.02, .24, 5), s * .54 + c * .045, .32, .07, Math.PI);
    const q = mesh(ball(.032), e, g, s * .085, 2.34, .30, 0, 0, s * .4); q.scale.set(1.5, .75, .5); q.castShadow = false; }
  g.userData = { x: (i % 2 ? 1 : -1) * (.95 + (i >> 1) * .5), z: -4.3 - (i >> 1) * 1.7, e, ph: rnd() * 6 }; monsters.push(g);
}
const haze = new THREE.Mesh(new THREE.PlaneGeometry(16, 9), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { k: { value: 0 } },
  vertexShader: `varying vec2 u; void main(){ u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `uniform float k; varying vec2 u; void main(){ vec2 c=(u-vec2(.5,.42))*vec2(1.5,1.9); float g=exp(-dot(c,c)*5.); gl_FragColor=vec4(.55,.012,.03,g*k); }` })); haze.position.set(0, 2.6, -8.6); scene.add(haze);
const NP = 260, seeds = Array.from({ length: NP }, () => [rnd() * 8 - 4, rnd() * 5, rnd() * 9 - 6, .15 + rnd() * .5, rnd() * 6]);
const emberGeo = new THREE.BufferGeometry(); emberGeo.setAttribute("position", new THREE.BufferAttribute(new Float32Array(NP * 3), 3));
const embers = new THREE.Points(emberGeo, new THREE.PointsMaterial({ color: 0xff4a30, size: .028, transparent: true, opacity: .9, blending: THREE.AdditiveBlending, depthWrite: false })); embers.frustumCulled = false; scene.add(embers);

// ---------------------------------------------------------------- picture
const rt = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, samples: 4 }), comp = new EffectComposer(renderer, rt);
comp.addPass(new RenderPass(scene, camera)); const bloom = new UnrealBloomPass(new THREE.Vector2(W / 2, H / 2), .55, .45, 1.0); comp.addPass(bloom); comp.addPass(new OutputPass());
const grade = new ShaderPass({ uniforms: { tDiffuse: { value: null }, ab: { value: 0 }, t: { value: 0 }, fade: { value: 1 }, glitch: { value: 0 } },
  vertexShader: `varying vec2 u; void main(){ u=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `uniform sampler2D tDiffuse; uniform float ab,t,fade,glitch; varying vec2 u; float h(vec2 p){ return fract(sin(dot(p,vec2(12.9,78.2)))*43758.5); }
    void main(){ vec2 p=u,c=u-.5; float row=floor(p.y*26.); p.x+=(h(vec2(row,floor(t*15.)))-.5)*.12*glitch*step(.6,h(vec2(row,floor(t*15.)+3.)));
      vec2 o=c*ab; vec3 k=vec3(texture2D(tDiffuse,p+o).r,texture2D(tDiffuse,p).g,texture2D(tDiffuse,p-o).b);
      k*=1.-smoothstep(.3,.85,length(c*vec2(.9,1.)))*.75; k+=(h(u*vec2(720.,1280.)+fract(t)*91.)-.5)*.045; gl_FragColor=vec4(k*fade,1.); }` }); comp.addPass(grade);

// one shot per bar: [from angle, to angle, distance, camera height, look height, fov]
const SHOTS = [[0, .1, 1.9, 1.5, 1.45, 34], [.1, .25, 1.7, 1.5, 1.45, 34], [-.5, -.3, 3.6, 1.0, 1.0, 40], [-.3, 0, 4, 1.0, 1.0, 40],
  [0, .15, 4.3, .9, .98, 38], [.15, .3, 4.2, .9, .98, 38], [-.7, -.4, 4, .45, .95, 40], [-.4, 0, 4, .45, .95, 40], [.1, 0, 3.6, 1.3, 1.1, 40], [0, -.1, 3.4, 1.3, 1.1, 40], [.6, .2, 4.1, .6, .95, 40], [-.2, .1, 4.1, 1.7, .95, 40],
  [.3, .1, 3.5, .7, .85, 40], [.1, 0, 2.6, .8, .95, 40], [-.1, .15, 3.7, 1.0, 1.25, 44], [.15, -.05, 3.2, 1.0, 1.2, 44],
  [0, .1, 4.2, .35, .98, 42], [-.5, .1, 4.3, .7, .95, 40], [.5, .25, 3.5, .5, .95, 44], [0, 0, 4.4, .8, 1.02, 41], [.7, .3, 4.2, .35, .95, 42], [-.15, .1, 4.2, 1.9, .9, 40], [0, .15, 4.3, .3, 1.1, 44], [-.3, .3, 4.5, .7, 1.05, 41],
  [-.25, -.1, 3.9, .35, .98, 42], [.35, .2, 3.8, .4, .95, 42], [-.1, .1, 3.3, 1.5, 1.0, 42], [.1, 0, 4.1, .5, .98, 42],
  [-.4, -.2, 3.5, .7, .85, 40], [-.2, 0, 2.5, .8, .95, 40], [.15, -.15, 3.6, 1.0, 1.25, 44], [-.15, .05, 3.0, 1.0, 1.2, 44],
  [.1, -.1, 4, .35, .95, 44], [.6, .3, 4.3, .5, .95, 41], [-.6, -.2, 4.1, .45, .95, 41], [.2, -.2, 4.5, .9, 1.05, 41], [0, .2, 4.3, .4, .95, 42], [-.3, 0, 4.4, .3, 1.1, 44], [.3, 0, 4.1, 1.6, .92, 41], [-.2, .2, 4.5, .7, 1.05, 41], [0, 0, 3.0, 1.1, 1.1, 40]];
function kickAt(t, decay, min = 0) { let v = 0; for (const [k, g] of T.kicks) { if (k > t + 1e-4) break; if (g < min) continue; v = Math.max(v, g * Math.exp(-(t - k) * decay)); } return v; }

window.renderAt = t => {
  const beat = t / BEAT, bar = clamp(Math.floor(beat / 4 + 1e-6), 0, FORM.length - 1), bu = beat / 4 - bar, s = FORM[bar], drop = s === "D" || s === "E", siren = s === "S", k = kickAt(t, 9), slow = s === "R" ? .6 : kickAt(t, 4, .99), lit = s === "R" ? .5 : kickAt(t, 7, .99);
  const p = poseAt(beat), roll = s === "R" ? (bar % 2 === 0 ? bu / 2 : .5 + bu / 2) : 0, jit = f => Math.sin(t * f) * .5 + Math.sin(t * f * 1.73 + 1) * .5;
  if (roll) { p.h[1] += roll * .25; p.t[0] -= roll * .5; p.n[0] -= roll * .5; for (const q of [p.a, p.b]) { q[1] += roll * .3; q[0] += roll * .2; q[1] += jit(67) * .025 * roll; q[2] += jit(59) * .025 * roll; } p.h[0] += jit(71) * .012 * roll; }
  const bounce = s === "I" || siren ? .012 : .035;
  boy.rotation.y = p.y[0]; hips.position.set(p.h[0], p.h[1] + p.hop - bounce * k, p.h[2]);
  hips.rotation.set(p.hr[0], p.hr[1], p.hr[2]); chest.rotation.set(p.t[0] + .07 * k, p.t[1], p.t[2]); neck.rotation.set(p.n[0] * .4 + .1 * k, p.n[1] * .4, p.n[2] * .4); head.rotation.set(p.n[0] * .6 + .08 * k, p.n[1] * .6, p.n[2] * .6);
  hips.updateMatrix(); chest.updateMatrix(); const cm = hips.matrix.clone().multiply(chest.matrix), cr = new THREE.Quaternion().setFromRotationMatrix(cm);
  for (const o of sides) {
    const A = o.s > 0, hd = A ? p.a : p.b, ft = A ? p.fa : p.fb, pt = (A ? p.pa : p.pb)[0];
    const sh = V(o.s * .185, .385, 0).applyMatrix4(cm), tg = V(o.s * (.185 + hd[0]), .385 + hd[1], hd[2]).applyMatrix4(cm), ap = V(o.s * .75, -.55, -.5).applyQuaternion(cr);
    const [el, wr] = ik(sh, tg, U, F, ap), out = V(o.s, 0, .15).applyQuaternion(cr);
    const bend = pole => pole; aim(o.upper, sh, el, bend(V(0, 0, 1).applyQuaternion(cr).add(V(0, .01, 0)))); aim(o.fore, el, wr, V(0, .15, 1).applyQuaternion(cr).addScaledVector(out, .1));
    const hp = V(o.s * .09, -.05, 0).applyMatrix4(hips.matrix), fy = Math.max(.088 + Math.max(0, pt) * .11, ft[1]) + p.hop, toe = A ? .22 : -.22;
    const [kn, an] = ik(hp, V(ft[0], fy, ft[2]), TH, SH, V(o.s * .28, 0, 1)); aim(o.thigh, hp, kn, V(o.s * .2, .2, 1)); aim(o.shin, kn, an, V(o.s * .2, .2, 1));
    o.foot.position.copy(an); o.foot.rotation.set(pt, toe, 0, "YXZ");
  }
  // light and place follow the kicks
  const base = s === "I" ? .35 : siren ? .25 : 1, pulse = base * (.45 + .75 * slow);
  spot.intensity = siren ? 42 : 58 + 16 * lit * base; rimR.intensity = 16 + 46 * pulse; rimB.intensity = 14 + 20 * pulse; M.glow.emissiveIntensity = 1.5 + 2.6 * slow * base + roll * 2;
  floor.material.uniforms.pulse.value = pulse; floor.material.uniforms.ring.value = drop || s === "H" ? clamp((beat % 2) / 2) : 0;
  arches.forEach((m, i) => { const w = Math.max(0, Math.cos((beat * .5 - i * .25) * Math.PI)) ** 3; m.color.setRGB(1.1, .012, .03).multiplyScalar(siren ? .06 : base * (.25 + 1.1 * w * (drop ? 1.3 : .7))); });
  halo.scale.setScalar(1 + .07 * slow * base); halo2.scale.setScalar(1 + .14 * slow * base); halo.material.color.setRGB(1.35, .015, .04).multiplyScalar(.3 + pulse); halo2.material.color.setRGB(.2, .08, 1.3).multiplyScalar(.2 + pulse * .8);
  bars.forEach((b, i) => { const a = b.userData.a, v = (.5 + .5 * Math.sin(i * 1.7 + Math.floor(beat * 4) * 2.3)) * slow * base, L = .05 + .55 * v, r = 2.12 + L / 2; b.position.set(Math.cos(a) * r, 1.75 + Math.sin(a) * r, -3.05); b.rotation.z = a - Math.PI / 2; b.scale.y = L; b.material.color.setRGB(1.1, .012, .04).multiplyScalar(.25 + v * 1.3); });
  sign.material.color.setRGB(1.5, .03, .07).multiplyScalar((.3 + pulse) * (siren ? .5 : 1)); beams.forEach(m => { m.rotation.z = m.userData.s * (-.25 + .35 * Math.sin(beat * Math.PI / 4)); m.rotation.x = -.15 + .2 * Math.sin(beat * Math.PI / 8 + m.userData.s); m.material.uniforms.k.value = drop ? .5 + .8 * slow : base * .45; });
  let near = siren ? smooth((bar % 2 ? 1 : 0) * .5 + bu * .5) : s === "R" ? 0 : s === "H" ? .25 : 0; const seen = siren ? 1 : s === "H" ? .8 : s === "I" && bar > 1 ? .5 : s === "X" ? 1 : 0;
  if (s === "X") near = 1;
  haze.material.uniforms.k.value = Math.max(seen * .6, pulse * .14);
  monsters.forEach(g => { const d = g.userData; g.visible = seen > 0; g.position.set(d.x * mix(1, .82, near), Math.sin(t * 1.3 + d.ph) * .03 - .05, d.z + near * 2.3); g.rotation.set(0, -d.x * .12, Math.sin(t * .9 + d.ph) * .05); d.e.opacity = seen; d.e.color.setRGB(3, .05, .07).multiplyScalar(seen * (Math.sin(t * 2.1 + d.ph * 3) > -.96 ? 1 : 0)); });
  const arr = emberGeo.attributes.position.array; seeds.forEach(([x, y, z, v, f], i) => { arr[i * 3] = x + Math.sin(t * .7 + f) * .25; arr[i * 3 + 1] = (y + t * v * 1.3) % 5; arr[i * 3 + 2] = z; }); emberGeo.attributes.position.needsUpdate = true; embers.material.opacity = .25 + .7 * base;
  // camera
  const [a0, a1, d, cy, ly, fov] = SHOTS[bar], an = mix(a0, a1, smooth(bu)), sk = (drop ? .03 : s === "G" || s === "H" ? .014 : .004) * k + roll * .012, dist = (d - (siren ? .35 * bu : 0) - .1 * k * base) * 1.0;
  camera.position.set(Math.sin(an) * dist + jit(83) * sk, cy + jit(97) * sk, Math.cos(an) * dist); camera.lookAt(jit(61) * sk * .5 + p.h[0] * .3, ly, 0); camera.rotation.z += (drop ? .03 : .01) * Math.sin(beat * Math.PI / 4); camera.fov = fov - 1.6 * k * base; camera.updateProjectionMatrix();
  grade.uniforms.ab.value = .002 + (drop ? .014 : .005) * k * base + roll * .008; grade.uniforms.t.value = t; grade.uniforms.glitch.value = drop && bu < .06 && "DE".includes(s) && FORM[bar - 1] === "S" ? 1 : siren && bar % 2 && bu > .75 ? .6 : 0;
  grade.uniforms.fade.value = smooth(t / 1.2) * smooth((T.length - t) / .9); bloom.strength = .4 + .35 * slow * base; comp.render();
};
window.frame = (t, q) => { window.renderAt(t); return renderer.domElement.toDataURL("image/jpeg", q).slice(23); };
window.ready = true;
