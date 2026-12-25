class_name GoldenDeer
extends StaticBody3D
## The golden deer of Maricha. It waits, looks back, and runs on when the player
## comes near. After the last place it can be stopped with an arrow.

const RUN_SPEED := 10.5
const NEAR := 9.0

@export var deer_id: StringName = &"golden_deer"
## Places on its way, in level space. The last three are for the archery part.
@export var path: PackedVector3Array = []

var _next := 0
var _running := false
var _wait := 0.0
var _done := false
var _glitter := 0.0

@onready var model: CreatureModel = $Model

func _ready() -> void:
	add_to_group("deer")
	collision_layer = 8
	collision_mask = 0
	# The hidden demon must not touch anything yet.
	if has_node("Maricha"):
		$Maricha.process_mode = Node.PROCESS_MODE_DISABLED

func _hunted() -> bool:
	var goal := MissionManager.objective()
	return goal != null and goal.kind == ObjectiveData.Kind.HIT and goal.target_id == deer_id

func _physics_process(delta: float) -> void:
	var player := GameManager.player
	if _done or not is_instance_valid(player) or not GameManager.can_play():
		model.set_move(0.0 if not _running else RUN_SPEED * 0.7)
		return
	if _hunted() and not is_in_group("target"):
		add_to_group("target")
	_glitter -= delta
	if _glitter <= 0.0:
		_glitter = 1.6
		Sparkle.burst(get_parent(), global_position + Vector3.UP, Color(1.0, 0.8, 0.4), 14, 0.8)
	if _running:
		_run(delta)
	else:
		_stand(delta, player)

func _stand(delta: float, player: Player) -> void:
	model.set_move(0.0)
	_wait += delta
	var to := player.global_position - global_position
	model.turn_to(to.rotated(Vector3.UP, 1.1), 2.0 * delta)
	if _hunted():
		if _wait > 3.2:
			_go()
	elif to.length() < NEAR and _wait > 0.6:
		var goal := MissionManager.objective()
		if goal and goal.kind == ObjectiveData.Kind.CHASE:
			AudioManager.play_at("pickup", global_position, -8.0, 0.8)
			_go()
			EventBus.progress.emit(&"chase", deer_id)

func _go() -> void:
	_next += 1
	if _next >= path.size():
		_next = path.size() - 3
	_running = true
	_wait = 0.0

func _run(delta: float) -> void:
	var to := (path[_next] - global_position) * Vector3(1, 0, 1)
	if to.length() < 0.6:
		_running = false
		return
	var direction := to.normalized()
	global_position += direction * minf(RUN_SPEED * delta, to.length())
	global_position.y = lerpf(global_position.y, _ground(), 1.0 - exp(-14.0 * delta))
	model.turn_to(direction, 9.0 * delta)
	model.set_move(RUN_SPEED)

func _ground() -> float:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 4.0, global_position + Vector3.DOWN * 8.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y if hit else global_position.y

func take_hit(_amount: float, _at: Vector3, source: Node = null, _data: ArrowData = null) -> void:
	if _done or not source is Player or not _hunted():
		return
	_done = true
	remove_from_group("target")
	remove_from_group("deer")
	collision_layer = 0
	Sparkle.burst(get_parent(), global_position + Vector3.UP, Color(1.0, 0.7, 0.25), 90, 4.0)
	AudioManager.play_at("thunder", global_position, -4.0)
	model.visible = false
	$Shine.visible = false
	# The magic is broken: under the golden skin was a demon.
	var demon := get_node_or_null("Maricha") as Npc
	if demon:
		demon.process_mode = Node.PROCESS_MODE_INHERIT
		demon.visible = true
		demon.model.set_fallen(true)
	EventBus.progress.emit(&"hit", deer_id)
