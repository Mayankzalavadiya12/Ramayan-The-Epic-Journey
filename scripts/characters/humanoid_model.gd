class_name HumanoidModel
extends Node3D
## Shows a character and plays its animations. All humans and demons share the
## same skeleton, so one animation file works for everyone.
## The model faces +Z. Turn this node to turn the character.

const ANIMATIONS := preload("res://assets/animations/humanoid.glb")
const UPPER_BODY: PackedStringArray = ["spine", "neck", "head", "shoulder", "arm", "hand", "f_", "thumb"]
## Real ground speed of each clip, in metres per second.
const CLIP_SPEEDS := {&"Walk": 1.05, &"Jog_Fwd": 5.4, &"Sprint": 8.2}

@export var character: PackedScene:
	set(value):
		character = value
		if is_node_ready():
			rebuild()
@export var idle_clip: StringName = &"Idle"
@export var right_hand: PackedScene
@export var hold_upright := false
@export var has_bow := false

var skeleton: Skeleton3D
var bow: BowVisual
var aim_pitch := 0.0
## Moves the hands as in a conversation.
var talking := false
## How far the mouth is open, from 0 to 1.
var mouth := 0.0

var _tree: AnimationTree
var _action: AnimationNodeAnimation
var _pitch: AimPitchModifier
var _jaw: JawModifier
var _tail: TailModifier
var _aim_weight := 0.0
var _talk_weight := 0.0
var _aiming := false
var _flash := 0.0
var _meshes: Array[MeshInstance3D] = []
static var _library: AnimationLibrary

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_meshes.clear()
	bow = null
	if character == null:
		return
	var body: Node3D = character.instantiate()
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(mesh)
	var player := AnimationPlayer.new()
	body.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library(&"", _shared_library())
	_tree = AnimationTree.new()
	_tree.tree_root = _build_tree()
	body.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(player)
	_tree.active = true
	_pitch = AimPitchModifier.new()
	skeleton.add_child(_pitch)
	if idle_clip == &"Death01":
		skeleton.add_child(HeadLift.new())
	_jaw = JawModifier.new()
	skeleton.add_child(_jaw)
	_tail = null
	if skeleton.find_bone("DEF-tail1") >= 0:
		_tail = TailModifier.new()
		skeleton.add_child(_tail)
	if has_bow:
		bow = BowVisual.new()
		_attach(&"DEF-hand.L", bow)
		bow.setup(self)
	if right_hand:
		var item: Node3D = right_hand.instantiate()
		# A tool sticks out on the thumb side. A spear or staff stands upright.
		var grip := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1)) if hold_upright else BowVisual.GRIP
		item.transform = Transform3D(grip, Vector3(0, 0.1, 0))
		_attach(&"DEF-hand.R", item)

func _attach(bone: StringName, item: Node3D) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	attachment.add_child(item)

static func _shared_library() -> AnimationLibrary:
	if _library:
		return _library
	var scene := ANIMATIONS.instantiate()
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	_library = AnimationLibrary.new()
	for clip in player.get_animation_list():
		var animation: Animation = player.get_animation(clip).duplicate()
		if clip.contains("Idle"):
			animation.loop_mode = Animation.LOOP_LINEAR
		_library.add_animation(clip, animation)
	scene.free()
	return _library

func _clip(clip: StringName) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	return node

func _switch(names: PackedStringArray, fade: float) -> AnimationNodeTransition:
	var node := AnimationNodeTransition.new()
	node.xfade_time = fade
	node.input_count = names.size()
	for i in names.size():
		node.set("input_%d/name" % i, names[i])
		node.set("input_%d/reset" % i, true)
	return node

