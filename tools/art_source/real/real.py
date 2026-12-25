"""Realistic characters: MPFB body on the game's skeleton + textile, gold and hair.
Run: python3 real.py <name> [out.png]"""
import bpy,sys,os,math,numpy as np,cv2; sys.path[:0]=['/home/claude/mh','/home/claude/art']
import human,fit,chars as K
from chars import tube,lathe,ball,hexc,sdf_mesh,cap,ell,su,GOLD
from mathutils import Vector
from mathutils.bvhtree import BVHTree
TEX='/home/claude/game/assets/textures/characters'; OUT='/home/claude/game/assets/characters'; V=np.array
class Part:
    def __init__(s,v,f,uv,mat,col=(1,1,1),w=None,tris=None):
        s.v=V(v,dtype=float); s.f=[tuple(int(i) for i in t) for t in f]; s.uv=uv; s.mat=mat; c=V(col,dtype=float); s.col=np.tile(c,(len(s.v),1)) if c.ndim==1 else c; s.w=w; s.tris=tris
def boxuv(v,f,k): 
    r=[]
    for t in f:
        p=v[list(t)]; n=np.abs(np.cross(p[1]-p[0],p[2]-p[0])); a=int(n.argmax()); i,j=[(1,2),(0,2),(0,1)][a]; r.append([(q[i]*k,q[j]*k) for q in p])
    return r
class Ch:
    def __init__(s): s.p=[]
    def add(s,vf,mat,col=(1,1,1),w='DEF-head',k=8,uv=None,tris=None): v,f=vf; v=V(v,dtype=float); s.p.append(Part(v,f,uv or boxuv(v,f,k),mat,col,w,tris)); return s.p[-1]
# ---------- skin
def sample_uv(P,pt,d=(0,1,0)):
    r=P['tree'].ray_cast(Vector(pt),Vector(d)); 
    if r[0] is None: return None
    fi=r[2]; f=P['f'][fi]; u=V(P['uv'][fi]); vs=P['v'][list(f)]; w=1/(np.linalg.norm(vs-V(r[0][:]),axis=1)**2+1e-10); 
    # bilinear by least squares in the quad plane
    A=np.c_[vs-vs.mean(0),np.ones(len(vs))]; m=np.linalg.lstsq(A,u,rcond=None)[0]; return np.r_[V(r[0][:])-vs.mean(0),1]@m
