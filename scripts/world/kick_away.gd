class_name KickAway
extends Collectible
## Something heavy that Lord Rama sends flying: the bones of the giant Dundubhi.

@export var throw := Vector3(70, 0, -40)

func _process(_delta: float) -> void:
	pass

func interact(player: Node) -> void:
	enabled = false
	var hero := player as Player
	hero.model.turn_to(global_position - hero.global_position, 1.0)
	hero.model.action(&"Punch_Cross", 0.9)
	used.emit()
	await get_tree().create_timer(0.35).timeout
	AudioManager.play_at("arrow_hit", global_position, 4.0, 0.5)
	AudioManager.play("swing", 2.0, 0.0)
	hero.camera_rig.shake(0.7)
	Sparkle.burst(get_parent(), global_position + Vector3.UP, Color(0.9, 0.8, 0.6), 60, 5.0)
	var from := global_position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		global_position = from + throw * t + Vector3.UP * 34.0 * sin(t * PI)
		rotation = Vector3(t * 9.0, rotation.y, t * 5.0), 0.0, 1.0, 1.9)
	await tween.finished
	hide()
	EventBus.progress.emit(&"collect", item_id)
