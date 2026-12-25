"""The game's emblem: Lord Rama in a gold ring before the rising sun. Also makes the app icons and the first splash picture."""
from art import *; from PIL import Image
ROOT='/home/claude/game/'; N=1024; CX,CY,R=512,520,396
yy,xx=np.mgrid[0:N,0:N].astype(np.float32); rr=np.hypot(xx-CX,yy-CY); an=np.arctan2(yy-CY,xx-CX)
def sun(rays=28,far=1.0):
    t=np.clip(rr/(R*far),0,1.6); c=ramp(np.clip(t/1.6,0,1),[(0,hx('fff3b8')),(.18,hx('ffd257')),(.36,hx('f58a1c')),(.56,hx('b32a12')),(.75,hx('6a0f12')),(1,hx('2c070f'))])
    k=(.5+.5*np.sign(np.sin(an*rays/2)))*np.clip((t-.12)/.3,0,1); k=cv2.GaussianBlur(k.astype(np.float32),(0,0),1.6); return c*(1-.0*k[...,None])+np.array([255,190,80])*k[...,None]*.16*np.clip(1.5-t,0,1)[...,None]
def bust(scale,x0,y0,n=N):
    im=Image.open(ROOT+'assets/textures/menu/menu_rama.png').convert('RGBA').crop((60,0,620,640)); a=np.asarray(im).astype(np.float32); w,h=int(560*scale),int(640*scale); k=a[...,3:]/255; p=cv2.resize(np.dstack([a[...,:3]*k,a[...,3]]),(w,h),interpolation=cv2.INTER_CUBIC); p=np.clip(p,0,255); q=p[...,:3]/np.maximum(p[...,3:]/255,1e-3)
    q=np.clip(q+.55*(q-cv2.GaussianBlur(q,(0,0),1.8)),0,255); o=np.zeros((n,n,4),np.float32); xa,ya=max(0,-x0),max(0,-y0); X,Y=max(0,x0),max(0,y0); W,H=min(w-xa,n-X),min(h-ya,n-Y); o[Y:Y+H,X:X+W]=np.dstack([q,p[...,3]])[ya:ya+H,xa:xa+W]; return o
def alpha(c,a): return np.dstack([c,np.clip(a,0,1)*255])
def dark(m,s,k): return alpha(np.zeros((N,N,3),np.float32)+np.array(hx('2a0806'),np.float32),cv2.GaussianBlur(m.astype(np.float32),(0,0),s)*k)
def ring(): 
    m=np.clip(R+17-rr,0,1)*np.clip(rr-(R-17),0,1); return metal(m,10,4,4,26,glowcol=(255,140,40),ga=.8)
def beads():
    c_=mask(N,N,1,lambda c:[(c.arc(CX+(R-34)*math.cos(i*P/30),CY+(R-34)*math.sin(i*P/30),4.6,0,7),c.fill()) for i in range(60)]); return metal(c_,3,1.5,2,0)
