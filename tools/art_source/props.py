"""Original scenery for Ramayan - The Epic Journey (procedural Blender models)."""
import bpy, math, sys, os, numpy as np
from mathutils import Vector, noise
from chars import tube, lathe, ball, hexc, V, GOLD
import chars
OUT='/home/claude/game/assets/environments/'; R=np.random.default_rng(5)
class M:
    def __init__(s): s.p=[]
    def add(s,vf,mat,col,uv=None,smooth=False,n=None): v,f=vf; s.p.append((V(v,dtype=float),f,mat,V(col,dtype=float),uv,smooth,n)); return s
    def box(s,c,sz,mat,col,taper=1.0):
        x,y,z=V(sz,dtype=float)/2; v=[(sx*x*(taper if sz_>0 else 1)+c[0],sy*y*(taper if sz_>0 else 1)+c[1],sz_*z+c[2]) for sz_ in(-1,1) for sy in(-1,1) for sx in(-1,1)]
        return s.add((v,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]),mat,col)
    def lat(s,c,prof,mat,col,n=16,**k): return s.add(lathe(c,prof,n,**k),mat,col,smooth=True)
    def merge(s,o,off=(0,0,0),rot=0,sc=1):
        a=math.radians(rot); Q=V([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]])
        for v,f,m,c,u,sm,n in o.p: s.p.append(((v*sc)@Q.T+V(off),f,m,c,u,sm,n)); 
        return s
MATS={}
def mat(n):
    if n not in MATS: MATS[n]=bpy.data.materials.new(n); MATS[n].use_nodes=True
    return MATS[n]
def export(name,m,ao=True,aod=1.2):
    obs=[]
    for i,(v,f,mt,c,uv,sm,nn) in enumerate(m.p):
        me=bpy.data.meshes.new(name); me.from_pydata([tuple(x) for x in v],[],[tuple(int(k) for k in t) for t in f]); 
        if uv is None:
            import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
        ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); cc=np.tile(c,(len(v),1)) if c.ndim==1 else c; ca.data.foreach_set('color',np.concatenate([cc[:,:3],np.ones((len(v),1)) if cc.shape[1]<4 else cc[:,3:]],1).ravel())
        ul=me.uv_layers.new(name='UVMap'); 
        if uv is not None: 
            for l in me.loops: ul.data[l.index].uv=uv[l.vertex_index]
        me.polygons.foreach_set('use_smooth',[sm]*len(me.polygons)); me.materials.append(mat(mt)); 
        if nn is not None: me.normals_split_custom_set_from_vertices([tuple(x) for x in nn])
        o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); obs.append(o)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[0]
    if len(obs)>1: bpy.ops.object.join()
    o=obs[0]; o.name=name
    if ao: bake(o,aod)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_active_vertex_color_when_no_material=True,export_animations=False)
    print('PROP',name,sum(len(p.vertices)-2 for p in o.data.polygons),flush=True); bpy.data.objects.remove(o)
def bake(o,dist):
    from mathutils.bvhtree import BVHTree
    me=o.data; T=BVHTree.FromPolygons([v.co for v in me.vertices],[p.vertices for p in me.polygons]); D=np.random.default_rng(2).normal(size=(24,3)); D/=np.linalg.norm(D,axis=1)[:,None]; D=[Vector(d) for d in D]; ca=me.color_attributes['Col']
    for i,v in enumerate(me.vertices):
        n=v.normal; 
        if n.length<.1: continue
        c=(sum((me.vertices[j].co for j in ()),Vector())); q=v.co+n*.02; h=t=0
        for d in D:
            k=d.dot(n); 
            if k<0:d=-d;k=-k
            t+=k; r=T.ray_cast(q,d,dist)
            if r[0] is not None and r[3]>.001: h+=k*(1-r[3]/dist)
        a=1-.6*h/(t+1e-6)
        if v.co.z<.5: a*=.75+.5*max(0,v.co.z)
        c=ca.data[i].color; ca.data[i].color=(c[0]*a,c[1]*a,c[2]*a,c[3])
# ---------------- plants
def branchtube(P,r,n):
    v,f=tube(P,r,n); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(V(P),axis=0),axis=1))]); uv=[]
    for i in range(len(P)):
        for j in range(n): uv.append((j/n*2 if j<=n/2 else (n-j)/n*2,L[i]*.35))
    return v,f[:-2],uv
