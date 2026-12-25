"""Draws the game's interface pictures: gold logo, buttons, frames and icons."""
import cairocffi as ca,math,os,sys; from gold import *
OUT='/home/claude/game/assets/textures/ui/'; os.makedirs(OUT,exist_ok=True); FONT='/home/claude/game/assets/fonts/'; P=math.pi
GOLD[:]=[(0,hx('fff0a0')),(.25,hx('ffdc66')),(.55,hx('ffc23a')),(.8,hx('f3a31e')),(1,hx('ffcf58'))]
def surf(w,h,s): q=ca.ImageSurface(ca.FORMAT_ARGB32,int(w*s),int(h*s)); c=ca.Context(q); c.scale(s,s); return q,c
def arr(q): a=np.frombuffer(q.get_data(),np.uint8).reshape(q.get_height(),q.get_width(),4).astype(np.float32); al=a[...,3:]; rgb=np.where(al>0,a[...,2::-1]*255/np.maximum(al,1),0); return np.dstack([rgb,al])
def shrink(x,w,h):
    k=x[...,3:]/255; p=cv2.resize(np.dstack([x[...,:3]*k,x[...,3]]),(w,h),interpolation=cv2.INTER_AREA); a=p[...,3:]; return np.dstack([p[...,:3]/np.maximum(a/255,1e-4),a])
def rgba(s,a=1): r=hx(s); return r[0]/255,r[1]/255,r[2]/255,a
def lin(x0,y0,x1,y1,*st):
    g=ca.LinearGradient(x0,y0,x1,y1); [g.add_color_stop_rgba(p,*rgba(c,a)) for p,c,a in st]; return g
def notch(c,x,y,w,h,r):
    """rectangle with corners scooped inwards"""
    c.new_path(); c.move_to(x+r,y); c.line_to(x+w-r,y); c.arc_negative(x+w,y,r,P,P/2); c.line_to(x+w,y+h-r); c.arc_negative(x+w,y+h,r,-P/2,-P); c.line_to(x+r,y+h); c.arc_negative(x,y+h,r,0,-P/2); c.line_to(x,y+r); c.arc_negative(x,y,r,P/2,0); c.close_path()
def goldline(c,y0,y1,dull=0):
    return lin(0,y0,0,y1,(0,'fff0a6',1),(.3,'f3b83a',1),(.55,'b9741a',1),(.8,'e9a93a',1),(1,'ffe694',1)) if not dull else lin(0,y0,0,y1,(0,'8d7a55',1),(1,'6a5a3c',1))
def frame(name,w,h,r,fill,pad=12,glow=None,lw=3,inner=1,dull=0,gloss=.10,corner=0,hollow=0):
    S=4; q,c=surf(w+2*pad,h+2*pad,S); x=y=pad
    g_=None
    if glow: 
        q2,c2=surf(w+2*pad,h+2*pad,S); notch(c2,x-1,y-1,w+2,h+2,r); c2.set_source_rgba(*rgba(glow[0])); c2.set_line_width(7); c2.stroke_preserve(); c2.fill(); g_=arr(q2); a=cv2.GaussianBlur(g_[...,3],(0,0),pad*S*.33)*glow[1]*(1-hollow*g_[...,3]/255); g_=np.dstack([np.tile(np.array(hx(glow[0]),np.float32),a.shape+(1,)),np.clip(a,0,255)])
    if not hollow: notch(c,x+1,y+3,w-2,h-1,r); c.set_source_rgba(0,0,0,.45); c.fill()
    notch(c,x,y,w,h,r); c.set_source(lin(0,y,0,y+h,*fill)); c.fill()
    c.save(); notch(c,x+3,y+3,w-6,h-6,r); c.clip(); c.rectangle(x,y,w,h*.46); c.set_source(lin(0,y,0,y+h*.46,(0,'ffffff',gloss),(1,'ffffff',gloss*.15))); c.fill(); c.restore()
    notch(c,x+1.5,y+1.5,w-3,h-3,r); c.set_source_rgba(*rgba('3a1d05')); c.set_line_width(lw+2.4); c.stroke()
    notch(c,x+1.5,y+1.5,w-3,h-3,r); c.set_source(goldline(c,y,y+h,dull)); c.set_line_width(lw); c.stroke()
    if inner: notch(c,x+8,y+8,w-16,h-16,r*.8); c.set_source(lin(0,y,0,y+h,(0,'f0c25a',.75),(1,'b57a24',.55)) if not dull else lin(0,y,0,y+h,(0,'8d7a55',.4),(1,'8d7a55',.3))); c.set_line_width(1.1); c.stroke()
    if corner: 
        for sx,sy,cx,cy in((1,1,x,y),(-1,1,x+w,y),(1,-1,x,y+h),(-1,-1,x+w,y+h)): c.save(); c.translate(cx,cy); c.scale(sx,sy); curl(c); c.restore()
    a=arr(q)
    if g_ is not None: k=a[...,3:]/255; ga=g_[...,3:]/255; na=k+ga*(1-k); a=np.dstack([(a[...,:3]*k+g_[...,:3]*ga*(1-k))/np.maximum(na,1e-4),na*255])
    save(OUT+name+'.png',shrink(a,w+2*pad,h+2*pad))
