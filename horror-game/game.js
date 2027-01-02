{
const T = THREE, $ = id => document.getElementById(id), N = 19, C = 3, H = 3, NEED = 5, EYE = 1.6;
const q = new URLSearchParams(location.search), FILM = q.has('film');
let seed = FILM ? +q.get('film') || 1 : Math.random() * 1e9 | 0;
const rnd = () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const pick = a => a[rnd() * a.length | 0], clamp = (v, a, b) => Math.max(a, Math.min(b, v)), DIR = [[1, 0], [-1, 0], [0, 1], [0, -1]];

// ---------- renderer and shared materials
const view = $('view'), gl = new T.WebGLRenderer({ canvas: view, antialias: true, preserveDrawingBuffer: FILM });
gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFSoftShadowMap; gl.outputEncoding = T.sRGBEncoding; gl.toneMapping = T.ACESFilmicToneMapping; gl.toneMappingExposure = 1.25;
const scene = new T.Scene(); scene.background = new T.Color(0x030304); scene.fog = new T.FogExp2(0x050507, 0.075);
const cam = new T.PerspectiveCamera(72, 1, 0.05, 60); cam.rotation.order = 'YXZ'; scene.add(cam);
const fit = () => { gl.setPixelRatio(Math.min(devicePixelRatio, 1.5)); gl.setSize(innerWidth, innerHeight, false); cam.aspect = innerWidth / innerHeight; cam.updateProjectionMatrix(); }; addEventListener('resize', fit); fit();

function paint(w, h, draw, rx = 1, ry = 1) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(rx, ry); t.anisotropy = 8; return t; }
const grime = (g, w, h, n, col) => { for (let i = 0; i < n; i++) { const x = rnd() * w, y = rnd() * h, r = 10 + rnd() * 90, a = g.createRadialGradient(x, y, 0, x, y, r); a.addColorStop(0, col); a.addColorStop(1, 'transparent'); g.fillStyle = a; g.fillRect(x - r, y - r, 2 * r, 2 * r); } };
const speck = (g, w, h, n) => { for (let i = 0; i < n; i++) { g.fillStyle = rnd() < .5 ? '#0002' : '#fff1'; g.fillRect(rnd() * w, rnd() * h, 1 + rnd() * 3, 1 + rnd() * 2); } };
const wallTex = paint(1024, 1024, (g, w, h) => {
  g.fillStyle = '#66483c'; g.fillRect(0, 0, w, h);
  for (let x = 0; x < 8; x++) { g.fillStyle = x % 2 ? '#5b3e34' : '#6d4d40'; g.fillRect(x * 128, 0, 128, h); }
  for (let y = 0; y < 7; y++) for (let x = 0; x < 8; x++) { g.save(); g.translate(x * 128 + 64, y * 104 + (x % 2 ? 92 : 40)); g.strokeStyle = g.fillStyle = '#8a654b'; g.lineWidth = 4; for (let k = 0; k < 4; k++) { g.rotate(Math.PI / 2); g.beginPath(); g.ellipse(0, -22, 8, 18, 0, 0, 7); g.stroke(); } g.beginPath(); g.arc(0, 0, 6, 0, 7); g.fill(); g.restore(); }
  for (let i = 0; i < 9; i++) { const x = rnd() * w, y = rnd() * 560, r = 20 + rnd() * 70; g.fillStyle = '#8b8273'; g.beginPath(); for (let a = 0; a < 6.3; a += .35) g.lineTo(x + Math.cos(a) * r * (.5 + rnd() * .6), y + Math.sin(a) * r * (.7 + rnd() * .9)); g.fill(); g.strokeStyle = '#2a1b15'; g.lineWidth = 3; g.stroke(); }
  for (let i = 0; i < 46; i++) { const x = rnd() * w, L = 90 + rnd() * 520, a = g.createLinearGradient(0, 0, 0, L); a.addColorStop(0, '#1009'); a.addColorStop(1, 'transparent'); g.fillStyle = a; g.fillRect(x, 0, 3 + rnd() * 15, L); }
  g.fillStyle = '#33231b'; g.fillRect(0, 740, w, 284); g.fillStyle = '#4b3528'; g.fillRect(0, 728, w, 22); g.fillRect(0, 966, w, 58);
  for (let x = 0; x < 6; x++) { g.fillStyle = '#271a14'; g.fillRect(x * 171 + 22, 774, 127, 168); g.fillStyle = '#3b291f'; g.fillRect(x * 171 + 34, 788, 103, 142); }
  grime(g, w, h, 42, '#0006'); speck(g, w, h, 9000);
});
const floorTex = paint(1024, 1024, (g, w, h) => {
  for (let y = 0; y < 8; y++) { let x = -rnd() * 400; while (x < w) { const L = 300 + rnd() * 400, k = 44 + rnd() * 26; g.fillStyle = `rgb(${k + 22},${k + 3},${k - 12})`; g.fillRect(x, y * 128, L, 128); g.fillStyle = '#0c0705'; g.fillRect(x, y * 128, 5, 128); for (let i = 0; i < 16; i++) { g.strokeStyle = '#0003'; g.beginPath(); const yy = y * 128 + rnd() * 128; g.moveTo(x, yy); g.bezierCurveTo(x + L / 3, yy + 9, x + L / 1.5, yy - 9, x + L, yy); g.stroke(); } x += L; } g.fillStyle = '#0c0705'; g.fillRect(0, y * 128, w, 6); }
  grime(g, w, h, 50, '#0007'); speck(g, w, h, 6000);
}, N / 1, N / 1);
const ceilTex = paint(512, 512, (g, w, h) => { g.fillStyle = '#4b463d'; g.fillRect(0, 0, w, h); grime(g, w, h, 34, '#1a0f0799'); speck(g, w, h, 5000); g.strokeStyle = '#15100c'; for (let i = 0; i < 9; i++) { let x = rnd() * w, y = rnd() * h; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 12; k++) g.lineTo(x += rnd() * 50 - 25, y += rnd() * 50 - 25); g.stroke(); } }, N, N);
const std = (o) => new T.MeshStandardMaterial({ roughness: 0.85, ...o });
const wallM = std({ map: wallTex, bumpMap: wallTex, bumpScale: 0.02 }), floorM = std({ map: floorTex, bumpMap: floorTex, bumpScale: 0.02, roughness: 0.55 }), ceilM = std({ map: ceilTex }), plank = floorTex.clone(), wood = std({ map: plank, color: 0xb08a70 }), darkWood = std({ map: plank, color: 0x6b5345 }), iron = std({ color: 0x35312e, roughness: 0.5, metalness: 0.6 }), wax = std({ color: 0xcbb88e });
plank.repeat.set(.45, .45); plank.needsUpdate = true;
const fuseM = new T.MeshBasicMaterial({ color: 0xff8a3c }), bulbM = new T.MeshBasicMaterial({ color: 0xffc27a });
const haloT = paint(64, 64, g => { const a = g.createRadialGradient(32, 32, 0, 32, 32, 32); a.addColorStop(0, '#fff'); a.addColorStop(.25, '#fff7'); a.addColorStop(1, 'transparent'); g.fillStyle = a; g.fillRect(0, 0, 64, 64); });
const halo = (c, s) => { const p = new T.Sprite(new T.SpriteMaterial({ map: haloT, color: c, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: .55 })); p.scale.setScalar(s); return p; };
const box = (p, w, h, d, x, y, z, m) => { const b = new T.Mesh(new T.BoxGeometry(w, h, d), m); b.position.set(x, y, z); b.castShadow = b.receiveShadow = true; p.add(b); return b; };

