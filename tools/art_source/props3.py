"""Things for chapter 3: the flying chariot, staff, garland, fruit, pyre, ornaments."""
import sys; sys.path.insert(0,'/home/claude/art'); from props import *; import props
def wheel(m,c,r=.62,ax=0):
    n=30; a=np.linspace(0,2*math.pi,n,endpoint=False); P=np.stack([np.full(n,c[0]),c[1]+r*np.cos(a),c[2]+r*np.sin(a)],1); m.add(tube(P,.055,8,True),'wood',DARK,None,True); m.add(tube(np.stack([P[:,0],c[1]+(r-.045)*np.cos(a),c[2]+(r-.045)*np.sin(a)],1),.030,8,True),'gold',GOLD,None,True)
    for i in range(12): b=i*math.pi/6; m.add(tube([(c[0],c[1],c[2]),(c[0],c[1]+r*.5*math.cos(b),c[2]+r*.5*math.sin(b)),(c[0],c[1]+r*.95*math.cos(b),c[2]+r*.95*math.sin(b))],[.030,.022,.028],7),'gold',GOLD,None,True)
    v,f=lathe((0,0,0),[(.03,-.13),(.10,-.11),(.13,0),(.10,.11),(.03,.13)],14); m.add((np.stack([v[:,2]+c[0],v[:,0]+c[1],v[:,1]+c[2]],1),f),'gold',GOLD,None,True)
