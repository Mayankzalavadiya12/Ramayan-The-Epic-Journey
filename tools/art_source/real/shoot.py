import sys; sys.path[:0]=['/home/claude/mh','/home/claude/art']; import real,rend,bpy,importlib; from cast_real import CAST; from PIL import Image
n=sys.argv[1]; mode=sys.argv[2]
C,R=real.build(n,CAST[n]); real.fix_lathe_uv(C); ob=real.to_object(n,C,R); t=sum(len(p.vertices)-2 for p in ob.data.polygons); print('TRIS',n,t,len(ob.data.vertices)); by={}
for p in ob.data.polygons: k=ob.data.materials[p.material_index].name; by[k]=by.get(k,0)+len(p.vertices)-2
print(by)
real.export(ob,R,f'{real.OUT}/{n}.glb')
if mode!='x':
    bpy.ops.wm.save_as_mainfile(filepath=f'/tmp/{n}.blend')
