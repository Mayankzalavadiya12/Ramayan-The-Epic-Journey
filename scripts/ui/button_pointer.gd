class_name ButtonPointer
extends Control
## Two golden gems that glide to the button you are pointing at.

const GEM := preload("res://assets/textures/ui/flourish.png")

@export var list: NodePath

var _rect := Rect2()
var _shown := 0.0

@onready var _list: Control = get_node(list)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _target() -> Control:
	var found: Control = null
	for child in _list.get_children():
		var button := child as Button
		if button == null or not button.is_visible_in_tree() or button.disabled:
			continue
		if button.is_hovered():
			return button
		if button.has_focus():
			found = button
	return found

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_shown = 0.0
		return
	var target := _target()
	if target:
		var goal := Rect2(target.global_position - global_position, target.size)
		if _shown < 0.02:
			_rect = goal
		var step := 1.0 - exp(-delta * 16.0)
		_rect = Rect2(_rect.position.lerp(goal.position, step), _rect.size.lerp(goal.size, step))
	_shown = move_toward(_shown, 1.0 if target else 0.0, delta * 5.0)
	queue_redraw()

func _draw() -> void:
	if _shown <= 0.0:
		return
	var sway := sin(Time.get_ticks_msec() * 0.004) * 2.5
	var middle := _rect.get_center().y
	var tint := Color(1, 1, 1, _shown)
	draw_texture_rect(GEM, Rect2(_rect.position.x - 40 - sway, middle - 21, 44, 42), false, tint)
	draw_texture_rect(GEM, Rect2(_rect.end.x - 4 + sway, middle - 21, -44, 42), false, tint)
