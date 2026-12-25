"""Animals: the golden deer, the donkeys of the chariot and Jatayu, with their own skeletons and clips.
Run: python3 beasts.py deer|donkey|jatayu [preview]"""
import sys,math,numpy as np,cv2,os; sys.path[:0]=['/home/claude/mh','/home/claude/art']
import bpy,rend,chars as K,real
from chars import tube,ball,hexc,sdf_mesh,cap,ell,su,lathe,GOLD
from mathutils import Matrix,Vector
def tube(path,r,n=8,closed=False,flat=None):
    """a pipe whose rings never twist"""
    P=np.array(path,dtype=float); m=len(P); R=np.full(m,r) if np.isscalar(r) else np.array(r); T=np.array([(P[(i+1)%m]-P[i-1]) if closed else P[min(i+1,m-1)]-P[max(i-1,0)] for i in range(m)]); T/=np.linalg.norm(T,axis=1)[:,None]+1e-9
    a=np.cross(T[0],(0,0,1.)); a=np.cross(T[0],(0,1.,0)) if np.linalg.norm(a)<.3 else a; a/=np.linalg.norm(a); v=[];f=[]
    for i in range(m):
        a=a-T[i]*(a@T[i]); a/=np.linalg.norm(a); b=np.cross(a,T[i])
        for j in range(n): q=2*math.pi*j/n; v.append(P[i]+R[i]*(a*math.cos(q)+b*math.sin(q)*(flat or 1)))
    for i in range(m if closed else m-1):
        for j in range(n): k=(i+1)%m; f.append((i*n+j,i*n+(j+1)%n,k*n+(j+1)%n,k*n+j))
    if not closed: f+=[tuple(range(n))[::-1],tuple((m-1)*n+j for j in range(n))]
    return np.array(v),f