def tree(seed,h,spread,trunk,leaf,cards,csz,low=.45,flat=.62,lean=.3):
    r=np.random.default_rng(seed); m=M(); bark=V([.75,.68,.6]); top=V([r.uniform(-lean,lean),r.uniform(-lean,lean),h*.72]); P=[top*t+V([math.sin(t*4+seed)*.12*h*.12,math.cos(t*5)*.1*h*.12,0])*t for t in np.linspace(0,1,7)]
    rr=[trunk*(1.7 if i==0 else 1.12-.12*i) for i in range(7)]; v,f,uv=branchtube(P,rr,9); a=np.arctan2(v[:9,1],v[:9,0]); v[:9,:2]*=(1+.25*np.sin(a*5))[:,None]; m.add((v,f),'bark',bark,uv,True)
    tips=[]; nb=7
    for i in range(nb):
        t=low+(.98-low)*i/(nb-1); b=np.array([np.interp(t,np.linspace(0,1,7),V(P)[:,k]) for k in range(3)]); an=i*2.4+r.uniform(-.3,.3); L=spread*(1.05-.55*(t-low)/(1-low))*r.uniform(.8,1.1); d=V([math.cos(an),math.sin(an),.35+.7*t])
        Q=[b,b+d*L*.35+V([0,0,.05*L]),b+d*L*.68+V([0,0,.14*L]),b+d*L*.95+V([0,0,.16*L])]; v,f,uv=branchtube(Q,[trunk*.42,trunk*.3,trunk*.17,trunk*.05],5); m.add((v,f),'bark',bark,uv,True); tips+= [Q[2],Q[3]]
    tips.append(top); tips=V(tips); ctr=tips.mean(0); vs=[];fs=[];uv=[];co=[];no=[]
    for i in range(cards):
        t=tips[i%len(tips)]; c=t+r.normal(size=3)*V([.30,.30,.22])*spread*.72; s=csz*r.uniform(.75,1.2); o=c-ctr; o[2]*=1.2; o/=np.linalg.norm(o)+1e-6
        nrm=o*.7+r.normal(size=3)*.6; nrm/=np.linalg.norm(nrm); a=np.cross(nrm,V([0,0,1.])); a/=np.linalg.norm(a)+1e-6; b=np.cross(a,nrm); k=len(vs); q=r.uniform(0,6.28); a,b=a*math.cos(q)+b*math.sin(q),b*math.cos(q)-a*math.sin(q)
        hh=np.clip((c[2]-tips[:,2].min())/(np.ptp(tips[:,2])+.1),0,1); d=np.clip(np.linalg.norm((c-ctr)/V([spread,spread,h*.35])),0,1); br=.42+.33*hh+.32*d; tint=V([1+r.uniform(-.08,.12),1,1-r.uniform(0,.15)])*br
        for (sx,sy) in((-1,-1),(1,-1),(1,1),(-1,1)): 
            p=c+(a*sx+b*sy)*s+nrm*(-.18*s); vs.append(p); uv.append((sx*.5+.5,sy*.5+.5)); w=(p-ctr); w/=np.linalg.norm(w)+1e-6; w[2]+=.35; no.append(w/np.linalg.norm(w)); co.append((*tint,hh*.6+.4))
        vs.append(c+nrm*.12*s); uv.append((.5,.5)); no.append(o); co.append((*tint*1.08,hh*.6+.4))
        fs+=[(k,k+1,k+4),(k+1,k+2,k+4),(k+2,k+3,k+4),(k+3,k,k+4)]
    m.add((vs,fs),leaf,co,uv,True,no); return m
def cards(tex,n,w,h,tilt,seed,r0=0.0):
    r=np.random.default_rng(seed); vs=[];fs=[];uv=[];co=[];no=[]
    for i in range(n):
        a=i*math.pi*2/n+r.uniform(-.3,.3) if tilt else i*math.pi/n; d=V([math.cos(a),math.sin(a),0]); s=V([-math.sin(a),math.cos(a),0]); hh=h*r.uniform(.8,1.15); k=len(vs); S=4
        for j in range(S+1):
            t=j/S; c=d*(r0+tilt*hh*t*(.4+.9*t))+V([0,0,hh*(t-(.55*t*t*t if tilt else 0))])
            for q in(-1,1): vs.append(c+s*q*w/2); uv.append((q*.5+.5,1-t if False else t)); co.append((*(V([1,1,1])*(.45+.65*t)),t)); no.append((d[0]*.25,d[1]*.25,1))
        for j in range(S): fs.append((k+j*2,k+j*2+1,k+j*2+3,k+j*2+2))
    return M().add((vs,fs),tex,co,uv,True,[tuple(V(x)/np.linalg.norm(x)) for x in no])
