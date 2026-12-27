class_name Enemy
extends CharacterBody3D
## A demon. Patrols, notices the player, chases, attacks, and can be a boss.

signal defeated(enemy: Enemy)

enum State { PATROL, CHASE, ATTACK, HURT, CHARGE, FALLEN }

const ARROW_SCENE := preload("res://scenes/combat/arrow.tscn")
const GRAVITY := 14.0
const HEAD_HEIGHT := 1.52

@export var data: EnemyData
@export var arrow: ArrowData
## Starts chasing at once, without having to see the player first.
@export var alert := false

var state := State.PATROL
var _timer := 0.0
var _cooldown := 1.0
var _home := Vector3.ZERO
var _patrol_goal := Vector3.ZERO
var _struck := false
var _burn := 0.0
var _burn_tick := 0.0
var _charge_direction := Vector3.ZERO
var _charge_wait := 7.0
var _shove := 0.0
var _soak := 0.0
var _told := false
var _dodge_wait := 1.5
var _sidestep := 0.0
var _sidestep_way := Vector3.ZERO
## Grows when a war-hardened foe is badly hurt.
var _haste := 1.0

@onready var model: HumanoidModel = $Model
@onready var health: HealthComponent = $Health
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var flames: Node3D = $Flames
@onready var bar: Node3D = $HealthBar

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("character")
	add_to_group("actor")
	model.right_hand = data.weapon
	model.has_bow = data.ranged
	model.character = data.model
	model.scale = Vector3.ONE * data.scale
	bar.position.y = 2.15 * data.scale
	bar.visible = false
	health.setup(data.health)
	health.died.connect(_on_died)
	health.changed.connect(_on_health_changed)
	flames.visible = false
	_home = global_position
	_patrol_goal = _home
	_cooldown = randf_range(0.4, 1.6)
	if data.guard >= 0.5:
		_make_shield()
	if data.boss:
		EventBus.boss_engaged.emit(data.display_name, health)
	if alert:
		state = State.CHASE

func actor_name() -> String:
	return data.display_name

func _physics_process(delta: float) -> void:
	_timer -= delta
	_cooldown -= delta * (0.35 if _soak > 0.0 else 1.0)
	_soak -= delta
	_shove -= delta
	velocity.y = -1.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_update_burn(delta)
	var player := GameManager.player
	var ready := is_instance_valid(player) and GameManager.state == GameManager.State.PLAYING
	var foe: CharacterBody3D = _pick_target(player) if is_instance_valid(player) else null
	if _shove > 0.0:
		move_and_slide()
		return
	match state:
		State.PATROL: _patrol(delta, foe if ready else null)
		State.CHASE: _chase(delta, foe if ready else null)
		State.ATTACK: _attack(delta, foe)
		State.CHARGE: _charge(delta, foe)
		State.HURT, State.FALLEN:
			_slow(delta)
			if state == State.HURT and _timer <= 0.0:
				state = State.CHASE
	if data.dodge > 0.0 and ready:
		_evade(delta, player)
	if _soak > 0.0:
		velocity.x *= 0.55
		velocity.z *= 0.55
	move_and_slide()
	model.set_move(Vector2(velocity.x, velocity.z).length() / data.scale)
	if global_position.y < -20.0:
		health.take(9999.0)

## The player, or in a battle whoever is nearest: the player or a soldier.
func _pick_target(player: Player) -> CharacterBody3D:
	var best: CharacterBody3D = player
	var score := global_position.distance_to(player.global_position) * (0.45 if data.boss else 0.8)
	for ally: CharacterBody3D in get_tree().get_nodes_in_group("ally"):
		var distance := global_position.distance_to(ally.global_position)
		if distance < score:
			score = distance
			best = ally
	return best

func _slow(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-9.0 * delta))
	velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-9.0 * delta))

