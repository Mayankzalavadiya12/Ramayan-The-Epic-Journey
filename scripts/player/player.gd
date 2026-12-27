class_name Player
extends CharacterBody3D
## Lord Rama: movement, dodge, bow, and talking to people.

const WALK_SPEED := 1.9
const RUN_SPEED := 4.9
const SPRINT_SPEED := 7.4
const AIM_SPEED := 1.7
const ACCELERATION := 14.0
const JUMP_VELOCITY := 5.4
const GRAVITY := 14.0
const TURN_SPEED := 11.0
const DODGE_SPEED := 8.2
const DODGE_TIME := 0.62
const DODGE_COST := 20.0
const SPRINT_COST := 14.0
const FALL_LIMIT := -14.0

const OUTFITS := {
	"royal": preload("res://assets/characters/rama_royal.glb"),
	"exile": preload("res://assets/characters/rama.glb"),
}

## Set by the touch controls. Keyboard and gamepad use the Input Map.
var touch_move := Vector2.ZERO
var touch_shoot := false
var touch_jump := false
## In the War section, Hanuman fights with his mace instead of a bow.
var melee := false
var hero_name := "Rama"
var jump_power := 1.0
## War section: the raised shield, and no harm while a victory or an astra plays.
var blocking := false
var shielded := false
## Seconds of safety left after a revive.
var _grace := 0.0
## Over the sea in Chapter 5.
var flying := false
## Standing in the Pushpaka Vimana, not flying by his own strength.
var riding := false
var _rama_health := 100.0
const FLY_SPEED := 13.0
const FLY_HEIGHT := 4.5
signal blocked(from: Vector3)

const MACE_DAMAGE := 55.0
const MACE_REACH := 3.0
var _swing_wait := 0.0

var _dodge_left := 0.0
var _dodge_direction := Vector3.ZERO
var _stride := 0.0
var _was_grounded := true
var _coyote := 0.0
var _aim_hold := 0.0
var _safe_position := Vector3.ZERO
var _outfit := ""

@onready var model: HumanoidModel = $Model
@onready var camera_rig: CameraRig = $CameraRig
@onready var health: HealthComponent = $Health
@onready var stamina: ResourcePool = $Stamina
@onready var energy: ResourcePool = $Energy
@onready var bow: BowController = $Bow
@onready var interactor: Interactor = $Interactor

func _ready() -> void:
	GameManager.player = self
	bow.player = self
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	_safe_position = global_position
	bow.restore()
	add_to_group("actor")
	_rama_health = health.maximum
	EventBus.player_ready.emit(self)

func actor_name() -> String:
	return hero_name

## Turns the player into a hero of the War section.
func become_hero(hero: Dictionary) -> void:
	hero_name = hero["name"]
	melee = hero["mace"]
	jump_power = hero["jump"]
	_outfit = "war"
	model.has_bow = not melee
	model.right_hand = load("res://assets/environments/mace.glb") if melee else null
	model.scale = Vector3.ONE * float(hero["size"])
	model.character = load(WarCatalog.CHARACTER % hero["model"])
	health.setup(hero["health"])

func set_outfit(outfit: String) -> void:
	if _outfit == outfit:
		return
	var who := outfit.get_slice("_", 0)
	if WarCatalog.HEROES.has(who):
		var hero: Dictionary = WarCatalog.HEROES[who].duplicate()
		if outfit == "hanuman_small": # He made himself small to search Lanka unseen.
			hero["size"] = 0.55
			hero["jump"] = 1.3
		become_hero(hero)
	else:
		if _outfit != "" and not OUTFITS.has(_outfit): # He was someone else until now.
			hero_name = "Rama"
			melee = false
			jump_power = 1.0
			model.has_bow = true
			model.right_hand = null
			model.scale = Vector3.ONE
			health.setup(_rama_health)
		model.character = OUTFITS[outfit]
	_outfit = outfit

func place(at: Transform3D) -> void:
	global_position = at.origin
	velocity = Vector3.ZERO
	_safe_position = at.origin
	# Markers point along -Z, the model faces +Z.
	var yaw := at.basis.get_euler().y
	model.global_rotation.y = yaw + PI
	camera_rig.yaw = yaw
	camera_rig.pitch = -0.12
	camera_rig.snap()
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	var active := GameManager.can_play() and not health.is_dead()
	_grace = maxf(_grace - delta, 0.0)
	if flying:
		_fly(delta)
	else:
		_apply_gravity(delta)
	var direction := _wanted_direction() if active else Vector3.ZERO
	if active:
		_read_actions(direction)
	_update_bow(delta, active)
	if _dodge_left > 0.0:
		_dodge_left -= delta
		velocity.x = _dodge_direction.x * DODGE_SPEED
		velocity.z = _dodge_direction.z * DODGE_SPEED
		health.invulnerable = shielded or _grace > 0.0 or _dodge_left > 0.15
	else:
		health.invulnerable = shielded or _grace > 0.0
		if flying:
			_glide(direction, delta)
		else:
			_walk(direction, delta)
	move_and_slide()
	_after_move(delta)

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_coyote = 0.12
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta

