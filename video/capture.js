// Plays the real game on a fixed script and saves it as frames, plus a log of the sounds it asked for.
const { chromium } = require('playwright'), fs = require('fs');
const URL = process.env.URL || 'http://localhost:8124/horror-game/index.html';
const open = async b => { const p = await b.newPage({ viewport: { width: 1280, height: 720 } }); p.on('pageerror', e => { console.log('ERR', e.message); process.exitCode = 1; }); await p.goto(URL + '?film=3'); await p.waitForFunction('window.GAME'); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(800); return p; };
const snap = (p, n, i) => p.screenshot({ path: `work/${n}_${String(i).padStart(4, '0')}.jpg`, type: 'jpeg', quality: 93 });
const jobs = {
  async menu(b) { const p = await open(b); for (let i = 0; i < 129; i++) { await p.evaluate(() => GAME.step(1 / 30)); await snap(p, 'menu', i); } await p.evaluate(() => document.querySelector('.menu').style.display = 'none'); await p.screenshot({ path: 'work/title.jpg', type: 'jpeg', quality: 94 }); },
  async build(b) { // wire frame, bare walls, paint, darkness, monster
    const p = await open(b); await p.evaluate(() => { const { scene, G, P, B } = GAME, T = THREE; document.querySelector('.menu').style.display = 'none'; GAME.step(.01); G.mode = 'pause'; window.W = { wire: new T.MeshBasicMaterial({ color: 0xff8a4a, wireframe: true }), clay: new T.MeshStandardMaterial({ color: 0x3f3b37, roughness: .9 }), sun: new T.HemisphereLight(0xffffff, 0x8a7a6a, 1), cam: GAME.cam.position.clone(), rot: GAME.cam.rotation.clone(), fog: scene.fog.density, tx: [] }; scene.add(W.sun); GAME.beast.traverse(o => o.isMesh && W.tx.push(o)); });
    for (let i = 0; i < 252; i++) { await p.evaluate(i => { const u = i / 30, { scene, cam, beast, B, G } = GAME; beast.visible = u > 6; scene.overrideMaterial = u < 1.5 ? W.wire : u < 2.4 ? W.clay : null; const day = 1 - Math.min(1, Math.max(0, (u - 4.2) / 1.5)); W.sun.intensity = day; scene.fog.density = W.fog * (1 - day * .9); cam.position.copy(W.cam); cam.position.y += .25 * day; const k = Math.max(0, 1 - u / 6); cam.rotation.set(W.rot.x, W.rot.y + .42 * Math.min(1, u / 6) * 0 + Math.sin(u * .5) * .05, 0); GAME.G.mode = 'hold'; B.jaw = u > 7 ? 1 : .2; if (u > 6) B.speed = 0; GAME.step(1 / 30); }, i); await snap(p, 'build', i); }
  },
  async game(b) {
    const p = await open(b); await p.evaluate(() => {
      const g = GAME, { P, B, G, I, N } = g; g.begin(); G.freezeBeast = true; window.LOG = []; window.F = 0; g.snd = new Proxy({}, { get: (_, n) => (...a) => LOG.push([n, F / 30, ...a]) });
      let best = null; for (let z = 1; z < N; z++) for (let x = 1; x < N; x++) for (const [a, c] of [[1, 0], [0, 1], [-1, 0], [0, -1]]) { let n = 0; while (g.at(x + a * n, z + c * n)) n++; if (!best || n > best.n) best = { n, x, z, a, c }; }
      window.R = best; const at = k => [g.mid(best.x) + best.a * 3 * k, g.mid(best.z) + best.c * 3 * k]; window.AT = at; [P.x, P.z] = at(.4); window.Y = Math.atan2(-best.a, -best.c); P.yaw = Y + .5;
      const f = g.fuses[0], side = .75; const [fx, fz] = at(3.1); f.x = fx - best.c * side; f.z = fz + best.a * side; f.f.parent.position.set(f.x, 0, f.z); for (const u of g.fuses.slice(1)) { if (Math.abs(u.x - fx) + Math.abs(u.z - fz) < 30) { u.f.parent.visible = false; u.x = u.z = -99; } } [B.x, B.z] = [-50, -50];
    }); console.log(JSON.stringify(await p.evaluate(() => R)));
    for (let i = 0; i < 474; i++) { await p.evaluate(i => {
      F = i; const u = i / 30, { P, B, G, I } = GAME, e = t => { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); }, R0 = Y + .5 * (1 - e(u / 1.2));
      if (G.mode === 'play') {
        // walk in, look around, take the fuse, hear it, see it, run, turn round
        I.f = u > .6 && u < 5.9 ? .62 : u > 10.9 && u < 13.3 ? 1 : 0; I.run = u > 10.9; let y = R0 + .32 * Math.sin(u * 1.5) * e((u - 1) / 1) * (1 - e((u - 3.6) / .6)), px = -.05;
        if (u > 3.6 && u < 6.6) { y += -.16 * e((u - 3.6) / .6) * (1 - e((u - 5.9) / .7)); px = -.16 * e((u - 3.6) / .6) * (1 - e((u - 5.9) / .7)) - .03; }
        if (u >= 6.6) y = Y + .9 * Math.sin((u - 6.6) * 2.2) * (1 - e((u - 8.2) / .5)); if (u > 10.4) y = Y + Math.PI * e((u - 10.4) / .5); if (u > 13.35) y = Y + Math.PI * (1 - e((u - 13.35) / .4)); P.yaw = y; P.pitch = px;
        if (u > 6.3 && u < 6.34) LOG.push(['growl', u, .7]);
        if (u > 8.2 && !window.M) { window.M = 1; [B.x, B.z] = AT(Math.min(R.n - 1, 8)); B.yaw = Y; B.yaw = Math.atan2(P.x - B.x, P.z - B.z); }
        if (u > 9.1 && u < 9.14) LOG.push(['growl', u, 1]); if (window.M) { B.jaw = u > 9.1 ? .9 : .1; B.speed = u > 9.4 ? 4 : 0; const d = Math.hypot(P.x - B.x, P.z - B.z), v = u > 9.4 ? (u < 13.3 ? 2.9 : 5) : 0; B.yaw = Math.atan2(P.x - B.x, P.z - B.z); if (d > 1.7) { B.x += (P.x - B.x) / d * v / 30; B.z += (P.z - B.z) / d * v / 30; } }
        if (u > 13.75) { const d = 1.7; B.x = P.x - Math.sin(Y) * d; B.z = P.z - Math.cos(Y) * d; } if (u > 13.85) GAME.catchPlayer();
      } GAME.step(1 / 30); }, i); await snap(p, 'game', i); }
    fs.writeFileSync('work/log.json', JSON.stringify(await p.evaluate(() => LOG)));
  }
};
(async () => { const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }); await jobs[process.argv[2]](b); await b.close(); })();