def curl(c):
    """lotus corner"""
    c.set_line_cap(1)
    for col,l in(('3a1d05',5),('f2bd48',2.6)):
        c.set_source_rgba(*rgba(col)); c.set_line_width(l)
        c.move_to(22,60); c.curve_to(14,44,24,30,36,34); c.curve_to(44,38,38,48,32,43); c.stroke(); c.move_to(60,22); c.curve_to(44,14,30,24,34,36); c.curve_to(38,44,48,38,43,32); c.stroke()
    for a in(-.55,0,.55):
        c.save(); c.translate(19,19); c.rotate(P/4+a); c.move_to(0,0); c.curve_to(8,-7,16,-6,24,0); c.curve_to(16,6,8,7,0,0); c.set_source_rgba(*rgba('ffdc7a' if a==0 else 'e0a038')); c.fill_preserve(); c.set_source_rgba(*rgba('4a2608')); c.set_line_width(1.1); c.stroke(); c.restore()
NAVY=((0,'22324a',.96),(.5,'121d30',.97),(1,'0a111f',.97)); RED=((0,'d8291c',1),(.5,'a3130f',1),(1,'6e0a0a',1))
def frames():
    frame('button',96,66,11,NAVY); frame('button_hover',96,66,11,((0,'36507a',1),(.5,'1c2f50',1),(1,'101c34',1)),glow=('ffb43c',.75),gloss=.16)
    frame('button_red',96,66,11,RED,glow=('ff7a28',.8),gloss=.2); frame('button_pressed',96,66,11,((0,'5e0808',1),(1,'b81f14',1)),glow=('ffb43c',.6),gloss=.04); frame('button_off',96,66,11,((0,'1a2231',.8),(1,'0c121d',.8)),dull=1,gloss=.03)
    frame('panel',220,220,20,((0,'16233a',.95),(.5,'0d1728',.96),(1,'0a101d',.97)),pad=16,glow=('ff9a30',.30),lw=4,gloss=.03,corner=1)
    frame('card',160,120,16,((0,'1f2f49',.96),(1,'0b1322',.97)),lw=3); frame('card_hover',160,120,16,((0,'33507c',1),(1,'142340',1)),glow=('ffb43c',.8),lw=3); frame('card_off',160,120,16,((0,'171f2e',.88),(1,'0b1019',.9)),lw=2.4,dull=1)
    for n,w,h,r in(('button_focus',96,66,11),('card_focus',160,120,16)): frame(n,w,h,r,((0,'ffcf6a',.10),(1,'ffcf6a',.04)),glow=('ffb43c',.95),gloss=0,hollow=1)
    frame('field_focus',80,48,8,((0,'ffcf6a',.08),(1,'ffcf6a',.04)),pad=4,lw=2.6,inner=0,gloss=0,hollow=1)
    frame('field',80,48,8,((0,'0a1220',.96),(1,'16243a',.96)),pad=4,lw=2,inner=0,gloss=0); frame('field_hover',80,48,8,((0,'142440',1),(1,'22375a',1)),pad=4,lw=2.4,inner=0,gloss=0)
    frame('badge',110,50,12,NAVY,pad=8,lw=2.4,inner=1)