func set_flying(value: bool) -> void:
	flying = value
	if value:
		model.set_grounded(false)
	else:
		model.rotation.x = 0.0

func _fly(delta: float) -> void:
	var up := GameManager.can_play() and (touch_jump or Input.is_action_pressed("jump"))
	var floor_query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 30.0, global_position + Vector3.DOWN * 60.0, 1, [get_rid()])
	var below := get_world_3d().direct_space_state.intersect_ray(floor_query)
	var height := (maxf(below.position.y, 0.0) if below else 0.0) + FLY_HEIGHT + (5.0 if riding else 0.0) + (6.0 if up else 0.0) + sin(Time.get_ticks_msec() * 0.0022) * 0.35
	velocity.y = lerpf(velocity.y, clampf((height - global_position.y) * 2.2, -7.0, 9.0), 1.0 - exp(-6.0 * delta))

func _glide(direction: Vector3, delta: float) -> void:
	var goal := direction.normalized() * FLY_SPEED if direction.length() > 0.12 else Vector3.ZERO
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(goal, 1.0 - exp(-3.0 * delta))
	velocity.x = flat.x
	velocity.z = flat.z
	if goal != Vector3.ZERO:
		model.turn_to(goal, 6.0 * delta)
	model.rotation.x = lerpf(model.rotation.x, 0.0 if riding else (1.15 if goal != Vector3.ZERO else 0.25), 1.0 - exp(-4.0 * delta))

func _wanted_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length() > input.length():
		input = touch_move
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_rig.yaw)

func _read_actions(direction: Vector3) -> void:
	if Input.is_action_just_pressed("jump"):
		jump()
	if Input.is_action_just_pressed("dodge"):
		dodge(direction)
	if Input.is_action_just_pressed("interact"):
		interactor.interact()
	if Input.is_action_just_pressed("next_arrow"):
		bow.next_arrow()

func jump() -> void:
	if _coyote > 0.0 and _dodge_left <= 0.0 and GameManager.can_play():
		_coyote = 0.0
		velocity.y = JUMP_VELOCITY * jump_power

func dodge(direction := Vector3.ZERO) -> void:
	if _dodge_left > 0.0 or not is_on_floor() or not GameManager.can_play():
		return
	if not stamina.spend(DODGE_COST):
		EventBus.hint.emit("Too tired to dodge")
		return
	if direction.length() < 0.1:
		direction = _wanted_direction()
	bow.cancel()
	_dodge_direction = direction.normalized() if direction.length() > 0.1 else model.global_basis.z
	_dodge_left = DODGE_TIME
	model.turn_to(_dodge_direction, 1.0)
	model.action(&"Roll", model.clip_length(&"Roll") / DODGE_TIME * 0.85)
	AudioManager.play("swing", -8.0)

func _update_bow(delta: float, active: bool) -> void:
	var can_shoot := active and _dodge_left <= 0.0
	var wants := can_shoot and not blocking and (Input.is_action_pressed("shoot") or touch_shoot)
	if melee:
		_update_mace(delta, wants)
		return
	if not can_shoot:
		if bow.drawing or _aim_hold > 0.0:
			bow.cancel()
		_aim_hold = 0.0
		camera_rig.aiming = false
		return
	bow.update(delta, wants)
	if bow.drawing:
		_aim_hold = 0.55
	elif Input.is_action_pressed("aim"):
		_aim_hold = maxf(_aim_hold, 0.1)
	elif _aim_hold > 0.0:
		_aim_hold -= delta
		if _aim_hold <= 0.0:
			model.stop_aim()
	camera_rig.aiming = _aim_hold > 0.0
	model.aim_pitch = camera_rig.pitch + 0.04

