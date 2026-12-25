class_name Steering
## Simple, cheap obstacle avoidance for characters in open areas.

## Bends the direction left or right when a wall or tree is in the way.
static func avoid(body: CharacterBody3D, direction: Vector3, reach := 2.0) -> Vector3:
	if direction.length() < 0.1:
		return direction
	var space := body.get_world_3d().direct_space_state
	var from := body.global_position + Vector3.UP * 0.7
	if _is_free(space, from, direction, reach):
		return direction
	for angle: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var turned := direction.rotated(Vector3.UP, angle)
		if _is_free(space, from, turned, reach):
			return turned
	return direction

static func _is_free(space: PhysicsDirectSpaceState3D, from: Vector3, direction: Vector3, reach: float) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + direction * reach, 1)).is_empty()
