// node scout.js <care 0|1> <first seed> <last seed>   how long does each run last, and how does it end?
const { chromium } = require('playwright'); (async () => {
  const [care, a, b] = process.argv.slice(2).map(Number), br = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }), p = await br.newPage({ viewport: { width: 160, height: 90 } }); p.on('pageerror', e => console.log('ERR', e.message));
  await p.goto('http://localhost:8124/horror-game/index.html?film=3'); await p.addScriptTag({ url: '/video/player.js' });
  for (let s = a; s <= b; s++) console.log(JSON.stringify(await p.evaluate(([s, care]) => { GAME.G.blind = true; GAME.G.mode = 'menu'; PLAYER.E.length = 0; PLAYER.t = 0; PLAYER.start(s, care); let n = 0; while (GAME.G.mode === 'play' && n++ < 24 * 330) { PLAYER.step(1 / 24); GAME.step(1 / 24); } const c = {}; for (const e of PLAYER.E) c[e[1]] = (c[e[1]] || 0) + 1; return [s, care, GAME.G.mode === 'menu' ? 'WON' : GAME.G.mode, GAME.G.got, n / 24 | 0, c]; }, [s, care])));
  await br.close(); })();
