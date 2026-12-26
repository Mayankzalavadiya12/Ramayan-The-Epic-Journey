class_name DialogueBox
extends CanvasLayer
## A conversation. Each line is "Speaker|Text|id".
##
## With a voice, it plays like a film: the camera shows the speaker, the
## subtitle follows the voice, and the next line starts by itself.
## Without a voice, it shows the text in a panel and waits for the player.

const LETTERS_PER_SECOND := 48.0
const PAUSE := 0.4

var _queue: Array[PackedStringArray] = []
var _lines: PackedStringArray = []
var _index := 0
var _shown := 0.0
var _voiced := false
var _rest := 0.0
var _language := ""
var _stage := StoryStage.new()
var _subtitle := SubtitleView.new()
var _bars: Array[ColorRect] = []

@onready var panel: Control = $Panel
@onready var speaker: Label = $Panel/Margin/Box/Speaker
@onready var text: Label = $Panel/Margin/Box/Text
@onready var next_hint: Label = $Next

func _ready() -> void:
	visible = false
	add_child(_stage)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
	add_child(_subtitle)
	move_child(next_hint, -1)
	if GameManager.is_touch():
		next_hint.add_theme_font_size_override("font_size", 32)
		next_hint.offset_left = -240.0
		next_hint.offset_top = -66.0
	for label: Label in [speaker, text]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	EventBus.dialogue_requested.connect(_on_requested)
	$Tap.gui_input.connect(_on_tap)
	SettingsManager.changed.connect(_on_settings_changed)

func _on_requested(lines: PackedStringArray) -> void:
	_queue.append(lines)
	if not visible:
		_open()

func _open() -> void:
	_lines = _queue.pop_front()
	_index = 0
	visible = true
	if GameManager.state == GameManager.State.PLAYING:
		GameManager.state = GameManager.State.DIALOGUE
	_show_line()

func _part(index: int, part: int) -> String:
	return _lines[index].get_slice("|", part) if index >= 0 and index < _lines.size() and _lines[index].get_slice_count("|") > part else ""

## The other person in the conversation: the last or next different speaker.
func _listener() -> String:
	var now := _part(_index, 0)
	for index: int in [_index - 1, _index + 1, _index - 2, _index + 2]:
		var other := _part(index, 0)
		if not other.is_empty() and other != now and other != "Narrator":
			return other
	return "Rama" if now != "Rama" else ""

func _show_line() -> void:
	var who := _part(_index, 0)
	var words := _part(_index, 1)
	var id := _part(_index, 2)
	_language = SettingsManager.language
	_rest = 0.0
	_shown = 0.0
	_voiced = VoiceManager.say(who, id) > 0.0
	_stage.speak(who, _listener(), _voiced)
	panel.visible = not _voiced
	next_hint.visible = _voiced
	for i in 2:
		_bars[i].visible = _voiced
		var height := get_viewport().get_visible_rect().size.y * (0.09 if i == 0 else 0.17)
		_bars[i].offset_bottom = height if i == 0 else 0.0
		_bars[i].offset_top = 0.0 if i == 0 else -height
	if _voiced:
		_subtitle.open(who, id, words)
		return
	_subtitle.visible = false
	speaker.text = tr(who)
	speaker.visible = not who.is_empty()
	text.text = VoiceManager.words(id, words)
	text.add_theme_font_size_override("font_size", 32 if SettingsManager.subtitles_large else 25)
	text.visible_characters = 0

func _process(delta: float) -> void:
	if not visible:
		return
	if _voiced:
		if not VoiceManager.is_speaking():
			_rest += delta
			if _rest > PAUSE:
				_next()
	elif text.visible_characters >= 0:
		_shown += delta * LETTERS_PER_SECOND
		text.visible_characters = int(_shown)
		if _shown >= text.text.length():
			text.visible_characters = -1

func is_filming() -> bool:
	return _stage.is_filming()

## The player pressed a button: finish this line, or go to the next one.
func advance() -> void:
	if not visible or get_tree().paused:
		return
	if not _voiced and text.visible_characters >= 0:
		text.visible_characters = -1
		return
	AudioManager.play("ui_click", -14.0)
	_next()

func _next() -> void:
	VoiceManager.stop()
	_stage.hush()
	_index += 1
	if _index < _lines.size():
		_show_line()
		return
	visible = false
	_stage.finish()
	if GameManager.state == GameManager.State.DIALOGUE:
		GameManager.state = GameManager.State.PLAYING
	EventBus.dialogue_finished.emit()
	if not _queue.is_empty() and not visible:
		_open()

## A new language or voice setting starts the current line again.
func _on_settings_changed() -> void:
	if visible and (_language != SettingsManager.language or (_voiced and not SettingsManager.voice)):
		_show_line()
	elif visible and _voiced:
		_subtitle.visible = SettingsManager.subtitles

func _exit_tree() -> void:
	VoiceManager.stop()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action in ["interact", "jump", "shoot", "ui_accept"]:
		if event.is_action_pressed(action):
			advance()
			get_viewport().set_input_as_handled()
			return

func _on_tap(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
