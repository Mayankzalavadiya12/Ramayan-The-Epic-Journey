class_name Soldier
extends CharacterBody3D
## A warrior of the vanara sena. Fights the nearest demon, and otherwise
## marches with the hero.

var model_name := "vanara"
var title := ""
var captain := false
## A colour laid over the model, to tell look-alikes apart.
var tint := Color(0, 0, 0, 0)
## Place in the ranks, seen from the hero.
var slot := Vector3.ZERO
var health: HealthComponent
var model: HumanoidModel

var _cooldown := 0.5
var _swing := 0.0
var _struck := true
var _victim: Enemy

func _ready() -> void:
	add_to_group("ally")
	add_to_group("character")
	add_to_group("actor")
	# The same layer as the player, so demon arrows can hit.
	collision_layer = 2
	collision_mask = 1 | 4
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.35
	shape.shape.height = 1.8
	shape.position.y = 0.9
	add_child(shape)
	model = load("res://scenes/characters/humanoid_model.tscn").instantiate()
	model.right_hand = load("res://assets/environments/mace.glb")
	model.character = load(WarCatalog.CHARACTER % model_name)
	add_child(model)
	model.global_rotation.y = PI
	paint(model, tint)
	health = HealthComponent.new()
	health.maximum = 190.0 if captain else 80.0
	health.regeneration = 2.0
	add_child(health)
	health.died.connect(_on_died)
	if not title.is_empty():
		var label := Label3D.new()
		label.text = title
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 2.25
		label.font_size = 40
		label.pixel_size = 0.004
		label.outline_size = 10
		label.modulate = Color(1.0, 0.86, 0.5)
		add_child(label)

static func paint(body: Node3D, color: Color) -> void:
	if color.a <= 0.0:
		return
	var coat := StandardMaterial3D.new()
	coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	coat.albedo_color = color
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = coat

func actor_name() -> String:
	return title if captain else "Vanara"

func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_swing -= delta
	velocity.y = -1.0 if is_on_floor() else velocity.y - 14.0 * delta
	var direction := Vector3.ZERO
	var speed := 0.0
	if GameManager.state == GameManager.State.PLAYING:
		var enemy := _nearest_enemy()
		var goal := Vector3.ZERO
		var reach := 1.0
		if enemy:
			goal = enemy.global_position
			reach = 1.6 + enemy.data.scale * 0.35
		elif is_instance_valid(GameManager.player):
			goal = GameManager.player.global_position + slot
		var to := (goal - global_position) * Vector3(1, 0, 1)
		if _swing > 0.0:
			if not _struck and _swing < 0.5:
				_strike(1.6)
		elif to.length() > reach:
			direction = Steering.avoid(self, to.normalized(), 1.6)
			speed = 3.8 if to.length() > 3.0 else 1.8
		elif enemy and _cooldown <= 0.0:
			_victim = enemy
			_struck = false
			_swing = 1.0
			_cooldown = randf_range(1.5, 2.3)
			model.action(&"Sword_Attack", 1.3)
		if enemy and to.length() <= reach:
			model.turn_to(to, 8.0 * delta)
		for other: Node3D in get_tree().get_nodes_in_group("ally"):
			var away := (global_position - other.global_position) * Vector3(1, 0, 1)
			if other != self and away.length() < 1.3 and away.length() > 0.01:
				direction += away.normalized() * 0.6
				speed = maxf(speed, 1.2)
	velocity.x = lerpf(velocity.x, direction.normalized().x * speed, 1.0 - exp(-8.0 * delta))
	velocity.z = lerpf(velocity.z, direction.normalized().z * speed, 1.0 - exp(-8.0 * delta))
	move_and_slide()
	var moving := Vector2(velocity.x, velocity.z).length()
	model.set_move(moving if moving > 0.25 else 0.0)
	if speed > 0.0:
		model.turn_to(direction, 8.0 * delta)

func _strike(extra_reach: float) -> void:
	_struck = true
	if not is_instance_valid(_victim) or _victim.state == Enemy.State.FALLEN:
		return
	if global_position.distance_to(_victim.global_position) > extra_reach + 0.9 + _victim.data.scale * 0.35:
		return
	AudioManager.play_at("swing", global_position, -8.0)
	# The hero must do most of the work against the great enemies.
	var damage := 14.0 if captain else 9.0
	_victim.take_hit(damage * (0.35 if _victim.data.boss else 1.0), _victim.global_position + Vector3.UP, self)

func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	var reach := 60.0
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		var distance := global_position.distance_to(enemy.global_position)
		if enemy is Enemy and enemy.visible and distance < reach:
			reach = distance
			best = enemy
	return best

func take_hit(amount: float, _from: Vector3, _source: Node = null, _data: ArrowData = null) -> void:
	if health.take(amount):
		model.flash()

func _on_died() -> void:
	remove_from_group("ally")
	remove_from_group("character")
	collision_layer = 0
	collision_mask = 1
	model.set_fallen(true)
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(model, "position:y", -1.2, 1.2)
	tween.tween_callback(queue_free)
