"""Original character generator for Ramayan - The Epic Journey.
Sculpts bodies with distance fields on the CC0 Quaternius humanoid skeleton.
Run: python3 chars.py [name ...]"""
import bpy, sys, math, os, numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from skimage.measure import marching_cubes
SRC='/tmp/look/ual/glTF/AnimationLibrary_Godot_Standard.gltf'
OUT='/home/claude/game/assets/characters'
os.makedirs(OUT,exist_ok=True)
H=np.array([0,-0.015,1.677])   # head centre
V=np.array
# ---------- distance fields
def ell(p,c,r):
    q=(p-V(c))/V(r); k=np.linalg.norm(q,axis=-1); k2=np.linalg.norm(q/V(r),axis=-1)+1e-9
    return k*(k-1)/k2
def cap(p,a,b,r0,r1=None):
    r1=r0 if r1 is None else r1; a=V(a,dtype=float);b=V(b,dtype=float); ab=b-a
    t=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-t[...,None]*ab,axis=-1)-(r0+(r1-r0)*t)
def su(a,b,k):
    h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def sub(a,b,k): return -su(-a,b,k)
def sdf_mesh(f,lo,hi,step):
    lo=V(lo,dtype=float);hi=V(hi,dtype=float); n=np.ceil((hi-lo)/step).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*step for i in range(3)],indexing='ij'),-1)
    v,fa,_,_=marching_cubes(f(g),0,spacing=(step,)*3); return v+lo,fa[:,::-1]
def grid_noise(p,s): return np.sin(p[...,0]*s)*np.sin(p[...,1]*s*1.1+1)*np.sin(p[...,2]*s*.9+2)
# ---------- parts
class Char:
    def __init__(s): s.parts=[]
    def add(s,v,f,mat,col,w=None,smooth=True,tris=None):
        v=np.asarray(v,dtype=float); col=np.asarray(col,dtype=float)
        if col.ndim==1: col=np.tile(col,(len(v),1))
        s.parts.append(dict(v=v,f=[tuple(int(i) for i in t) for t in f],mat=mat,col=col[:,:3],w=w,smooth=smooth,tris=tris))
def tube(path,r,n=8,closed=False,flat=None):
    P=V(path,dtype=float);m=len(P); R=np.full(m,r) if np.isscalar(r) else V(r); v=[];f=[]
    up=V([0,0,1.]);
    for i in range(m):
        t=(P[(i+1)%m]-P[i-1]) if closed else P[min(i+1,m-1)]-P[max(i-1,0)]
        t/=np.linalg.norm(t)+1e-9; a=np.cross(t,up); 
        if np.linalg.norm(a)<.05: a=np.cross(t,V([0,1.,0]))
        a/=np.linalg.norm(a); b=np.cross(a,t)
        for j in range(n):
            q=2*math.pi*j/n; v.append(P[i]+R[i]*(a*math.cos(q)+b*math.sin(q)*(flat or 1)))
    for i in range(m if closed else m-1):
        for j in range(n):
            k=(i+1)%m; f.append((i*n+j,i*n+(j+1)%n,k*n+(j+1)%n,k*n+j))
    if not closed: f+= [tuple(range(n))[::-1],tuple((m-1)*n+j for j in range(n))]
    return V(v),f
def ring(c,rx,ry,r,axis='z',n=24,k=6,tilt=0):
    a=np.linspace(0,2*math.pi,n,endpoint=False); z=np.zeros(n)
    P={'z':np.stack([rx*np.cos(a),ry*np.sin(a),tilt*np.sin(a)],1),'x':np.stack([z,rx*np.cos(a),ry*np.sin(a)],1)}[axis]
    return tube(P+V(c),r,k,True)
def lathe(c,prof,n=28,rib=0,ribn=12,sy=1.0,tiltback=0):
    v=[];f=[];m=len(prof)
    for r,z in prof:
        for j in range(n):
            q=2*math.pi*j/n; rr=r*(1+rib*math.cos(ribn*q)); v.append((c[0]+rr*math.cos(q),c[1]+rr*math.sin(q)*sy+z*tiltback,c[2]+z))
    for i in range(m-1):
        for j in range(n): f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    f+=[tuple(range(n))[::-1],tuple((m-1)*n+j for j in range(n))]
    return V(v),f
def ball(c,r,n=10,m=7):
    r=(r,)*3 if np.isscalar(r) else r; v=[];f=[]
    for i in range(m+1):
        t=math.pi*i/m
        for j in range(n):
            q=2*math.pi*j/n; v.append((c[0]+r[0]*math.sin(t)*math.cos(q),c[1]+r[1]*math.sin(t)*math.sin(q),c[2]-r[2]*math.cos(t)))
    for i in range(m):
        for j in range(n): f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    return V(v),f
