class_name CameraRig
extends Node3D
## Third-person camera: follows, avoids walls, and moves in when aiming.

const MOUSE_SPEED := 0.0024
const TOUCH_SPEED := 0.0048
const PITCH_MIN := -0.95
const PITCH_MAX := 0.75


@export var height := 1.55

var yaw := 0.0
var pitch := -0.12
var aiming := false
var _shake := 0.0
var _fov := 62.0

@onready var target: Node3D = get_parent()
@onready var arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

func _ready() -> void:
	top_level = true
	# The camera moves every drawn frame, so it must not also be smoothed
	# between physics steps, and it must follow Rama's smoothed position.
	# Without this the picture trembles on 90 and 120 Hz phone screens.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.add_excluded_object(target.get_rid())
	snap()

func snap() -> void:
	global_position = target.global_position + Vector3.UP * height
	rotation = Vector3(pitch, yaw, 0)

func look(movement: Vector2, touch := false) -> void:
	var speed := (TOUCH_SPEED if touch else MOUSE_SPEED) * SettingsManager.look_speed * (0.6 if aiming else 1.0)
	yaw = wrapf(yaw - movement.x * speed, -PI, PI)
	pitch = clampf(pitch - movement.y * speed * (-1.0 if SettingsManager.invert_y else 1.0), PITCH_MIN, PITCH_MAX)

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)

func _process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		look(stick * 900.0 * delta)
	var goal := target.get_global_transform_interpolated().origin + Vector3.UP * height
	global_position = global_position.lerp(goal, 1.0 - exp(-16.0 * delta))
	rotation = Vector3(pitch, yaw, 0)
	var smooth := 1.0 - exp(-9.0 * delta)
	arm.spring_length = lerpf(arm.spring_length, 1.9 if aiming else 3.9, smooth)
	arm.position.x = lerpf(arm.position.x, 0.62 if aiming else 0.32, smooth)
	_fov = lerpf(_fov, 48.0 if aiming else 62.0, smooth)
	camera.fov = _fov
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.12
	camera.v_offset = randf_range(-1, 1) * _shake * 0.12

func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

## The point in the world under the crosshair.
func aim_point(mask: int, exclude: Array[RID]) -> Vector3:
	var from := camera.global_position
	var forward := -camera.global_basis.z
	# Start the ray level with the player, so nothing behind them is hit.
	var start := from + forward * maxf((target.global_position + Vector3.UP * height - from).dot(forward), 0.0)
	var query := PhysicsRayQueryParameters3D.create(start, from + forward * 120.0, mask, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else from + forward * 70.0
