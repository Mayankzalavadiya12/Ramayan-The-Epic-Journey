extends Node
## Device settings: graphics, sound and controls. Stored apart from the save game.

signal changed

const PATH := "user://settings.cfg"
const QUALITY_NAMES: PackedStringArray = ["Low", "Medium", "High"]
## Language codes for text and voices, and how the menu shows them.
const LANGUAGES: PackedStringArray = ["en", "hi"]
const LANGUAGE_NAMES: PackedStringArray = ["English", "हिन्दी"]

var quality := 1
var music := 0.7
var effects := 0.9
var language := "en"
var voice := true
var voice_volume := 1.0
var subtitles := true
var look_speed := 1.0
var invert_y := false
var subtitles_large := false
var fullscreen := false
## For testing only (debug builds): opens every chapter. Off until you turn it on.
var test_unlock_all := false

func _ready() -> void:
	if OS.get_locale_language() == "hi":
		language = "hi"
	if OS.has_feature("mobile"):
		subtitles_large = true # A phone screen is small.
		quality = 0 if OS.get_memory_info().get("physical", 0) < 5_000_000_000 else 1
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in _keys():
			set(key, file.get_value("settings", key, get(key)))
	apply()

func _keys() -> PackedStringArray:
	return ["quality", "music", "effects", "look_speed", "invert_y", "language", "voice", "voice_volume", "subtitles", "subtitles_large", "fullscreen", "test_unlock_all"]

func update(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	var file := ConfigFile.new()
	for k in _keys():
		file.set_value("settings", k, get(k))
	file.save(PATH)

func apply() -> void:
	_set_bus("Music", music)
	_set_bus("Effects", effects)
	_set_bus("Voice", voice_volume)
	if TranslationServer.get_locale() != language:
		TranslationServer.set_locale(language)
	var viewport := get_viewport()
	viewport.scaling_3d_scale = render_scale(quality, DisplayServer.window_get_size().y, OS.has_feature("mobile"))
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X][quality]
	viewport.mesh_lod_threshold = [3.0, 1.5, 1.0][quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	Engine.max_fps = [30, 60, 60][quality] if OS.has_feature("mobile") else 60
	if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(wanted)
	changed.emit()

## A sharp phone screen would make the GPU draw far more than can be seen,
## and heat the phone, so the 3D picture is also limited in height.
func render_scale(level: int, screen_height: int, phone: bool) -> float:
	var scale: float = [0.6, 0.8, 1.0][level]
	if phone and screen_height > 0:
		scale = minf(scale, [648.0, 810.0, 1080.0][level] / screen_height)
	return clampf(scale, 0.5, 1.0)

func grass_density() -> float:
	return [0.0, 0.55, 1.0][quality]

func shadow_distance() -> float:
	return [28.0, 48.0, 80.0][quality]

func _set_bus(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))
		AudioServer.set_bus_mute(index, value < 0.01)
