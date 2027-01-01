# Makes every horror sound in sounds/ from nothing (numpy + ffmpeg). Run: python3 make_sounds.py
import numpy as np, subprocess, sys, os
SR=44100
rng=np.random.default_rng(13)
t_=lambda d:np.arange(int(d*SR))/SR
def band(x,lo,hi,o=4):
    F=np.fft.rfft(x);f=np.maximum(np.fft.rfftfreq(len(x),1/SR),1e-3)
    return np.fft.irfft(F/np.sqrt((1+(lo/f)**(2*o))*(1+(f/hi)**(2*o))),len(x))
def nz(d,lo,hi):
    x=band(rng.standard_normal(int(d*SR)),lo,hi);return x/np.abs(x).max()
def norm(x,p=1):return x/np.abs(x).max()*p
def drift(d,hz):# slow random curve, about -1..1
    return norm(band(rng.standard_normal(int(d*SR)+SR),.05,hz,2)[:int(d*SR)])
def saw(f,jit=0):
    f=f*(1+jit*drift(len(f)/SR,90)[:len(f)]);p=np.cumsum(f)/SR;return 2*(p%1)-1
def formant(x,fs):return sum(g*band(x,c/w,c*w,3) for c,w,g in fs)
def fade(x,a=.004,b=.05):
    n,m=int(a*SR),int(b*SR);x=x.copy();x[:n]*=np.linspace(0,1,n);x[-m:]*=np.linspace(1,0,m)**2;return x
def room(x,sec,wet,tail=None):
    tail=tail or sec;n=int(sec*SR);ir=rng.standard_normal(n)*np.exp(-np.arange(n)/SR*6.5/sec);ir=band(ir,120,4500);ir/=np.sqrt((ir**2).sum())
    N=len(x)+int(tail*SR);m=N+n;y=np.fft.irfft(np.fft.rfft(x,m)*np.fft.rfft(ir,m),m)[:N];y[:len(x)]+=x/max(wet,1e-6);return y
def put(y,x,at,g=1):
    i=int(at*SR);x=x[:max(0,len(y)-i)];y[i:i+len(x)]+=x*g
def thud(d=.5,f0=45,f1=110,k=28,dec=9):
    t=t_(d);return np.sin(2*np.pi*np.cumsum(f0+f1*np.exp(-t*k))/SR)*np.exp(-t*dec)
def crack(n,span,lo=900,hi=6000):
    y=np.zeros(int((span+.2)*SR))
    for _ in range(n):
        d=rng.uniform(.006,.03);c=nz(d,lo,hi)*np.exp(-t_(d)*220);put(y,c,rng.uniform(0,1)**1.3*span,rng.uniform(.3,1))
    return y

def scream():
    d=1.7;t=t_(d);rise=np.minimum(t/.05,1)
    shape=rise*np.clip((d-t)/.75,0,1)**.8
    # a torn high shriek: two throats slightly out of tune, sliding and breaking
    f=620+420*np.exp(-t*5)*rise+170*np.sin(2*np.pi*1.1*t+1)+90*drift(d,14)
    hi=saw(f,.05)+saw(f*1.47,.07)*.8+saw(f*.5,.05)*.7
    hi=np.tanh(hi*(1+1.2*(drift(d,40)>.05)))
    hi=formant(hi,[(1150,1.35,1),(2500,1.3,1.1),(3700,1.25,.9),(6200,1.3,.35)])
    # an animal's chest under it
    g=68*(1+.5*np.sin(np.pi*np.minimum(t/d,1)))*(1+.08*drift(d,30))
    lo=np.tanh(3*(saw(g,.12)+saw(g*1.02,.12)))*(.6+.4*np.sin(2*np.pi*27*t+2*np.sin(7*t)))
    lo=formant(lo,[(150,1.8,1.2),(520,1.5,1),(980,1.4,.6)])
    air=nz(d,1800,9000)*(.7+.3*drift(d,35))
    y=norm(hi)*.9+norm(lo)*1.05+air*.45
    y=np.tanh(y*1.9)*shape
    hit=np.zeros(len(y));put(hit,thud(1.1,34,130,16,4),0,1.5);put(hit,nz(.16,200,7000)*np.exp(-t_(.16)*26),0,1.1)
    return fade(np.tanh(room(y*.85+hit,1.5,.3,.7)*.32)*1,.001,.5)
def breath():
    d=1.5;t=t_(d);e=np.sin(np.pi*np.clip(t/d,0,1))**1.4
    y=nz(d,260,1500)*e+norm(formant(saw(58+9*drift(d,8),.2),[(210,1.7,1),(640,1.5,.7)]))*.75*e*(.45+.55*(np.sin(2*np.pi*19*t+4*drift(d,5))>0))
    return fade(room(y,.9,.35,.5),.05,.3)
