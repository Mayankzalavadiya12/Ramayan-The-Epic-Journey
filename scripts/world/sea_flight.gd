class_name SeaFlight
extends Node
## While Hanuman is over the sea, he flies. Jump rises higher.

## The sea, seen from above, in level x and z.
@export var sea := Rect2()
## Rocks and islands to land on: x, z and radius.
@export var islands: Array[Vector3] = []

func _physics_process(_delta: float) -> void:
	var player := GameManager.player
	if not is_instance_valid(player):
		return
	var at := Vector2(player.global_position.x, player.global_position.z)
	var over := sea.has_point(at)
	for island in islands:
		over = over and at.distance_to(Vector2(island.x, island.y)) > island.z
	if over and not player.flying:
		player.set_flying(true)
		AudioManager.play("swing", -2.0)
	elif not over and player.flying:
		player.set_flying(false)
