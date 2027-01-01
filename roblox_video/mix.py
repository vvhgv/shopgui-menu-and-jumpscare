"""Makes the beat and sound effects from scratch, ducks them under the voice. python mix.py"""
import json, subprocess
import numpy as np, soundfile as sf
SR = 48000; E = json.load(open("work/events.json")); N = int(E["total"] * SR); rng = np.random.default_rng(4)
mus = np.zeros((N, 2)); fx = np.zeros((N, 2))
def tt(d): return np.arange(int(d * SR)) / SR
def put(b, s, t, g=1, pan=0):
    n = int(t * SR)
    if n >= N or n < 0: return
    s = s[:N - n] * g; b[n:n + len(s), 0] += s * min(1, 1 - pan); b[n:n + len(s), 1] += s * min(1, 1 + pan)
def filt(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(f / (1 + (lo / np.maximum(q, 1)) ** 4) / (1 + (q / hi) ** 4), len(x))
def noise(d, lo, hi): x = filt(rng.standard_normal(int(d * SR)), lo, hi); return x / np.abs(x).max()
def swp(d, a, b, k=6): t = tt(d); f = b + (a - b) * np.exp(-k * t / d); return np.sin(2 * np.pi * np.cumsum(f) / SR)
kick = np.tanh(2.2 * swp(.32, 190, 46, 9) * np.exp(-tt(.32) * 9))
clap = noise(.22, 900, 7000) * np.exp(-tt(.22) * 22) + .4 * swp(.22, 260, 170) * np.exp(-tt(.22) * 26)
hat = noise(.06, 7000, 15000) * np.exp(-tt(.06) * 70)
def bass(f, d): t = tt(d); return np.tanh(2.6 * np.sin(2 * np.pi * f * t)) * np.exp(-t * 2.2) * np.minimum(1, (d - t) * 60)
def bell(f, d=.5): t = tt(d); return (np.sin(2 * np.pi * f * t + 2.2 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t * 9)) + .4 * np.sin(4 * np.pi * f * t)) * np.exp(-t * 7)
BPM = 138; S16 = 60 / BPM / 4; m = lambda n: 440 * 2 ** ((n - 69) / 12)
roots = [33, 33, 29, 31]; mel = [69, None, None, 72, None, None, 76, None, 74, None, 72, None, 69, None, 67, None]
lo, hi = E["stuck"] - .02, E["swap"] + .2            # beat drops out while it is stuck
for i in range(int(E["total"] / S16)):
    t = i * S16; b = i // 16; s = i % 16
    if lo < t < hi or t > E["total"] - .5: continue
    calm = E["get"] + .9 < t < lo
    if s in (0, 6, 10) and not calm: put(mus, kick, t, .8)
    if s in (4, 12) and not calm: put(mus, clap, t, .42)
    if s % 2 == 0 or s in (13, 15): put(mus, hat, t, .16 if s % 4 else .24, .3 if s % 4 else -.3)
    if s in (0, 6, 10): put(mus, bass(m(roots[b % 4]), S16 * 5), t, .42)
    n = mel[s]
    if n: put(mus, bell(m(n + (-4 if b % 4 == 2 else -2 if b % 4 == 3 else 0))), t, .15, .35 * (-1) ** i)
# effects
def whoosh(t, g=.35):
    d = .42; x = noise(d, 500, 5000) * np.sin(np.pi * tt(d) / d) ** 2; put(fx, x, t - .25, g)
def tap(t, g=.5): put(fx, swp(.07, 1500, 520) * np.exp(-tt(.07) * 45), t, g)
def hit(t, g=.5): put(fx, np.tanh(3 * swp(.5, 130, 38) * np.exp(-tt(.5) * 7)), t, g); put(fx, noise(.25, 200, 6000) * np.exp(-tt(.25) * 18), t, g * .5)
for t in E["groups"]: whoosh(t, .2)
for t in E["hits"]: hit(t, .28)
for k in ("openAS", "sb", "ent", "get", "hold", "un", "ok", "ps", "ins"): tap(E[k])
for i in range(6): put(fx, noise(.03, 1500, 9000) * np.exp(-tt(.03) * 130), E["typ"] + i * .14, .5)
t0 = E["get"] + 1.0
while t0 < E["stuck"] - .1: put(fx, swp(.05, 2100, 1700) * np.exp(-tt(.05) * 80), t0, .25); t0 += .4
for k in (0, .24): x = tt(.19); put(fx, np.tanh(3 * np.sin(2 * np.pi * 138 * x) + 2 * np.sin(2 * np.pi * 146 * x)) * np.minimum(1, (.19 - x) * 90), E["stuck"] + .42 + k, .22)
whoosh(E["swap"] + .25, .6)
put(fx, noise(.7, 90, 3500) * np.exp(-tt(.7) * 7), E["gone"], .6); hit(E["gone"], .5)
d = E["done"] - E["ins"] - .1; put(fx, swp(d, 260, 900, -1.5) * np.linspace(.2, 1, int(d * SR)), E["ins"] + .1, .07)
for i, n in enumerate((76, 80, 83, 88)): put(fx, bell(m(n), .6), E["done"] + i * .07, .22)
hit(E["open"], .9); put(fx, noise(1.6, 3000, 14000) * np.exp(-tt(1.6) * 2.6), E["open"], .22)
for i in range(7): put(fx, bell(m(88 + i % 2 * 5), .25), E["open"] + 1.9 + i * .31, .09)
v = sf.read("work/voice.wav")[0]; v = np.pad(v, (0, max(0, N - len(v))))[:N]
def level(x):
    sf.write("work/_.wav", x, SR); e = subprocess.run(["ffmpeg", "-hide_banner", "-i", "work/_.wav", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(e.rsplit("I:", 1)[1].split()[0])
v = v * 10 ** ((-15 - level(v)) / 20)
env = np.convolve(np.abs(v[::48]), np.ones(160) / 160, "same"); env = np.repeat(np.clip(env / .05, 0, 1), 48)[:N]; env = np.pad(env, (0, N - len(env)))
mus *= 10 ** ((-20 - level(mus)) / 20); mus *= (1 - .62 * env)[:, None]; fx *= (1 - .4 * env)[:, None]
mix = mus + fx * .55 + v[:, None]; n = int(.5 * SR); mix[-n:] *= np.linspace(1, 0, n)[:, None]
sf.write("work/mix.wav", mix, SR, subtype="FLOAT")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "work/mix.wav", "-af", "loudnorm=I=-14:TP=-1.5:LRA=11,alimiter=limit=0.84:level=false", "-ar", "48000", "work/audio.wav"], check=True)