def ribbon(text,font,size):
    q,c=surf(N,N,1); y,h=812,128
    for s in(-1,1): # folded ends
        c.save(); c.translate(CX,0); c.scale(s,1); c.move_to(300,y+30); c.line_to(470,y+30); c.line_to(432,y+30+h/2); c.line_to(470,y+30+h); c.line_to(300,y+30+h); c.close_path(); c.set_source(lin(300,0,470,0,(0,'4a0608',1),(1,'8a1210',1))); c.fill_preserve(); c.set_source_rgba(*rgba('e9a93a')); c.set_line_width(5); c.stroke()
        c.move_to(300,y+30+h); c.line_to(352,y+h); c.line_to(300,y+h); c.close_path(); c.set_source_rgba(*rgba('2c0304')); c.fill(); c.restore()
    c.rectangle(CX-352,y,704,h); c.set_source(lin(0,y,0,y+h,(0,'e03a24',1),(.5,'b3170f',1),(1,'7c0c0a',1))); c.fill_preserve(); c.set_source(goldline(c,y,y+h)); c.set_line_width(7); c.stroke(); c.rectangle(CX-340,y+12,680,h-24); c.set_source_rgba(*rgba('f0c25a',.7)); c.set_line_width(2); c.stroke()
    rb=arr(q); t=text_mask(text,font,size,0); th=84 if 'र' in text else 74; tw=int(t.shape[1]*th/t.shape[0]); 
    if tw>600: th=int(th*600/tw); tw=600
    m=np.zeros((N,N),np.float32); Y=int(y+h/2-th/2)+(3 if 'र' in text else 0); m[Y:Y+th,CX-tw//2:CX-tw//2+tw]=cv2.resize(t,(tw,th),interpolation=cv2.INTER_AREA); return comp(dark(rb[...,3]/255,14,.55),rb,metal(m,4,2.5,3,0))
def disc(): return alpha(sun(),R-rr+1)
def rama(k=1.72,cx=512,top=62): 
    b=bust(k,int(cx-212*k),int(top-27*k)); inside=np.clip(R-10-rr,0,1); crown=(yy<CY-120)*np.clip(190-np.abs(xx-CX),0,1); return b,inside,crown
def emblem(text=None,font=None,size=0):
    b,ins,cr=rama(); low=b.copy(); low[...,3]*=ins; high=b.copy(); high[...,3]*=cr*(1-ins)*1.0; high[...,3]=b[...,3]*cr
    sh=dark(b[...,3]/255*ins,16,.6); sh[...,3]*=ins; l=[disc(),beads(),sh,low,ring(),high]
    if text: l.append(ribbon(text,font,size))
    return comp(*l)
def small(x,n): return shrink(x,n,n)
if __name__=='__main__':
    HI=emblem('रामायण',FONT+'YatraOne-Regular.ttf',260); EN=emblem('Ramayan','CinzelDecorative-Bold.ttf',200)
    L=ROOT+'documentation/logo/'; save(L+'ramayan_logo_hindi.png',HI); save(L+'ramayan_logo_english.png',EN); plain=emblem(); save(OUT+'emblem.png',small(plain,640))
    # the first picture while the engine starts: only the emblem, exactly where the splash screen shows it
    b=Image.new('RGB',(1600,900),(6,9,17)); e=Image.fromarray(np.clip(small(plain,460),0,255).astype(np.uint8),'RGBA'); b.paste(e,(570,70),e); os.makedirs(ROOT+'assets/app_icon/',exist_ok=True); b.save(ROOT+'assets/app_icon/boot_splash.png')
    # app icon: the emblem on a red sunrise
    big=alpha(sun(32,1.35)*.62,np.ones((N,N)))
    ic=comp(big,plain); save(ROOT+'icon.png',small(ic,512)); D=ROOT+'assets/app_icon/'; os.makedirs(D,exist_ok=True)
    save(D+'icon_192.png',small(ic,192)); save(D+'icon_background_432.png',small(big,432))
    f=np.zeros((432,432,4),np.float32); e=small(plain,300); f[62:362,66:366]=e; save(D+'icon_foreground_432.png',f)
    # one colour version for themed icons: bow and arrow
    def bw(c): c.set_line_width(20); c.arc(196,216,112,-P/2.3,P/2.3); c.stroke(); c.set_line_width(6); x,y=196+112*math.cos(P/2.3),112*math.sin(P/2.3); c.move_to(x,216-y); c.line_to(150,216); c.line_to(x,216+y); c.stroke(); c.set_line_width(11); c.move_to(120,216); c.line_to(322,216); c.stroke(); c.move_to(352,216); c.line_to(308,194); c.line_to(308,238); c.close_path(); c.fill()
    m=mask(432,432,1,bw); save(D+'icon_mono_432.png',np.dstack([np.full((432,432,3),255.),m*255]))
    # phone start picture (Android 12+) keeps to the middle circle
    s=np.zeros((1024,1024,4),np.float32); e=small(plain,640); s[190:830,192:832]=e; save(D+'start_icon.png',small(s,640))
    o=Image.new('RGB',(1500,1000),(12,18,34))
    for p,x,y,w in((L+'ramayan_logo_hindi.png',0,0,500),(L+'ramayan_logo_english.png',500,0,500),(ROOT+'icon.png',1000,0,500),(D+'icon_background_432.png',0,520,300),(D+'icon_foreground_432.png',0,520,300),(D+'icon_mono_432.png',320,520,300),(D+'start_icon.png',640,520,400),(D+'icon_192.png',1080,540,96)): i=Image.open(p).convert('RGBA').resize((w,w),Image.LANCZOS); o.paste(i,(x,y),i)
    o.save('/tmp/v.png')
