"""Camcorder look, on-screen display and titles; muxes the film. python3 grade.py FRAMES WAV OUT.mp4 [--still t,t,...]"""
import os, subprocess, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
from cut import AT, KEEP, SEQ, SPANS
HERE = os.path.dirname(os.path.abspath(__file__)); FPS, W, Hh = 24, 1280, 720; src = sys.argv[1]; rng = np.random.default_rng(2)
FONT = lambda s: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", s); F1 = FONT(26)
yy, xx = np.mgrid[0:Hh, 0:W].astype(np.float32); R = np.hypot((xx-W/2)/(W/2), (yy-Hh/2)/(Hh/2))
VIG = (1-.5*np.clip(R-.35, 0, 1)**1.5)[..., None]; TUBE = np.clip((1.22-R)/.25, 0, 1)[..., None]; SCAN = (.94+.06*np.cos(yy*np.pi))[..., None]
CARD = {k: np.asarray(Image.open(f"{HERE}/assets/{k}.png").convert("RGBA")).astype(np.float32)/255 for k in ("card1", "card2", "title", "end")}
GRAIN = [cv2.resize(rng.standard_normal((Hh//2, W//2, 3)).astype(np.float32), (W, Hh)) for _ in range(16)]
def osd(t, shot, st):
    im = Image.new("RGBA", (W, Hh)); d = ImageDraw.Draw(im); c = (235, 235, 225, 215)
    if int(t*1.4) % 2 == 0: d.ellipse((52, 46, 72, 66), fill=(225, 30, 25, 230))
    s = int(t)+41*60+7; d.text((84, 41), "REC", font=F1, fill=c); d.text((52, Hh-70), f"AM 3:{s//60%60:02d}:{s%60:02d}\nOCT.13 1997".split("\n")[0], font=F1, fill=c)
    d.text((W-230, Hh-70), "OCT.13.1997", font=F1, fill=c)
    low = shot in ("night", "dark", "behind", "fallen"); lv = 2 if shot == "hall" else 1 if not low else 0
    if not (low and int(t*3) % 2):
        d.rectangle((W-118, 46, W-64, 68), outline=c, width=3); d.rectangle((W-64, 52, W-58, 62), fill=c)
        for i in range(lv+1): d.rectangle((W-112+i*16, 52, W-100+i*16, 62), fill=(225, 40, 30, 230) if low else c)
    if shot == "night": d.text((W//2-90, 41), "NIGHT SHOT", font=F1, fill=c)
    return np.asarray(im).astype(np.float32)/255
def over(a, b): return a*(1-b[..., 3:])+b[..., :3]*b[..., 3:]
def near(t, *at): return max([max(0., 1-abs(t-x)/w) for x, w in at]+[0.])
A = AT; GL = [(A["hall"], .25), (A["hall"]+6.2, .15), (A["cellar"], .16), (A["night"], .2), (A["night"]+6.9, .12), (A["night"]+9.05, .12), (A["night"]+11.95, .3), (A["night"]+15.8, .4),
     (A["behind"], .15), (A["behind"]+10.0, .1), (A["behind"]+11, .25), (A["fallen"], .4), (A["fallen"]+9, .12), (A["fallen"]+12, .5)]
GL += [(a, .14) for a, _ in SPANS[1:14]] # the tape skips at every cut
def frame(i):
    t = i/FPS; name, s0, d = next(x for x in SEQ[::-1] if t >= x[1]-1e-6); u = t-s0
    if name in CARD:
        a = np.clip(min(u/.7 if name != "title" else 1, (d-u)/.7), 0, 1); c = CARD[name]; im = c[..., :3]*c[..., 3:]*a
        if name == "title" and (u < .25 or 2.9 < u < 3.05): im = np.roll(im, int(rng.integers(-40, 40)), 1)*rng.uniform(.4, 1.6)
        im = im+GRAIN[i % 16]*.012
    elif name == "static": im = np.repeat(cv2.resize(rng.uniform(0, 1, (240, 426)).astype(np.float32), (W, Hh), interpolation=0)[..., None], 3, 2)*rng.uniform(.5, 1)
    elif name.startswith("gone"): im = np.zeros((Hh, W, 3), np.float32)
    else:
        p = f"{src}/{name}_{int(round(u*FPS)):04d}.jpg"
        if os.path.exists(p): im = cv2.resize(cv2.imread(p)[..., ::-1], (W, Hh), interpolation=cv2.INTER_CUBIC).astype(np.float32)/255
        elif name == "dark" or name == "cellar" and u > 13.8 or "--still" in sys.argv: im = np.zeros((Hh, W, 3), np.float32)
        else: raise SystemExit("missing "+p)
        im = im+.45*cv2.resize(cv2.GaussianBlur(cv2.resize(np.maximum(im-.55, 0), (W//8, Hh//8)), (0, 0), 7), (W, Hh))+.12*cv2.GaussianBlur(im, (0, 0), 9) # bloom
        if name == "night":
            y = (im@np.array([.4, .45, .15], np.float32))[..., None]; y = np.clip(y*2.1+.03, 0, 1.3)**.85+GRAIN[i % 16][..., :1]*.07
            im = (y*np.array([.24, .95, .36])+np.maximum(y-.75, 0)*np.array([1., .4, .9]))*TUBE
            if u > 15.2: im *= max(0, 1-(u-15.2)/.7)*(.6+.4*np.sin(u*60))
        else: im = im*1.15*np.array([1.02, 1., .94])+.008+GRAIN[i % 16]*(.022+.03*np.sqrt(np.clip(im, 0, 1)))
        im = np.stack([np.roll(im[..., 0], 2, 1), im[..., 1], np.roll(im[..., 2], -2, 1)], 2)*VIG # colour fringing
        im = over(im.astype(np.float32), osd(t, name, u))*SCAN
    g = near(t, *GL)
    if g > 0:
        sh = (np.cumsum(rng.standard_normal(Hh//12+1))*9*g).repeat(12)[:Hh].astype(int); im = im[np.arange(Hh)[:, None], (np.arange(W)[None]+sh[:, None]) % W]
        y = int(rng.integers(0, Hh-60)); im[y:y+int(50*g)+4] += rng.uniform(0, .6, (min(int(50*g)+4, Hh-y), W, 1))*g; im = np.stack([np.roll(im[..., 0], int(14*g), 1), im[..., 1], np.roll(im[..., 2], -int(14*g), 1)], 2)
    return (np.clip(im, 0, 1)*255).astype(np.uint8)
if "--still" in sys.argv:
    ts = [float(x) for x in sys.argv[-1].split(",")]; fs = [cv2.resize(frame(int(x*FPS)), (640, 360), interpolation=cv2.INTER_AREA) for x in ts]; fs += [fs[0]*0]*(-len(fs) % 3)
    Image.fromarray(np.concatenate([np.concatenate(fs[i:i+3], 1) for i in range(0, len(fs), 3)])).save(sys.argv[3])
else:
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{Hh}", "-r", str(FPS), "-i", "-", "-i", sys.argv[2], "-c:v", "libx264", "-preset", "medium", "-crf", "23", "-maxrate", "6M", "-bufsize", "12M", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart", sys.argv[3]], stdin=subprocess.PIPE)
    for i in [i for a, b in SPANS for i in range(int(round(a*FPS)), int(round(b*FPS)))]: ff.stdin.write(frame(i).tobytes())
    ff.stdin.close(); sys.exit(ff.wait())