def bake_skin(name,o,P,Hc,kept,size=2048):
    size=o.get('skin_size',size)
    im=cv2.imread(human.D+'/skins/'+o['skinmap'])[...,:3]; im=cv2.resize(im,(size,size),interpolation=cv2.INTER_AREA); lin=(im[...,::-1]/255.)**2.2
    base=np.median(lin[::8,::8].reshape(-1,3),0)*1.02; ratio=np.clip(lin/base,.02,2.2).astype(np.float32); sky=hexc(o['skin'])
    lum=ratio.mean(2,keepdims=True); chroma=ratio/lum; warm=o.get('warm',.8); out=sky*lum**o.get('contrast',.9)*chroma**warm
    red=np.clip((cv2.GaussianBlur(chroma[...,0]/chroma[...,1],(0,0),2)-o.get('lipcut',1.22))/.30,0,1)[...,None]; lu=sample_uv(P,(0,-.4,Hc[2]-.066)); yy,xx=np.mgrid[0:size,0:size]; red=red*np.clip(1.7-np.hypot(xx-lu[0]*size,yy-(1-lu[1])*size)/(size*.0165),0,1)[...,None]; 
    if o.get('lip'): out=out*(1-red*.75)+hexc(o['lip'])*lum*1.25*red*.75
    if o.get('vanara'): t=cv2.imread(f'{TEX}/fur.png')[...,2].astype(np.float32)/255; t=cv2.resize(t,(size//4,size//4),interpolation=cv2.INTER_AREA); t=cv2.resize(np.tile(t/t.mean(),(8,8)),(size,size),interpolation=cv2.INTER_AREA)[...,None]; fm=np.zeros((size,size),np.float32); fw=face_part(P,Hc)
    if o.get('vanara'):
        for q,u in zip(P['f'],P['uv']):
            e=float(fw[list(q)].mean()); e>.02 and cv2.fillPoly(fm,[V([(a[0]*size,(1-a[1])*size) for a in u]).round().astype(np.int32)],e)
        fm=cv2.GaussianBlur(cv2.dilate(fm,np.ones((5,5))),(0,0),4)[...,None]; out=out*(1+(np.clip(1+(t-1)*2.4,.62,1.38)-1)*(1-fm))
    img=(np.clip(out,0,1)**(1/2.2)*255).astype(np.uint8)[...,::-1].copy()
    til=o.get('tilak'); S=16
    def draw(pts,wd,col):
        for hx in(1,): 
            q=[sample_uv(P,(Hc[0]+x,Hc[1]-.4,Hc[2]+z)) for x,z in pts]; q=[a for a in q if a is not None]
            q=V([(a[0]*size*S,(1-a[1])*size*S) for a in q]).astype(np.int32); 
            layer=np.zeros((size,size),np.uint8)
            for i in range(len(q)-1): cv2.line(layer,tuple(map(int,q[i])),tuple(map(int,q[i+1])),255,max(1,int(wd*(.75+.25*math.sin(i)))),cv2.LINE_AA,4)
            a=cv2.GaussianBlur(layer,(0,0),1.1)[...,None]/255.*.92; img[:]=(img*(1-a)+V(col[::-1])*a).astype(np.uint8)
    if til=='v':
        for s in(1,-1): draw([(s*x,z) for x,z in((.0005,.024),(.0045,.0265),(.0062,.034),(.0075,.044),(.0085,.055))],9,(244,228,186))
        draw([(0,.0285),(0,.036),(0,.044),(0,.053)],8,(196,34,24))
    if til=='dot': draw([(0,.034),(.0004,.0345),(0,.035)],13,(176,16,28))
    if til=='three':
        for z in(.036,.044,.052): draw([(x,z) for x in np.linspace(-.030,.030,14)],8,(232,228,218))
        draw([(0,.044),(.0004,.0445)],20,(176,30,24))
    m=np.zeros((size,size),np.uint8)
    for u in kept: cv2.fillPoly(m,[V([(q[0]*size,(1-q[1])*size) for q in u]).round().astype(np.int32)],255)
    m=cv2.dilate(m,np.ones((13,13),np.uint8)); img[m==0]=img[m>0].mean(0)
    cv2.imwrite(f'{TEX}/{name}_skin.jpg',img,[1,93])
    if o.get('nrm') and 0: n=cv2.imread(human.D+'/skins/'+o['nrm']); cv2.imwrite(f'{TEX}/skin_normal.jpg',cv2.resize(n,(1024,1024),interpolation=cv2.INTER_AREA),[1,92])
# ---------- build
import json
_J=None
def jaw_weights():
    """how much each point of the face follows the lower jaw (from MakeHuman's own face rig)"""
    global _J
    if _J is None:
        S='/tmp/mpfb2/src/mpfb/data/rigs/standard/'; b=json.load(open(S+'rig.default.json')); b=b.get('bones',b); w=json.load(open(S+'weights.default.json'))['weights']; _J=np.zeros(13380); tot=np.zeros(13380)
        def under(k):
            while k: 
                if k=='jaw': return True
                k=b[k]['parent'] if k in b else ''
            return False
        for k,l in w.items():
            for i,q in l:
                if i<13380: tot[i]+=q; _J[i]+=q*under(k)
        _J/=np.maximum(tot,1e-6)
    return _J
def add_jaw(R,B,Hc):
    ear=B['v'][B['ear']]; hinge=V([0,ear[:,1].min()+.005,Hc[2]-.028]); bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=R; R.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); b=R.data.edit_bones.new('DEF-jaw'); b.head=hinge; b.tail=hinge+V([0,-.07,-.05]); b.parent=R.data.edit_bones['DEF-head']; b.use_deform=True; bpy.ops.object.mode_set(mode='OBJECT')
    j=jaw_weights(); assert len(B['v'])==len(j),(len(B['v']),len(j))
    for i in np.nonzero(j>.01)[0]:
        w=B['w'][i]; h=w.get('DEF-head',0); 
        if h>0: w['DEF-jaw']=h*j[i]; w['DEF-head']=h*(1-j[i])
    B['w']=fit.limit(B['w']); B['jaw']=j
def follow_jaw(B,Hc,P):
    from mathutils.kdtree import KDTree
    v=B['v']; ix=np.nonzero((v[:,2]>Hc[2]-.16)&(v[:,2]<Hc[2]+.05)&(v[:,1]<.03)&(np.abs(v[:,0])<.09))[0]; T=KDTree(len(ix)); [T.insert(Vector(v[i]),int(i)) for i in ix]; T.balance(); r=[]
    for p in P:
        n=T.find_n(Vector(p),4); q=float(np.mean([B['jaw'][i] for _,i,_ in n])); q=max(q,float(np.clip((Hc[2]-.10-p[2])/.02,0,1))); r.append({'DEF-jaw':q,'DEF-head':1-q})
    return r
def build(name,o):
    bpy.ops.wm.read_factory_settings(use_empty=True); H,J=human.make(o['body'])
    for x in list(bpy.data.objects): bpy.data.objects.remove(x)
    R,G=fit.game_rig(); fn=fit.fit(H,J,G); P={}
    for k,d in H.items():
        v,w=fn(d['v'],d['w']); P[k.split('.')[-1]]=dict(v=v,f=d['f'],uv=d['uv'],w=fit.limit(w),img=d['img'])
    B=P['body']; B['tree']=BVHTree.FromPolygons([tuple(x) for x in B['v']],B['f']); ev=P['high-poly']['v']; Hc=V([0,-.02,ev[:,2].mean()]); C=Ch(); fem=o.get('female',0)
    if o.get('vanara'): vanara_face(P,H,Hc,o); B['tree']=BVHTree.FromPolygons([tuple(x) for x in B['v']],B['f'])
    B['ear']=V([w.get('ears',0)>.5 for w in H['h.body']['w']]); add_jaw(R,B,Hc)
    K.RIG=R; K.BN=[b.name for b in R.data.bones]; bi={b:i for i,b in enumerate(K.BN)}; K.MV=B['v']; K.MT=B['f']; K.MB=B['tree']; B['ear']=V([w.get('ears',0)>.5 for w in H['h.body']['w']]); K.MW=np.zeros((len(B['v']),len(K.BN)))
    for i,w in enumerate(B['w']):
        for g,q in w.items(): K.MW[i,bi[g]]=q
    # body, without what the clothes hide
    v=B['v']; ar=np.abs(v[:,0]); arm=K.MW[:,[i for b,i in bi.items() if any(x in b for x in('arm','hand','f_','thumb'))]].sum(1)>.5
    lo,hi=o.get('hide',(o.get('hem',.2)+.09,.985)); hid=(v[:,2]>lo)&(v[:,2]<hi)&~arm
    sh=o.get('shell') or (dict(z0=1.02,z1=1.455,x1=.30,mat=o.get('fabric','silk'),col=o['border'],lift=.007) if fem else None)
    if sh: hid|=(v[:,2]>(.9 if fem else sh['z0']+.03))&(v[:,2]<sh['z1']-.035)&(ar<sh['x1']-.03)&(v[:,2]<sh['z1']-.040-(.055*np.exp(-(v[:,0]/.085)**2)*(v[:,1]<.02)))
    kf=[i for i,t in enumerate(B['f']) if not all(hid[list(t)])]
    bake_skin(o.get('skin_as',name),o,B,Hc,[B['uv'][i] for i in kf]); B['nr']=normals(v,B['f']); B['sh']=sh; B['armw']=arm
    C.p.append(Part(v,[B['f'][i] for i in kf],[B['uv'][i] for i in kf],o.get('skin_as',name)+'_skin',col=fur_colour(B,Hc,o) if o.get('vanara') else (1,1,1),w=B['w'],tris=o.get('body_tris',13500)))
    e=P['high-poly']; a=cv2.imread(e['img'][0],cv2.IMREAD_UNCHANGED); h_,w_=a.shape[:2]
    ke=[i for i,u in enumerate(e['uv']) if a.shape[2]<4 or np.mean([a[int((1-q[1])*h_)%h_,int(q[0]*w_)%w_,3] for q in u])>100]
    C.p.append(Part(e['v'],[e['f'][i] for i in ke],[e['uv'][i] for i in ke],'eye_real',w=e['w'],col=o.get('eyecol',(1,1,1)))); cv2.imwrite(f'{TEX}/eye_real.png',cv2.resize(a[...,:3],(512,512),interpolation=cv2.INTER_AREA))
    for k,p in P.items():
        if k.startswith('eyebrow') or k.startswith('eyelash'):
            m='brow_'+k[-3:] if k.startswith('eyebrow') else 'lash'; C.p.append(Part(p['v'],p['f'],p['uv'],m,o.get('browcol',(1,1,1)),w=p['w'])); t=cv2.imread(p['img'][0],-1); t=cv2.resize(t,(256,256),interpolation=cv2.INTER_AREA); t=t.astype(np.float32); t[...,3]=np.clip(t[...,3]*(1.7 if m[0]=='b' else 1.1),0,255); t[...,:3]=(12,14,20) if m[0]=='b' else 6; cv2.imwrite(f'{TEX}/{m}.png',t)
        elif k==o['body']['hair'].split('.')[0]:
            hm='hair_'+k; hz=np.clip((p['v'][:,2]-(Hc[2]-.16))/.12,0,1); W=[{'DEF-head':float(q),'DEF-spine.003':float(1-q)} for q in hz]
            t=cv2.imread(p['img'][0],-1).astype(np.float32); t=cv2.resize(t,(1024,1024),interpolation=cv2.INTER_AREA); g=t[...,:3].mean(2,keepdims=True); g=g/ g[t[...,3]>128].mean(); t[...,:3]=np.clip(g**1.15*105,0,255); cv2.imwrite(f'{TEX}/{hm}.png',t)
            hv=tuck(p['v'].copy(),B,Hc) if o.get('tuck',1) else p['v'].copy(); C.p.append(Part(hv,p['f'],p['uv'],hm,hexc(o.get('hair','15100e'))*4,w=W)); C.hair=C.p[-1]
    f_=v[(np.abs(v[:,0])<.004)&(v[:,2]<Hc[2]-.045)&(v[:,2]>Hc[2]-.085)&(v[:,1]<Hc[1]-.03)]; C.lip=V([0,f_[:,1].min(),Hc[2]-.063]); C.lip[2]=C.lip[2] if 'mouth' not in o else Hc[2]-o['mouth']
    # upper teeth, seen when the mouth opens
    ln=(np.abs(v[:,0])<.012)&(v[:,2]<Hc[2]-.04)&(v[:,2]>Hc[2]-.09)&(v[:,1]<C.lip[1]+.022); up=v[ln&(B['jaw']<.4)]; low=v[ln&(B['jaw']>.6)]; zm=(np.sort(up[:,2])[:3].mean()+np.sort(low[:,2])[-3:].mean())/2; y0=C.lip[1]+.0115; xs=np.linspace(-.019,.019,13); tv=[];tf=[]
    for x in xs: tv+=[(x,y0+x*x*26,zm+.006),(x,y0-.0005+x*x*26,zm-.0045+abs(x)*.10)]
    for i in range(12): tf.append((2*i,2*i+1,2*i+3,2*i+2))
    C.add((V(tv),tf),'pearl',(.86,.82,.72)); C.lip[2]=zm
    dress(C,o,B,Hc,G,fem)
    if o.get('heads'): ten_heads(C,Hc,o); twenty_arms(C,o)
    if o.get('headless'): belly_face(C,B,Hc,o)
    if o.get('vanara'): ruff(C,B,Hc,o)
    if o.get('build',1)!=1: bulk(C,o['build'])
    if o.get('vanara') and not o.get('notail'): tail(C,B,R,o)
    return C,R
def cut(p,ok):
    """the part of a shape whose points are all chosen"""
    k=[i for i,t in enumerate(p.f) if all(ok[list(t)])]
    if not k: return None
    use=np.unique(np.concatenate([p.f[i] for i in k])); ix={int(a):b for b,a in enumerate(use)}; uv=p.uv if not isinstance(p.uv,str) else [[(0,0)]*len(t) for t in p.f]
    return Part(p.v[use],[tuple(ix[a] for a in p.f[i]) for i in k],[uv[i] for i in k],p.mat,p.col[use],None)
def reduce(p,tris):
    n=sum(len(t)-2 for t in p.f)
    if n<=tris: return p
    me=bpy.data.meshes.new('r'); me.from_pydata([tuple(x) for x in p.v],[],p.f); ul=me.uv_layers.new(name='U'); ul.data.foreach_set('uv',V([q for u in p.uv for q in u],dtype=np.float32).ravel()); ca=me.color_attributes.new('C','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.c_[p.col,np.ones(len(p.v))].ravel()); ob=bpy.data.objects.new('r',me); bpy.context.collection.objects.link(ob); m=ob.modifiers.new('d','DECIMATE'); m.ratio=tris/n; m.use_collapse_triangulate=True
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); u=e.uv_layers[0].data; r=Part([x.co[:] for x in e.vertices],[tuple(q.vertices) for q in e.polygons],[[tuple(u[l].uv) for l in q.loop_indices] for q in e.polygons],p.mat,V([x.color[:3] for x in e.color_attributes['C'].data])); bpy.data.objects.remove(ob); return r
def of(p,names):
    if isinstance(p.w,str): return np.full(len(p.v),float(p.w in names))
    return V([sum(q for g,q in w.items() if g in names) for w in p.w])
def gather(src,most,rest):
    """one shape for each material, with few triangles"""
    g={}
    for p in src:
        k='skin' if p.mat.endswith('_skin') else p.mat
        if k not in g: g[k]=Part(p.v,p.f,p.uv,p.mat,p.col,None); continue
        q=g[k]; off=len(q.v); q.v=np.concatenate([q.v,p.v]); q.col=np.concatenate([q.col,p.col]); q.f=q.f+[tuple(i+off for i in t) for t in p.f]; q.uv=q.uv+p.uv
    return [reduce(q,next((n for m,n in most.items() if k.startswith(m)),rest)) for k,q in g.items()]
def ten_heads(C,Hc,o):
    fix_lathe_uv(C); src=[]
    for p in list(C.p):
        ok=(of(p,('DEF-head','DEF-jaw'))>.55)&(p.v[:,2]>Hc[2]-.125)
        q=cut(p,ok) if ok.any() else None
        if q and q.mat not in('lash','pearl','gold','wood_bead'): src.append(q)
    src=gather(src,{'skin':620,'hair':330,'eye':70,'gold_carved':520,'strands':110},90)
    print('one head',{q.mat:sum(len(t)-2 for t in q.f) for q in src},sum(len(t)-2 for q in src for t in q.f))
    for s,cnt in((1,5),(-1,4)):
        for i in range(1,cnt+1):
            k=.90-.035*i; a=s*(.10+.13*i); c,z=math.cos(a),math.sin(a); x=s*(.045+.150*i-.006*i*i); at=V([x,.012+.010*i*i,-.010*i])
            for q in src:
                v=(q.v-Hc)*k; v=np.stack([v[:,0]*c-v[:,1]*z,v[:,0]*z+v[:,1]*c,v[:,2]],1)+Hc+at; C.p.append(Part(v,q.f,q.uv,q.mat,q.col,'DEF-head'))
def twenty_arms(C,o):
    sh=V([.185,.067,1.441]); src=[]
    AR=lambda S:tuple(f'DEF-{n}.{S}' for n in('upper_arm','forearm','hand')+tuple(f'f_{f}.0{i}' for f in('index','middle','ring','pinky') for i in(1,2,3))+tuple(f'thumb.0{i}' for i in(1,2,3)))
    for p in list(C.p):
        if p.mat in('strands',) : continue
        ok=(of(p,AR('L'))>.6)&(p.v[:,0]>.20); q=cut(p,ok) if ok.any() else None
        if q: src.append(q)
    src=gather(src,{'skin':300,'gold_carved':90},24)
    print('one arm',{q.mat:sum(len(t)-2 for t in q.f) for q in src},sum(len(t)-2 for q in src for t in q.f)); hand=V([.80,.067,1.441])
    bl=lathe((0,0,0),[(.012,-.10),(.014,.02),(.045,.03),(.045,.045),(.030,.06),(.034,.30),(.044,.52),(.030,.62),(.001,.72)],6,sy=.16); hi=lathe((0,0,0),[(.020,-.12),(.014,-.10),(.014,.025),(.055,.03),(.055,.045),(.0,.05)],8,sy=.5)
    mc=lathe((0,0,0),[(.014,-.25),(.016,.32),(.06,.34),(.095,.44),(.06,.54),(.01,.58)],9,rib=.1,ribn=5)
    for i in range(9):
        a=math.radians(-62+16.5*i); c,z=math.cos(a),math.sin(a); k=.94-.012*abs(i-4)
        for s in(1,-1):
            def place(v): d=(v-sh)*k; d=np.stack([d[:,0]*c-d[:,2]*z,d[:,1],d[:,0]*z+d[:,2]*c],1); r=d+sh+V([-.03,.060+.012*(i%3),-.02+.006*i]); r[:,0]*=s; return r
            fl=lambda f:f if s>0 else [t[::-1] for t in f]
            for q in src: C.p.append(Part(place(q.v),fl(q.f),q.uv if s>0 else [u[::-1] for u in q.uv],q.mat,q.col,'DEF-spine.003'))
            w=(i+(s<0))%3
            for (vv,ff),mt,cc in(((bl,'metal',(.62,.63,.68)),(hi,'gold',GOLD)) if w==0 else (((mc,'gold_carved',GOLD),) if w==1 else ())): v=vv.copy(); v=np.stack([v[:,0]+hand[0]-.02,v[:,1]+hand[1]+.03,v[:,2]+hand[2]],1); C.add((place(v),fl(ff)),mt,cc,'DEF-spine.003',k=9)
def belly_face(C,B,Hc,o):
    out=[]
    for p in C.p:
        gone=(of(p,('DEF-head','DEF-jaw','DEF-neck'))>.5)&(p.v[:,2]>1.50)
        if isinstance(p.w,str) and p.w in('DEF-head','DEF-jaw'): continue
        if gone.any():
            k=[i for i,t in enumerate(p.f) if not any(gone[list(t)])]; p.f=[p.f[i] for i in k]; p.uv=[p.uv[i] for i in k]
        if p.f: out.append(p)
    C.p=out; sk=o['skin']; T=B['tree']; v=B['v']; n=lambda z:float(T.ray_cast(Vector((0,-.6,z)),Vector((0,1,0)))[0][1]); mat=[p.mat for p in C.p if p.mat.endswith('_skin')][0]; u0=C.p[0].uv[len(C.p[0].uv)//2][0]
    def skin(vf,w): C.add(vf,mat,(.9,.9,.9),w,uv=[[u0]*len(t) for t in vf[1]])
    skin(ball((0,.050,1.485),(.150,.125,.070),22,12),'DEF-spine.003')
    z=1.270; y=n(z); C.add(ball((0,y+.055,z),(.105,.090,.092),26,16),'pearl',(.92,.78,.42),'DEF-spine.003'); C.add(ball((0,y-.022,z),(.048,.020,.048),20,10),'gem',(.75,.16,.02),'DEF-spine.003'); C.add(ball((0,y-.037,z),(.016,.010,.036),12,8),'gem',(.01,.01,.01),'DEF-spine.003')
    for up,r in((1,.030),(-1,.022)): a=np.linspace(-.08,math.pi+.08,20); P=np.stack([.118*np.cos(a),y-.020+.055*np.abs(np.cos(a))**2,z+up*(.088*np.sin(a))+.004],1); skin(tube(P,np.interp(np.linspace(0,1,20),[0,.5,1],[.012,r,.012]),10),'DEF-spine.003')
    P=np.stack([np.linspace(-.13,.13,18),y-.012+.05*np.linspace(-1,1,18)**2,z+.125-.05*np.linspace(-1,1,18)**2*-.6],1); C.add(tube(P,.020*np.sin(np.linspace(.3,2.84,18)),8),'strands',(.05,.04,.03),'DEF-spine.003',k=8)
    z=1.075; y=min(n(z),n(z+.03)); C.add(ball((0,y+.045,z),(.165,.070,.070),26,14),'gem',(.10,.008,.008),'DEF-spine.002')
    a=np.linspace(0,2*math.pi,36,endpoint=False); P=np.stack([.175*np.cos(a),y-.014+.070*np.abs(np.cos(a))**2.2,z+.078*np.sin(a)],1); C.add(tube(P,.017,9,True),mat,(.62,.30,.28),'DEF-spine.002',uv=None); C.p[-1].uv=[[u0]*len(t) for t in C.p[-1].f]
    for up in(1,-1):
        for x in np.linspace(-.13,.13,9): h=.050 if abs(abs(x)-.0975)<.01 else .030; yy=y-.022+.070*(abs(x)/.175)**2.2; e=.070*math.sqrt(1-(x/.175)**2); C.add(tube([(x,yy+.012,z+up*e),(x,yy,z+up*(e-h*.5)),(x,yy+.004,z+up*(e-h))],[.014,.010,.001],7),'pearl',(.86,.80,.62),'DEF-spine.002')
def vanara_face(P,H,Hc,o):
    """a noble monkey face: muzzle forward, flat broad nose, deep brow, round ears"""
    b=P['body']; ear=V([w.get('ears',0)>.5 for w in H['h.body']['w']]); k=o.get('muzzle',1.)
    def warp(v):
        v=v.copy(); x,y,z=v[:,0],v[:,1],v[:,2]-Hc[2]; front=np.clip((-y-.045)/.035,0,1)
        m=np.exp(-(np.abs(x)/.040)**2.6-(np.abs(z+.062)/.036)**2.4)*front; n=np.exp(-(x/.020)**2-((z+.030)/.020)**2)*front
        cheek=np.exp(-((np.abs(x)-.036)/.018)**2-((z+.050)/.026)**2)*front; brow=np.exp(-((np.abs(x)-.026)/.026)**2-((z-.020)/.010)**2)*front
        v[:,1]+=-.034*k*m+.013*k*n-.006*k*cheek-.006*brow; v[:,0]*=1+.16*m*k+.55*n*k; v[:,2]+=-.004*m*k+.004*n*k; return v
    for q in P.values():
        if q is P.get('high-poly') : continue
        q['v']=warp(q['v'])
    for s in(1,-1):
        e=ear&(np.sign(b['v'][:,0])==s); c=b['v'][e].mean(0); d=b['v'][e]-c; r=np.linalg.norm(d,axis=1); inn=np.clip((np.abs(b['v'][e][:,0])-.066)/.012,0,1)[:,None]; b['v'][e]=c+d*(1+.42*inn)+V([s*.010,.0,.006])*inn
def face_part(B,Hc):
    """0 to 1: the bare face, without fur"""
    v=B['v']; x,z=v[:,0],v[:,2]-Hc[2]; fr=np.clip((-v[:,1]-.040)/.02,0,1)
    return np.clip(np.exp(-(np.abs(x)/.050)**5-(np.abs(z+.052)/.052)**5)+np.exp(-((np.abs(x)-.031)/.027)**4-((z-.003)/.022)**4),0,1)*fr
def fur_colour(B,Hc,o):
    v=B['v']; x,z=v[:,0],v[:,2]-Hc[2]; face=face_part(B,Hc)
    f=hexc(o['face'])/hexc(o['skin']); belly=np.exp(-(x/.11)**4)*np.clip((-v[:,1]-.03)/.05,0,1)*np.clip((z+.20)/-.05,0,1)*(z>-.85)
    c=np.ones((len(v),3))*(1+belly[:,None]*.30); palm=np.clip((np.abs(x)-.70)/.05,0,1)*np.clip((1.435-v[:,2])/.01,0,1)
    face=np.maximum(face,palm*.7)[:,None]; return c*(1-face)+f*face
def tuft(p,d,L,w,bend=.0):
    d=d/np.linalg.norm(d); return tube([p-d*L*.12,p+d*L*.35+V([0,0,-bend*L*.2]),p+d*L*.75+V([0,0,-bend*L*.7]),p+d*L+V([0,0,-bend*L*1.1])],[w*.8,w,w*.55,.0006],4)
def ruff(C,B,Hc,o):
    """fur around the face, combed back and down, and on the forearms"""
    r=np.random.default_rng(6); T=B['tree']; col=hexc(o.get('mane',o['skin'])); base=hexc(o['skin'])
    def put(q,d,L,w,b,W,c):
        l,n,_,_=T.find_nearest(Vector(q)); C.add(tuft(V(l[:]),V(n[:])*.18+d,L,w,b),'strands',c*r.uniform(.8,1.2),W,k=16)
    for s in(1,-1):
        for ring in range(4):
            m=26
            for i in range(m):
                a=-1.45+i/(m-1)*2.7+ring*.05; x=(.058+.007*ring)*math.cos(a*.70); z=-.030+.084*math.sin(a); y=-.060+.026*ring; k=.5+.5*math.sin(a)
                put(Hc+V([s*x,y,z])+r.normal(size=3)*.002,V([s*(.30+.10*r.normal()),.62,-.75+.75*k]),r.uniform(.034,.050)*(1.15-.35*k),.0052,.12,'DEF-head',(base*.55+col*.45) if ring<2 else col)
        for i in range(o.get('arm_fur',0)):
            x=r.uniform(.47,.70); a=r.uniform(0,6.28); put((s*x,.067+.05*math.cos(a),1.44+.05*math.sin(a)),V([s*1.0,.10*math.cos(a),.10*math.sin(a)]),r.uniform(.026,.040),.0040,.0,'DEF-forearm.'+('L' if s>0 else 'R'),base*.75+col*.25)
    for i in range(26): put(Hc+V([r.normal()*.020,-.098,-.112+r.normal()*.005]),V([r.normal()*.12,.10,-1]),r.uniform(.020,.034),.0042,0,'DEF-jaw',base*.5+col*.5)
TAIL=8
def tail(C,B,R,o):
    """a long tail with its own bones, moved by the game"""
    P=interp([(0,.085,1.00),(0,.19,.97),(0,.34,.88),(0,.50,.84),(0,.64,.93),(0,.70,1.10),(0,.665,1.28),(0,.57,1.40),(0,.49,1.44)],TAIL*4+1); Q0=P[[0,-1]].copy()
    for _ in range(10): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
    P[[0,-1]]=Q0; bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=R; R.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); par=R.data.edit_bones['DEF-hips']
    for i in range(TAIL): b=R.data.edit_bones.new(f'DEF-tail{i+1}'); b.head=P[i*4]; b.tail=P[i*4+4]; b.parent=par; b.use_deform=True; par=b
    bpy.ops.object.mode_set(mode='OBJECT'); n=len(P); rad=np.interp(np.linspace(0,1,n),[0,.08,.6,.9,1],[.030,.026,.021,.023,.012])*o.get('tail',1.); m=9; v,f=tube(P,rad,m); W=[]
    for i in range(n):
        t=i/4-.5; a=int(np.clip(math.floor(t),0,TAIL-1)); b=min(a+1,TAIL-1); q=np.clip(t-a,0,1)
        for _ in range(m): W.append({f'DEF-tail{a+1}':1.-q,f'DEF-tail{b+1}':q} if a!=b else {f'DEF-tail{a+1}':1.})
    r=np.random.default_rng(9); col=hexc(o.get('mane',o['skin'])); C.add((v,f),'fur',np.repeat(hexc(o['skin'])[None]*1.15,len(v),0),W,k=6)
    for i in range(70):
        j=r.integers(n-8,n); d=P[min(j+1,n-1)]-P[j-1]; d=d/np.linalg.norm(d); C.add(tuft(P[j]+r.normal(size=3)*.008,d+r.normal(size=3)*.26,r.uniform(.05,.09),.0070,0),'strands',col*r.uniform(.7,1.1),f'DEF-tail{TAIL}',k=16)
def tuck(h,B,Hc):
    e=B['v'][B['ear']]; ey=e[:,1].max(); zt=e[:,2].max()+.002; ex=np.abs(e[:,0]).max()
    k=np.clip((zt+.028-h[:,2])/.03,0,1)*np.clip((np.abs(h[:,0])-.030)/.02,0,1); lim=ey+.002+.004*np.sin(h[:,2]*90); y=np.where(h[:,1]<lim,lim+(h[:,1]-lim)*.10,h[:,1]); h[:,1]+= (y-h[:,1])*k
    x=np.abs(h[:,0]); m=np.maximum(ex-.004,.0); x2=np.where(x>m,m+(x-m)*.35,x); h[:,0]=np.sign(h[:,0])*(x+(x2-x)*k); return h
def cloth_uv_leg(v,f,mode):
    r=[]
    for t in f:
        p=v[list(t)]; cx=.09*np.sign(p[:,0].mean()) if mode=='legs' else 0; a=np.arctan2(p[:,0]-cx,-p[:,1]); 
        if a.max()-a.min()>math.pi: a=np.where(a<0,a+2*math.pi,a)
        r.append([(x*.7+y*2.2,z*4.2) for x,y,z in zip(a,p[:,1],p[:,2])])
    return r
def dress(C,o,B,Hc,G,fem):
    cl=hexc(o['cloth']); bo=hexc(o['border']); fab=o.get('fabric','silk'); bfab=o.get('bfabric','zari'); zl=o.get('hem',.20); wear=o.get('wear','dhoti')
    # ---- dhoti: two draped legs, front pleats, real folds
    def fold(a,z,n,amp): 
        q=a*n+1.7*np.sin(z*5+a)+.6*np.sin(z*11); return amp*(np.sin(q)+.35*np.sin(2*q+.8)+.25*np.sin(q*.5+2))
    q=B['v'][(B['v'][:,2]>.93)&(B['v'][:,2]<1.05)&(np.abs(B['v'][:,0])<.3)]; q=q[np.abs(q[:,0])<.24]; B['wx']=np.abs(q[:,0]).max(); B['wy0'],B['wy1']=q[:,1].min(),q[:,1].max(); print('waist',B['wx'],B['wy0'],B['wy1'])
    if wear=='dhoti':
        def df(P):
            ax=P.copy(); ax[...,0]=np.abs(ax[...,0]); z=P[...,2]; dn=np.clip((1.0-z)*2.2,0,1)
            leg=cap(ax,(.090,.004,.92),(.098,.022,zl),.128,.092); a=np.arctan2(ax[...,0]-.094,-(P[...,1]-.01)); leg=leg+fold(a+.9*(z-.6)*(P[...,1]<0),z+.3*np.sign(P[...,0]),9,.0062)*dn
            d=su(leg,ell(P,(0,.5*(B['wy0']+B['wy1']),.985),(B['wx']+.022,.5*(B['wy1']-B['wy0'])+.020,.20)),.05)
            # pleats gathered at the front
            t=np.clip((1.02-z)/(1.02-zl-.10),0,1); wd=.034+.040*t; y0=B['wy0']-.012-.022*np.sin(t*2.6)-.006*t; f_=np.maximum(np.abs(P[...,0]-.004)-wd,np.abs(P[...,1]-y0-.0065*np.sign(np.sin(P[...,0]/wd*13))*np.abs(np.sin(P[...,0]/wd*13))**.6)-.017); f_=np.maximum(f_,(zl+.10)-z); d=su(d,f_,.013)
            swag=np.sin((z*1.0+np.abs(P[...,0])*1.1)*62)*.0035*np.exp(-((z-.86)/.09)**2)*(P[...,1]<.04); d=d+swag
            d=np.maximum(d,z-1.05); return np.maximum(d,zl-z)
        v,f=sdf_mesh(df,(-.27,-.21,zl-.02),(.27,.20,1.07),.0062); mode='legs'; weight='legs'
        fr=lambda c:(c[:,1]<-.095)&(np.abs(c[:,0])<.085)&(c[:,2]<.98)
        v,f=thin(v,f,o.get('cloth_tris',11000)); f=[t for t in f if not (v[list(t),2].max()<zl+.004 )]
        cen=v[V(f)].mean(1); BD=.105; hemz=np.where(fr(cen)&(np.abs(cen[:,1])>.10),zl+.10,zl); isb=(cen[:,2]<hemz+BD*.9)
        split_border(C,v,f,isb,lambda p,c:[(x*1.54+y*3.,(z-zl)/BD) for x,y,z in zip(angs(p),p[:,1],p[:,2])],cloth_uv_leg,cl,bo,fab,bfab,weight,zl,BD,mode)
    if wear=='sari':
        def sf(P):
            z=P[...,2]; t=np.clip((1.02-z)/1.0,0,1); rx=.150+.10*t**1.3; ry=.118+.095*t**1.2; q=np.sqrt((P[...,0]/rx)**2+((P[...,1]-.005)/ry)**2)-1; a=np.arctan2(P[...,0],-P[...,1])
            d=q*ry*.8+fold(a,z,12,.0065)*t**.7+.0075*np.sin(P[...,0]*165)*(P[...,1]<0)*np.exp(-(P[...,0]/.075)**4)*np.clip(t*2,0,1)
            return np.maximum(np.maximum(d,z-1.075),zl-z)
        v,f=sdf_mesh(sf,(-.31,-.27,zl-.02),(.31,.27,1.095),.0072); v,f=thin(v,f,o.get('cloth_tris',11000)); f=[t for t in f if not (v[list(t),2].max()<zl+.004)]; cen=v[V(f)].mean(1); BD=.13
        split_border(C,v,f,cen[:,2]<zl+BD*.92,lambda p,c:[(x*1.5,(z-zl)/BD) for x,z in zip(angs(p),p[:,2])],cloth_uv_leg,cl,bo,fab,bfab,'skirt',zl,BD,'skirt')
        blouse(C,o,B,bo,fab)
    if B['sh'] and wear!='sari': shell(C,o,B,B['sh'])
    # tree of what is worn, for sashes and ornaments to lie on
    keep=[p for p in C.p if getattr(p,'sh',0) or p.w in('legs','skirt','transfer') or p.mat.endswith('_skin')]; vs=[];fs=[];off=0
    for p in keep: vs+=[tuple(x) for x in p.v]; fs+=[tuple(i+off for i in t) for t in p.f]; off+=len(p.v)
    T=BVHTree.FromPolygons(vs,fs)
    def snap(q,lift): l,n,_,_=T.find_nearest(Vector(q)); return V(l[:])+V(n[:])*lift
    def smooth(P,k,c=False):
        for _ in range(k):
            if c: P=(np.roll(P,1,0)+2*P+np.roll(P,-1,0))/4
            else: P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
        return P
    def ribbon(pts,w,lift,mat,col,edge=None,n=70,k=17,folds=4,amp=.006,w1=None):
        Q=V(pts,dtype=float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))]; L=t[-1]; tt=np.linspace(0,L,n); P=smooth(np.stack([np.interp(tt,t,Q[:,i]) for i in range(3)],1),14)
        P=V([snap(q,lift) for q in P]); P=smooth(P,6); N_=smooth(V([(lambda l,nn:V(nn[:]) )(*T.find_nearest(Vector(q))[:2]) for q in P]),10); N_/=np.linalg.norm(N_,axis=1)[:,None]
        v=[];uv=[]
        for i in range(n):
            tg=P[min(i+1,n-1)]-P[max(i-1,0)]; s_=np.cross(tg,N_[i]); s_/=np.linalg.norm(s_)+1e-9; W=np.interp(i/(n-1),[0,.16,.88,1],[w*.35,w,w,(w1 or w)*(.35 if not fem else 1)])
            for j in range(k):
                u=j/(k-1)*2-1; q=P[i]+s_*u*W; l,nn,_,_=T.find_nearest(Vector(q)); h=(q-V(l[:]))@N_[i]; q=q+N_[i]*(max(0,lift*.6-h)+amp*(.5+.5*math.sin(u*math.pi*folds+math.sin(i*.13)*1.4))*(1-.3*abs(u))+.001); v.append(q); uv.append((tt[i]*4.2,u*w*4.2))
        v=V(v); f=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j) for i in range(n-1) for j in range(k-1)]
        e=2 if edge is not None else 0
        def emit(sel,m,c,uvf):
            ff=[f[(i)*(k-1)+j] for i in range(n-1) for j in sel]; ff=ff+[t[::-1] for t in ff]; C.add((v,ff),m,c,'transfer',uv=[[uvf(x) for x in t] for t in ff]).sash=1
        emit(range(e,k-1-e),mat,col,lambda x:uv[x])
        if e:
            emit(range(0,e),bfab,edge,lambda x:(uv[x][0]*1.6,(x%k)/e)); emit(range(k-1-e,k-1),bfab,edge,lambda x:(uv[x][0]*1.6,(k-1-x%k)/e))
    s1=hexc(o.get('sash',o['border']))
    if wear!='none':
        W_=B['wx']+.04; D_=.5*(B['wy1']-B['wy0'])+.04; a=np.linspace(0,2*math.pi,49)[:-1]
        for z,r,m,cc in((1.030,.021,fab,s1),(1.052,.013,fab,s1*.8)):
            loop=V([snap((W_*math.sin(x),.5*(B['wy0']+B['wy1'])-D_*math.cos(x),z+.004*math.sin(3*x)),.006) for x in a]); loop=smooth(loop,5,True); C.add(twist(loop,r,10,.62),m,cc,'transfer',k=5)
        if o.get('gold',0): # engraved belt
            loop=V([snap((W_*math.sin(x),.5*(B['wy0']+B['wy1'])-D_*math.cos(x),1.005),.013) for x in a]); loop=smooth(loop,5,True); band(C,loop,.021,.005,14,'DEF-hips'); c=loop[0]; C.add(lathe_y(c+V([0,-.004,0]),[(.034,0),(.035,.006),(.026,.009),(.024,.014),(.006,.016),(.0,.016)],28),'gold_carved',GOLD,'DEF-hips',k=14); C.add(ball(c+V([0,-.020,0]),(.011,.007,.011),14,8),'gem',hexc('b01020'),'DEF-hips')
            for s in(-1,1): # hanging tassels
                C.add(tube([c+V([s*.05,-.006,-.02]),c+V([s*.05,-.020,-.10]),c+V([s*.05,-.022,-.17])],[.006,.010,.013],10),fab,s1,'legs',k=20); C.add(ball(c+V([s*.05,-.010,-.03]),.010,10,7),'gold',GOLD,'DEF-hips')
    if o.get('sash2'):
        sc=hexc(o['sash2'])
        if fem: ribbon([(.16,-.03,1.02),(.10,-.13,1.12),(.02,-.15,1.25),(-.03,-.14,1.36),(-.10,-.06,1.46),(-.12,.03,1.49),(-.12,.12,1.42),(-.11,.14,1.25),(-.10,.14,1.02),(-.10,.16,.80)],.078,.012,fab,sc,bo,n=80)
        else: ribbon([(-.17,-.02,1.03),(-.11,-.11,1.12),(-.02,-.13,1.25),(.07,-.10,1.38),(.125,-.02,1.475),(.13,.06,1.46),(.08,.13,1.32),(-.02,.13,1.18),(-.13,.09,1.05)],.056,.017,fab,sc,bo)
    if o.get('thread'): 
        P=smooth(V([snap(q,.004) for q in interp([(-.13,-.06,1.08),(-.05,-.12,1.20),(.03,-.12,1.33),(.10,-.05,1.45),(.11,.06,1.46),(.04,.13,1.32),(-.07,.11,1.15),(-.14,.02,1.06)],50)]),4); C.add(tube(P,.0028,6),'cotton',hexc('efe6cf'),'transfer',k=30)
    def garland():
        a=np.linspace(0,2*math.pi,72,endpoint=False); r_=np.random.default_rng(2); P=smooth(V([snap(q,.030) for q in np.stack([.120*np.sin(a),-.01-.10*np.cos(a),1.50-.36*(.5+.5*np.cos(a))**1.3],1)]),8,True); C.add(tube(P,.012,6,True),'leaf_green' if 0 else 'cotton',hexc('3f6a24'),'transfer',k=20)
        for i,q in enumerate(P):
            for _ in range(2): C.add(ball(q+r_.normal(size=3)*.008,V([.021,.021,.017])*r_.uniform(.8,1.15),6,4),'cotton',hexc(['fbf4e2','fbf4e2','f3b53a'][i%3]),'transfer',k=20)
    if o.get('garland'): garland()
    def neck(r,drop,zt=1.50):
        a=np.linspace(0,2*math.pi,56,endpoint=False); P=np.stack([r*np.sin(a),-.01-.085*np.cos(a),zt-drop*(.5+.5*np.cos(a))**1.2],1); P=V([snap(q,.009) for q in P]); return smooth(P,8,True)
    if o.get('gold',0)>=1:
        P=neck(.085,.075); band(C,P,.013,.0045,9,'transfer',up=True); 
        for i in range(-8,9): q=P[i]; C.add(ball(q+V([0,-.004,-.018]),(.0045,.0045,.0075),8,6),'gem' if i%2 else 'gold',hexc('0b7a4a') if i%4==1 else (hexc('b01020') if i%2 else GOLD),'transfer')
        if o['gold']>=2:
            P=neck(.105,.20); C.add(tube(P,.0042,8,True),'gold',GOLD,'transfer',k=30); c=P[0]; C.add(lathe_y(c+V([0,-.004,-.022]),[(.027,0),(.028,.005),(.020,.008),(.018,.011),(.004,.012),(0,.012)],24),'gold_carved',GOLD,'transfer',k=16); C.add(ball(c+V([0,-.017,-.022]),(.010,.007,.012),12,8),'gem',hexc('1450b0'),'transfer')
            P=neck(.095,.135); 
            for q in clear(C,resample(P,64)): C.add(ball(q,.0052,7,5),'pearl',(.90,.86,.78),'transfer')
        for S,s in(('L',1),('R',-1)):
            for x0,x1,fn_ in((.655,.700,'forearm'),(.300,.336,'upper_arm')):
                rr=[];xs=np.linspace(x0,x1,5); 
                rad=max(np.percentile(np.linalg.norm((B['v']-V([0,G[f'DEF-{fn_}.L'][0][1],1.441]))[(np.abs(B['v'][:,0]-s*x)<.02)][:,1:],axis=1),90) for x in xs); cy=V([(lambda q:q.mean(0))(B['v'][np.abs(B['v'][:,0]-s*x)<.02][:,1:]) for x in xs]).mean(0)
                pr=[(rad+.002,x0-.004),(rad+.008,x0),(rad+.009,x0+.006),(rad+.005,x0+.009),(rad+.006,x1-.009),(rad+.009,x1-.006),(rad+.008,x1),(rad+.002,x1+.004)]; C.add(lathe_x((0,cy[0],cy[1]),pr,30,s),'gold_carved',GOLD,f'DEF-{fn_}.{S}',uv='lathe')
                if fn_=='upper_arm': C.add(ball((s*(x0+x1)/2,cy[0],cy[1]+rad+.010),(.011,.013,.007),12,7),'gem',hexc('b01020'),f'DEF-{fn_}.{S}'); [C.add(ball((s*((x0+x1)/2),cy[0]+d,cy[1]+rad+.004),.006,8,6),'pearl',(.9,.86,.78),f'DEF-{fn_}.{S}') for d in(-.021,.021)]
            v=B['v']; 
            a_=v[(v[:,2]<.13)&(v[:,2]>.085)&(v[:,0]*s>0)]; c=a_.mean(0); r=np.percentile(np.linalg.norm((a_-c)[:,:2],axis=1),97); C.add(lathe((c[0],c[1],.105),[(r+.001,-.012),(r+.007,-.009),(r+.009,0),(r+.007,.009),(r+.001,.012)],30),'gold_carved',GOLD,'DEF-shin.'+S,uv='lathe')
    if o.get('beads'):
        for dr in(.12,.17):
            for q in clear(C,resample(neck(.095,dr),int(46+dr*100))): C.add(ball(q,.0066,7,5),'wood_bead',hexc('6a3418'),'transfer')
    if o.get('ear'):
        v=B['v'][B['ear']]
        for s in(1,-1):
            e=v[v[:,0]*s>0]; c=e[e[:,2]<np.percentile(e[:,2],12)].mean(0); c=V([s*(np.abs(e[:,0]).max()+.001),c[1],c[2]+.008])
            C.add(lathe_x((0,c[1],c[2]-.010),[(.0,abs(c[0])),(.013,abs(c[0])),(.014,abs(c[0])+.003),(.009,abs(c[0])+.005),(.0,abs(c[0])+.006)],20,s),'gold_carved',GOLD,uv='lathe'); C.add(ball(c+V([s*.006,0,-.010]),.0045,8,6),'gem',hexc('b01020')); C.add(lathe(c+V([0,0,-.044]),[(.0005,.022),(.004,.018),(.011,.006),(.012,.0),(.0005,-.002)],14),'gold',GOLD); [C.add(ball(c+V([.010*math.cos(x),.010*math.sin(x),-.047]),.0026,6,5),'pearl',(.9,.86,.78)) for x in np.arange(6)*math.pi/3]
    head_wear(C,o,B,Hc,G); extras(C,o,B,Hc)
    if o.get('quiver'): quiver(C,o,ribbon,T)
