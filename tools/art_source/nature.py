"""Turns the CC0 Poly Haven scans into light game assets: textures, leaf cards, plants, rocks."""
import bpy,cv2,glob,math,sys,numpy as np; sys.path.insert(0,'/home/claude/art')
import props; from props import M,V
PH='/home/claude/ph/'; T='/home/claude/game/assets/textures/'; R=np.random.default_rng(12)
rd=lambda p,s=1024:cv2.resize(cv2.imread(glob.glob(PH+p)[0]),(s,s),interpolation=cv2.INTER_AREA)
jpg=lambda n,a,q=90:cv2.imwrite(T+n,np.clip(a,0,255).astype(np.uint8),[1,q])
def tile(src,name,s=1024,whiten=None,sat=1.):
    d=rd(f'{src}*_dif*',s).astype(np.float32); n=rd(f'{src}*_nor_gl*',s)
    g=d.mean(2,keepdims=True); d=g+(d-g)*sat
    if whiten: d*= whiten/ d.reshape(-1,3).mean(0)[None,None]*255; 
    jpg(name+'_albedo.jpg',d); jpg(name+'_normal.jpg',n,92)
def textures():
    tile('jungle/bark_brown_02/','real_bark'); tile('jungle/mossy_rock/','real_rock',sat=.8); tile('jungle/forest_leaves_02/','real_leaves'); tile('jungle/brown_mud_leaves_01/','real_mud'); tile('jungle/forest_ground_04/','real_path')
    tile('mahal/**/sandstone_blocks_05','real_blocks',whiten=.80,sat=.8); tile('mahal/**/white_sandstone_bricks_03','real_bricks',whiten=.80,sat=.8); tile('mahal/**/marble_01','real_marble',whiten=.84,sat=.7); tile('mahal/**/red_sandstone_wall','real_red',whiten=.78); tile('mahal/**/floor_tiles_06','real_floor')
def cut(img,box): x0,y0,x1,y1=box; s=img[y0:y1,x0:x1]; a=np.clip((s.max(2).astype(np.float32)-22)*7,0,255); return np.dstack([s,cv2.GaussianBlur(a,(3,3),0)])
def paste(cv,spr,x,y,ang,sc,br=1.,ax=.5,ay=.97):
    h,w=spr.shape[:2]; m=cv2.getRotationMatrix2D((w*ax,h*ay),ang,sc); m[:,2]+=(x-w*ax,y-h*ay); S=cv.shape[0]; q=cv2.warpAffine(spr,m,(S,S),flags=cv2.INTER_AREA if sc>.5 else cv2.INTER_LINEAR).astype(np.float32); a=q[...,3:]/255; cv[...,:3]=cv[...,:3]*(1-a)+q[...,:3]*br*a; cv[...,3:]=np.maximum(cv[...,3:],q[...,3:])
def bleed(cv,name,s=512):
    im=cv2.resize(np.clip(cv,0,255).astype(np.uint8),(s,s),interpolation=cv2.INTER_AREA); a=im[...,3].astype(np.float32)/255; rgb=im[...,:3].astype(np.float32); w=(a>.35).astype(np.float32); out=rgb*w[...,None]; done=w.copy()
    for sg in(2,5,12,40,120):
        k=cv2.GaussianBlur(w,(0,0),sg); b=cv2.GaussianBlur(rgb*w[...,None],(0,0),sg)/(k[...,None]+1e-6); f=(done<.5)&(k>1e-3); out[f]=b[f]; done[f]=1
    cv2.imwrite(T+name,np.dstack([out,a*255]).astype(np.uint8))
