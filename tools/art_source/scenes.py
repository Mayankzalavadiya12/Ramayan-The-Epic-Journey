import os,re
class S:
    """tiny writer for Godot text scenes"""
    def __init__(s,root,typ,**k): s.ext=[];s.sub=[];s.nodes=[]; s.node(root,typ,None,**k)
    def res(s,path,typ):
        for i,(p,t) in enumerate(s.ext):
            if p==path: return f'ExtResource("{i+1}")'
        s.ext.append((path,typ)); return f'ExtResource("{len(s.ext)}")'
    def script(s,p): return s.res('res://scripts/'+p,'Script')
    def scene(s,p): return s.res('res://'+p,'PackedScene')
    def mat(s,n): return s.res(f'res://resources/materials/{n}.tres','Material')
    def subr(s,typ,**k): s.sub.append((typ,k)); return f'SubResource("{len(s.sub)}")'
    def node(s,name,typ,parent='.',inst=None,groups=None,**k): s.nodes.append((name,typ,parent,inst,groups,k)); return s
    def write(s,path):
        o=[f'[gd_scene format=3]\n']
        for i,(p,t) in enumerate(s.ext): o.append(f'[ext_resource type="{t}" path="{p}" id="{i+1}"]')
        o.append('')
        for i,(t,k) in enumerate(s.sub): o.append(f'[sub_resource type="{t}" id="{i+1}"]'); o+= [f'{a} = {b}' for a,b in k.items()]; o.append('')
        for n,t,p,inst,g,k in s.nodes:
            h=f'[node name="{n}"'+(f' type="{t}"' if t else '')+(f' parent="{p}"' if p else '')+(f' groups={g}' if g else '')+(f' instance={inst}' if inst else '')+']'
            o.append(h); o+=[f'{a.replace("__","/")} = {b}' for a,b in k.items()]; o.append('')
        os.makedirs(os.path.dirname(path),exist_ok=True); open(path,'w').write('\n'.join(o))
