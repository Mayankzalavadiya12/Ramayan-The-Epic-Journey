"""Sound for chapter 4: rain, a roar, and the arrow through seven trees."""
exec(open("/home/claude/art/audio3.py").read().split("# music:")[0])
def main():
    n=noise(11); x=bp(n,700,7000)*.5+lp(noise(11),900)*.25
    for i in range(900): p=r.integers(0,len(x)-900); t=np.arange(700)/SR; x[p:p+700]+=np.sin(2*np.pi*r.uniform(1200,4200)*t)*np.exp(-t*r.uniform(150,400))*r.uniform(.2,1.2)
    save('rain',loopx(x),.45)
    t=T(2.2); f=95+70*np.exp(-((t-.5)/.5)**2)+6*np.sin(2*np.pi*7*t); ph=np.cumsum(f)/SR*2*np.pi; y=sum(np.sin(ph*k)/k**.7 for k in range(1,14))*(1+.6*lp(noise(2.2),60)/.05*.1)+bp(noise(2.2),250,1800)*1.6; y=bp(np.tanh(y*.7),90,2600)*np.minimum(t/.12,1)*np.exp(-np.maximum(t-.9,0)*3); save('roar',echo(y,.16,.3,4),.85)
    d=3.0; t=T(d); y=np.zeros(len(t))
    for i in range(7):
        p=int((.12+i*.13)*SR); m=int(.5*SR); q=np.arange(m)/SR; y[p:p+m]+=(np.sin(2*np.pi*(150-i*9)*q)*np.exp(-q*18)*1.2+bp(r.normal(size=m),400,3200)*np.exp(-q*34)*1.1)*(1-.05*i)
    b=bell(520,2.0); p=int(1.0*SR); y[p:p+len(b)]+=b*.22; save('seven_trees',echo(y,.19,.35,3),.85)
main()
