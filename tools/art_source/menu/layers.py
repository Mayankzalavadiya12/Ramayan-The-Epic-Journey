import cv2,numpy as np,torch,torch.nn as nn,torch.nn.functional as F
exec(open('clean.py').read().split("m=np.zeros((H,W)")[0])
class RDB(nn.Module):
    def __init__(s,n=64,g=32):
        super().__init__(); 
        for i in range(5): setattr(s,f'conv{i+1}',nn.Conv2d(n+i*g,g if i<4 else n,3,1,1))
    def forward(s,x):
        f=[x]
        for i in range(4): f.append(F.leaky_relu(getattr(s,f'conv{i+1}')(torch.cat(f,1)),.2))
        return s.conv5(torch.cat(f,1))*.2+x
class RRDB(nn.Module):
    def __init__(s): super().__init__(); s.rdb1,s.rdb2,s.rdb3=RDB(),RDB(),RDB()
    def forward(s,x): return s.rdb3(s.rdb2(s.rdb1(x)))*.2+x
class Net(nn.Module):
    def __init__(s): super().__init__(); s.conv_first=nn.Conv2d(12,64,3,1,1); s.body=nn.Sequential(*[RRDB() for _ in range(23)]); s.conv_body=nn.Conv2d(64,64,3,1,1); s.conv_up1=nn.Conv2d(64,64,3,1,1); s.conv_up2=nn.Conv2d(64,64,3,1,1); s.conv_hr=nn.Conv2d(64,64,3,1,1); s.conv_last=nn.Conv2d(64,3,3,1,1)
    def forward(s,x):
        f=s.conv_first(F.pixel_unshuffle(x,2)); f=f+s.conv_body(s.body(f)); l=lambda q:F.leaky_relu(q,.2); f=l(s.conv_up1(F.interpolate(f,scale_factor=2))); f=l(s.conv_up2(F.interpolate(f,scale_factor=2))); return s.conv_last(l(s.conv_hr(f)))
N=Net(); N.load_state_dict(torch.load('RealESRGAN_x2plus.pth',map_location='cpu',weights_only=True)['params_ema']); N.eval()
def up(img,t=320,p=16):
    h,w=img.shape[:2]; g=cv2.copyMakeBorder(img,p,p+t,p,p+t,cv2.BORDER_REFLECT)[...,::-1].astype(np.float32)/255; o=np.zeros((h*2+2*t,w*2+2*t,3),np.float32)
    with torch.no_grad():
        for y in range(0,h,t):
            for x in range(0,w,t): q=torch.from_numpy(g[y:y+t+2*p,x:x+t+2*p].copy()).permute(2,0,1)[None]; r=N(q)[0].permute(1,2,0).numpy()[2*p:2*p+2*t,2*p:2*p+2*t]; o[2*y:2*y+2*t,2*x:2*x+2*t]=r
    return (np.clip(o[:h*2,:w*2],0,1)[...,::-1]*255).astype(np.uint8)
L=torch.jit.load('big-lama.pt',map_location='cpu').eval(); src=open('clean.py').read(); exec(src[src.index('def lama'):src.index('p1=lama')])
m=np.zeros((H,W),np.uint8); R=lambda *b:cv2.rectangle(m,b[:2],b[2:],255,-1)
R(66,20,640,330); R(60,356,480,880); cv2.circle(m,(1572,60),44,255,-1); R(1440,850,1616,950)
for b in((820,106,864,134),(758,150,796,172),(872,138,906,156),(928,192,970,216),(874,216,900,232),(770,254,794,270)): R(*b)
p1=lama(im,m); r=cv2.dilate((a>.08).astype(np.uint8)*255,np.ones((17,17),np.uint8)); r[840:930,1100:1400]|=cv2.dilate((a>.05).astype(np.uint8)*255,np.ones((9,41),np.uint8))[840:930,1100:1400]; cv2.line(r,(1295,452),(1525,515),255,12)
p2=lama(p1,r); cv2.imwrite('bg1.png',p2)
S=2048/W; bg=cv2.resize(up(p2),(2048,round(H*S)),interpolation=cv2.INTER_AREA); cv2.imwrite('bg.png',bg)
# Ram, a little larger than the background so that he stays sharp
x0,y0,x1,y1=1100,140,1540,920; big=up(im[y0:y1,x0:x1]); al=cv2.resize(a[y0:y1,x0:x1],None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC); al=np.clip((al-.12)/.76,0,1)
tip=(int((1521-x0)*2),int((512-y0)*2)); s=np.zeros(al.shape,np.float32); cv2.line(s,(int((1316-x0)*2),int((455-y0)*2)),tip,1.,3,cv2.LINE_AA); col=np.array([150,205,235.]); big=big*(1-s[...,None]*(al<.5)[...,None])+col*s[...,None]*(al<.5)[...,None]; al=np.maximum(al,s*.8)
k=(al>.9).astype(np.float32); bl=cv2.GaussianBlur(big.astype(np.float32)*k[...,None],(0,0),5)/(cv2.GaussianBlur(k,(0,0),5)[...,None]+1e-4); e=((al<.9)&(s<.1))[...,None]; big=np.where(e,np.clip(bl,0,255),big)
ram=np.dstack([big,al*255]).astype(np.uint8); cv2.imwrite('ram.png',ram); print(bg.shape,ram.shape)
