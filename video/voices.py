"""Speaks every line of the script with Kokoro (Apache 2.0) through sherpa-onnx 1.13.0 (2.x needs a lexicon file).
Usage, from this folder: python voices.py <kokoro-en-v0_19 folder> [man voice] [Claude voice] [output folder]
Voices: 5 am_adam, 6 am_michael, 9 bm_george, 10 bm_lewis"""
import wave, sys, json, os
import numpy as np, sherpa_onnx as so
K = sys.argv[1]; MAN, CL = (int(x) for x in (sys.argv[2:4] or (6, 10))); OUT = sys.argv[4] if len(sys.argv) > 4 else 'work'
# id, speaker, words, longest time the picture leaves for it, speed
L = [("m1", "man", "How do I build a game with AI?", 3.2, .89),
("c1", "cl", "I'm Claude Code. I can build you a game, man!", 3.6, .89),
("m2", "man", "How? Claude Code, you're just an AI!", 3.3, .89),
("c2", "cl", "I can make video. And voice. And games, man.", 3.9, .89),
("m3", "man", "Okay then. Build me a horror game, Claude Code!", 4.0, .89),
("c3", "cl", "Okay! One second, please.", 2.9, .86),
("c4", "cl", "Done. Your horror game is ready.", 3.1, .86),
("m4", "man", "Whoa. You really built it! It is so dark in here.", 5.0, .89),
("m5", "man", "Wait. What was that noise?", 3.0, .86),
("m6", "man", "Oh no. Oh no, no, no. Run!", 3.4, .98),
("c5", "cl", "So. Do you like your game?", 2.4, .89),
("m7", "man", "I love it. Build me another one!", 2.7, .89)]
tts = so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(kokoro=so.OfflineTtsKokoroModelConfig(model=K + '/model.onnx', voices=K + '/voices.bin', tokens=K + '/tokens.txt', data_dir=K + '/espeak-ng-data'), num_threads=2), max_num_sentences=1))
def speak(t, sid, speed):
    r = tts.generate(t, sid=sid, speed=speed); a = np.array(r.samples, np.float32); on = np.flatnonzero(np.abs(a) > .012); return a[max(0, on[0] - 300):on[-1] + 1800], r.sample_rate
o = {}; os.makedirs(OUT, exist_ok=True)
for i, w, t, room, speed in L:
    a, sr = speak(t, MAN if w == 'man' else CL, speed)
    while len(a) / sr > room: speed *= max(1.04, len(a) / sr / room); a, sr = speak(t, MAN if w == 'man' else CL, speed)
    a = a / np.abs(a).max() * .95
    with wave.open(f'{OUT}/{i}.wav', 'wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(sr); f.writeframes((a * 32767).astype(np.int16).tobytes())
    n = sr // 30; e = np.array([np.sqrt((a[k:k + n] ** 2).mean()) for k in range(0, len(a), n)]); e = np.clip(e / np.percentile(e, 95), 0, 1)
    o[i] = dict(who=w, text=t, cap=t, dur=round(len(a) / sr, 3), speed=round(speed, 2), env=[round(float(x), 2) for x in e])
json.dump(o, open(OUT + '/lines.json', 'w')); print(MAN, CL, {k: (v['dur'], v['speed']) for k, v in o.items()})