# ---------- head
def head_f(o):
    fem=o.get('female',0); dem=o.get('demon',0); old=o.get('old',0); jw=.92 if fem else (1.18 if dem else 1)
    def f(P):
        p=P-H; ax=p.copy(); ax[...,0]=np.abs(ax[...,0])
        d=ell(p,(0,.018,.036),(.073,.090,.086)); d=su(d,ell(p,(0,-.027,-.016),(.0645*jw**.5,.063,.090)),.03)
        d=su(d,ell(p,(0,-.033,-.068),(.051*jw,.047,.037)),.025); d=su(d,cap(p,(0,-.072,-.093),(0,-.070,-.094),.0185*jw),.022)
        d=su(d,cap(ax,(.040,-.058,-.012),(.046,-.040,-.006),.021),.02)
        d=su(d,cap(ax,(.010,-.086,.026),(.044,-.070,.028),.0085+.004*dem),.012)
        d=sub(d,cap(ax,(.030,-.102,.007),(.034,-.100,.007),.0165),.014)
        nw=1+.5*dem-.12*fem
        d=su(d,cap(p,(0,-.081,.018),(0,-.0985,-.020),.0072,.0098*nw),.014); d=su(d,ell(p,(0,-.0995,-.0235),(.0112*nw,.0105,.0092)),.008)
        d=su(d,cap(ax,(.0105*nw,-.0925,-.0265),(.0118*nw,-.088,-.0255),.0066*nw),.006)
        d=su(d,ell(p,(0,-.072,-.054),(.030,.022,.024)),.012)
        lw=.019*(1+.35*dem)
        d=su(d,cap(ax,(0,-.0885,-.0505),(lw,-.0790,-.0520),.0052+.001*fem,.0018),.004)
        d=su(d,cap(ax,(0,-.0865,-.0605),(lw*.85,-.0790,-.0545),.0064+.001*fem,.0020),.004)
        d=sub(d,cap(ax,(0,-.0950,-.0556),(lw,-.0845,-.0522),.0012),.002)
        # eyelids
        e=ax-V([.0305,-.0735,.0065]); lid=np.linalg.norm(e,axis=-1)-.0162; d=su(d,lid,.005)
        op=np.sqrt((e[...,0]/.0142)**2+((e[...,2]+.0004-.12*e[...,0])/(.0068+.0008*fem-.001*old))**2)-1
        op=np.maximum(op*.0066,e[...,1]+.004); d=np.maximum(d,-op)
        # ears
        q=ax-V([.073,.012,-.004]); q=np.stack([q[...,0]-.25*q[...,1],q[...,1],q[...,2]+.2*q[...,1]],-1)
        ear=ell(q,(0,0,0),(.0085,.020,.031)); ear=np.maximum(ear,-ell(q,(.009,-.002,.003),(.007,.011,.018))); 
        if dem: ear=su(ear,cap(ax,(.074,.014,.015),(.100,.030,.055),.010,.002),.01)
        d=su(d,ear,.006)
        nr=.043 if fem else (.064 if dem else .053)
        d=su(d,cap(p,(0,.016,-.05),(0,.030,-.215),nr,nr*1.12),.03)
        return d
    return f
def march(f,x,z,y0=-.2):
    """project a point (x,z) of the face on to the skin, coming from the front"""
    y=y0
    for _ in range(80):
        d=float(f(V([[x+H[0],y+H[1],z+H[2]]]))[0]); 
        if d<.0004: break
        y+=max(d*.8,.0004)
    return y
def strip(f,pts,w,lift=.0008,th=.0016):
    P=[(x+H[0],march(f,x,z)+H[1]-lift,z+H[2]) for x,z in pts]; return tube(P,w,6)
def hexc(h): 
    c=V([int(h[i:i+2],16)/255 for i in (0,2,4)]); return c**2.2   # to linear