func _move(goal: Vector3, speed: float, delta: float) -> void:
	var to := (goal - global_position) * Vector3(1, 0, 1)
	var direction := Steering.avoid(self, to.normalized())
	# Keep a little space between demons.
	for other: Node3D in get_tree().get_nodes_in_group("enemy"):
		var away := (global_position - other.global_position) * Vector3(1, 0, 1)
		if other != self and away.length() < 1.6 and away.length() > 0.01:
			direction += away.normalized() * 0.5
	direction = direction.normalized()
	velocity.x = lerpf(velocity.x, direction.x * speed, 1.0 - exp(-8.0 * delta))
	velocity.z = lerpf(velocity.z, direction.z * speed, 1.0 - exp(-8.0 * delta))
	model.turn_to(direction, 7.0 * delta)

func _patrol(delta: float, player: CharacterBody3D) -> void:
	if player and _sees(player):
		_notice()
		return
	if global_position.distance_to(_patrol_goal) < 1.2 or _timer < -8.0:
		_slow(delta)
		if _timer <= 0.0:
			_timer = randf_range(2.0, 4.0)
			_patrol_goal = _home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	elif _timer <= 0.0:
		_move(_patrol_goal, data.walk_speed, delta)

func _sees(player: CharacterBody3D) -> bool:
	var to := player.global_position - global_position
	return to.length() < data.sight * 0.4 or (to.length() < data.sight and to.normalized().dot(model.global_basis.z.normalized()) > 0.3)

func _notice() -> void:
	state = State.CHASE
	AudioManager.play_at("growl", global_position, -2.0, 1.0 / data.scale)
	for other: Node3D in get_tree().get_nodes_in_group("enemy"):
		if other is Enemy and other.state == State.PATROL and other.global_position.distance_to(global_position) < 12.0:
			other.state = State.CHASE

func _chase(delta: float, player: CharacterBody3D) -> void:
	if player == null:
		_slow(delta)
		return
	var to := player.global_position - global_position
	var distance := to.length()
	if data.boss and data.charges:
		_charge_wait -= delta
		if _charge_wait <= 0.0 and distance > 5.0 and distance < 20.0:
			_start_charge(to)
			return
	if data.ranged:
		if distance > data.attack_range:
			_move(player.global_position, data.run_speed, delta)
		elif distance < data.attack_range * 0.4:
			_move(global_position - to, data.walk_speed * 1.6, delta)
		else:
			_slow(delta)
			model.turn_to(to, 8.0 * delta)
			_try_attack()
	elif distance > data.attack_range:
		var goal := player.global_position
		if data.flank and distance > 4.5:
			# Each takes his own side of the man.
			var side := 1.0 if get_instance_id() % 2 == 0 else -1.0
			goal += to.cross(Vector3.UP).normalized() * side * minf(distance * 0.6, 7.0)
		# Only a few attack at once. The others wait a little outside.
		var crowd := 0
		for other: Node3D in get_tree().get_nodes_in_group("enemy"):
			if other != self and other.global_position.distance_to(player.global_position) < 2.6:
				crowd += 1
		if crowd >= data.pack and distance < 5.0:
			_slow(delta)
			model.turn_to(to, 6.0 * delta)
		else:
			_move(goal, data.run_speed * _haste, delta)
	else:
		_slow(delta)
		model.turn_to(to, 9.0 * delta)
		_try_attack()

func _try_attack() -> void:
	if _cooldown > 0.0:
		return
	state = State.ATTACK
	_struck = false
	_cooldown = data.attack_cooldown / _haste * randf_range(0.85, 1.25)
	if data.ranged:
		_timer = 1.1
		model.start_aim()
	else:
		_timer = 1.05
		model.action(&"Sword_Attack", 1.35)

