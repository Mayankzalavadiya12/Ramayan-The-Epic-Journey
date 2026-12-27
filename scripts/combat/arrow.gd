class_name Arrow
extends Node3D
## A flying arrow. It checks the path between frames, so fast arrows never
## pass through thin objects.

const SPEED_MIN := 26.0
const SPEED_MAX := 58.0
const DROP := 4.0
const LIFE := 5.0

## The arrow ended without striking an astra target.
signal missed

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
		if not _stuck:
			missed.emit()
		queue_free()
		return
	if _stuck:
		return
	velocity.y -= DROP * delta
	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next + velocity.normalized() * 0.35, mask)
	query.collide_with_areas = false
	# The one who shot it may have fallen and gone while it flew.
	if not is_instance_valid(shooter):
		shooter = null
	if shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if _strike_army(hit.position if hit else next):
		return
	if hit:
		_impact(hit)
		return
	global_position = next
	_face(velocity)

## The warriors of a great battle have no bodies; they are asked directly.
func _strike_army(to: Vector3) -> bool:
	if not (shooter is Player or shooter is Companion):
		return false
	for swarm: BattleSwarm in get_tree().get_nodes_in_group("swarm"):
		if not swarm.visible:
			continue
		var found := swarm.pierced(global_position, to)
		if found.is_empty():
			continue
		var push := Vector2(velocity.x, velocity.z).normalized() * 3.0
		# One good arrow is enough for a common soldier.
		swarm.hurt(found["fighter"], damage * 2.5, push, shooter is Player)
		AudioManager.play_at("arrow_hit", found["at"], -4.0)
		global_position = found["at"]
		Astra.strike(self, found["at"], null)
		queue_free()
		return true
	return false

func _impact(hit: Dictionary) -> void:
	_stuck = true
	_life = 3.0
	trail.visible = false
	global_position = hit.position - velocity.normalized() * 0.3
	AudioManager.play_at("arrow_hit", hit.position, -2.0)
	var body: Node = hit.collider
	if not body.is_in_group("astra_target"):
		missed.emit()
	if body.has_method("take_hit"):
		body.take_hit(damage, hit.position, shooter, data)
		if body.is_in_group("character"):
			Astra.strike(self, hit.position, body)
			queue_free()
			return
		if body is Node3D and body.has_method("follow_arrow"):
			reparent(body)
	if not body.is_in_group("astra_target"):
		Astra.strike(self, hit.position, body)
	if data.fire:
		_life = 1.2