def rock(seed,s,sub=3):
    import bmesh; bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); v=V([x.co[:] for x in bm.verts]); f=[[q.index for q in t.verts] for t in bm.faces]; bm.free(); r=np.random.default_rng(seed)
    for _ in range(11): n=r.normal(size=3); n/=np.linalg.norm(n); d=r.uniform(.55,.9); k=v@n; v-=np.maximum(k-d,0)[:,None]*n*.95
    v+=V([noise.noise_vector(Vector(x*1.7+seed))[:] for x in v])*.14; v=v*V(s); v[:,2]+=s[2]*.55; g=np.clip((v[:,2]/(s[2]*1.6)),0,1); c=mixc((.55,.53,.48),(.95,.93,.86),g); return M().add((v,f),'rock',c,None,True)
def mixc(a,b,t): return V(a)*(1-t[:,None])+V(b)*t[:,None]
# ---------------- buildings
SAND=hexc('d9b27c'); CREAM=hexc('efe0c0'); RED=hexc('a8482e'); WOOD=hexc('8a5a34'); DARK=hexc('5a3820'); TH=V([.85,.8,.7])
def dome(m,c,r,mat='gold',col=GOLD,n=20): return m.lat(c,[(r*1.05,0),(r*1.12,r*.08),(r*1.02,r*.14),(r*1.08,r*.4),(r*.98,r*.72),(r*.68,r*1.05),(r*.30,r*1.27),(r*.12,r*1.38),(r*.20,r*1.47),(r*.08,r*1.56),(r*.12,r*1.64),(0.01,r*1.95)],mat,col,n)
def column(m,x,y,z,h,r=.28,col=CREAM):
    m.box((x,y,z+.15),(r*3,r*3,.3),'stone',SAND); m.lat((x,y,z+.3),[(r*1.25,0),(r*1.35,.12),(r*1.0,.25),(r*.92,h*.45),(r*1.1,h*.48),(r*1.1,h*.52),(r*.9,h*.55),(r*.85,h-.95),(r*1.25,h-.8),(r*1.0,h-.65),(r*1.7,h-.4)],'plaster',col,14); m.box((x,y,z+h-.02),(r*4,r*4,.2),'plaster',col)
def arch(m,x,y,z,w,h,d,mt,col,rot=0,n=9):
    """a pointed cusped arch panel filling the space between two columns"""
    P=[(-w/2,h),(w/2,h)]; q=[(w/2*math.cos(a),h*.45*math.sin(a)**.85) for a in np.linspace(0,math.pi,n)]; v=[];f=[]
    top=[(w/2-(w)*i/(n-1),h*.62) for i in range(n)]
    for yy in(-d/2,d/2):
        for (a,b) in q: v.append((a,yy,b))
        for (a,b) in top: v.append((a,yy,b))
    for i in range(n-1): f+=[(i,i+1,n+i+1,n+i),(2*n+i+1,2*n+i,3*n+i,3*n+i+1),(i+1,i,2*n+i,2*n+i+1)]
    a=math.radians(rot); v=V(v); X=v[:,0]*math.cos(a)-v[:,1]*math.sin(a); Y=v[:,0]*math.sin(a)+v[:,1]*math.cos(a); m.add((np.stack([X+x,Y+y,v[:,2]+z],1),f),mt,col)
def cornice(m,c,w,d,z,col=CREAM): m.box((c[0],c[1],z),(w+.5,d+.5,.18),'plaster',RED); m.box((c[0],c[1],z+.2),(w+.9,d+.9,.22),'plaster',col); m.box((c[0],c[1],z+.38),(w+.6,d+.6,.14),'plaster',col)
def window(m,x,y,z,rot,w=1.0,h=1.7):
    a=math.radians(rot); 
    def bx(lx,ly,lz,sx,sy,sz,mt,c): 
        q=M().box((lx,ly,lz),(sx,sy,sz),mt,c); m.merge(q,(x,y,z),rot)
    bx(0,.02,h/2,w,.1,h,'wood',V([.05,.035,.03])); bx(0,-.10,-.08,w+.5,.42,.16,'plaster',CREAM); bx(0,-.06,h+.10,w+.5,.36,.2,'plaster',RED)
    for s in(-1,1): bx(s*(w/2+.08),-.05,h/2,.16,.24,h,'plaster',CREAM)
    for s in(-1,0,1): bx(s*w*.25,-.03,h/2,.05,.06,h,'wood',WOOD)
    for k in(.3,.6): bx(0,-.03,h*k,w,.06,.05,'wood',WOOD)
