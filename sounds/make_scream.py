"""Synthesises murkhide_scream.wav from scratch (no samples). Needs numpy."""
import os, wave
import numpy as np

SR, DUR = 44100, 2.6
n = int(SR * DUR)
t = np.arange(n) / SR
rng = np.random.default_rng(13)


def drift(rate):
    k = int(DUR * rate) + 2
    return np.interp(t * rate, np.arange(k), rng.uniform(-1, 1, k))


def band(x, f, q):
    """Resonance at f Hz, applied in the frequency domain."""
    w = np.fft.rfftfreq(len(x), 1 / SR) + 1e-9
    return np.fft.irfft(np.fft.rfft(x) / (1 + 1j * q * (w / f - f / w)), len(x))


def voice(points, rough, wobble):
    """A throat: buzzing pulses with shaky pitch, shaped by vowel resonances."""
    pitch = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    pitch *= 1 + wobble * drift(38) + 0.025 * np.sin(2 * np.pi * 7.5 * t)
    phase = 2 * np.pi * np.cumsum(pitch) / SR
    buzz = sum(np.sin(k * phase) / k ** 0.7 * (k * pitch < 16000) for k in range(1, 26))
    # fast amplitude flutter is what makes a scream sound harsh and alarming
    buzz *= 1 - rough * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(70 + 25 * drift(12)) / SR))
    breath = rng.normal(0, 1, n) * 0.9
    src = buzz + breath
    return sum(g * band(src, f, q) for f, q, g in
               [(1050, 4, 1.0), (1750, 5, 0.9), (3100, 5, 1.1), (4300, 6, 0.6)])


hi = voice([(0, 520), (.09, 1250), (.5, 1420), (1.3, 1180), (2.0, 640), (2.6, 380)], .65, .05)
mid = voice([(0, 400), (.12, 890), (.7, 980), (1.5, 760), (2.6, 260)], .8, .07)
low = voice([(0, 90), (.2, 170), (1.2, 140), (2.6, 60)], .9, .1)
mix = sum(g * v / np.std(v) for g, v in [(1.0, hi), (.6, mid), (.55, low)])
mix *= np.interp(t, [0, .025, .9, 1.5, 2.1, 2.3], [0, 1, 1, .75, .15, 0])
mix = np.tanh(mix * 1.3)

m = int(SR * 1.1)  # dark room echo
room = rng.normal(0, 1, m) * np.exp(-np.arange(m) / SR * 5)
room /= np.sqrt(np.sum(room ** 2))
size = n + m
wet = np.fft.irfft(np.fft.rfft(mix, size) * np.fft.rfft(room, size), size)
out = wet * .35
out[:n] += mix
out *= np.interp(np.arange(size), [0, size - SR * .5, size - 1], [1, 1, 0])
out *= 0.89 / np.max(np.abs(out))

path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "murkhide_scream.wav")
with wave.open(path, "wb") as f:
    f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
    f.writeframes((out * 32767).astype("<i2").tobytes())
print(path, round(size / SR, 2), "s")