def clear(C,P):
    q=np.concatenate([p.v for p in C.p if getattr(p,'sash',0)]+[np.zeros((1,3))]); return [x for x in P if np.linalg.norm(q-x,axis=1).min()>.018]
def interp(p,n): p=V(p,dtype=float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; x=np.linspace(0,t[-1],n); return np.stack([np.interp(x,t,p[:,i]) for i in range(3)],1)
def resample(P,n): return interp(np.concatenate([P,P[:1]]),n+1)[:-1]
def angs(p):
    cx=.09*np.sign(p[:,0].mean()); a=np.arctan2(p[:,0]-cx,-p[:,1]); return np.where(a<0,a+2*math.pi,a) if a.max()-a.min()>math.pi else a
def thin(v,f,tris):
    me=bpy.data.meshes.new('t'); me.from_pydata([tuple(x) for x in v],[],[tuple(int(i) for i in t) for t in f]); ob=bpy.data.objects.new('t',me); bpy.context.collection.objects.link(ob); m=ob.modifiers.new('s','SMOOTH'); m.factor=.4; m.iterations=2; m=ob.modifiers.new('d','DECIMATE'); m.ratio=min(1,tris/len(f))
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); r=V([x.co[:] for x in e.vertices]),[tuple(p.vertices) for p in e.polygons]; bpy.data.objects.remove(ob); return r
def split_border(C,v,f,isb,uvb,uvm,cl,bo,fab,bfab,w,zl,BD,mode):
    for sel,m,c in((~isb,fab,cl),(isb,bfab,bo)):
        ff=[t for t,k in zip(f,sel) if k]; 
        if ff: C.add((v,ff),m,c,w,uv=[uvb(v[list(t)],0) for t in ff] if m==bfab and sel is not None and c is bo else uvm(v,ff,mode))
