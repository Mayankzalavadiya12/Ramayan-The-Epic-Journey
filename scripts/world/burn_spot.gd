class_name BurnSpot
extends Node3D
## A roof in Lanka. Hanuman's burning tail sets it on fire when he comes near.

@export var target_id: StringName = &"roof"
@export var radius := 4.0
## A festival lamp instead of a burning roof.
@export var gentle := false

var _burning := false

func _ready() -> void:
	add_to_group("target")

func _physics_process(_delta: float) -> void:
	var goal := MissionManager.objective()
	var player := GameManager.player
	if _burning or goal == null or goal.target_id != target_id or not is_instance_valid(player) or not GameManager.can_play() \
			or MissionManager.is_switching():
		return
	var to := (player.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() > radius:
		return
	_burning = true
	remove_from_group("target")
	if gentle:
		var flame := WarFx.fire(0.35, 14)
		flame.position.y = 1.35
		add_child(flame)
		WarFx.flash(self, global_position + Vector3.UP * 2.0, Color(1.0, 0.7, 0.3), 3.0, 8.0)
		AudioManager.play_at("bell", global_position, -8.0, 1.3)
		EventBus.progress.emit(&"light", target_id)
		return
	var fire := WarFx.fire(2.6, 36)
	fire.position.y = 1.0
	add_child(fire)
	var smoke := WarFx.smoke(4.0, 14)
	smoke.position.y = 3.0
	add_child(smoke)
	WarFx.flash(self, global_position + Vector3.UP * 3.0, Color(1.0, 0.55, 0.2), 4.0, 14.0)
	AudioManager.play_at("explosion", global_position, -4.0, 1.1)
	EventBus.progress.emit(&"light", target_id)