func _update_mace(delta: float, wants: bool) -> void:
	_swing_wait -= delta
	if not wants or _swing_wait > 0.0:
		return
	_swing_wait = 0.8
	var near := _enemy_within(6.0, -1.0)
	model.turn_to(near.global_position - global_position if near else camera_rig.flat_forward(), 1.0)
	model.action(&"Sword_Attack", 1.5)
	AudioManager.play("swing", -4.0)
	await get_tree().create_timer(0.3, false).timeout
	if health.is_dead() or not GameManager.can_play():
		return
	var hit := false
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if enemy is Enemy and enemy.visible and _in_reach(enemy, MACE_REACH, 0.2):
			enemy.take_hit(MACE_DAMAGE, enemy.global_position + Vector3.UP, self)
			hit = true
	# One sweep of the gada strikes down several in a crowd.
	for swarm: BattleSwarm in get_tree().get_nodes_in_group("swarm"):
		if swarm.blast(global_position + model.global_basis.z.normalized() * 1.8, 2.6, MACE_DAMAGE, 9.0) > 0:
			hit = true
	if hit:
		AudioManager.play_at("arrow_hit", global_position, 2.0, 0.6)
		camera_rig.shake(0.35)

func _in_reach(enemy: Enemy, reach: float, facing: float) -> bool:
	var to := (enemy.global_position - global_position) * Vector3(1, 0, 1)
	var front := model.global_basis.z.normalized()
	return to.length() < reach + 0.4 * enemy.data.scale and (facing < 0.0 or front.dot(to.normalized()) > facing)

func _enemy_within(reach: float, facing: float) -> Enemy:
	var best: Enemy = null
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if enemy is Enemy and enemy.visible and _in_reach(enemy, reach, facing):
			if best == null or global_position.distance_to(enemy.global_position) < global_position.distance_to(best.global_position):
				best = enemy
	return best

func _walk(direction: Vector3, delta: float) -> void:
	var strength := minf(direction.length(), 1.0)
	var aiming := camera_rig.aiming
	var sprinting := false
	var speed := RUN_SPEED if strength > 0.55 else WALK_SPEED
	if aiming or blocking:
		speed = AIM_SPEED
	elif strength > 0.55 and Input.is_action_pressed("run") and stamina.value > 1.0 and is_on_floor():
		sprinting = true
		speed = SPRINT_SPEED
	if sprinting:
		stamina.drain(SPRINT_COST * delta)
	var goal := direction.normalized() * speed if strength > 0.12 else Vector3.ZERO
	var grip := ACCELERATION if is_on_floor() else 4.0
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(goal, 1.0 - exp(-grip * delta))
	velocity.x = flat.x
	velocity.z = flat.z
	if aiming:
		model.turn_to(camera_rig.flat_forward(), 18.0 * delta)
	elif goal != Vector3.ZERO:
		model.turn_to(goal, TURN_SPEED * delta)

func _after_move(delta: float) -> void:
	if flying:
		model.set_move(0.0)
		model.set_grounded(false)
		_was_grounded = true
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	model.set_move(speed)
	var grounded := is_on_floor()
	model.set_grounded(grounded or _coyote > 0.0)
	if grounded and not _was_grounded:
		AudioManager.play("step_1", -2.0)
	_was_grounded = grounded
	if grounded and speed > 0.6:
		_stride += speed * delta
		if _stride > lerpf(0.75, 2.1, clampf(speed / SPRINT_SPEED, 0, 1)):
			_stride = 0.0
			AudioManager.play("step_%d" % randi_range(1, 3), -13.0, 0.12)
	if grounded and get_floor_angle() < 0.6:
		_safe_position = _safe_position.lerp(global_position, 0.02) if speed > 0.1 else global_position
	if global_position.y < FALL_LIMIT:
		global_position = _safe_position + Vector3.UP
		velocity = Vector3.ZERO

func take_hit(amount: float, from: Vector3, _source: Node = null, _data: ArrowData = null) -> void:
	if blocking and GameManager.can_play() and not health.invulnerable:
		var towards := (from - global_position) * Vector3(1, 0, 1)
		if model.global_basis.z.normalized().dot(towards.normalized()) > -0.25 and stamina.spend(8.0):
			amount *= 0.18
			blocked.emit(from)
	if not GameManager.can_play() or not health.take(amount):
		return
	var push := (global_position - from) * Vector3(1, 0, 1)
	velocity += push.normalized() * 3.0

func _on_damaged(_amount: float) -> void:
	model.flash()
	camera_rig.shake(0.5)
	AudioManager.play("hurt", -4.0)
	if not bow.drawing and _dodge_left <= 0.0:
		model.action(&"Hit_Chest", 1.2)

## Stands up where he fell, safe for a few seconds.
func revive() -> void:
	health.value = health.maximum
	health.changed.emit(health.value, health.maximum)
	_grace = 4.0
	health.invulnerable = true
	velocity = Vector3.ZERO
	GameManager.state = GameManager.State.PLAYING

func _on_died() -> void:
	# He is only overwhelmed: the screen fades and the mission starts again.
	bow.cancel()
	GameManager.state = GameManager.State.DEFEATED
	EventBus.player_defeated.emit()
