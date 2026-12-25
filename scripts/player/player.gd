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
	EventBus.player_ready.emit(self)

func actor_name() -> String:
	return "Rama"

func set_outfit(outfit: String) -> void:
	if _outfit != outfit:
		_outfit = outfit
		model.character = OUTFITS[outfit]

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
	_apply_gravity(delta)
	var direction := _wanted_direction() if active else Vector3.ZERO
	if active:
		_read_actions(direction)
	_update_bow(delta, active)
	if _dodge_left > 0.0:
		_dodge_left -= delta
		velocity.x = _dodge_direction.x * DODGE_SPEED
		velocity.z = _dodge_direction.z * DODGE_SPEED
		health.invulnerable = _dodge_left > 0.15
	else:
		health.invulnerable = false
		_walk(direction, delta)
	move_and_slide()
	_after_move(delta)

func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_coyote = 0.12
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta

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
		velocity.y = JUMP_VELOCITY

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
	var wants := can_shoot and (Input.is_action_pressed("shoot") or touch_shoot)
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

func _walk(direction: Vector3, delta: float) -> void:
	var strength := minf(direction.length(), 1.0)
	var aiming := camera_rig.aiming
	var sprinting := false
	var speed := RUN_SPEED if strength > 0.55 else WALK_SPEED
	if aiming:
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

func _on_died() -> void:
	# He is only overwhelmed: the screen fades and the mission starts again.
	bow.cancel()
	GameManager.state = GameManager.State.DEFEATED
	EventBus.player_defeated.emit()
