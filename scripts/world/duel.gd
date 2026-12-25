class_name Duel
extends Node3D
## Vali and Sugriva fight. When it is playable, Lord Rama must hit Vali.
## Sugriva wears a garland, and nothing happens to him.

@export var vali: PackedScene
@export var sugriva: PackedScene
@export var playable := false
@export var target_id: StringName = &"vali"
@export var vali_size := 1.06

var _vali: HumanoidModel
var _sugriva: HumanoidModel
var _bodies: Array[DuelBody] = []
var _angle := 0.0
var _spin := 0.55
var _gap := 2.6
var _wanted := 2.6
var _next := 1.0
var _over := false

func _ready() -> void:
	_vali = _fighter(vali, vali_size)
	_sugriva = _fighter(sugriva, 1.0)
	if playable:
		add_to_group("target")
		_bodies = [_body(_on_vali_hit), _body(_on_sugriva_hit)]
		_bodies[0].add_to_group("arrow_goal")
	_pose(0.0)

func _fighter(who: PackedScene, grow: float) -> HumanoidModel:
	var model: HumanoidModel = load("res://scenes/characters/humanoid_model.tscn").instantiate()
	model.character = who
	model.scale = Vector3.ONE * grow
	add_child(model)
	return model

func _body(answer: Callable) -> DuelBody:
	var body := DuelBody.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.hit.connect(answer)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.5
	shape.shape.height = 2.0
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)
	return body

func _physics_process(delta: float) -> void:
	if _over or not is_visible_in_tree():
		return
	_next -= delta
	if _next <= 0.0:
		_strike()
	_gap = lerpf(_gap, _wanted, 1.0 - exp(-5.0 * delta))
	_angle += _spin * delta
	_pose(absf(_spin) * _gap)

func _pose(speed: float) -> void:
	var side := Vector3(sin(_angle), 0, cos(_angle)) * _gap * 0.5
	_vali.position = side
	_sugriva.position = -side
	_vali.rotation.y = atan2(-side.x, -side.z)
	_sugriva.rotation.y = atan2(side.x, side.z)
	_vali.set_move(speed)
	_sugriva.set_move(speed)
	for i in _bodies.size():
		_bodies[i].position = side if i == 0 else -side

func _strike() -> void:
	_next = randf_range(0.9, 1.7)
	var closing := _wanted > 1.8
	_wanted = 1.35 if closing else randf_range(2.4, 3.2)
	if not closing:
		_spin = randf_range(0.35, 1.0) * (1.0 if randf() < 0.5 else -1.0)
		return
	var first := randf() < 0.6
	var one := _vali if first else _sugriva
	var other := _sugriva if first else _vali
	one.action([&"Punch_Cross", &"Punch_Jab", &"Sword_Attack"].pick_random(), 1.3)
	await get_tree().create_timer(0.38).timeout
	if _over or not is_visible_in_tree():
		return
	other.action(&"Hit_Chest", 1.2)
	AudioManager.play_at("arrow_hit", global_position, -2.0, 0.55)
	if randf() < 0.35:
		AudioManager.play_at("growl", global_position, -6.0, 0.9)

func _on_vali_hit(source: Node) -> void:
	if _over or not source is Player:
		return
	_over = true
	remove_from_group("target")
	_bodies[0].remove_from_group("arrow_goal")
	_vali.set_move(0.0)
	_sugriva.set_move(0.0)
	_vali.flash()
	_vali.set_fallen(true)
	AudioManager.play_at("roar", global_position, 2.0, 0.8)
	await get_tree().create_timer(2.4).timeout
	EventBus.progress.emit(&"hit", target_id)

func _on_sugriva_hit(source: Node) -> void:
	if not _over and source is Player:
		EventBus.hint.emit("That is Sugriva! He wears the garland.")