def twist(P,r,n,flat):
    v,f=tube(P,r,n,True,flat); m=len(P); c=np.repeat(P,n,0); q=np.arange(m*n); a=2*np.pi*(q%n)/n+ (q//n)*2*np.pi*4/m*1.5; v=c+(v-c)*(1+(.13 if r<.022 else .05)*np.sin(a*3))[:,None]; return v,f
def band(C,P,h,th,n,w,up=False):
    """flat engraved band along a closed loop"""
    m=len(P); L=np.r_[0,np.cumsum(np.linalg.norm(np.roll(P,-1,0)-P,axis=1))]; v=[];cen=P.mean(0); prof=[(-1,0),(-1,1),(-.7,1.5),(-.55,1),(.55,1),(.7,1.5),(1,1),(1,0)]; k=len(prof)
    for i in range(m):
        o=P[i]-cen; o[2]=0; o/=np.linalg.norm(o); t=P[(i+1)%m]-P[i-1]; t/=np.linalg.norm(t); u=np.cross(o,t); u/=np.linalg.norm(u); u*=np.sign(u[2])
        if up: o=o*.85+V([0,0,.35])*(o[1]<0); o/=np.linalg.norm(o); u=np.cross(o,t); u/=np.linalg.norm(u); u*=np.sign(u[2])
        for a,b in prof: v.append(P[i]+u*a*h+o*b*th)
    f=[];uv=[]; per=max(1,round(L[-1]*n/2)); hh=[0,.02,.08,.12,.38,.42,.48,.5]
    for i in range(m):
        for j in range(k-1): f.append((i*k+j,((i+1)%m)*k+j,((i+1)%m)*k+j+1,i*k+j+1)); a,b=L[i]/L[-1]*per,L[i+1]/L[-1]*per; uv.append([(a,hh[j]),(b,hh[j]),(b,hh[j+1]),(a,hh[j+1])])
    C.add((v,f),'gold_carved',GOLD,w,uv=uv)
def lathe_y(c,prof,n): v,f=lathe((0,0,0),[(r,z) for r,z in prof],n); v=np.stack([v[:,0],-v[:,2],v[:,1]],1); return v+c,f
def lathe_x(c,prof,n,s): v,f=lathe((0,0,0),prof,n); v=np.stack([v[:,2]*s,v[:,0]*1.0,v[:,1]],1); return v+V(c),f
def lathe_uv(f,n,m,rep,vv):
    r=[]
    for t in f:
        if len(t)!=4: r.append([(0,0)]*len(t)); continue
        i,j=t[0]//n,t[0]%n; r.append([(j/n*rep,vv[i]),((j+1)/n*rep,vv[i]),((j+1)/n*rep,vv[i+1]),(j/n*rep,vv[i+1])])
    return r
def head_wear(C,o,B,Hc,G):
    k=o.get('crown'); v=B['v']; top=v[:,2].max(); 
    if not k: return
    # rim follows the head
    zc=Hc[2]+o.get('rim',.066); q=v[np.abs(v[:,2]-zc)<.012]; hq=C.hair.v[np.abs(C.hair.v[:,2]-zc)<.012] if hasattr(C,'hair') else q
    allq=np.concatenate([q,hq]); rx=np.percentile(np.abs(allq[:,0]),96)+.004; y0,y1=np.percentile(allq[:,1],[1,99]); cy=(y0+y1)/2; ry=(y1-y0)/2+.005; sy=ry/rx; c=V([0,cy,zc]); print('crown',rx,ry,cy,top)
    n=64
    def L(prof,mat='gold_carved',rep=8,tilt=.05,rib=0,ribn=16):
        prof=[(r,z if z<.04 else .04+(z-.04)*o.get('crown_h',.74)) for r,z in prof]
        pv,pf=lathe(c,prof,n,rib,ribn,sy,tilt); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(V(prof),axis=0),axis=1))]; C.p.append(Part(pv,pf,lathe_uv(pf,n,len(prof),rep,l*7.8),mat,GOLD,'DEF-head'))
    if k=='royal':
        R=rx; L([(R-.004,-.012),(R+.004,-.012),(R+.007,-.007),(R+.004,-.002),(R+.004,.026),(R+.008,.030),(R+.008,.036),(R+.002,.040)])
        L([(R+.001,.038),(R+.003,.050),(R-.002,.070),(R-.012,.086),(R-.008,.090),(R-.010,.096),(R-.018,.099)],rep=8,rib=.012)
        L([(R-.018,.098),(R-.020,.110),(R-.030,.128),(R-.027,.132),(R-.030,.137),(R-.038,.140)],rep=6,rib=.014); L([(R-.038,.139),(R-.042,.150),(R-.054,.166),(R-.051,.170),(R-.055,.175),(R-.064,.178)],rep=4,rib=.02); L([(R-.064,.177),(.012,.188),(.007,.196),(.014,.204),(.013,.212),(.004,.222),(.0005,.236)],'gold')
        def on(a,z,e=0): r=R+.006+e; return c+V([r*math.sin(a),-r*sy*math.cos(a)+z*.05,z])
        for i,a in enumerate(np.linspace(-1.15,1.15,9)): # leaf plates
            h=.036+.044*math.cos(a*1.25)**2; leaf(C,on,a,h,.0165+.006*(i==4))
            C.add(ball(on(a,.012+.0,.003),(.0065,.0065,.0085) if i%2==0 else (.005,.005,.005),10,7),'gem' ,hexc('b01020') if i%2==0 else hexc('0b7a4a'))
        for a in np.linspace(-1.5,1.5,45): C.add(ball(on(a,-.013,-.001),.0028,6,5),'pearl',(.9,.86,.78))
        for a in np.linspace(-1.5,1.5,31): C.add(ball(on(a,.041,-.002),.0024,6,5),'gold',GOLD)
        # peacock-feather eye above the centre jewel
        C.add(ball(on(0,.050,.011),(.0075,.006,.010),12,8),'gem',hexc('b01020'))
    if k=='band':
        L([(rx-.003,-.012),(rx+.004,-.011),(rx+.006,-.004),(rx+.004,.0),(rx+.004,.016),(rx+.006,.020),(rx+.003,.024),(rx-.004,.024)]); on=lambda a,z,e=0:c+V([(rx+.006+e)*math.sin(a),-(rx+.006+e)*sy*math.cos(a),z])
        for i,a in enumerate((-.42,-.21,0,.21,.42)): leaf(C,on,a,(.030,.042,.062,.042,.030)[i],.013); C.add(ball(on(a,.008,.002),.006 if a else .009,10,7),'gem',hexc('b01020') if i%2==0 else hexc('0b7a4a'))
