import bpy,os,shutil,sys
def enable():
    p=bpy.utils.user_resource('EXTENSIONS',path='user_default',create=True); d=os.path.join(p,'mpfb')
    if not os.path.exists(d): shutil.copytree('/tmp/mpfb2/src/mpfb',d)
    r=bpy.ops.preferences.addon_enable(module='bl_ext.user_default.mpfb'); return r
if __name__=='__main__':
    print(enable()); from bl_ext.user_default.mpfb.services import LocationService; print(LocationService.get_user_data(), LocationService.get_mpfb_data())
