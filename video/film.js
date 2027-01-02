// The cartoon. draw(t) paints the whole picture for time t, so any frame can be rendered on its own.
const c = document.getElementById('c'), g = c.getContext('2d'), { sin, cos, PI, abs, min, max, floor, hypot, atan2 } = Math;
const clamp = (v, a = 0, b = 1) => max(a, min(b, v)), mix = (a, b, t) => a + (b - a) * t, ease = t => (t = clamp(t), t * t * (3 - 2 * t)), pop = t => { t = clamp(t); return 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2; };
const hash = n => { const s = sin(n * 127.1) * 43758.5; return s - floor(s); };
let LINES = {}, IMG = {}, CODE = '';
const rr = (x, y, w, h, r) => { g.beginPath(); g.roundRect(x, y, w, h, r); }, fill = s => { g.fillStyle = s; g.fill(); }, ell = (x, y, a, b, s, r = 0) => { g.beginPath(); g.ellipse(x, y, a, b, r, 0, 7); fill(s); };
const lin = (x0, y0, x1, y1, ...s) => { const a = g.createLinearGradient(x0, y0, x1, y1); s.forEach((k, i) => a.addColorStop(i / (s.length - 1), k)); return a; };
const rad = (x, y, r, a, b) => { const k = g.createRadialGradient(x, y, 0, x, y, r); k.addColorStop(0, a); k.addColorStop(1, b); return k; };
const line = (pts, w, s) => { g.beginPath(); pts.forEach((p, i) => i ? g.lineTo(...p) : g.moveTo(...p)); g.lineWidth = w; g.strokeStyle = s; g.lineCap = g.lineJoin = 'round'; g.stroke(); };
const path = (d, s) => { const p = new Path2D(d); g.fillStyle = s; g.fill(p); return p; };
// loudness of a speaker's voice at time t, 0..1
function voice(who, t) { for (const k in TL.say) { const L = LINES[k]; if (!L || L.who !== who) continue; const u = t - TL.say[k]; if (u >= 0 && u < L.dur) return L.env[min(L.env.length - 1, floor(u * 30))]; } return 0; }
const talking = (who, t) => Object.keys(TL.say).find(k => LINES[k] && LINES[k].who === who && t >= TL.say[k] && t < TL.say[k] + LINES[k].dur);

