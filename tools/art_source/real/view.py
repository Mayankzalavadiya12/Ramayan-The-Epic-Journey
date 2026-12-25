import sys; sys.path[:0]=['/home/claude/mh','/home/claude/art']; import bpy,rend; from PIL import Image
n,mode,out=sys.argv[1:4]; bpy.ops.wm.open_mainfile(filepath=f'/tmp/{n}.blend'); R=bpy.data.objects['Rig']
bpy.ops.import_scene.gltf(filepath='/home/claude/game/assets/animations/humanoid.glb'); 
[bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.name not in('Rig',n)]
def pose(a,f): 
    a=bpy.data.actions[a]; R.animation_data_create(); R.animation_data.action=a; R.animation_data.action_slot=a.slots[0]; bpy.context.scene.frame_set(f)
OPEN=float(sys.argv[4]) if len(sys.argv)>4 else .2
res=(460,640)
S={'m':[('Idle_Loop',0,(0,-.05,1.60),.62,0),('Idle_Loop',0,(0,-.05,1.60),.62,50)],
 'q':[('Idle_Loop',0,(0,0,.95),3.6,20),('Idle_Loop',0,(0,-.05,1.60),.95,12)],
 'i':[('Idle_Loop',0,(0,0,.95),5,15),('Idle_Loop',0,(0,0,.95),5,165),('Idle_Loop',0,(0,0,1.68),1.15,0),('Idle_Loop',0,(0,0,1.68),1.15,45),('Idle_Loop',0,(0,0,1.2),2.4,-25)],
 'p':[('Jog_Fwd_Loop',5,(0,0,.95),5,60),('Sprint_Loop',4,(0,0,.95),5,-40),('Sword_Attack',8,(0,0,1.),5,20),('Roll',14,(0,0,.6),5,60),('Walk_Loop',6,(0,0,.95),5,20)],
 'f':[('Idle_Loop',0,(0,-.05,1.66),.85,0),('Idle_Loop',0,(0,-.05,1.66),.85,38)]}[mode]
if mode=='m': res=(600,600)
if mode=='q': res=(320,480)
if mode=='f': res=(900,1000)
rend.setup(res); bpy.context.scene.cycles.samples=24; ims=[]
import math,mathutils
for i,(a,f,t,d,y) in enumerate(S):
    pose(a,f)
    if mode=='m': jb=R.pose.bones['DEF-jaw']; jb.rotation_mode='QUATERNION'; bpy.context.view_layer.update(); hx=(R.pose.bones['DEF-head'].matrix.to_3x3()@mathutils.Vector((1,0,0))).normalized(); M=jb.matrix.copy(); p=M.translation.copy(); jb.matrix=mathutils.Matrix.Translation(p)@mathutils.Matrix.Rotation(OPEN,4,hx)@mathutils.Matrix.Translation(-p)@M; bpy.context.view_layer.update()
    pass; rend.shot(f'/tmp/s{i}.png',t,d,y,4); ims.append(Image.open(f'/tmp/s{i}.png'))
o=Image.new('RGB',(res[0]*len(ims),res[1])); [o.paste(x,(res[0]*i,0)) for i,x in enumerate(ims)]; o.save(out)