// ---------- lights
const torch = new T.SpotLight(0xfff0d2, 3.4, 24, 0.5, 0.55, 1.1); torch.castShadow = true; torch.shadow.mapSize.set(1024, 1024); torch.shadow.camera.near = 0.25; torch.shadow.bias = -0.002; torch.position.set(0.22, -0.2, 0.05); torch.target.position.set(0, -0.06, -6); cam.add(torch, torch.target);
scene.add(new T.HemisphereLight(0x3a4560, 0x1a0f0a, 0.32));
const lamps = [0, 1, 2].map(() => { const l = new T.PointLight(0xff9a4a, 0, 8, 1.6); scene.add(l); return l; });
const scareLight = new T.PointLight(0xffd0a8, 0, 6, 1); cam.add(scareLight); scareLight.position.set(0.3, -0.75, 0.15);
const beast = buildMurkhide(); scene.add(beast);

// ---------- house
let grid, world, fuses, bulbs, exit, start;
const at = (x, z) => grid[z * N + x] === 1, cell = v => Math.floor(v / C), mid = c => (c + .5) * C;
function flow(tx, tz) { // distance field for path finding
  const d = new Int16Array(N * N).fill(-1), Q = [[tx, tz]]; d[tz * N + tx] = 0;
  for (let i = 0; i < Q.length; i++) { const [x, z] = Q[i]; for (const [a, b] of DIR) { const X = x + a, Z = z + b; if (at(X, Z) && d[Z * N + X] < 0) { d[Z * N + X] = d[z * N + x] + 1; Q.push([X, Z]); } } } return d;
}
function build() {
  if (world) { scene.remove(world); world.traverse(o => { if (o.geometry && o.geometry !== haloGeo) o.geometry.dispose(); }); }
  world = new T.Group(); scene.add(world); grid = new Uint8Array(N * N); fuses = []; bulbs = [];
  const st = [[1, 1]]; grid[N + 1] = 1;
  while (st.length) { const [x, z] = st[st.length - 1], o = DIR.filter(([a, b]) => x + 2 * a > 0 && x + 2 * a < N - 1 && z + 2 * b > 0 && z + 2 * b < N - 1 && !at(x + 2 * a, z + 2 * b)); if (!o.length) { st.pop(); continue; } const [a, b] = pick(o); grid[(z + b) * N + x + a] = grid[(z + 2 * b) * N + x + 2 * a] = 1; st.push([x + 2 * a, z + 2 * b]); }
  for (let i = 0; i < 4; i++) { const X = 3 + 2 * (rnd() * 5 | 0), Z = 3 + 2 * (rnd() * 5 | 0); for (let z = 0; z < 3; z++) for (let x = 0; x < 3; x++) grid[(Z + z) * N + X + x] = 1; }
  for (let z = 1; z < N - 1; z++) for (let x = 1; x < N - 1; x++) if (!at(x, z) && (x + z) % 2 && rnd() < .17) grid[z * N + x] = 1; // loops, so you can escape
  start = [1, 1]; const open = []; for (let z = 0; z < N; z++) for (let x = 0; x < N; x++) if (at(x, z)) open.push([x, z]);
  const walls = []; for (let z = 0; z < N; z++) for (let x = 0; x < N; x++) if (!at(x, z) && [-1, 0, 1].some(a => [-1, 0, 1].some(b => x + a >= 0 && x + a < N && z + b >= 0 && z + b < N && at(x + a, z + b)))) walls.push([x, z]);
  const im = new T.InstancedMesh(new T.BoxGeometry(C, H, C), wallM, walls.length), M = new T.Matrix4(); walls.forEach(([x, z], i) => im.setMatrixAt(i, M.makeTranslation(mid(x), H / 2, mid(z)))); im.castShadow = im.receiveShadow = true; im.frustumCulled = false; world.add(im);
  const L = N * C; for (const [y, r, m] of [[0, -1, floorM], [H, 1, ceilM]]) { const p = new T.Mesh(new T.PlaneGeometry(L, L), m); p.rotation.x = r * Math.PI / 2; p.position.set(L / 2, y, L / 2); p.receiveShadow = true; world.add(p); }
  const d0 = flow(...start), far = open.slice().sort((a, b) => d0[b[1] * N + b[0]] - d0[a[1] * N + a[0]]);
  exit = far.find(([x, z]) => z === N - 2 || x === N - 2) || far[0];
  const used = [exit]; // fuses: spread out, never beside the start
  for (let gap = 8; fuses.length < NEED; gap--) for (const c of open.slice().sort(() => rnd() - .5)) { if (fuses.length >= NEED) break; if (d0[c[1] * N + c[0]] < (fuses.length ? 8 : 5) || (!fuses.length && d0[c[1] * N + c[0]] > 9) || used.some(u => Math.abs(u[0] - c[0]) + Math.abs(u[1] - c[1]) < gap)) continue; used.push(c); addFuse(...c); }
  // exit door against an outer wall
  const [ex, ez] = exit, g = new T.Group(), side = ez === N - 2 ? 0 : Math.PI / 2; g.position.set(mid(ex) + (side ? C / 2 - .06 : 0), 0, mid(ez) + (side ? 0 : C / 2 - .06)); g.rotation.y = side; world.add(g);
  box(g, 1.7, 2.6, .1, 0, 1.3, 0, darkWood); box(g, 1.35, 2.35, .14, 0, 1.18, 0, iron); for (const y of [.5, 1.2, 1.9]) box(g, 1.35, .08, .2, 0, y, 0, darkWood);
  exit.lamp = new T.Mesh(new T.BoxGeometry(.5, .14, .1), new T.MeshBasicMaterial({ color: 0xff2a1a })); exit.lamp.position.set(0, 2.72, -.06); g.add(exit.lamp); exit.halo = halo(0xff2a1a, 1.6); exit.halo.position.set(0, 2.72, -.2); g.add(exit.halo);
  // furniture, lamps, pictures and warnings
  const words = ['IT HEARS YOU RUN', 'PUT OUT THE LIGHT', 'FIVE FUSES', 'DON\'T LOOK BACK', 'IT WAS HERE FIRST', 'HE SAID ONE SECOND'];
  for (const [x, z] of open) {
    const w = DIR.filter(([a, b]) => !at(x + a, z + b)), X = mid(x), Z = mid(z), busy = used.some(u => u[0] === x && u[1] === z) || (x < 3 && z < 3);
    if (!w.length) continue; const [a, b] = pick(w), ry = Math.atan2(-a, -b), slot = new T.Group(); slot.position.set(X + a * C / 2, 0, Z + b * C / 2); slot.rotation.y = ry; // slot faces into the room (+z)
    const r = rnd();
    if (r < .16) { const s = pick(words), t = paint(512, 256, gg => { gg.font = '64px "Pirata One",serif'; gg.textAlign = 'center'; gg.fillStyle = '#6e0c07'; const p = s.split(' '), h = Math.ceil(p.length / 2); gg.fillText(p.slice(0, h).join(' '), 256, 90); gg.fillText(p.slice(h).join(' '), 256, 165); for (let i = 0; i < 12; i++) gg.fillRect(120 + rnd() * 270, 150, 3, 20 + rnd() * 70); }); const m = new T.Mesh(new T.PlaneGeometry(2.3, 1.15), new T.MeshStandardMaterial({ map: t, transparent: true, polygonOffset: true, polygonOffsetFactor: -2 })); m.position.set(0, 1.65, .012); slot.add(m); }
    else if (r < .4) { const t = paint(128, 168, (gg, W, Hh) => { gg.fillStyle = '#1e1a14'; gg.fillRect(0, 0, W, Hh); grime(gg, W, Hh, 8, '#4a3a2255'); gg.fillStyle = '#0b0907'; gg.beginPath(); gg.ellipse(64, 180, 52, 70, 0, 0, 7); gg.fill(); gg.fillStyle = '#7f715c'; gg.beginPath(); gg.ellipse(64, 78, 21, 30, 0, 0, 7); gg.fill(); gg.fillStyle = '#050302'; for (const e of [55, 73]) { gg.beginPath(); gg.ellipse(e, 72, 5.5, 8, 0, 0, 7); gg.fill(); } gg.fillRect(54, 92, 20, 3 + rnd() * 10); }); const f = new T.Group(); f.position.set(0, 1.75, .04); f.rotation.z = (rnd() - .5) * .25; box(f, .86, 1.1, .06, 0, 0, 0, darkWood); const m = new T.Mesh(new T.PlaneGeometry(.7, .94), std({ map: t, roughness: .5 })); m.position.z = .035; f.add(m); slot.add(f); }
    if (!busy && rnd() < .32) {
      const k = rnd();
      if (k < .45) { box(slot, 1.1, .06, .42, 0, .8, .27, wood); for (const sx of [-.48, .48]) for (const sz of [.1, .43]) box(slot, .06, .78, .06, sx, .39, sz, darkWood); for (let i = 0; i < 3; i++) { const c = new T.Mesh(new T.CylinderGeometry(.028, .032, .1 + rnd() * .14, 8), wax); c.position.set(-.3 + i * .25, .89, .22 + rnd() * .1); slot.add(c); } }
      else if (k < .75) { const s = .5 + rnd() * .2, c = box(slot, s, s, s, (rnd() - .5) * 1.2, s / 2, .4, wood); c.rotation.y = rnd(); if (rnd() < .5) box(slot, .36, .36, .36, c.position.x, s + .18, .4, darkWood).rotation.y = rnd() * 2; }
      else { const c = new T.Group(); c.position.set(0, .24, .5); c.rotation.set(Math.PI / 2, 0, rnd() * 6); box(c, .46, .05, .46, 0, .45, 0, wood); box(c, .46, .6, .05, 0, .75, -.2, wood); for (const sx of [-.2, .2]) for (const sz of [-.2, .2]) box(c, .05, .45, .05, sx, .22, sz, darkWood); slot.add(c); }
    }
    world.add(slot);
    if (!bulbs.some(v => Math.hypot(v.x - X, v.z - Z) < 11) && !(x < 2 && z < 2) && rnd() < .5) { const cord = new T.Mesh(new T.CylinderGeometry(.008, .008, .55), iron); cord.position.set(X, H - .27, Z); const b2 = new T.Mesh(new T.SphereGeometry(.06, 10, 8), bulbM); b2.position.set(X, H - .58, Z); const h = halo(0xff9a4a, 1.3); h.position.copy(b2.position); world.add(cord, b2, h); bulbs.push({ x: X, z: Z, h, k: rnd() * 99 }); }
  }
}
const haloGeo = new T.Sprite().geometry;
function addFuse(x, z) { const g = new T.Group(); g.position.set(mid(x), 0, mid(z)); box(g, .44, .8, .44, 0, .4, 0, darkWood); const f = new T.Group(); f.position.y = 1.08; const c = new T.Mesh(new T.CylinderGeometry(.06, .06, .24, 14), fuseM); f.add(c); for (const y of [-.14, .14]) { const k = new T.Mesh(new T.CylinderGeometry(.07, .07, .06, 14), iron); k.position.y = y; f.add(k); } f.add(halo(0xff7b2e, 1.1)); f.rotation.z = .4; g.add(f); world.add(g); fuses.push({ x: mid(x), z: mid(z), f, got: false }); }

