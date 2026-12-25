"""Things for chapter 4: Dundubhi's bones, Sita's jewels, the ring, gajapushpi flowers."""
import sys; sys.path.insert(0,'/home/claude/art'); from props import *; import props
BONE=hexc('d8ccb0'); OLD=hexc('a89878')
def bones():
    """the skeleton of the giant buffalo demon"""
    m=M(); r=np.random.default_rng(3)
    sp=[(0,2.6,.9),(0,1.6,1.25),(0,.5,1.38),(0,-.7,1.30),(0,-1.7,1.05)]; P=V(sp); t=np.linspace(0,1,17); S=np.stack([np.interp(t*4,range(5),P[:,i]) for i in range(3)],1)
    for i,q in enumerate(S): m.add(ball(q,(.17,.12,.16),8,6),'plaster',BONE*r.uniform(.8,1.05),None,True); m.add(tube([q,q+V([0,.06,.30])],[.05,.02],5),'plaster',OLD,None,True)
    for i in range(2,13):
        k=1.0-abs(i-6)*.05
        for s in(1,-1):
            q=S[i]; W=V([(0,0,0),(s*.55,0,.10),(s*1.0,-.05,-.28),(s*1.02,-.10,-.85),(s*.62,-.14,-1.22)])*k+q; m.add(tube(W,[.075,.08,.075,.065,.04],6),'plaster',BONE*r.uniform(.78,1.05),None,True)
    # skull
    h=V([0,-2.75,.62]); m.add(ball(h+V([0,.25,.12]),(.46,.50,.40),12,9),'plaster',BONE,None,True); m.add(ball(h+V([0,-.45,-.10]),(.27,.62,.23),12,9),'plaster',BONE*.97,None,True); m.add(ball(h+V([0,-.30,-.38]),(.20,.60,.09),10,6),'plaster',OLD,None,True)
    for s in(1,-1):
        m.add(ball(h+V([s*.33,-.08,.20]),(.13,.12,.12),9,7),'plaster',hexc('1c150e'),None,True); m.add(ball(h+V([s*.09,-1.0,.02]),(.06,.06,.06),7,5),'plaster',hexc('1c150e'),None,True)
        a=np.linspace(0,1,12); H=V([h+V([s*(.36+1.25*math.sin(x*2.0)),.30+.25*x,.28+1.35*x**1.6]) for x in a]); m.add(tube(H,.19*(1-a)**.75+.012,9),'plaster',hexc('3a3026'),None,True)
    # legs lying around
    for x,y,g,L in((1.5,1.9,.5,1.5),(-1.6,1.2,2.3,1.6),(1.7,-1.5,1.2,1.3),(-1.4,-1.9,-.4,1.4)):
        d=V([math.cos(g),math.sin(g),0]); c=V([x,y,.12]); m.add(tube([c-d*L/2,c-d*L*.3,c+d*L*.3,c+d*L/2],[.13,.075,.075,.14],7),'plaster',BONE*.92,None,True)
    return m
def ornament_bundle():
    m=M(); r=np.random.default_rng(5); n=22; v=[(0,0,.035)];f=[];co=[hexc('d9822b')]
    for j,(R,z) in enumerate(((.16,.03),(.27,.05),(.34,.02))):
        for i in range(n): a=i*2*math.pi/n; q=R*(1+.10*math.sin(a*4+j)+.05*r.normal()); v.append((q*math.cos(a),q*math.sin(a),z+.018*math.sin(a*7+j)+.008)); co.append(hexc('e8a23a') if j==2 else hexc('d9822b')*(1+.1*r.normal()))
    f=[(0,1+i,1+(i+1)%n) for i in range(n)]+[(1+j*n+i,1+(j+1)*n+i,1+(j+1)*n+(i+1)%n,1+j*n+(i+1)%n) for j in range(2) for i in range(n)]; k=len(v); m.add((v+v,f+[tuple(q+k for q in t[::-1]) for t in f]),'cloth',co+co,[(0,0)]*2*k,True)
    def ring(c,R,w,tilt,g=GOLD,gems=0):
        a=np.linspace(0,2*math.pi,26,endpoint=False); P=[V(c)+V([R*math.cos(x),R*math.sin(x)*math.cos(tilt),R*math.sin(x)*math.sin(tilt)+R*math.sin(tilt)]) for x in a]; m.add(tube(P,w,7,True),'gold',g,None,True)
        for i in range(gems): q=P[int(i*26/gems)]; m.add(ball(q,(w*1.5,)*3,7,5),'gem',hexc(['b01020','0b7a4a'][i%2]),None,True)
    return m,ring
