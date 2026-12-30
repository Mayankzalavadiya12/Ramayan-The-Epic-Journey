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
	"astra": {"offset": Vector2(-250, -350), "radius": 60.0, "icon": preload("res://assets/textures/ui/icon_astra.png"), "war": true},
	"block": {"offset": Vector2(-450, -105), "radius": 50.0, "icon": preload("res://assets/textures/ui/icon_shield.png"), "war": true},
	"strike": {"offset": Vector2(-465, -245), "radius": 48.0, "icon": preload("res://assets/textures/ui/icon_sword.png"), "war": true},
	"pause": {"offset": Vector2(-60, 0), "radius": 46.0, "icon": preload("res://assets/textures/ui/icon_pause.png")},
}

var _player: Player
var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _stick_value := Vector2.ZERO
var _look_finger := -1
var _pressed := {}
var _interact := ""
## The finger on the action button, and when the controls last appeared.
var _action_finger := -1
var _shown_at := 0
var _box := StyleBoxFlat.new()
## Set for a hero who fights without a bow.
var bow_icon: Texture2D
## Set in the War section: it handles the shield, the strike and the astra.
var war: WarCombat
var astra_bar: AstraBar

func _hidden(key: String) -> bool:
	return (key == "arrow" and bow_icon != null) \
		or (BUTTONS[key].has("war") and war == null)

func setup(player: Player) -> void:
	_player = player

func set_interact(text: String) -> void:
	_interact = text
	queue_redraw()

## The wide button that does what E does on a computer. It is only there
## when something can be used.
func interact_rect() -> Rect2:
	if _interact.is_empty():
		return Rect2()
	var words := get_theme_default_font().get_string_size(_interact, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	var box := Vector2(clampf(words + 150.0, 300.0, 520.0), 100.0)
	return Rect2(Vector2((size.x - box.x) * 0.5, size.y - 230.0), box)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			if is_visible_in_tree():
				_shown_at = Time.get_ticks_msec()
			else:
				_release_all()
		# While paused, or away in another app, the lifted finger is never
		# reported, and the stick would stay stuck.
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE:
			_release_all()
			queue_redraw()

func _release_all() -> void:
	_stick_finger = -1
	_look_finger = -1
	_stick_value = Vector2.ZERO
	_action_finger = -1
	_pressed.clear()
	Input.action_release("run")
	if is_instance_valid(_player):
		_player.touch_move = Vector2.ZERO
		_player.touch_shoot = false
		_player.touch_jump = false
	if war:
		war.touch_block = false

func _process(_delta: float) -> void:
	if not _interact.is_empty() and is_visible_in_tree():
		queue_redraw() # The action button breathes.

func _center(key: String) -> Vector2:
	if key == "pause":
		return Vector2(size.x - 62, 246)
	return size + BUTTONS[key]["offset"]

func _button_at(at: Vector2) -> String:
	for key: String in BUTTONS:
		if _hidden(key):
			continue
		if at.distance_to(_center(key)) < BUTTONS[key]["radius"] * 1.15:
			return key
	return ""

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _player == null or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		# A finger is reported in screen units, but the buttons are drawn inside
		# this control, which stands in from the notch and rounded corners.
		var at: Vector2 = get_global_transform().affine_inverse() * event.position
		if event.pressed:
			_press(event.index, at)
		else:
			_release(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			var to: Vector2 = get_global_transform().affine_inverse() * event.position
			_stick_value = ((to - _stick_center) / STICK_RADIUS).limit_length(1.0)
			_player.touch_move = _stick_value
			# Pushing the stick well past its edge starts a sprint.
			if to.distance_to(_stick_center) > STICK_RADIUS * 1.35:
				Input.action_press("run")
			else:
				Input.action_release("run")
			queue_redraw()
		elif event.index == _look_finger or _pressed.get(event.index, "") == "bow":
			_player.camera_rig.look(event.relative, true)

func _press(finger: int, at: Vector2) -> void:
	# The tap that closed a talk must not press whatever appears under it.
	var fresh := Time.get_ticks_msec() - _shown_at < 250
	if interact_rect().grow(14.0).has_point(at):
		if not fresh and _action_finger < 0:
			_action_finger = finger
			_player.interactor.interact()
		return
	var key := _button_at(at)
	# A round button under the finger comes before the row's generous edges.
	if key.is_empty() and not fresh and astra_bar and astra_bar.tap(get_global_transform() * at):
		return
	if fresh and not key.is_empty():
		return
	if not key.is_empty():
		_pressed[finger] = key
		match key:
			"bow": _player.touch_shoot = true
			"jump":
				_player.touch_jump = true # Held, it also flies higher.
				_player.jump()
			"dodge": _player.dodge()
			"arrow": _player.bow.next_arrow()
			"pause": GameManager.back_pressed.emit()
			"astra": war.use_astra()
			"block": war.touch_block = true
			"strike": war.strike()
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
	if finger == _action_finger:
		_action_finger = -1
	if _pressed.get(finger, "") == "jump":
		_player.touch_jump = false
	if _pressed.get(finger, "") == "bow":
		_player.touch_shoot = false
	if _pressed.get(finger, "") == "block" and war:
		war.touch_block = false
	_pressed.erase(finger)

func _draw() -> void:
	var center := _stick_center if _stick_finger >= 0 else Vector2(190, size.y - 185)
	_round(ROUND, center, STICK_RADIUS, Color(1, 1, 1, 0.55))
	var knob := center + _stick_value * STICK_RADIUS * 0.7
	draw_texture_rect(KNOB, Rect2(knob - Vector2(62, 62), Vector2(124, 124)), false, Color(1, 1, 1, 0.9))
	for key: String in BUTTONS:
		if _hidden(key):
			continue
		var at := _center(key)
		var down: bool = _pressed.values().has(key)
		var radius: float = BUTTONS[key]["radius"] * (0.93 if down else 1.0)
		var main := key == "bow"
		_round(ROUND_RED if main else ROUND, at, radius, Color(1, 1, 1, 1.0 if down else 0.82))
		var icon: Texture2D = bow_icon if key == "bow" and bow_icon else BUTTONS[key]["icon"]
		var half := Vector2.ONE * radius * 0.60
		draw_texture_rect(icon, Rect2(at - half, half * 2), false)
	_draw_action()

func _draw_action() -> void:
	var rect := interact_rect()
	if not rect.has_area():
		return
	var down := _action_finger >= 0
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	if down:
		rect = rect.grow(-4.0)
	_box.bg_color = Color(0.62, 0.13, 0.08, 0.95) if down else Color(0.48, 0.09, 0.07, 0.9)
	_box.set_corner_radius_all(int(rect.size.y * 0.5))
	_box.set_border_width_all(4)
	_box.border_color = Color("d9a441").lerp(Color("ffe49a"), glow)
	_box.shadow_color = Color(1.0, 0.72, 0.25, 0.20 + 0.20 * glow)
	_box.shadow_size = 14
	draw_style_box(_box, rect)
	var icon: Texture2D = preload("res://assets/textures/ui/icon_hand.png")
	draw_texture_rect(icon, Rect2(rect.position + Vector2(30, 24), Vector2(52, 52)), false)
	draw_string(get_theme_default_font(), rect.position + Vector2(92, 63), _interact, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 122, 36, Color(1, 0.95, 0.82))

func _round(texture: Texture2D, at: Vector2, radius: float, tint: Color) -> void:
	# The gold ring sits at 84 of 96 parts of the picture.
	var half := Vector2.ONE * radius * 96.0 / 86.0
	draw_texture_rect(texture, Rect2(at - half, half * 2), false, tint)
