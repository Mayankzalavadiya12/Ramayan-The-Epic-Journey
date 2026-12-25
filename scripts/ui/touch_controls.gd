class_name TouchControls
extends Control
## Phone controls: a floating stick on the left, drag to look on the right,
## and round buttons. Several fingers work at the same time.

const STICK_RADIUS := 95.0
const ROUND := preload("res://assets/textures/ui/round.png")
const ROUND_RED := preload("res://assets/textures/ui/round_red.png")
const KNOB := preload("res://assets/textures/ui/knob.png")
const BUTTONS := {
	"bow": {"offset": Vector2(-150, -165), "radius": 74.0, "icon": preload("res://assets/textures/ui/icon_bow.png")},
	"jump": {"offset": Vector2(-300, -95), "radius": 52.0, "icon": preload("res://assets/textures/ui/icon_jump.png")},
	"dodge": {"offset": Vector2(-320, -230), "radius": 50.0, "icon": preload("res://assets/textures/ui/icon_dodge.png")},
	"arrow": {"offset": Vector2(-105, -335), "radius": 46.0, "icon": preload("res://assets/textures/ui/icon_arrow.png")},
	"interact": {"offset": Vector2(-250, -350), "radius": 56.0, "icon": preload("res://assets/textures/ui/icon_hand.png")},
	"pause": {"offset": Vector2(-60, 0), "radius": 34.0, "icon": preload("res://assets/textures/ui/icon_pause.png")},
}

var _player: Player
var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _look_finger := -1
var _pressed := {}
var _interact := ""

func setup(player: Player) -> void:
	_player = player

func set_interact(text: String) -> void:
	_interact = text
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release_all()

func _release_all() -> void:
	_stick_finger = -1
	_look_finger = -1
	_stick_value = Vector2.ZERO
	_pressed.clear()
	Input.action_release("run")
	if is_instance_valid(_player):
		_player.touch_move = Vector2.ZERO
		_player.touch_shoot = false

func _center(key: String) -> Vector2:
	if key == "pause":
		return Vector2(size.x - 62, 246)
	return size + BUTTONS[key]["offset"]

func _button_at(at: Vector2) -> String:
	for key: String in BUTTONS:
		if key == "interact" and _interact.is_empty():
			continue
		if at.distance_to(_center(key)) < BUTTONS[key]["radius"] * 1.15:
			return key
	return ""

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _player == null or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_stick_value = ((event.position - _stick_center) / STICK_RADIUS).limit_length(1.0)
			_player.touch_move = _stick_value
			# Pushing the stick well past its edge starts a sprint.
			if event.position.distance_to(_stick_center) > STICK_RADIUS * 1.35:
				Input.action_press("run")
			else:
				Input.action_release("run")
			queue_redraw()
		elif event.index == _look_finger or _pressed.get(event.index, "") == "bow":
			_player.camera_rig.look(event.relative, true)

func _press(finger: int, at: Vector2) -> void:
	var key := _button_at(at)
	if not key.is_empty():
		_pressed[finger] = key
		match key:
			"bow": _player.touch_shoot = true
			"jump": _player.jump()
			"dodge": _player.dodge()
			"arrow": _player.bow.next_arrow()
			"interact": _player.interactor.interact()
			"pause": GameManager.back_pressed.emit()
	elif at.x < size.x * 0.42 and _stick_finger < 0:
		_stick_finger = finger
		_stick_center = at
		_stick_value = Vector2.ZERO
	elif _look_finger < 0:
		_look_finger = finger

func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_stick_value = Vector2.ZERO
		_player.touch_move = Vector2.ZERO
		Input.action_release("run")
	if finger == _look_finger:
		_look_finger = -1
	if _pressed.get(finger, "") == "bow":
		_player.touch_shoot = false
	_pressed.erase(finger)

func _draw() -> void:
	var center := _stick_center if _stick_finger >= 0 else Vector2(190, size.y - 185)
	_round(ROUND, center, STICK_RADIUS, Color(1, 1, 1, 0.55))
	var knob := center + _stick_value * STICK_RADIUS * 0.7
	draw_texture_rect(KNOB, Rect2(knob - Vector2(62, 62), Vector2(124, 124)), false, Color(1, 1, 1, 0.9))
	for key: String in BUTTONS:
		if key == "interact" and _interact.is_empty():
			continue
		var at := _center(key)
		var down: bool = _pressed.values().has(key)
		var radius: float = BUTTONS[key]["radius"] * (0.93 if down else 1.0)
		var main := key == "bow" or key == "interact"
		_round(ROUND_RED if main else ROUND, at, radius, Color(1, 1, 1, 1.0 if down else 0.82))
		var icon: Texture2D = BUTTONS[key]["icon"]
		if key != "interact":
			var half := Vector2.ONE * radius * 0.60
			draw_texture_rect(icon, Rect2(at - half, half * 2), false)
			continue
		var half := Vector2.ONE * radius * 0.42
		draw_texture_rect(icon, Rect2(at - half - Vector2(0, radius * 0.22), half * 2), false)
		draw_string(get_theme_default_font(), at + Vector2(-radius, radius * 0.55), _interact.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 21, Color(1, 0.95, 0.85))

func _round(texture: Texture2D, at: Vector2, radius: float, tint: Color) -> void:
	# The gold ring sits at 84 of 96 parts of the picture.
	var half := Vector2.ONE * radius * 96.0 / 86.0
	draw_texture_rect(texture, Rect2(at - half, half * 2), false, tint)
