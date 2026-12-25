"""Shared humanoid clips: CC0 Quaternius library + our own archery and greeting clips."""
import bpy, math, sys
from mathutils import Vector, Matrix, Quaternion
sys.path.insert(0,'.'); import rend
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/tmp/look/ual/glTF/AnimationLibrary_Godot_Standard.gltf')
bpy.data.objects.remove(bpy.data.objects['Icosphere']); R=bpy.data.objects['Rig']; M=bpy.data.objects['Mannequin']
KEEP='Idle_Loop Idle_Talking_Loop Walk_Loop Walk_Formal_Loop Jog_Fwd_Loop Sprint_Loop Jump_Start Jump_Loop Jump_Land Roll Hit_Chest Hit_Head Death01 Sword_Attack Sword_Idle Punch_Cross Punch_Jab Interact PickUp_Table Sitting_Idle_Loop Fixing_Kneeling'.split()
for t in list(R.animation_data.nla_tracks): R.animation_data.nla_tracks.remove(t)
sc=bpy.context.scene
def use(n,f):
    a=bpy.data.actions[n]; R.animation_data.action=a; R.animation_data.action_slot=a.slots[0]; sc.frame_set(f); bpy.context.view_layer.update()
P=R.pose.bones; up=bpy.context.view_layer.update
use('Idle_Loop',0); BASE={b.name:b.matrix_basis.copy() for b in P}; R.animation_data.action=None
def reset(): 
    for b in P: b.matrix_basis=BASE[b.name].copy()
    up()
def turn(n,axis,deg):
    b=P[n]; m=b.matrix.copy(); h=m.translation.copy(); q=Matrix.Rotation(math.radians(deg),4,Vector(axis)); b.matrix=Matrix.Translation(h)@q@Matrix.Translation(-h)@m; up()
def point(n,d):
    b=P[n]; m=b.matrix.copy(); cur=(m.to_3x3()@Vector((0,1,0))).normalized(); q=cur.rotation_difference(Vector(d).normalized()).to_matrix().to_4x4(); h=m.translation.copy(); b.matrix=Matrix.Translation(h)@q@Matrix.Translation(-h)@m; up()
def ik(up_,fo,ha,T,pole):
    S=P[up_].matrix.translation.copy(); T=Vector(T); a=(P[fo].matrix.translation-S).length; c=(P[ha].matrix.translation-P[fo].matrix.translation).length
    D=T-S; d=min(D.length,(a+c)*.995); u=D.normalized(); x=(a*a-c*c+d*d)/(2*d); h=math.sqrt(max(0,a*a-x*x)); p=Vector(pole); p=(p-u*p.dot(u)).normalized(); E=S+u*x+p*h
    point(up_,E-S); point(fo,T-E)
def hand(n,d,roll=None): point(n,d)
def archer(draw,breath=0):
    reset(); yaw=-22
    for s in('DEF-spine.001','DEF-spine.002','DEF-spine.003'):
        point(s,(0,0.0,1)); 
    for s in('DEF-spine.001','DEF-spine.002','DEF-spine.003'): turn(s,(0,0,1),yaw)
    turn('DEF-neck',(0,0,1),30); turn('DEF-head',(0,0,1),32); 
    S=P['DEF-upper_arm.L'].matrix.translation.copy()
    ik('DEF-upper_arm.L','DEF-forearm.L','DEF-hand.L',(S.x-.02,S.y-.545,1.47+breath),(1,0,-.3)); hand('DEF-hand.L',(0,-1,.05))
    turn('DEF-forearm.L',(0,-1,0),-40); turn('DEF-hand.L',(0,-1,0),-50)
    near=Vector((.055,S.y-.36,1.47)); far=Vector((-.035,-.045,1.565)); T=near.lerp(far,draw); T.z+=breath
    ik('DEF-upper_arm.R','DEF-forearm.R','DEF-hand.R',T,(-.55,.7,.12)); hand('DEF-hand.R',Vector((.05,-1,.0)))
