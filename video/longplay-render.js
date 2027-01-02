// node longplay-render.js plan                 play it all without drawing; writes work10/plan.json
// node longplay-render.js <from> <to> [still]  draw frames from..to-1 (24 a second) to work10/
const { chromium } = require('playwright'), fs = require('fs'); (async () => {
  const [a, b, still] = process.argv.slice(2), br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await br.newPage({ viewport: { width: 1280, height: 720 } }); p.on('pageerror', e => { console.log('ERR', e.message); process.exitCode = 1; });
  await p.goto('http://localhost:8124/horror-game/index.html?film=3');
  await p.addStyleTag({ url: 'https://fonts.googleapis.com/css2?family=Pirata+One&family=Nunito:wght@800;900&display=swap' }); await p.addStyleTag({ content: '*{transition:none!important}#c{position:fixed;inset:0;width:1280px;height:720px;z-index:9;pointer-events:none}.keys{display:none}' });
  await p.evaluate(() => { const c = document.createElement('canvas'); c.id = 'c'; c.width = 1280; c.height = 720; document.body.append(c); window.TL = { say: {} }; });
  for (const u of ['film.js', 'player.js', 'longplay.js']) await p.addScriptTag({ url: '/video/' + u }); await p.evaluate(() => Promise.all(['800 27px Nunito', '900 50px Nunito', '64px "Pirata One"', '18px "Alegreya Sans"', '700 18px "Alegreya Sans"'].map(f => document.fonts.load(f))));
  if (a === 'plan') { const r = await p.evaluate(() => { LP.to(LP.END * LP.FPS); return { E: LP.E, sounds: LP.sounds, tries: LP.tries, info: LP.info }; }); fs.writeFileSync('work10/plan.json', JSON.stringify(r)); console.log(r.info, r.tries.map(x => x | 0), r.E.filter(e => /death|win/.test(e[1]))); }
  else { await p.evaluate(x => { LP.cast = x; }, [JSON.parse(fs.readFileSync('work10/lines.json')), JSON.parse(fs.readFileSync('work10/say.json'))]);
    for (let i = +a; i < +b; i++) { const f = `work10/${still ? 's' : 'f'}_${String(i).padStart(5, '0')}.jpg`; if (!still && fs.existsSync(f)) continue; await p.evaluate(n => { LP.to(n); LP.paint(); }, i + 1); await p.screenshot({ path: f + '.tmp', type: 'jpeg', quality: 88 }); fs.renameSync(f + '.tmp', f); } }
  await br.close(); })();
