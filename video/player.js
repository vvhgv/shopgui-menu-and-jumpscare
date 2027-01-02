// A player for the real game that moves and looks about like a person. PLAYER.step(dt) runs before each GAME.step(dt).
window.PLAYER = (() => {
  const { P, B, G, I, N } = GAME, D = [[1, 0], [-1, 0], [0, 1], [0, -1]], wrap = a => Math.atan2(Math.sin(a), Math.cos(a));
  let s, seed = 1; const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
  const E = []; // things that happened: [time, name, extra]
  const note = (n, x) => E.push([S.t, n, x]);
  const S = { t: 0, E, scared: 0, hide: false };
  function start(sd, care) { GAME.seed = sd; seed = sd * 7919 % 2147483646 + 1; s = { care, cell: null, next: null, vy: 0, stop: 0, glance: 0, gt: 2, hideT: 0, got: 0, mode: 'roam', seen: -9, startle: 0, calm: 0, keep: 0 }; S.hide = false; GAME.begin(); note('start'); }
  function step(dt) {
    S.t += dt; if (G.mode !== 'play') { I.f = I.s = 0; I.run = false; return; }
    const cx = GAME.cell(P.x), cz = GAME.cell(P.z), k = cz * N + cx, mon = GAME.flow(GAME.cell(B.x), GAME.cell(B.z)), d = mon[k], real = Math.hypot(P.x - B.x, P.z - B.z), los = real < 15 && GAME.sees(P.x, P.z, B.x, B.z);
    const toB = Math.atan2(P.x - B.x, P.z - B.z), chased = B.mode === 'chase', visible = los && (Math.abs(wrap(toB - P.yaw)) < .7 || real < 4) && (P.light || real < 7);
    if (visible && S.t - s.seen > 14) { note('see', real); s.startle = .55; } if (visible) s.seen = S.t;
    if (chased && s.mode !== 'chase') note('chase'); if (!chased && s.mode === 'chase') note('safe'); s.mode = B.mode;
    if (G.got !== s.got) { s.got = G.got; note('fuse', G.got); s.cell = null; }
    const danger = s.care ? d < 7 && (los || d < 5) : chased && d < 4;
    if (danger && !chased && !los) { s.hideT += dt; } else if (!danger) s.hideT = Math.max(0, s.hideT - dt * .5);
    const hide = s.care && danger && !chased && s.hideT < 7; s.keep -= dt; if (hide !== S.hide && (s.keep <= 0 || chased)) { if (hide) note('hide'); S.hide = hide; s.keep = 2.2; }
    const wantLight = !(s.care && (S.hide || (chased && !los && d > 3))); if (P.light !== wantLight) { P.light = wantLight; if (GAME.onclick) GAME.onclick(); }
    // where to go: the nearest fuse or the door, unless it is close
    if (s.cell !== k || (s.think -= dt) < 0) {
      s.cell = k; s.think = .6; const me = GAME.flow(cx, cz), goals = G.got === 5 ? [GAME.exit] : GAME.fuses.filter(f => !f.got).map(f => [GAME.cell(f.x), GAME.cell(f.z)]); goals.sort((a, b) => me[a[1] * N + a[0]] - me[b[1] * N + b[0]]);
      const f = GAME.flow(...goals[0]), flee = (chased && d < 9) || (danger && s.hideT < 7); let best = 1e9; s.next = [cx, cz]; s.f = f;
      for (const [a, c] of [[0, 0], ...D]) { const x = cx + a, z = cz + c; if (!GAME.at(x, z)) continue; const q = z * N + x; let exits = 0; for (const [m, n] of D) if (GAME.at(x + m, z + n)) exits++; const v = flee ? f[q] * .5 - mon[q] * 3 + (exits < 2 ? 4 : 0) : f[q]; if (v < best) { best = v; s.next = [x, z]; } }
    }
    const last = f => GAME.fuses.find(u => !u.got && Math.hypot(u.x - P.x, u.z - P.z) < 3.2 && GAME.sees(P.x, P.z, u.x, u.z)), near = last();
    let tx = GAME.mid(s.next[0]), tz = GAME.mid(s.next[1]); if (near && !danger) { tx = near.x; tz = near.z; }
    let mx = tx - P.x, mz = tz - P.z; const ml = Math.hypot(mx, mz), head = ml > .15 ? Math.atan2(-mx, -mz) : P.yaw;
    // stop now and then to listen and look round
    if (!danger && !chased) { s.calm += dt; if (s.stop <= 0 && s.calm > 5 && rnd() < dt * .11) { s.stop = 1.2 + rnd() * 2.2; s.calm = 0; } } else s.stop = 0; s.stop -= dt; s.startle -= dt;
    if ((s.gt -= dt) < 0) { s.gt = .8 + rnd() * 2; s.glance = (rnd() - .5) * (s.stop > 0 ? 2.6 : .8); }
    const go = ml > .12 && s.stop <= 0 && s.startle <= 0, run = chased || (s.care && los && d < 8 && P.light);
    // look where he is going, a little ahead; look back at it when it is startling
    let want = head + s.glance * (chased ? .25 : 1); if (s.startle > 0) want = toB; else if (near && !danger) want = head;
    s.vy += (wrap(want - P.yaw) * (chased || s.startle > 0 ? 60 : 22) - s.vy * (chased || s.startle > 0 ? 13 : 8)) * dt; P.yaw += s.vy * dt;
    P.pitch += ((near && !danger ? -.22 : -.03 + .05 * Math.sin(S.t * .7)) - P.pitch) * dt * 3;
    const a = head - P.yaw; I.f = go ? Math.cos(a) * (ml < .4 ? .6 : .92) : 0; I.s = go ? -Math.sin(a) * (ml < .4 ? .6 : .92) : 0; I.run = run && go;
    S.scared = Math.max(0, Math.min(1, S.scared + dt * (chased || visible && real < 11 ? 3 : d < 6 ? (.45 - S.scared) * 2 : -.45)));
  }
  return Object.assign(S, { start, step, note });
})();
