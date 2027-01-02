// Every sound in the game is synthesised here; there are no audio files.
// make(ctx, out) works on a live AudioContext and on an OfflineAudioContext.
window.SFX = {
  make(ctx, out) {
    const len = ctx.sampleRate * 2, noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate), nd = noiseBuf.getChannelData(0);
    for (let i = 0; i < len; i++) nd[i] = Math.random() * 2 - 1;
    const shaper = k => { const s = ctx.createWaveShaper(), c = new Float32Array(1024); for (let i = 0; i < 1024; i++) { const x = i / 512 - 1; c[i] = Math.tanh(x * k); } s.curve = c; return s; };
    const gain = (v, to) => { const g = ctx.createGain(); g.gain.value = v; g.connect(to || out); return g; };
    const filt = (type, f, q, to) => { const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; b.Q.value = q; b.connect(to); return b; };
    const env = (v, t, a, d, to) => { const g = gain(0, to); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + a); g.gain.exponentialRampToValueAtTime(0.0001, t + a + d); return g; };
    const noise = (t, d, to, rate = 1) => { const n = ctx.createBufferSource(); n.buffer = noiseBuf; n.loop = true; n.playbackRate.value = rate; n.connect(to); n.start(t, Math.random()); if (d) n.stop(t + d); return n; };
    const osc = (type, f, t, d, to) => { const o = ctx.createOscillator(); o.type = type; o.frequency.value = f; o.connect(to); o.start(t); if (d) o.stop(t + d); return o; };
    const now = t => t === undefined ? ctx.currentTime : t;
    return {
      ambience(t) {
        t = now(t); const g = gain(0), lp = filt('lowpass', 240, 1, g);
        g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.3, t + 3);
        for (const f of [41, 41.6, 61.8, 87.1]) osc('sawtooth', f, t, 0, gain(0.14, lp));
        const wind = gain(0.1, g), bp = filt('bandpass', 420, 3, wind); noise(t, 0, bp, 0.5);
        osc('sine', 0.07, t, 0, gain(230, bp.frequency));
        return g.gain;
      },
      step(v = 0.25, t) { t = now(t); noise(t, 0.16, filt('lowpass', 300 + Math.random() * 160, 1, env(v, t, 0.005, 0.12)), 0.8); osc('sine', 70, t, 0.1, env(v * 0.8, t, 0.004, 0.08)); },
      creak(v = 0.1, t) { t = now(t); const o = osc('sawtooth', 90, t, 0.9, filt('bandpass', 900, 8, env(v, t, 0.2, 0.6))); o.frequency.linearRampToValueAtTime(150, t + 0.5); o.frequency.linearRampToValueAtTime(70, t + 0.9); },
      heart(v = 0.5, t) { t = now(t); for (const [d, k] of [[0, 1], [0.17, 0.7]]) { const o = osc('sine', 62, t + d, 0.2, env(v * k, t + d, 0.01, 0.16)); o.frequency.exponentialRampToValueAtTime(34, t + d + 0.18); } },
      pickup(t) { t = now(t); [392, 523, 784].forEach((f, i) => osc('triangle', f, t + i * 0.07, 0.6, env(0.16, t + i * 0.07, 0.01, 0.5))); noise(t, 0.1, filt('highpass', 3000, 1, env(0.12, t, 0.002, 0.08))); },
      click(t) { t = now(t); noise(t, 0.04, filt('bandpass', 2400, 2, env(0.3, t, 0.001, 0.03))); },
      power(t) { t = now(t); const o = osc('sawtooth', 30, t, 2.2, filt('lowpass', 500, 2, env(0.3, t, 1, 1.1))); o.frequency.linearRampToValueAtTime(120, t + 1.2); },
      growl(v = 0.4, t) {
        t = now(t); const d = 1.5, sh = shaper(5); sh.connect(filt('lowpass', 750, 2, env(v, t, 0.25, d - 0.3)));
        const pre = gain(0.6, sh), o = osc('sawtooth', 58, t, d, pre), o2 = osc('sawtooth', 43, t, d, pre);
        o.frequency.linearRampToValueAtTime(82, t + 0.4); o.frequency.linearRampToValueAtTime(38, t + d); o2.frequency.linearRampToValueAtTime(30, t + d);
        const am = gain(0.5, pre.gain); osc('square', 23, t, d, am); noise(t, d, filt('bandpass', 380, 2, pre), 0.5);
      },
      scream(v = 0.8, t) {
        t = now(t); const d = 1.7, sh = shaper(7); sh.connect(filt('highpass', 180, 0.7, env(v, t, 0.015, d)));
        const pre = gain(0.5, sh);
        for (const f of [311, 466, 587, 740]) { const o = osc('sawtooth', f, t, d, gain(0.35, pre)); o.frequency.linearRampToValueAtTime(f * 1.9, t + 0.14); o.frequency.linearRampToValueAtTime(f * 0.55, t + d); osc('sine', 31 + f / 40, t, d, gain(f * 0.22, o.frequency)); }
        noise(t, d, filt('bandpass', 2100, 0.8, gain(0.9, pre)));
        const b = osc('sine', 95, t, 1, env(v, t, 0.005, 0.9)); b.frequency.exponentialRampToValueAtTime(28, t + 0.8);
      }
    };
  }
};