def jewels(kind):
    m,ring=ornament_bundle()
    if kind=='necklace':
        ring((0,0,.075),.13,.012,.12,gems=0); [m.add(ball((.13*math.cos(a),.13*math.sin(a)-.018,.075),(.017,.017,.017),8,6),'gem' if i%2 else 'pearl',hexc('b01020') if i%2 else (.9,.86,.78),None,True) for i,a in enumerate(np.linspace(-2.6,-.55,9))]; m.add(ball((0,-.165,.08),(.035,.028,.02),10,7),'gold',GOLD,None,True); m.add(ball((0,-.165,.10),(.02,.016,.012),9,6),'gem',hexc('1450b0'),None,True)
    if kind=='armlet':
        ring((-.07,0,.09),.075,.016,.5,gems=6); ring((.09,.03,.08),.06,.012,.3,gems=4); [m.lat((.02+s*.05,-.12,.07),[(.002,.0),(.022,.012),(.028,.03),(.012,.05),(.004,.062)],'gold',GOLD,10) for s in(1,-1)]
    if kind=='anklets':
        for c,t in(((-.08,0,.07),.15),((.09,.03,.08),.35)):
            ring(c,.085,.011,t); [m.add(ball((c[0]+.085*math.cos(a),c[1]+.085*math.sin(a),c[2]-.012+.085*math.sin(t)*(1+math.sin(a))),(.012,.012,.014),7,5),'gold',GOLD,None,True) for a in np.linspace(0,6.28,17)[:-1]]
    return m
def finger_ring():
    m=M(); a=np.linspace(0,2*math.pi,40,endpoint=False); m.add(tube(np.stack([.10*np.cos(a),0*a,.10*np.sin(a)],1),.013,10,True),'gold',GOLD,None,True); m.add(tube(np.stack([.10*np.cos(a),0*a+.012,.10*np.sin(a)],1),.005,6,True),'gold',GOLD*1.1,None,True); m.add(tube(np.stack([.10*np.cos(a),0*a-.012,.10*np.sin(a)],1),.005,6,True),'gold',GOLD*1.1,None,True)
    m.add(ball((0,0,.120),(.042,.032,.014),18,10),'gold',GOLD,None,True); m.add(ball((0,0,.133),(.027,.020,.013),14,9),'gem',hexc('c01424'),None,True); [m.add(ball((.036*math.cos(q),.027*math.sin(q),.130),(.005,)*3,6,5),'gold',GOLD,None,True) for q in np.linspace(0,6.28,15)[:-1]]; return m
def flower():
    m=M(); r=np.random.default_rng(8)
    for k in range(3): # creeping stems
        g=k*2.1; P=[(0,0,0),(.12*math.cos(g),.12*math.sin(g),.22),(.26*math.cos(g+.4),.26*math.sin(g+.4),.40),(.40*math.cos(g+.7),.40*math.sin(g+.7),.46)]; m.add(tube(P,[.018,.015,.012,.006],6),'leafmat',hexc('4a6a24'),None,True)
        for i in range(7):
            t=r.uniform(.2,1)*3; j=min(int(t),2); q=V(P[j])*(1-t+j)+V(P[j+1])*(t-j); a=r.uniform(0,6.28); d=V([math.cos(a),math.sin(a),.35]); u=V([-math.sin(a),math.cos(a),0]); L=.15; vv=[q,q+d*L*.5+u*.055,q+d*L,q+d*L*.5-u*.055]; m.add((vv+vv,[(0,1,2,3),(7,6,5,4)]),'leafmat',hexc('5a8a2c')*r.uniform(.7,1.1),[(0,0)]*8,True)
    for i in range(9):
        a=i*2.4; R=.10+.10*math.sqrt(i); c=V([R*math.cos(a),R*math.sin(a),.34+.13*r.random()])
        for p in range(6): b=p*1.047+i; d=V([math.cos(b),math.sin(b),.45]); m.add(ball(c+d*.036,(.030,.030,.016),7,4),'plaster',hexc('fdf6e8'),None,True)
        m.add(ball(c+V([0,0,.018]),(.018,.018,.018),6,5),'plaster',hexc('f0b02c'),None,True)
    return m