# -------- masks drawn with paths become metal
def mask(w,h,s,f): q,c=surf(w,h,s); c.set_source_rgba(1,1,1,1); c.set_line_cap(1); c.set_line_join(1); f(c); return arr(q)[...,3]/255
def bow(c):
    pts=[]
    def seg(p0,p1,p2,p3,w0,w1):
        for i in range(61):
            t=i/60; b=[(1-t)**3*p0[k]+3*(1-t)**2*t*p1[k]+3*(1-t)*t*t*p2[k]+t**3*p3[k] for k in(0,1)]; pts.append((*b,w0+(w1-w0)*t))
    seg((702,34),(716,96),(760,92),(850,146),3,7); seg((850,146),(948,206),(1000,280),(976,372),7,10); seg((976,372),(958,440),(900,462),(834,486),10,6); seg((834,486),(806,496),(792,508),(770,500),6,3)
    for x,y,w in pts: c.arc(x,y,w,0,7); c.fill()
    c.arc(702,30,6,0,7); c.fill()
def spear(c,x0,x1,y): 
    c.move_to(x0,y); c.line_to(x0+36,y-9); c.line_to(x0+26,y); c.line_to(x0+36,y+9); c.close_path(); c.fill(); c.rectangle(x0+24,y-3.4,x1-x0-48,6.8); c.fill(); c.move_to(x1,y); c.line_to(x1-36,y-9); c.line_to(x1-26,y); c.line_to(x1-36,y+9); c.close_path(); c.fill()
def gem(c,x,y,r): 
    for k in(1,.0): pass
    c.move_to(x,y-r); c.line_to(x+r*1.25,y); c.line_to(x,y+r); c.line_to(x-r*1.25,y); c.close_path(); c.fill()
def comp(*l):
    o=l[0]
    for x in l[1:]: k=x[...,3:]/255; a=o[...,3:]/255; na=k+a*(1-k); o=np.dstack([(x[...,:3]*k+o[...,:3]*a*(1-k))/np.maximum(na,1e-4),na*255])
    return o
def logo():
    W,H=1060,560
    for lang,t,f,size in(('hi','रामायण',FONT+'YatraOne-Regular.ttf',300),('en','Ramayan','CinzelDecorative-Bold.ttf',216)):
        m=text_mask(t,f,size,0); tw=820; th=int(m.shape[0]*tw/m.shape[1]); m=cv2.resize(m,(tw,th),interpolation=cv2.INTER_AREA); full=np.zeros((H,W),np.float32); y=150 if lang=='hi' else 190; full[y:y+th,34:34+tw]=m
        string=mask(W,H,1,lambda c:(c.set_line_width(3),c.move_to(702,32),c.line_to(560,190),c.stroke()))
        ar=mask(W,H,1,lambda c:(c.set_line_width(8),c.move_to(800,300),c.line_to(1000,176),c.stroke(),c.move_to(1050,144),c.line_to(972,164),c.line_to(992,182),c.line_to(1000,210),c.close_path(),c.fill()))
        ln=mask(W,H,1,lambda c:(spear(c,40,900,y+th+34 if lang=='hi' else 392),gem(c,470,y+th+34 if lang=='hi' else 392,17),gem(c,420,y+th+34 if lang=='hi' else 392,7),gem(c,520,y+th+34 if lang=='hi' else 392,7)))
        b=mask(W,H,1,bow); x=comp(metal(string,2,1,1,10,ga=.9),metal(b,6,3,3,20,glowcol=(255,120,20),ga=.9),metal(ln,4,2.5,3,8,ga=.4),metal(ar,4,3,3,14,ga=.8),metal(full,6.5,5,9,22,ga=.75)); print(lang,th,y); save(OUT+f'logo_{lang}.png',x)
# ---------- icons
def star(c,x,y,r,n=5,k=.42,rot=-P/2): 
    for i in range(2*n): a=rot+i*P/n; q=r if i%2==0 else r*k; (c.move_to if i==0 else c.line_to)(x+q*math.cos(a),y+q*math.sin(a))
    c.close_path(); c.fill()
