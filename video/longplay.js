// Ten minutes of the man playing the real game. Loaded into the game's own page by longplay-render.js.
// LP.to(frame) replays the session up to a frame (the game is deterministic); LP.paint() adds cameras and captions.
window.LP = (() => {
  const FPS = 24, END = 600, RUNS = [[39, 0], [211, 1], [143, 1], [186, 1], [241, 1], [120, 1]], { G, P, B } = GAME, INTRO = 14; // [house, careful?]
  let frame = 0, run = -1, wait = 0, over = false, won = 0, slow = null, mx = 0, my = 0, relax = 0; const sounds = [], tries = [];
  GAME.snd = new Proxy({}, { get: (_, n) => n === "ctx" ? undefined : (...a) => sounds.push([n, +(frame / FPS).toFixed(3), ...a]) }); GAME.onclick = () => sounds.push(['click', frame / FPS]);
  const go = () => { run++; tries.push(frame / FPS); PLAYER.start(...RUNS[run]); };
  function tick() {
    const t = frame / FPS; PLAYER.t = t;
    if (run < 0 && t >= INTRO) go();
    if (G.mode === 'over') { GAME.end(false); document.getElementById('flash').style.opacity = 0; wait = t + 5; over = true; }
    if (over && t >= wait) { over = false; go(); }
    const was = G.mode; PLAYER.step(1 / FPS); PLAYER.t = t; GAME.step(1 / FPS);
    if (was === 'play' && G.mode === 'scare') PLAYER.E.push([t, 'death', G.got]); if (was === 'play' && G.mode === 'menu') { won = t; PLAYER.E.push([t, 'win']); }
    if (slow === null) slow = P.yaw; const turn = P.yaw - slow; slow += turn * .09; mx += (Math.max(-105, Math.min(105, -turn * 75)) - mx) * .35; my = Math.sin(t * 2.3) * 7 * (P.speed ? 1 : .3); relax = G.mode === 'scare' || over && t < wait - 2 ? 1 : Math.max(0, relax - .05); frame++;
  }
  function paint() {
    const t = (frame - 1) / FPS, scare = G.mode === 'scare', sc = scare ? 1 : over ? Math.max(.25, 1 - (t - wait + 5) / 2.5) : G.mode === 'play' ? PLAYER.scared : 0;
    g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, 1280, 720); g.scale(2 / 3, 2 / 3);
    cams(t, sc, { jx: mx, jy: my, off: ease(relax), hands: scare || sc > .96 && Math.sin(t * .8) > .6 && G.mode !== 'play', happy: won ? 1 : 0, man: { tilt: sc > .3 ? 0 : .05 * Math.sin(t * .6), ly: won ? 0 : 2, lx: sc > .3 ? -4 : 4 + 5 * Math.sin(t * .37) } });
    g.save(); g.translate(1800, 1052); g.scale(.5, .5); buddy(t, { wave: won || over || t < 6 ? 1 : 0, happy: (won || over) && !talking('cl', t), lk: -6, hop: won ? Math.abs(Math.sin(t * 5)) * 30 : 0 }); g.restore();
    g.font = '800 27px Nunito'; g.textAlign = 'right'; g.fillStyle = '#e9dfcc'; g.shadowColor = '#000'; g.shadowBlur = 8; g.fillText(`${run < 0 ? '' : `Try ${run + 1}    `}${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')}`, 1690, 1046); g.shadowBlur = 0;
    const k = Object.keys(TL.say).find(k => t >= TL.say[k] - .05 && t < TL.say[k] + LINES[k].dur + .3); if (k) { g.font = '900 50px Nunito'; g.textAlign = 'center'; g.lineJoin = 'round'; g.lineWidth = 13; g.strokeStyle = '#0b0a10'; g.strokeText(LINES[k].cap, 860, 985); g.fillStyle = LINES[k].who === 'cl' ? '#ffad83' : '#fff'; g.fillText(LINES[k].cap, 860, 985); } g.textAlign = 'left';
  }
  return { FPS, END, sounds, tries, E: PLAYER.E, get frame() { return frame; }, get info() { return [G.mode, G.got, run, won]; }, paint, set cast([l, s]) { LINES = l; TL.say = s; }, to(n) { G.blind = true; while (frame < n - 1) tick(); G.blind = false; tick(); } };
})();
