class_name SettingsPanel
extends Control
## Settings screen. Used by both the main menu and the pause menu.

signal closed

const FOLDER := "res://assets/textures/ui/%s.png"

var _refreshers: Array[Callable] = []

@onready var rows: VBoxContainer = $Center/Panel/Margin/Box/Scroll/Rows

func _ready() -> void:
	visible = false
	_choice("Language", SettingsManager.LANGUAGE_NAMES, "globe", SettingsManager.LANGUAGES.find(SettingsManager.language),
		func(index: int) -> void: SettingsManager.update("language", SettingsManager.LANGUAGES[index]))
	_switch("Voices", "voice", "voice")
	_slider("Voice volume", "voice_volume", "volume", 0.0, 1.0)
	_switch("Subtitles", "subtitles", "text")
	_switch("Large subtitles", "subtitles_large", "text")
	_choice("Graphics", SettingsManager.QUALITY_NAMES, "picture", SettingsManager.quality,
		func(index: int) -> void: SettingsManager.update("quality", index))
	_slider("Music", "music", "music", 0.0, 1.0)
	_slider("Sound effects", "effects", "bell", 0.0, 1.0)
	_slider("Look speed", "look_speed", "look", 0.3, 2.0)
	_switch("Invert up and down", "invert_y", "flip")
	if not OS.has_feature("mobile"):
		_switch("Full screen", "fullscreen", "screen")
	if OS.is_debug_build():
		_switch("Unlock all chapters (testing)", "test_unlock_all", "lock")
	$Center/Panel/Margin/Box/Back.pressed.connect(close)

func open() -> void:
	for refresh in _refreshers:
		refresh.call()
	visible = true
	UiEffects.open($Center/Panel)
	UiEffects.cascade(rows, Vector2(-40, 0), 0.03, 0.08)
	$Center/Panel/Margin/Box/Back.grab_focus()

func close() -> void:
	AudioManager.play("ui_click", -8.0)
	visible = false
	closed.emit()

func _row(title: String, icon: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 72 if GameManager.is_touch() else 58
	row.add_theme_constant_override("separation", 16)
	var picture := TextureRect.new()
	picture.texture = load(FOLDER % ("icon_" + icon))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(38, 38)
	row.add_child(picture)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	control.custom_minimum_size.x = 280
	if GameManager.is_touch():
		control.custom_minimum_size.y = 64 # A slider needs room for a thumb.
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	# Keeps the controls clear of the scroll bar.
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	row.add_child(gap)
	rows.add_child(row)
	var line := ColorRect.new()
	line.color = Color(0.94, 0.75, 0.36, 0.16)
	line.custom_minimum_size.y = 1
	rows.add_child(line)

func _choice(title: String, names: PackedStringArray, icon: String, selected: int, on_selected: Callable) -> void:
	var button := OptionButton.new()
	for item in names:
		button.add_item(item)
	button.selected = selected
	button.item_selected.connect(on_selected)
	_row(title, icon, button)

func _slider(title: String, key: String, icon: String, low: float, high: float) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = SettingsManager.get(key)
	slider.value_changed.connect(func(value: float) -> void: SettingsManager.update(key, value))
	_refreshers.append(func() -> void: slider.set_value_no_signal(SettingsManager.get(key)))
	_row(title, icon, slider)

func _switch(title: String, key: String, icon: String) -> void:
	var button := CheckButton.new()
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.button_pressed = SettingsManager.get(key)
	button.text = "On" if button.button_pressed else "Off"
	button.toggled.connect(func(value: bool) -> void:
		button.text = "On" if value else "Off"
		SettingsManager.update(key, value))
	_row(title, icon, button)