def chhatri(m,x,y,z,r=1.0):
    n=6; m.lat((x,y,z),[(r*1.25,0),(r*1.25,.2),(r*1.1,.2)],'stone',SAND,12)
    for i in range(n): a=i*2*math.pi/n; m.lat((x+math.cos(a)*r*.95,y+math.sin(a)*r*.95,z+.2),[(.10,0),(.08,.2),(.07,r*1.25),(.13,r*1.4)],'plaster',CREAM,7)
    m.lat((x,y,z+.2+r*1.4),[(r*1.45,0),(r*1.40,.10),(r*1.05,.16)],'plaster',RED,18); dome(m,(x,y,z+.36+r*1.4),r*.92)
def palace():
    m=M(); m.box((0,0,.6),(34,20,1.2),'stone',SAND); m.box((0,0,1.3),(32.5,18.5,.25),'plaster',RED); m.box((0,0,1.43),(32.2,18.2,.03),'floor',V([1,1,1.]))
    for i in range(6): m.box((0,-10-.45*(5-i)-.0,.12+.2*i-.02),(11,1.0+.0*i,.24+.0*i),'stone',CREAM)
    m.box((0,2,4.6),(30,13,6.6),'plaster',CREAM); cornice(m,(0,2),30,13,7.9)
    for x in np.linspace(-14,14,8):
        column(m,x,-7.2,1.4,5.4,.30)
    for x in np.linspace(-12,12,7): arch(m,x,-7.2,4.0,3.5,3.9,.35,'plaster',CREAM)
    m.box((0,-6,6.95),(30,3.4,.35),'plaster',CREAM); cornice(m,(0,-6),30,3.4,7.2)
    for x in(-12,-8,8,12): window(m,x,-4.55,2.6,0,1.2,2.2)
    m.box((0,-4.5,3.6),(3.4,.2,4.5),'wood',DARK); arch(m,0,-4.75,3.6,3.6,3.9,.35,'gold',GOLD); 
    for s in(-1,1): m.box((s*.85,-4.65,3.4),(1.5,.12,4.0),'wood',WOOD); [m.add(ball((s*.85+a*.45,-4.75,b),.08,6,4),'gold',GOLD) for a in(-1,0,1) for b in(2.2,3,3.8,4.6)]
    m.box((0,3,10.3),(18,9,4.2),'plaster',CREAM); cornice(m,(0,3),18,9,12.4)
    for x in(-6.5,-3.2,0,3.2,6.5): window(m,x,-1.55,9.2,0,1.2,1.9)
    m.box((0,3,14.3),(9,6,3.0),'plaster',CREAM); cornice(m,(0,3),9,6,15.8); 
    for x in(-2.5,0,2.5): window(m,x,-.05,13.4,0,1,1.5)
    dome(m,(0,3,16.3),2.7,n=28)
    for x in(-6.8,6.8): chhatri(m,x,1,12.9,1.25)
    for x in(-13,13):
        for y in(-2.6,6.5): chhatri(m,x,y,8.4,1.35)
    for x in(-10.2,10.2): chhatri(m,x,5,8.4,1.0)
    for s in(-1,1):
        for y in(-1,3,7): window(m,s*15.05,y,2.8,90 if s>0 else -90,1.2,2.2)
    return m