func _build_tree() -> AnimationNodeBlendTree:
	var tree := AnimationNodeBlendTree.new()
	var move := AnimationNodeBlendSpace1D.new()
	move.min_space = 0.0
	move.max_space = 8.2
	move.sync = true
	move.add_blend_point(_clip(idle_clip), 0.0, -1, &"idle")
	for clip: StringName in CLIP_SPEEDS:
		move.add_blend_point(_clip(clip), CLIP_SPEEDS[clip], -1, clip)
	tree.add_node(&"Move", move)
	tree.add_node(&"MoveSpeed", AnimationNodeTimeScale.new())
	tree.connect_node(&"MoveSpeed", 0, &"Move")
	tree.add_node(&"Fall", _clip(&"Jump"))
	tree.add_node(&"Ground", _switch(["ground", "air"], 0.18))
	tree.connect_node(&"Ground", 0, &"MoveSpeed")
	tree.connect_node(&"Ground", 1, &"Fall")

	# The bow uses only the upper body, so the legs can keep walking.
	tree.add_node(&"Draw", _clip(&"Bow_Draw"))
	tree.add_node(&"Hold", _clip(&"Bow_Aim"))
	tree.add_node(&"Release", _clip(&"Bow_Release"))
	tree.add_node(&"Bow", _switch(["draw", "hold", "release"], 0.06))
	tree.connect_node(&"Bow", 0, &"Draw")
	tree.connect_node(&"Bow", 1, &"Hold")
	tree.connect_node(&"Bow", 2, &"Release")
	var aim := AnimationNodeBlend2.new()
	aim.filter_enabled = true
	var talk := AnimationNodeBlend2.new()
	talk.filter_enabled = true
	var prefix := _track_prefix()
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		for part in UPPER_BODY:
			if bone.contains(part):
				aim.set_filter_path(NodePath(prefix + bone), true)
				# The hand with the bow stays still.
				if not (has_bow and bone.ends_with(".L")):
					talk.set_filter_path(NodePath(prefix + bone), true)
				break
	tree.add_node(&"Aim", aim)
	tree.add_node(&"TalkClip", _clip(&"Idle_Talking"))
	tree.add_node(&"Talk", talk)
	tree.connect_node(&"Talk", 0, &"Ground")
	tree.connect_node(&"Talk", 1, &"TalkClip")
	tree.connect_node(&"Aim", 0, &"Talk")
	tree.connect_node(&"Aim", 1, &"Bow")

	_action = _clip(&"Hit_Chest")
	tree.add_node(&"ActionClip", _action)
	tree.add_node(&"ActionSpeed", AnimationNodeTimeScale.new())
	tree.connect_node(&"ActionSpeed", 0, &"ActionClip")
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = 0.08
	shot.fadeout_time = 0.18
	tree.add_node(&"Action", shot)
	tree.connect_node(&"Action", 0, &"Aim")
	tree.connect_node(&"Action", 1, &"ActionSpeed")

	tree.add_node(&"Fallen", _clip(&"Death01"))
	tree.add_node(&"Life", _switch(["alive", "fallen"], 0.15))
	tree.connect_node(&"Life", 0, &"Action")
	tree.connect_node(&"Life", 1, &"Fallen")
	tree.connect_node(&"output", 0, &"Life")
	return tree

func _track_prefix() -> String:
	var library := _shared_library()
	var animation := library.get_animation(&"Bow_Aim")
	return String(animation.track_get_path(0)).get_slice(":", 0) + ":"

func set_move(speed: float) -> void:
	_tree.set("parameters/Move/blend_position", speed)
	if _tail:
		_tail.speed = speed
	# Below walking pace the clip itself is slowed down.
	_tree.set("parameters/MoveSpeed/scale", 1.0)

func set_grounded(value: bool) -> void:
	_request("Ground", "ground" if value else "air")

func start_aim() -> void:
	_aiming = true
	_tree.set("parameters/Bow/transition_request", "draw")

func hold_aim() -> void:
	_tree.set("parameters/Bow/transition_request", "hold")

func release_bow() -> void:
	_tree.set("parameters/Bow/transition_request", "release")

func stop_aim() -> void:
	_aiming = false

func action(clip: StringName, speed := 1.0) -> void:
	_action.animation = clip
	_tree.set("parameters/ActionSpeed/scale", speed)
	_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func clip_length(clip: StringName) -> float:
	return _shared_library().get_animation(clip).length

func set_fallen(value: bool) -> void:
	_request("Life", "fallen" if value else "alive")

func _request(node: String, input: String) -> void:
	if _tree.get("parameters/%s/current_state" % node) != input:
		_tree.set("parameters/%s/transition_request" % node, input)

func flash() -> void:
	_flash = 1.0

func bone_position(bone: StringName) -> Vector3:
	var index := skeleton.find_bone(bone)
	return skeleton.global_transform * skeleton.get_bone_global_pose(index).origin

func turn_to(direction: Vector3, weight: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(direction.x, direction.z), clampf(weight, 0.0, 1.0))

func _process(delta: float) -> void:
	if _tree == null:
		return
	_aim_weight = move_toward(_aim_weight, 1.0 if _aiming else 0.0, delta * 7.0)
	_tree.set("parameters/Aim/blend_amount", _aim_weight)
	_pitch.pitch = aim_pitch * _aim_weight
	_talk_weight = move_toward(_talk_weight, 0.85 if talking and idle_clip != &"Death01" else 0.0, delta * 2.6)
	_tree.set("parameters/Talk/blend_amount", _talk_weight)
	_jaw.open = mouth
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		for mesh in _meshes:
			mesh.set_instance_shader_parameter(&"flash", _flash)