// ------------------------------------------------ the man, drawn around (0,0) = base of the neck, looking right
function man(t, o = {}) {
  const v = voice('man', t), sc = o.scared || 0, hp = o.happy || 0, sp = talking('man', t);
  const nod = sp ? sin(t * 5.1) * 3 + v * -7 : sin(t * 1.3) * 2, br = sin(t * 2) * 2, sh = sc * sin(t * 53) * 2.5, skin = '#d99a6c', skinD = '#b97747', hood = '#c8452f', hoodD = '#932c1f';
  g.save(); g.translate(sh, br);
  path('M-205 420 C-225 190 -190 80 -80 48 L70 48 C185 76 215 190 205 420 Z', lin(-200, 0, 210, 0, hoodD, hood, '#e25f43'));
  path('M-118 62 C-130 -2 -70 -30 -40 -26 L48 -26 C100 -20 122 20 112 66 C60 118 -60 118 -118 62 Z', hoodD); // hood behind the neck
  path('M-46 -60 L-50 40 C-30 84 46 84 56 36 L50 -60 Z', lin(0, -40, 0, 60, '#9c5f36', skinD));
  path('M-112 60 C-80 96 -30 112 4 116 C50 110 90 92 110 58 C98 100 60 150 2 152 C-58 150 -100 104 -112 60Z', '#e0634a');
  line([[-34, 118], [-38, 196 + 4 * sin(t * 2)]], 7, '#f4e6d3'); line([[40, 116], [44, 186 + 4 * sin(t * 2 + 1)]], 7, '#f4e6d3');
  // head
  g.save(); g.translate(0, -60); g.rotate((o.tilt || 0) + nod * .006 + sc * .03 * sin(t * 9)); g.translate(0, nod * .6);
  path('M-112 -170 C-124 -60 -96 0 -40 26 C0 44 50 40 78 10 C112 -24 124 -90 112 -180 C90 -280 -90 -280 -112 -170Z', lin(-115, 0, 118, 0, '#b4713f', skin, '#f0b588'));
  ell(-104, -106, 24, 34, skinD, -.1); ell(-102, -104, 12, 20, '#9c5c35', -.1);
  path('M-92 -70 C-88 6 -30 44 20 38 C74 34 100 -10 108 -66 C96 -26 84 -14 62 -22 C40 -36 2 -36 -18 -20 C-50 -10 -76 -26 -92 -70Z', '#5b36212e'); // stubble
  path('M-122 -120 C-150 -240 -96 -312 -6 -318 C56 -332 128 -292 126 -214 C128 -190 122 -176 114 -166 C104 -208 84 -222 56 -226 C14 -214 -24 -214 -58 -226 C-78 -206 -84 -170 -84 -128 C-94 -142 -110 -142 -122 -120Z', '#2b1a14');
  for (const [x, y, r] of [[-96, -240, 42], [-50, -286, 46], [10, -300, 48], [66, -284, 44], [104, -240, 32], [-112, -190, 28]]) ell(x, y + sc * -6, r, r * .9, '#2b1a14');
  for (const [x, y, r] of [[-46, -296, 20], [16, -312, 22], [72, -294, 18]]) { g.beginPath(); g.arc(x, y, r, 3.5, 5.6); g.lineWidth = 6; g.strokeStyle = '#5a3a2a'; g.stroke(); }
  // eyes
  const bl = (t * .31 + .1) % 1 < .035 && !sc ? .08 : 1, wide = 1 + sc * .42, lx = (o.lx ?? 8) + sin(t * .9) * 2, ly = o.ly ?? 0;
  for (const [x, w] of [[-24, 27], [60, 24]]) {
    g.save(); g.beginPath(); g.ellipse(x, -112, w, 21 * wide * bl * (1 - hp * .25), 0, 0, 7); fill('#fff8ef'); g.clip(); ell(x + lx, -111 + ly, 13 - sc * 4, 14 - sc * 4, '#5a3217'); ell(x + lx, -111 + ly, 7 - sc * 2, 7.5 - sc * 2, '#150a05'); ell(x + lx + 4, -116 + ly, 3.6, 3.6, '#fff'); ell(x, -140, 34, 13, '#8a4f2a55'); g.restore();
    const by = -152 - sc * 20 - (o.brow || 0) * 12 - v * 7, tl = (x < 0 ? -1 : 1) * (sc * 9 - (o.cross || 0) * 8); line([[x - 27, by + 5 + (x < 0 ? -tl : tl) * .9], [x, by - 5], [x + 26, by + 5 + (x < 0 ? tl : -tl) * .6]], 11, '#2b1a14');
  }
  g.beginPath(); g.moveTo(30, -104); g.bezierCurveTo(44, -80, 56, -66, 38, -58); g.bezierCurveTo(28, -54, 16, -56, 14, -60); g.lineWidth = 6; g.strokeStyle = '#a7653a'; g.lineCap = 'round'; g.stroke();
  // mouth: opens with the voice, width changes so that it does not look like a flap
  const op = max(v, sc * .55 * (.8 + .2 * sin(t * 31))), W = mix(30, 19 + 15 * hash(floor(t * 11)), sp ? 1 : 0) + sc * 4, mx = 26, my = -20;
  if (op > .06) { g.save(); g.beginPath(); g.ellipse(mx, my, W, 4 + op * 25, 0, 0, 7); fill('#4a1410'); g.clip(); ell(mx, my + 8 + op * 19, W * .8, 13, '#c8524b'); g.fillStyle = '#fff6ea'; g.fillRect(mx - W, my - 6 - op * 25, 2 * W, 7 + op * 9); g.restore(); }
  else { g.beginPath(); g.moveTo(mx - 27, my - hp * 5); g.quadraticCurveTo(mx, my + 7 + hp * 15, mx + 27, my - 3 - hp * 6); g.lineWidth = 7; g.strokeStyle = '#6e3120'; g.stroke(); }
  if (sc > .3) for (let i = 0; i < 3; i++) { const k = (t * .8 + i / 3) % 1; ell(-70 + i * 66, -176 + k * 60, 5, 8, `rgba(170,220,255,${.8 * (1 - k)})`); }
  g.restore();
  line([[-92, 44], [-64, 84], [-16, 104]], 20, '#20232e'); ell(-96, 62, 27, 37, '#2c3040', .3); ell(-92, 62, 16, 25, '#ff8a4a', .3); // headphones round the neck
  g.restore();
}
function arm(sx, sy, hx, hy, side, kind, t) { // two-bone arm with a hand: 'flat' | 'grip' | 'point' | 'open'
  const L = 190, d = min(hypot(hx - sx, hy - sy), 2 * L - 4), a = atan2(hy - sy, hx - sx), b = Math.acos(d / 2 / L), ex = sx + cos(a + b * side) * L, ey = sy + sin(a + b * side) * L;
  line([[sx, sy], [ex, ey], [hx, hy]], 80, '#932c1f'); line([[sx, sy], [ex, ey], [hx, hy]], 66, '#c8452f');
  const f = atan2(hy - ey, hx - ex); g.save(); g.translate(hx, hy); g.rotate(f); line([[-4, -26], [-4, 26]], 20, '#e0634a'); if (side > 0) g.scale(1, -1);
  ell(32, 0, 34, 27, '#d99a6c');
  if (kind === 'point') { line([[50, -12], [104, -14]], 17, '#d99a6c'); for (const y of [2, 13, 22]) line([[46, y], [58, y]], 16, '#c98a5c'); line([[26, -24], [50, -34]], 15, '#d99a6c'); }
  else if (kind === 'open') { [-22, -8, 7, 20].forEach((y, i) => line([[48, y * .8], [86 - abs(i - 1.4) * 7, y * 1.55]], 15, '#d99a6c')); line([[18, -22], [38, -52]], 16, '#d99a6c'); }
  else if (kind === 'grip') { [-18, -6, 7, 18].forEach((y, i) => line([[44, y], [76 - abs(i - 1.5) * 4, y + (i === 1 && (t * .9) % 1 < .12 ? 5 : 0)]], 15, i % 2 ? '#d99a6c' : '#cf8f61')); }
  else { [-18, -6, 6, 17].forEach((y, i) => line([[46, y], [72, y + 2 + 3 * sin(t * 24 + i * 2)]], 14, '#d99a6c')); }
  g.restore();
}
// ------------------------------------------------ the computer mouse and the pointer it moves
const A01 = (t, a, b) => ease((t - a) / .35) * (1 - ease((t - b) / .35));
const holding = t => 1 - clamp(A01(t, 1.3, 3.7) + A01(t, 8.2, 11.2) + A01(t, 17, 19.6)); // he lets go of it to gesture
const mouseAt = t => { const k = t > 51 ? 0 : holding(t); return [1172 + k * (30 * sin(t * 2.3) + 12 * sin(t * 5.1)), 914 + k * (11 * sin(t * 3.1) + 4 * sin(t * 6.3))]; };
function mouse(x, y, s = 1, click = 0) { g.save(); g.translate(x, y); g.scale(s, s); ell(4, 20, 58, 15, '#0005'); rr(-52, -28, 106, 54, 27); fill(lin(0, -28, 0, 26, '#f6eddd', '#b9ad99')); line([[22, -27], [20, 0], [22, 25]], 3, '#7d7364'); line([[28, -1], [42, -1]], 8, click ? '#ffd0a8' : '#e07a4f'); g.restore(); }
function pointer(x, y, s = 1) { g.save(); g.translate(x, y); g.scale(s, s); const p = new Path2D('M0 0 L0 34 L8 27 L14 40 L21 37 L15 24 L26 24Z'); g.lineJoin = 'round'; g.lineWidth = 5; g.strokeStyle = '#14161d'; g.stroke(p); g.fillStyle = '#fff'; g.fill(p); g.restore(); }
// ------------------------------------------------ Claude Code: a small orange block of a robot; (0,0) = middle of its feet
function buddy(t, k = {}) {
  const v = voice('cl', t), hop = k.hop || 0, sq = 1 + v * .07 + sin(t * 2.4) * .012, wave = k.wave || 0, O = '#e07a4f', D = '#b9552f';
  g.save(); g.translate(0, -hop); g.scale(1 / sq, sq);
  for (const x of [-92, -44, 26, 74]) { g.fillStyle = D; g.fillRect(x, -44, 24, 44); }
  for (const s of [-1, 1]) { g.save(); g.translate(s * 118, -140); g.rotate(s * (.15 - (s > 0 ? wave * (1.1 + .3 * sin(t * 12)) : v * .5))); rr(s > 0 ? -8 : -52, -20, 60, 40, 6); fill(D); g.restore(); }
  rr(-122, -226, 244, 186, 12); fill(lin(0, -226, 0, -40, '#f09468', O)); g.fillStyle = '#ffffff24'; g.fillRect(-110, -216, 220, 10);
  const bl = (t * .27) % 1 < .03 ? .12 : 1, lk = k.lk || 0;
  for (const x of [-56, 34]) { if (k.happy) { line([[x - 2, -150], [x + 11, -166], [x + 24, -150]], 9, '#2a120a'); } else { g.fillStyle = '#2a120a'; g.fillRect(x + lk, -160 - 20 * bl, 22, 46 * bl); } }
  if (v > .05) { rr(-18, -106, 36, 6 + v * 34, 7); fill('#2a120a'); ell(0, -101 + v * 28, 10, 2 + v * 6, '#ff9d86'); } else line([[-16, -100], [0, -94], [16, -100]], 7, '#2a120a');
  g.restore();
}
const icon = (i, x, y, s) => { g.save(); g.translate(x, y); g.scale(s, s); rr(-62, -62, 124, 124, 26); fill(['#3c8f86', '#d9a13a', '#8c3b5e'][i]); g.fillStyle = g.strokeStyle = '#fff8ec';
  if (i === 0) { rr(-36, -28, 72, 56, 8); g.fill(); g.beginPath(); g.moveTo(-10, -15); g.lineTo(17, 0); g.lineTo(-10, 15); fill('#3c8f86'); }
  if (i === 1) [-32, -16, 0, 16, 32].forEach((a, n) => line([[a, -[12, 28, 38, 22, 10][n]], [a, [12, 28, 38, 22, 10][n]]], 9, '#fff8ec'));
  if (i === 2) { rr(-42, -22, 84, 46, 22); g.fill(); g.fillStyle = '#8c3b5e'; g.fillRect(-30, -3, 22, 7); g.fillRect(-22.5, -10.5, 7, 22); ell(17, 6, 6, 6, '#8c3b5e'); ell(29, -6, 6, 6, '#8c3b5e'); } g.restore(); };

