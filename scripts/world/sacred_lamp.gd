class_name SacredLamp
extends StaticBody3D
## A stone lamp that a fire arrow can light.

@export var lamp_id: StringName = &"sacred_lamp"
var lit := false

@onready var flame: Node3D = $Flame

func _ready() -> void:
	add_to_group("target")
	flame.visible = false

func take_hit(_amount: float, _at: Vector3, source: Node = null, data: ArrowData = null) -> void:
	if lit or not source is Player:
		return
	if data == null or not data.fire:
		EventBus.hint.emit("Only a fire arrow can light it. Change your arrow.")
		return
	lit = true
	remove_from_group("target")
	flame.visible = true
	AudioManager.play_at("bell", global_position)
	EventBus.progress.emit(&"light", lamp_id)