def clear(c,f): c.set_operator(ca.OPERATOR_CLEAR); f(); c.set_operator(ca.OPERATOR_OVER)
def rr(c,x,y,w,h,r): c.new_path(); c.arc(x+w-r,y+r,r,-P/2,0); c.arc(x+w-r,y+h-r,r,0,P/2); c.arc(x+r,y+h-r,r,P/2,P); c.arc(x+r,y+r,r,P,1.5*P); c.close_path()
def poly(c,*p): c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path(); c.fill()
def line(c,w,*p): c.set_line_width(w); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.stroke()
def i_play(c): c.set_line_width(6); c.move_to(30,20); c.line_to(80,50); c.line_to(30,80); c.close_path(); c.fill_preserve(); c.stroke()
def i_scroll(c): rr(c,26,22,48,56,4); c.fill(); rr(c,16,14,68,14,7); c.fill(); rr(c,16,72,68,14,7); c.fill(); clear(c,lambda:[line(c,4,(36,y),(64,y)) for y in(40,50,60)])
def i_book(c): 
    c.move_to(50,28); c.curve_to(40,18,22,18,12,22); c.line_to(12,76); c.curve_to(24,72,40,72,50,82); c.curve_to(60,72,76,72,88,76); c.line_to(88,22); c.curve_to(78,18,60,18,50,28); c.fill(); clear(c,lambda:(line(c,4,(50,32),(50,78)),[line(c,3.4,(22,y),(40,y+3)) or line(c,3.4,(78,y),(60,y+3)) for y in(36,48,60)]))
def i_gear(c):
    for i in range(8): c.save(); c.translate(50,50); c.rotate(i*P/4); rr(c,-8,-42,16,22,4); c.fill(); c.restore()
    c.arc(50,50,30,0,7); c.fill(); clear(c,lambda:(c.arc(50,50,13,0,7),c.fill()))
def i_star(c): c.set_line_width(5); star(c,50,54,42)
def i_exit(c): rr(c,38,14,48,72,8); c.fill(); clear(c,lambda:(rr(c,48,24,28,52,3),c.fill())); line(c,11,(12,50),(46,50)); poly(c,(40,30),(66,50),(40,70))
def i_music(c): 
    for x,y in((30,72),(70,64)): c.save(); c.translate(x,y); c.rotate(-.35); c.scale(1.35,1); c.arc(0,0,10,0,7); c.restore(); c.fill()
    line(c,6,(41,72),(41,26)); line(c,6,(81,64),(81,18)); poly(c,(38,24),(84,14),(84,28),(38,38))
def i_mute(c): i_music(c); clear(c,lambda:line(c,18,(14,14),(88,88))); line(c,8,(14,14),(88,88))
def i_back(c): line(c,12,(84,50),(26,50)); line(c,12,(48,24),(22,50),(48,76))
def i_lock(c): c.set_line_width(10); c.arc(50,40,18,P,0); c.stroke(); line(c,10,(32,40),(32,50)); line(c,10,(68,40),(68,50)); rr(c,20,46,60,42,8); c.fill(); clear(c,lambda:(c.arc(50,62,6,0,7),c.fill(),line(c,5,(50,64),(50,76))))
def i_check(c): line(c,14,(18,52),(42,76),(84,26))
def i_globe(c): c.set_line_width(6); c.arc(50,50,36,0,7); c.stroke(); c.save(); c.translate(50,50); c.scale(.45,1); c.arc(0,0,36,0,7); c.restore(); c.stroke(); line(c,6,(14,50),(86,50)); line(c,5,(21,32),(79,32)); line(c,5,(21,68),(79,68))
def i_voice(c): rr(c,36,12,28,46,14); c.fill(); c.set_line_width(7); c.arc(50,46,26,0,P); c.stroke(); line(c,7,(50,72),(50,86)); line(c,7,(34,88),(66,88))
def i_volume(c): poly(c,(12,38),(28,38),(50,18),(50,82),(28,62),(12,62)); c.set_line_width(7); [(c.arc(50,50,r,-.85,.85),c.stroke()) for r in(20,34)]
def i_text(c): rr(c,10,18,80,54,10); c.fill(); poly(c,(28,68),(50,68),(28,90)); clear(c,lambda:(line(c,6,(26,38),(74,38)),line(c,6,(26,54),(58,54))))
def i_picture(c): rr(c,10,18,80,56,7); c.fill(); clear(c,lambda:(rr(c,18,26,64,40,3),c.fill())); poly(c,(20,64),(40,40),(54,56),(64,46),(80,64)); c.arc(66,36,6,0,7); c.fill(); line(c,8,(34,86),(66,86))
def i_look(c): c.move_to(8,50); c.curve_to(28,18,72,18,92,50); c.curve_to(72,82,28,82,8,50); c.fill(); clear(c,lambda:(c.arc(50,50,18,0,7),c.fill())); c.arc(50,50,10,0,7); c.fill()
def i_flip(c): line(c,9,(34,84),(34,26)); poly(c,(14,34),(34,10),(54,34)); line(c,9,(68,16),(68,74)); poly(c,(48,66),(68,90),(88,66))
def i_screen(c): [line(c,9,(50+sx*36,50+sy*16),(50+sx*36,50+sy*34),(50+sx*16,50+sy*34)) for sx in(1,-1) for sy in(1,-1)]
def i_bow(c): c.set_line_width(8); c.arc(26,50,42,-1.15,1.15); c.stroke(); line(c,3,(43,12),(43,88)); line(c,6,(10,50),(80,50)); poly(c,(96,50),(76,38),(76,62))
def i_jump(c): line(c,13,(24,52),(50,24),(76,52)); line(c,13,(24,80),(50,52),(76,80))
def i_dodge(c): c.set_line_width(11); c.arc(50,52,28,-P*.1,P*1.35); c.stroke(); poly(c,(60,12),(92,38),(56,50))
def i_arrow(c): c.save(); c.translate(50,50); c.rotate(-P/4); line(c,7,(-40,0),(30,0)); poly(c,(50,0),(22,-14),(28,0),(22,14)); [line(c,5,(x,0),(x-12,s*12)) for x in(-24,-34) for s in(1,-1)]; c.restore()
def i_hand(c):
    for x,y,w in((30,22,11),(43,12,11),(56,14,11),(69,24,10)): rr(c,x,y,w,46,5.4); c.fill()
    rr(c,30,48,49,40,16); c.fill(); c.set_line_width(12); c.move_to(38,76); c.curve_to(24,70,20,58,14,50); c.stroke()
