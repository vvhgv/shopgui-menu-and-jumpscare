"""Renders "Murkhide Phonk", an original hard phonk track. Needs numpy + ffmpeg."""
import json, os, subprocess, sys, wave
import numpy as np
SR = 44100; BPM = 138; ST = 60 / BPM / 4; BAR = 16 * ST
HERE = os.path.dirname(os.path.abspath(__file__)); rng = np.random.default_rng(66)
# I intro, G groove, R kick roll, S siren break, D drop, H half-time, E second drop
FORM = "IIII" "GGGGGGGG" "RR" "SS" "DDDDDDDD" "HHHH" "RR" "SS" "EEEEEEEE" "X"
N = int(len(FORM) * BAR * SR)
bus = {k: np.zeros((2, N)) for k in ("drum", "bass", "bell", "fx")}; duck = np.ones(N)
TR = -4                                                       # whole track sits in C# minor
KICKS = []
hz = lambda m: 440 * 2 ** ((np.asarray(m, float) - 69) / 12)
tt = lambda d: np.arange(int(d * SR)) / SR

def put(b, x, t, g=1., pan=0.):
    i = int(t * SR); x = x[:max(0, N - i)]
    bus[b][0, i:i + len(x)] += x * g * min(1, 1 - pan); bus[b][1, i:i + len(x)] += x * g * min(1, 1 + pan)

def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4), len(x))

t = tt(.3); KICK = np.tanh(2.2 * np.tanh(7 * np.sin(2 * np.pi * (44 * t + 6.5 * (1 - np.exp(-t * 34)))) * np.exp(-t * 8)) + .25) * np.minimum(1, (.3 - t) / .05)
KICK[:300] += rng.normal(size=300) * np.linspace(.5, 0, 300)
t = tt(.28); CLAP = band(rng.normal(size=len(t)), 900, 7000) * sum(np.where(t >= d, np.exp(-np.maximum(0, t - d) * k), 0) for d, k in ((0, 120), (.011, 120), (.023, 17)))
CLAP = np.tanh(CLAP * 1.6)
t = tt(.06); HAT = band(rng.normal(size=len(t)), 7500, 16000) * np.exp(-t * 75)
t = tt(.25); OPEN = band(rng.normal(size=len(t)), 7000, 15000) * np.exp(-t * 14)
t = tt(2.5); CRASH = band(rng.normal(size=len(t)), 3000, 14000) * np.exp(-t * 2)

def kick(at, g=1.):
    KICKS.append((round(at, 4), g))
    put("drum", KICK, at, .95 * g); i = int(at * SR); n = int(.2 * SR); e = duck[i:i + n]
    e[:] = np.minimum(e, 1 - .8 * g * (1 - np.linspace(0, 1, n)[:len(e)] ** 1.5))

def cowbell(m, d=.3, drive=2.5):
    t = tt(d); f = hz(m + TR); sq = lambda r: np.tanh(4 * np.sin(2 * np.pi * f * r * t))
    x = (sq(1) + .75 * sq(1.504)) * (.75 * np.exp(-t * 13) + .25 * np.exp(-t * 5))
    return np.tanh(drive * band(x, 260, 5200)) * np.minimum(1, (d - t) / .02)

def bass(m, d, slide=None, drive=5):
    t = tt(d); lift = TR + (12 if m + TR < 23 else 0); p = np.full(len(t), float(m + lift)); m = m + lift
    if slide is not None:
        slide += lift; p += (slide - m) * np.clip((t - d * .45) / (d * .4), 0, 1)
    x = np.sin(2 * np.pi * np.cumsum(hz(p)) / SR)
    return np.tanh(drive * x + .8) * np.minimum(1, t / .004) * np.minimum(1, (d - t) / .02) * np.exp(-t * 1.2)

def reese(m, d):
    """Detuned growl an octave up, its filter snarling open and shut."""
    t = tt(d); x = 0
    for det in (-.22, 0, .19):
        ph = 2 * np.pi * hz(m + TR + 12 + det) * t
        for k in range(1, 15):
            x = x + np.sin(k * ph) / k * np.exp(-((k - 2 - 9 * np.abs(np.sin(np.pi * t / (4 * ST)))) / 3.5) ** 2)
    return np.tanh(3 * x) * np.minimum(1, t / .01) * np.minimum(1, (d - t) / .03)

