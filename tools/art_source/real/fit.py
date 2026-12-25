"""Moves an MPFB human on to the game's shared skeleton (same rest pose), with weights."""
import numpy as np, bpy, math
CHIN=10
SRC='/tmp/look/ual/glTF/AnimationLibrary_Godot_Standard.gltf'
A=np.array; N=lambda v: v/ (np.linalg.norm(v)+1e-12)
def game_rig():
    bpy.ops.import_scene.gltf(filepath=SRC)
    for n in('Icosphere','Mannequin'): bpy.data.objects.remove(bpy.data.objects[n])
    R=bpy.data.objects['Rig']; R.animation_data_clear()
    for b in R.pose.bones: b.matrix_basis.identity()
    return R,{b.name:(A(b.head_local),A(b.tail_local)) for b in R.data.bones}
def frame(d,s): y=N(d); x=N(np.cross(y,s)); return np.stack([x,y,np.cross(x,y)],1)
FING=('index','middle','ring','pinky')
def fit(human,J,G,torso=None):
    """J: MPFB joints, G: game joints. returns fn(v,w)->(v2,w2)"""
    T={}
    for s,S in(('l','L'),('r','R')):
        sg=1 if s=='l' else -1; h=lambda n:J[f'{n}_{s}'][0]; g=lambda n:G[f'DEF-{n}.{S}'][0]
        # arms
        a,b,c=h('upperarm'),h('lowerarm'),h('hand'); hinge=N(np.cross(b-a,c-b)); ga,gb,gc=g('upper_arm'),g('forearm'),g('hand'); gh=A([0,0,-1.*sg])
        Fa=frame(gb-ga,gh)@frame(b-a,hinge).T; Ff=frame(gc-gb,gh)@frame(c-b,hinge).T
        T[f'upperarm_{s}']=(Fa,a,ga,b-a,np.linalg.norm(gb-ga)/np.linalg.norm(b-a)); 
        km=h('middle_01'); across=h('pinky_01')-h('index_01'); gm=g('f_middle.01'); Fh=frame(gm-gc,A([0,1.,0]))@frame(km-c,across).T
        rel=Fh@Ff.T; ax=N(gc-gb); q=rel@frame(ax,A([0,1.,0]))[:,0]; r0=frame(ax,A([0,1.,0])); tw=np.arctan2(q@r0[:,2],q@r0[:,0])
        T[f'lowerarm_{s}']=(Ff,b,gb,c-b,np.linalg.norm(gc-gb)/np.linalg.norm(c-b),('twist',ax,-tw))
        T[f'hand_{s}']=(Fh,c,gc,km-c,np.linalg.norm(gm-gc)/np.linalg.norm(km-c))
        pn=N(np.cross(km-c,across)); gpn=N(np.cross(gm-gc,A([0,1.,0])))
        for f in FING+('thumb',):
            for i in(1,2,3):
                p=J[f'{f}_0{i}_{s}']; gn=f'DEF-f_{f}.0{i}.{S}' if f!='thumb' else f'DEF-thumb.0{i}.{S}'; gp=G[gn]
                p1=J[f'{f}_0{i+1}_{s}'][0] if i<3 else p[1]; g1=G[gn.replace(f'.0{i}.',f'.0{i+1}.')][0] if i<3 else gp[1]
                T[f'{f}_0{i}_{s}']=(frame(g1-gp[0],gpn)@frame(p1-p[0],pn).T,p[0],gp[0],p1-p[0],1.0 if i==3 else np.linalg.norm(g1-gp[0])/np.linalg.norm(p1-p[0]))
        # legs
        t,k,f_,bl=h('thigh'),h('calf'),h('foot'),h('ball'); gt,gk,gf,gb_=g('thigh'),g('shin'),g('foot'),g('toe'); fw=A([0,-1.,0])
        T[f'thigh_{s}']=(frame(gk-gt,fw)@frame(k-t,fw).T,t,gt,k-t,np.linalg.norm(gk-gt)/np.linalg.norm(k-t)); T[f'calf_{s}']=(frame(gf-gk,fw)@frame(f_-k,fw).T,k,gk,f_-k,np.linalg.norm(gf-gk)/np.linalg.norm(f_-k))
        off=gf-f_; off[2]=0
        T[f'foot_{s}']=T[f'ball_{s}']=(np.eye(3),f_,f_+off,None,1.0)
        c0=J[f'clavicle_{s}'][0]; T[f'clavicle_{s}']=('shift',ga-a)
    kz=A([0,.85,J['thigh_l'][0][2],J['spine_03'][0][2],J['upperarm_l'][0][2],J['neck_01'][0][2],J['head'][0][2],2.2])
    dz=A([0,G['DEF-thigh.L'][0][2]-J['thigh_l'][0][2]]*1+[G['DEF-thigh.L'][0][2]-J['thigh_l'][0][2],-.012,.0,G['DEF-neck'][0][2]+.012-J['neck_01'][0][2],G['DEF-head'][0][2]+.02-J['head'][0][2],G['DEF-head'][0][2]+.02-J['head'][0][2]])
    dy=A([-.008,-.008,-.008,.0,.028,.030,.040,.040])
    def torsof(v):
        o=v.copy(); o[:,2]+=np.interp(v[:,2],kz,dz); o[:,1]+=np.interp(v[:,2],kz,dy)
        # the shared animations look down a little: lift the chin
        a=-math.radians(CHIN)*np.interp(o[:,2],[1.49,1.60],[0,1])*np.clip((.13-np.abs(o[:,0]))/.04,0,1); y,z=o[:,1]-.0,o[:,2]-1.56; o[:,1]=y*np.cos(a)-z*np.sin(a); o[:,2]=1.56+y*np.sin(a)+z*np.cos(a); return o
    def ap(n,v):
        if n not in T: return torsof(v)
        t=T[n]
        if isinstance(t[0],str): return .45*torsof(v)+.55*(v+t[1])
        R,o,g,ax,sc=t[:5]; d=v-o
        if ax is not None: u=N(ax); al=d@u; d=d+np.outer(al*(sc-1),u); 
        q=d@R.T
        if len(t)>5:
            _,axn,tw=t[5]; L=np.linalg.norm(ax)*sc; a=np.clip((q@axn)/L,0,1.0)*tw; c,s_=np.cos(a)[:,None],np.sin(a)[:,None]; q=q*c+np.cross(axn,q)*s_+np.outer(q@axn,axn)*(1-c)
        return q+g
    NM={'clavicle':'shoulder','upperarm':'upper_arm','lowerarm':'forearm','hand':'hand','thigh':'thigh','calf':'shin','foot':'foot','ball':'toe'}
    def gname(n):
        if n[-2:] in('_l','_r'):
            S='.L' if n[-1]=='l' else '.R'; m=n[:-2]
            if m in NM: return 'DEF-'+NM[m]+S
            f,i=m.split('_'); return ('DEF-thumb.' if f=='thumb' else f'DEF-f_{f}.')+i+S
        return {'neck_01':'DEF-neck','head':'DEF-head'}.get(n)
    TOR=('pelvis','spine_01','spine_02','spine_03','Root')
    def fn(v,w):
        nm=sorted({k for x in w for k in x if k in T or k in TOR or k in('neck_01','head')}); W=np.zeros((len(v),len(nm))); ix={k:i for i,k in enumerate(nm)}
        for i,x in enumerate(w):
            for k,q in x.items():
                if k in ix: W[i,ix[k]]=q
        s=W.sum(1,keepdims=True); bad=s[:,0]<1e-5; W/=np.where(s<1e-5,1,s)
        o=np.zeros_like(v)
        for k in nm: o+=W[:,ix[k]][:,None]*ap(k,v)
        o[bad]=torsof(v[bad]); W2=[{} for _ in v]
        z=o[:,2]; kn=[(.98,1.08),(1.12,1.23),(1.26,1.37)]; st=[np.clip((z-a)/(b-a),0,1) for a,b in kn]; st=[q*q*(3-2*q) for q in st]
        tb={'DEF-hips':1-st[0],'DEF-spine.001':st[0]*(1-st[1]),'DEF-spine.002':st[1]*(1-st[2]),'DEF-spine.003':st[2]}
        for k in nm:
            c=W[:,ix[k]]; g=gname(k)
            for i in np.nonzero(c>1e-4)[0]:
                if g: W2[i][g]=W2[i].get(g,0)+c[i]
                else:
                    for b,q in tb.items():
                        if q[i]>1e-3: W2[i][b]=W2[i].get(b,0)+c[i]*q[i]
        return o,W2
    return fn
def limit(W,k=4):
    r=[]
    for w in W:
        t=sorted(w.items(),key=lambda x:-x[1])[:k]; s=sum(x[1] for x in t) or 1; r.append({a:b/s for a,b in t if b/s>.01})
    return r