def i_bell(c): 
    c.move_to(50,14); c.curve_to(74,14,70,46,76,62); c.line_to(86,74); c.line_to(14,74); c.line_to(24,62); c.curve_to(30,46,26,14,50,14); c.fill(); c.arc(50,82,8,0,7); c.fill(); c.set_line_width(5); c.arc(50,10,6,0,7); c.stroke(); clear(c,lambda:line(c,3.4,(26,60),(74,60)))
def i_pause(c): rr(c,24,18,18,64,4); c.fill(); rr(c,58,18,18,64,4); c.fill()
def i_flame(c): c.move_to(50,6); c.curve_to(58,30,86,40,80,66); c.curve_to(76,90,24,94,20,64); c.curve_to(18,48,34,44,34,26); c.curve_to(44,34,46,40,46,46); c.curve_to(56,34,52,18,50,6); c.fill(); clear(c,lambda:(c.move_to(52,54),c.curve_to(66,66,60,84,50,84),c.curve_to(38,84,36,70,46,64),c.curve_to(48,62,52,60,52,54),c.fill()))
def i_palace(c): rr(c,10,56,80,30,2); c.fill(); poly(c,(34,56),(50,14),(66,56)); [poly(c,(x-11,56),(x,32),(x+11,56)) for x in(20,80)]; line(c,3,(50,16),(50,4)); clear(c,lambda:[(c.arc(x,72,5.5,P,0),c.line_to(x+5.5,88),c.line_to(x-5.5,88),c.fill()) for x in(22,50,78)])
def i_tree(c): [(c.arc(x,y,r,0,7),c.fill()) for x,y,r in((50,28,22),(28,44,19),(72,44,19),(50,48,20))]; poly(c,(44,56),(56,56),(62,90),(38,90))
def i_deer(c): c.save(); c.translate(38,58); c.scale(1.5,.8); c.arc(0,0,17,0,7); c.restore(); c.fill(); poly(c,(52,62),(66,30),(76,34),(66,66)); c.save(); c.translate(76,32); c.scale(1.5,.8); c.arc(0,0,8,0,7); c.restore(); c.fill(); [line(c,5,(x,62),(x-3,90)) for x in(20,28,52,60)]; line(c,3.6,(70,26),(62,8)); line(c,3.6,(66,17),(56,16)); line(c,3.6,(74,25),(76,6)); line(c,3.6,(75,15),(84,11)); line(c,4,(14,54),(8,46))
def i_mace(c): c.save(); c.translate(50,50); c.rotate(P/4); c.arc(0,-24,20,0,7); c.fill(); poly(c,(-7,-42),(0,-56),(7,-42)); rr(c,-5,-6,10,50,4); c.fill(); rr(c,-10,40,20,8,4); c.fill(); clear(c,lambda:[line(c,3,(-19,y),(19,y)) for y in(-30,-18)]); c.restore()
def i_bridge(c): line(c,8,(6,44),(94,44)); c.set_line_width(7); [(c.arc(x,64,14,P,0),c.stroke()) for x in(22,50,78)]; [c.move_to(4,y) or [c.curve_to(4+i*23+6,y-9,4+i*23+17,y+9,4+i*23+23,y) for i in range(4)] and (c.set_line_width(5),c.stroke()) for y in(76,90)]; [rr(c,x,28,18,13,3) or c.fill() for x in(12,32,52,72)]
def i_war(c): [(c.save(),c.translate(50,50),c.scale(s,1),c.rotate(P/4),line(c,6,(0,42),(0,-30)),poly(c,(0,-50),(-11,-26),(11,-26)),line(c,5,(-9,30),(0,40),(9,30)),c.restore()) for s in(1,-1)]
def i_lamp(c): c.move_to(8,54); c.curve_to(20,92,80,92,92,54); c.curve_to(70,64,30,64,8,54); c.fill(); c.move_to(50,8); c.curve_to(66,30,62,48,50,52); c.curve_to(38,48,34,30,50,8); c.fill(); rr(c,34,82,32,8,3); c.fill()
def icons():
    names=[k[2:] for k in globals() if k.startswith('i_')]; r=[]
    for n in names:
        m=mask(100,100,2.4,globals()['i_'+n]); m=np.pad(m,16); x=metal(m,7,3,4,0,stops=[(0,hx('ffeb98')),(.45,hx('ffce55')),(.6,hx('e79c22')),(1,hx('ffd874'))]); x=shrink(x,96,96); save(OUT+f'icon_{n}.png',x); r.append(x)
    return r