// ---------- state
const P = { x: 0, z: 0, yaw: 0, pitch: 0, stam: 1, tired: false, light: true, bob: 0, speed: 0 }, B = { x: 0, z: 0, yaw: 0, mode: 'roam', goal: null, lost: 0, speed: 0, jaw: 0, think: 0, growl: 4, grace: 14 };
const G = { mode: 'menu', time: 0, run: 0, got: 0, scare: 0, freezeBeast: false }, I = { f: 0, s: 0, run: false };
let snd = null, drone = null, heart = 0, sayT = 0;
const play = (n, ...a) => { if (snd) snd[n](...a); }, say = (s, t = 3.5) => { $('say').textContent = s; $('say').style.opacity = 1; sayT = t; };
const sees = (ax, az, bx, bz) => { const d = Math.hypot(bx - ax, bz - az), n = Math.ceil(d / .25); for (let i = 1; i < n; i++) if (!at(cell(ax + (bx - ax) * i / n), cell(az + (bz - az) * i / n))) return false; return true; };
const hud = () => { $('fuses').innerHTML = Array.from({ length: NEED }, (_, i) => `<i class="${i < G.got ? 'on' : ''}"></i>`).join(''); $('goal').textContent = G.got < NEED ? `Fuses ${G.got} of ${NEED}` : 'The door has power. Get out!'; };
function reset() {
  build(); Object.assign(P, { x: mid(1), z: mid(1), yaw: at(2, 1) ? -Math.PI / 2 : Math.PI, pitch: 0, stam: 1, tired: false, light: true });
  const d = flow(...start), c = pick(Array.from({ length: N * N }, (_, i) => i).filter(i => d[i] > 15)); Object.assign(B, { x: mid(c % N), z: mid(c / N | 0), mode: 'roam', goal: null, lost: 0, speed: 0, jaw: 0, think: 0, growl: 4, grace: 14 });
  Object.assign(G, { time: 0, got: 0, scare: 0 }); scareLight.intensity = 0; $('flash').style.opacity = 0; $('arrow').style.display = 'none'; hud();
}
const bump = (o, dx, dz, r) => { const ok = (x, z) => at(cell(x - r), cell(z - r)) && at(cell(x + r), cell(z - r)) && at(cell(x - r), cell(z + r)) && at(cell(x + r), cell(z + r)); if (ok(o.x + dx, o.z)) o.x += dx; if (ok(o.x, o.z + dz)) o.z += dz; };
const turn = (a, b, k) => a + Math.atan2(Math.sin(b - a), Math.cos(b - a)) * k;