def growl():
    d=2.4;t=t_(d);e=np.minimum(t/.35,1)*np.clip((d-t)/.9,0,1)
    x=np.tanh(3*(saw(41+8*drift(d,4),.15)+saw(43.5+8*drift(d,4),.15)))*(.5+.5*np.sin(2*np.pi*(17+4*drift(d,3))*t))
    return fade(room((norm(formant(x,[(130,1.9,1.2),(390,1.5,1),(820,1.4,.5)]))+nz(d,200,900)*.25)*e,1.4,.35,.8),.02,.4)
def creak():# a neck turning too far
    y=crack(26,.75);put(y,crack(5,.05,300,3000),.68,1.8);t=t_(.8)
    put(y,norm(formant(saw(36+70*t+12*drift(.8,9),.3),[(700,1.3,1),(1700,1.3,.6)]))*np.sin(np.pi*t/.8),0,.16);return fade(room(y,.8,.3,.5))
def step():
    y=np.zeros(int(.7*SR));put(y,thud(.6,38,80,30,8),0,1);put(y,nz(.25,90,900)*np.exp(-t_(.25)*18),0,.5);put(y,crack(9,.16,1200,5000),.03,.16);return fade(room(y,1.3,.3,.7))
def heart():
    y=np.zeros(int(.75*SR));put(y,thud(.4,44,40,36,13),0,1);put(y,thud(.4,50,45,36,15),.2,.75);return fade(band(y,25,260))
def drop():
    d=.3;t=t_(d);y=np.zeros(int(1.0*SR));put(y,nz(d,300,2600)*(t/d)**2,0,.5);put(y,thud(.7,40,90,24,7),.25,1);put(y,crack(12,.2),.25,.4);return fade(room(y,1.1,.3,.6))
def click():
    y=np.zeros(int(.25*SR));put(y,nz(.012,1500,9000)*np.exp(-t_(.012)*300),0,1);put(y,nz(.02,700,5000)*np.exp(-t_(.02)*200),.06,.7);return fade(y)
def bite():
    y=np.zeros(int(1.0*SR));put(y,thud(.6,48,120,30,8),0,1.1);put(y,crack(40,.28,400,5000),0,.9)
    w=nz(.55,250,2400)*(.5+.5*np.abs(drift(.55,45)))*np.exp(-t_(.55)*6);put(y,w,.03,.8);return fade(room(np.tanh(y*1.3),.7,.25,.4))
def sting():# it has seen you
    d=1.8;t=t_(d);x=sum(np.sin(2*np.pi*np.cumsum(f*(1+.02*drift(d,12))*(1-.06*np.exp(-t*9)))/SR+i) for i,f in enumerate((311,330,349,466,494,523)))
    y=np.tanh(x*.7)*np.exp(-t*2.2);put(y,thud(1.2,36,120,16,4),0,1.3);return fade(room(y,1.8,.35,.9),.002,.6)
def ambience():# loops without a seam
    d=16;k=2;t=t_(d+k);y=sum(np.sin(2*np.pi*f*t+3*drift(d+k,.5))*(.5+.5*drift(d+k,.3)) for f in(38,41.2,57,61.5,86))*.3+nz(d+k,60,330)*.55*(.6+.4*drift(d+k,.4))+band(rng.standard_normal(len(t)),480,760)*.25*np.clip(drift(d+k,.35),0,1)
    for at in(4.1,11.3):put(y,room(norm(formant(saw(190-25*t_(2.2)+10*drift(2.2,3),.02),[(700,1.3,1),(1100,1.2,.5)]))*np.sin(np.pi*t_(2.2)/2.2)**2,2.5,1.4,1),at,.05)
    n,m=int(d*SR),int(k*SR);r=np.linspace(0,1,m);o=y[:n].copy();o[:m]=y[:m]*np.sqrt(r)+y[n:n+m]*np.sqrt(1-r);return o
LEVEL=dict(scream=.97,breath=.6,growl=.8,creak=.7,step=.8,heart=.85,drop=.85,click=.5,bite=.95,sting=.8,ambience=.5)
def all_sounds():return {n:norm(globals()[n](),p) for n,p in LEVEL.items()}
if __name__=='__main__':
    os.makedirs('sounds',exist_ok=True)
    for n,x in all_sounds().items():
        subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',f'sounds/murkhide_{n}.ogg'],input=x.astype('<f4').tobytes(),check=True)
        c=np.abs(np.fft.rfft(x))**2;f=np.fft.rfftfreq(len(x),1/SR);b=[c[(f>=a)&(f<z)].sum()/c.sum() for a,z in((0,120),(120,700),(700,4000),(4000,20000))]
        print(f'{n:9s} {len(x)/SR:5.2f}s peak {np.abs(x).max():.2f} rms {np.sqrt((x**2).mean()):.2f} low/mid/high/air '+' '.join(f'{q:.0%}' for q in b))
