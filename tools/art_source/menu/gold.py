import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import distance_transform_edt as edt
def text_mask(t,font,size,pad=60,var=None):
    f=ImageFont.truetype(font,size,layout_engine=ImageFont.Layout.RAQM); 
    if var: f.set_variation_by_axes([var])
    b=f.getbbox(t); im=Image.new('L',(b[2]-b[0]+2*pad,b[3]-b[1]+2*pad)); ImageDraw.Draw(im).text((pad-b[0],pad-b[1]),t,font=f,fill=255); return np.array(im).astype(np.float32)/255
def ramp(v,stops):
    p=[s[0] for s in stops]; c=np.array([s[1] for s in stops],np.float32); return np.stack([np.interp(v,p,c[:,i]) for i in range(3)],-1)
hx=lambda s:[int(s[i:i+2],16) for i in(0,2,4)]
GOLD=[(0,hx('fff6c4')),(.22,hx('ffd95e')),(.48,hx('f0a51c')),(.52,hx('c97a0e')),(.75,hx('f3b233')),(1,hx('fff0a8'))]
def metal(m,bevel=9,out=5,depth=7,glow=22,stops=GOLD,glowcol=(255,150,40),ga=.55):
    """gold with a bevel, a dark rim, thickness and a warm glow. returns RGBA float"""
    h,w=m.shape; ins=m>.5; d=edt(ins); hgt=np.minimum(d/bevel,1)**.8; hgt=cv2.GaussianBlur(hgt.astype(np.float32),(0,0),1.2); gy,gx=np.gradient(hgt*bevel); n=np.dstack([-gx,-gy,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=2,keepdims=True); l=np.array([-.45,-.75,.5]); l/=np.linalg.norm(l); s=(n@l)
    ys=np.nonzero(ins.any(1))[0]; v=np.clip((np.arange(h)-ys[0])/(ys[-1]-ys[0]),0,1)[:,None]*np.ones((1,w)); c=ramp(v,stops)*(.74+.52*s[...,None])*np.array([1.04,1.0,.88])+np.array([255,236,170])*np.clip(s-.80,0,1)[...,None]*1.6
    c=np.clip(c,0,255); od=edt(~ins); a=m[...,None]; rim=np.clip(out+.5-od,0,1); ext=np.zeros((h,w),np.float32)
    for i in range(1,depth+1): ext=np.maximum(ext,np.roll(rim,i,0))
    rgb=np.zeros((h,w,3),np.float32); al=np.zeros((h,w,1),np.float32)
    def over(col,k): nonlocal rgb,al; k=k[...,None] if k.ndim==2 else k; na=k+al*(1-k); rgb=(np.asarray(col,np.float32)*k+rgb*al*(1-k))/np.maximum(na,1e-5); al=na
    if glow: over(glowcol,np.clip(cv2.GaussianBlur(rim.astype(np.float32),(0,0),glow)*1.5,0,1)*ga)
    over((0,0,0),np.clip(np.roll(cv2.GaussianBlur(rim.astype(np.float32),(0,0),6),10,0),0,1)*.55); over(hx('5a2c06'),ext); over(hx('7c430a'),rim); over(c,a); return np.dstack([rgb,al*255])
def save(p,x): Image.fromarray(np.clip(x,0,255).astype(np.uint8)).save(p)