def cards():
    L=rd('jungle/island_tree_02/textures/*leaves_diff*',2048); k=2048/300
    leaves=[cut(L,[int(v*k) for v in b]) for b in((2,4,46,120),(48,4,102,118),(108,4,146,106),(154,4,196,106),(206,2,248,126),(4,186,56,300),(62,172,110,298))]
    for n,flo in(('leaf_broad.png',0),('leaf_flower.png',1)):
        S=1024; c=np.zeros((S,S,4),np.float32)
        tw=[((512,1000),(512,150)),((512,760),(170,430)),((512,700),(860,400)),((512,480),(250,170)),((512,460),(780,160)),((512,880),(150,740)),((512,860),(880,720))]
        for i in range(150): 
            j=R.integers(len(tw)); (x0,y0),(x1,y1)=tw[j]; t=R.uniform(.15,1.02); x=x0+(x1-x0)*t; y=y0+(y1-y0)*t; a=math.degrees(math.atan2(-(x1-x0),-(y1-y0))); s=R.choice((-1,1)); g=leaves[R.integers(len(leaves))]; g=g if R.random()<.5 else g[:,::-1]
            if i in(0,): 
                for (p,q) in tw: cv2.line(c,p,q,(38,62,74,255),9,cv2.LINE_AA)
            br=.50+.55*i/150; hs=g.copy(); hs[...,:3]=np.clip(g[...,:3]*V([.72,.92,.70])+0,0,255) if R.random()<.8 else g[...,:3]; paste(c,hs,x,y,a+s*R.uniform(15,75),R.uniform(.19,.27),br)
        if flo:
            for i in range(46):
                x,y=R.uniform(130,890,2); r=R.uniform(24,38); col=[(36,120,240),(40,80,232),(70,170,250)][R.integers(3)]
                for p in range(5): q=p*72+R.uniform(0,20); e=(int(x+r*.6*math.cos(math.radians(q))),int(y+r*.6*math.sin(math.radians(q)))); cv2.ellipse(c,e,(int(r*.62),int(r*.36)),q,0,360,tuple(v*R.uniform(.8,1.05) for v in col)+(255,),-1,cv2.LINE_AA)
                cv2.circle(c,(int(x),int(y)),int(r*.2),(60,210,250,255),-1,cv2.LINE_AA)
        bleed(c,n,1024)
    J=rd('jungle/jacaranda_tree/textures/*leaves_diff*',1024); k=1024/300; f=[cut(J,[int(v*k) for v in b]) for b in((48,10,300,142),(76,176,300,290))]
    # turn the fronds upright, stem down
    up=[cv2.rotate(f[0],cv2.ROTATE_90_COUNTERCLOCKWISE),cv2.rotate(f[1],cv2.ROTATE_90_CLOCKWISE)]
    c=np.zeros((1024,1024,4),np.float32)
    for i in range(26):
        t=(i%13)/12; g=up[i%2]; g=g if R.random()<.5 else g[:,::-1]; paste(c,g,512+R.uniform(-20,20),1000-620*t,(1 if i%2 else -1)*R.uniform(20,80)*(1-.4*t),R.uniform(.46,.62)*(1-.15*t),.5+.55*i/26)
    bleed(c,'leaf_feather.png',1024)
    # a single frond, used for the ferns
    g=up[0]; h=max(g.shape[:2])+20; c=np.zeros((1024,1024,4),np.float32); q=cv2.resize(g,(int(g.shape[1]*1000/g.shape[0]*.8),1000)); o=(1024-q.shape[1])//2; c[12:1012,o:o+q.shape[1]]=q; c[...,:3]*=V([.85,1.12,.92]); bleed(c,'fern.png',512)
def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True); props.MATS.clear(); bpy.ops.import_scene.gltf(filepath=glob.glob(f'{PH}jungle/{name}/*.gltf')[0]); r={}
    for o in bpy.data.objects:
        if o.type!='MESH': continue
        me=o.data; u=me.uv_layers.active.data; r[o.name]=(V([v.co[:] for v in me.vertices]),[tuple(p.vertices) for p in me.polygons],[[tuple(u[l].uv) for l in p.loop_indices] for p in me.polygons])
    return r
def reduce(d,tris):
    v,f,uv=d; me=bpy.data.meshes.new('x'); me.from_pydata([tuple(x) for x in v],[],f); ul=me.uv_layers.new(name='UVMap'); ul.data.foreach_set('uv',V([q for t in uv for q in t],dtype=np.float32).ravel()); o=bpy.data.objects.new('x',me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active=o
    m=o.modifiers.new('w','WELD'); m.merge_threshold=.0004; t=sum(len(p)-2 for p in f); m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,tris/t); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); u=e.uv_layers.active.data
    # split the vertices where the picture has a seam
    key={};nv=[];nu=[];nn=[];ff=[]
    for p in e.polygons:
        t=[]
        for l in p.loop_indices:
            vi=e.loops[l].vertex_index; q=tuple(np.round(u[l].uv[:],4)); k=(vi,q)
            if k not in key: key[k]=len(nv); nv.append(e.vertices[vi].co[:]); nu.append(q); nn.append(e.vertices[vi].normal[:])
            t.append(key[k])
        ff.append(tuple(t))
    bpy.data.objects.remove(o); return V(nv),ff,nu,nn
