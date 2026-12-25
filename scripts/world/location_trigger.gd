class_name LocationTrigger
extends Node3D
## Reports when the player arrives, for "reach" objectives.

@export var location_id: StringName
@export var radius := 6.0

func _physics_process(_delta: float) -> void:
	var goal := MissionManager.objective()
	if goal == null or goal.kind != ObjectiveData.Kind.REACH or goal.target_id != location_id:
		return
	var player := GameManager.player
	if is_instance_valid(player) and GameManager.can_play():
		var to := (player.global_position - global_position) * Vector3(1, 0, 1)
		if to.length() < radius:
			EventBus.progress.emit(&"reach", location_id)
