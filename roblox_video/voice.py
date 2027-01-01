"""Speaks the script with Kokoro (open model, two stock male voices blended), then gives it
a radio-style chain and finds when each word is said.
Usage: python voice.py <model folder> <work folder>"""
import sys, json, subprocess, os
import numpy as np, soundfile as sf
import kokoro_onnx
M, W = sys.argv[1], sys.argv[2]
os.makedirs(W, exist_ok=True)
MIX = {"am_fenrir": .6, "am_michael": .4}
NAMES = ["am_fenrir", "am_michael"]
np.savez(f"{W}/voices.npz", **{n: np.fromfile(f"{M}/{n}.bin", np.float32).reshape(-1, 1, 256) for n in NAMES})
k = kokoro_onnx.Kokoro(f"{M}/model.onnx", f"{W}/voices.npz",
                       vocab_config={"vocab": json.load(open(f"{M}/tokenizer.json"))["model"]["vocab"]})
style = sum(w * k.voices[n] for n, w in MIX.items())
# id, text, speed, silence after it
L = [("hook", "Want to download Roblox, and play it?", .98, .4),
     ("store", "Go to the App Store!", .95, .75),
     ("search", "Tap search, and type: Roblox.", .93, .9),
     ("get", "Then hit download!", .95, 1.0),
     ("wait", "Now wait.", .85, 1.3),
     ("stuck", "Wait, is it stuck?", .88, .7),
     ("delete", "On Android? Delete Roblox!", .95, 1.7),
     ("back", "Then download it back!", .95, 2.3),
     ("boom", "Boom! It works! Now go play!", .95, 2.6)]
FX = ("asetrate=23200,aresample=48000,highpass=f=70,equalizer=f=130:t=q:w=1:g=4,equalizer=f=350:t=q:w=1.2:g=-2.5,equalizer=f=3500:t=q:w=1.2:g=3,"
      "treble=f=9000:g=2.5,acompressor=threshold=-20dB:ratio=4:attack=5:release=90:makeup=6dB,"
      "asoftclip=type=tanh:threshold=0.9,aecho=0.9:0.5:28|61:0.10|0.06,aresample=48000")
from faster_whisper import WhisperModel
wh = WhisperModel(f"{M}/../whisper", compute_type="int8")
t, out, track = .15, [], []
for i, text, sp, gap in L:
    a, sr = k.create(text, voice=style, speed=sp, lang="en-us")
    sf.write(f"{W}/raw.wav", a, sr)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{W}/raw.wav", "-af", FX, "-ac", "1", f"{W}/{i}.wav"], check=True)
    a, sr = sf.read(f"{W}/{i}.wav")
    pcm = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{W}/{i}.wav", "-ar", "16000", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    seg = list(wh.transcribe(np.frombuffer(pcm, np.float32).copy(), word_timestamps=True, initial_prompt="Roblox, App Store, Android")[0])
    words = [(w.word.strip(), round(float(w.start), 2), round(float(w.end), 2)) for s in seg for w in s.words][:len(text.split())]
    out.append(dict(id=i, text=text, start=round(t, 3), dur=round(len(a) / sr, 3), words=words))
    print(out[-1])
    track.append((t, a)); t += len(a) / sr + gap
v = np.zeros(int(t * 48000) + 1)
for s, a in track:
    n = int(s * 48000); v[n:n + len(a)] += a
sf.write(f"{W}/voice.wav", v, 48000)
json.dump(dict(total=round(t, 2), lines=out), open(f"{W}/lines.json", "w"), indent=1)
print("total", t)