function stepPlayer(dt) {
  const moving = Math.hypot(I.f, I.s) > .1; if (P.tired && P.stam > .35) P.tired = false;
  const running = moving && I.run && !P.tired; P.stam = clamp(P.stam + (running ? -dt / 4.5 : dt / 7), 0, 1); if (P.stam <= 0) P.tired = true;
  const v = running ? 4.5 : 2.5; P.speed = moving ? v : 0;
  if (moving) { const l = Math.max(1, Math.hypot(I.f, I.s)), sn = Math.sin(P.yaw), cs = Math.cos(P.yaw), f = I.f / l, s = I.s / l; bump(P, (-sn * f + cs * s) * v * dt, (-cs * f - sn * s) * v * dt, .34); const o = P.bob; P.bob += dt * v * 1.75; if (Math.floor(o / Math.PI) !== Math.floor(P.bob / Math.PI)) play('step', running ? .3 : .16); }
  for (const f of fuses) if (!f.got && Math.hypot(f.x - P.x, f.z - P.z) < 1.15) { f.got = true; f.f.visible = false; G.got++; hud(); play('pickup'); if (G.got === NEED) { play('power'); exit.lamp.material.color.set(0x5cff80); exit.halo.material.color.set(0x5cff80); say('The door has power. Run!', 5); B.goal = [cell(P.x), cell(P.z)]; B.mode = 'hunt'; } else say(['', 'One fuse. Something heard you.', 'Two. It is closer now.', 'Three. Do not run unless you must.', 'Four. One more.'][G.got]); }
  if (Math.hypot(mid(exit[0]) - P.x, mid(exit[1]) - P.z) < 1.5) { if (G.got === NEED) end(true); else if (sayT <= 0) say(`The door needs ${NEED - G.got} more fuse${NEED - G.got > 1 ? 's' : ''}.`, 2); }
}
function stepBeast(dt) {
  const d = Math.hypot(P.x - B.x, P.z - B.z), los = d < 16 && sees(B.x, B.z, P.x, P.z); B.grace -= dt; B.think -= dt; B.growl -= dt;
  const spot = B.grace < 0 && los && d < (P.light ? 13 : 4.5), hear = B.grace < 0 && P.speed > 3 && d < 13;
  if (spot) { if (B.mode !== 'chase') { play('growl', .7); say('RUN', 1.5); } B.mode = 'chase'; B.lost = 0; B.goal = [cell(P.x), cell(P.z)]; }
  else if (B.mode === 'chase') { B.lost += dt; if (B.lost < 1.2) B.goal = [cell(P.x), cell(P.z)]; if (B.lost > 5) { B.mode = 'hunt'; } }
  else if (hear) { B.mode = 'hunt'; B.goal = [cell(P.x), cell(P.z)]; }
  const cx = cell(B.x), cz = cell(B.z);
  if (!B.goal || (B.goal[0] === cx && B.goal[1] === cz && !spot)) { B.mode = 'roam'; const f = flow(cell(P.x), cell(P.z)), near = rnd() < .4 ? 99 : 13 - G.got, o = []; /* sometimes it wanders off, so hiding works */ for (let i = 0; i < N * N; i++) if (f[i] >= 2 && f[i] < near) o.push(i); const c = pick(o); B.goal = [c % N, c / N | 0]; }
  const want = B.mode === 'chase' ? 3.55 + .1 * G.got : B.mode === 'hunt' ? 2.5 : 1.5; B.speed += (want - B.speed) * Math.min(1, dt * 2.5);
  let tx, tz; if (los && B.mode === 'chase' && d < 5) { tx = P.x; tz = P.z; } else { const f = flow(...B.goal); let b = f[cz * N + cx], n = [cx, cz]; for (const [a, c] of DIR) { const v = f[(cz + c) * N + cx + a]; if (at(cx + a, cz + c) && v >= 0 && v < b) { b = v; n = [cx + a, cz + c]; } } tx = mid(n[0]); tz = mid(n[1]); }
  const l = Math.hypot(tx - B.x, tz - B.z); if (l > .05) { B.x += (tx - B.x) / l * Math.min(l, B.speed * dt); B.z += (tz - B.z) / l * Math.min(l, B.speed * dt); B.yaw = turn(B.yaw, Math.atan2(tx - B.x, tz - B.z), Math.min(1, dt * 6)); }
  B.jaw += ((B.mode === 'chase' ? .7 : .1) - B.jaw) * dt * 4;
  if (B.growl < 0) { B.growl = B.mode === 'chase' ? 2.2 : 5 + rnd() * 6; play('growl', clamp(.75 - d / 26, .04, .6)); }
  if (d < 1.25 && los) catchPlayer(); return d;
}
function catchPlayer() { G.mode = 'scare'; G.scare = 0; $('say').style.opacity = 0; play('scream', .9); if (drone) drone.value = 0; }
function end(won) {
  const t = G.time; G.mode = 'menu'; document.body.classList.remove('play'); if (document.exitPointerLock) document.exitPointerLock();
  let best = null; try { best = +localStorage.getItem('murkhide-best') || null; if (won && (!best || t < best)) localStorage.setItem('murkhide-best', best = t); } catch (e) { }
  const f = s => `${s / 60 | 0}:${String(s % 60 | 0).padStart(2, '0')}`;
  $('title').textContent = won ? 'You got out' : 'It found you'; $('sub').textContent = won ? `Out in ${f(t)}.${best ? ` Best ${f(best)}.` : ''} Behind you, the house goes quiet.` : `You had ${G.got} of ${NEED} fuses after ${f(t)}. The house will be different next time.`; $('go').textContent = won ? 'Go back in' : 'Try again'; G.fresh = true; if (!FILM) $('go').focus();
}

