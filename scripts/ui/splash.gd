extends Control
## The first screen: the emblem, then the name of the game, then the main menu.
## A tap or any key skips it.

const MENU := "res://scenes/main_menu/main_menu.tscn"
const LOGOS := {"en": preload("res://assets/textures/ui/logo_en.png"), "hi": preload("res://assets/textures/ui/logo_hi.png")}
const SHOWN_FOR := 4.2

var _time := 0.0
var _leaving := false

@onready var picture: TextureRect = $Picture
@onready var rays: TextureRect = $Middle/Rays
@onready var emblem: TextureRect = $Middle/Emblem
@onready var title: TextureRect = $Middle/Title
@onready var line: Label = $Middle/Line

func _ready() -> void:
	ResourceLoader.load_threaded_request(MENU) # Loads while the name is shown.
	title.texture = LOGOS.get(SettingsManager.language, LOGOS["en"])
	for part: Control in [picture, rays, title, line]:
		part.modulate.a = 0.0
	AudioManager.play("conch", -10.0, 0.0)
	var tween := create_tween().set_parallel()
	# The emblem is already there: the engine shows it while it starts.
	tween.tween_property(picture, "modulate:a", 1.0, 1.4)
	tween.tween_property(rays, "modulate:a", 0.75, 1.6).set_delay(0.2)
	tween.tween_property(title, "modulate:a", 1.0, 0.9).set_delay(0.7)
	tween.tween_property(title, "scale", Vector2.ONE, 1.1).from(Vector2(0.86, 0.86)).set_delay(0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(line, "modulate:a", 1.0, 0.8).set_delay(1.6)

func _process(delta: float) -> void:
	_time += delta
	rays.rotation += delta * 0.06
	if _time > SHOWN_FOR:
		_leave()

func _input(event: InputEvent) -> void:
	var pressed: bool = event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton)
	if pressed and _time > 0.5:
		get_viewport().set_input_as_handled()
		_leave()

func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	SceneLoader.switch_to(MENU)
