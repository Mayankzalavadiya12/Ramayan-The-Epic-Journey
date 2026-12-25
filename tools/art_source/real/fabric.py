"""Draws the textile, zari and engraved-gold textures used by the realistic characters."""
import numpy as np, cairocffi as ca, math, cv2, os
OUT='/home/claude/game/assets/textures/characters'; os.makedirs(OUT,exist_ok=True)
def surf(w,h): 
    s=ca.ImageSurface(ca.FORMAT_A8,w,h); return s,ca.Context(s)
def arr(s): return np.frombuffer(s.get_data(),np.uint8).reshape(s.get_height(),s.get_stride())[:,:s.get_width()].astype(np.float32)/255
def petal(c,x,y,r,w,a):
    c.save(); c.translate(x,y); c.rotate(a); c.move_to(0,0); c.curve_to(w,-r*.35,w*.8,-r*.8,0,-r); c.curve_to(-w*.8,-r*.8,-w,-r*.35,0,0); c.fill(); c.restore()
def flower(c,x,y,r,n=8):
    for i in range(n): petal(c,x,y,r,r*.26,i*2*math.pi/n)
    c.set_operator(ca.OPERATOR_CLEAR); c.arc(x,y,r*.24,0,7); c.fill(); c.set_operator(ca.OPERATOR_OVER); c.arc(x,y,r*.15,0,7); c.fill()
def paisley(c,x,y,s,flip=1):
    c.save(); c.translate(x,y); c.scale(s*flip,s); c.set_line_width(.07)
    c.move_to(0,.9); c.curve_to(-.75,.9,-.75,-.05,-.1,-.35); c.curve_to(.2,-.55,.25,-.8,.05,-1); c.curve_to(.75,-.75,.8,.9,0,.9); c.stroke()
    c.move_to(0,.7); c.curve_to(-.5,.7,-.45,.1,0,-.12); c.curve_to(.3,-.3,.5,.7,0,.7); c.fill(); c.restore()
def weave(n,k):
    y,x=np.mgrid[0:n,0:n]/n*2*np.pi; t=np.sin(x*k)*.5+.5; u=np.sin(y*k)*.5+.5; ch=(np.sin(x*k/2)*np.sin(y*k/2)>0); return np.where(ch,t,u).astype(np.float32)
def noise(n,seed,fx,fy,p=1.4):
    r=np.random.default_rng(seed); f=np.fft.fftfreq(n)*n; a=1/(1+np.hypot(f[None]/fx,f[:,None]/fy))**(2*p); z=np.fft.ifft2(np.fft.fft2(r.normal(size=(n,n)))*a).real; z-=z.mean(); return (z/z.std()).astype(np.float32)
def nrm(h,s): 
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s; n=np.dstack([-dx,dy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True); return n
def save(name,lum,gold,h,s):
    """r = light and dark of the threads, g = gold thread"""
    im=np.dstack([np.zeros_like(lum),np.clip(gold,0,1),np.clip(lum,0,1)]); cv2.imwrite(f'{OUT}/{name}.png',(im*255).astype(np.uint8)); n=nrm(h,s); cv2.imwrite(f'{OUT}/{name}_normal.png',((n[...,::-1]*.5+.5)*255).astype(np.uint8))
N=512
def main():
    w=weave(N,64); slub=noise(N,1,200,4)*.05+noise(N,2,4,200)*.04
    # silk with small gold flowers
    s,c=surf(N,N)
    for x,y in((128,128),(384,384)): flower(c,x,y,34); [petal(c,x+math.cos(a)*46,y+math.sin(a)*46,12,4,a+math.pi/2) for a in np.arange(4)*math.pi/2+math.pi/4]
    for x,y in((384,128),(128,384)): c.arc(x,y,6,0,7); c.fill()
    g=arr(s); save('silk',.78+.16*w+slub-.1*(cv2.GaussianBlur(g,(0,0),3)-g).clip(0,1),g*(.75+.25*w),cv2.GaussianBlur(g,(0,0),1.6)*3+w*.55,1.1)
    save('cotton',.72+.22*w+slub*1.8,g*0,w*.9+slub*2,1.1)
    # zari border: v runs from hem (bottom) up
    s,c=surf(N,N); L=lambda y,h:(c.rectangle(0,y,N,h),c.fill())
    L(490,14); L(474,6); L(118,6); L(96,12)
    for i in range(4): paisley(c,64+128*i,365,74,1)
    for i in range(4): flower(c,128*i,330,30); flower(c,128*i,430,20)
    flower(c,N,330,30); flower(c,N,430,20)
    for i in range(33): c.arc(i*16,268,4,0,7); c.fill()
    L(250,5); L(284,5)
    for i in range(9): flower(c,i*64,186,44,10); c.arc(i*64+32,186,7,0,7); c.fill()
    for i in range(17): c.move_to(i*32-16,92); c.line_to(i*32,20); c.line_to(i*32+16,92); c.fill()
    g=arr(s); rib=.5+.5*np.sin(np.arange(N)/N*2*np.pi*90)[None]; save('zari',.74+.2*w+slub,g*(.72+.28*rib),cv2.GaussianBlur(g,(0,0),1.3)*3+w*.4+g*rib*.6,1.2)
    # engraved gold: height only
    s,c=surf(N,N)
    for x in range(0,N+1,128):
        for y in(128,384): flower(c,x+(64 if y>200 else 0),y,50,8); flower(c,x+(64 if y>200 else 0)+N,y,50,8)
        for y in(0,256,512): c.arc(x+32,y,9,0,7); c.fill(); c.arc(x+96,y,9,0,7); c.fill()
    for y in(44,212,300,468): L(y-3,6)
    g=arr(s); h=cv2.GaussianBlur(g,(0,0),4)*6+cv2.GaussianBlur(g,(0,0),1.5)*2+noise(N,5,60,60)*.10; b=cv2.GaussianBlur(g,(0,0),7); save('gold_carved',.62+.38*np.clip(g*1.1+.35-(b-g).clip(0,1),0,1),g*0+1,h,1.3)
def strands():
    n=noise(N,7,90,2.2,1.1)*.16+noise(N,8,200,3,.8)*.10; h=n*3; l=np.clip(.62+n,0.05,1); save('strands',l,l*0,h,1.6)
if __name__=='__main__':
    main(); strands(); r=[cv2.imread(f'{OUT}/{n}.png') for n in('silk','cotton','zari','gold_carved')]; cv2.imwrite('/tmp/f.png',np.vstack([np.hstack(r),np.hstack([cv2.imread(f'{OUT}/{n}_normal.png') for n in('silk','cotton','zari','gold_carved')])]))
