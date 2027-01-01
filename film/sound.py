"""Every sound is synthesised here; no samples. python3 sound.py out.wav"""
import sys, numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
from cut import AT, SPANS, TOTAL
from cut import STEPS
SR = 48000; rng = np.random.default_rng(13); N = int(TOTAL*SR); dry = np.zeros((N, 2)); wet = np.zeros((N, 2))
T = lambda d: np.arange(int(d*SR))/SR
noise = lambda d: rng.standard_normal(int(d*SR))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def norm(x): return x/(np.abs(x).max()+1e-9)
def osc(f): return np.cumsum(f)/SR*2*np.pi
def slow(d, rate): # smooth random curve, 0..1
    k = rng.uniform(0, 1, int(d*rate)+4); return np.interp(T(d)*rate, np.arange(len(k)), k)
def put(x, t, g=1., pan=0., rev=.3):
    i = int(t*SR); x = x[:max(0, N-i)]; s = np.stack([x*np.cos((pan+1)*np.pi/4), x*np.sin((pan+1)*np.pi/4)], 1)*g
    dry[i:i+len(x)] += s; wet[i:i+len(x)] += s*rev
def fade(x, a=.02, b=.05):
    n = len(x); a, b = max(1, int(a*SR)), max(1, int(b*SR)); x = x.copy(); x[:a] *= np.linspace(0, 1, a)[:len(x[:a])]; x[-b:] *= np.linspace(1, 0, b); return x

def step(heavy=False):
    t = T(.9 if heavy else .28)
    if heavy: return norm(np.sin(osc(70*np.exp(-t*7)+28))*np.exp(-t*6)+.5*norm(lp(noise(.9), 500))*np.exp(-t*18)+.25*norm(hp(noise(.9), 2500))*np.exp(-((t-.06)/.02)**2))
    return norm(np.sin(osc(95*np.exp(-t*20)+45))*np.exp(-t*28)+.6*norm(bp(noise(.28), 200, 1500))*np.exp(-t*40))
def breath(d=1.1, out=False, deep=False):
    t = T(d); e = np.sin(np.pi*t/d)**1.5; f = (260, 900) if deep else ((500, 1700) if out else (900, 3200))
    x = norm(bp(noise(d), *f))*e
    if deep: x = x*(.6+.4*np.sign(np.sin(osc(28+8*slow(d, 6)))))+.6*norm(np.tanh(3*np.sin(osc(46+10*slow(d, 8)))))*e*slow(d, 20)
    return norm(x)
def growl(d, f0=42, rough=1.):
    f = f0*(1+.35*slow(d, 5)); p = osc(f); x = sum(np.sin(p*k+rng.uniform(0, 6))/k**.6 for k in range(1, 22))
    x = np.tanh(x*(1+rough*np.sin(p*.5)))*(.5+.5*slow(d, 24)); x = bp(x, 60, 500)+.7*bp(x, 700, 1300)+.3*norm(bp(noise(d), 300, 2000))*slow(d, 30)
    return fade(norm(x), d*.25, d*.35)
def scream(d=1.2):
    t = T(d); x = 0
    for f0 in (310, 437, 623, 911, 1290): x = x+np.tanh(4*np.sin(osc(f0*(1+.5*np.exp(-t*9)-.25*t/d+.08*slow(d, 45)))+5*np.sin(osc(np.full(len(t), f0*.27)))))
    x = norm(x)+.8*norm(hp(noise(d), 1200))+1.2*norm(growl(d, 70))
    return fade(np.tanh(2.2*x), .003, .25)
def creak(d):
    f = 9+38*slow(d, 3)**2; ph = osc(f)/(2*np.pi); tick = np.diff(np.floor(ph), prepend=0) > 0; x = np.zeros(len(f)); x[tick] = rng.uniform(.4, 1, tick.sum())
    t = T(.05); return fade(norm(sum(fftconvolve(x, np.sin(2*np.pi*q*t)*np.exp(-t*90))[:len(x)] for q in (430, 890, 1370, 2210))), .1, .3)
def hit(f=45, d=3.): # low boom
    t = T(d); return norm(np.sin(osc(f*(1+1.5*np.exp(-t*12))))*np.exp(-t*1.6)+.4*norm(lp(noise(d), 300))*np.exp(-t*8))
def string(d, base=880): # bowed-metal dissonance that swells
    t = T(d); x = sum(np.sin(osc(base*r*(1+.006*np.sin(2*np.pi*(4+i*.7)*t)+.05*t/d))) for i, r in enumerate((1, 1.059, 1.414, 1.498, 2.12)))
    return norm(x+.5*bp(noise(d), 2000, 5000))*(t/d)**2.5