def temple():
    m=M(); m.box((0,0,.5),(12,15,1),'stone',SAND); m.box((0,0,1.1),(11,14,.25),'plaster',RED); m.box((0,0,1.23),(10.8,13.8,.03),'floor',V([1,1,1.]))
    for i in range(4): m.box((0,-7.6-.4*(3-i),.14+.24*i),(4,.9,.28),'stone',CREAM)
    m.box((0,2.5,3.5),(6.5,6.5,4.6),'stone',SAND)
    prev=None
    for i in range(13):
        t=i/12; w=6.7*(1-t**1.7*.78); z=5.8+i*.72; m.box((0,2.5,z),(w,w,.5),'stone',SAND*(1.08 if i%2 else .92)); m.box((0,2.5,z+.36),(w*.93,w*.93,.26),'plaster',RED*(1 if i%3 else 1.2))
        for s in(-1,1): m.box((0,2.5+s*w/2,z),(w*.28,.35,.55),'stone',CREAM); m.box((s*w/2,2.5,z),(.35,w*.28,.55),'stone',CREAM)
    m.lat((0,2.5,15.0),[(1.0,0),(1.35,.25),(1.35,.55),(.9,.8)],'stone',CREAM,20,rib=.07,ribn=12); m.lat((0,2.5,15.8),[(.25,0),(.55,.35),(.6,.6),(.3,.9),(.35,1.0),(.02,1.7)],'gold',GOLD,14)
    for x in(-3.6,3.6):
        for y in(-5.6,-2): column(m,x,y,1.2,3.9,.24)
    m.box((0,-3.6,5.3),(9,6.2,.4),'stone',SAND); m.box((0,-3.6,5.7),(7.4,5,.4),'plaster',RED); m.box((0,-3.6,6.1),(5.6,3.8,.4),'stone',SAND); dome(m,(0,-3.6,6.3),1.1)
    m.box((0,-.78,2.9),(2,.1,3.2),'wood',V([.03,.02,.02])); arch(m,0,-.85,2.9,2.3,3.2,.3,'gold',GOLD); m.add(ball((0,-.95,3.0),.18),'glow',V([1,.6,.2])); return m
def house(seed,w,d,h,col):
    m=M(); r=np.random.default_rng(seed); col=hexc(col); m.box((0,0,.25),(w+.6,d+.6,.5),'stone',SAND); m.box((0,0,.5+h/2),(w,d,h),'plaster' if seed in(1,4) else 'brick',col); cornice(m,(0,0),w,d,h+.5); m.box((0,-d/2-.02,1.55),(1.2,.12,2.1),'wood',DARK); arch(m,0,-d/2-.1,1.5,1.5,2.6,.2,'plaster',CREAM)
    for x in(-w*.32,w*.32): window(m,x,-d/2-.03,1.5,0,.8,1.2)
    for s in(-1,1): window(m,s*(w/2+.03),0,1.5,90*s,.8,1.2)
    if h>4:
        for x in(-w*.3,0,w*.3): window(m,x,-d/2-.03,4.1,0,.8,1.2)
        m.box((0,-d/2-.55,3.75),(w*.9,1.1,.14),'wood',WOOD); [m.box((x,-d/2-1.05,4.1),(.07,.07,.65),'wood',WOOD) for x in np.linspace(-w*.42,w*.42,9)]; m.box((0,-d/2-1.05,4.45),(w*.88,.1,.1),'wood',WOOD)
    if seed%2: chhatri(m,w*.22,d*.1,h+1.0,.8)
    else:
        for sx in(-1,1):
            for sy in(-1,1): m.lat((sx*w*.46,sy*d*.46,h+.95),[(.22,0),(.26,.3),(.12,.55),(.02,.8)],'plaster',CREAM,8)
    # awning
    v=[(-w*.34,-d/2-.05,3.05),(w*.34,-d/2-.05,3.05),(w*.36,-d/2-1.5,2.65),(-w*.36,-d/2-1.5,2.65)]; m.add((v+[(a,b,c-.04) for a,b,c in v],[(0,1,2,3),(7,6,5,4),(3,2,6,7)]),'cloth',hexc(['c8462c','d99a2a','2f7f86','8a3a6a'][seed%4]),[(0,0)]*8); return m
def gate():
    m=M()
    for s in(-1,1): m.box((s*4.6,0,4),(3.4,4,8),'stone',SAND,.92); m.box((s*4.6,0,.5),(3.9,4.5,1),'stone',CREAM); cornice(m,(s*4.6,0),3.1,3.7,8.0); chhatri(m,s*4.6,0,8.6,1.2); window(m,s*4.6,-1.95,4.6,0,1,1.7); m.add(ball((s*4.6,-2.1,3.0),(.5,.14,.5),12,6),'gold',GOLD,None,True)
    m.box((0,0,7.6),(6.2,2.6,1.8),'stone',SAND); cornice(m,(0,0),6.4,2.6,8.4); arch(m,0,0,4.7,6.1,4.4,2.4,'plaster',CREAM); 
    for x in(-2,0,2): dome(m,(x,0,8.9),.55,n=12)
    return m
