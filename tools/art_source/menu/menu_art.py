"""Prepares the painted menu picture: background, motion mask, Rama and his portrait."""
import cv2,numpy as np; O='/home/claude/game/assets/textures/menu/'; P='/home/claude/plate/'
bg=cv2.imread(P+'bg.png'); cv2.imwrite(O+'menu_background.jpg',bg,[1,93]); s=cv2.GaussianBlur(cv2.resize(bg,(1024,605),interpolation=cv2.INTER_AREA),(0,0),2.5); cv2.imwrite(O+'story_background.jpg',s,[1,90])
W,H=1632,964; w=np.zeros((H,W),np.uint8); g=np.zeros((H,W),np.float32); a=np.zeros((H,W),np.uint8)
cv2.fillPoly(w,[np.array([(0,716),(450,702),(760,697),(1000,692),(1240,692),(1368,712),(1368,765),(1066,775),(875,820),(720,800),(560,806),(470,840),(200,858),(0,852)])],255)
cv2.ellipse(a,(888,662),(92,72),0,0,360,255,-1); cv2.rectangle(w,(806,640),(970,694),0,-1); w=cv2.GaussianBlur(w,(0,0),7); a=cv2.GaussianBlur(a,(0,0),16)
for x,y,rx,ry,k in((120,140,280,230,1),(60,450,130,200,.5),(1130,50,260,70,1),(1450,60,160,110,.8),(530,540,130,120,.55),(730,560,90,70,.45),(1470,440,150,110,.4),(1590,740,60,90,.9),(100,920,190,50,.8),(940,900,170,60,.7),(1540,790,110,40,.8)):
    m=np.zeros((H,W),np.float32); cv2.ellipse(m,(x,y),(rx,ry),0,0,360,1,-1); g=np.maximum(g,cv2.GaussianBlur(m,(0,0),28)*k)
sky=np.zeros((H,W),np.uint8); cv2.fillPoly(sky,[np.array([(360,0),(960,0),(1000,90),(1400,150),(1560,330),(1540,330),(1360,340),(1160,430),(900,430),(760,330),(650,220),(560,350),(480,310),(380,120)])],255); sky=cv2.GaussianBlur(sky,(0,0),14)
r=lambda m:cv2.resize(m,(512,302),interpolation=cv2.INTER_AREA); cv2.imwrite(O+'menu_motion.png',np.dstack([r(sky),r((g*255).astype(np.uint8)),r(w),r(a)]))
ram=cv2.imread(P+'ram.png',-1); n,l,st,_=cv2.connectedComponentsWithStats((ram[...,3]>40).astype(np.uint8)); k=1+st[1:,4].argmax(); keep=cv2.dilate((l==k).astype(np.uint8),np.ones((5,5))); ram[...,3]*=keep; cv2.imwrite(O+'menu_rama.png',ram)
# portrait in a round gold ring
f=ram[10:360,120:470].astype(np.float32); f=cv2.resize(ram[0:400,60:460],(192,192),interpolation=cv2.INTER_AREA).astype(np.float32); ring=cv2.imread('/home/claude/game/assets/textures/ui/round.png',-1).astype(np.float32); y,x=np.mgrid[:192,:192]; d=np.hypot(x-95.5,y-95.5); warm=np.dstack([40+90*(y/192),70+110*(y/192),110+140*(y/192)]).astype(np.float32); k=f[...,3:]/255; pic=warm*(1-k)+f[...,:3]*k; inside=np.clip(80-d,0,1)[...,None]; rk=np.clip(d-79,0,1)[...,None]*ring[...,3:]/255; o=np.dstack([pic*inside+ring[...,:3]*(1-inside),np.maximum(inside[...,0]*255,ring[...,3])]); cv2.imwrite('/home/claude/game/assets/textures/ui/portrait_rama.png',o)