def chariot(broken=False):
    m=M(); RED2=hexc('7c1016')
    m.box((0,0,.80),(1.75,2.3,.12),'wood',DARK); m.box((0,0,.88),(1.66,2.2,.05),'cloth',RED2)
    m.box((0,0,.70),(1.9,2.42,.09),'gold',GOLD)
    # curved walls, higher in front
    n=26; T=np.linspace(-1,1,n); W=[]
    for t in T: a=t*1.95; W.append((math.sin(a)*.92 if abs(t)<.62 else math.copysign(.92*math.sin(min(abs(a),1.21))/math.sin(1.21),t),-1.12*math.cos(a*.78)+.1))
    W=V(W); hh=np.interp(np.abs(T),[0,.45,1],[.86,.66,.30]); v=[];f=[];co=[]; K_=7
    for i in range(n):
        for j in range(K_): q=j/(K_-1); e=1+.10*math.sin(q*2.6); v.append((W[i,0]*e,W[i,1]*e,.86+hh[i]*q)); co.append(GOLD*(1.0 if j in(0,K_-1) else (.80+.25*((i+j)%2))))
    for i in range(n-1):
        for j in range(K_-1): a=i*K_+j; f.append((a,a+K_,a+K_+1,a+1))
    m.add((v+v,f+[tuple(k+len(v) for k in t[::-1]) for t in f]),'gold',co+co,[(0,0)]*len(v)*2,True)
    m.add(tube([v[i*K_+K_-1] for i in range(n)],.034,8),'gold',GOLD*1.05,None,True)
    for i in range(1,n-1,3): p=V(v[i*K_+4]); q=p*V([1.03,1.03,1]); m.add(ball(q,(.045,.045,.055),8,6),'gem',hexc('b01020') if i%2 else hexc('1450b0'),None,True)
    # pole for the animals
    m.add(tube([(0,-.9,.72),(0,-1.7,.62),(0,-2.7,.86),(0,-3.5,1.12)],[.06,.055,.05,.045],8),'wood',DARK,None,True); m.add(tube([(-.78,-3.32,1.14),(-.4,-3.36,1.10),(0,-3.40,1.12),(.4,-3.36,1.10),(.78,-3.32,1.14)],.04,8),'gold',GOLD,None,True)
    if not broken:
        for x in(-.80,.80):
            for y in(-.62,.86): m.add(tube([(x,y,.86),(x*.98,y,1.9),(x*.95,y,2.75)],[.040,.030,.034],8),'gold',GOLD,None,True)
        m.lat((0,.12,2.70),[(1.32,0),(1.36,.06),(1.28,.12),(1.02,.34),(.62,.58),(.22,.76),(.10,.82)],'cloth',RED2,26,sy=.92); m.lat((0,.12,2.68),[(1.34,0),(1.38,.04),(1.34,.08)],'gold',GOLD,26,sy=.92); m.lat((0,.12,3.48),[(.12,0),(.16,.06),(.07,.14),(.11,.24),(.02,.46)],'gold',GOLD,12)
        for i in range(26): a=i*2*math.pi/26; m.add(ball((1.34*math.sin(a),.12+1.23*math.cos(a),2.62),(.028,.028,.045),6,5),'gold',GOLD,None,True)
    wheel(m,(1.04,.18,.62)); 
    if not broken: wheel(m,(-1.04,.18,.62))
    m.add(tube([(-1.1,.18,.62),(1.1,.18,.62)],.05,8),'wood',DARK,None,True); return m
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    export('chariot',chariot()); export('chariot_broken',chariot(True)); m=M(); wheel(m,(0,0,0)); export('chariot_wheel',m)
    m=M(); m.add(tube([(0,0,-1.0),(.01,0,-.2),(-.012,0,.5),(.0,0,1.05)],.017,7),'wood',WOOD,None,True); [m.add(tube([(0,0,1.0),(s*.05,0,1.16),(s*.03,0,1.27)],[.014,.012,.005],6),'wood',WOOD,None,True) for s in(-1,1)]; m.lat((.10,0,.55),[(.02,0),(.075,.03),(.085,.09),(.05,.15),(.045,.17),(.06,.19)],'gold',hexc('b0672c'),12); export('staff',m)
    # flowers and gold beads that fell from Sita's hair
    m=M(); r=np.random.default_rng(3); a=np.linspace(0,5.2,20); 
    for i,x in enumerate(a): m.add(ball((.24*math.cos(x)+r.normal()*.012,.20*math.sin(x)+r.normal()*.012,.05),(.052,.052,.036),8,5),'plaster',hexc(['f4e6d4','f0a0b4','f6c23a'][i%3]),None,True)
    for i in range(9): m.add(ball((r.normal()*.22,r.normal()*.2,.025),.018,7,5),'gold',GOLD,None,True)
    export('garland',m)
    m=M(); m.lat((0,0,0),[(.09,0),(.19,.03),(.25,.10),(.26,.11),(.20,.07),(.02,.045)],'leafmat',hexc('5a7a2c'),14); [m.add(ball((.13*math.cos(i*2.4)*math.sqrt((i+.5)/12)*1.25,.13*math.sin(i*2.4)*math.sqrt((i+.5)/12)*1.25,.11+.02*(i%3)),.036,8,6),'gem',hexc(['7a1024','a83018','5a1430'][i%3]),None,True) for i in range(14)]; export('berries',m)
    m=M()
    for k in range(4):
        for i in range(7): 
            t=(i-3)*.27; L=1.15; p=[(t,-L,.12+.20*k),(t,L,.12+.20*k)] if k%2 else [(-L,t,.12+.20*k),(L,t,.12+.20*k)]; m.add(tube([p[0],((p[0][0]+p[1][0])/2+.02*r.normal(),(p[0][1]+p[1][1])/2,p[0][2]+.015*r.normal()),p[1]],.085+.012*r.normal(),8),'wood',WOOD*(1+.12*r.normal()),None,True)
    export('pyre',m)
    m=M(); v=[];uv=[];co=[]
    for i in range(7): t=i/6; v+=[(-.05*math.sin(.4+t*2.6)-.004,t*.62-.31,.05+.10*t*t),(.05*math.sin(.4+t*2.6)+.004,t*.62-.31,.05+.10*t*t)]; co+=[hexc('3a2a1c')*(1+t*1.4)]*2
    f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(6)]; m.add((v+v,f+[tuple(k+14 for k in t[::-1]) for t in f]),'cloth',co+co,[(0,0)]*28,True); m.add(tube([(0,-.42,.045),(0,0,.075),(0,.30,.155)],[.009,.007,.002],6),'pearl',(.6,.5,.38),None,True); m2=M(); [m2.merge(m,(dx,dy,0),ro,1.25) for dx,dy,ro in((0,0,20),(.35,.2,100),(-.3,.3,-50),(.1,-.45,160))]; export('fallen_feathers',m2)
    if len(sys.argv)>1:
        import rend; from PIL import Image
        for x in list(bpy.data.objects): bpy.data.objects.remove(x)
        x=0
        for n,dx in(('chariot',0),('chariot_broken',5),('staff',8),('garland',9.2),('berries',10.2),('pyre',12.2),('fallen_feathers',14.6)):
            bpy.ops.import_scene.gltf(filepath=props.OUT+n+'.glb'); [setattr(o,'location',(dx,0,1 if n=='staff' else 0)) for o in bpy.context.selected_objects]
        for mt in bpy.data.materials:
            b=next(q for q in mt.node_tree.nodes if q.type=='BSDF_PRINCIPLED'); a=mt.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name='Color'; mt.node_tree.links.new(a.outputs[0],b.inputs[0]); g='gold' in mt.name; b.inputs['Metallic'].default_value=.8*g; b.inputs['Roughness'].default_value=.3 if g else .7
        rend.setup((700,520)); rend.shot('/tmp/p0.png',(0,-.8,1.6),9,50,8); rend.shot('/tmp/p1.png',(5,-.8,1),8,-40,18); rend.shot('/tmp/p2.png',(9.2,0,.5),6,0,25); rend.shot('/tmp/p3.png',(13.2,0,.4),7,0,25); o=Image.new('RGB',(1400,1040)); [o.paste(Image.open(f'/tmp/p{i}.png'),(700*(i%2),520*(i//2))) for i in range(4)]; o.save('/tmp/v.png')
