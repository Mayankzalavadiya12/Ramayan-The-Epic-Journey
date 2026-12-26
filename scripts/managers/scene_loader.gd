extends CanvasLayer
## Fades out, loads the next scene in the background, then fades in.

const TIPS: PackedStringArray = [
	"Hold the bow longer for a stronger shot.",
	"Dodge just before an enemy strikes.",
	"Follow the golden marker to your next goal.",
	"Stamina returns quickly when you stop running.",
	"Aim for the head to do double damage.",
]

const NIGHT := Color(0.022, 0.034, 0.066)
const TEXTURES := "res://assets/textures/%s"

## The new picture is now fully on screen: films and voices may begin.
signal revealed

## Frames drawn behind the cover before it opens. A phone builds its shaders
## in the first frames, which would otherwise stutter or show black.
const WARM_UP := 6

var busy := false
var _shade: ColorRect
var _title: Label
var _tip: Label
var _bar: ProgressBar
var _picture: TextureRect
var _wheel: TextureRect
var _divider: TextureRect

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = ColorRect.new()
	_shade.color = NIGHT
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_picture = _image(_shade, "menu/story_background.jpg", Vector2.ZERO)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.modulate = Color(0.40, 0.41, 0.52)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	_shade.add_child(box)
	_wheel = _image(box, "ui/wheel.png", Vector2(150, 150))
	_wheel.pivot_offset = Vector2(75, 75)
	_title = _label(box, "Title")
	_divider = _image(box, "ui/divider.png", Vector2(560, 34))
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(460, 14)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.show_percentage = false
	box.add_child(_bar)
	_tip = _label(box, "Subtitle")
	_decorate(false, "")
	visible = false

func _image(parent: Node, file: String, size: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load(TEXTURES % file)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = size
	image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image

func _process(delta: float) -> void:
	if visible:
		_wheel.rotation = fposmod(_wheel.rotation + delta * 0.9, TAU)

## The picture, wheel and tip show while loading. A short blink is plain.
func _decorate(loading: bool, title: String) -> void:
	for part: Control in [_picture, _wheel, _bar, _tip]:
		part.visible = loading
	_divider.visible = not title.is_empty()

func _label(parent: Node, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func change_scene(path: String, title := "") -> void:
	if busy:
		return
	busy = true
	_title.text = title
	_tip.text = TIPS[randi() % TIPS.size()]
	_bar.value = 0
	_decorate(not title.is_empty(), title)
	await fade_out()
	get_tree().paused = false
	ResourceLoader.load_threaded_request(path)
	var progress: Array = []
	while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_bar.value = progress[0] * 100.0
		await get_tree().process_frame
	_bar.value = 100
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		push_error("Could not load scene: " + path)
	else:
		get_tree().change_scene_to_packed(packed)
		await get_tree().scene_changed
		for i in WARM_UP:
			await get_tree().process_frame
	busy = false
	await fade_in()
	_decorate(false, "") # The next film or blink is plain.
	revealed.emit()

## True while the screen is hidden or still fading.
func is_covering() -> bool:
	return busy or visible

func until_revealed() -> void:
	while is_covering():
		await get_tree().process_frame

## A plain, soft change to a scene that is already being loaded (the splash screen uses it).
func switch_to(path: String) -> void:
	busy = true
	await fade_out()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path))
	await get_tree().scene_changed
	for i in WARM_UP:
		await get_tree().process_frame
	busy = false
	await fade_in(0.7)
	revealed.emit()

func fade_out(time := 0.45) -> void:
	if not visible:
		_shade.modulate.a = 0.0
		visible = true
	var tween := create_tween()
	tween.tween_property(_shade, "modulate:a", 1.0, time)
	await tween.finished

func fade_in(time := 0.6) -> void:
	var tween := create_tween()
	tween.tween_property(_shade, "modulate:a", 0.0, time)
	await tween.finished
	visible = false

## A short black moment inside a level, for example when crossing a river.
func blink(action: Callable, title := "") -> void:
	if busy:
		return
	busy = true
	_title.text = title
	_decorate(false, title)
	await fade_out()
	action.call()
	await get_tree().create_timer(0.5 if title.is_empty() else 1.6).timeout
	busy = false
	await fade_in()