def widgets():
    # switch
    for n,on in(('switch_on',1),('switch_off',0)):
        S=4; q,c=surf(88,46,S); rr(c,5,8,78,30,15); c.set_source(lin(0,8,0,38,(0,'7a1410' if on else '0a1120',1),(1,'d63a20' if on else '1a2740',1))); c.fill_preserve(); c.set_source_rgba(*rgba('3a1d05')); c.set_line_width(5); c.stroke_preserve(); c.set_source(goldline(c,8,38,not on)); c.set_line_width(2.6); c.stroke(); x=64 if on else 24
        c.arc(x,24.5,17,0,7); c.set_source_rgba(0,0,0,.4); c.fill(); g=ca.RadialGradient(x-5,17,1,x,23,17); st=(('fff6c8',0),('f7c04a',.55),('a8660f',1)) if on else (('e6dcc6',0),('a89877',.55),('5c4f37',1)); [g.add_color_stop_rgba(p,*rgba(k)) for k,p in st]; c.arc(x,23,16,0,7); c.set_source(g); c.fill_preserve(); c.set_source_rgba(*rgba('4a2608')); c.set_line_width(1.4); c.stroke(); save(OUT+n+'.png',shrink(arr(q),88,46))
    for n,gl in(('knob',0),('knob_hover',1)):
        S=4; q,c=surf(44,44,S); 
        if gl: g=ca.RadialGradient(22,22,8,22,22,22); g.add_color_stop_rgba(0,*rgba('ffc04a',.9)); g.add_color_stop_rgba(1,*rgba('ffc04a',0)); c.set_source(g); c.paint()
        g=ca.RadialGradient(17,16,1,22,22,14); [g.add_color_stop_rgba(p,*rgba(k)) for k,p in(('fff6c8',0),('f7c04a',.5),('9c5c0c',1))]; c.arc(22,22,13.5,0,7); c.set_source(g); c.fill_preserve(); c.set_source_rgba(*rgba('4a2608')); c.set_line_width(1.6); c.stroke(); c.arc(22,22,5,0,7); c.set_source_rgba(*rgba('c4201a')); c.fill_preserve(); c.set_source_rgba(*rgba('ffe28a')); c.set_line_width(1); c.stroke(); save(OUT+n+'.png',shrink(arr(q),44,44))
    # round button for the phone and medallion
    for n,fill in(('round',NAVY),('round_red',RED)):
        S=3; q,c=surf(192,192,S); c.arc(96,99,86,0,7); c.set_source_rgba(0,0,0,.4); c.fill(); c.arc(96,96,84,0,7); c.set_source(lin(0,12,0,180,*[(p,k,.82) for p,k,_ in fill])); c.fill(); 
        for w,col in((9,None),):
            c.arc(96,96,84,0,7); c.set_source_rgba(*rgba('3a1d05')); c.set_line_width(11); c.stroke(); c.arc(96,96,84,0,7); c.set_source(goldline(c,12,180)); c.set_line_width(7); c.stroke()
        c.arc(96,96,73,0,7); c.set_source_rgba(*rgba('f0c25a',.6)); c.set_line_width(1.6); c.stroke()
        for i in range(24): a=i*P/12; c.arc(96+78.6*math.cos(a),96+78.6*math.sin(a),1.7,0,7); c.set_source_rgba(*rgba('ffe9a0')); c.fill()
        save(OUT+n+'.png',shrink(arr(q),192,192))
    # sun wheel for loading and behind chapter titles
    def wheel(c):
        c.set_line_width(7); c.arc(128,128,112,0,7); c.stroke(); c.set_line_width(4); c.arc(128,128,98,0,7); c.stroke(); c.arc(128,128,24,0,7); c.fill()
        for i in range(24): c.save(); c.translate(128,128); c.rotate(i*P/12); c.move_to(-3.6,-24); c.line_to(0,-96); c.line_to(3.6,-24); c.close_path(); c.fill(); c.arc(0,-105,3.4,0,7); c.fill(); c.restore()
    save(OUT+'wheel.png',shrink(metal(np.pad(mask(256,256,2,wheel),20),5,3,3,0),256,256))
    # divider and flourish beside the chosen button
    def div(c): spear(c,10,630,24); gem(c,320,24,15); gem(c,284,24,6.5); gem(c,356,24,6.5)
    save(OUT+'divider.png',shrink(metal(mask(640,48,2,div),5,2.4,2,0),640,48))
    def fl(c): gem(c,30,40,14); poly(c,(52,40),(74,26),(66,40),(74,54)); poly(c,(8,40),(14,36),(14,44))
    save(OUT+'flourish.png',shrink(metal(mask(84,80,3,fl),6,3,2,16,glowcol=(255,120,20),ga=.9),84,80))
    def flank(c): c.set_line_width(3.2); c.move_to(12,20); c.curve_to(4,10,18,4,24,14); c.curve_to(28,24,40,20,96,20); c.stroke(); gem(c,40,20,5); poly(c,(118,20),(94,12),(102,20),(94,28))
    save(OUT+'flank.png',shrink(metal(mask(124,40,3,flank),4,2.4,2,6,ga=.6),124,40))
    # soft lights
    y,x=np.mgrid[0:256,0:256]/255*2-1; r=np.hypot(x,y); g=np.clip(1-r,0,1)**2; save(OUT+'glow.png',np.dstack([np.full((256,256,3),255.),g*255]))
    q,c=surf(48,48,4); c.translate(24,24); c.rotate(.6); c.move_to(0,-20); c.curve_to(14,-10,12,10,0,20); c.curve_to(-12,10,-14,-10,0,-20); c.set_source(lin(0,-20,0,20,(0,'ffd9e4',1),(1,'e8608c',1))); c.fill(); save(OUT+'petal.png',shrink(arr(q),48,48))
