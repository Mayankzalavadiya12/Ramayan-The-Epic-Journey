class_name Minimap
extends Control
## A small round map drawn from marker positions. It uses no second camera,
## which keeps it almost free on phones.

const RING := preload("res://assets/textures/ui/round.png")
const RANGE := 55.0
const RADIUS := 72.0

var goals: Array[Vector3] = []
var _player: Player
var _level: Level
var _landmarks: Array[Node] = []
var _tick := 0

func setup(player: Player, level: Level) -> void:
	_player = player
	_level = level
	_landmarks = level.get_tree().get_nodes_in_group("landmark")

func _process(_delta: float) -> void:
	_tick += 1
	if _tick % 3 == 0 and is_visible_in_tree():
		queue_redraw()

func _to_map(at: Vector3) -> Vector2:
	var offset := (at - _player.global_position) * Vector3(1, 0, 1)
	offset = offset.rotated(Vector3.UP, -_player.camera_rig.yaw)
	var point := Vector2(offset.x, offset.z) / RANGE * RADIUS
	return point.limit_length(RADIUS - 6.0)

func _draw() -> void:
	var half := Vector2.ONE * RADIUS * 96.0 / 78.0
	draw_texture_rect(RING, Rect2(-half, half * 2), false, Color(1, 1, 1, 0.92))
	if _player == null:
		return
	for landmark: Node3D in _landmarks:
		var at := _to_map(landmark.global_position)
		if at.length() < RADIUS - 7.0:
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(0.86, 0.78, 0.62, 0.55))
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		draw_circle(_to_map(enemy.global_position), 4.0, Color("e0452f"))
	for ally: Node3D in get_tree().get_nodes_in_group("ally"):
		draw_circle(_to_map(ally.global_position), 3.5, Color("6fbf5a"))
	for goal in goals:
		var at := _to_map(goal)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)]), Color("ffc447"))
	var north := Vector2(0, -(RADIUS - 11.0)).rotated(_player.camera_rig.yaw)
	draw_string(get_theme_default_font(), north + Vector2(-6, 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 12, 15, Color("ffe7b0"))
	var angle := _player.camera_rig.yaw - _player.model.global_rotation.y + PI
	var tip := Vector2(0, -9).rotated(angle)
	draw_colored_polygon(PackedVector2Array([tip, Vector2(6, 7).rotated(angle), Vector2(0, 3).rotated(angle), Vector2(-6, 7).rotated(angle)]), Color.WHITE)
