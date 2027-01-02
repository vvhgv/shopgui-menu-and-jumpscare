"""Voices, game sounds and the drone of the house for the ten-minute video -> work10/mix.wav"""
import json, glob, re, wave, numpy as np
SR = 44100; N = SR * 600; say = json.load(open('work10/say.json')); D = json.load(open('work10/lines.json')); P = json.load(open('work10/plan.json'))
sfx = np.zeros(N + SR * 5, np.float32); duck = np.ones(N, np.float32); out = np.zeros((N, 2), np.float32)
for f in glob.glob('work10/sfx_*.raw'): a = np.fromfile(f, np.float32); i = int(re.findall(r'(\d+)\.raw', f)[0]) * SR; sfx[i:i + len(a)] += a[:len(sfx) - i]
amb = np.fromfile('work10/amb.raw', np.float32)[4 * SR:]; L = len(amb) - 4 * SR; x = np.linspace(0, 1, 4 * SR, dtype=np.float32); loop = amb[:L].copy(); loop[:4 * SR] = amb[:4 * SR] * x + amb[L:L + 4 * SR] * (1 - x); drone = np.tile(loop, N // L + 1)[:N]; lvl = np.ones(N, np.float32)
for e in P['E']:
    if e[1] == 'death': lvl[int((e[0]) * SR):int((e[0] + 7.1) * SR)] = .25
    if e[1] == 'win': lvl[int(e[0] * SR):] = .3
lvl = np.convolve(lvl, np.ones(4410) / 4410, 'same')
import os
src = {}  # the director may have swapped two remarks, so find each recording by its words
for f in sorted(glob.glob('work10/lines_[0-9]*.json')):
    for k, v in json.load(open(f)).items(): src[(v['cap'], v['dur'])] = k
for k, t in say.items():
    f = wave.open(f"work10/{src[(D[k]['cap'], D[k]['dur'])]}.wav"); a = np.frombuffer(f.readframes(f.getnframes()), np.int16) / 32768; r = f.getframerate(); a = np.interp(np.arange(int(len(a) * SR / r)) / SR, np.arange(len(a)) / r, a); a /= np.sqrt((a[np.abs(a) > .03] ** 2).mean()) / .17
    cl = D[k]['who'] == 'cl'
    if cl: d = int(.011 * SR); e = np.concatenate([a, np.zeros(d)]); e[d:] += .28 * a; a = e
    a = np.tanh(a * 1.1) * .95; i = int(t * SR); a = a[:N - i]; out[i:i + len(a), 0] += a * (.85 if cl else 1); out[i:i + len(a), 1] += a * (1 if cl else .88); duck[i:i + len(a)] = .5
duck = np.convolve(duck, np.ones(6000) / 6000, 'same'); bed = np.tanh(sfx[:N] * .8) * .8 * (.25 + .75 * duck) + drone * lvl * .9 * duck
out += bed[:, None].astype(np.float32); out = np.tanh(out * 1.05); out *= .93 / np.abs(out).max(); out[:SR] *= np.linspace(0, 1, SR)[:, None]; out[-2 * SR:] *= np.linspace(1, 0, 2 * SR)[:, None]
w = wave.open('work10/mix.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out * 32767).astype(np.int16).tobytes()); print('ok', len(out) / SR, 'bed rms', float(bed.std()))