V=np.array; TEX='/home/claude/game/assets/textures/characters'; OUT='/home/claude/game/assets/characters'
class Beast:
    def __init__(s,name,bones):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.name=name; s.p=[]
        a=bpy.data.armatures.new('Rig'); s.R=bpy.data.objects.new('Rig',a); bpy.context.collection.objects.link(s.R); bpy.context.view_layer.objects.active=s.R; bpy.ops.object.mode_set(mode='EDIT')
        for n,(h,t,par) in bones.items(): b=a.edit_bones.new(n); b.head=h; b.tail=t; b.parent=a.edit_bones[par] if par else None
        bpy.ops.object.mode_set(mode='OBJECT'); s.B=bones
    def add(s,vf,mat,col,w,k=6,uv=None,tris=None):
        v,f=vf; v=V(v,dtype=float); f=[tuple(int(i) for i in t) for t in f]; c=V(col,dtype=float); c=np.tile(c,(len(v),1)) if c.ndim==1 else c
        # the outside of every shape must face outwards, or the light is wrong in the game
        q=v-v.mean(0); vol=sum(np.dot(q[t[0]],np.cross(q[t[i]],q[t[i+1]])) for t in f for i in range(1,len(t)-1)); 
        if vol<-1e-7: f=[t[::-1] for t in f]; uv=[u[::-1] for u in uv] if uv else uv; print('turned',mat,len(f))
        me=bpy.data.meshes.new(s.name); me.from_pydata([tuple(x) for x in v],[],f); uv=uv or real.boxuv(v,f,k); ul=me.uv_layers.new(name='UVMap'); ul.data.foreach_set('uv',V([q for u in uv for q in u],dtype=np.float32).ravel()); ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.c_[c,np.ones(len(v))].ravel())
        me.materials.append(s.mat(mat)); me.polygons.foreach_set('use_smooth',[True]*len(f)); o=bpy.data.objects.new(s.name,me); bpy.context.collection.objects.link(o)
        if tris and len(f)>tris: m=o.modifiers.new('d','DECIMATE'); m.ratio=tris/len(f); bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); o.select_set(False)
        vs=V([x.co[:] for x in o.data.vertices]); W=w(vs) if callable(w) else {w:np.ones(len(vs))}
        for b,q in W.items():
            g=o.vertex_groups.new(name=b)
            for i in np.nonzero(q>.01)[0]: g.add([int(i)],float(q[i]),'REPLACE')
        s.p.append(o); return o
    def mat(s,n):
        if n in bpy.data.materials: return bpy.data.materials[n]
        if n in('plume','fur','fur_gold'): 
            m=real.material('cotton',1); m.name=n; n=n.replace('_gold',''); [setattr(t,'image',bpy.data.images.load(f'{TEX}/{n}{"_normal" if "normal" in t.image.name else ""}.png')) for t in m.node_tree.nodes if t.type=='TEX_IMAGE']; return m
        return real.material(n,1)
    def near(s,names,soft=.07):
        """weights from the distance to each bone"""
        def f(v):
            D=[]
            for n in names: h,t,_=s.B[n]; h,t=V(h,dtype=float),V(t,dtype=float); ab=t-h; k=np.clip(((v-h)@ab)/(ab@ab),0,1); D.append(np.linalg.norm(v-h-k[:,None]*ab,axis=1))
            D=V(D); w=np.exp(-((D-D.min(0))/soft)**2*3); w/=w.sum(0); return {n:w[i] for i,n in enumerate(names)}
        return f
    def join(s):
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in s.p]; bpy.context.view_layer.objects.active=s.p[0]; bpy.ops.object.join(); o=s.p[0]; o.name=s.name; o.data.name=s.name; K.AOK=.5; K.ao(o); o.data.color_attributes.active_color_name='Col'; o.data.color_attributes.render_color_index=o.data.color_attributes.find('Col'); o.parent=s.R; o.modifiers.new('a','ARMATURE').object=s.R; s.o=o; print('TRIS',s.name,sum(len(p.vertices)-2 for p in o.data.polygons))
    # ---- posing
    def reset(s):
        for b in s.R.pose.bones: b.matrix_basis=Matrix()
        s.up()
    def up(s): bpy.context.view_layer.update()
    def turn(s,n,axis,deg):
        b=s.R.pose.bones[n]; m=b.matrix.copy(); h=m.translation.copy(); b.matrix=Matrix.Translation(h)@Matrix.Rotation(math.radians(deg),4,Vector(axis))@Matrix.Translation(-h)@m; s.up()
    def shift(s,n,d): b=s.R.pose.bones[n]; b.matrix=Matrix.Translation(Vector(d))@b.matrix; s.up()
    def clip(s,name,n,fn,step=2,loop=True):
        R=s.R; R.animation_data_create(); a=bpy.data.actions.new(name); a.use_fake_user=True; R.animation_data.action=a
        if not a.slots: a.slots.new('OBJECT','Rig')
        R.animation_data.action_slot=a.slots[0]; last={}
        for f in list(range(0,n,step))+[n]:
            R.animation_data.action=None; s.reset(); fn((f/n)%1. if loop else f/n); vals={}
            for b in R.pose.bones:
                q=b.matrix_basis.to_quaternion(); 
                if b.name in last and last[b.name].dot(q)<0: q=-q
                last[b.name]=q; vals[b.name]=(b.matrix_basis.translation.copy(),q,b.matrix_basis.to_scale())
            R.animation_data.action=a; R.animation_data.action_slot=a.slots[0]
            for b in R.pose.bones: b.rotation_mode='QUATERNION'; b.location,b.rotation_quaternion,b.scale=vals[b.name]; b.keyframe_insert('scale',frame=f); b.keyframe_insert('location',frame=f); b.keyframe_insert('rotation_quaternion',frame=f)
    def save(s):
        s.R.animation_data.action=None; s.reset(); bpy.ops.object.select_all(action='DESELECT'); s.o.select_set(True); s.R.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/{s.name}.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_yup=True,export_image_format='NONE',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_optimize_animation_size=True)
    def show(s,shots,path,res=(560,520)):
        rend.setup(res); bpy.context.scene.cycles.samples=20; from PIL import Image; ims=[]
        for i,(c,f,t,d,y,p) in enumerate(shots):
            a=bpy.data.actions[c]; s.R.animation_data.action=a; s.R.animation_data.action_slot=a.slots[0]; bpy.context.scene.frame_set(f); rend.shot(f'/tmp/b{i}.png',t,d,y,p); ims.append(Image.open(f'/tmp/b{i}.png').convert('RGB'))
        o=Image.new('RGB',(res[0]*3,res[1]*((len(ims)+2)//3))); [o.paste(x,(res[0]*(i%3),res[1]*(i//3))) for i,x in enumerate(ims)]; o.save(path)
# ---------- pictures
def textures():
    import fabric as F
    N=512; y,x=np.mgrid[0:N,0:N].astype(np.float32); lum=np.zeros((N,N),np.float32); h=np.zeros((N,N),np.float32); rng=np.random.default_rng(3)
    # overlapping feathers, tips downwards
    nx,ny=6,8; order=[(j,i) for j in range(ny+3,-3,-1) for i in range(-1,nx+1)]; order=[(j,i) for j in range(-3,ny+2) for i in range(-1,nx+1)][::-1]
    w=N/nx; hh=N/ny
    for j,i in order:
        cx=(i+.5+(.5 if j%2 else 0))*w; ty=(j+1)*hh; rr=np.random.default_rng((j%ny)*31+(i%nx)); t=(ty+hh*1.1-y)/(hh*2.5); u=(x-cx)/(w*.62); shape=np.sqrt(np.clip(1-np.clip(1-t/.45,0,1)**2,0,1))*(t<1); m=(np.abs(u)<shape)&(t>0)&(t<1); e=1-np.abs(u)/np.maximum(shape,.01); barb=.5+.5*np.sin((np.abs(u)*10+t*46)); L=.62+.20*t+.10*barb-.30*np.exp(-(t/.10))*.5+rr.uniform(-.06,.06); L=np.where(np.abs(u)<.05,L+.22,L); L=L-.28*(e<.12); H=e.clip(0,1)**.6*1.2+(1-t)*1.4+barb*.12+(np.abs(u)<.05)*.5; lum[m]=L[m]; h[m]=H[m]
    F.save('plume',lum,lum*0,h*4,.7)
    n=F.noise(N,7,2.6,60,1.2); n2=F.noise(N,9,6,120,.9); F.save('fur',np.clip(.86+.035*n+.025*n2,0,1),n*0,n*.35+n2*.2,1.0)
# ---------- four legs
def beast4(name,o):
    H=o.get('h',1.); hd=V(o.get('head',(0,-.68,1.40))); ns=hd+V(o.get('muzzle',(0,-.23,-.10))); nb=V((0,-.40,1.0)); L={}
    for s,S in((1,'L'),(-1,'R')):
        L['F'+S]=[(s*.095,-.33,.90),(s*.10,-.27,.64),(s*.085,-.32,.36),(s*.085,-.315,.11),(s*.085,-.36,.0)]; L['H'+S]=[(s*.09,.40,.94),(s*.115,.29,.65),(s*.095,.53,.42),(s*.09,.49,.11),(s*.09,.445,.0)]
    B={'body':((0,.42,.92),(0,-.05,.92),None),'chest':((0,-.05,.92),nb,'body'),'neck':(nb,hd,'chest'),'head':(hd,ns,'neck'),'jaw':(hd+V((0,-.03,-.04)),ns+V((0,.02,-.03)),'head'),'tail':((0,.60,1.0),(0,.70,.84),'body')}
    for k,q in L.items():
        for i in range(4): B[f'{k}{i+1}']=(q[i],q[i+1],('chest' if k[0]=='F' else 'body') if i==0 else f'{k}{i}')
    A=Beast(name,B); g=o.get('girth',1.); lg=o.get('leg',1.)
    def f(P):
        Q=P.copy(); Q[...,0]=np.abs(Q[...,0])
        d=ell(P,(0,-.20,.90),(.155*g,.30,.215*g)); d=su(d,ell(P,(0,.14,.91),(.150*g,.36,.185*g)),.10); d=su(d,ell(Q,(.055,.42,.93),(.125*g,.21,.20*g)),.08); d=su(d,ell(Q,(.075,-.30,.86),(.085*g,.15,.21)),.06)
        d=su(d,cap(P,nb+V((0,.02,-.04)),hd+V((0,.035,-.02)),.125*g,.062*o.get('neckw',1.)),.07)
        for k,r in(('FL',(.070,.050,.032,.024,.022)),('HL',(.095,.072,.034,.025,.022))):
            q=L[k]
            for i in range(4): d=su(d,cap(Q,q[i],q[i+1],r[i]*lg,r[i+1]*lg),.035 if i<2 else .015)
            d=su(d,ell(Q,q[2],V((.034,.040,.045))*lg),.02); d=su(d,ell(Q,q[3],V((.027,.032,.035))*lg),.015)
            d=su(d,cap(Q,V(q[4])+V((0,.0,.035)),V(q[4])+V((0,-.012,.008)),.026*lg,.034*lg),.012)
        d=np.maximum(d,-P[...,2]); return d
    v,fa=sdf_mesh(f,(-.30,-.80,-.02),(.30,.72,1.50),.014); keep=['body','chest','neck','tail']+[f'{k}{i}' for k in L for i in(1,2,3,4)]
    base,belly=V(o['col']),V(o['belly']); 
    def paint(v):
        n=real.normals(v,fa); t=np.clip((.86-v[:,2])/.16,0,1)*np.clip(-n[:,2]*1.4+.3,0,1); c=base*(1-t[:,None])+belly*t[:,None]; k=np.clip((.45-v[:,2])/.3,0,1)[:,None]; c=c*(1-k*o.get('sock',.25)); c=np.where((v[:,2]<.045)[:,None],V(o['hoof']),c)
        return c
    A.add((v,fa),o['mat'],paint(v),A.near(keep,.055),k=5,tris=o.get('tris',9000))
    if o.get('spots'):
        r=np.random.default_rng(4); P=[]; n=real.normals(v,fa)
        for _ in range(9000):
            i=r.integers(len(v)); q=v[i]
            if q[2]>.80 and q[1]>-.42 and abs(q[0])>.03 and q[2]<1.10 and all(np.linalg.norm(q-p[0])>.060 for p in P): P.append((q,n[i],r.uniform(.013,.021)))
        for q,nn,rad in P:
            a=np.cross(nn,(0,1.,0)); a/=np.linalg.norm(a); b=np.cross(nn,a); vv,ff=ball((0,0,0),(rad,rad*1.15,.0045),7,3); vv=q+vv[:,:1]*a+vv[:,1:2]*b+(vv[:,2:]+.0015)*nn; A.add((vv,ff),'pearl',V(o['spots']),A.near(keep,.055))
    # head
    fw=(ns-hd)/np.linalg.norm(ns-hd); ln=np.linalg.norm(ns-hd); 
    def hf(P):
        Q=P.copy(); Q[...,0]=np.abs(Q[...,0]); d=ell(P,hd+V((0,-.02,.01)),(.066,.092,.078)); d=su(d,cap(P,hd+fw*.05,hd+fw*(ln*.90),.052,.027*o.get('nose',1.)),.05); d=su(d,ell(P,hd+fw*ln*.93,V((.029,.032,.027))*o.get('nose',1.)),.02); d=su(d,ell(Q,hd+V((.045,-.055,.022)),(.022,.034,.020)),.02)
        d=np.maximum(d,-(np.linalg.norm(Q-(hd+fw*(ln*1.0)+V((.016,-.012,.010))),axis=-1)-.008)); return d
    lo=np.minimum(hd,ns)-.13; hi=np.maximum(hd,ns)+.13; v,fa2=sdf_mesh(hf,lo,hi,.0065); fa=fa2; t=((v-hd)@fw)/ln; c=np.tile(base,(len(v),1)); m=np.clip((t-.72)/.2,0,1)[:,None]; c=c*(1-m)+V(o['muzzlecol'])*m; m=np.clip((-(v[:,2]-(hd[2]-.035-t*.075)))/.02,0,1)[:,None]*(t<.8)[:,None]; c=c*(1-m*.8)+belly*m*.8
    def hw(v): j=np.clip((-(v[:,2]-(hd[2]-.045-((v-hd)@fw)*.45)))/.012,0,1)*(((v-hd)@fw)>.03); b=np.clip((v[:,1]-hd[1]-.02)/.05,0,1)*np.clip((hd[2]-.0-v[:,2])/.05,0,1); return {'jaw':j*(1-b),'neck':b*.6,'head':1-j*(1-b)-b*.6}
    A.add((v,fa),o['mat'],c,hw,k=4,tris=2600)
    for s in(1,-1):
        A.add(ball(hd+V((s*.0535,-.060,.024)),(.0185,.0235,.021),14,10),'gem',V(o.get('eye',(.02,.012,.01))),'head'); A.add(ball(hd+V((s*.0695,-.070,.033)),.0042,6,5),'pearl',(1,1,1),'head')
        el=o.get('ear',.15); d=V((s*.62,.30,.72)) if not o.get('earup') else V((s*.25,.15,.95)); d/=np.linalg.norm(d); e0=hd+V((s*.050,.035,.045)); v=[];uv=[]; n=9;k=7; side=np.cross(d,V((0,-1.,0.2))); side/=np.linalg.norm(side); fr=np.cross(side,d); fr*=-np.sign(fr[1]) or 1
        for i in range(n):
            q=i/(n-1); wd=el*.27*math.sin(math.pi*min(1,.16+q*.84))**.7*(q<1)+.0008
            for j in range(k): u=j/(k-1)*2-1; v.append(e0+d*el*q+side*u*wd+fr*(-.35*wd*(1-u*u)))
        ff=[(i*k+j,i*k+j+1,(i+1)*k+j+1,(i+1)*k+j) for i in range(n-1) for j in range(k-1)]; c=np.tile(base,(len(v),1)); A.add((v,ff+[t[::-1] for t in ff]),o['mat'],c*V([1,.92,.88]),'head',k=6)
    if o.get('antlers'):
        for s in(1,-1):
            a0=hd+V((s*.030,.02,.065)); m=[a0,a0+V((s*.05,.07,.12)),a0+V((s*.15,.12,.26)),a0+V((s*.19,.06,.41)),a0+V((s*.15,-.03,.53))]; P=real.interp(m,16); A.add(tube(P,np.interp(np.linspace(0,1,16),[0,.5,1],[.0135,.010,.003]),8),o.get('horn','gold'),V(o['antlers']),'head',k=12)
            for i,d in((2,(.02,-.12,.10)),(7,(.03,-.10,.13)),(11,(.05,.08,.14))): q=P[i]; d=V((s*d[0],d[1],d[2])); A.add(tube([q,q+d*.5+V((0,-.01,-.012)),q+d],[.009,.007,.002],7),o.get('horn','gold'),V(o['antlers']),'head',k=12)
            for i in(1,): A.add(ball(P[0],(.02,.02,.012),10,6),o.get('horn','gold'),V(o['antlers']),'head')
    if o.get('mane'):
        P=real.interp([hd+V((0,-.02,.085)),hd+V((0,.07,.06)),nb+V((0,.10,.16)),(0,-.18,1.13)],26); r=np.random.default_rng(2); v=[];f=[]
        for i,p in enumerate(P):
            for j in range(5): a=r.uniform(-.7,.7); q=len(v); h=r.uniform(.06,.10); d=V((math.sin(a),.35,math.cos(a)))*h; x=V((0,.022,0)); v+=[p-x,p+x,p+d+x*.6,p+d-x*.6]; f+=[(q,q+1,q+2,q+3),(q+3,q+2,q+1,q)]
        A.add((v,f),'fur',V(o['mane']),A.near(['neck','head','chest'],.05),k=8)
    r=np.random.default_rng(5); v=[];f=[]; T0=V((0,.595,1.0)); T1=T0+V(o.get('taildir',(0,.09,-.17)))
    A.add(tube(real.interp([T0-V((0,.05,-.02)),T0+V((0,.02,.0)),(T0+T1)/2+V((0,.03,0)),T1],9),np.interp(np.linspace(0,1,9),[0,.4,1],o.get('tailr',(.030,.034,.006))),9),o['mat'],V(o.get('tailcol',o['belly'])),'tail',k=6)
    if o.get('garland'):
        a=np.linspace(0,2*math.pi,40,endpoint=False); P=np.stack([.135*np.sin(a),-.47-.085*np.cos(a),1.06+.06*np.cos(a)*1.0],1); 
        for i,p in enumerate(P): A.add(ball(p,.013,7,5),'gem' if i%4==0 else 'gold',hexc('b01020') if i%8==0 else (hexc('1450b0') if i%4==0 else GOLD),'neck')
    A.join(); X=(1,0,0)
    def idle(t):
        a=2*math.pi*t; A.turn('neck',X,3*math.sin(a)); A.turn('head',X,-2*math.sin(a+.5)); A.turn('head',(0,0,1),14*math.sin(a)); A.turn('tail',(0,0,1),16*math.sin(a*4)*max(0,math.sin(a)))
    def gait(t,A_,ph,lift,bob,pitch,neck):
        a=2*math.pi*t; A.shift('body',(0,0,bob*math.sin(a*1+.6))); A.turn('body',X,pitch*math.sin(a)); A.turn('chest',X,-pitch*.9*math.sin(a+.4)); A.turn('neck',X,neck+pitch*.8*math.sin(a+.9)); A.turn('head',X,-neck*.8); A.turn('tail',X,-30)
        for k,p in ph.items():
            b=a+2*math.pi*p; sw=math.sin(b); fl=max(0,math.cos(b)) # leg moves forward while cos>0
            if k[0]=='F': A.turn(k+'1',X,-A_*sw*.9); A.turn(k+'2',X,-A_*.25*sw+lift*.25*fl); A.turn(k+'3',X,lift*1.15*fl); A.turn(k+'4',X,lift*.5*fl-12*min(0,sw))
            else: A.turn(k+'1',X,-A_*sw); A.turn(k+'2',X,lift*.65*fl); A.turn(k+'3',X,-lift*1.0*fl-A_*.12*sw); A.turn(k+'4',X,lift*.7*fl)
    A.clip('Idle',96,idle,4); A.clip('Walk',30,lambda t:gait(t,20,{'FL':0,'HR':.02,'FR':.5,'HL':.52},34,.010,1.5,2)); A.clip('Run',14,lambda t:gait(t,44,{'FL':.0,'FR':.12,'HL':.50,'HR':.60},66,.055,8,10),1)
    A.save(); return A
SP=dict(
 golden_deer=dict(mat='fur_gold',col=(.74,.38,.055),belly=(.86,.62,.30),hoof=(.10,.22,.42),muzzlecol=(.16,.30,.52),spots=(.92,.95,1.0),antlers=(.75,.86,.95),horn='gem',eye=(.05,.10,.30),garland=0,sock=.05,taildir=(0,.10,-.12)),
 donkey=dict(mat='fur',col=(.20,.17,.16),belly=(.46,.42,.38),hoof=(.04,.035,.03),muzzlecol=(.50,.46,.42),girth=1.22,leg=1.25,neckw=1.35,nose=1.35,head=(0,-.72,1.30),muzzle=(0,-.27,-.17),ear=.26,earup=1,mane=(.05,.045,.045),eye=(.9,.12,.02),taildir=(0,.09,-.42),tailr=(.018,.014,.03),tailcol=(.10,.09,.09)))

# ---------- the king of the vultures. He stands 1.9 m tall; one wing is 3.4 m long.
def jatayu():
    sh=V((.20,-.10,1.22)); el=sh+V((.78,.10,.10)); wr=el+V((.92,-.10,.02)); tp=wr+V((1.45,.22,-.04)); nb=V((0,-.26,1.28)); nm=V((0,-.50,1.50)); hd=V((0,-.46,1.78)); bk=hd+V((0,-.30,-.05))
    B={'body':((0,.30,.92),(0,-.22,1.20),None),'neck1':(nb,nm,'body'),'neck2':(nm,hd,'neck1'),'head':(hd,bk,'neck2'),'jaw':(hd+V((0,-.05,-.035)),bk+V((0,.05,-.045)),'head'),'tail':((0,.42,.86),(0,1.0,.62),'body')}
    for s,S in((1,'L'),(-1,'R')):
        m=V((s,1,1)); B['w1'+S]=(sh*m,el*m,'body'); B['w2'+S]=(el*m,wr*m,'w1'+S); B['w3'+S]=(wr*m,tp*m,'w2'+S); B['fold'+S]=((s*.22,-.14,1.22),(s*.12,.80,.76),'body'); B['leg'+S]=((s*.15,.06,.86),(s*.16,-.02,.46),'body'); B['foot'+S]=((s*.16,-.02,.46),(s*.17,.04,.06),'leg'+S); B['toe'+S]=((s*.17,.04,.06),(s*.17,-.16,.03),'foot'+S)
    A=Beast('jatayu',B); DK=V((.20,.125,.075)); MD=V((.42,.27,.15)); LT=V((.78,.60,.40)); SK=V((.62,.36,.30)); r=np.random.default_rng(8)
    def f(P):
        Q=P.copy(); Q[...,0]=np.abs(Q[...,0]); d=cap(P,(0,.24,.95),(0,-.14,1.16),.21,.265); d=su(d,ell(P,(0,-.22,1.08),(.21,.17,.25)),.08); d=su(d,cap(P,(0,.30,.92),(0,.56,.80),.17,.07),.08); d=su(d,cap(P,nb+V((0,.08,-.05)),nb+V((0,-.05,.07)),.20,.15),.07); d=su(d,cap(Q,(.13,.08,.88),(.155,.0,.56),.135,.060),.05); d=su(d,ell(Q,sh+V((-.02,.02,-.03)),(.13,.18,.13)),.06); return d
    v,fa=sdf_mesh(f,(-.46,-.52,.40),(.46,.72,1.60),.019); n=real.normals(v,fa); t=np.clip((v[:,2]-.80)/.5,0,1)*np.clip(.5+n[:,1]*.6+n[:,2]*.3,0,1); c=LT*.62*(1-t[:,None])+DK*1.6*t[:,None]; c*=(1+r.normal(size=len(v))*.05)[:,None]
    uv=[[(math.atan2(v[i][0],-(v[i][1]-.1))*.55,v[i][2]*1.05+v[i][1]*-.55) for i in q] for q in fa]
    for u in uv:
        a=[x[0] for x in u]
        if max(a)-min(a)>1.2: u[:]=[(x+(1.1*math.pi if x<0 else 0),y) for x,y in u]
    A.add((v,fa),'plume',c,A.near(['body','legL','legR','tail','neck1'],.06),uv=uv,tris=7000)
    # bare neck with fine wrinkles, and a ruff of long feathers
    P=real.interp([nb+V((0,.05,-.02)),nb+V((0,-.06,.08)),nm,nm+V((0,-.0,.14)),hd+V((0,.03,-.02))],22); R_=np.interp(np.linspace(0,1,22),[0,.3,.7,1],[.105,.080,.064,.062]); vv,ff=tube(P,R_,20); w=np.repeat(1+.05*np.sin(np.arange(22)*2.4),20)[:,None]; c0=np.repeat(P,20,0); vv=c0+(vv-c0)*w; A.add((vv,ff),'fur',SK*np.repeat(.85+.2*np.sin(np.arange(22)*2.4+1),20)[:,None],A.near(['neck1','neck2','head'],.07),k=7)
    def feather(p,d,up_,L,W,col,cu=.10,tip=None,n=6):
        """one real feather: a bent blade with a shaft"""
        d=d/np.linalg.norm(d); s=np.cross(d,up_); s/=np.linalg.norm(s); u=np.cross(s,d); v=[];uvs=[];cc=[]
        for i in range(n):
            q=i/(n-1); w=W*(math.sin(math.pi*min(1,.10+q*.86))**.42)*(1-.92*max(0,(q-.86)/.14)**2); c=p+d*L*q-u*cu*L*q*q
            for x in(-1,0,1): v.append(c+s*x*w*(.8 if x<0 else 1)+u*(.10*w*(x==0))); uvs.append((x*.083+.0833,.02+q*.10)); k=col*(1-q)+(tip if tip is not None else col*.55)*q; cc.append(k*(1.25 if x==0 else 1.))
        f=[(i*3+j,i*3+j+1,i*3+j+4,i*3+j+3) for i in range(n-1) for j in(0,1)]; return v,f,uvs,cc
    def flock(items,w,mat='plume'):
        v=[];f=[];uv=[];c=[]
        for a in items: o=len(v); v+=a[0]; g=[tuple(k+o for k in t) for t in a[1]]; f+=g+[t[::-1] for t in g]; uv+=[[a[2][k] for k in t] for t in a[1]]+[[a[2][k] for k in t[::-1]] for t in a[1]]; c+=a[3]
        A.add((v,f),mat,V(c),w,uv=uv)
    Z=V((0,0,1.)); it=[]
    for ring,(k,L) in enumerate(((22,.20),(26,.26),(26,.30))):
        for i in range(k): a=i/k*2*math.pi+ring*.1; d=V((math.sin(a),-math.cos(a)*.75,-.55-.25*ring)); p=nb+V((.0,-.0,.05-.035*ring))+V((math.sin(a),-math.cos(a),0))*(.105+.035*ring)+V((0,math.cos(a)*-.0,.03*math.cos(a)*-1)); it.append(feather(p,d,Z,L*r.uniform(.85,1.1),.045,LT*r.uniform(.8,1.05),.35,LT*.75,5))
    flock(it,A.near(['neck1','body'],.12))
    # tail fan
    flock([feather(V((x*.05,.50,.83)),V((x*.34,1,-.38)),Z,.72*(1-.10*abs(x)),.075,DK*r.uniform(.85,1.1),.05,DK*.55) for x in np.linspace(-1,1,12)],'tail')
    # wings
    for s,S in((1,'L'),(-1,'R')):
        m=V((s,1,1)); J=[sh,el,wr,tp]
        W0=[tube(real.interp([J[i],J[i+1]],8),np.linspace(a,b,8),12) for i,a,b in((0,.105,.075),(1,.080,.055))]
        for i,(vv,ff) in enumerate(W0): vv=vv*m; A.add((vv,ff if s>0 else [t[::-1] for t in ff]),'plume',MD*.8,A.near(['w1'+S,'w2'+S,'body'],.05),k=1.0)
        vv,ff=tube(real.interp([wr,wr+(tp-wr)*.35],5),np.linspace(.055,.02,5),10); A.add((vv*m,ff if s>0 else [t[::-1] for t in ff]),'plume',MD*.8,'w3'+S,k=1.0)
        def row(n,a,b,b0,b1,L0,L1,Wd,col,tip,lift,spread0,spread1,cu=.10):
            q=[]
            for i in range(n):
                t=(i+.5)/n; p=(a*(1-t)+b*t)*m+V((0,0,lift)); an=math.radians(spread0*(1-t)+spread1*t); d=V((s*math.sin(an),math.cos(an),-.03)); q.append(feather(p,d,Z,(L0*(1-t)+L1*t)*r.uniform(.96,1.04),Wd,col*r.uniform(.85,1.12),cu,tip,7))
            return q
        ha=wr+(tp-wr)*.34
        flock(row(9,sh+V((.05,.05,0)),el,0,0,.62,.74,.082,DK,DK*.5,-.01,4,6),'w1'+S); flock(row(11,el,wr,0,0,.76,.84,.078,DK,DK*.5,-.01,6,16),'w2'+S)
        flock(row(10,wr,ha,0,0,.95,1.42,.070,DK*.9,DK*.35,-.01,22,82,.14),'w3'+S)
        for k,(L,lf,cl) in enumerate(((.42,.022,MD*.75),(.28,.045,MD),(.17,.062,LT*.8))):
            flock(row(11,sh+V((.02,.02,0)),el,0,0,L,L,.062,cl,cl*.7,lf,4,6,.22),'w1'+S); flock(row(13,el,wr,0,0,L,L,.058,cl,cl*.7,lf,6,14,.22),'w2'+S); flock(row(9,wr,ha,0,0,L,L*1.2,.052,cl,cl*.7,lf,20,76,.22),'w3'+S)
        def side(a,b): # a runs from shoulder to tail, b from the back down
            y=-.16+.62*a; z=1.27-.33*a-.40*b*(1-.35*a); x=.10+.20*math.sin(math.pi*min(1,.28+b*.62))*(1-.42*a)+.030; return V((s*x,y,z))
        q=[]
        for i in range(9): t=i/8; q.append(feather(side(.30+.06*t,.10+.42*t)+V((s*.012,0,0)),V((-s*.13,1,-.50-.10*t)),V((s*1.,.1,.2)),.98-.22*t,.062,DK*.9*r.uniform(.9,1.1),.04,DK*.35,7))
        for i in range(12): t=i/11; q.append(feather(side(.16+.12*t,.12+.80*t)+V((s*.016,0,0)),V((-s*.10,1,-.55-.05*t)),V((s*1.,.1,.2)),.64-.20*t,.062,DK*1.1*r.uniform(.9,1.1),.05,DK*.5,7))
        for k,(n_,L,cl,lf) in enumerate(((11,.40,MD*.75,.026),(11,.30,MD,.036),(10,.22,MD*1.25,.046),(9,.16,LT*.75,.054))):
            for i in range(n_): t=i/(n_-1); q.append(feather(side(.20-.065*k+.05*math.sin(t*3.1),.02+.93*t)+V((s*lf,0,0)),V((-s*.06,1,-.55)),V((s*1.,.1,.2)),L*r.uniform(.9,1.1),.056,cl*r.uniform(.85,1.12),.10,cl*.65,6))
        flock(q,'fold'+S)
        # feet
        leg=[V((s*.158,-.01,.60)),V((s*.16,-.02,.46)),V((s*.165,.015,.24)),V((s*.17,.04,.055))]; A.add(tube(real.interp(leg,9),np.linspace(.052,.036,9),10),'fur',(.50,.44,.34),A.near(['leg'+S,'foot'+S],.05),k=9)
        for an,L in((-24,.21),(2,.25),(28,.21),(180,.15)):
            a=math.radians(an); d=V((math.sin(a)*s,-math.cos(a),0)); q0=V((s*.17,.03,.045)); P=[q0,q0+d*L*.5+V((0,0,.018)),q0+d*L+V((0,0,-.008))]; A.add(tube(real.interp(P,7),np.linspace(.032,.022,7),8),'fur',(.50,.44,.34),'toe'+S,k=9); e=P[-1]; A.add(tube([e,e+d*.045+V((0,0,.012)),e+d*.085+V((0,0,-.030))],[.018,.013,.002],8),'gem',(.06,.05,.045),'toe'+S)
    # head
    def hf(P):
        Q=P.copy(); Q[...,0]=np.abs(Q[...,0]); d=ell(P,hd+V((0,-.02,.01)),(.078,.105,.080)); d=su(d,cap(P,hd+V((0,-.06,0)),hd+V((0,-.13,-.005)),.062,.050),.04); d=su(d,cap(Q,hd+V((.035,.0,.055)),hd+V((.045,-.095,.052)),.018,.014),.02); return np.maximum(d,-(np.linalg.norm(Q-(hd+V((.078,-.055,.022))),axis=-1)-.026))
    v,fa=sdf_mesh(hf,hd-V((.12,.22,.12)),hd+V((.12,.14,.13)),.0085); A.add((v,fa),'fur',SK*(1.05+.12*np.sin(v[:,1]*90+v[:,2]*70))[:,None],'head',k=8)
    bc=V((.62,.46,.20)); top=real.interp([hd+V((0,-.105,.020)),hd+V((0,-.18,.030)),hd+V((0,-.255,.016)),hd+V((0,-.292,-.030)),hd+V((0,-.290,-.088))],16); vv,ff=tube(top,np.interp(np.linspace(0,1,16),[0,.4,.75,1],[.052,.044,.028,.003]),14); vv[:,0]*=.72; A.add((vv,ff),'pearl',bc*np.linspace(1.1,.35,len(vv))[:,None],'head')
    low=real.interp([hd+V((0,-.095,-.030)),hd+V((0,-.18,-.036)),hd+V((0,-.245,-.048))],10); vv,ff=tube(low,np.linspace(.040,.010,10),12); vv[:,0]*=.75; A.add((vv,ff),'pearl',bc*.8,'jaw')
    for s in(1,-1):
        e=hd+V((s*.062,-.055,.022)); A.add(ball(e,.022,14,10),'pearl',(.95,.55,.08),'head'); A.add(ball(e+V((s*.0135,-.006,.002)),(.0105,.0125,.0125),12,8),'gem',(.01,.01,.01),'head')
        for i in range(8): a=r.uniform(-.5,.9)
    flock([feather(hd+V((r.uniform(-.05,.05),r.uniform(-.0,.09),.06+r.uniform(-.02,.02))),V((r.uniform(-.4,.4),1,.35)),Z,.10,.012,LT,.4,LT*.8,4) for _ in range(26)],'head')
    # the necklace of a king
    a=np.linspace(0,2*math.pi,44,endpoint=False); P=np.stack([.150*np.sin(a),-.33-.150*np.cos(a),1.375-.075*np.cos(a)],1)
    A.add(tube(P,.011,8,True),'gold',GOLD,'neck1')
    for i in range(-7,8): A.add(ball(P[i]+V((0,-.008,-.024)),(.012,.010,.018),9,6),'gem' if i%2==0 else 'gold',hexc('b01020') if i%4==0 else (hexc('1450b0') if i%2==0 else GOLD),'neck1')
    A.join(); X=(1,0,0); Y=(0,1,0); Zt=(0,0,1)
    def wing(S,up1,up2,up3,fw=0,tw=0):
        k=1 if S=='L' else -1; A.turn('w1'+S,Y,-k*up1); A.turn('w2'+S,Y,-k*up2); A.turn('w3'+S,Y,-k*up3)
        if fw: A.turn('w1'+S,Zt,k*fw)
        if tw: A.turn('w3'+S,Zt,k*tw)
    def hide(n): b=A.R.pose.bones[n]; b.matrix_basis=b.matrix_basis@Matrix.Scale(.001,4); A.up()
    def fold(S): hide('w1'+S)
    def spread(): [hide('fold'+S) for S in'LR']
    def perch(t):
        a=2*math.pi*t; [fold(S) for S in'LR']; A.turn('neck1',X,3*math.sin(a)); A.turn('neck2',X,-3*math.sin(a)); A.turn('head',Zt,18*math.sin(a)); A.shift('body',(0,0,.006*math.sin(a*2)))
    def legs(d):
        for S in'LR': A.turn('leg'+S,X,-d); A.turn('foot'+S,X,-d*.3); A.turn('toe'+S,X,-55*d/70)
    def fly(t):
        a=2*math.pi*t; u=math.sin(a); l=math.sin(a-.9); l2=math.sin(a-1.5); A.turn('body',X,24); A.shift('body',(0,0,-.10*u)); spread(); A.turn('neck1',X,8); A.turn('neck2',X,20); A.turn('head',X,-34); A.turn('tail',X,-14-6*l)
        for S in'LR': wing(S,6+40*u,-4+24*l,-2+24*l2,-6*max(0,-u),8*max(0,-l))
        legs(-76)
    def attack(t):
        a=2*math.pi*t; spread(); u=math.sin(a); l=math.sin(a-.9); l2=math.sin(a-1.5); A.turn('body',X,-34); A.shift('body',(0,0,-.10*u)); A.turn('neck1',X,14); A.turn('neck2',X,16+14*math.sin(2*a)); A.turn('head',X,12)
        for S in'LR': wing(S,20+38*u,-4+24*l,-2+24*l2)
        for S in'LR': A.turn('leg'+S,X,-38+20*math.sin(a+(0 if S=='L' else 3))); A.turn('toe'+S,X,-30)
    def fallen(t):
        a=2*math.pi*t; spread(); A.shift('body',(0,0,-.60+.008*math.sin(a))); A.turn('body',X,12)
        wing('L',-4,-3,-3,14); wing('R',-5,-3,-2,-6); A.turn('neck1',X,22); A.turn('neck2',X,20+3*math.sin(a)); A.turn('head',X,-26-3*math.sin(a)); A.turn('head',Zt,12); legs(-78); A.turn('tail',X,-10)
    A.clip('Idle',90,perch,5); A.clip('Fly',30,fly,2); A.clip('Attack',26,attack,2); A.clip('Fallen',90,fallen,6); R=A.R; a=bpy.data.actions['Fallen']; R.animation_data.action=a; R.animation_data.action_slot=a.slots[0]; bpy.context.scene.frame_set(0); ev=A.o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; print('FALLEN z',min(v.co.z for v in ev.vertices)); A.save(); return A
if __name__=='__main__':
    n=sys.argv[1]
    if n=='tex': textures(); sys.exit()
    if n in SP: A=beast4(n,SP[n]); A.show([('Idle',0,(0,-.1,.8),4.2,60,6),('Idle',30,(0,-.68,1.35),1.5,30,5),('Walk',6,(0,-.1,.8),4.2,90,4),('Run',0,(0,-.1,.8),4.4,90,4),('Run',4,(0,-.1,.8),4.4,90,4),('Run',9,(0,-.1,.8),4.4,70,8)],f'/tmp/{n}.png')
    if n=='jatayu': A=jatayu(); A.show([('Idle',0,(0,0,1.1),4.6,25,6),('Idle',0,(0,-.4,1.65),1.5,35,3),('Idle',0,(0,0,1.1),4.8,150,10),('Fly',7,(0,0,1.2),10,35,12),('Fly',22,(0,0,1.2),10,20,-6),('Fly',0,(0,0,1.2),10,180,55),('Attack',4,(0,0,1.2),9,10,4),('Fallen',0,(0,0,.4),8,30,24),('Fallen',0,(0,-.6,.5),2.6,40,14)],'/tmp/jatayu.png')
