"""Speaks every line of the script with Piper (public-domain voices: bryce and john).
Usage, from this folder: python voices.py <folder with bryce.onnx and john.onnx>"""
import wave,sys,json,os
import numpy as np
from piper_tts import PiperVoice, SynthesisConfig
L=[("m1","man","How do I build a game, with A.I.?"),
("c1","cl","I'm Claude Code. I can build you a game, man!"),
("m2","man","How? Claude Code, you're just an A.I.!"),
("c2","cl","I can make video. And voice. And games, man."),
("m3","man","Okay then. Build me a horror game, Claude Code!"),
("c3","cl","Okay! One second, please."),
("c4","cl","Done. Your horror game is ready."),
("m4","man","Whoa. You really built it! It is so dark in here."),
("m5","man","Wait. What was that noise?"),
("m6","man","Oh no. Oh no, no, no. Run!"),
("c5","cl","So. Do you like your game?"),
("m7","man","I love it. Build me another one!")]
V={"man":(PiperVoice.load(sys.argv[1]+"/bryce.onnx"),SynthesisConfig(length_scale=.93,noise_scale=.75,noise_w_scale=.9)),
"cl":(PiperVoice.load(sys.argv[1]+"/john.onnx"),SynthesisConfig(length_scale=.92))}
o={}
os.makedirs("work",exist_ok=True)
for i,w,t in L:
    v,c=V[w]
    with wave.open(f"work/{i}.wav","wb") as f: v.synthesize_wav(t,f,syn_config=c)
    with wave.open(f"work/{i}.wav") as f: sr=f.getframerate(); a=np.frombuffer(f.readframes(f.getnframes()),np.int16)/32768
    n=sr//30; e=np.array([np.sqrt((a[k:k+n]**2).mean()) for k in range(0,len(a),n)]); e=np.clip(e/np.percentile(e,95),0,1)
    cap=t.replace("A.I.","AI").replace("game, with","game with").replace("AI?!","AI?")
    o[i]=dict(who=w,text=t,cap=cap,dur=round(len(a)/sr,3),env=[round(float(x),2) for x in e])
json.dump(o,open("work/lines.json","w")); print({k:v["dur"] for k,v in o.items()})
