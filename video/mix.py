"""Mixes voices, game sounds and a small synthesised tune into work/mix.wav."""
import json, wave, numpy as np
SR = 44100; TL = json.load(open('work/tl.json')); N = int(SR * TL['end']); L = json.load(open('work/lines.json')); rng = np.random.default_rng(4)
out = np.zeros((N, 2)); duck = np.ones(N)
def add(a, t, g=1, pan=0):
    i = int(t * SR); a = a[:max(0, N - i)]; out[i:i + len(a), 0] += a * g * (1 - max(0, pan)); out[i:i + len(a), 1] += a * g * (1 + min(0, pan))
for k, t in TL['say'].items():
    f = wave.open(f'work/{k}.wav'); a = np.frombuffer(f.readframes(f.getnframes()), np.int16) / 32768; r = f.getframerate()
    a = np.interp(np.arange(int(len(a) * SR / r)) / SR, np.arange(len(a)) / r, a); a /= np.sqrt((a[np.abs(a) > .03] ** 2).mean()) / .16
    if L[k]['who'] == 'cl':  # a light speaker sheen so Claude sounds like he is in the computer
        d = int(.011 * SR); e = np.concatenate([a, np.zeros(d)]); e[d:] += .28 * a; a = e
    a = np.tanh(a * 1.1); add(a, t, .95, -.15 if L[k]['who'] == 'man' else .15); duck[int(t * SR):int((t + len(a) / SR) * SR)] = .42
duck = np.convolve(duck, np.ones(4000) / 4000, 'same')
sfx = np.frombuffer(open('work/sfx.raw', 'rb').read(), np.int16) / 32768; sfx = np.pad(sfx, (0, max(0, N - len(sfx))))[:N]; g = .5 + .5 * duck
out += (sfx * g * .8)[:, None]
# tune: soft plucked chords and a light beat, faster while the game is being built
m = np.zeros(N); hz = lambda n: 440 * 2 ** ((n - 69) / 12)
def pluck(n, t, d, g):
    i = int(t * SR); x = np.arange(int(d * SR)) / SR; f = hz(n); a = (np.sin(2 * np.pi * f * x) + .35 * np.sin(4 * np.pi * f * x) + .12 * np.sin(6 * np.pi * f * x)) * np.exp(-x * 4.5) * np.minimum(1, x * 300) * g; j = min(N, i + len(a)); m[i:j] += a[:j - i]
def hit(t, kind):
    i = int(t * SR); x = np.arange(int(.18 * SR)) / SR
    a = np.sin(2 * np.pi * (48 * x + 5 * (1 - np.exp(-x * 40)))) * np.exp(-x * 20) * .5 if kind == 'k' else np.diff(rng.standard_normal(len(x) + 1)) * np.exp(-x * (70 if kind == 'h' else 28)) * (.035 if kind == 'h' else .09); j = min(N, i + len(a)); m[i:j] += a[:j - i]
ch = [[57, 60, 64, 67], [53, 57, 60, 64], [48, 55, 60, 64], [55, 59, 62, 67]]
def tune(a, b, bpm, busy):
    s = 15 / bpm; n = 0; t = a
    while t < b:
        c = ch[n // 16 % 4]; st = n % 16
        if st % (2 if busy else 4) == 0 or st in (3, 11): pluck(c[(n * 3) % 4] + (12 if st % 4 else 0), t, 1, .12)
        if st == 0: pluck(c[0] - 12, t, 1.6, .28)
        if st in ((0, 4, 8, 12) if busy else (0, 7, 10)): hit(t, 'k')
        if st in (4, 12): hit(t, 's')
        if st % 2 == 0: hit(t, 'h')
        n += 1; t += s
tune(.3, 23, 88, False); tune(23.1, 30.5, 128, True); tune(52.6, 58.1, 88, False)
out += (m * duck * .62)[:, None]
out[:, :] = np.tanh(out * 1.05); out *= .93 / np.abs(out).max(); f = int(.5 * SR); out[-f:] *= np.linspace(1, 0, f)[:, None]
w = wave.open('work/mix.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out * 32767).astype(np.int16).tobytes()); print('ok', out.shape, np.abs(out).max())