def choir(notes, d):
    t = tt(d); x = 0
    for m in notes:
        for det in (-.12, .05, .14):
            f = hz(m + TR + det); ph = 2 * np.pi * f * t + rng.uniform(0, 6) + .5 * np.sin(2 * np.pi * 4.7 * t + m)
            for k in range(1, 12):                            # "ooh" formants near 380 and 850 Hz
                a = np.exp(-((k * f - 380) / 160) ** 2) + .45 * np.exp(-((k * f - 850) / 130) ** 2) + .05 / k
                x = x + a * np.sin(k * ph)
    return x / 6 * np.minimum(1, t / .25) * np.minimum(1, (d - t) / .25)

def toll(m, d=3.5):
    t = tt(d); return sum(a * np.sin(2 * np.pi * hz(m + TR) * q * t) * np.exp(-t * k) for q, a, k in
                          ((.5, .6, .8), (1, 1, 1.2), (1.19, .7, 1.5), (1.56, .5, 2), (2, .6, 2.2), (2.74, .35, 3.5), (4.07, .2, 6)))

def growl(d):
    """The monster: breath and a dropping throat rattle."""
    t = tt(d); u = t / d; rate = 2 * np.pi * np.cumsum(70 - 42 * u) / SR
    x = (np.maximum(0, np.sin(rate)) ** 6) * (1 + .8 * rng.normal(size=len(t)))
    x = band(x, 180, 900) * 2 + band(x, 1100, 1700)
    return np.tanh(6 * x) * np.sin(np.pi * u ** .7) ** .6

def siren(pts, d):
    """Detuned saw gliding through (fraction, midi) points."""
    t = tt(d); p = np.interp(t / d, *zip(*pts)) + .12 * np.sin(2 * np.pi * 5.5 * t); x = 0
    for det in (-.1, .1):
        ph = 2 * np.pi * np.cumsum(hz(p + TR - 3 + det)) / SR; x = x + sum(np.sin(k * ph) / k for k in range(1, 9))
    return np.tanh(x) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .05)

# F minor, two-bar cowbell hooks: (step, note)
H1 = [(0,77),(3,77),(6,78),(8,77),(11,71),(14,72), (16,77),(19,77),(22,80),(24,78),(26,77),(28,71),(30,72)]
H2 = [(0,77),(2,77),(3,84),(6,83),(8,77),(10,78),(11,77),(14,71), (16,77),(18,77),(19,80),(22,84),(24,83),(26,78),(28,77),(30,71)]
ROOT = [29, 29, 30, 35]                                      # i i bII bV: no comfort anywhere
BL = [(0,3),(3,3),(6,2),(8,3),(11,3),(14,2)]
since = 0
for b, s in enumerate(FORM):
    T = b * BAR; since = 0 if b == 0 or FORM[b - 1] != s else since + 1; at = lambda k: T + k * ST
    r = ROOT[since % 4]; drop = s in "DE"
    if s in "IGDEH":
        for k, m in (H2 if s == "E" or (s == "D" and since >= 4) else H1):
            if k // 16 == since % 2:
                x = cowbell(m, drive=4 if drop else 2.5)
                if s == "I": x = band(x, 200, 500 + 500 * since)
                put("bell", x, at(k % 16), .34 if s != "I" else .5, .12 * (-1) ** k)
                if drop: put("bell", cowbell(m - 12, drive=4), at(k % 16), .2, -.15)
    if s == "G":
        for k in (0, 4, 8, 12): kick(at(k))
    if drop:
        for k in (0, 3, 4, 6, 8, 11, 12) + ((14,) if since % 2 else ()): kick(at(k), 1 if k % 4 == 0 else .75)
    if s == "H":
        for k in (0, 6, 10): kick(at(k))
        put("drum", CLAP, at(8), .5)
    if s in "GDE":
        for k in (4, 12): put("drum", CLAP, at(k), .42)
        for k in range(16): put("drum", HAT, at(k) + (.008 if k % 2 else 0), .5 if k % 4 == 2 else .28, .25 * (-1) ** k)
        for k in (2, 6, 10, 14): put("drum", OPEN, at(k), .22)
        if since % 4 == 3:
            for j in range(6): put("drum", HAT, at(14) + j * ST / 3, .25 + .05 * j)
        for k, n in BL:
            put("bass", bass(r + 12 * (k == 11), n * ST * .95, r + 12 if k == 14 and since % 2 else None, 9 if drop else 4), at(k), .55 if drop else .45)
    if drop:
        for k, n in BL: put("bass", reese(r if r < 33 else r - 12, n * ST * .9), at(k), .17)
        put("fx", choir([r + 24, r + 27, r + 31], BAR), T, .10)
    if s in "IH":
        put("fx", choir([r + 24, r + 27, r + 31] + ([r + 12] if s == "H" else []), BAR), T, .2)
        if since % 2 == 0: put("fx", toll(53), T, .22)
    if s == "H": put("bass", bass(r, BAR * .97, r - 5 if since == 3 else None, 7), T, .5)
    if s == "R":
        for k in range(0, 16, 2 if since == 0 else 1): kick(at(k), .7 + .3 * k / 16)
        for k in range(16): put("drum", CLAP, at(k), .08 + .2 * (since * 16 + k) / 32)
        if since == 0: put("fx", siren([(0, 65), (1, 84)], 2 * BAR), T, .12)
    if s == "S" and since == 1: put("fx", growl(BAR * .8), T, .75)
    if s == "S" and since == 0:
        kick(T); put("fx", siren([(0,77),(.2,89),(.45,89),(.55,84),(.7,87),(1,65)] if b < 20 else
                                 [(0,89),(.25,77),(.35,91),(.6,91),(1,68)], 2 * BAR - 2 * ST), T, .3)
        t = tt(BAR); put("fx", band(rng.normal(size=len(t)), 800, 9000) * (t / BAR) ** 3, T + BAR - ST, .35)
    if (drop or s in "GH") and since == 0 or s == "X":
        put("drum", CRASH, T, .4); t = tt(1.4)
        put("bass", np.sin(2 * np.pi * (34 * t + 6 * (1 - np.exp(-t * 7)))) * np.exp(-t * 2.5), T, .7)
    if s == "X": kick(T); put("bell", cowbell(65, 1.2), T, .4)

