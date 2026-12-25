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
t=T(.09); save('ui_click',np.sin(2*np.pi*740*t)*np.exp(-t*60)+.4*np.sin(2*np.pi*1480*t)*np.exp(-t*80),.5)
save('bow_draw',bp(noise(.45),300,1400)*np.linspace(.1,1,int(SR*.45))**2*(1+.8*np.sign(np.sin(2*np.pi*46*T(.45)))),.35)
t=T(.4); save('bow_release',np.sin(2*np.pi*(150-70*t)*t)*np.exp(-t*13)+bp(noise(.4),900,5000)*np.exp(-t*22)*.9)
t=T(.3); save('arrow_hit',lp(noise(.3),900)*np.exp(-t*30)*2+np.sin(2*np.pi*170*t)*np.exp(-t*28))
for i in(1,2,3): t=T(.16); save(f'step_{i}',bp(noise(.16),180+i*50,1700+i*250)*np.exp(-t*(34+i*4)),.45)
t=T(.35); save('hurt',np.sin(2*np.pi*(190-120*t)*t)*np.exp(-t*9)*.7+lp(noise(.35),700)*np.exp(-t*16))
t=T(.9); f=62+14*np.sin(2*np.pi*2.2*t); ph=np.cumsum(f)/SR; x=sum(np.sin(2*np.pi*ph*k+r.uniform(0,6))/k**.7 for k in range(1,14))*(1+.6*np.sin(2*np.pi*27*t)); save('growl',bp(x+noise(.9)*.5,70,1300)*np.sin(np.pi*t/.9)**.7)
t=T(.35); save('swing',bp(noise(.35),400,2200)*np.sin(np.pi*t/.35)**3,.5)
x=np.zeros(int(SR*.6)); 
for i,f in enumerate((880,1174,1568)): b=bell(f,.45); k=int(i*.06*SR); x[k:k+len(b)]+=b[:len(x)-k]
save('pickup',x,.5)
x=np.zeros(int(SR*3.6))
for i,f in enumerate((392,494,587,784)): b=bell(f,2.6); k=int(i*.18*SR); m=min(len(b),len(x)-k); x[k:k+m]+=b[:m]
save('mission_complete',echo(x),.7); save('bell',bell(330,4),.7)
# conch: slow swell
t=T(3.2); f=233*(1-.10*np.exp(-t*5)); ph=np.cumsum(f)/SR; save('conch',lp(sum(np.sin(2*np.pi*ph*k)/k**1.2 for k in range(1,9)),2400)*np.sin(np.pi*np.clip(t/3.2,0,1))**.6*(1+.05*np.sin(2*np.pi*5*t)),.6)
t=T(1.6); save('fire_arrow',bp(noise(1.6),200,3000)*np.exp(-t*3)*(1+.5*np.sin(2*np.pi*13*t)),.6)
# ambience
def birds(x,n,lo=2200,hi=4800,g=.12):
    for _ in range(n):
        k=int(r.uniform(0,len(x)-SR)); f0=r.uniform(lo,hi)
        for j in range(r.integers(2,6)):
            t=T(r.uniform(.05,.13)); c=np.sin(2*np.pi*(f0+r.uniform(-500,500))*t+18*np.sin(2*np.pi*r.uniform(9,22)*t))*np.sin(np.pi*t/t[-1]); p=k+int(j*.15*SR); 
            if p+len(c)<len(x): x[p:p+len(c)]+=c*g*r.uniform(.3,1)
    return x
d=26; t=T(d); w=lp(noise(d),420)*(1+.5*np.sin(2*np.pi*t/9)); w/=w.std(); cr=np.sin(2*np.pi*4300*t)*(np.sin(2*np.pi*17*t)>.3)*(.5+.5*np.sin(2*np.pi*t/5))*.02
save('ambience_forest',loopx(birds(w*.05+cr,42)),.45)
c=bp(noise(d),250,900); c/=c.std(); c*=(.6+.4*lp(noise(d),3)/lp(noise(d),3).std()*.3); x=birds(c*.035+w*.03,18,g=.06)
for k in(4,13,20): b=bell(330,4)*.10; x[int(k*SR):int(k*SR)+len(b)]+=b
save('ambience_city',loopx(x),.4)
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
N=None; mel=[(2,1.6),(3,.4),(4,2.2),(N,.6),(5,.5),(4,.5),(2,1.0),(1,.6),(0,2.2),(N,1.2),(4,.8),(6,.4),(7,2.6),(6,.4),(5,.4),(4,1.8),(N,.8),(3,.4),(4,.4),(5,.8),(4,.5),(2,1.8),(N,.6),(1,.5),(2,.5),(1,.5),(0,3.0),(N,1.2),(7,1.0),(8,.5),(9,1.4),(8,.5),(7,1.4),(5,.6),(4,2.4)]
d=50; m=flute(mel,d); x=drone(d)*.5+m/np.abs(m).max()*.55; save('music_calm',loopx(x),.6)
d=20; x=np.zeros(int(SR*d)); beat=60/112/2
def drum(f,l,n): t=T(l); return np.sin(2*np.pi*(f*(1+.9*np.exp(-t*34)))*t)*np.exp(-t*7)+bp(noise(l),300,2500)*np.exp(-t*45)*n
pat='D..d.dD.D.ddD.d.'; i=0; k=0
while k<d-.7: 
    ch=pat[i%16]; 
    if ch!='.': b=drum(62 if ch=='D' else 108,.6,.5)*(1 if ch=='D' else .55); p=int(k*SR); x[p:p+len(b)]+=b
    i+=1; k=i*beat
n=16*beat; L=int(int((d-.7)/n)*n*SR); x=x[:L]; t=np.arange(L)/SR; x/=np.abs(x).max(); x+=.10*lp(np.sign(np.sin(2*np.pi*73.4*t)),500)*(.7+.3*np.sin(2*np.pi*t/(n)))
save('music_battle',x,.65)

# thunder for the story scenes
d=5.0; t=T(d); x=lp(noise(d),160)*np.exp(-t*.9)*3
for k,a in((0,1),(.22,.7),(.55,.9),(1.2,.5),(1.9,.35)):
    n=int(.9*SR); p=int(k*SR); q=T(.9); x[p:p+n]+=(lp(noise(.9),420)*np.exp(-q*6)*2.2)[:n]*a
x[:int(.18*SR)]+=bp(noise(.18),900,6000)*np.exp(-T(.18)*30)*.6
save('thunder',x*np.minimum(1,(d-t)/1.2),.8)