def drip():
    t = T(.16); return np.sin(osc(900+1900*t/.16))*np.exp(-t*32)
def knock():
    t = T(.2); return norm(np.sin(osc(np.full(len(t), 150.)))*np.exp(-t*35)+.5*norm(bp(noise(.2), 300, 1400))*np.exp(-t*60))
def static(d): return norm(hp(noise(d), 800)+2*bp(noise(d), 80, 400)*(slow(d, 30) > .5))
def click(): t = T(.03); return norm(hp(noise(.03), 1500))*np.exp(-t*250)

# beds
h, c, n, k, b, f = (AT[x] for x in ("hall", "cellar", "night", "dark", "behind", "fallen"))
live = f+12-h
t = T(live); bed = sum(np.sin(osc(np.full(len(t), q)*(1+.004*slow(live, .5))))*g for q, g in ((36.7, 1), (55.1, .6), (58.3, .5), (110.7, .12)))
put(fade(norm(bed)*(.35+.65*slow(live, .25)), 3, .3), h, .2, 0, .1)
put(fade(norm(lp(noise(live), 220, 1)), 2, .2), h, .07); put(fade(norm(hp(noise(live), 3000, 1)), .1, .05), h, .009, 0, 0) # room, tape hiss
put(fade(norm(np.sin(2*np.pi*50*T(6.2))+.5*np.sin(2*np.pi*150*T(6.2)))*(.6+.4*slow(6.2, 12)), .3, .01), h, .035) # bulb hum
def steps(a, d, hz=1.9, g=.28):
    for i, s in enumerate(np.arange(a, a+d, 1/hz)): put(step(), s+rng.uniform(-.02, .02), g*rng.uniform(.7, 1), (-1)**i*.15)
def breaths(a, d, per, g):
    for i, s in enumerate(np.arange(a, a+d, per)): put(breath(per*.55, i % 2 == 1), s, g*rng.uniform(.8, 1), 0, .05)
def heart(a, d, r0, r1, g):
    s = a
    while s < a+d:
        u = (s-a)/d; q = T(.25)
        for o, m in ((0, 1), (.17, .7)): put(np.sin(osc(62*np.exp(-q*9)+30))*np.exp(-q*16), s+o, g*m*(.4+.6*u), 0, 0)
        s += 60/(r0+(r1-r0)*u)