def key(f):
    for b in P:
        b.rotation_mode='QUATERNION'; b.keyframe_insert('location',frame=f); b.keyframe_insert('rotation_quaternion',frame=f)
def clip(n,keys):
    R.animation_data.action=None; a=bpy.data.actions.new(n); R.animation_data.action=a
    if not a.slots: a.slots.new('OBJECT','Rig')
    R.animation_data.action_slot=a.slots[0]; last={}
    for f,fn in keys:
        fn()
        for b in P:
            q=b.matrix_basis.to_quaternion(); 
            if b.name in last and last[b.name].dot(q)<0: q=-q
            last[b.name]=q; b.rotation_mode='QUATERNION'; l=b.matrix_basis.translation.copy(); b.location=l; b.rotation_quaternion=q
        key(f)
    a.use_fake_user=True; KEEP.append(n)
def loose():
    archer(1); T=P['DEF-hand.R'].matrix.translation+Vector((-.07,.15,.0)); ik('DEF-upper_arm.R','DEF-forearm.R','DEF-hand.R',T,(-.55,.7,.12))
def namaste():
    reset(); 
    for s,x in(('L',1),('R',-1)): ik('DEF-upper_arm.'+s,'DEF-forearm.'+s,'DEF-hand.'+s,(x*.030,-.235,1.27),(x*1,.25,-.55)); hand('DEF-hand.'+s,(0,-.12,1))
    for s in('L','R'):
        for f in('index','middle','ring','pinky'):
            for k in('01','02','03'): P[f'DEF-f_{f}.{k}.{s}'].matrix_basis=Matrix()
    turn('DEF-head',(1,0,0),8)
clip('Bow_Draw',[(0,lambda:archer(0)),(5,lambda:archer(.25)),(12,lambda:archer(1))])
clip('Bow_Aim_Loop',[(0,lambda:archer(1)),(25,lambda:archer(1,.006)),(50,lambda:archer(1))])
clip('Bow_Release',[(0,lambda:archer(1)),(2,loose),(8,loose),(16,lambda:archer(0))])
clip('Namaste_Loop',[(0,namaste),(30,namaste)])
if '--test' in sys.argv:
    R2=R; M.hide_render=False; rend.setup((460,640))
    for i,(n,f,y,t,d) in enumerate([('Bow_Aim_Loop',0,40,(0,0,1.2),3.4),('Bow_Aim_Loop',0,-60,(0,0,1.2),3.4),('Bow_Draw',0,40,(0,0,1.2),3.4),('Bow_Release',4,0,(0,0,1.2),3.4),('Namaste_Loop',0,30,(0,0,1.2),3.4)]):
        use(n,f); rend.shot(f'/tmp/v{i}.png',t,d,y)
for a in list(bpy.data.actions):
    if a.name not in KEEP: bpy.data.actions.remove(a)
# a very small skinned mesh keeps the skeleton in the exported file
me=bpy.data.meshes.new('proxy'); n=len(R.data.bones); v=[]; 
for b in R.data.bones: h=b.head_local; v+= [h,h+Vector((.001,0,0)),h+Vector((0,.001,0))]
me.from_pydata(v,[],[(i*3,i*3+1,i*3+2) for i in range(n)]); o=bpy.data.objects.new('proxy',me); sc.collection.objects.link(o); o.parent=R; m=o.modifiers.new('a','ARMATURE'); m.object=R
for i,b in enumerate(R.data.bones): o.vertex_groups.new(name=b.name).add([i*3,i*3+1,i*3+2],1,'REPLACE')
bpy.data.objects.remove(M); R.animation_data.action=None
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); R.select_set(True)
bpy.ops.export_scene.gltf(filepath='/home/claude/game/assets/animations/humanoid.glb',use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_optimize_animation_size=True,export_force_sampling=True)
