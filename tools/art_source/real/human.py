"""Makes a realistic human with MPFB (CC0) and returns plain arrays."""
import bpy, numpy as np, os, sys
sys.path.insert(0,'/home/claude/mh'); import en
D='/root/.config/blender/5.3/extensions/.user/user_default/mpfb/data'
def make(spec):
    en.enable()
    from bl_ext.user_default.mpfb.services import HumanService, TargetService
    info=HumanService._create_default_human_info_dict()
    ph=info['phenotype']; 
    for k,v in spec['phenotype'].items(): ph[k]=v
    info['name']='h'; info['rig']='game_engine'
    for k in('eyes','eyebrows','eyelashes','hair','teeth'):
        if spec.get(k): info[k]=spec[k]
    info['targets']=[dict(target=t,value=v) for t,v in spec['targets'].items()]
    st=HumanService.get_default_deserialization_settings(); st['subdiv_levels']=0; st['load_clothes']=False
    bm=HumanService.deserialize_from_dict(info,st)
    rig=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    joints={b.name:(np.array(rig.matrix_world@b.head_local),np.array(rig.matrix_world@b.tail_local)) for b in rig.data.bones}
    out={}
    dg=bpy.context.evaluated_depsgraph_get()
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        ev=o.evaluated_get(dg); me=ev.to_mesh(); V=np.array([(o.matrix_world@v.co)[:] for v in me.vertices]); F=[tuple(p.vertices) for p in me.polygons]
        uv=me.uv_layers.active.data; UV=[[tuple(uv[l].uv) for l in p.loop_indices] for p in me.polygons]
        gn=[g.name for g in o.vertex_groups]; W=[{gn[g.group]:g.weight for g in v.groups if g.group<len(gn)} for v in me.vertices]
        mats=[]
        for m in o.data.materials:
            if m and m.use_nodes: mats+= [n.image.filepath_from_user() for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
        out[o.name]=dict(v=V,f=F,uv=UV,w=W,img=mats); ev.to_mesh_clear()
    return out,joints
RAM=dict(phenotype=dict(gender=1.0,age=.5,muscle=.72,weight=.46,proportions=.95,height=.56),
 eyes='high-poly.mhclo',eyebrows='eyebrow001.mhclo',eyelashes='eyelashes02.mhclo',hair='long01.mhclo',targets={})
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    en.enable(); from bl_ext.user_default.mpfb.services import TargetService; print(TargetService.get_default_macro_info_dict())
    o,j=make(RAM)
    for k,d in o.items(): print(k,d['v'].shape,len(d['f']),d['v'].min(0).round(2),d['v'].max(0).round(2),d['img'],sorted({g for w in d['w'][::50] for g in w})[:12])
    for k in('pelvis','spine_01','spine_02','spine_03','neck_01','head','upperarm_l','lowerarm_l','hand_l','thigh_l','calf_l','foot_l','ball_l'): print(k,j[k][0].round(3),j[k][1].round(3))