def plant(name,parts,mat,tris,scale=1.,up=.45,wind=1.):
    m=M(); 
    for d in parts:
        v,f,u,n=reduce(d,tris); v=v*scale; h=np.clip(v[:,2]/v[:,2].max(),0,1); r=np.hypot(v[:,0],v[:,1]); br=.55+.45*np.clip(h*.8+r/r.max()*.5,0,1); n=V(n)*(1-up)+V([0,0,up]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-9; m.add((v,f),mat,np.c_[np.tile(br[:,None],(1,3)),h*wind],u,True,[tuple(x) for x in n])
    props.export(name,m,False)
def solid(name,d,mat,tris,scale=1.,ao=True,sink=0,stretch=(1,1,1)):
    v,f,u,n=reduce(d,tris); v=(v-V([(v[:,0].max()+v[:,0].min())/2,(v[:,1].max()+v[:,1].min())/2,v[:,2].min()+sink]))*scale*V(stretch); props.export(name,M().add((v,f),mat,V([.95,.95,.95]),u,True,n),ao,.8*scale)
def models():
    pic=lambda src,n,s=1024:(jpg(n+'.jpg',rd(src+'*diff*',s)),jpg(n+'_normal.jpg',rd(src+'*nor_gl*',s),92))
    p=load('shrub_02'); pic('jungle/shrub_02/textures/','plant_shrub'); plant('bush',[p['shrub_02_b']],'plant_shrub',2200,1.15); plant('shrub_tall',[p['shrub_02_a']],'plant_shrub',3000,1.35); 
    p=load('calathea_orbifolia_01'); pic('jungle/calathea_orbifolia_01/textures/','plant_calathea'); plant('calathea',[p['calathea_orbifolia_01_a']],'plant_calathea',1800,2.0)
    p=load('anthurium_botany_01'); pic('jungle/anthurium_botany_01/textures/','plant_anthurium'); plant('anthurium',[p['anthurium_botany_01_a']],'plant_anthurium',2600,1.9)
    p=load('pachira_aquatica_01'); jpg('plant_pachira.jpg',rd('jungle/pachira_aquatica_01/textures/*leaves_diff*')); jpg('plant_pachira_normal.jpg',rd('jungle/pachira_aquatica_01/textures/*leaves_nor*')); jpg('plant_pachira_bark.jpg',rd('jungle/pachira_aquatica_01/textures/*bark_diff*',512)); jpg('plant_pachira_bark_normal.jpg',rd('jungle/pachira_aquatica_01/textures/*bark_nor*',512))
    m=M()
    for k,mt,t in(('leaves_d','plant_pachira',5200),('bark_d','plant_pachira_bark',1100)): 
        v,f,u,n=reduce(p['pachira_aquatica_01_'+k],t); v=v*2.1; h=np.clip(v[:,2]/v[:,2].max(),0,1); n=V(n)*.6+V([0,0,.4]) if 'leaves' in k else V(n); n/=np.linalg.norm(n,axis=1)[:,None]+1e-9; m.add((v,f),mt,np.c_[np.tile((.55+.45*h)[:,None],(1,3)),h*.8],u,True,[tuple(x) for x in n])
    props.export('sapling',m,False)
    p=load('rock_moss_set_01'); pic('jungle/rock_moss_set_01/textures/','rock_moss'); solid('rock_a',p['rock_moss_set_01_rock02'],'rock_moss',1800,.9,sink=.05); solid('rock_b',p['rock_moss_set_01_rock04'],'rock_moss',3000,2.4,sink=.1); solid('rock_c',p['rock_moss_set_01_rock03'],'rock_moss',500,.45)
    solid('cliff',p['rock_moss_set_01_rock04'],'rock',4200,5.2,sink=.12,stretch=(1.1,.9,1.15))
    p=load('root_cluster_01'); pic('jungle/root_cluster_01/textures/','roots'); solid('roots',p['root_cluster_01'],'roots',5000,1.,sink=.12)
    p=load('tree_stump_01'); pic('jungle/tree_stump_01/textures/','stump'); solid('stump',p['tree_stump_01'],'stump',2600,1.25,sink=.03)
def trees():
    bpy.ops.wm.read_factory_settings(use_empty=True); props.MATS.clear(); ex=lambda n,m:props.export(n,m,False); tr=props.tree
    ex('tree_broad',tr(3,9.5,3.7,.38,'leaf_broad',170,1.0)); ex('tree_wide',tr(11,8.0,4.8,.55,'leaf_broad',210,1.05,.38)); ex('tree_tall',tr(21,14.5,3.5,.38,'leaf_feather',170,1.25,.50,lean=.5)); ex('tree_flower',tr(8,7,3.1,.28,'leaf_flower',130,.90))
    b=M().merge(tr(6,1.2,.8,.05,'leaf_flower',34,.38,.1),(0,0,-.1)); ex('bush_flower',b); ex('fern',props.cards('fern',9,.55,.95,.85,3)); m=props.cards('fern',11,.62,1.05,.95,3); m.merge(props.cards('fern',8,.55,1.15,.45,7)); ex('fern_big',m); ex('grass_tuft',props.cards('grass_blades',3,.75,.55,0,2))
if __name__=='__main__':
    a=sys.argv[1:] or ['textures','cards','models','trees']; [globals()[x]() for x in a]