def V(*a): return f'Vector3({", ".join(map(str,a))})'
def T(x,y,z): return f'Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x}, {y}, {z})'
q=lambda t:'"'+t+'"'
# arrow
s=S('Arrow','Node3D'); s.nodes[0]=('Arrow','Node3D',None,None,None,dict(script=s.script('combat/arrow.gd')))
s.node('Model',None,inst=s.scene('assets/environments/arrow.glb'))
m=s.subr('QuadMesh',size='Vector2(0.09, 2.2)',material=s.mat('trail')); s.node('Trail','MeshInstance3D',transform=T(0,-1.3,0),cast_shadow=0,mesh=m)
s.node('Fire','Node3D',transform=T(0,.35,0)); m=s.subr('QuadMesh',size='Vector2(0.8, 0.8)',material=s.mat('glow_fire')); s.node('Glow','MeshInstance3D','Fire',cast_shadow=0,mesh=m); s.node('Light','OmniLight3D','Fire',light_color='Color(1, 0.55, 0.2, 1)',light_energy=2.0,omni_range=6.0)
s.write('scenes/combat/arrow.tscn')
# humanoid model scene
s=S('Model','Node3D'); s.nodes[0]=('Model','Node3D',None,None,None,dict(script=s.script('characters/humanoid_model.gd'))); s.write('scenes/characters/humanoid_model.tscn')
def capsule(s,r,h): return s.subr('CapsuleShape3D',radius=r,height=h)
# player
s=S('Player','CharacterBody3D'); s.nodes[0]=('Player','CharacterBody3D',None,None,'["player", "character"]',dict(collision_layer=2,collision_mask=5,floor_snap_length=.35,floor_max_angle=.87,script=s.script('player/player.gd')))
s.node('CollisionShape3D','CollisionShape3D',transform=T(0,.9,0),shape=capsule(s,.32,1.8)); s.node('Model',None,inst=s.scene('scenes/characters/humanoid_model.tscn'),has_bow='true')
s.node('CameraRig','Node3D',script=s.script('player/camera_rig.gd'),physics_interpolation_mode=2); s.node('SpringArm3D','SpringArm3D','CameraRig',shape=s.subr('SphereShape3D',radius=.18),spring_length=3.9,margin=.05,collision_mask=1); s.node('Camera3D','Camera3D','CameraRig/SpringArm3D',current='true',fov=62.0,near=.08,far=420.0)
s.node('Health','Node',script=s.script('combat/health_component.gd'),maximum=100.0,regeneration=4.0)
s.node('Stamina','Node',script=s.script('combat/resource_pool.gd'),refill=24.0,refill_delay=.9); s.node('Energy','Node',script=s.script('combat/resource_pool.gd'),refill=6.0,refill_delay=1.5)
arr=s.res('res://scripts/resources/arrow_data.gd','Script'); n=s.res('res://resources/arrows/normal.tres','Resource'); a=s.res('res://resources/arrows/agni.tres','Resource')
s.node('Bow','Node',script=s.script('player/bow_controller.gd'),arrows=f'Array[{arr}]([{n}, {a}])')
s.node('Interactor','Area3D',collision_layer=0,collision_mask=16,script=s.script('player/interactor.gd')); s.node('CollisionShape3D','CollisionShape3D','Interactor',transform=T(0,.9,0),shape=s.subr('SphereShape3D',radius=2.1))
s.write('scenes/player/player.tscn')
# enemy
s=S('Enemy','CharacterBody3D'); s.nodes[0]=('Enemy','CharacterBody3D',None,None,None,dict(collision_layer=4,collision_mask=7,script=s.script('enemies/enemy.gd')))
s.node('CollisionShape3D','CollisionShape3D',transform=T(0,.95,0),shape=capsule(s,.4,1.9)); s.node('Model',None,inst=s.scene('scenes/characters/humanoid_model.tscn')); s.node('Health','Node',script=s.script('combat/health_component.gd'))
s.node('Flames','Node3D',transform=T(0,1.1,0)); m=s.subr('QuadMesh',size='Vector2(1.7, 2.3)',material=s.mat('glow_fire')); s.node('Glow','MeshInstance3D','Flames',cast_shadow=0,mesh=m)
s.node('HealthBar','Node3D',transform=T(0,2.15,0))
for nm,c,w,p in(('Back','Color(0.05, 0.02, 0.02, 0.8)',.76,0),('Fill','Color(0.85, 0.2, 0.12, 1)',.7,1)):
    mt=s.subr('StandardMaterial3D',transparency=1,shading_mode=0,albedo_color=c,billboard_mode=1,billboard_keep_scale='true',no_depth_test='true',render_priority=p); s.node(nm,'MeshInstance3D','HealthBar',cast_shadow=0,mesh=s.subr('QuadMesh',size=f'Vector2({w}, {.10 if p==0 else .06})',material=mt))
s.write('scenes/enemies/enemy.tscn')
# npc
s=S('Npc','Node3D'); s.nodes[0]=('Npc','Node3D',None,None,None,dict(script=s.script('characters/npc.gd'))); s.node('Model',None,inst=s.scene('scenes/characters/humanoid_model.tscn'))
s.node('Talk','Area3D',script=s.script('world/interactable.gd')); s.node('CollisionShape3D','CollisionShape3D','Talk',transform=T(0,.9,0),shape=s.subr('SphereShape3D',radius=1.0))
s.node('Body','StaticBody3D',collision_layer=1,collision_mask=0); s.node('CollisionShape3D','CollisionShape3D','Body',transform=T(0,.9,0),shape=capsule(s,.32,1.8)); s.write('scenes/characters/npc.tscn')
# companion
s=S('Companion','CharacterBody3D'); s.nodes[0]=('Companion','CharacterBody3D',None,None,'["companion"]',dict(collision_layer=0,collision_mask=1,script=s.script('characters/companion.gd'))); s.node('CollisionShape3D','CollisionShape3D',transform=T(0,.9,0),shape=capsule(s,.3,1.8)); s.node('Model',None,inst=s.scene('scenes/characters/humanoid_model.tscn')); s.write('scenes/characters/companion.tscn')
for n,extra in(('lakshmana',dict(archer='true',side=1.5)),('sita',dict(side=-1.4,back=1.9))):
    s=S('X',None); 
    if n=='lakshmana': extra['arrow']=s.res('res://resources/arrows/normal.tres','Resource')
    s.nodes[0]=(n.capitalize(),None,None,s.scene('scenes/characters/companion.tscn'),None,dict(character=s.scene(f'assets/characters/{n}.glb'),**extra)); s.write(f'scenes/characters/{n}.tscn')