// ---------- one frame
const v3 = new T.Vector3(), look = new T.Matrix4(), qt = new T.Quaternion();
function step(dt) {
  G.run += dt; let d = 99;
  if (G.mode === 'play') {
    G.time += dt; if (!G.freezeBeast) d = stepBeast(dt); else d = Math.hypot(P.x - B.x, P.z - B.z); if (G.mode === 'play') stepPlayer(dt);
    heart -= dt; if (d < 13 && heart < 0) { heart = .38 + d * .05; play('heart', clamp(.9 - d / 15, .1, .8)); }
    if (rnd() < dt * .05) play('creak', .06); if (sayT > 0 && (sayT -= dt) <= 0) $('say').style.opacity = 0;
    $('danger').style.opacity = clamp(.6 - d / 13, 0, .5); $('stam').style.opacity = P.stam < .99 ? 1 : 0; $('stam').firstElementChild.style.width = P.stam * 100 + '%';
    if (G.got === NEED) { $('arrow').style.display = 'block'; $('arrow').style.transform = `rotate(${P.yaw - Math.atan2(P.x - mid(exit[0]), P.z - mid(exit[1]))}rad)`; }
  }
  if (G.mode === 'play') { const b = P.speed ? 1 : 0; cam.position.set(P.x, EYE + Math.sin(P.bob * 2) * .035 * b, P.z); cam.rotation.set(P.pitch, P.yaw, Math.sin(P.bob) * .006 * b); }
  if (G.mode === 'menu') menuShot();
  beast.position.set(B.x, 0, B.z); beast.rotation.y = B.yaw; beast.userData.pose(G.run, dt, G.mode === 'menu' ? 0 : B.speed, B.jaw);
  if (G.mode === 'scare') {
    G.scare += dt; const s = G.scare, k = Math.min(1, s / .16); beast.userData.pose(G.run, dt, 0, .5 + .45 * Math.min(1, s / .25)); B.yaw = Math.atan2(P.x - B.x, P.z - B.z); beast.rotation.y = B.yaw;
    const gap = 1.82 - .3 * Math.min(1, s / .9); beast.position.set(P.x - Math.sin(B.yaw) * gap, -.12 + .06 * k, P.z - Math.cos(B.yaw) * gap); beast.updateMatrixWorld(true);
    beast.userData.head.getWorldPosition(v3); v3.x += Math.sin(B.yaw) * .4; v3.z += Math.cos(B.yaw) * .4; v3.y -= .02; cam.position.set(P.x, EYE + .1, P.z); qt.setFromRotationMatrix(look.lookAt(cam.position, v3, cam.up)); cam.quaternion.slerp(qt, k);
    const a = .03 * (1 - s / 2); cam.rotation.x += (rnd() - .5) * a; cam.rotation.y += (rnd() - .5) * a; cam.rotation.z += (rnd() - .5) * a * 2;
    scareLight.intensity = .55 + rnd() * .5; $('danger').style.opacity = .45; $('flash').style.opacity = clamp((s - 1.25) / .35, 0, 1); if (s > 2.1) { scareLight.intensity = 0; $('danger').style.opacity = 0; if (!FILM) end(false); else G.mode = 'over'; }
  }
  // flickering lamps follow the nearest bulbs
  bulbs.sort((a, b) => Math.hypot(a.x - cam.position.x, a.z - cam.position.z) - Math.hypot(b.x - cam.position.x, b.z - cam.position.z));
  const flick = k => { const n = Math.sin(G.run * 13 + k) * Math.sin(G.run * 7.3 + k * 2) + Math.sin(G.run * 31 + k); return n > 1.25 ? .15 : .85 + .15 * n; };
  bulbs.forEach(b => b.h.material.opacity = .55 * flick(b.k)); lamps.forEach((l, i) => { const b = bulbs[i]; if (b) { l.position.set(b.x, H - .7, b.z); l.intensity = 1.5 * flick(b.k); } });
  torch.intensity = G.mode === 'scare' ? .5 + rnd() * .35 : P.light ? 3.4 * (G.mode === 'play' && d < 6 && rnd() < .22 ? .25 : 1) : 0;
  for (const f of fuses) { f.f.rotation.y += dt * 1.6; f.f.position.y = 1.08 + Math.sin(G.run * 2 + f.x) * .05; }
  if (!G.blind) gl.render(scene, cam);
}
// title screen: Murkhide waiting in the longest corridor
let shot = null;
function menuShot() {
  if (!shot) { let L = 0; for (let z = 1; z < N - 1; z++) for (let x = 1; x < N - 1; x++) for (const [a, b] of DIR) { let n = 0; while (at(x + a * n, z + b * n)) n++; if (n > L) { L = n; shot = { x: mid(x), z: mid(z), a, b }; } } }
  const s = shot, portrait = innerWidth < innerHeight, off = portrait ? 0 : -.42, yaw = Math.atan2(-s.a, -s.b); B.x = s.x + s.a * 3.3; B.z = s.z + s.b * 3.3; B.yaw = Math.atan2(-s.a, -s.b); B.jaw = .25 + .2 * Math.sin(G.run * .9); P.light = true;
  cam.position.set(s.x, 1.35, s.z); cam.rotation.set(portrait ? -.02 : .06, yaw - off + .02 * Math.sin(G.run * .4), 0);
}
function begin() {
  if (!snd && !FILM) { try { const A = new (window.AudioContext || window.webkitAudioContext)(), m = A.createGain(), c = A.createDynamicsCompressor(); m.gain.value = .9; m.connect(c); c.connect(A.destination); snd = SFX.make(A, m); drone = snd.ambience(); snd.ctx = A; } catch (e) { } }
  if (snd && snd.ctx) snd.ctx.resume(); if (G.mode === 'menu') { reset(); shot = null; say('Find the fuses. Stay quiet.', 4); } if (drone) drone.value = .3;
  G.mode = 'play'; document.body.classList.add('play'); view.focus(); lock();
}
const lock = () => { if (touch || FILM || !view.requestPointerLock) return; try { const p = view.requestPointerLock(); if (p && p.catch) p.catch(() => { }); } catch (e) { } };
function pause() { if (G.mode !== 'play') return; G.mode = 'pause'; if (document.pointerLockElement) document.exitPointerLock(); I.f = I.s = 0; I.run = false; for (const k in keys) keys[k] = 0; document.body.classList.remove('play'); $('title').textContent = 'Paused'; $('sub').textContent = `You have ${G.got} of ${NEED} fuses. It is still in there.`; $('go').textContent = 'Keep going'; if (drone) drone.value = .05; }