def wall(): m=M(); m.box((0,0,2),(8,1.1,4),'stone',SAND); m.box((0,0,.3),(8,1.5,.6),'stone',CREAM); m.box((0,0,4.1),(8,1.5,.25),'plaster',RED); [m.lat((x,0,4.2),[(.42,0),(.46,.4),(.25,.8),(.03,1.05)],'plaster',CREAM,8) for x in(-3,-1,1,3)]; return m
def hut():
    m=M(); m.lat((0,0,0),[(2.7,0),(2.7,.28),(2.5,.3)],'soilmat',hexc('b98a5c'),22); m.lat((0,0,.28),[(2.15,0),(2.15,2.0)],'plaster',hexc('c69a68'),22); 
    m.lat((0,0,2.0),[(3.15,-.15),(3.12,.0),(2.2,.95),(1.1,1.85),(.25,2.55),(.28,2.7),(.05,3.1)],'thatch',TH,26,rib=.012,ribn=13); m.lat((0,0,1.95),[(3.1,-.10),(2.0,.55)],'thatch',TH*.5,26)
    for i in range(9):
        a=i*2*math.pi/9+.35; m.add(tube([(2.75*math.cos(a),2.75*math.sin(a),.2),(2.72*math.cos(a),2.72*math.sin(a),2.15)],.07,6),'wood',WOOD,None,True)
    m.box((0,-2.14,1.2),(1.05,.16,1.85),'wood',V([.03,.02,.015])); [m.box((s*.6,-2.2,1.25),(.14,.2,1.95),'wood',WOOD) for s in(-1,1)]; m.box((0,-2.2,2.2),(1.5,.22,.14),'wood',WOOD); return m
