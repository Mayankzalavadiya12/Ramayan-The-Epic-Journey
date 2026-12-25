class_name Companion
extends CharacterBody3D
## Lakshmana or Sita: walks with the player. Lakshmana also shoots at demons.

const ARROW_SCENE := preload("res://scenes/combat/arrow.tscn")

@export var display_name := "Sita"
@export var character: PackedScene
@export var side := 1.4
@export var back := 1.6
@export var archer := false
@export var arrow: ArrowData
@export var shot_strength := 0.15

var _cooldown := 2.0
var _shooting := 0.0
var _speed := 0.0

@onready var model: HumanoidModel = $Model

func _ready() -> void:
	model.has_bow = archer
	model.character = character
	add_to_group("actor")

func actor_name() -> String:
	return display_name

func _physics_process(delta: float) -> void:
	var player := GameManager.player
	if not is_instance_valid(player) or not is_visible_in_tree():
		return
	var facing := player.model.global_basis.z
	var danger := _nearest_enemy(18.0) != null
	# In a fight, the archer spreads out and Sita stays well behind.
	var gap := back if not danger else (back + 0.6 if archer else 7.0)
	var goal := player.global_position - facing * gap + facing.cross(Vector3.UP) * side * (1.9 if danger and archer else 1.0)
	var to := (goal - global_position) * Vector3(1, 0, 1)
	var distance := to.length()
	if distance > 26.0 or global_position.y < -10.0:
		global_position = goal + Vector3.UP * 0.6
		return
	var wanted := 0.0
	if distance > (2.2 if danger else 1.3) and _shooting <= 0.0:
		wanted = 7.2 if distance > 7.0 else (4.9 if distance > 2.6 else 1.8)
	if GameManager.state == GameManager.State.DIALOGUE and distance < 6.0:
		wanted = 0.0 # Stand still while people talk.
	_speed = lerpf(_speed, wanted, 1.0 - exp(-8.0 * delta))
	var direction := Steering.avoid(self, to.normalized(), 1.6)
	velocity.x = direction.x * _speed
	velocity.z = direction.z * _speed
	velocity.y = -1.0 if is_on_floor() else velocity.y - 14.0 * delta
	move_and_slide()
	model.set_move(_speed if _speed > 0.25 else 0.0)
	if _speed > 0.4:
		model.turn_to(direction, 9.0 * delta)
	if archer:
		_fight(delta)

func _fight(delta: float) -> void:
	_cooldown -= delta
	_shooting -= delta
	if _shooting <= 0.0 and model.bow.pull > 0.0:
		model.bow.pull = 0.0
	if _shooting < -0.4:
		model.stop_aim()
	if not GameManager.can_play():
		return
	var enemy := _nearest_enemy(24.0)
	if enemy == null:
		return
	if _shooting > 0.0:
		model.turn_to(enemy.global_position - global_position, 12.0 * delta)
		model.bow.pull = minf(model.bow.pull + delta * 1.5, 1.0)
		if _shooting - delta <= 0.0:
			_shoot(enemy)
	elif _cooldown <= 0.0:
		_cooldown = randf_range(2.6, 3.8)
		_shooting = 0.8
		model.start_aim()

func _shoot(enemy: Node3D) -> void:
	model.release_bow()
	model.bow.pull = 0.0
	AudioManager.play_at("bow_release", global_position, -6.0)
	var from := model.bow.global_position
	var shot: Arrow = ARROW_SCENE.instantiate()
	get_parent().add_child(shot)
	shot.mask = 1 | 4
	shot.launch(from, (enemy.global_position + Vector3.UP * 1.25 - from).normalized(), shot_strength, arrow, self)

func _nearest_enemy(reach: float) -> Node3D:
	var best: Node3D = null
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		var distance := global_position.distance_to(enemy.global_position)
		if distance < reach:
			reach = distance
			best = enemy
	return best