put(hit(50, 4), .3, .35)
# hall
steps(h+.2, 4.0); steps(h+6.5, 2.6, 1.4, .18); steps(h+12, 2.8, 1.5, .24); breaths(h+1, 13.5, 1.6, .035)
for s in (4.35, 4.55, 4.9, 5.3, 5.5, 5.85): put(click(), h+s, .4, 0, .5); put(static(.05)*.5, h+s, .12)
put(hit(60, 2.5), h+6.2, .5)
for i, s in enumerate((7.0, 7.45, 7.8, 8.07, 8.28, 8.45, 8.58)): put(knock(), h+s, .5*.8**i, 0, .9)
put(fade(norm(bp(noise(2.2), 120, 600))*np.linspace(1, 0, int(2.2*SR)), .1, .3), h+8.2, .14)
put(creak(3.4), h+11.5, .4, 0, .9); put(string(3.4, 620), h+11.6, .16, 0, .6); put(breath(2.2, deep=True), h+12.9, .22, 0, .8)
# cellar
put(static(.25), c, .25, 0, 0); steps(c+.3, 5, 1.7, .26); steps(c+8, 2, 1.7, .2); breaths(c+.5, 14, 1.45, .045)
for s in (1.3, 3.9, 6.1, 8.8, 11.7, 13.1): put(drip(), c+s, .16, rng.uniform(-.8, .8), 1.6)
put(hit(42, 3), c+5.2, .4); put(hit(38, 4), c+10.1, .6); put(string(3.8, 740), c+10.2, .13, 0, .6)
for s in (13.9, 14.05, 14.2, 14.35, 14.5): put(click(), c+s, .4, 0, .4)
put(growl(2.2, 34), c+12.0, .17, .8, 1.3)
# night vision
put(click(), n, .7); u = T(.5); put(np.sin(osc(4000+9000*u/.5))*np.exp(-u*4), n+.03, .05)
put(np.sin(osc(np.full(int(16*SR), 7800.)))*.5, n, .008, 0, 0); breaths(n+.5, 11, 1.15, .06); heart(n+5, 7, 70, 130, .5)
put(hit(34, 4), n+7.35, .9); put(string(4.1, 980), n+7.4, .2, 0, .5); put(growl(2.6, 38), n+8.7, .3, .1, 1.1); put(creak(.6), n+8.9, .25, 0, 1)
put(scream(.65), n+11.25, .62, 0, .5); put(hit(40, 2), n+11.3, .8); put(static(.35), n+11.9, .5, 0, 0)
for i in range(5): put(step(True), n+11.3+i*.13, .5)
steps(n+12.3, 3, 2.8, .3); breaths(n+12.2, 3.8, .7, .1); put(growl(1.5, 45), n+13.2, .2, -.9, 1.2); put(growl(1.4, 45), n+14.5, .24, .9, 1.2)
q = T(.9); put(np.sin(osc(2600*np.exp(-q*3)))*np.exp(-q*3), n+15.5, .06)
# dark: it breathes, closer each time
breaths(k+.2, 1.5, .7, .07)
for i, (s, p) in enumerate(((1.1, -.9), (2.5, .8), (3.8, -.1))): put(breath(1.15, deep=True), k+s, .2+.14*i, p, .5-.15*i)
heart(k, 5, 125, 90, .4)
# behind
put(click(), b, .7); put(click(), b+.25, .5); breaths(b+.6, 6.2, 1.5, .06)
for s in (3.75, 5.55, 6.35): put(drip(), b+s, .3, .1, 1)
put(breath(1.6, deep=True), b+6.3, .38, 0, .3); heart(b+5.5, 4.4, 80, 150, .55); put(string(2.9, 1100), b+7.05, .24, 0, .4)
put(growl(1.0, 40), b+9.0, .4, 0, .3)
put(scream(1.45), b+9.98, 1.25, 0, .25); put(hit(48, 1.6), b+9.98, 1.1, 0, .1); put(static(.5), AT["static"], .8, 0, 0)
# fallen
put(knock(), f-.45, .9); put(knock(), f-.2, .6)
e = T(12); put(np.sin(osc(np.full(len(e), 5200.)))*np.exp(-e*.5), f, .03, 0, 0) # ringing ears
for s in STEPS: put(step(True), f+s, .55+.07*s, 0, .7)
for s in (1.5, 3.9): put(growl(1.8, 36), f+s, .2, 0, .9)
put(creak(2), f+6.4, .16, 0, .7); put(breath(1.5, deep=True), f+7.4, .4, -.2, .3); put(growl(2.9, 40), f+9.1, .6, -.2, .4); put(string(3.2, 830), f+8.8, .22, 0, .5); put(static(.18), f+11.85, .6, 0, 0)
# titles
g = AT["title"]; put(hit(36, 5), g, 1.1, 0, .6)
d = TOTAL-g; w = T(d); put(fade(norm(sum(np.sin(osc(q*(1+.005*np.sin(w*(.5+i*.13)))))/(i+1) for i, q in enumerate((55, 65.4, 77.8, 110)))), .5, 2.5), g, .24, 0, .3)
for i, m in enumerate((659.3, 622.3, 659.3, 493.9, 466.2, 440)): # broken music box
    x = T(2.2); put((np.sin(2*np.pi*m*x)+.4*np.sin(2*np.pi*m*3.01*x))*np.exp(-x*3.2), g+2.2+i*.95+(.18 if i == 4 else 0), .09, (-1)**i*.3, 1.4)
put(breath(1.7, deep=True), TOTAL-1.9, .5, .5, .2)

ir = np.stack([noise(2.6), noise(2.6)], 1)*np.exp(-T(2.6)*2.4)[:, None]; ir = lp(ir.T, 3800).T; ir /= np.sqrt((ir**2).sum(0))
mix = dry+np.stack([fftconvolve(wet[:, i], ir[:, i])[:N] for i in (0, 1)], 1)*.8
for z in (AT["gone"],): i = int(z*SR); mix[i:i+int(1.2*SR)] *= .25  # the air drops out after the scream
mix = np.tanh(mix*1.25)*.94; mix[-int(.4*SR):] *= np.linspace(1, 0, int(.4*SR))[:, None]
cuts = []
for a, b in SPANS: # short ramps so the edit does not click
    x = mix[int(round(a*24))*SR//24:int(round(b*24))*SR//24].copy(); r = np.linspace(0, 1, 240)[:, None]; x[:240] *= r; x[-240:] *= r[::-1]; cuts.append(x)
mix = np.concatenate(cuts); wavfile.write(sys.argv[1], SR, (mix*32767).astype(np.int16)); print("seconds:", len(mix)/SR)