if __name__=='__main__':
    frames(); logo(); widgets(); r=icons()
    import glob
    bg=np.full((1500,1700,3),(52,66,84),np.float32)
    def put(f,x,y): a=np.array(Image.open(OUT+f+'.png').convert('RGBA')).astype(np.float32); h,w=a.shape[:2]; h,w=min(h,1500-y),min(w,1700-x); a=a[:h,:w]; k=a[...,3:]/255; bg[y:y+h,x:x+w]=bg[y:y+h,x:x+w]*(1-k)+a[...,:3]*k
    put('logo_hi',0,0); put('logo_en',640,0); x=10
    for n in('button','button_hover','button_red','button_pressed','button_off','panel','card','card_hover','card_off'): put(n,x,570); x+=Image.open(OUT+n+'.png').width+4
    x=10
    for n in('field','field_hover','badge','switch_on','switch_off','knob','knob_hover','flourish','petal'): put(n,x,830); x+=Image.open(OUT+n+'.png').width+10
    put('round',10,930); put('round_red',210,930); put('wheel',410,930); put('divider',700,940)
    for i,n in enumerate([k[2:] for k in globals() if k.startswith('i_')]): put('icon_'+n,10+(i%16)*102,1200+(i//16)*100)
    save('/tmp/v.png',bg)
