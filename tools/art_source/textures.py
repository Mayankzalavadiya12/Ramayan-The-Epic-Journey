"""Seamless textures made from filtered noise - original, no downloads."""
import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
O='/home/claude/game/assets/textures/'; rng=np.random.default_rng(7); N=512
def fn(beta,lo=1,hi=999,n=N,an=(1,1)):
    f=np.fft.fft2(rng.normal(size=(n,n))); k=np.fft.fftfreq(n)*n; kx,ky=np.meshgrid(k,k); r=np.hypot(kx*an[0],ky*an[1]); r[0,0]=1
    a=r**-beta*(r>=lo)*(r<=hi); a[0,0]=0; x=np.real(np.fft.ifft2(f*a)); return (x-x.mean())/x.std()
def u(x,s=2.2): return np.clip(x/(2*s)+.5,0,1)
def save(n,rgb): Image.fromarray((np.clip(rgb,0,1)*255).astype(np.uint8)).save(O+n)
def nrm(n,h,s): 
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s; z=np.ones_like(h); l=np.sqrt(dx**2+dy**2+1); save(n,np.stack([-dx/l*.5+.5,dy/l*.5+.5,z/l*.5+.5],-1))
def mix(a,b,t): return np.array(a)*(1-t[...,None])+np.array(b)*t[...,None]
def wrapdraw(fnc,count,n=N*2):
    im=Image.new('L',(n,n),0); d=ImageDraw.Draw(im)
    for _ in range(count): fnc(d,n)
    return np.asarray(im.resize((N,N),Image.LANCZOS))/255.
# grass
h=np.zeros((N,N)); big=Image.new('L',(N*2,N*2),70); d=ImageDraw.Draw(big)
for i in range(16000):
    x,y=rng.uniform(0,1024,2); a=rng.uniform(-.9,.9)-math.pi/2; l=rng.uniform(14,38); c=int(60+i/16000*150+rng.uniform(-35,35))
    for ox in(-1024,0,1024):
        for oy in(-1024,0,1024):
            if -50<x+ox<1074 and -50<y+oy<1074: d.line([x+ox,y+oy,x+ox+math.cos(a)*l,y+oy+math.sin(a)*l],fill=max(0,min(255,c)),width=3)
g=np.asarray(big.resize((N,N),Image.LANCZOS))/255.; t=np.clip(g*.8+u(fn(1.2,1,30))*.3-.05,0,1)
save('grass_albedo.jpg',mix((.10,.15,.035),(.40,.47,.14),t)*(1+.12*fn(1.5,1,8)[...,None])); nrm('grass_normal.jpg',g,2.2)
# soil with leaves
h=u(fn(1.1)); c=mix((.20,.135,.08),(.46,.34,.215),h); big=Image.new('RGBA',(N*2,N*2),(0,0,0,0)); d=ImageDraw.Draw(big)
for i in range(520):
    x,y=rng.uniform(0,1024,2); a=rng.uniform(0,6.3); l=rng.uniform(9,20); w=l*.4; col=[(122,78,36),(150,104,48),(96,64,34),(128,112,50)][rng.integers(4)]
    p=[(x+math.cos(a)*l,y+math.sin(a)*l),(x-math.sin(a)*w,y+math.cos(a)*w),(x-math.cos(a)*l,y-math.sin(a)*l),(x+math.sin(a)*w,y-math.cos(a)*w)]
    for ox in(-1024,0,1024):
        for oy in(-1024,0,1024): d.polygon([(q[0]+ox,q[1]+oy) for q in p],fill=col+(255,))
q=np.asarray(big.resize((N,N),Image.LANCZOS))/255.; al=q[...,3:]*.75; save('soil_albedo.jpg',c*(1-al)+q[...,:3]*al*(.8+.4*h[...,None])); nrm('soil_normal.jpg',h*.8+q[...,3]*.15,5)
# path sand
h=u(fn(.8)); save('sand_albedo.jpg',mix((.52,.40,.26),(.78,.64,.44),u(fn(1.4))*.6+h*.4)); nrm('sand_normal.jpg',h,2.5)
# rock
h=u(np.abs(fn(1.6))*-1.4+fn(1.1)*.5+.9); cr=np.clip(1-np.abs(fn(1.9,1,40))*9,0,1); save('rock_albedo.jpg',mix((.20,.19,.175),(.56,.53,.48),np.clip(h-.35*cr,0,1))); nrm('rock_normal.jpg',h-.25*cr,7)
# carved sandstone blocks, near white so vertex colour tints it
yy,xx=np.mgrid[0:N,0:N]; row=yy//64; ox=(xx+(row%2)*64)%128; m=np.minimum.reduce([ox,127-ox,yy%64,63-yy%64]); jo=np.clip(m/3.,0,1); tone=rng.uniform(.86,1.0,(8,4))[row,((xx+(row%2)*64)//128)%4]
h=u(fn(1.0)); save('stone_albedo.jpg',np.repeat(((.72+.28*h)*tone*(.62+.38*jo))[...,None],3,2)); nrm('stone_normal.jpg',jo*.5+h*.25,3.5)
# plaster / clay / generic
h=u(fn(1.3)); save('plaster_albedo.jpg',np.repeat((.78+.22*h)[...,None],3,2)); nrm('plaster_normal.jpg',h,1.6)
# bark and wood (stretched)
h=u(fn(1.1,1,999,N,(1,7))-np.abs(fn(1.3,1,60,N,(1,5)))*1.0+.7); save('bark_albedo.jpg',mix((.15,.10,.065),(.50,.40,.29),h)); nrm('bark_normal.jpg',h,6)
h=u(fn(1.0,1,999,N,(1,14))); save('thatch_albedo.jpg',mix((.30,.20,.09),(.76,.60,.34),h)); nrm('thatch_normal.jpg',h,5)
# water ripples
h=u(fn(1.8,2,40)); nrm('water_normal.jpg',h,9)
# ---- alpha cards
def leafcard(name,n,L,W,cols,seed):
    r=np.random.default_rng(seed); S=1024; im=Image.new('RGBA',(S,S),(40,58,18,0)); d=ImageDraw.Draw(im)
    P=[]
    for i in range(n):
        a=r.uniform(0,6.283); q=math.sqrt(r.uniform(0,1))*S*.40; P.append((q,a))
    P.sort(key=lambda t:-t[0])
    for a in np.linspace(0,6.28,9)[:-1]: d.line([S/2,S/2,S/2+math.cos(a+.2)*S*.36,S/2+math.sin(a+.2)*S*.36],fill=(70,52,32,255),width=9)
    for i,(q,a) in enumerate(P):
        x=S/2+math.cos(a)*q;y=S/2+math.sin(a)*q; b=a+r.uniform(-.8,.8); l=L*r.uniform(.7,1.15); w=l*W; c=np.array(cols[r.integers(len(cols))])*(.55+.6*i/n)*r.uniform(.85,1.15); c=tuple(int(min(255,k)) for k in c)
        pts=[(x+math.cos(b)*l*t+-math.sin(b)*w*s*math.sin(math.pi*t**.8),y+math.sin(b)*l*t+math.cos(b)*w*s*math.sin(math.pi*t**.8)) for s,ts in((1,np.linspace(0,1,9)),(-1,np.linspace(1,0,9))) for t in ts]
        d.polygon(pts,fill=c+(255,)); d.line([x,y,x+math.cos(b)*l,y+math.sin(b)*l],fill=tuple(min(255,int(k*1.35)) for k in c)+(255,),width=2)
    bleed(im,256 if name!='leaf_broad.png' else 512,name)