// ---------- input
const keys = {}; let touch = matchMedia('(pointer:coarse)').matches, drag = null, mv = null; if (touch) document.body.classList.add('hastouch');
if (touch) $('keys').textContent = 'Left thumb moves, right thumb looks. Hold Run to run and tap Light to go dark. It hears running and sees your light. Loud jumpscares and flickering light: headphones on, if you dare.';
const read = () => { const k = (...c) => c.some(x => keys[x]) ? 1 : 0; I.f = k('KeyW', 'ArrowUp') - k('KeyS', 'ArrowDown'); I.s = k('KeyD', 'ArrowRight') - k('KeyA', 'ArrowLeft'); I.run = !!k('ShiftLeft', 'ShiftRight'); };
const light = () => { P.light = !P.light; play('click'); }, turnBy = (dx, dy, k) => { P.yaw -= dx * k; P.pitch = clamp(P.pitch - dy * k, -1.2, 1.2); };
addEventListener('keydown', e => { if (G.mode !== 'play') return; if (e.code === 'Escape' || e.code === 'KeyP') return pause(); if (e.code === 'KeyF' && !e.repeat) light(); keys[e.code] = 1; read(); if (/^(Arrow|Space)/.test(e.code)) e.preventDefault(); });
addEventListener('keyup', e => { if (G.mode !== 'play') return; keys[e.code] = 0; read(); });
addEventListener('blur', () => { if (!FILM) pause(); }); document.addEventListener('pointerlockchange', () => { if (!document.pointerLockElement && !touch) pause(); });
addEventListener('mousemove', e => { if (G.mode !== 'play' || touch) return; if (document.pointerLockElement || e.buttons) turnBy(e.movementX, e.movementY, .0023); });
view.addEventListener('pointerdown', e => { if (G.mode !== 'play') return; if (e.pointerType !== 'touch') { if (!document.pointerLockElement) lock(); return; } if (!touch) { touch = true; document.body.classList.add('hastouch'); } if (e.clientX < innerWidth * .45 && !mv) { mv = { id: e.pointerId, x: e.clientX, y: e.clientY }; $('stick').style.cssText = `display:block;left:${mv.x}px;top:${mv.y}px`; $('stick').firstElementChild.style.transform = ''; } else if (!drag) drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; });
addEventListener('pointermove', e => { if (mv && e.pointerId === mv.id) { let x = (e.clientX - mv.x) / 50, y = (e.clientY - mv.y) / 50; const l = Math.max(1, Math.hypot(x, y)); I.s = x / l; I.f = -y / l; $('stick').firstElementChild.style.transform = `translate(${I.s * 38}px,${-I.f * 38}px)`; } if (drag && e.pointerId === drag.id) { turnBy(e.clientX - drag.x, e.clientY - drag.y, .0055); drag.x = e.clientX; drag.y = e.clientY; } });
for (const n of ['pointerup', 'pointercancel']) addEventListener(n, e => { if (mv && e.pointerId === mv.id) { mv = null; I.f = I.s = 0; $('stick').style.display = 'none'; } if (drag && e.pointerId === drag.id) drag = null; });
$('bRun').addEventListener('pointerdown', () => I.run = true); for (const n of ['pointerup', 'pointerleave', 'pointercancel']) $('bRun').addEventListener(n, () => I.run = false); $('bLight').addEventListener('click', light);
$('go').onclick = begin; const vid = document.querySelector('#film video'); $('watch').onclick = () => { $('film').style.display = 'flex'; vid.play().catch(() => { }); }; $('shut').onclick = () => { vid.pause(); $('film').style.display = 'none'; };

reset(); hud(); $('go').textContent = 'Enter the house';
window.GAME = { G, P, B, I, step, begin, reset, flow, at, mid, cell, N, C, sees, catchPlayer, get fuses() { return fuses; }, get exit() { return exit; }, get bulbs() { return bulbs; }, set snd(v) { snd = v; }, set seed(v) { seed = v; }, end, scene, cam, beast };
if (!FILM) { let last = 0; const loop = t => { requestAnimationFrame(loop); const dt = Math.min(.05, (t - last) / 1000 || 0); last = t; if (G.mode !== 'pause') step(dt); }; requestAnimationFrame(loop); }
}
