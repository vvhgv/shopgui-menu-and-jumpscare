// node render.js <from> <to>      renders frames for that time range
// node render.js stills <t> ...   renders single frames to work/still_*.jpg
const { chromium } = require('playwright'), fs = require('fs');
(async () => {
  const a = process.argv.slice(2), still = a[0] === 'stills', T = still ? a.slice(1).map(Number) : []; if (!still) for (let i = Math.round(a[0] * 30); i < Math.round(a[1] * 30); i++) T.push(i / 30);
  const b = await chromium.launch(), p = await b.newPage(); p.on('pageerror', e => { console.log('ERR', e.message); process.exitCode = 1; });
  await p.goto('http://localhost:8124/video/film.html');
  for (const ts of still ? T.map(t => [t]) : [T]) { await p.evaluate(([x, y]) => load(x, y), [ts[0], ts[ts.length - 1]]); for (const t of ts) { const d = await p.evaluate(t => { draw(t + 1e-4); return c.toDataURL('image/jpeg', .94); }, t); fs.writeFileSync(still ? `work/still_${t}.jpg` : `work/f_${String(Math.round(t * 30)).padStart(5, '0')}.jpg`, Buffer.from(d.split(',')[1], 'base64')); } }
  await b.close();
})();