def simple():
    m=M(); 
    for i,(x,z) in enumerate(((-.16,.10),(.0,.10),(.16,.10),(-.08,.24),(.08,.24),(0,.38))): m.add(tube([(x,-.5+.03*i,z),(x+.01,.5-.02*i,z)],.082,8),'wood',WOOD*(1+.15*(i%2)),None,True)
    [m.add(tube([(math.cos(a)*.27,y,.21+math.sin(a)*.25) for a in np.linspace(0,6.28,13)],.018,5),'thatch',TH,None,True) for y in(-.28,.28)]; export('firewood',m)
    m=M(); m.lat((0,0,0),[(.10,0),(.21,.10),(.24,.22),(.17,.36),(.10,.42),(.15,.48),(.13,.49)],'plaster',hexc('b5623a'),18); export('water_pot',m)
    m=M(); [m.add(ball((x,y,.06+.03*i),(.18,.12,.035),8,5),'leafmat',hexc('6f9a3a')*(1+.1*i),None,True) for i,(x,y) in enumerate(((0,0),(.08,.07),(-.07,.05),(.02,-.08),(-.03,.02)))]; [m.add(ball((.1*math.cos(a),.1*math.sin(a),.20),.045,7,5),'plaster',hexc('e88a1c'),None,True) for a in(0,2.1,4.2)]; export('leaves',m)
    m=M(); m.lat((0,0,0),[(.16,0),(.24,.10),(.27,.22),(.29,.24)],'thatch',TH,16); [m.add(ball((.17*math.cos(a)*q,.17*math.sin(a)*q,.25+.05*(1-q)),.07,7,5),'plaster',hexc(c),None,True) for a,q,c in zip(np.linspace(0,14,13),np.linspace(1.15,.1,13),['f0961c','d8342c','f3c33a']*5)]; export('flower_basket',m)
    m=M(); 
    for i,(r,c) in enumerate(((.62,'f1e4c4'),(.48,'c23a2a'),(.34,'f1e4c4'),(.20,'c23a2a'),(.09,'f2c23a'))): v,f=lathe((0,0,0),[(r,-.05),(r,.05+.008*i)],28); m.add((v[:,[0,2,1]]*V([1,-1,1])+V([0,0,1.45]),f),'thatch' if i==0 else 'plaster',hexc(c))
    for s in(-1,1): m.add(tube([(s*.55,.45,0),(s*.12,.08,2.0)],.045,6),'wood',WOOD)
    m.add(tube([(0,.9,0),(0,.08,1.9)],.045,6),'wood',WOOD); export('target',m)
    m=M(); m.lat((0,0,0),[(.55,0),(.55,.25),(.40,.3),(.34,.5),(.16,.6),(.14,1.3),(.20,1.38),(.14,1.45),(.13,2.1),(.34,2.2),(.40,2.32),(.36,2.33),(.05,2.28)],'stone',CREAM,16); m.lat((0,0,2.33),[(.10,0),(.12,.10),(.07,.24),(.01,.42)],'flame',V([1,.55,.12]),10); export('lamp_post',m)
    m=M(); [m.box((0,0,.12+.16*i),(1.7-.3*i,1.7-.3*i,.16),'stone',hexc('b5623a')) for i in range(3)]; m.box((0,0,.53),(.7,.7,.06),'plaster',V([.03,.03,.03])); [m.add(tube([(-.28*math.cos(a),-.28*math.sin(a),.56),(.28*math.cos(a),.28*math.sin(a),.68)],.045,6),'wood',DARK) for a in(.3,1.4,2.5)]; export('fire_altar',m)
    m=M(); [m.add(tube([(x,y,0),(x,y,2.4 if y<0 else 2.7)],.05,6),'wood',WOOD) for x in(-1.3,1.3) for y in(-.8,.8)]; m.box((0,-.5,.85),(2.7,1.0,.1),'wood',WOOD); m.box((0,-.95,.45),(2.7,.06,.8),'wood',DARK)
    v=[(-1.6,-1.3,2.3),(1.6,-1.3,2.3),(1.6,1,2.85),(-1.6,1,2.85)]; m.add((v+[(a,b,c-.05) for a,b,c in v],[(0,1,2,3),(7,6,5,4),(1,0,4,5)]),'cloth',hexc('c8462c'),[(0,0)]*8)
    for i in range(14): m.add(ball((-1.1+.42*(i%6)+.05*(i//6),-.75+.28*(i//6),.97+.03*(i%2)),.12,7,5),'plaster',hexc(['e88a1c','c8342c','7a9a2c','e8c23a'][i%4]),None,True)
    export('stall',m)
    m=M(); m.add(tube([(0,0,0),(0,0,5)],.06,8),'wood',DARK); m.add(ball((0,0,5.1),.13),'gold',GOLD,None,True); xs=np.linspace(0,1,7); v=[];uv=[];co=[]
    for x in xs: 
        for s in(0,1): v.append((.05+x*1.7,.10*math.sin(x*6)*x,4.9-.10*x-s*(1.25*(1-x)+.02))); uv.append((x,s)); co.append(hexc('e8801c')*(1.1 if s==0 else .9))
    n=len(v); f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(6)]; m.add((v+v,f+[tuple(k+n for k in t[::-1]) for t in f]),'cloth',co+co,uv+uv); export('banner',m,False)
    m=M(); P=[(0,-3+6*t,.0) for t in np.linspace(0,1,13)]; v=[];f=[]; k=9
    for i in range(13):
        t=i/12*2-1; w=.75*(1-abs(t)**2.6)+.03; z=.55*abs(t)**2.4
        for q in(0,1): 
            for j in range(k): a=math.pi*j/(k-1); rr=1-q*.10; v.append((-w*rr*math.cos(a),3.0*t,z+.55-(.55*rr)*math.sin(a)*(1-abs(t)*.5)))
    for i in range(12):
        for j in range(k-1): a=i*2*k+j; b=a+2*k; f+=[(a,a+1,b+1,b),(a+k,b+k,b+k+1,a+k+1)]
        for j in(0,k-1): a=i*2*k+j; b=a+2*k; f.append((a,b,b+k,a+k))
    m.add((v,f),'wood',WOOD,None,False); [m.box((0,y,.42),(1.25,.3,.06),'wood',DARK) for y in(-1.3,0,1.3)]; export('boat',m)
    # weapons
    m=M(); T=np.linspace(-1,1,25); P=[(0,-(.30*(1-abs(t)**1.6)-.10*max(0,abs(t)-.82)*5*0)+.0+.10*max(0,abs(t)-.80)/.2*-1,.72*t) for t in T]; P=V(P); P[:,1]+=.30; rr=[.006+.011*(1-abs(t)**2) for t in T]; m.add(tube(P,rr,8),'wood',hexc('7a3e1c'),None,True)
    for t in(-.98,-.62,-.12,.12,.62,.98): i=int((t+1)*12); m.add(tube(P[max(0,i-0):min(25,i+2)],[rr[i]*1.35]*len(P[max(0,i-0):min(25,i+2)]),8),'gold',GOLD,None,True)
    m.add(tube(P[11:14],.019,8),'cloth',hexc('8a1c14'),[(0,0)]*24,True); export('bow',m,False); print('BOWTIP',P[0],P[-1],P[12])
    m=M(); m.add(tube([(0,0,-.40),(0,0,.36)],.0055,6),'wood',hexc('c9a263'),None,True); m.lat((0,0,.35),[(.014,0),(.017,.02),(.001,.09)],'gold',GOLD,6)
    for a in(0,2.09,4.19): d=V([math.cos(a),math.sin(a),0]); v=V([d*.005+[0,0,-.38],d*.04+[0,0,-.40],d*.04+[0,0,-.31],d*.005+[0,0,-.25]]); m.add((np.concatenate([v,v]),[(0,1,2,3),(7,6,5,4)]),'cloth',hexc('d8432a'),[(0,0)]*8)
    export('arrow',m,False)
    m=M(); m.add(tube([(0,0,-.35),(0,0,.55)],[.022,.026],8),'wood',DARK,None,True); m.lat((0,0,.50),[(.05,0),(.12,.05),(.155,.16),(.12,.27),(.05,.32),(.03,.36),(.005,.42)],'metal',hexc('6a6058'),12,rib=.10,ribn=6); export('mace',m)
    m=M(); m.add(tube([(0,0,-1.0),(0,0,1.1)],.018,7),'wood',WOOD,None,True); m.lat((0,0,1.08),[(.03,0),(.05,.06),(.004,.34)],'metal',hexc('b8b0a4'),6,sy=.35); export('spear',m)
    m=M(); [m.add(ball((.30*math.cos(a)*q,.30*math.sin(a)*q,.05+.10*(1-q)),(.13,.07,.05),7,5),'plaster',hexc('e88aa8')*(1.2-.3*q),None,True) for q,n_ in((1,8),(.6,6)) for a in np.linspace(0,6.28,n_,endpoint=False)]; m.add(ball((0,0,.13),.07),'gold',GOLD); m.lat((.0,0,.0),[(.62,.0),(.60,.015),(.01,.02)],'leafmat',hexc('4a8a3a'),14); export('lotus',m,False)
def buildings():
    export('palace',palace(),aod=2.5); export('temple',temple(),aod=2)
    export('house_a',house(1,7,6,3.4,'e2b888')); export('house_b',house(2,6.5,6,6.0,'d99a72')); export('house_c',house(4,6,5.5,3.2,'c9b48a')); export('house_d',house(3,7.5,6,6.0,'e6d2a4'))
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); os.makedirs(OUT,exist_ok=True)
    export('tree_broad',tree(3,8.5,3.6,.36,'leaf_broad',110,1.05),False); export('tree_wide',tree(11,7.0,4.6,.50,'leaf_broad',135,1.15,.38),False); export('tree_tall',tree(21,13,3.2,.34,'leaf_broad',120,1.1,.50,lean=.5),False); export('tree_flower',tree(8,7,3.1,.28,'leaf_flower',95,.95),False)
    b=M(); q=tree(4,1.3,.85,.05,'leaf_broad',30,.42,.1); b.merge(q,(0,0,-.1)); export('bush',b,False); b=M().merge(tree(6,1.2,.8,.05,'leaf_flower',28,.40,.1),(0,0,-.1)); export('bush_flower',b,False)
    export('fern',cards('fern',7,.42,.95,.85,3),False); export('grass_tuft',cards('grass_blades',3,.75,.55,0,2),False)
    export('rock_a',rock(1,(1.2,.95,.85))); export('rock_b',rock(9,(2.6,2.0,2.4))); export('rock_c',rock(15,(.55,.45,.35),2)); export('cliff',rock(27,(6,4.5,6.5),4))
    export('hut',hut()); export('palace',palace(),aod=2.5); export('temple',temple(),aod=2); export('gate',gate(),aod=2); export('wall',wall())
    export('house_a',house(1,7,6,3.4,'e2b888')); export('house_b',house(2,6.5,6,6.0,'d99a72')); export('house_c',house(4,6,5.5,3.2,'c9b48a')); export('house_d',house(3,7.5,6,6.0,'e6d2a4'))
    b=M(); chhatri(b,0,0,.0,1.9); export('pavilion',b); simple()
