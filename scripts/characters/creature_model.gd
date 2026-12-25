class_name CreatureModel
extends Node3D
## Shows an animal that has its own skeleton and clips, such as Jatayu or the
## golden deer. It can be used wherever a person's model is used, so animals can
## also speak. The model faces +Z.

@export var character: PackedScene:
	set(value):
		character = value
		if is_node_ready():
			rebuild()
@export var idle_clip: StringName = &"Idle"

var right_hand: PackedScene # Animals carry nothing. Here so that Npc can treat everyone alike.
var hold_upright := false
var has_bow := false
var talking := false
var mouth := 0.0
var skeleton: Skeleton3D
var _player: AnimationPlayer
var _jaw: JawModifier

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_player = null
	if character == null:
		return
	var body: Node3D = character.instantiate()
	add_child(body)
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	_player = body.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in _player.get_animation_list():
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_jaw = JawModifier.new()
	_jaw.bone = &"jaw"
	_jaw.angle = 0.34
	skeleton.add_child(_jaw)
	play(idle_clip, 1.0, 0.0)

func play(clip: StringName, speed := 1.0, fade := 0.25) -> void:
	idle_clip = clip
	if _player and _player.has_animation(clip):
		_player.play(clip, fade, speed)

func action(clip: StringName, speed := 1.0) -> void:
	play(clip, speed)

func set_move(speed: float) -> void:
	if _player == null or not _player.has_animation(&"Run"):
		return
	if speed < 0.3:
		play(&"Idle")
	elif speed < 3.0:
		play(&"Walk", speed / 1.4)
	else:
		play(&"Run", clampf(speed / 9.0, 0.7, 1.4))

func bone_position(bone: StringName) -> Vector3:
	var index := skeleton.find_bone(String(bone).trim_prefix("DEF-"))
	return skeleton.global_transform * skeleton.get_bone_global_pose(maxi(index, 0)).origin

func turn_to(direction: Vector3, weight: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		global_rotation.y = lerp_angle(global_rotation.y, atan2(direction.x, direction.z), clampf(weight, 0.0, 1.0))

func _process(_delta: float) -> void:
	if _jaw:
		_jaw.open = mouth
