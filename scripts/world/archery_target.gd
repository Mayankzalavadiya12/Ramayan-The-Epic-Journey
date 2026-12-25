class_name ArcheryTarget
extends StaticBody3D
## A practice target. It can also slide from side to side.

@export var target_id: StringName = &"practice_target"
@export var slide := 0.0
@export var slide_speed := 1.0

var done := false
var _start := Vector3.ZERO

func _ready() -> void:
	add_to_group("target")
	_start = position

func _physics_process(_delta: float) -> void:
	if slide > 0.0 and not done:
		position = _start + basis.x.normalized() * sin(Time.get_ticks_msec() * 0.001 * slide_speed) * slide

func follow_arrow() -> void:
	pass # Arrows that hit this stay stuck in it.

func take_hit(_amount: float, _at: Vector3, source: Node = null, _data: ArrowData = null) -> void:
	if done or not source is Player:
		return
	done = true
	remove_from_group("target")
	EventBus.progress.emit(&"hit", target_id)
	var tween := create_tween()
	tween.tween_property(self, "rotation:x", rotation.x - 0.25, 0.12)
	tween.tween_property(self, "rotation:x", rotation.x, 0.25)