def cave():
    """a rock with a deep opening towards the front (-Y here)"""
    from chars import sdf_mesh,ell,cap,su
    def f(P):
        n=.45*np.sin(P[...,0]*1.1+P[...,2]*.6)*np.sin(P[...,1]*1.0+1)+.30*np.sin(P[...,0]*2.3+1)*np.sin(P[...,2]*2.0+P[...,1]*1.4)+.10*np.sin(P[...,0]*6.1)*np.sin(P[...,2]*5.3)*np.sin(P[...,1]*5.7)
        d=su(ell(P,(0,1.2,1.6),(6.6,4.6,5.0)),ell(P,(-3.6,.4,.6),(3.4,3.6,3.4)),1.0)+n
        h=cap(P,(0,-6,.75),(0,1.6,.75),2.25,1.75)+n*.35; return np.maximum(d,-h)
    v,ff=sdf_mesh(f,(-8.5,-5.6,-1.2),(8,7.4,7.6),.24); v=V(v); up=np.zeros(len(v)); m=M(); N_=np.zeros_like(v); F_=V(ff); c=np.cross(v[F_[:,1]]-v[F_[:,0]],v[F_[:,2]]-v[F_[:,0]]); [np.add.at(N_,F_[:,i],c) for i in range(3)]; N_/=np.linalg.norm(N_,axis=1)[:,None]+1e-9
    ins=np.clip(1-np.hypot(v[:,0]/2.7,(v[:,2]-.75)/2.7),0,1)>0; deep=np.where(ins,np.clip((v[:,1]+3.2)/3.6,0,1),0); g=np.clip(N_[:,2]-.35,0,1)[:,None]
    col=np.clip(hexc('a89c88')*2.6*(1-g)+hexc('9fb070')*2.0*g,0,1)*(1-.93*deep)[:,None]; ax=np.abs(N_).argmax(1); uv=np.where((ax==2)[:,None],v[:,[0,1]],np.where((ax==0)[:,None],v[:,[1,2]],v[:,[0,2]]))*.30
    m.add((v,[tuple(t) for t in ff]),'rock',col,[tuple(q) for q in uv],True); return m
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); L=[('dundubhi',bones),('jewel_necklace',lambda:jewels('necklace')),('jewel_armlet',lambda:jewels('armlet')),('jewel_anklets',lambda:jewels('anklets')),('ring',finger_ring),('gajapushpi',flower),('cave',cave)]
    for n,fn in L: export(n,fn())
    import rend; from PIL import Image
    for x in list(bpy.data.objects): bpy.data.objects.remove(x)
    for i,(n,_) in enumerate(L):
        bpy.ops.import_scene.gltf(filepath=props.OUT+n+'.glb'); [setattr(o,'location',(i*6,0,0)) for o in bpy.context.selected_objects]
    for mt in bpy.data.materials:
        b=next(q for q in mt.node_tree.nodes if q.type=='BSDF_PRINCIPLED'); a=mt.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='Color'; mt.node_tree.links.new(a.outputs[0],b.inputs[0]); g='gold' in mt.name; b.inputs['Metallic'].default_value=.8*g; b.inputs['Roughness'].default_value=.3 if g else .7
    rend.setup((480,400)); o=Image.new('RGB',(1440,1200)); rend.shot('/tmp/p6.png',(36,0,2),26,25,12); o.paste(Image.open('/tmp/p6.png'),(0,800))
    for i in range(6): rend.shot(f'/tmp/p{i}.png',(i*6,0,[.8,.05,.05,.05,.02,.3][i]),[9,1.3,1.3,1.3,.6,2][i],[35,0,0,0,20,20][i],[18,45,45,45,15,25][i]); o.paste(Image.open(f'/tmp/p{i}.png'),(480*(i%3),400*(i//3)))
    o.save('/tmp/props4.png')
