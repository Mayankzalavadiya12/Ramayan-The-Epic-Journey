class_name Collectible
extends Interactable
## An item for a "collect" objective.

@export var item_id: StringName

func _process(_delta: float) -> void:
	var glow := get_node_or_null("Glow") as Node3D
	if glow:
		glow.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.004))

func interact(player: Node) -> void:
	enabled = false
	AudioManager.play("pickup", -6.0)
	(player as Player).model.action(&"PickUp_Table", 1.4)
	EventBus.progress.emit(&"collect", item_id)
	used.emit()
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.15)
	tween.tween_callback(hide)