# collectibles
for n,prompt,item,model,h in(('firewood','Pick up firewood','wood','firewood',.3),('leaves','Pick up leaves','leaves','leaves',.2),('water_pot','Take the water pot','water','water_pot',.3),('flower_basket','Take the flowers','flowers','flower_basket',.3),('sarayu_pot','Take the Sarayu water','sarayu_water','water_pot',.3)):
    s=S('X','Area3D'); s.nodes[0]=(n.title().replace('_',''),'Area3D',None,None,None,dict(script=s.script('world/collectible.gd'),item_id='&'+q(item),prompt=q(prompt)))
    s.node('Model',None,inst=s.scene(f'assets/environments/{model}.glb')); s.node('CollisionShape3D','CollisionShape3D',transform=T(0,.6,0),shape=s.subr('SphereShape3D',radius=.8)); s.node('Glow','MeshInstance3D',transform=T(0,h+.15,0),cast_shadow=0,mesh=s.subr('QuadMesh',size='Vector2(1.7, 1.7)',material=s.mat('glow_gold'))); s.write(f'scenes/world/{n}.tscn')
# target, lamp
s=S('ArcheryTarget','StaticBody3D'); s.nodes[0]=('ArcheryTarget','StaticBody3D',None,None,None,dict(collision_layer=8,collision_mask=0,script=s.script('world/archery_target.gd'))); s.node('Model',None,inst=s.scene('assets/environments/target.glb')); s.node('CollisionShape3D','CollisionShape3D',transform='Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, 1.45, 0)',shape=s.subr('CylinderShape3D',radius=.68,height=.16)); s.write('scenes/world/archery_target.tscn')
s=S('SacredLamp','StaticBody3D'); s.nodes[0]=('SacredLamp','StaticBody3D',None,None,None,dict(collision_layer=9,collision_mask=0,script=s.script('world/sacred_lamp.gd'))); s.node('Model',None,inst=s.scene('assets/environments/lamp_stone.glb')); s.node('CollisionShape3D','CollisionShape3D',transform=T(0,1.35,0),shape=s.subr('CylinderShape3D',radius=.5,height=2.7)); s.node('Flame','Node3D',transform=T(0,2.55,0)); s.node('Glow','MeshInstance3D','Flame',cast_shadow=0,mesh=s.subr('QuadMesh',size='Vector2(2.6, 2.6)',material=s.mat('glow_fire'))); s.node('Light','OmniLight3D','Flame',light_color='Color(1, 0.6, 0.25, 1)',light_energy=3.0,omni_range=9.0); s.write('scenes/world/sacred_lamp.tscn')
# ---------- interface
def full(**k): return dict(layout_mode=3,anchors_preset=15,anchor_right=1.0,anchor_bottom=1.0,**k)
def at(ax0,ay0,ax1,ay1,l,t,r,b,**k): return dict(layout_mode=1,anchors_preset=-1,anchor_left=ax0,anchor_top=ay0,anchor_right=ax1,anchor_bottom=ay1,offset_left=l,offset_top=t,offset_right=r,offset_bottom=b,**k)
def lab(kind='',text='',**k): 
    d=dict(text=q(text)); 
    if kind: d['theme_type_variation']='&'+q(kind)
    d.update(k); return d
def panel(s,parent,name='Panel',w=560,margin=34):
    s.node('Center','CenterContainer',parent,**at(0,0,1,1,0,0,0,0)); P=(parent+'/' if parent!='.' else '')+'Center'
    s.node(name,'PanelContainer',P,layout_mode=2,custom_minimum_size=f'Vector2({w}, 0)'); s.node('Margin','MarginContainer',P+'/'+name,layout_mode=2,theme_override_constants__margin_left=margin,theme_override_constants__margin_right=margin,theme_override_constants__margin_top=margin-8,theme_override_constants__margin_bottom=margin-6)
    s.node('Box','VBoxContainer',P+'/'+name+'/Margin',layout_mode=2,theme_override_constants__separation=12); return P+'/'+name+'/Margin/Box'
