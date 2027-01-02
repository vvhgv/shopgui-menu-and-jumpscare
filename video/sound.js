// Renders the game's own synthesised sounds, at the moments the footage needs them, to work/sfx.wav.
const { chromium } = require('playwright'), fs = require('fs');
(async () => {
  const b = await chromium.launch(), p = await b.newPage(); p.on('pageerror', e => { console.log('ERR', e.message); process.exitCode = 1; });
  await p.goto('http://localhost:8124/video/film.html'); await p.addScriptTag({ url: '../horror-game/sfx.js' });
  const log = JSON.parse(fs.readFileSync('work/log.json'));
  const b64 = await p.evaluate(async log => {
    const sr = 44100, ctx = new OfflineAudioContext(1, sr * TL.end, sr), at = 35.8, s = SFX.make(ctx, ctx.destination);
    const amb = s.ambience(31.3); amb.setValueAtTime(.45, 35.9); amb.setValueAtTime(0, 51.3); amb.setValueAtTime(.3, 58.3);
    for (const [n, t, v] of log) ['pickup', 'power', 'click', 'step', 'growl', 'heart', 'scream', 'creak'].includes(n) && (v === undefined ? s[n](at + t) : s[n](v, at + t));
    s.growl(.35, 32.2); s.scream(.4, 30.6); // the monster waking up, then the title
    for (let i = 0; i < 20; i++) s.heart(.25 + i * .03, 42.4 + i * (.9 - i * .018)); // his heart
    for (const t of [12.2, 13.0, 13.85, 3.3]) s.pickup(t); for (let i = 0; i < 74; i++) s.click(23.2 + i * .1 + (i * 7 % 5) * .012);
    for (const t of [35.15, 35.23, 4.6, 12.1, 21.4]) s.click(t); for (let i = 0; i < 9; i++) s.click(.05 + i * .09); for (let i = 0; i < 3; i++) s.step(.9, 51.65 + i * .09); s.creak(.25, 51.75); s.step(.5, 55.3); s.growl(.4, 58.5);
    const d = (await ctx.startRendering()).getChannelData(0), o = new Int16Array(d.length); for (let i = 0; i < d.length; i++) o[i] = Math.tanh(d[i] * .8) * 32000; const u = new Uint8Array(o.buffer); let r = ''; for (let i = 0; i < u.length; i += 32768) r += String.fromCharCode(...u.subarray(i, i + 32768)); return btoa(r);
  }, log);
  fs.writeFileSync('work/sfx.raw', Buffer.from(b64, 'base64')); fs.writeFileSync('work/tl.json', JSON.stringify(await p.evaluate(() => TL))); await b.close();
})();