func _attack(delta: float, player: CharacterBody3D) -> void:
	_slow(delta)
	if not is_instance_valid(player):
		return
	var to := player.global_position - global_position
	if data.ranged:
		model.turn_to(to, 10.0 * delta)
		model.bow.pull = clampf(1.1 - _timer, 0.0, 1.0)
	elif _timer > 0.6:
		model.turn_to(to, 5.0 * delta)
	if not _struck and _timer < (0.15 if data.ranged else 0.55):
		_struck = true
		if data.ranged:
			_shoot(player)
		else:
			AudioManager.play_at("swing", global_position, 0.0, 0.8)
			var facing := model.global_basis.z.normalized().dot((to * Vector3(1, 0, 1)).normalized())
			if to.length() < data.attack_range * 1.35 and facing > 0.35:
				player.take_hit(data.damage, global_position, self)
	if _timer <= 0.0:
		if data.ranged:
			model.stop_aim()
			model.bow.pull = 0.0
		state = State.CHASE

func _shoot(player: CharacterBody3D) -> void:
	model.release_bow()
	model.bow.pull = 0.0
	AudioManager.play_at("bow_release", global_position, -2.0, 0.85)
	var from := model.bow.global_position
	var aim := player.global_position + Vector3.UP * 1.1 + player.velocity * Vector3(1, 0, 1) * 0.25
	aim += Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.2), randf_range(-0.4, 0.4))
	var shot: Arrow = ARROW_SCENE.instantiate()
	get_parent().add_child(shot)
	shot.mask = 1 | 2
	shot.launch(from, (aim - from).normalized(), 0.0, arrow, self)
	shot.damage = data.damage

func _start_charge(to: Vector3) -> void:
	state = State.CHARGE
	_timer = 2.3
	_struck = false
	_charge_wait = randf_range(6.0, 9.0)
	_charge_direction = (to * Vector3(1, 0, 1)).normalized()
	model.turn_to(_charge_direction, 1.0)
	AudioManager.play_at("growl", global_position, 5.0, 0.6)
	EventBus.hint.emit("He is charging. Dodge!")

func _charge(delta: float, player: CharacterBody3D) -> void:
	if _timer > 1.5:
		_slow(delta)
		return
	velocity.x = _charge_direction.x * 11.0
	velocity.z = _charge_direction.z * 11.0
	if not _struck and is_instance_valid(player) and global_position.distance_to(player.global_position) < 2.4:
		_struck = true
		player.take_hit(data.damage * 1.5, global_position, self)
		if player is Player:
			player.camera_rig.shake(1.0)
	if _timer <= 0.0 or is_on_wall():
		_cooldown = 1.2
		state = State.CHASE

func take_hit(amount: float, position_hit: Vector3, source: Node = null, arrow_used: ArrowData = null) -> void:
	if state == State.FALLEN:
		return
	var critical := position_hit.y - global_position.y > HEAD_HEIGHT * data.scale
	var total := amount * (2.0 if critical else 1.0)
	total = _allowed(total, arrow_used)
	if _guards(total, critical, position_hit, source, arrow_used):
		total *= 0.12
		AudioManager.play_at("clash", global_position, -4.0, randf_range(0.9, 1.15))
		WarFx.burst(get_parent(), position_hit, Color(1.0, 0.85, 0.4), 8, 0.06, 4.0)
		EventBus.hint.emit("Blocked! Strike the head, go round him, or use an astra.")
	health.take(total)
	# Badly hurt, a hardened warrior fights all the harder.
	if _haste == 1.0 and data.guard > 0.0 and health.value < health.maximum * 0.35:
		_haste = 1.3
	if source is Player:
		EventBus.damage_dealt.emit(position_hit, total, critical)
	model.flash()
	if state == State.FALLEN:
		return
	if arrow_used and arrow_used.burn_damage > 0.0:
		_burn = 4.0
		flames.visible = true
		flames.set_meta("damage", arrow_used.burn_damage)
	if state == State.PATROL:
		_notice()
	elif not data.boss and state != State.HURT and total > 20.0:
		state = State.HURT
		_timer = 0.45
		if data.ranged:
			model.stop_aim()
			model.bow.pull = 0.0
		model.action(&"Hit_Chest", 1.0)