// what the monitor shows, in a 680 x 420 space
function screen(t) {
  g.fillStyle = lin(0, 0, 0, 420, '#1d1a24', '#131119'); g.fillRect(0, 0, 680, 420); g.fillStyle = '#2b2733'; g.fillRect(0, 0, 680, 38); ['#ff6b5e', '#f5bd4f', '#61c454'].forEach((k, i) => ell(24 + i * 24, 19, 7, 7, k));
  g.font = '700 17px "JetBrains Mono"'; g.fillStyle = '#b9b1c4'; g.textAlign = 'center'; g.fillText('Claude Code', 340, 25); g.textAlign = 'left';
  const after = t > 51;
  if (after) { if (IMG.title) g.drawImage(IMG.title, 0, 38, 680, 382); g.fillStyle = '#0009'; g.fillRect(0, 38, 680, 382); g.font = '64px "Pirata One"'; g.textAlign = 'center'; g.fillStyle = '#e9dfcc'; g.fillText('It found you', 340, 112); g.textAlign = 'left'; }
  const up = ease((t - 3.2) / .5); g.save(); g.beginPath(); g.rect(0, 38, 680, 340); g.clip(); g.translate(340, 352 + (1 - pop((t - 3.2) / .7)) * 330 * (t < 4.2 ? 1 : 0)); if (after) g.scale(.72, .72);
  if (t > 3.1) buddy(t, { wave: t < 6 || after && t < 55 ? 1 : 0, hop: t > 22.2 && t < 23.1 ? abs(sin((t - 22.2) * 7)) * 30 : 0, happy: t > 22 && t < 24 || after && !talking('cl', t), lk: t > 7.9 && t < 11.2 || after ? -9 : 0 }); g.restore();
  if (t > 11.4 && t < 15.6) [[12.2, 0, 100, 130], [13.0, 1, 580, 130], [13.85, 2, 100, 280]].forEach(([s, i, x, y]) => { if (t > s) icon(i, x, y + sin(t * 3 + i) * 5, pop((t - s) / .4)); });
  const P = t < 7.9 ? [1, 'How do I build a game with AI?'] : t < 15.7 ? [8.2, 'How? You\'re just an AI!'] : t < 51 ? [16.4, 'Build me a horror game'] : [56.1, 'Build me another one'];
  g.fillStyle = '#0e0c13'; g.fillRect(0, 372, 680, 48); g.font = '400 21px "JetBrains Mono"'; g.fillStyle = '#e07a4f'; g.fillText('>', 20, 403); g.fillStyle = '#f2ecdf'; const s = P[1].slice(0, max(0, floor((t - P[0]) * 15))); g.fillText(s, 44, 403); if (t % .9 < .5) g.fillRect(46 + g.measureText(s).width, 386, 11, 22);
  if (t < 23.1) { const [x, y] = mouseAt(t); pointer(400 + (x - 1172) * 6, 200 + (y - 914) * 9, 1.05); }
}
// ------------------------------------------------ the room
const SKY = [...Array(46)].map((_, i) => [hash(i), hash(i + 77), hash(i + 9)]);
function room(t) {
  const late = t > 51, glow = late ? '255,70,40' : '255,150,90';
  g.fillStyle = lin(0, 0, 0, 1080, '#26364a', '#31485a'); g.fillRect(-200, -200, 2400, 1500);
  for (let x = -200; x < 2200; x += 120) { g.fillStyle = '#ffffff06'; g.fillRect(x, -200, 60, 1100); }
  // window with moon and rain
  rr(70, 90, 340, 430, 10); fill('#16202c'); g.save(); rr(88, 108, 304, 394, 4); fill(lin(0, 108, 0, 500, '#0f1c33', '#35506e')); g.clip(); ell(310, 190, 120, 120, rad(310, 190, 120, '#f6efd055', '#f6efd000')); ell(310, 190, 42, 42, '#f6efd0'); ell(296, 180, 9, 9, '#ddd3ac'); ell(322, 204, 6, 6, '#ddd3ac');
  for (const [x, h] of [[80, 120], [140, 170], [205, 95], [255, 140], [325, 110]]) { g.fillStyle = '#121d2c'; g.fillRect(x, 502 - h, 62, h); for (let k = 0; k < 6; k++) if (hash(x + k) > .45) { g.fillStyle = '#ffd98a'; g.fillRect(x + 10 + k % 2 * 26, 516 - h + floor(k / 2) * 30, 12, 14); } }
  for (const [a, b, k] of SKY) { const y = 108 + ((b + t * (.9 + k)) % 1) * 400, x = 88 + a * 304; line([[x, y], [x - 4, y + 20]], 2, '#bcd6ef66'); } g.restore(); g.fillStyle = '#e4d8c2'; g.fillRect(232, 100, 14, 410); g.fillRect(80, 296, 320, 12); rr(56, 504, 368, 24, 5); fill('#e4d8c2');
  // poster and shelf
  g.save(); g.translate(560, 220); g.rotate(-.03); g.fillStyle = '#e9dfcc'; g.fillRect(-84, -116, 168, 232); g.fillStyle = '#8c3b5e'; g.fillRect(-72, -104, 144, 160); ell(0, -24, 46, 46, '#f0b45a'); g.fillStyle = '#26364a'; g.beginPath(); g.moveTo(-72, 56); g.lineTo(-20, -14); g.lineTo(14, 26); g.lineTo(38, 0); g.lineTo(72, 56); g.fill(); g.font = '900 27px Nunito'; g.textAlign = 'center'; g.fillText('PLAY MORE', 0, 96); g.textAlign = 'left'; g.restore();
  g.fillStyle = '#5b3a29'; g.fillRect(1240, 146, 560, 18); [['#c8452f', 74], ['#e9dfcc', 90], ['#3c8f86', 66], ['#d9a13a', 84], ['#8c3b5e', 78], ['#e9dfcc', 60], ['#3c8f86', 88]].forEach(([k, h], i) => { g.fillStyle = k; g.fillRect(1270 + i * 29, 146 - h, 25, h); });
  rr(1660, 96, 66, 50, 8); fill('#d9773f'); for (let i = 0; i < 7; i++) { const a = -2.6 + i * .36 + sin(t + i) * .03; g.save(); g.translate(1693, 98); g.rotate(a); ell(42, 0, 42, 11, i % 2 ? '#4c8a55' : '#5fa267'); g.restore(); }
  ell(1370, 480, 760, 620, rad(0, 0, 1, '#000', '#000') && (() => { const k = g.createRadialGradient(1370, 480, 60, 1370, 480, 720); k.addColorStop(0, `rgba(${glow},${.34 + .03 * sin(t * 7)})`); k.addColorStop(1, `rgba(${glow},0)`); return k; })());
  // man and chair, or the chair gone over
  const mt = t < 51 ? 0 : ease((t - 55.2) / .55), fallen = late && mt < 1, mx = 620, shX = 120;
  if (!late || mt > 0) { const oy = late ? (1 - mt) * 620 : 0; g.save(); g.translate(0, oy);
    if (!late) { rr(400, 440, 400, 560, 70); fill('#1b2230'); rr(424, 464, 352, 500, 54); fill('#28324a'); }
    g.translate(mx, 590); g.scale(1.06, 1.06); const ask = talking('man', t); man(t, { brow: ask ? .9 : .2, happy: t > 11 && t < 19.9 || t > 57 ? 1 : 0, tilt: t > 7.9 && t < 11.3 ? -.05 : late ? .06 * sin(t * 2) : .02, lx: t < .9 ? -2 : 9, ly: t < .9 ? 8 : 1 }); g.restore();
  }
  // monitor
  rr(1310, 742, 120, 120, 8); fill('#14161d'); rr(1230, 846, 280, 26, 12); fill('#1d2029'); rr(1000, 262, 740, 484, 22); fill('#14161d'); rr(1008, 268, 724, 470, 18); fill('#23262f');
  g.save(); rr(1030, 290, 680, 426, 8); g.clip(); g.translate(1030, 292); g.scale(1, 426 / 420); screen(t); g.restore(); g.save(); rr(1030, 290, 680, 426, 8); g.clip(); path('M1030 290 L1320 290 L1120 716 L1030 716Z', '#ffffff09'); g.restore();
  // desk
  g.fillStyle = lin(0, 862, 0, 1080, '#a5683f', '#6f4028'); g.fillRect(-200, 862, 2400, 400); g.fillStyle = '#c98a5a'; g.fillRect(-200, 862, 2400, 9); for (let i = 0; i < 7; i++) line([[-200, 900 + i * 31], [700 + i * 90, 908 + i * 29], [2200, 896 + i * 33]], 2, '#5a311d44');
  ell(1370, 880, 420, 40, `rgba(${glow},.22)`);
  rr(800, 888, 330, 62, 12); fill('#1c1f29'); for (let r = 0; r < 3; r++) for (let i = 0; i < 13; i++) { rr(811 + i * 24, 896 + r * 16, 20, 12, 3); fill(hash(i + r * 13) > .86 ? '#e07a4f' : '#3a4052'); }
  if (!late) { rr(230, 790, 96, 108, 14); fill('#3c8f86'); g.beginPath(); g.arc(230, 840, 28, 1.6, 4.7); g.lineWidth = 13; g.strokeStyle = '#3c8f86'; g.stroke(); ell(278, 792, 48, 11, '#2c1a12'); for (const k of [0, 1]) { g.beginPath(); for (let i = 0; i < 9; i++) g.lineTo(264 + k * 26 + sin(t * 2 + i * .7 + k) * (4 + i), 776 - i * 11); g.lineWidth = 6; g.strokeStyle = '#ffffff1c'; g.stroke(); } }
  else { g.save(); g.translate(300, 905); g.rotate(-1.5); rr(-48, -54, 96, 108, 14); fill('#3c8f86'); g.restore(); ell(430, 930, 130, 18, '#2c1a12cc'); }
  const M = mouseAt(t); mouse(...M);
  if (!late) { // arms follow what is being said
    const A = (a, b) => ease((t - a) / .35) * (1 - ease((t - b) / .35)), type = A(-1, 1.2), pt = A(8.2, 11.2), yes = A(17, 19.6), ask = A(1.3, 3.7), o = 6 * sin(t * 6);
    const L = [mix(mix(500, 470, ask), 490, yes), mix(mix(905, 740, ask), 752, yes) + (ask || yes) * o], R = [mix(mix(mix(M[0] - 62, 800, ask), 870, pt), 830, yes), mix(mix(mix(M[1] - 8, 730, ask), 600, pt), 680, yes) + (ask || yes || pt) * -o];
    arm(mx - 172, 730, ...L, 1, ask + yes > .4 ? 'open' : 'flat', type ? t : 0); arm(mx + 172, 730, ...R, 1, pt > .4 ? 'point' : ask + yes > .4 ? 'open' : 'grip', t);
  } else if (mt > 0) { const y = mix(1240, 850, mt); for (const x of [470, 800]) { rr(x - 46, y, 92, 54, 24); fill('#d99a6c'); for (let i = 0; i < 4; i++) line([[x - 32 + i * 21, y + 14], [x - 32 + i * 21, y + 48]], 19, '#d99a6c'); for (let i = 0; i < 3; i++) line([[x - 21 + i * 21, y + 22], [x - 21 + i * 21, y + 48]], 2.5, '#a7653a'); } }
  if (fallen && mt < .5) { // legs in the air behind the desk
    const k = sin(t * 9) * 12 * (1 - ease((t - 53) / 1)), dn = mt * 700; g.save(); g.beginPath(); g.rect(-200, -200, 2400, 1062); g.clip(); g.translate(0, dn);
    line([[560, 960], [500, 760], [470 + k, 600]], 74, '#33415f'); line([[680, 960], [720, 770], [760 - k, 622]], 74, '#3d4d70');
    for (const [x, y, r] of [[470 + k, 585, -.5], [760 - k, 606, .35]]) { g.save(); g.translate(x, y); g.rotate(r); rr(-32, -34, 64, 30, 6); fill('#f4e6d3'); rr(-44, -92, 104, 62, 24); fill('#e9dfcc'); g.fillStyle = '#c8452f'; g.fillRect(-44, -98, 104, 14); g.restore(); } g.restore();
  }
}
// ------------------------------------------------ inserts
function build(t) { // code on the left, the real game growing on the right
  const u = t - 23.1; g.fillStyle = '#131119'; g.fillRect(0, 0, 1920, 1080); g.fillStyle = '#2b2733'; g.fillRect(0, 0, 1920, 64); g.font = '700 26px "JetBrains Mono"'; g.fillStyle = '#b9b1c4'; g.textAlign = 'center'; g.fillText('Claude Code is building your game', 960, 42); g.textAlign = 'left'; ['#ff6b5e', '#f5bd4f', '#61c454'].forEach((k, i) => ell(40 + i * 38, 32, 11, 11, k));
  const L = CODE.split('\n'), top = u * 21; g.save(); g.beginPath(); g.rect(0, 64, 800, 830); g.clip(); g.font = '400 19px "JetBrains Mono"';
  for (let i = floor(top); i < top + 31; i++) { const s = (L[i % L.length] || '').slice(0, 64), y = 92 + (i - top) * 28; g.fillStyle = '#5a5366'; g.fillText(String(i + 1).padStart(3), 22, y); let x = 78; for (const w of s.split(/(\b(?:const|let|for|function|if|else|return|new)\b|'[^']*'|\d+\.?\d*|\/\/.*)/)) { g.fillStyle = /^\/\//.test(w) ? '#7d748c' : /^(const|let|for|function|if|else|return|new)$/.test(w) ? '#e98a60' : /^'/.test(w) ? '#9fc98a' : /^\d/.test(w) ? '#e7c46e' : '#e6dfd2'; g.fillText(w, x, y); x += g.measureText(w).width; } } g.restore();
  const n = min(IMG.build.length - 1, floor(u * 30)), x = 840, y = 110, w = 1040, h = 585; g.drawImage(IMG.build[n], x, y, w, h); g.lineWidth = 3; g.strokeStyle = '#4a4455'; g.strokeRect(x, y, w, h);
  const stages = ['Build the house', 'Paint the walls', 'Turn off the lights', 'Wake the monster']; stages.forEach((s, i) => { const k = clamp(u / 2 - i), yy = 748 + i * 42; rr(840, yy - 16, 22, 22, 5); fill(k >= 1 ? '#e07a4f' : '#3a3545'); if (k >= 1) line([[845, yy - 5], [850, yy], [858, yy - 11]], 4, '#fff'); g.font = '700 25px "JetBrains Mono"'; g.fillStyle = k > 0 ? '#f2ecdf' : '#6d6579'; g.fillText(s, 880, yy + 4); rr(1260, yy - 12, 620, 14, 7); fill('#2b2733'); if (k > 0) { rr(1260, yy - 12, max(14, 620 * k), 14, 7); fill('#e07a4f'); } });
  g.save(); g.translate(150, 1052); g.scale(.62, .62); buddy(t, { hop: abs(sin(t * 8)) * 22, happy: u > 7.6 }); g.restore(); g.fillStyle = '#f2ecdf'; g.font = '700 58px "JetBrains Mono"'; g.fillText((min(1, u / 8)).toFixed(2) + ' second', 290, 1010);
}
function gameplay(t) { const n = clamp(floor((t - 35.8) * 30), 0, IMG.game.length - 1); if (IMG.game[n]) g.drawImage(IMG.game[n], 0, 0, 1920, 1080);
  if (t < 49.9) { const u = t - 35.8, sc = ease((t - 42.3) / .5); // the hand steers the same way the view turns
    cams(t, sc, { hands: t > 45.7, jx: -62 * sin(u * 1.5) * ease(u) * (u < 6.6 ? 1 : 0) + (u >= 6.6 ? -95 * sin((u - 6.6) * 2.2) * (1 - ease((u - 8.2) / .5)) : 0), jy: 12 * sin(u * 2.3), off: ease((t - 45.5) / .3) }); } }
// face camera and hand camera. sc = how scared; hands = on his cheeks; jx, jy = mouse position; off = hand has left the mouse
function cams(t, sc, o) {
  const x = 1400, y = 40, w = 480, h = 330, fl = .5 + .1 * sin(t * 17); g.save(); rr(x, y, w, h, 18); g.clip(); g.fillStyle = lin(x, y, x + w, y + h, '#16212e', '#24303c'); g.fillRect(x, y, w, h); g.fillStyle = `rgba(255,150,90,${fl * .18})`; g.fillRect(x, y, w, h);
  g.translate(x + 232, y + 300); g.scale(.86, .86); if (sc > .5) g.translate(sin(t * 47) * 2, 0); man(t, { scared: sc, happy: o.happy || 0, brow: .7, lx: sc > .3 ? -4 : 6, ly: 2, ...o.man });
  if (o.hands) for (const s of [-1, 1]) { ell(s * 112, -60, 32, 48, '#d99a6c', s * .3); for (let i = 0; i < 4; i++) line([[s * (116 - i * 12), -86], [s * (88 - i * 12), -124 + i * 4]], 15, '#d99a6c'); } g.restore(); rr(x, y, w, h, 18); g.lineWidth = 5; g.strokeStyle = '#e9dfcc'; g.stroke();
  const Y = 394, H = 210, jx = o.jx + sc * 6 * sin(t * 41), jy = o.jy, off = o.off || 0;
    g.save(); rr(x, Y, w, H, 18); g.clip(); g.fillStyle = lin(0, Y, 0, Y + H, '#8a5535', '#5f3623'); g.fillRect(x, Y, w, H); rr(x + 70, Y + 34, 350, 150, 16); fill('#20283a'); mouse(x + 262 + jx, Y + 112 + jy, 1.25);
    const hx = x + 190 + jx - off * 420, hy = Y + 104 + jy; line([[hx - 330, hy + 90], [hx, hy]], 92, '#932c1f'); line([[hx - 330, hy + 90], [hx, hy]], 78, '#c8452f'); g.translate(hx, hy); g.scale(1.25, 1.25); line([[-2, -26], [4, 28]], 20, '#e0634a'); ell(34, 2, 36, 29, '#d99a6c'); line([[20, 24], [56, 34]], 15, '#d99a6c'); [-18, -6, 7, 18].forEach((y, i) => line([[46, y], [80 - abs(i - 1.5) * 4, y]], 15, i % 2 ? '#d99a6c' : '#cf8f61')); g.restore(); rr(x, Y, w, H, 18); g.lineWidth = 5; g.strokeStyle = '#e9dfcc'; g.stroke();
}
function card(t) { const u = t - 58.3; g.drawImage(IMG.title, 0, 0, 1920, 1080); const k = g.createLinearGradient(0, 0, 1300, 0); k.addColorStop(0, '#050404f0'); k.addColorStop(1, '#05040400'); g.fillStyle = k; g.fillRect(0, 0, 1920, 1080); g.globalAlpha = ease(u / .4); g.fillStyle = '#e9dfcc'; g.font = '250px "Pirata One"'; g.fillText('Murkhide', 120, 500); g.font = '800 50px Nunito'; g.fillText('Your turn. Play it now.', 132, 610); g.font = '800 30px Nunito'; g.fillStyle = '#c4b69c'; g.fillText('Game, voices and cartoon made with Claude Code', 132, 672); g.globalAlpha = 1; g.save(); g.translate(230, 1000); g.scale(.8, .8); buddy(t, { wave: 1, happy: 1 }); g.restore(); }
function captions(t) { const k = Object.keys(TL.say).find(k => t >= TL.say[k] - .05 && t < TL.say[k] + LINES[k].dur + .25); if (!k) return; const L = LINES[k]; g.font = '900 52px Nunito'; g.textAlign = 'center'; g.lineJoin = 'round'; const y = t > 23 && t < 31.5 ? 1040 : 1018, s = L.cap; g.lineWidth = 14; g.strokeStyle = '#0b0a10'; g.strokeText(s, 960, y); g.fillStyle = L.who === 'cl' ? '#ffad83' : '#fff'; g.fillText(s, 960, y); g.textAlign = 'left'; }
function draw(t) {
  const S = TL.shots, i = S.findLastIndex(s => t >= s[0]), s = S[i], e = S[i + 1] ? S[i + 1][0] : TL.end; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.fillStyle = '#000'; g.fillRect(0, 0, 1920, 1080);
  if (s[1] === 'room') { const z = mix(s[4], s[5], (t - s[0]) / (e - s[0])), cx = clamp(s[2], 960 / z - 60, 1980 - 960 / z), cy = clamp(s[3], 540 / z, 1080 - 540 / z); g.save(); g.translate(960, 540); g.scale(z, z); g.translate(-cx, -cy); room(t); g.restore(); const k = g.createRadialGradient(960, 520, 480, 960, 540, 1180); k.addColorStop(0, '#0000'); k.addColorStop(1, '#05070dbb'); g.fillStyle = k; g.fillRect(0, 0, 1920, 1080); }
  else if (s[1] === 'build') build(t); else if (s[1] === 'menu') { g.drawImage(IMG.menu[clamp(floor((t - 31.5) * 30), 0, IMG.menu.length - 1)], 0, 0, 1920, 1080); g.save(); g.translate(1690, 1010); g.scale(.9, .9); buddy(t, { wave: 1 }); g.restore(); const k = ease((t - 33.2) / 1.7), cl = t - 35.15; if (cl > 0 && cl < .5) { g.beginPath(); g.arc(300, 655, 20 + cl * 190, 0, 7); g.lineWidth = 8; g.strokeStyle = `rgba(255,255,255,${1 - cl * 2})`; g.stroke(); } pointer(mix(1080, 300, k) + 24 * sin(t * 4) * (1 - k), mix(760, 655, k) - 150 * sin(k * PI), cl > 0 && cl < .15 ? 1.5 : 1.8); } else if (s[1] === 'game') gameplay(t); else card(t);
  const f = t < .4 ? 1 - t / .4 : t > TL.end - .5 ? (t - TL.end + .5) / .5 : t > 51.6 && t < 52 ? 1 - (t - 51.6) / .4 : t > 35.5 && t < 36.1 ? 1 - abs(t - 35.8) / .3 : 0; if (f > 0) { g.fillStyle = `rgba(0,0,0,${clamp(f)})`; g.fillRect(0, 0, 1920, 1080); }
  captions(t);
}
async function load(t0, t1) {
  LINES = await (await fetch('work/lines.json')).json(); CODE = await (await fetch('../horror-game/game.js')).text(); await Promise.all(['64px "Pirata One"', '700 20px "JetBrains Mono"', '400 20px "JetBrains Mono"', '900 50px Nunito', '800 50px Nunito'].map(f => document.fonts.load(f)));
  const im = s => new Promise(r => { const i = new Image(); i.onload = () => r(i); i.onerror = () => r(null); i.src = 'work/' + s; }), seq = async (n, a, len) => { const o = []; o.length = len; for (let i = 0; i < len; i++) { const k = a + i / 30; if (k > t0 - .2 && k < t1 + .2) o[i] = await im(`${n}_${String(i).padStart(4, '0')}.jpg`); } return o; };
  IMG.title = await im('title.jpg'); IMG.build = await seq('build', 23.1, 252); IMG.menu = await seq('menu', 31.5, 129); IMG.game = await seq('game', 35.8, 474);
}