GOLD=V([.83,.52,.13])
def build(o):
    C=Char(); hf=head_f(o); skin=hexc(o['skin']); lip=hexc(o.get('lip','a8606a')); hair=hexc(o.get('hair','15100e')); fem=o.get('female',0)
    v,f=sdf_mesh(hf,H+V([-.125,-.13,-.175]),H+V([.125,.125,.135]),.0024 if o.get('hero') else .0035)
    p=v-H; ax=np.abs(p[:,0]); col=np.tile(skin,(len(v),1))
    zc=-.0556+9*p[:,0]**2; m=np.clip(1.12-np.sqrt((p[:,0]/.0215)**2+((p[:,2]-zc)/(.0098*np.sqrt(np.clip(1-(ax/.026)**2,.05,1))))**2),0,.16)/.16*(p[:,1]<-.070)*.8; col=col*(1-m[:,None])+lip*m[:,None]
    ey=np.sqrt((ax-.0305)**2+(p[:,2]-.0065)**2); m=np.clip((.0185-ey)/.006,0,1)*(p[:,1]<-.06)*.45; col*=(1-m[:,None])
    m=np.clip(1-np.sqrt((ax-.042)**2+(p[:,2]+.022)**2)/.022,0,1)*(p[:,1]<-.03)*.25; col=col*(1-m[:,None])+lip*m[:,None]
    C.add(v,f,'skin',col,'neck',tris=o.get('head_tris',9500))
    for s in(1,-1):
        c=H+V([s*.0305,-.0735,.0065]); v,f=ball(c,.0136,20,14); q=v-c; r=np.sqrt((q[:,0]*1.0)**2+(q[:,2])**2); fr=q[:,1]<0
        ec=np.tile(V([.80,.78,.74]) if not o.get('demon') else V([.9,.65,.2]),(len(v),1)); ec[fr&(r<.0072)]=hexc(o.get('iris','3a2012')); ec[fr&(r<.0036)]=.004
        # rebuild with pole to the front for a round iris
        v,f=ball((0,0,0),.0136,20,16); v=v[:,[0,2,1]]; f=[t[::-1] for t in f]; r=np.sqrt(v[:,0]**2+v[:,2]**2); fr=v[:,1]<0
        ec=np.tile(V([.72,.70,.66]) if not o.get('demon') else V([.9,.55,.12]),(len(v),1)); ec[fr&(r<.0078)]=hexc(o.get('iris','3a2012')); ec[fr&(r<.0036)]=.003
        C.add(v+c,f,'eye',ec,'DEF-head')
        bt=.0030 if not fem else .0022; bt*=1.5 if o.get('demon') else 1
        br=[(s*x,z) for x,z in ((.009,.0265),(.018,.0315),(.028,.0345),(.038,.0335),(.047,.0275))]
        if o.get('demon'): br=[(s*x,z) for x,z in ((.007,.0190),(.018,.0265),(.030,.0345),(.040,.0370),(.049,.0340))]
        v,f=strip(hf,br,V([.8,1.1,1,.8,.3])*bt,.0002); C.add(v,f,'hair',hair if not o.get('old') else hexc('d8d4cc'),'DEF-head')
        # lash line
        la=[]; 
        for t in np.linspace(-1,1,7):
            x=t*.0140; z=.0068*math.sqrt(max(0,1-t*t))+.12*x; la.append(c+V([s*x,-math.sqrt(max(1e-9,.0162**2-x*x-z*z))-.0002,z]))
        v,f=tube(la,V([.4,.8,1,1.1,1.1,1,.5])*.0012,5); C.add(v,f,'hair',V([.004,.003,.003]),'DEF-head')
    til=o.get('tilak')
    if til=='v':
        for s in(1,-1): v,f=strip(hf,[(s*.0035,.030),(s*.0052,.045),(s*.0062,.062)],.0013,.0002); C.add(v,f,'cloth',hexc('f2e2b0'),'DEF-head')
        v,f=strip(hf,[(0,.030),(0,.046),(0,.060)],.0014,.0002); C.add(v,f,'cloth',hexc('c8281e'),'DEF-head')
    elif til=='dot': v,f=strip(hf,[(0,.0385),(0,.0405)],.0034,-.0018); C.add(v,f,'cloth',hexc('b81420'),'DEF-head')
    elif til=='three':
        for z in(.040,.048,.056): v,f=strip(hf,[(x,z) for x in np.linspace(-.026,.026,7)],.0014,.0002); C.add(v,f,'cloth',hexc('e8e4da'),'DEF-head')
    # ---- hair
    st=o.get('hairstyle','long')
    def hairf(P):
        p=P-H; ax=np.abs(p[...,0]); d=ell(p,(0,.020,.038),(.080,.098,.093))
        line=(.080-.50*ax-10*np.clip(ax-.045,0,1)**1*.12 if fem else .068-.22*ax-1.3*np.clip(ax-.050,0,1))-p[...,2] # front hairline
        line=np.where(p[...,1]>-.018,-.045-p[...,2]-1.2*np.clip(p[...,1],0,1)*.8+.0*ax,line)
        d=np.maximum(d,line*.6)
        a=np.arctan2(p[...,0],p[...,1])
        if st in('long','female'):
            L=-.20 if st=='long' else -.36
            b=cap(p,(0,.068,.02),(0,.095,L),.058,.040); b=np.maximum(b,-(ell(p,(0,0,-.10),(.064,.062,.12)))); d=su(d,b,.03)
        if st in('topknot','jata'): d=su(d,ell(p,(0,.045,.142),(.033,.033,.030)),.014)
        if st=='jata': d=su(d,cap(p,(0,.075,-.01),(0,.088,-.13),.052,.036),.03)
        if st=='bun': d=su(d,ell(p,(0,.118,.03),(.04,.032,.04)),.014)
        if st=='wild': d=su(d,cap(p,(0,.07,.03),(0,.11,-.16),.085,.06),.04)-.006*np.sin(a*9+p[...,2]*30)
        if fem: d=d+.006*np.exp(-(p[...,0]/.0035)**2)*(p[...,1]<.05)*(p[...,2]>.05)
        return d+.0016*np.sin(a*26+p[...,2]*34)+(.0012*np.sin(a*47+p[...,2]*20))
    if st!='bald':
        v,f=sdf_mesh(hairf,H+V([-.14,-.12,-.42 if st=='female' else -.27]),H+V([.14,.22,.21]),.0055)
        n=.75+.35*np.sin(np.arctan2(v[:,0]-H[0],v[:,1]-H[1])*26+(v[:,2]-H[2])*34); C.add(v,f,'hair',hair*n[:,None]+.004,'hair',tris=2600 if o.get('hero') else 1700)
        if st in('topknot','jata'): v,f=ring(H+V([0,.045,.118]),.027,.027,.0055); C.add(v,f,'cloth',hexc('c4711c') if st=='jata' else GOLD,'DEF-head')
    bd=o.get('beard')
    if bd or o.get('moustache'):
        mc=hexc(o.get('beardcol','15100e'))
        for s in(1,-1):
            mp=((.002,-.0425),(.012,-.0435),(.024,-.050),(.034,-.050)) if not o.get('demon') else ((.002,-.0425),(.014,-.043),(.030,-.052),(.046,-.040),(.054,-.026))
            v,f=strip(hf,[(s*x,z) for x,z in mp],V([.8,1.2,1.0,.4,.2][:len(mp)])*.0042,.001); C.add(v,f,'hair',mc,'DEF-head')
    if bd:
        def bf(P):
            p=P-H; d=hf(P)-.006; d=np.maximum(d,p[...,1]+.0-.012); d=np.maximum(d,(p[...,2]+.030+.9*np.clip(-p[...,1]-.055,0,1))); d=np.maximum(d,-(ell(p,(0,-.1,-.0555),(.021,.03,.0095))))
            d=np.maximum(d,-(p[...,2]+.125)); return su(d,cap(p,(0,-.066,-.10),(0,-.070,-.10-bd),.032,.012),.015)+.0014*np.sin(p[...,0]*260+p[...,2]*40)
        v,f=sdf_mesh(bf,H+V([-.10,-.13,-.13-bd]),H+V([.10,.03,0]),.005); C.add(v,f,'hair',mc,'DEF-head',tris=1300)
    if o.get('crown'):
        k=o['crown']; c=H+V([0,.014,.058]); 
        if k=='royal':
            v,f=lathe(c,[(.080,-.006),(.088,-.002),(.089,.010),(.083,.014),(.080,.036),(.085,.041),(.080,.047),(.072,.066),(.075,.071),(.069,.077),(.058,.096),(.060,.101),(.054,.106),(.040,.124),(.041,.128),(.035,.133),(.020,.146),(.022,.151),(.010,.160),(.012,.166),(.001,.178)],44,.028,22,1.13,.10); C.add(v,f,'gold',GOLD,'DEF-head')
            for a in np.linspace(-.9,.9,7):
                h=.050+.044*math.cos(a*1.6); x=.093*math.sin(a);y=-.093*1.1*math.cos(a); q=[c+V([x,y,.004]),c+V([x*1.05,y*1.06,h*.5]),c+V([x*1.0,y*1.0,h])]
                v,f=tube(q,[.011,.016,.002],8,flat=.35); C.add(v,f,'gold',GOLD*1.1,'DEF-head')
                v,f=ball(q[1]+V([0,-.006,0]),.0055 if a else .008,8,6); C.add(v,f,'gem',hexc('b01020') if int(round(a*10/3))%2==0 else hexc('0b7a4a'),'DEF-head')
        if k=='band':
            v,f=lathe(c+V([0,0,-.004]),[(.082,-.004),(.087,.000),(.088,.012),(.084,.016)],32,0,1,1.14); C.add(v,f,'gold',GOLD,'DEF-head'); v,f=ball(c+V([0,-.103,.012]),(.010,.006,.014),8,6); C.add(v,f,'gem',hexc('b01020'),'DEF-head')
        if k=='turban':
            for i,(r,z) in enumerate(((.080,.000),(.088,.016),(.086,.034),(.074,.052),(.052,.066))):
                v,f=ring(c+V([0,.004,z]),r,r*1.13,.017,tilt=.010*(-1)**i,n=26,k=8); C.add(v,f,'cloth',hexc(o['turban'])*(1-.1*(i%2)),'DEF-head')
            v,f=ball(c+V([0,.006,.045]),(.07,.08,.04)); C.add(v,f,'cloth',hexc(o['turban']),'DEF-head')
    if o.get('horns'):
        for s in(1,-1):
            q=[H+V([s*x,y,z]) for x,y,z in((.050,-.020,.085),(.082,-.030,.118),(.105,-.045,.160),(.098,-.070,.205))]; v,f=tube(q,[.021,.018,.012,.002],9)
            C.add(v,f,'hair',hexc('8a7a5c')*np.linspace(.5,1.2,len(v))[:,None],'DEF-head'); q=[H+V([s*x,y,z]) for x,y,z in((.016,-.086,-.060),(.018,-.098,-.050),(.018,-.101,-.034))]; v,f=tube(q,[.0045,.004,.0008],6); C.add(v,f,'eye',hexc('efe6c8'),'DEF-head')
    if o.get('ear'):
        for s in(1,-1):
            v,f=ring(H+V([s*.079,.010,-.050]),.013,.015,.0032,'x',14,6); C.add(v,f,'gold',GOLD,'DEF-head'); v,f=ball(H+V([s*.079,.010,-.068]),.006,8,6); C.add(v,f,'gold',GOLD,'DEF-head')
    # ---- body from the mannequin, joints melted together
    me=MANN.data; V0=V([v.co[:] for v in me.vertices]); bpy.ops.object.select_all(action='DESELECT')
    b=MANN.copy(); b.data=me.copy(); bpy.context.collection.objects.link(b); b.modifiers.clear(); b.parent=None; b.matrix_world=Matrix()
    import bmesh; bm=bmesh.new(); bm.from_mesh(b.data); hv=set(o_ for o_ in HEADV); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.verts[i] for i in hv],context='VERTS'); 
    bw=o.get('build',1.0)
    def cp(a,b_,r0,r1): 
        v,f=tube(np.linspace(V(a),V(b_),6),np.linspace(r0,r1,6),12); vs=[bm.verts.new(x) for x in v]; [bm.faces.new([vs[i] for i in t]) for t in f]
        for e,r in((a,r0),(b_,r1)): v,f=ball(e,r*.99,12,8); add_ball(v,f)
    def add_ball(v,f):
        vs=[bm.verts.new(x) for x in v]
        for t in f:
            try: bm.faces.new([vs[i] for i in t])
            except ValueError: pass
    def eb(c,r): add_ball(*ball(c,r,14,10))
    cp((0,.012,1.40),(0,.008,1.56),.060,.046 if fem else .052)
    if fem:
        for s in(1,-1): eb((s*.068,-.070,1.335),(.058,.055,.058))
        eb((0,.01,.97),(.165,.115,.12)); eb((0,.0,1.15),(.115,.085,.12))
    else:
        for s in(1,-1):
            eb((s*.070,-.045,1.375),(.092,.050,.070)); eb((s*.095,.070,1.34),(.080,.050,.13)); cp((s*.035,.030,1.535),(s*.17,.055,1.465),.036,.050)
        eb((0,.005,1.33),(.150,.108,.165)); eb((0,-.002,1.14),(.130,.094,.16)); [eb((s*.032,-.080,z),(.036,.020,.032)) for s in(1,-1) for z in(1.13,1.19)]; eb((0,.0,.99),(.150,.105,.10))
    for s in(1,-1):
        for z,x,r in((.53,.092,.056),(.10,.092,.040)): eb((s*x,.012 if z>.3 else .035,z),(r,r,r*1.2))
        for x,r in((.47,.047),(.745,.030)): eb((s*x,.066,1.44),(r*1.25,r,r))
    bm.normal_update(); bm.to_mesh(b.data); bm.free(); bpy.context.view_layer.objects.active=b; b.select_set(True)
    m=b.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=.0075; m=b.modifiers.new('s','SMOOTH'); m.factor=.5; m.iterations=6
    dg=bpy.context.evaluated_depsgraph_get(); em=b.evaluated_get(dg).to_mesh(); bv=V([x.co[:] for x in em.vertices]); em.calc_loop_triangles(); bf_=[t.vertices[:] for t in em.loop_triangles]; b.evaluated_get(dg).to_mesh_clear(); bpy.data.objects.remove(b)
    def slim(v):
        t=np.clip((np.abs(v[:,0])-.13)/.10,0,1); k=1-.30*t; v=v.copy(); v[:,1]=.062+(v[:,1]-.062)*k; v[:,2]=1.44+(v[:,2]-1.44)*k; return v
    if fem: q=bv[:,2]>1.30; bv[q]=slim(bv)[q]
    lo,hi=(o.get('hem',.22)+.07,.99) if o.get('wear','dhoti')=='dhoti' else (.13,1.0)
    ar=np.abs(bv[:,0]); hid=(bv[:,2]>lo)&(bv[:,2]<hi)&(ar<.30)
    if fem: hid|=(bv[:,2]>1.0)&(bv[:,2]<1.40)&(ar<.24)
    if fem: hid|=(bv[:,2]>1.30)&(ar>.10)&(ar<.26)
    if o.get('armor'): hid|=(bv[:,2]>1.38)&(bv[:,2]<1.455)&(ar<.12)&(bv[:,1]<.02); hid|=(bv[:,2]>1.15)&(bv[:,2]<1.40)&(ar<.15)
    bf_=[t for t in bf_ if not (hid[t[0]] and hid[t[1]] and hid[t[2]])]; us=np.unique(np.array(bf_)); mp_=np.full(len(bv),-1); mp_[us]=np.arange(len(us)); bv=bv[us]; bf_=[tuple(mp_[list(t)]) for t in bf_]
    c=np.tile(skin,(len(bv),1)); nip=0; C.add(bv,bf_,'skin',c,'transfer',tris=o.get('body_tris',6500))
    # ---- clothes
    cl=hexc(o.get('cloth','e8a312')); bo=hexc(o.get('border','b5301c')); style=o.get('wear','dhoti')
    def pleat(p,n,amp,cx): a=np.arctan2(p[...,0]-cx,-(p[...,1])); return amp*np.sin(a*n)
    if style=='dhoti':
        zl=o.get('hem',.22)
        def df(P):
            ax=P.copy(); ax[...,0]=np.abs(ax[...,0])
            leg=cap(ax,(.088,.006,.93),(.094,.022,zl),.124,.082); leg=leg+pleat(ax,11,.0050,.09)*np.clip((.98-P[...,2])*3,0,1)
            d=su(leg,ell(P,(0,.006,.985),(.178,.132,.12)),.05); 
            f_=cap(P,(0,-.105,.98),(0,-.110,.50),.032,.050); f_=np.maximum(f_,np.abs(P[...,1]+.11)-.026)+.006*np.sin(P[...,0]*230); d=su(d,f_,.022)
            d=np.maximum(d,P[...,2]-1.055); d=np.maximum(d,zl-.02-P[...,2]); return d
        v,f=sdf_mesh(df,(-.26,-.20,zl-.04),(.26,.19,1.075),.0085 if o.get('hero') else .010); z=v[:,2]; c=np.tile(cl,(len(v),1)); c*=(.86+.14*np.sin(np.arctan2(np.abs(v[:,0])-.09,-v[:,1])*11+3.14))[:,None]
        hemm=(z<zl+.035); c[hemm]=bo; fr=(np.abs(v[:,0])<.012)&(v[:,1]<-.1)&(z>.5); c[fr]=bo
        C.add(v,f,'cloth',c,'legs',tris=3600 if o.get('hero') else 2400)
    if style=='sari':
        def sf(P):
            t=np.clip((1.02-P[...,2])/1.0,0,1); rx=.158+.10*t; ry=.120+.095*t; q=np.sqrt((P[...,0]/rx)**2+((P[...,1]-.005)/ry)**2)-1; a=np.arctan2(P[...,0],-P[...,1])
            d=q*ry*.8+.007*np.sin(a*22)*t+.006*np.sin(P[...,0]*150)*(P[...,1]<0)*(np.abs(P[...,0])<.09)*t
            d=np.maximum(d,P[...,2]-1.075); return np.maximum(d,.035-P[...,2])
        v,f=sdf_mesh(sf,(-.31,-.27,.0),(.31,.27,1.095),.0105); z=v[:,2]; a=np.arctan2(v[:,0],-v[:,1]); c=cl*(.85+.15*np.sin(a*22+3.1))[:,None]; c[z<.10]=bo; c[(z>.115)&(z<.128)]=GOLD
        C.add(v,f,'cloth',c,'skirt',tris=4200)
        def blf(P):
            ax=P.copy(); ax[...,0]=np.abs(ax[...,0]); d=ell(P,(0,.012,1.33),(.146,.106,.135)); d=su(d,cap(P,(0,.0,1.03),(0,.004,1.22),.128,.112)*1.0+.030*np.clip(np.abs(P[...,1])/.12,0,1)-.005,.05); d=su(d,ell(ax,(.068,-.070,1.335),(.066,.062,.066)),.02); d=su(d,cap(ax,(.09,.045,1.452),(.30,.066,1.442),.080,.055),.03); d=np.maximum(d,1.04-P[...,2]); d=np.maximum(d,ax[...,0]-.30)
            return np.maximum(d,-ell(P,(0,-.05,1.53),(.085,.12,.105)))
        v,f=sdf_mesh(blf,(-.33,-.17,1.01),(.33,.17,1.55),.009); c=np.tile(bo,(len(v),1)); c[np.abs(v[:,0])>.283]=GOLD; c[v[:,2]<1.235]=cl; C.add(v,f,'cloth',c,'transfer',tris=2200)
    if style in('dhoti','sari'):
        v,f=ring((0,.004,1.045),.168 if not fem else .150,.128 if not fem else .118,.014,n=36,k=7); C.add(v,f,'cloth',hexc(o.get('sash','a3241c')),'transfer')
        if o.get('gold',0): v,f=ring((0,.002,1.022),.184 if not fem else .168,.142 if not fem else .13,.009,n=36,k=6); C.add(v,f,'gold',GOLD,'DEF-hips'); v,f=ball((0,-.146 if not fem else -.13,1.022),(.022,.010,.022)); C.add(v,f,'gold',GOLD,'DEF-hips')
    BV=BVHTree.FromPolygons([tuple(x) for x in np.concatenate([p['v'] for p in C.parts if p['w'] in('transfer','legs','skirt')])],sum([[tuple(i+off for i in t) for t in p['f']] for p,off in zip([p for p in C.parts if p['w'] in('transfer','legs','skirt')],np.cumsum([0]+[len(p['v']) for p in C.parts if p['w'] in('transfer','legs','skirt')]))],[]))
    def snap(pts,lift):
        r=[]
        for q in pts: loc,n,_,_=BV.find_nearest(Vector(q)); r.append(V(loc[:])+V(n[:])*lift*(1 if (Vector(q)-loc).dot(n)>-1 else 1))
        return V(r)
    def ribbon(pts,w,lift,mat,cc,bord=None,k=7):
        P=V(pts,dtype=float); t=np.linspace(0,1,len(P)); T=np.linspace(0,1,34); P=np.stack([np.interp(T,t,P[:,i]) for i in range(3)],1)
        for _ in range(3): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
        P=snap(P,lift); 
        for _ in range(2): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
        v=[];c=[];f=[]
        for i in range(len(P)):
            loc,n,_,_=BV.find_nearest(Vector(P[i])); n=V((Vector(P[i])-loc).normalized()[:]) if (Vector(P[i])-loc).length>1e-4 else V(n[:]); tg=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; tg/=np.linalg.norm(tg); s_=np.cross(tg,n); s_/=np.linalg.norm(s_)+1e-9
            for j in range(k):
                u=j/(k-1)*2-1; q=P[i]+s_*u*w; l2,n2,_,_=BV.find_nearest(Vector(q)); q=V(l2[:])+V((n2)[:])*(lift+.004*math.sin(u*9)); v.append(q); c.append(bord if (abs(u)>.8 and bord is not None) else cc)
        for i in range(len(P)-1):
            for j in range(k-1): a=i*k+j; f.append((a,a+1,a+k+1,a+k))
        v=V(v); nv=len(v); inner=v.copy(); f2=[t for t in f]+[tuple(x for x in t[::-1]) for t in f]  # double sided
        C.add(np.concatenate([v,v-V([0,1,0])*0+(V([0,.004,1.25])-v)*.012]),[t for t in f]+[tuple(x+nv for x in t[::-1]) for t in f],mat,np.concatenate([V(c),V(c)]),'transfer')
    if o.get('sash2'):
        sc=hexc(o['sash2']); 
        if fem: ribbon([(.17,-.02,1.03),(.10,-.13,1.12),(.02,-.14,1.25),(-.0,-.14,1.36),(.10,-.07,1.46),(.12,.03,1.50),(.11,.12,1.42),(.10,.14,1.25),(.09,.14,1.02)][::1],.055,.010,'cloth',sc,GOLD)
        else: ribbon([(-.16,-.03,1.05),(-.09,-.12,1.14),(-.0,-.12,1.28),(.09,-.09,1.40),(.13,.0,1.49),(.13,.09,1.44),(.06,.13,1.30),(-.05,.12,1.16),(-.14,.07,1.05)],.045,.010,'cloth',sc,hexc(o.get('border','b5301c')))
    if o.get('thread'): ribbon([(-.13,-.06,1.10),(-.05,-.12,1.20),(.03,-.12,1.33),(.10,-.05,1.46),(.11,.06,1.47),(.04,.13,1.32),(-.07,.11,1.15),(-.14,.02,1.08)],.004,.006,'cloth',hexc('efe6cf'),k=3)
    def necklace(r,drop,th,mat,cc,beads=False):
        a=np.linspace(0,2*math.pi,30,endpoint=False); P=np.stack([r*np.sin(a),-.02-.09*np.cos(a),1.515-drop*(.5+.5*np.cos(a))],1); P=snap(P,.010)
        for _ in range(6): P=(np.roll(P,1,0)+2*P+np.roll(P,-1,0))/4
        P=np.array([q if (Vector(q)-BV.find_nearest(Vector(q))[0]).dot(BV.find_nearest(Vector(q))[1])>.004 else V(BV.find_nearest(Vector(q))[0][:])+V(BV.find_nearest(Vector(q))[1][:])*.006 for q in P])
        if beads:
            for q in P: v,f=ball(q,th,7,5); C.add(v,f,mat,cc,'transfer')
        else: v,f=tube(P,th,6,True); C.add(v,f,mat,cc,'transfer')
        return P
    if o.get('gold',0)>=1:
        P=necklace(.082,.085,.0055,'gold',GOLD); v,f=ball(P[0]+V([0,-.004,-.012]),(.014,.007,.017)); C.add(v,f,'gem',hexc('0b7a4a'),'transfer')
        for s in(1,-1):
            for x,r in((.70,.040),(.685,.042)): r*=.8 if fem else 1; v,f=ring((s*x,.067,1.44),r,r,.0045,'x',18,6); C.add(v,f,'gold',GOLD,'DEF-forearm.'+('L' if s>0 else 'R'))
            v,f=ring((s*.31,.067,1.44),.060 if not fem else .045,.060 if not fem else .045,.006,'x',20,6); C.add(v,f,'gold',GOLD,'DEF-upper_arm.'+('L' if s>0 else 'R')); v,f=ball((s*.31,.005,1.44),(.012,.008,.016)); C.add(v,f,'gem',hexc('b01020'),'DEF-upper_arm.'+('L' if s>0 else 'R'))
    if o.get('gold',0)>=2: necklace(.10,.20,.0048,'gold',GOLD); necklace(.09,.13,.0060,'eye',hexc('f1ead8'),True)
    if o.get('beads'): necklace(.09,.16,.0075,'hair',hexc('5a2a14'),True)
    if o.get('garland'):
        P=necklace(.11,.28,.013,'cloth',hexc('f09a1a'),True)
    if o.get('quiver'):
        a=V([.10,.150,1.12]);b=V([-.13,.165,1.52]); v,f=tube(np.linspace(a,b,7),[.034,.040,.042,.044,.046,.050,.050],14); c=np.tile(hexc('6a3a1c'),(len(v),1)); c[:14]=GOLD; c[-28:]=GOLD; C.add(v,f,'cloth',c,'DEF-spine.003')
        d=(b-a)/np.linalg.norm(b-a)
        for i,(x,y) in enumerate(((-.02,0),(.02,.01),(0,-.02),(.008,.024),(-.022,.02))):
            q=b+V([x*.8,y,x*.5]); v,f=tube([q-d*.05,q+d*(.12+.012*i)],.0035,5); C.add(v,f,'cloth',hexc('caa468'),'DEF-spine.003')
            e=q+d*(.10+.012*i)
            for n in((1,0),(0,1)): 
                w=V([n[0]*.014,n[1]*.014,0]); vv=V([e-w-d*.03,e+w-d*.03,e+w+d*.03,e-w+d*.03]); C.add(np.concatenate([vv,vv]),[(0,1,2,3),(7,6,5,4)],'cloth',hexc('d8432a'),'DEF-spine.003',False)
        ribbon([(-.13,.08,1.45),(-.10,-.06,1.44),(0,-.12,1.30),(.10,-.10,1.16),(.15,.02,1.10)],.014,.013,'cloth',hexc('5a3018'),k=3)
    if o.get('armor'):
        def af(P): 
            ax=P.copy(); ax[...,0]=np.abs(ax[...,0]); d=ell(P,(0,.01,1.32),(.185,.135,.20)); d=np.maximum(d,1.12-P[...,2]); d=np.maximum(d,P[...,2]-1.47); return np.maximum(d,-ell(ax,(.23,.05,1.44),(.10,.12,.10)))
        v,f=sdf_mesh(af,(-.22,-.17,1.09),(.22,.17,1.5),.010); c=hexc(o['armor'])*(.8+.35*(np.sin(v[:,2]*170)>0))[:,None]; C.add(v,f,'metal',c,'transfer',tris=1500)
        for s in(1,-1): v,f=ball((s*.215,.06,1.475),(.085,.085,.055),14,8); C.add(v,f,'metal',hexc(o['armor']),'DEF-upper_arm.'+('L' if s>0 else 'R'))
    if bw!=1: 
        for p in C.parts:
            v=p['v']; w=np.clip((1.62-v[:,2])/.1,0,1); 
            arm=np.clip((np.abs(v[:,0])-.18)/.08,0,1); tor=w*(1-arm)
            v[:,1]=v[:,1]*(1+(bw-1)*tor); v[:,0]=v[:,0]*(1+(bw-1)*.55*tor*np.clip((v[:,2]-.85)/.2,0,1)); g=bw-1 
            v[:,2]=np.where(arm>0,1.44+(v[:,2]-1.44)*(1+g*arm*.9),v[:,2]); v[:,1]=np.where(arm>0,.067+(v[:,1]-.067)*(1+g*arm*.6),v[:,1])
            lg=(v[:,2]<.85); v[lg,0]=np.sign(v[lg,0])*(.09+(np.abs(v[lg,0])-.09)*(1+g*.8))
    return C