## A raised shield stops what comes from the front. It cannot stop a head shot,
## a heavy blow or an astra, nor help while he is attacking or reeling.
func _guards(amount: float, critical: bool, at: Vector3, source: Node, used: ArrowData) -> bool:
	if data.guard <= 0.0 or critical or amount >= 90.0 or not source is Player:
		return false
	if state == State.ATTACK or state == State.HURT or (used and used.id != &"normal"):
		return false
	var toward := ((source as Node3D).global_position - global_position) * Vector3(1, 0, 1)
	if model.global_basis.z.normalized().dot(toward.normalized()) < 0.35:
		return false
	return randf() < data.guard

## Sees the bow drawn at him and springs aside.
func _evade(delta: float, player: Player) -> void:
	_dodge_wait -= delta
	if _sidestep > 0.0:
		_sidestep -= delta
		velocity.x = _sidestep_way.x * 7.5
		velocity.z = _sidestep_way.z * 7.5
		return
	if _dodge_wait > 0.0 or not player.bow.drawing or state not in [State.CHASE, State.PATROL]:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var to := global_position + Vector3.UP * data.scale - camera.global_position
	if (-camera.global_basis.z).angle_to(to) > 0.1:
		return
	_dodge_wait = randf_range(2.2, 3.5)
	if randf() > data.dodge:
		return
	_sidestep = 0.28
	_sidestep_way = (to * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)

func _make_shield() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.07
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.5, 0.33, 0.12)
	bronze.metallic = 0.7
	bronze.roughness = 0.45
	disc.material = bronze
	var shield := MeshInstance3D.new()
	shield.mesh = disc
	shield.position = Vector3(0.18, 1.05, 0.42) * data.scale
	shield.rotation.x = PI / 2.0
	model.add_child(shield)

## What of this damage gets through. A foe with a `finisher` holds out until
## that arrow arrives, and says so.
func _allowed(amount: float, used: ArrowData) -> float:
	if data.finisher == &"" or GameManager.in_war() or (used and used.id == data.finisher):
		return amount
	var least := health.maximum * data.finisher_below
	if health.value - amount > least:
		return amount
	if not _told:
		_told = true
		Astra.call_for(self)
	return maxf(health.value - least, 0.0)

## Thrown by wind or an astra, and unable to act for a moment.
func shove(push: Vector3, seconds: float) -> void:
	if state == State.FALLEN:
		return
	var weight := 0.3 if data.boss else 1.0
	velocity = push * weight
	_shove = seconds * weight
	if data.ranged:
		model.stop_aim()
		model.bow.pull = 0.0
	state = State.HURT
	_timer = seconds * weight

## Drenched: moves and attacks slowly.
func soak(seconds: float) -> void:
	_soak = seconds
	_burn = 0.0
	flames.visible = false

func _update_burn(delta: float) -> void:
	if _burn <= 0.0:
		return
	_burn -= delta
	_burn_tick -= delta
	if _burn_tick <= 0.0:
		_burn_tick = 0.5
		var amount: float = flames.get_meta("damage", 5.0) * 0.5
		amount = _allowed(amount, null)
		health.take(amount)
		EventBus.damage_dealt.emit(global_position + Vector3.UP * 1.6 * data.scale, amount, false)
	if _burn <= 0.0:
		flames.visible = false

func _on_health_changed(value: float, maximum: float) -> void:
	bar.visible = value < maximum and value > 0.0 and not data.boss
	bar.get_node("Fill").scale.x = maxf(value / maximum, 0.001)
	bar.get_node("Fill").position.x = -0.35 * (1.0 - value / maximum)

func _on_died() -> void:
	state = State.FALLEN
	remove_from_group("enemy")
	shape.set_deferred("disabled", true)
	flames.visible = false
	if data.ranged:
		model.stop_aim()
		model.bow.pull = 0.0
	model.set_fallen(true)
	AudioManager.play_at("growl", global_position, 0.0, 0.7 / data.scale)
	if data.boss:
		EventBus.boss_defeated.emit()
	defeated.emit(self)
	EventBus.progress.emit(&"defeat", data.id)
	# Demons fade away as they fall.
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(model, "position:y", -1.2, 1.4)
	tween.tween_callback(queue_free)
