class_name BridgeWork
extends Node3D
## Nala's bridge. Fetch a stone from the pile, carry it to the end of the bridge,
## and one more length of the bridge is laid over the sea.

@export var target_id: StringName = &"bridge_part"
@export var pile := Vector3.ZERO
## Where the bridge begins, and the step from one length to the next.
@export var start := Vector3.ZERO
@export var step := Vector3(0, 0, -4)
## The lengths, in order. They are hidden and solid only when laid.
@export var parts: Array[NodePath] = []
## How many lengths one stone lays.
@export var per_stone := 3

var laid := 0
var carrying := false
var _load: Node3D

func _ready() -> void:
	add_to_group("goal_spot")
	for path in parts:
		_set_part(get_node(path), false)
	_load = load("res://assets/environments/rock_a.glb").instantiate()
	_load.scale = Vector3.ONE * 0.7
	_load.visible = false
	add_child(_load)
	EventBus.mission_started.connect(_on_mission_started)

## A later mission finds the bridge already built.
func _on_mission_started(mission: MissionData) -> void:
	if mission.id > "ch6_m05":
		complete()

func _set_part(part: Node3D, on: bool) -> void:
	part.visible = on
	for shape: CollisionShape3D in part.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred("disabled", not on)

func head() -> Vector3:
	return start + step * maxf(laid - 0.5, -0.5)

func goal_position() -> Vector3:
	return (head() if carrying else pile) + Vector3.UP * 1.2

func _physics_process(_delta: float) -> void:
	var goal := MissionManager.objective()
	var player := GameManager.player
	if is_instance_valid(player) and player.global_position.y < -1.4:
		# He walked into the sea: set him back on the nearest shore.
		var shore := Vector3(clampf(player.global_position.x, -12.0, 12.0), 1.6, -86.0 if laid == parts.size() and player.global_position.z < -26.0 else 32.0)
		player.global_position = shore
		player.velocity = Vector3.ZERO
		EventBus.hint.emit("The sea is deep here")
	if goal == null or goal.target_id != target_id or not is_instance_valid(player):
		_load.visible = false
		return
	_load.visible = carrying
	_load.global_position = player.global_position + Vector3.UP * 2.3
	if not GameManager.can_play():
		return
	var spot := head() if carrying else pile
	var to := (player.global_position - spot) * Vector3(1, 0, 1)
	if to.length() > 3.2:
		return
	carrying = not carrying
	AudioManager.play("pickup", -5.0)
	player.model.action(&"PickUp_Table", 1.6)
	if carrying:
		return
	for i in per_stone:
		if laid < parts.size():
			var part: Node3D = get_node(parts[laid])
			_set_part(part, true)
			WarFx.dust(self, part.global_position, 3.0)
			laid += 1
	AudioManager.play_at("splash" if ResourceLoader.exists("res://assets/audio/splash.ogg") else "arrow_hit", spot, 0.0, 0.6)
	EventBus.progress.emit(&"collect", target_id)

## Lays everything at once, when the bridge is already built.
func complete() -> void:
	for path in parts:
		_set_part(get_node(path), true)
	laid = parts.size()