# Echo and a short dark room on bells and siren, both ducked by the kick.
for k, wet in (("bell", .22), ("fx", .4)):
    for c in range(2):
        d = int((3 + c * .06) * ST * SR); x = bus[k][c]; e = np.zeros(N); e[d:] += x[:-d] * wet; e[2 * d:] += x[:-2 * d] * wet * .45
        bus[k][c] += e
mix = bus["drum"] + bus["bass"] * duck + bus["bell"] * (.45 + .55 * duck) + bus["fx"] * (.4 + .6 * duck)
f = np.fft.rfftfreq(N, 1 / SR)                                # tame the sub, sharpen the bite, so phones can hear it too
eq = .5 + .35 / (1 + (90 / np.maximum(f, 1)) ** 3) + 1.5 / (1 + (800 / np.maximum(f, 1)) ** 2)
mix = np.stack([np.fft.irfft(np.fft.rfft(c) * eq, N) for c in mix])
mix = .6 * np.tanh(mix * 1.5) + .4 * np.clip(mix * 1.1, -1, 1)  # the slammed, clipped phonk master
mix[:, -int(.3 * SR):] *= np.linspace(1, 0, int(.3 * SR)); mix *= .89 / np.abs(mix).max()
wav = os.path.join(HERE, "murkhide_phonk.wav")
with wave.open(wav, "wb") as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((mix.T * 32767).astype("<i2").tobytes())
for ext, a in (("ogg", ["-c:a", "libvorbis", "-q:a", "6"]), ("mp3", ["-b:a", "192k"])):
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, *a, wav[:-3] + ext], check=True)
os.remove(wav)
if len(sys.argv) > 1:                                         # timing data for the dance video
    json.dump(dict(bpm=BPM, bar=BAR, form=FORM, length=N / SR, kicks=sorted(KICKS)), open(sys.argv[1], "w"))
n = int(BAR * SR)
print(f"{N / SR:.1f}s; bar RMS:", " ".join(f"{s}{mix[:, i * n:(i + 1) * n].std():.2f}" for i, s in enumerate(FORM)))
S = np.abs(np.fft.rfft(mix.mean(0))) ** 2; f = np.fft.rfftfreq(N, 1 / SR)
print("bands", [(l, h, round(float(S[(f >= l) & (f < h)].sum() / S.sum()), 2)) for l, h in ((0,60),(60,150),(150,400),(400,1000),(1000,3000),(3000,11000))])
