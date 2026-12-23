"""Synthesises every sound effect and the music loop. Needs numpy and ffmpeg."""
import numpy as np, wave, subprocess, os, sys
R=32000; out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','audio'); rng=np.random.default_rng(4)
def t(d): return np.arange(int(R*d))/R
def env(d,a=.005,k=6): x=t(d); return np.minimum(x/a,1)*np.exp(-k*x/d)
def sweep(f0,f1,d,shape=np.sin): f=np.geomspace(f0,f1,int(R*d)); return shape(2*np.pi*np.cumsum(f)/R)
def lp(x,c):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/c)**4),len(x))
def bp(x,lo,hi): return lp(x,hi)-lp(x,lo)
def noise(d): return rng.uniform(-1,1,int(R*d))
def bell(f,d,k=5): x=t(d); return sum(a*np.sin(2*np.pi*f*m*x)*np.exp(-k*m**.6*x/d) for m,a in((1,1),(2.01,.4),(3.03,.22),(5.1,.08)))*np.minimum(x/.004,1)
def seq(notes,gap,d,k=5):
    y=np.zeros(int(R*(gap*len(notes)+d)))
    for i,f in enumerate(notes): b=bell(f,d,k); o=int(R*gap*i); y[o:o+len(b)]+=b
    return y
def save(n,y,g=.8):
    y=y/np.abs(y).max()*g; y[-64:]*=np.linspace(1,0,64)
    with wave.open(f'{out}/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((y*32767).astype('<i2').tobytes())
S={
'step':bp(noise(.09),150,1400)*env(.09,k=7),'jump':sweep(260,620,.16)*env(.16)+.3*bp(noise(.16),800,4000)*env(.16),
'land':sweep(150,60,.16)*env(.16)+.5*lp(noise(.16),900)*env(.16),'dash':bp(noise(.28),500,5000)*np.sin(np.pi*t(.28)/.28)**2,
'glide':bp(noise(.5),300,2600)*np.sin(np.pi*t(.5)/.5)**1.5,'grab':lp(noise(.08),1500)*env(.08)+.5*sweep(300,180,.08)*env(.08),
'splash':bp(noise(.5),300,3500)*env(.5,.02,5)+.4*sweep(500,140,.5)*env(.5),'swing':bp(noise(.2),900,6000)*np.sin(np.pi*t(.2)/.2)**3,
'cast':(sweep(500,1100,.24)+.5*sweep(750,1660,.24))*env(.24,.02,5),'hit':sweep(420,90,.14)*env(.14,.001)+.8*bp(noise(.14),700,6000)*env(.14,.001,12),
'hurt':sweep(330,110,.26,lambda p:np.sign(np.sin(p))*.4+np.sin(p))*env(.26),'fire':lp(noise(.6),1800)*env(.6,.04,4)+.6*sweep(110,45,.6)*env(.6),
'water':bp(noise(.7),200,1800)*env(.7,.08,4)+.4*seq([660,880,1100],.09,.4)[:int(R*.7)] if False else bp(noise(.7),200,1800)*env(.7,.08,4),
'zap':sweep(1900,180,.24,lambda p:np.sign(np.sin(p)))*env(.24,.001,7)*(.6+.4*np.sign(np.sin(2*np.pi*67*t(.24))))+.4*bp(noise(.24),2000,9000)*env(.24,.001,9),
'boom':sweep(120,28,.9)*env(.9,.003,5)*1.4+lp(noise(.9),700)*env(.9,.003,6),'steam':bp(noise(.6),2200,9000)*env(.6,.02,4)+.4*sweep(200,60,.6)*env(.6),
'slam':sweep(95,32,.5)*env(.5,.002,5)*1.3+lp(noise(.5),500)*env(.5,.002,6),'hop':sweep(210,520,.18)*env(.18),
'defeat':seq([523,415,311],.07,.35),'switch':seq([587,880],.05,.3),'level':seq([523,659,784,1047,1319],.085,.8),'pickup':seq([784,988,1319,1568],.055,.6),
'chest':seq([392,523,659,784,1047],.1,.9),'waypoint':seq([330,494,659,988],.14,1.3,4),'ui':bell(880,.12,6)}
for n,y in S.items(): save(n,y)
# music: 16 bars, 72 bpm, gentle plucks over pads, wraps seamlessly
bpm=72; beat=60/bpm; L=int(R*beat*64); L2=np.zeros(L); 
def add(y,at,g):
    i=(int(at*beat*R)+np.arange(len(y)))%L; np.add.at(L2,i,y*g)
m=lambda n:440*2**((n-69)/12)
ch=[[50,57,62,66,69],[47,54,62,66,71],[43,55,59,62,67],[45,57,61,64,69]]*2+[[43,55,59,62,69],[45,57,61,64,69],[47,54,59,62,66],[50,57,62,64,69]]+[[43,55,59,62,67],[45,52,61,64,69],[50,57,62,66,69],[50,57,62,66,74]]
for b,c in enumerate(ch):
    d=beat*5; x=t(d); e=np.minimum(x/1.1,1)*np.minimum((d-x)/1.2,1)
    for n in c[:4]:
        f=m(n); add(sum(np.sin(2*np.pi*f*q*x+p)/w for q,p,w in((1,0,1),(1.003,1,1),(2,2,5)))*e,b*4,.045)
    add(bell(m(c[0]-12),2.4,4),b*4,.16)
    pat=[1,3,4,2,3,4,1,2] if b%2==0 else [2,4,3,1,4,2,3,4]
    for i,p in enumerate(pat):
        if rng.random()<.86: add(bell(m(c[p]+12),1.6,6),b*4+i*.5,.06+.03*(i%4==0))
mel=[(0,78),(1.5,76),(2,74),(4,71),(6,74),(8,74),(9.5,76),(10,78),(12,76),(16,81),(17.5,78),(18,76),(20,74),(22,71),(24,74),(26,71),(28,69),(32,74),(33.5,76),(34,78),(36,76),(38,73),(40,74),(42,71),(44,69),(48,71),(50,74),(52,76),(54,73),(56,74)]
for a,n in mel: add(bell(m(n),2.6,4),a,.13)
wet=L2.copy()
for d,g in((.21,.3),(.37,.22),(.61,.16)): wet+=g*np.roll(lp(L2,2600),int(R*d))
wet=wet/np.abs(wet).max()*.7
p=f'{out}/_m.wav'
with wave.open(p,'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((wet*32767).astype('<i2').tobytes())
subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','3',f'{out}/music.ogg'],check=True); os.remove(p)
