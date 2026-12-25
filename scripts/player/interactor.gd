class_name Interactor
extends Area3D
## Finds the nearest thing the player can talk to or pick up.

signal focus_changed(target: Interactable)

var focus: Interactable

func _physics_process(_delta: float) -> void:
	var best: Interactable = null
	var best_distance := INF
	if GameManager.can_play():
		for area in get_overlapping_areas():
			if area is Interactable and area.can_interact():
				var distance := global_position.distance_squared_to(area.global_position)
				if distance < best_distance:
					best_distance = distance
					best = area
	if best != focus:
		focus = best
		focus_changed.emit(focus)

func interact() -> void:
	if is_instance_valid(focus) and focus.can_interact():
		focus.interact(owner)
