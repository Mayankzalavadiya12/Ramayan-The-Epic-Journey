class_name AstraBar
extends Control
## The row of Rama's arrows: tap one on a phone, or press its number. Each shows
## how long until it has gathered its power again. An astra the story has not
## given yet is shown locked, and says when it comes.

const SLOT := Vector2(92, 74)
const GAP := 8.0
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]

var _player: Player
var _box := StyleBoxFlat.new()

func setup(player: Player) -> void:
	_player = player
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## The arrows on show. In a lesson, only its own, and none if there is no choice.
func _held() -> Array[int]:
	var held: Array[int] = []
	if _player == null or _player.melee or _player.bow == null:
		return held
	var lesson := _player.bow.in_lesson()
	for i in _player.bow.arrows.size():
		# In a war the Brahmastra is loosed with the star button and its own
		# bar. A second, locked one on the row only misleads.
		if GameManager.in_war() and _player.bow.arrows[i].id == &"brahma" and not _player.bow.available(i):
			continue
		if not lesson or _player.bow.available(i):
			held.append(i)
	if held.size() < 2:
		held.clear()
	return held

## Why an astra cannot be chosen yet, in the player's language.
func locked_reason(arrow: ArrowData) -> String:
	if arrow.unlock_after.is_empty():
		return tr("Comes only when the story calls for it")
	var number := arrow.unlock_after.get_slice("_", 0).trim_prefix("ch").to_int()
	return tr("Locked: opens in Chapter %d") % GameManager.shown_number(number)

func _rect(slot: int, count: int) -> Rect2:
	var width := count * SLOT.x + (count - 1) * GAP
	var bottom := 14.0 if GameManager.is_touch() else 52.0
	if GameManager.in_war():
		bottom = 158.0 # Above the bar of the hero's great astra.
	var left := (size.x - width) * 0.5
	if GameManager.is_touch(): # Clear of the round buttons on the right.
		left = minf(left, size.x - 520.0 - width)
	return Rect2(Vector2(left + slot * (SLOT.x + GAP), size.y - SLOT.y - bottom), SLOT)

## Takes the arrow under a finger. True if the touch was on the row.
func tap(at: Vector2) -> bool:
	var held := _held()
	for slot in held.size():
		# Taller than it looks: a thumb near the edge of a phone is not exact.
		if _rect(slot, held.size()).grow_individual(GAP * 0.5, 26.0, GAP * 0.5, 14.0).has_point(at - global_position):
			_choose(held[slot])
			return true
	return false

func _choose(index: int) -> void:
	if not _player.bow.available(index):
		EventBus.hint.emit(locked_reason(_player.bow.arrows[index]))
		AudioManager.play("ui_click", -14.0)
		return
	if index != _player.bow.current and not _player.bow.drawing:
		_player.bow.select(index)
		AudioManager.play("ui_click", -8.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or not is_visible_in_tree() or GameManager.state != GameManager.State.PLAYING:
		return
	var slot := KEYS.find((event as InputEventKey).physical_keycode)
	var held := _held()
	if slot >= 0 and slot < held.size():
		_choose(held[slot])

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	var held := _held()
	var font := get_theme_default_font()
	for slot in held.size():
		var index := held[slot]
		var arrow := _player.bow.arrows[index]
		var rect := _rect(slot, held.size())
		var chosen := index == _player.bow.current
		var locked := not _player.bow.available(index)
		_box.bg_color = Color(0.12, 0.08, 0.05, 0.86 if chosen else 0.6)
		_box.set_corner_radius_all(14)
		_box.set_border_width_all(4 if chosen else 2)
		_box.border_color = arrow.color if chosen else Color(arrow.color, 0.45)
		draw_style_box(_box, rect)
		var middle := rect.position + Vector2(rect.size.x * 0.5, 28)
		draw_circle(middle, 15.0, Color(arrow.color, 0.3))
		draw_line(middle + Vector2(-9, 9), middle + Vector2(9, -9), arrow.color, 3.0, true)
		draw_polyline(PackedVector2Array([middle + Vector2(0, -10), middle + Vector2(10, -10), middle + Vector2(10, 0)]), arrow.color, 3.0, true)
		var title := tr(arrow.display_name).trim_suffix(" arrow").trim_suffix(" बाण")
		draw_string(font, rect.position + Vector2(2, rect.size.y - 9), title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 15, Color(1, 0.96, 0.88))
		if not GameManager.is_touch():
			draw_string(font, rect.position + Vector2(8, 18), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))
		if locked: # Dimmed, under a padlock.
			draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x - 6, rect.size.y - 28)), Color(0, 0, 0, 0.62))
			var lock := middle + Vector2(0, 4)
			draw_arc(lock + Vector2(0, -6), 8.0, PI, TAU, 16, Color(1, 0.9, 0.65), 3.5, true)
			draw_rect(Rect2(lock + Vector2(-12, -6), Vector2(24, 18)), Color(1, 0.9, 0.65))
		var left: float = _player.bow.recharging(index)
		if left > 0.0:
			var part := clampf(left / maxf(arrow.cooldown, 0.01), 0.0, 1.0)
			draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x - 6, (rect.size.y - 6) * part)), Color(0, 0, 0, 0.55))
			draw_string(font, rect.position + Vector2(0, 36), "%d" % ceili(left), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, Color.WHITE)
