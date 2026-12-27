class_name CinematicPlayer
extends CanvasLayer
## Plays a CinematicData resource: moving camera, voices,
## black bars, subtitles, skip.

var _skip := false
var _next := false
var _camera: Camera3D
var _bars: Array[ColorRect] = []
var _subtitle: SubtitleView
var _stage: StoryStage
var _skip_button: Button
var _shade: ColorRect
var _cues: FilmCues
var _playing := false

func _ready() -> void:
	layer = 20
	_camera = Camera3D.new()
	add_child(_camera)
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
	_subtitle = SubtitleView.new()
	add_child(_subtitle)
	_stage = StoryStage.new()
	add_child(_stage)
	_skip_button = Button.new()
	_skip_button.text = "Skip"
	_skip_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_button.offset_left = -170
	_skip_button.offset_right = -30
	_skip_button.offset_top = 20
	_skip_button.offset_bottom = 70
	_skip_button.pressed.connect(func() -> void: _skip = true)
	add_child(_skip_button)
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("jump") or event.is_action_pressed("interact")):
		_next = true
		get_viewport().set_input_as_handled()

## With cut, the film starts at once behind the loading screen.
func play(data: CinematicData, cut := false) -> void:
	# Two films must never run over each other: the second waits its turn.
	while _playing:
		await get_tree().process_frame
	_playing = true
	_skip = false
	GameManager.state = GameManager.State.CINEMATIC
	EventBus.cinematic_started.emit()
	if not cut:
		await SceneLoader.until_revealed()
		await SceneLoader.fade_out(0.4)
	visible = true
	for bar in _bars:
		bar.custom_minimum_size.y = get_viewport().get_visible_rect().size.y * 0.11
	# The lower bar is always tall enough for two lines of subtitles.
	_bars[1].custom_minimum_size.y = maxf(_bars[1].custom_minimum_size.y * 1.6, 180.0)
	_bars[1].offset_top = -_bars[1].custom_minimum_size.y
	_bars[0].offset_bottom = _bars[0].custom_minimum_size.y
	_camera.make_current()
	_show_party(data.show_party)
	_cues = FilmCues.new(get_parent())
	_show(data.shots[0], 0.0)
	if cut: # The first picture is ready; wait for the loading screen to go.
		_subtitle.visible = false
		await SceneLoader.until_revealed()
	else:
		SceneLoader.fade_in(0.8)
	AudioManager.music(data.music)
	for shot in data.shots:
		await _play_shot(shot)
		if _skip:
			break
	await SceneLoader.fade_out(0.5)
	_cues.finish()
	visible = false
	_show_party(true)
	GameManager.player.camera_rig.camera.make_current()
	GameManager.state = GameManager.State.PLAYING
	_playing = false
	EventBus.cinematic_finished.emit()
	SceneLoader.fade_in(0.6)

func _play_shot(shot: CinematicShot) -> void:
	_next = false
	if not shot.sound.is_empty():
		AudioManager.play(shot.sound, -5.0, 0.0)
	# The picture stays until the voice has finished.
	var spoken := VoiceManager.say(shot.speaker, shot.voice)
	var length := spoken + 0.8 if spoken > 0.0 else shot.duration
	_cues.start(shot.cues)
	_stage.speak(shot.speaker)
	_subtitle.open(shot.speaker, shot.voice, shot.text)
	var time := 0.0
	var from := _shade.color
	while (time < length or (VoiceManager.is_speaking() and time < length + 3.0)) and not _skip and not (_next and time > 0.6):
		_show(shot, time / length)
		_cues.update(time / length, length)
		_shade.color = from.lerp(shot.shade, minf(time / 0.7, 1.0))
		await get_tree().process_frame
		time += get_process_delta_time()
	_stage.hush()
	VoiceManager.stop()

func _show(shot: CinematicShot, t: float) -> void:
	var origin := shot.from.lerp(shot.to, smoothstep(0.0, 1.0, t))
	var look := shot.look_from.lerp(shot.look_to, smoothstep(0.0, 1.0, t))
	# Shots are framed for a wide screen. On a squarer one (a tablet) keep the
	# same width of picture, so that nobody is cut off at the sides.
	var screen := get_viewport().get_visible_rect().size
	if screen.x / screen.y < 16.0 / 9.0:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(shot.fov) * 0.5) * 16.0 / 9.0))
	else:
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.fov = shot.fov
	_camera.look_at_from_position(origin, look)

## Actors play the scene, so the real player and companions are hidden.
func _show_party(value: bool) -> void:
	GameManager.player.visible = value
	for companion: Node3D in get_tree().get_nodes_in_group("companion"):
		companion.visible = value
		if value: # Stand together, looking the same way as Rama.
			companion.model.global_rotation.y = GameManager.player.model.global_rotation.y