# ---------- assemble
def bone_ok(n): return n in RIG.data.bones
def to_object(name,C):
    objs=[]
    for i,p in enumerate(C.parts):
        me=bpy.data.meshes.new(f'{name}_{i}'); me.from_pydata([tuple(x) for x in p['v']],[],p['f']); me.update()
        if len(p['f'])>8 and not (p['mat']=='cloth' and p['w']=='transfer' and len(p['v'])==476):
            import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
        ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.concatenate([p['col'],np.ones((len(p['v']),1))],1).ravel())
        me.polygons.foreach_set('use_smooth',[p['smooth']]*len(me.polygons)); me.materials.append(MATS[p['mat']])
        ob=bpy.data.objects.new(me.name,me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob
        if p['tris'] and len(me.polygons)>0:
            t=sum(len(q.vertices)-2 for q in me.polygons)
            if t>p['tris']:
                m=ob.modifiers.new('d','DECIMATE'); m.ratio=p['tris']/t; 
                bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
        weights(ob,p['w']); objs.append(ob)
    bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); ob=objs[0]; ob.name=name; ob.data.name=name
    me=ob.data; ao(ob)
    ob.parent=RIG; m=ob.modifiers.new('a','ARMATURE'); m.object=RIG
    return ob
def weights(ob,w):
    vs=V([v.co[:] for v in ob.data.vertices]); n=len(vs)
    if w and w.startswith('DEF'): g=ob.vertex_groups.new(name=w); g.add(list(range(n)),1,'REPLACE'); return
    W=np.zeros((n,len(BN))); bi={b:i for i,b in enumerate(BN)}
    if w in('neck','hair'):
        z=vs[:,2]
        if w=='neck': t=np.clip((z-1.545)/.05,0,1); u=np.clip((z-1.475)/.05,0,1); W[:,bi['DEF-head']]=t; W[:,bi['DEF-neck']]=(1-t)*u; W[:,bi['DEF-spine.003']]=(1-t)*(1-u)
        else: t=np.clip((z-1.42)/.14,0,1); W[:,bi['DEF-head']]=t; W[:,bi['DEF-spine.003']]=1-t
    else:
        for i,q in enumerate(vs):
            loc,nr,fi,_=MB.find_nearest(Vector(q)); 
            for vi in MT[fi]: 
                d=1/(np.linalg.norm(MV[vi]-q)+1e-4); W[i]+=MW[vi]*d
        W/=W.sum(1,keepdims=True)+1e-9
        z=vs[:,2]; x=vs[:,0]
        if w in('legs','skirt'):
            W[:]=0; s=np.clip(x/(.05 if w=='legs' else .16),-1,1)*.5+.5; hip=np.clip((z-.84)/.14,0,1); 
            if w=='legs': mid=np.clip((-vs[:,1]-.10)/.03,0,1)*np.clip(1-np.abs(x)/.06,0,1)*.35
            else: mid=0.25+0*z
            kn=np.clip((z-.46)/.14,0,1); an=.0*z
            hipw=hip+(1-hip)*mid; W[:,bi['DEF-hips']]=hipw; r=1-hipw
            sh=1-kn
            if w=='skirt': sh=sh*.75
            for sd,ss in(('L',s),('R',1-s)): W[:,bi['DEF-thigh.'+sd]]+=r*ss*(1-sh); W[:,bi['DEF-shin.'+sd]]+=r*ss*sh
            top=np.clip((z-1.02)/.06,0,1); W*=(1-top*.6)[:,None]; W[:,bi['DEF-spine.001']]+=top*.6
        else:
            ed=V([e.vertices[:] for e in ob.data.edges])
            for _ in range(5 if n>400 else 0):
                A=W.copy(); cnt=np.ones(n); np.add.at(A,ed[:,0],W[ed[:,1]]); np.add.at(A,ed[:,1],W[ed[:,0]]); np.add.at(cnt,ed[:,0],1); np.add.at(cnt,ed[:,1],1); W=A/cnt[:,None]
            if n<400: # small ornaments move as one soft piece
                pass
    # max four bones
    o4=np.argsort(-W,1)[:,4:]; np.put_along_axis(W,o4,0,1); W[W<.02]=0; W/=W.sum(1,keepdims=True)
    for j,b in enumerate(BN):
        idx=np.nonzero(W[:,j])[0]
        if len(idx):
            g=ob.vertex_groups.new(name=b)
            for i in idx: g.add([int(i)],float(W[i,j]),'REPLACE')