def coil(c,R0,R1,h,r,turns,n=90,sy=1.):
    t=np.linspace(0,1,n); a=t*turns*2*math.pi; R=np.interp(t,[0,.12,.75,1],[R0,R0,R1,R1*.25]); P=np.stack([c[0]+R*np.sin(a),c[1]+R*np.cos(a)*sy,c[2]+h*t],1); return tube(P,np.interp(t,[0,.05,.8,1],[r*.5,r,r*.9,r*.45]),9)
def strand_uv(f,n,m,k=1.): return [[((i%n if not(i%n==0 and any(j%n==n-1 for j in t)) else n)/n*k,(i//n)*.10) for i in t] if len(t)==4 else [(0,0)]*len(t) for t in f]
def extras(C,o,B,Hc):
    v=B['v']; hc=hexc(o.get('hair','15100e'))*3; H=Hc
    head=v[v[:,2]>H[2]+.03]; top=v[:,2].max(); hs=C.hair.v if hasattr(C,'hair') else head; topc=V([0,hs[hs[:,2]>hs[:,2].max()-.03][:,1].mean()+.012,hs[:,2].max()-.012])
    if o.get('knot'):
        vv,ff=coil(topc,.040,.030,.062,.0165,2.6); C.add((vv,ff),'strands',hc,uv=strand_uv(ff,9,90)); C.add(ball(topc+V([0,0,.040]),(.034,.034,.040),16,10),'strands',hc*.8,k=9)
        for i in range(18): a=i/18*2*math.pi; C.add(ball(topc+V([.049*math.sin(a),.049*math.cos(a),.004]),.0068,7,5),'wood_bead',hexc('6a3418'))
    if o.get('turban'):
        zc=H[2]+.060; q=hs[np.abs(hs[:,2]-zc)<.015]; q=np.concatenate([q,v[np.abs(v[:,2]-zc)<.012]]); rx=np.percentile(np.abs(q[:,0]),96); y0,y1=np.percentile(q[:,1],[1,99]); cy=(y0+y1)/2; ry=(y1-y0)/2; c=V([0,cy,zc]); tc=hexc(o['turban'])
        for i,(k,z) in enumerate(((1.0,.0),(1.07,.018),(1.08,.038),(1.0,.058),(.84,.076),(.60,.090),(.32,.098))):
            a=np.linspace(0,2*math.pi,40,endpoint=False); P=np.stack([rx*k*np.sin(a),cy-ry*k*np.cos(a),zc+z+.016*(-1)**i*np.sin(a)],1); vv,ff=twist(P,.0235,12,.8); C.add((vv,ff),'cotton',tc*(1-.05*(i%2)),k=7)
        C.add(ball(c+V([0,0,.055]),(rx*.95,ry*.95,.045),20,10),'cotton',tc,k=7); C.add(ball(c+V([0,-ry-.018,.030]),(.012,.007,.015),10,7),'gem',hexc('b01020')); vv,ff=ball(c+V([0,-ry-.013,.030]),(.018,.006,.021),14,8); C.add((vv,ff),'gold',GOLD)
    if o.get('beard'):
        L=o['beard']; T=B['tree']; bc=hexc(o.get('beardcol','15100e'))*1.6; lip=C.lip
        def f(P):
            sh=P.shape[:-1]; Q=P.reshape(-1,3); d=np.empty(len(Q))
            for i,q in enumerate(Q): l,n,_,_=T.find_nearest(Vector(q)); w=Vector(q)-l; d[i]=w.length*(1 if w.dot(n)>0 else -1)
            d=d.reshape(sh); ear=B['v'][B['ear']]; ey=ear[:,1].min(); jaw=H[2]-.088
            th=.010+.004*np.sin(P[...,0]*230+P[...,2]*60)*.5; d=d-th
            d=np.maximum(d,P[...,1]-ey); up=lip[2]+.012+np.clip(np.abs(P[...,0])-.030,0,1)*1.05; d=np.maximum(d,P[...,2]-up)
            d=np.maximum(d,-(np.sqrt((P[...,0]/.027)**2+((P[...,2]-lip[2])/.0115)**2)-1)*.012*(P[...,1]<lip[1]+.03)-0*d); d=np.maximum(d,(H[2]-.135)-P[...,2])
            tail=cap(P,(0,lip[1]+.020,jaw+.004),(0,lip[1]+.018,jaw-L),.036,.012)+.0022*np.sin(P[...,0]*210+P[...,2]*25); d=su(d,tail,.018); return np.maximum(d,-(np.sqrt((P[...,0]/.030)**2+((P[...,2]-lip[2]+.001)/.0145)**2)-1)*.014-10.*(P[...,1]>lip[1]+.035))
        vv,ff=sdf_mesh(f,(-.095,lip[1]-.045,H[2]-.10-L),(.095,.03,H[2]+.02),.0050); vv,ff=thin(vv,ff,2600); C.add((vv,ff),'strands',bc,follow_jaw(B,Hc,vv),k=7)
    if o.get('moustache'):
        bc=hexc(o.get('beardcol','15100e'))*1.6; lip=C.lip
        for s in(1,-1):
            pts=[(.002,.0145),(.012,.0150),(.024,.007),(.034,-.004)] if not o.get('demon') else [(.002,.0145),(.014,.016),(.030,.008),(.046,.016),(.056,.030)]
            P=[]
            for x,z in interp([(a,b,0) for a,b in pts],14)[:,:2]:
                r=B['tree'].ray_cast(Vector((s*x,-.4,lip[2]+z)),Vector((0,1,0))); P.append(V(r[0][:])+V([0,-.003,0]) if r[0] is not None else P[-1])
            C.add(tube(P,np.interp(np.linspace(0,1,14),[0,.3,.7,1],[.0035,.0062,.0048,.0012]),8),'strands',bc,k=12)
    if o.get('horns'):
        for s in(1,-1):
            t=np.linspace(0,1,14); P=interp([H+V([s*x,y,z]) for x,y,z in((.052,-.03,.070),(.085,-.040,.105),(.112,-.055,.150),(.108,-.085,.205))],14); vv,ff=tube(P,(.023*(1-t)**.8+.0015)*(1+.09*np.sin(t*60)),12); C.add((vv,ff),'wood_bead',hexc('8a7a5c')*np.linspace(.35,1.3,len(vv))[:,None]); lip=C.lip
            P=[lip+V([s*.017,.004,-.004]),lip+V([s*.019,-.010,.006]),lip+V([s*.0185,-.012,.022])]; C.add(tube(P,[.0045,.004,.0008],8),'pearl',hexc('efe6c8'),'DEF-jaw')
def leaf(C,on,a,h,w):
    n=9;k=7;v=[];uv=[]
    for i in range(n):
        t=i/(n-1); wd=w*math.sin(math.pi*min(1,.28+t*.72))**.75*(1 if t<1 else 0)+.0003
        for j in range(k): u=j/(k-1)*2-1; v.append(on(a+u*wd/.09,.022+t*h,.004+.006*(1-u*u)*(1-t)+.010*math.sin(t*2.6)*0+.004*t)); uv.append((.25+u*.12,.10+t*.32))
    f=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j) for i in range(n-1) for j in range(k-1)]; f+=[t[::-1] for t in f]; C.add((V(v),f),'gold_carved',GOLD*1.05,uv=[[uv[x] for x in t] for t in f])
    e=[V(v[i*k+(0)]) for i in range(n)]+[V(v[i*k+k-1]) for i in range(n-1)][::-1]; C.add(tube(e,.0017,5),'gold',GOLD)
def quiver(C,o,ribbon,T):
    a=V([.11,.168,1.08]);b=V([-.135,.182,1.52]); P=np.linspace(a,b,12); v,f=tube(P,[.030,.037,.041,.042,.043,.044,.045,.046,.047,.048,.049,.050],24); uv=lathe_uv(f[:-2],24,12,6,np.linspace(0,1.9,12))+[[(0,0)]*24]*2; C.add((v,f),'leather',hexc('5a2c16'),'DEF-spine.003',uv=uv)
    d=(b-a)/np.linalg.norm(b-a)
    for t in(.02,.5,.97): q=a+(b-a)*t; r=np.interp(t,[0,.2,1],[.034,.043,.052]); vv,ff=tube([q-d*.014,q-d*.012,q-d*.006,q+d*.006,q+d*.012,q+d*.014],[r,r+.004,r+.002,r+.002,r+.004,r],24); C.add((vv,ff),'gold_carved',GOLD,'DEF-spine.003',uv=lathe_uv(ff[:-2],24,6,6,[0,.03,.1,.4,.47,.5])+[[(0,0)]*24]*2)
    rng=np.random.default_rng(3)
    for i in range(9):
        r=.030*math.sqrt((i+.5)/9); q=b+V([r*math.cos(i*2.4),r*.8*math.sin(i*2.4),0]); h=.13+.035*rng.random(); C.add(tube([q-d*.05,q+d*h],.0032,6),'wood_bead',hexc('b98a4e'),'DEF-spine.003'); e=q+d*(h-.035)
        for n in range(3):
            g=i+n*2.094; w=V([math.cos(g),math.sin(g)*.8,0])*.016; vv=V([e-d*.034,e-d*.024+w,e+d*.022+w,e+d*.030]); C.add((np.concatenate([vv,vv]),[(0,1,2,3),(7,6,5,4)]),fabn(o),hexc(['d8432a','e8d9b0','2f7d5a'][i%3]),'DEF-spine.003',k=6)
    ribbon([(-.14,.09,1.44),(-.115,-.0,1.47),(-.07,-.10,1.40),(0,-.12,1.29),(.09,-.11,1.17),(.15,-.02,1.09),(.13,.09,1.08)],.015,.016,'leather',hexc('5a2c16'),None,n=50,k=5,folds=0,amp=0)
def fabn(o): return 'cotton'
def bulk(C,bw):
    g=bw-1
    for p in C.p:
        v=p.v; w=np.clip((1.62-v[:,2])/.1,0,1); arm=np.clip((np.abs(v[:,0])-.18)/.08,0,1)*(v[:,2]>1.2); tor=w*(1-arm); v[:,1]*=1+g*tor; v[:,0]*=1+g*.55*tor*np.clip((v[:,2]-.85)/.2,0,1)
        v[:,2]=np.where(arm>0,1.44+(v[:,2]-1.44)*(1+g*arm*.9),v[:,2]); v[:,1]=np.where(arm>0,.067+(v[:,1]-.067)*(1+g*arm*.6),v[:,1]); lg=v[:,2]<.85; v[lg,0]=np.sign(v[lg,0])*(.09+(np.abs(v[lg,0])-.09)*(1+g*.8))
def normals(v,f):
    n=np.zeros_like(v); 
    for t in f: q=v[list(t)]; c=np.cross(q[1]-q[0],q[2]-q[0]); n[list(t)]+=c
    return n/(np.linalg.norm(n,axis=1)[:,None]+1e-12)
def shell(C,o,B,sh):
    """a fitted garment: the body surface moved outwards"""
    v=B['v']; ar=np.abs(v[:,0]); neck=sh['z1']-(.085 if sh.get('low') else .055)*np.exp(-(v[:,0]/.085)**2)*(v[:,1]<.02); ok=(v[:,2]>sh['z0'])&((v[:,2]<neck)|(ar>.13))&(ar<sh['x1'])&~((ar>.2)&(v[:,2]<1.25))
    f=[t for t in B['f'] if all(ok[list(t)])]; use=np.unique(np.concatenate([list(t) for t in f])); n=B['nr'].copy(); E={}
    for t in f:
        for a,b in zip(t,t[1:]+t[:1]): E.setdefault(a,set()).add(b); E.setdefault(b,set()).add(a)
    p=v+n*sh['lift']
    for _ in range(sh.get('smooth',4)):
        q=p.copy()
        for i in use: q[i]=.5*p[i]+.5*p[list(E[i])].mean(0)
        p=q
    d=((p-v)*n).sum(1); p+=n*np.maximum(0,sh['lift']*.7-d)[:,None]
    cnt={}; 
    for t in f:
        for a,b in zip(t,t[1:]+t[:1]): k=(min(a,b),max(a,b)); cnt[k]=cnt.get(k,0)+1
    rim={i for k,c in cnt.items() if c==1 for i in k}; ff=f; edge=[any(i in rim for i in t) for t in f]
    W=[B['w'][i] for i in range(len(v))]; body=[t for t,e in zip(f,edge) if not e]; hem=[t for t,e in zip(f,edge) if e]
    C.p.append(Part(p,body,boxuv(p,body,3.6),sh['mat'],hexc(sh['col']),W)); C.p.append(Part(p+n*.002,hem,boxuv(p,hem,9),sh.get('hem','zari'),hexc(sh.get('hemcol',sh['col'])),W))
    C.p[-1].sh=C.p[-2].sh=1
def blouse(C,o,B,col,fab): shell(C,o,B,B['sh'])
# ---------- assemble
PREV={}
def material(n,hero):
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; L=nt.links.new; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'); vc=nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name='Col'
    def img(p,nc=False): t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(p); t.image.colorspace_settings.name='Non-Color' if nc else 'sRGB'; return t
    def mul(a,c): x=nt.nodes.new('ShaderNodeVectorMath'); x.operation='MULTIPLY'; L(a,x.inputs[0]); L(c,x.inputs[1]); return x.outputs[0]
    def norm(p,s=1): t=img(p,True); q=nt.nodes.new('ShaderNodeNormalMap'); q.inputs[0].default_value=s; L(t.outputs[0],q.inputs[1]); L(q.outputs[0],b.inputs['Normal'])
    R=b.inputs['Roughness']; M=b.inputs['Metallic']; bc=b.inputs['Base Color']
    if n in('silk','cotton','zari','gold_carved','leather','strands'):
        s='cotton' if n=='leather' else n; t=img(f'{TEX}/{s}.png',True); sp=nt.nodes.new('ShaderNodeSeparateColor'); L(t.outputs[0],sp.inputs[0]); k=nt.nodes.new('ShaderNodeVectorMath'); k.operation='SCALE'; L(vc.outputs[0],k.inputs[0]); L(sp.outputs[0],k.inputs[3]); mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; L(sp.outputs[1],mx.inputs[0]); L(k.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=(.83,.52,.13,1)
        L(k.outputs[0] if n=='gold_carved' else mx.outputs[2],bc); L(sp.outputs[1],M); R.default_value={'silk':.45,'zari':.4,'cotton':.85,'gold_carved':.28,'leather':.6,'strands':.5}[n]; norm(f'{TEX}/{s}_normal.png')
    elif n.endswith('_skin'): L(mul(img(f'{TEX}/{n}.jpg').outputs[0],vc.outputs[0]),bc); R.default_value=.45; b.inputs['Subsurface Weight'].default_value=.0; os.path.exists(f'{TEX}/skin_normal.jpg') and norm(f'{TEX}/skin_normal.jpg',.25 if any(q in n for q in('sita','kaik','woman')) else .5)
    elif n=='eye_real': L(img(f'{TEX}/eye_real.png').outputs[0],bc); R.default_value=.08
    elif n=='lash' or n.startswith(('hair_','brow_')): t=img(f'{TEX}/{n}.png'); L(mul(t.outputs[0],vc.outputs[0]),bc); L(t.outputs[1],b.inputs['Alpha']); R.default_value=.45
    else: L(vc.outputs[0],bc); r,mt={'gold':(.25,1),'armor':(.38,.85),'gem':(.05,.1),'pearl':(.15,0),'wood_bead':(.5,0),'hair':(.5,0)}.get(n,(.6,0)); R.default_value=r; M.default_value=mt
    return m
def to_object(name,C,R):
    obs=[]
    # small pieces of one material and bone are merged first
    grp={}
    for p in C.p:
        key=(p.mat,p.w if isinstance(p.w,str) else id(p)); q=grp.get(key)
        if q is None or isinstance(p.w,list): grp[key]=p; continue
        off=len(q.v); q.v=np.concatenate([q.v,p.v]); q.col=np.concatenate([q.col,p.col]); q.f+=[tuple(i+off for i in t) for t in p.f]; q.uv+=p.uv
    M={}
    for i,p in enumerate(grp.values()):
        me=bpy.data.meshes.new(f'{name}{i}'); me.from_pydata([tuple(x) for x in p.v],[],p.f); ul=me.uv_layers.new(name='UVMap'); ul.data.foreach_set('uv',V([q for u in p.uv for q in u],dtype=np.float32).ravel()); ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.c_[p.col,np.ones(len(p.v))].ravel()); me.update()
        M.setdefault(p.mat,None) or M.__setitem__(p.mat,material(p.mat,1)); me.materials.append(M[p.mat]); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); ob=bpy.data.objects.new(me.name,me); bpy.context.collection.objects.link(ob)
        if p.mat in('gold','gem','pearl','gold_carved','wood_bead','leather') : import bmesh; bm=bmesh.new(); bm.from_mesh(me); len(p.f)<0 or None; bm.free()
        if isinstance(p.w,str): K.weights(ob,p.w)
        else:
            gs={}
            for vi,w in enumerate(p.w):
                for g,q in w.items(): gs.setdefault(g,None) or gs.__setitem__(g,ob.vertex_groups.new(name=g)); gs[g].add([vi],q,'REPLACE')
        t=sum(len(x.vertices)-2 for x in me.polygons)
        if p.tris and t>p.tris: m=ob.modifiers.new('d','DECIMATE'); m.ratio=p.tris/t; bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); ob.select_set(False)
        obs.append(ob)
    bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in obs]; bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); ob=obs[0]; ob.name=name; ob.data.name=name
    import bmesh; bm=bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm,geom=[x for x in bm.verts if not x.link_faces],context='VERTS'); bm.to_mesh(ob.data); bm.free()
    K.AOK=.5; K.ao(ob); ob.data.color_attributes.active_color_name='Col'; ob.data.color_attributes.render_color_index=ob.data.color_attributes.find('Col'); ob.parent=R; m=ob.modifiers.new('a','ARMATURE'); m.object=R; return ob
def fix_lathe_uv(C):
    for p in C.p:
        if p.uv=='lathe':
            q=[t for t in p.f if len(t)==4]; n=len([t for t in p.f if len(t)!=4][0]); m=len(p.v)//n; r=V([np.linalg.norm(p.v[i*n]-p.v[max(0,i-1)*n]) for i in range(m)]).cumsum(); p.uv=lathe_uv(p.f,n,m,5,r/r[-1]*.5)
def export(ob,R,path):
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); R.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_animations=False,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_yup=True,export_texcoords=True,export_image_format='NONE')
