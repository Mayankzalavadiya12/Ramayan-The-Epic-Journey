class_name Watchman
extends Node3D
## A guard who walks a beat in Lanka. If he sees Hanuman, the search starts again.

const REACH := 9.0
const HALF_ANGLE := 0.66
const NOTICE := 0.7

@export var character: PackedScene
@export var beat_end := Vector3.ZERO
@export var back_to: NodePath

var _model: HumanoidModel
var _cone: MeshInstance3D
var _paint: StandardMaterial3D
var _start := Vector3.ZERO
var _time := 0.0
var _seen := 0.0
var _caught := false

func _ready() -> void:
	_start = position
	_model = load("res://scenes/characters/humanoid_model.tscn").instantiate()
	_model.character = character
	_model.right_hand = load("res://assets/environments/spear.glb")
	_model.hold_upright = true
	add_child(_model)
	# The ground he watches, drawn as a fan.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := lerpf(-HALF_ANGLE, HALF_ANGLE, i / 12.0)
		var b := lerpf(-HALF_ANGLE, HALF_ANGLE, (i + 1) / 12.0)
		for point: Vector3 in [Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * REACH, Vector3(sin(b), 0, cos(b)) * REACH]:
			tool.add_vertex(point)
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(_paint)
	_cone = MeshInstance3D.new()
	_cone.mesh = tool.commit()
	_cone.position.y = 0.25
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(_cone)

func _physics_process(delta: float) -> void:
	var player := GameManager.player
	if not is_instance_valid(player) or not GameManager.can_play() or _caught:
		_model.set_move(0.0)
		return
	_time += delta
	# Walk there, wait and look, walk back.
	var way := beat_end - _start
	var walk := maxf(way.length() / 1.4, 0.1)
	var t := fposmod(_time, (walk + 2.0) * 2.0)
	var back := t >= walk + 2.0
	var part := clampf(fposmod(t, walk + 2.0) / walk, 0.0, 1.0)
	position = _start + way * (1.0 - part if back else part)
	var walking := part < 1.0 and way.length() > 0.2
	_model.set_move(1.4 if walking else 0.0)
	if way.length() > 0.2:
		var heading := -way if back else way
		_model.turn_to(heading, 4.0 * delta)
	var to := (player.global_position - global_position) * Vector3(1, 0, 1)
	var front := _model.global_basis.z.normalized()
	var sees := to.length() < REACH and front.angle_to(to.normalized()) < HALF_ANGLE and _clear(player)
	_seen = clampf(_seen + (delta if sees else -delta), 0.0, NOTICE)
	_paint.albedo_color = Color(1.0, 0.85, 0.3, 0.16).lerp(Color(1.0, 0.15, 0.1, 0.45), _seen / NOTICE)
	if _seen >= NOTICE:
		_catch(player)

func _clear(player: Player) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, player.global_position + Vector3.UP * 0.5, 1)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _catch(player: Player) -> void:
	_caught = true
	AudioManager.play("growl", -4.0)
	EventBus.hint.emit("A guard saw you! Stay out of the light on the ground.")
	var back := get_node(back_to) as Node3D
	await SceneLoader.blink(func() -> void: player.place(back.global_transform))
	_seen = 0.0
	_caught = false