AOK=.75
def ao(ob):
    me=ob.data; vs=[v.co.copy() for v in me.vertices]; ns=[v.normal.copy() for v in me.vertices]; T=BVHTree.FromPolygons(vs,[p.vertices[:] for p in me.polygons]); rng=np.random.default_rng(1); D=rng.normal(size=(28,3)); D/=np.linalg.norm(D,axis=1)[:,None]; D=[Vector(d) for d in D]
    a=np.ones(len(vs))
    for i,(v,n) in enumerate(zip(vs,ns)):
        h=0;t=0;o=v+n*.004
        for d in D:
            k=d.dot(n)
            if k<0: d=-d;k=-k
            t+=k; r=T.ray_cast(o,d,.16)
            if r[0] is not None: h+=k*(1-r[3]/.16)
        a[i]=1-AOK*h/(t+1e-6)
    ca=me.color_attributes['Col']; b=np.zeros(len(vs)*4); ca.data.foreach_get('color',b); b=b.reshape(-1,4); b[:,:3]*=a[:,None]; b[:,3]=1; ca.data.foreach_set('color',b.ravel())
MATDEF=dict(skin=(.5,0),cloth=(.82,0),gold=(.28,.95),gem=(.12,.1),hair=(.5,0),eye=(.18,0),metal=(.42,.8))
def init():
    global RIG,MANN,MATS,BN,MB,MT,MV,MW,HEADV
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC); bpy.data.objects.remove(bpy.data.objects['Icosphere'])
    RIG=bpy.data.objects['Rig']; MANN=bpy.data.objects['Mannequin']; RIG.animation_data_clear()
    for b in RIG.pose.bones: b.matrix_basis=Matrix()
    MATS={}
    for k,(r,m) in MATDEF.items():
        x=bpy.data.materials.new(k); x.use_nodes=True; nt=x.node_tree; bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); bs.inputs['Roughness'].default_value=r; bs.inputs['Metallic'].default_value=m
        a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'; nt.links.new(a.outputs[0],bs.inputs['Base Color']); MATS[k]=x
    BN=[b.name for b in RIG.data.bones]; me=MANN.data; gi={g.index:g.name for g in MANN.vertex_groups}; MV=V([v.co[:] for v in me.vertices]); MW=np.zeros((len(MV),len(BN))); bi={b:i for i,b in enumerate(BN)}
    for v in me.vertices:
        for g in v.groups:
            if gi[g.group] in bi: MW[v.index,bi[gi[g.group]]]=g.weight
    MT=[p.vertices[:] for p in me.polygons]; MB=BVHTree.FromPolygons([tuple(x) for x in MV],MT); hi=[bi['DEF-head'],bi['DEF-neck']]
    HEADV=[i for i in range(len(MV)) if MW[i,hi].sum()>.5 and MV[i,2]>1.50]
def export(ob,path):
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); RIG.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_animations=False,export_format='GLB',export_vertex_color='MATERIAL',export_yup=True,export_texcoords=False)
from cast import CAST
if __name__=='__main__':
    names=[a for a in sys.argv[1:] if a in CAST] or list(CAST)
    for n in names:
        init(); C=build(CAST[n]); ob=to_object(n,C); t=sum(len(p.vertices)-2 for p in ob.data.polygons); bpy.data.objects.remove(MANN)
        export(ob,f'{OUT}/{n}.glb'); print('CHAR',n,t,'tris',os.path.getsize(f'{OUT}/{n}.glb')//1024,'KB',flush=True)
