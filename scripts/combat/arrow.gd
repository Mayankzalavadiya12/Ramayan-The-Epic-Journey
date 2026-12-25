class_name Arrow
extends Node3D
## A flying arrow. It checks the path between frames, so fast arrows never
## pass through thin objects.

const SPEED_MIN := 26.0
const SPEED_MAX := 58.0
const DROP := 4.0
const LIFE := 5.0

var velocity := Vector3.ZERO
var data: ArrowData
var damage := 0.0
var shooter: Node3D
var mask := 1 | 4 | 8
var _life := LIFE
var _stuck := false

@onready var fire: Node3D = $Fire
@onready var trail: MeshInstance3D = $Trail

func launch(from: Vector3, direction: Vector3, strength: float, arrow: ArrowData, owner_body: Node3D) -> void:
	data = arrow
	shooter = owner_body
	damage = lerpf(arrow.min_damage, arrow.max_damage, strength)
	velocity = direction * lerpf(SPEED_MIN, SPEED_MAX, strength)
	global_position = from
	_face(direction)
	fire.visible = arrow.fire
	trail.set_instance_shader_parameter(&"tint", arrow.color)

func _face(direction: Vector3) -> void:
	global_basis = Basis(Quaternion(Vector3.UP, direction.normalized()))

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _stuck:
		return
	velocity.y -= DROP * delta
	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next + velocity.normalized() * 0.35, mask)
	query.collide_with_areas = false
	if is_instance_valid(shooter) and shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		_impact(hit)
		return
	global_position = next
	_face(velocity)

func _impact(hit: Dictionary) -> void:
	_stuck = true
	_life = 3.0
	trail.visible = false
	global_position = hit.position - velocity.normalized() * 0.3
	AudioManager.play_at("arrow_hit", hit.position, -2.0)
	var body: Node = hit.collider
	if body.has_method("take_hit"):
		body.take_hit(damage, hit.position, shooter, data)
		if body.is_in_group("character"):
			queue_free()
			return
		if body is Node3D and body.has_method("follow_arrow"):
			reparent(body)
	if data.fire:
		_life = 1.2
