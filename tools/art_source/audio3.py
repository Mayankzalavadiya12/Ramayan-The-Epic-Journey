"""Music and sound for chapter 3."""
import numpy as np, subprocess, os, wave
from scipy.signal import butter, sosfilt
O='/home/claude/game/assets/audio/'; SR=32000; r=np.random.default_rng(4)
def T(d): return np.arange(int(SR*d))/SR
def bp(x,a,b): return sosfilt(butter(2,[a,b],'band',fs=SR,output='sos'),x)
def lp(x,a): return sosfilt(butter(2,a,'low',fs=SR,output='sos'),x)
def save(n,x,g=.8,loop=False):
    x=x/np.max(np.abs(x))*g; p='/tmp/a.wav'; w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',p,'-c:a','libvorbis','-q:a','3',O+n+'.ogg'],check=True)
def noise(d): return r.normal(size=int(SR*d))
def bell(f,d,g=(1,2.0,2.76,4.1,5.4)): t=T(d); return sum(np.sin(2*np.pi*f*k*t)*np.exp(-t*(1.5+i*1.6)/d*2.2)/(i+1) for i,k in enumerate(g))
def pluck(f,d,b=.996): 
    n=int(SR/f); buf=lp(r.uniform(-1,1,n),5000); out=np.zeros(int(SR*d)); L=len(out)
    for i in range(0,L,n): m=min(n,L-i); out[i:i+m]=buf[:m]; buf=b*.5*(buf+np.roll(buf,1))
    return out
def echo(x,d=.21,g=.35,n=4):
    y=x.copy(); k=int(d*SR)
    for i in range(1,n+1): y[k*i:]+=x[:len(x)-k*i]*g**i
    return y
def loopx(x,f=2.0): k=int(f*SR); w=np.linspace(0,1,k); y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(w)+x[-k:]*np.sqrt(1-w); return y
# music: tanpura drone + bansuri phrases (our own melody, Yaman-like scale)
SA=146.83; sc=[1,9/8,5/4,45/32,3/2,5/3,15/8,2,9/4,5/2]
def drone(d):
    x=np.zeros(int(SR*d)); k=0; seq=[1.5,2,2,1]
    i=0
    while k<d-.1: b=pluck(SA*seq[i%4]*(.5 if i%4==3 else 1)*1.0,3.2,.9985); p=int(k*SR); m=min(len(b),len(x)-p); x[p:p+m]+=b[:m]; k+=.85; i+=1
    return x/np.abs(x).max()
def flute(notes,d,o=2):
    x=np.zeros(int(SR*d)); p=0.6; last=None
    for deg,l in notes:
        if deg is not None and p+l<d:
            t=T(l); f=SA*o*sc[deg]; f0=last or f; g=f+(f0-f)*np.exp(-t*16); vib=1+.006*np.sin(2*np.pi*5.2*t)*np.clip(t*2-.5,0,1); ph=np.cumsum(g*vib)/SR; e=np.minimum(1,t/.09)*np.minimum(1,(l-t)/.14); s=(np.sin(2*np.pi*ph)+.28*np.sin(4*np.pi*ph)+.10*np.sin(6*np.pi*ph))+bp(noise(l),g.mean()*.9,min(g.mean()*3,9000))[:len(t)]*.10; k=int(p*SR); x[k:k+len(t)]+=s*e; last=f
        else: last=None
        p+=l
    return echo(x,.33,.32,4)

N=None
# sorrow: a slow bansuri in a minor scale over a low drone, for the loss of Sita
sc[:]=[1,16/15,6/5,4/3,3/2,8/5,9/5,2,32/15,12/5]
mel=[(4,2.6),(5,.6),(4,2.4),(N,.8),(3,.9),(2,.9),(1,.7),(0,3.0),(N,1.2),(2,1.0),(3,.8),(4,2.2),(5,.7),(7,2.6),(6,.6),(5,.8),(4,2.8),(N,1.0),(7,1.0),(8,.8),(7,2.0),(5,.9),(4,.7),(3,.7),(2,2.4),(N,.7),(1,.8),(2,.5),(1,.9),(0,3.8)]
d=52; m=flute(mel,d,1.5); t=T(d); pad=sum(np.sin(2*np.pi*SA*f*t+i)*(.5+.5*np.sin(2*np.pi*t/(11+3*i)+i)) for i,f in enumerate((.5,.75,1,1.2)))
save('music_sorrow',loopx(drone(d)*.22+m/np.abs(m).max()*.62+lp(pad,500)*.055),.6)
x=np.zeros(int(SR*2.4))
for i in range(4): t=T(.55); b=bp(noise(.55),90,900)*np.sin(np.pi*t/.55)**2.2; p=int(i*.58*SR); x[p:p+len(b)]+=b[:len(x)-p]*(1-.12*i)
save('wings',x,.7)
