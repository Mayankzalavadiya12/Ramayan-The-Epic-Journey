class_name SizeChange
extends Node
## Surasa opens her mouth ever wider. Hanuman grows huge, then small as a thumb.

@export var target_id: StringName = &"surasa"

func _ready() -> void:
	EventBus.progress.connect(_on_progress)

func _on_progress(kind: StringName, id: StringName) -> void:
	if kind != &"talk" or id != target_id:
		return
	var model := GameManager.player.model
	var normal := model.scale
	var tween := model.create_tween()
	tween.tween_property(model, "scale", normal * 3.0, 1.1).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.5)
	tween.tween_property(model, "scale", normal * 0.2, 0.5)
	tween.tween_interval(0.9)
	tween.tween_property(model, "scale", normal, 0.7)