def bleed(im,s,name):
    im=im.resize((s,s),Image.LANCZOS); a=np.asarray(im).astype(float); al=a[...,3]/255; rgb=a[...,:3].copy(); w=al.copy(); acc=rgb*al[...,None]
    from scipy.ndimage import gaussian_filter as G
    for sg in(2,6,16,60): 
        k=G(al,sg); b=np.stack([G(acc[...,i],sg) for i in range(3)],-1)/(k[...,None]+1e-6); f=np.clip(1-w,0,1); rgb=rgb*(w>0.02)[...,None]+b*(w<=.02)[...,None] if sg==2 else np.where(((w<=.02)&(k>1e-4))[...,None],b,rgb); w=np.maximum(w,k*(k>1e-4))
    Image.fromarray(np.concatenate([np.clip(rgb,0,255),a[...,3:]],-1).astype(np.uint8)).save(O+name)
leafcard('leaf_broad.png',330,150,.24,[(96,128,42),(78,112,36),(120,146,56),(66,96,34)],1)
leafcard('leaf_flower.png',300,120,.25,[(92,124,46),(80,112,40),(236,150,40),(226,96,36)],2)
def blades(name,n,cols,S=512,h=.95):
    r=np.random.default_rng(3); im=Image.new('RGBA',(S,S),(70,90,30,0)); d=ImageDraw.Draw(im)
    for i in range(n):
        x=r.uniform(.12,.88)*S; l=r.uniform(.45,h)*S; bend=r.uniform(-.22,.22)*S; w=r.uniform(5,9); c=np.array(cols[r.integers(len(cols))])*r.uniform(.8,1.15); L=[];Rr=[]
        for t in np.linspace(0,1,9): cx=x+bend*t*t; cy=S-l*t; L.append((cx-w*(1-t)-.5,cy)); Rr.append((cx+w*(1-t)+.5,cy))
        d.polygon(L+Rr[::-1],fill=tuple(int(min(255,k)) for k in c)+(255,))
    bleed(im,256,name)
blades('grass_blades.png',34,[(120,140,52),(98,122,40),(146,156,70)])
S=512; im=Image.new('RGBA',(S,S),(50,80,25,0)); d=ImageDraw.Draw(im)
d.line([256,512,256,10],fill=(96,110,50,255),width=7)
for i in range(26):
    y=490-i*18.5; l=175*math.sin(math.pi*(.18+.80*i/26))**.8
    for s in(1,-1):
        c=(int(62+i*2),int(104+i*2),38); d.polygon([(256,y+9),(256+s*l*.55,y-l*.18+9),(256+s*l,y-l*.42),(256+s*l*.5,y-l*.28-8),(256,y-7)],fill=c+(255,))
bleed(im,256,'fern.png')
# soft round particle, light shaft
y,x=np.mgrid[-1:1:64j,-1:1:64j]; a=np.clip(1-np.hypot(x,y),0,1)**1.6; Image.fromarray(np.dstack([np.full((64,64,3),255),a*255]).astype(np.uint8)).save(O+'soft_dot.png')
# icon
im=Image.new('RGB',(512,512)); p=im.load(); 
yy,xx=np.mgrid[0:512,0:512]; r=np.hypot(xx-256,yy-230)/300; bg=mix((.98,.72,.28),(.36,.07,.06),np.clip(r,0,1)**.8); im=Image.fromarray((bg*255).astype(np.uint8)); d=ImageDraw.Draw(im); g=(74,20,14); 
d.arc([70,40,350,472],-78,78,fill=g,width=26); d.line([239,48,239,464],fill=g,width=5); d.line([110,256,430,256],fill=g,width=13); d.polygon([(420,226),(482,256),(420,286)],fill=g); 
for o_ in(0,26): d.line([110+o_,256,84+o_,230],fill=g,width=9); d.line([110+o_,256,84+o_,282],fill=g,width=9)
im.save('/home/claude/game/icon.png')