def btn(s,parent,name,text): s.node(name,'Button',parent,layout_mode=2,custom_minimum_size='Vector2(320, 54)',text=q(text))
s=S('Settings','Control',**full(mouse_filter=0)); s.nodes[0]=('Settings','Control',None,None,None,full(script=s.script('ui/settings_panel.gd'))); B=panel(s,'.',w=680); s.node('Title','Label',B,layout_mode=2,**lab('Title','Settings',horizontal_alignment=1)); s.node('Rows','VBoxContainer',B,layout_mode=2); btn(s,B,'Back','Back'); s.write('scenes/ui/settings_panel.tscn')
s=S('PauseMenu','CanvasLayer'); s.nodes[0]=('PauseMenu','CanvasLayer',None,None,None,dict(layer=50,script=s.script('ui/pause_menu.gd'))); s.node('Root','Control',**full()); s.node('Shade','ColorRect','Root',color='Color(0.03, 0.015, 0.01, 0.62)',**at(0,0,1,1,0,0,0,0)); B=panel(s,'Root',w=460); s.node('Title','Label',B,layout_mode=2,**lab('Title','Paused',horizontal_alignment=1))
for n,t in(('Resume','Resume'),('Restart','Restart mission'),('Settings','Settings'),('Menu','Main menu')): btn(s,B,n,t)
s.node('Settings',None,'Root',inst=s.scene('scenes/ui/settings_panel.tscn'),visible='false',layout_mode=1); s.write('scenes/ui/pause_menu.tscn')
s=S('ChapterEnd','CanvasLayer'); s.nodes[0]=('ChapterEnd','CanvasLayer',None,None,None,dict(layer=40,script=s.script('ui/chapter_end.gd'))); s.node('Root','Control',**full()); s.node('Shade','ColorRect','Root',color='Color(0.03, 0.015, 0.01, 0.8)',**at(0,0,1,1,0,0,0,0)); s.node('Center','CenterContainer','Root',**at(0,0,1,1,0,0,0,0)); s.node('Box','VBoxContainer','Root/Center',layout_mode=2,theme_override_constants__separation=16)
B='Root/Center/Box'; s.node('Small','Label',B,layout_mode=2,**lab('Muted','Chapter complete',horizontal_alignment=1)); s.node('Title','Label',B,layout_mode=2,**lab('Title','',horizontal_alignment=1)); s.node('Text','Label',B,layout_mode=2,**lab('Subtitle','',horizontal_alignment=1)); btn(s,B,'Next','Next chapter'); btn(s,B,'Menu','Main menu'); s.write('scenes/ui/chapter_end.tscn')
s=S('DialogueBox','CanvasLayer'); s.nodes[0]=('DialogueBox','CanvasLayer',None,None,None,dict(layer=15,script=s.script('ui/dialogue_box.gd'))); s.node('Panel','PanelContainer',**at(.5,1,.5,1,-560,-218,560,-34)); s.node('Margin','MarginContainer','Panel',layout_mode=2,mouse_filter=2,theme_override_constants__margin_left=34,theme_override_constants__margin_right=34,theme_override_constants__margin_top=16,theme_override_constants__margin_bottom=16); s.node('Box','VBoxContainer','Panel/Margin',layout_mode=2,mouse_filter=2)
s.node('Speaker','Label','Panel/Margin/Box',layout_mode=2,**lab('Speaker')); s.node('Text','Label','Panel/Margin/Box',layout_mode=2,size_flags_vertical=3,autowrap_mode=3,**lab()); s.node('More','Label','Panel/Margin/Box',layout_mode=2,**lab('Muted','Continue',horizontal_alignment=2)); s.write('scenes/ui/dialogue_box.tscn')
s=S('ChapterCard','Button',custom_minimum_size='Vector2(330, 178)'); s.nodes[0]=('ChapterCard','Button',None,None,None,dict(custom_minimum_size='Vector2(334, 178)',script=s.script('ui/chapter_card.gd'))); s.node('Stripe','ColorRect',mouse_filter=2,color='Color(0.8, 0.6, 0.2, 1)',**at(0,0,0,1,0,6,7,-6)); s.node('Box','VBoxContainer',mouse_filter=2,**at(0,0,1,1,26,14,-16,-12))
s.node('Number','Label','Box',layout_mode=2,**lab('Muted')); s.node('Title','Label','Box',layout_mode=2,size_flags_vertical=3,autowrap_mode=3,theme_override_font_sizes__font_size=25,**lab('Heading')); s.node('Status','Label','Box',layout_mode=2,**lab('Muted')); s.write('scenes/ui/chapter_card.tscn')
# hud
s=S('Hud','CanvasLayer'); s.nodes[0]=('Hud','CanvasLayer',None,None,None,dict(layer=5,script=s.script('ui/hud.gd')))
s.node('Vignette','ColorRect',visible='false',mouse_filter=2,material=s.subr('ShaderMaterial',shader=s.res('res://shaders/vignette.gdshader','Shader')),**{k:v for k,v in full().items()})
s.node('Play','Control',mouse_filter=2,**full()); g=s.subr('Gradient',offsets='PackedFloat32Array(0, 0.45, 1)',colors='PackedColorArray(0.05, 0.025, 0.015, 0.62, 0.05, 0.025, 0.015, 0.42, 0.05, 0.025, 0.015, 0)'); s.node('Shade','TextureRect','Play',mouse_filter=2,texture=s.subr('GradientTexture2D',gradient=g,width=256,height=4),**at(0,0,0,0,0,0,620,236)); s.node('Bars','VBoxContainer','Play',mouse_filter=2,theme_override_constants__separation=7,**at(0,0,0,0,34,28,354,110))
for n,h,w in(('Health',20,310),('Stamina',12,250),('Energy',12,250)): s.node(n,'ProgressBar','Play/Bars',layout_mode=2,custom_minimum_size=f'Vector2({w}, {h})',size_flags_horizontal=0,mouse_filter=2,value=100.0,show_percentage='false')
s.node('Arrow','Label','Play',**at(0,0,0,0,34,98,300,130),**lab('MissionTitle','Arrow'))
s.node('Mission','VBoxContainer','Play',mouse_filter=2,theme_override_constants__separation=0,**at(0,0,0,0,34,146,560,230)); s.node('Title','Label','Play/Mission',layout_mode=2,**lab('MissionTitle')); s.node('Text','Label','Play/Mission',layout_mode=2,autowrap_mode=3,**lab())
s.node('Minimap','Control','Play',mouse_filter=2,script=s.script('ui/minimap.gd'),**at(1,0,1,0,-108,104,-108,104)); s.node('Crosshair','Control','Play',mouse_filter=2,visible='false',script=s.script('ui/crosshair.gd'),**at(.5,.5,.5,.5,0,0,0,0))
s.node('Prompt','Label','Play',**at(.5,1,.5,1,-300,-172,300,-136),**lab('MissionTitle','',horizontal_alignment=1)); s.node('Hint','Label','Play',**at(.5,0,.5,0,-400,190,400,226),**lab('Subtitle','',horizontal_alignment=1))
s.node('Marker','Control','Play',mouse_filter=2,**at(0,0,0,0,0,0,0,0)); s.node('Diamond','Polygon2D','Play/Marker',color='Color(1, 0.77, 0.28, 1)',polygon='PackedVector2Array(0, -13, 9, 0, 0, 13, -9, 0)'); s.node('Distance','Label','Play/Marker',**at(0,0,0,0,-60,14,60,44),**lab('Muted','',horizontal_alignment=1))
s.node('Boss','VBoxContainer','Play',mouse_filter=2,**at(.5,0,.5,0,-330,26,330,90)); s.node('Name','Label','Play/Boss',layout_mode=2,**lab('Heading','',horizontal_alignment=1)); s.node('Bar','ProgressBar','Play/Boss',layout_mode=2,custom_minimum_size='Vector2(0, 16)',show_percentage='false',mouse_filter=2)
s.node('Keys','Label','Play',**at(1,1,1,1,-760,-54,-28,-20),**lab('Muted','WASD move   Shift run   Space jump   Ctrl dodge   Hold left mouse: bow   Q arrow   Esc pause',horizontal_alignment=2,theme_override_font_sizes__font_size=16))
s.node('Banner','VBoxContainer',mouse_filter=2,**at(.5,.5,.5,.5,-600,-240,600,-120)); s.node('Small','Label','Banner',layout_mode=2,**lab('Muted','',horizontal_alignment=1)); s.node('Big','Label','Banner',layout_mode=2,**lab('Title','',horizontal_alignment=1))
s.node('Touch','Control',mouse_filter=2,visible='false',script=s.script('ui/touch_controls.gd'),**full())
s.node('Defeat','ColorRect',visible='false',color='Color(0.04, 0.015, 0.01, 0.72)',**full()); s.node('Text','Label','Defeat',**at(0,.5,1,.5,0,-60,0,60),**lab('Title','Rise again. Dharma needs you.',horizontal_alignment=1,vertical_alignment=1)); s.write('scenes/ui/hud.tscn')
# main menu interface (the 3D background is added by the level builder)
s=S('UI','CanvasLayer'); g=s.subr('Gradient',offsets='PackedFloat32Array(0, 1)',colors='PackedColorArray(0.05, 0.02, 0.012, 0.86, 0.05, 0.02, 0.012, 0)'); s.node('Shade','TextureRect',mouse_filter=2,texture=s.subr('GradientTexture2D',gradient=g,width=256,height=4),**at(0,0,.62,1,0,0,0,0))
s.node('Title','Control',mouse_filter=2,**full()); s.node('Hindi','Label','Title',**at(0,0,0,0,92,62,900,120),**lab('Heading','रामायण')); s.node('Name','Label','Title',**at(0,0,0,0,86,96,900,230),**lab('Logo','Ramayan')); s.node('Sub','Label','Title',**at(0,0,0,0,94,222,900,262),**lab('Subtitle','The Epic Journey'))
s.node('Buttons','VBoxContainer','Title',theme_override_constants__separation=12,**at(0,0,0,0,92,330,432,740))
for n,t in(('Continue','Continue'),('NewGame','New game'),('Chapters','Chapters'),('Settings','Settings'),('Credits','Credits'),('Quit','Quit')): btn(s,'Title/Buttons',n,t)
s.node('Version','Label','Title',**at(1,1,1,1,-420,-48,-26,-16),**lab('Muted','Prototype 0.1',horizontal_alignment=2))
s.node('Chapters','Control',visible='false',**full()); s.node('Shade','ColorRect','Chapters',mouse_filter=2,color='Color(0.05, 0.02, 0.012, 0.84)',**at(0,0,1,1,0,0,0,0)); s.node('Center','CenterContainer','Chapters',**at(0,0,1,1,0,0,0,0)); s.node('Box','VBoxContainer','Chapters/Center',layout_mode=2,theme_override_constants__separation=22); s.node('Title','Label','Chapters/Center/Box',layout_mode=2,**lab('Title','Choose a chapter',horizontal_alignment=1)); s.node('Grid','GridContainer','Chapters/Center/Box',layout_mode=2,columns=4,theme_override_constants__h_separation=16,theme_override_constants__v_separation=16); s.node('Back','Button','Chapters/Center/Box',layout_mode=2,size_flags_horizontal=4,custom_minimum_size='Vector2(240, 54)',text=q('Back'))
s.node('Credits','Control',visible='false',**full()); B=panel(s,'Credits',w=860); s.node('Title','Label',B,layout_mode=2,**lab('Title','Credits',horizontal_alignment=1))
s.node('Text','Label',B,layout_mode=2,horizontal_alignment=1,autowrap_mode=3,text=q('Story: based on the Valmiki Ramayana\\n\\nGame, character models, scenery, music and sounds: made for this project\\n\\nMovement animations: Universal Animation Library by Quaternius (CC0)\\nBow and namaste animations: made for this project\\n\\nFonts: Yatra One and Mukta (SIL Open Font License)\\nEngine: Godot Engine (MIT License)')); btn(s,B,'Back','Back')
s.node('Confirm','Control',visible='false',**full()); B=panel(s,'Confirm',w=560); s.node('Title','Label',B,layout_mode=2,**lab('Heading','Start again?',horizontal_alignment=1)); s.node('Text','Label',B,layout_mode=2,**lab('','Your saved progress will be replaced.',horizontal_alignment=1)); btn(s,B,'Yes','Start a new game'); btn(s,B,'No','Keep my progress')
s.node('Settings',None,inst=s.scene('scenes/ui/settings_panel.tscn'),visible='false'); s.write('scenes/main_menu/menu_ui.tscn')
