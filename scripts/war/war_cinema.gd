class_name WarCinema
extends CanvasLayer
## Camera work of the War section: the flight over the armies, the entrance of
## a great enemy, and the circling view of an astra or a victory.

var camera := Camera3D.new()
var playing := false
var dialogue: DialogueBox
var _bars: Array[ColorRect] = []
var _skip := Button.new()
var _skipped := false

func _ready() -> void:
	layer = 4
	camera.fov = 52.0
	camera.far = 900.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
	_skip.text = "Skip"
	_skip.theme_type_variation = &"NavButton"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.offset_left = -220
	_skip.offset_top = -86
	_skip.offset_right = -30
	_skip.offset_bottom = -24
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.pressed.connect(skip)
	add_child(_skip)
	_frame(false, false)

func _frame(bars: bool, can_skip: bool) -> void:
	var height := get_viewport().get_visible_rect().size.y * 0.1
	for i in 2:
		_bars[i].visible = bars
		_bars[i].offset_top = 0.0 if i == 0 else -height
		_bars[i].offset_bottom = height if i == 0 else 0.0
	_skip.visible = can_skip

func skip() -> void:
	if playing:
		_skipped = true

func _unhandled_input(event: InputEvent) -> void:
	if playing and _skip.visible and (event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")):
		skip()
		get_viewport().set_input_as_handled()

## Each shot is [camera from, camera to, look from, look to, seconds].
func fly(shots: Array) -> void:
	_skipped = false
	playing = true
	_frame(true, true)
	for shot: Array in shots:
		var time := 0.0
		camera.make_current()
		while time < shot[4] and not _skipped:
			var t := smoothstep(0.0, 1.0, time / shot[4])
			camera.look_at_from_position(shot[0].lerp(shot[1], t), shot[2].lerp(shot[3], t))
			await get_tree().process_frame
			if not is_inside_tree():
				return
			if not get_tree().paused:
				time += get_process_delta_time()
	_finish()

## Circles around a point. "seconds" are real seconds, also in slow motion.
func orbit(centre: Vector3, radius: float, height: float, seconds: float, bars := true, can_skip := false) -> void:
	_skipped = false
	playing = true
	_frame(bars, can_skip)
	var from := get_viewport().get_camera_3d().global_position - centre
	var start := atan2(from.x, from.z) + 0.35
	var time := 0.0
	camera.make_current()
	while time < seconds and not _skipped:
		var angle := start + time * 0.45
		var at := centre + Vector3(sin(angle) * radius, height, cos(angle) * radius)
		at.z = maxf(at.z, -32.0) # Stay in front of the city wall.
		camera.look_at_from_position(at, centre + Vector3.UP * 0.9)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			time += get_process_delta_time() / maxf(Engine.time_scale, 0.05)
	_finish()

func _finish() -> void:
	playing = false
	_frame(false, false)
	if dialogue == null or not dialogue.is_filming():
		GameManager.player.camera_rig.camera.make_current()
