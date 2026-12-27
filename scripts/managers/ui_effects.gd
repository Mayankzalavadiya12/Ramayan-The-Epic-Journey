extends Node
const TOUCH_HEIGHT := 80.0
## Motion for the whole interface. Every button in the game gets the same
## feel by itself: it grows a little when chosen and sinks when pressed.
## Pages use open() and cascade() to appear.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_diamond()
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is BaseButton:
			_dress(node))

## The diamond is a character (U+E000) that every font of the game borrows.
func _add_diamond() -> void:
	var diamond: Font = load("res://assets/fonts/Diamond.ttf")
	for path: String in ["Mukta-Regular", "Mukta-SemiBold", "YatraOne-Regular"]:
		var font: FontFile = load("res://assets/fonts/%s.ttf" % path)
		if not font.fallbacks.has(diamond):
			var fallbacks := font.fallbacks.duplicate()
			fallbacks.append(diamond)
			font.fallbacks = fallbacks

func _dress(button: BaseButton) -> void:
	if button.has_meta("dressed"):
		return
	button.set_meta("dressed", true)
	if GameManager.is_touch(): # Tall enough for a thumb.
		button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, TOUCH_HEIGHT)
	button.offset_transform_enabled = true
	button.offset_transform_visual_only = true
	button.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			AudioManager.play("ui_click", -24.0, 0.02)
			_scale(button, 1.035))
	button.focus_entered.connect(_scale.bind(button, 1.035))
	for quiet: Signal in [button.mouse_exited, button.focus_exited]:
		quiet.connect(func() -> void:
			if not button.has_focus() and not button.is_hovered():
				_scale(button, 1.0))
	button.button_down.connect(_scale.bind(button, 0.955, 0.06))
	button.button_up.connect(func() -> void: _scale(button, 1.035 if button.is_hovered() or button.has_focus() else 1.0))

func _scale(button: BaseButton, amount: float, time := 0.16) -> void:
	var tween := _fresh(button, "scale_tween")
	tween.tween_property(button, "offset_transform_scale", Vector2(amount, amount), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _fresh(node: Control, key: String) -> Tween:
	var old: Tween = node.get_meta(key) if node.has_meta(key) else null
	if old:
		old.kill()
	var tween := node.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	node.set_meta(key, tween)
	return tween

## A page or panel fades in and grows to its place.
func open(page: Control) -> void:
	page.offset_transform_enabled = true
	page.offset_transform_visual_only = true
	page.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	page.offset_transform_scale = Vector2(0.94, 0.94)
	page.modulate.a = 0.0
	var tween := _fresh(page, "open_tween").set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(page, "modulate:a", 1.0, 0.28)
	tween.tween_property(page, "offset_transform_scale", Vector2.ONE, 0.38)

## The children of a list appear one after another.
func cascade(list: Control, from := Vector2(-70, 0), step := 0.055, delay := 0.0) -> void:
	var index := 0
	for child: Control in list.get_children().filter(func(node: Node) -> bool: return node is Control and node.visible and not node.is_queued_for_deletion()):
		child.offset_transform_enabled = true
		child.offset_transform_visual_only = true
		child.offset_transform_position = from
		child.modulate.a = 0.0
		var wait := delay + index * step
		var tween := _fresh(child, "open_tween").set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(child, "modulate:a", 1.0, 0.35).set_delay(wait)
		tween.tween_property(child, "offset_transform_position", Vector2.ZERO, 0.5).set_delay(wait)
		index += 1
