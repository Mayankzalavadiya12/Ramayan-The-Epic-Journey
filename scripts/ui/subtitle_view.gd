class_name SubtitleView
extends VBoxContainer
## Film subtitles: the sentence that is being spoken right now, with the
## speaker's name. Used by conversations and by story scenes.

var _name := Label.new()
var _text := Label.new()
var _words := ""
var _sentences: Array = []
var _shown := -1

func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.theme_type_variation = &"Speaker"
	_text.theme_type_variation = &"Subtitle"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label: Label in [_name, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		add_child(label)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 180
	offset_right = -180
	offset_top = -230
	offset_bottom = -34

## Shows one line. Call it when the voice starts.
func open(speaker: String, id: String, text: String) -> void:
	_words = VoiceManager.words(id, text)
	_sentences = VoiceManager.sentences(id) if VoiceManager.is_speaking() else []
	_shown = -1
	_name.text = tr(speaker)
	_name.visible = not speaker.is_empty()
	_text.add_theme_font_size_override("font_size", 40 if SettingsManager.subtitles_large else 31)
	# Without a voice the words are always shown, or the story would be lost.
	visible = SettingsManager.subtitles or not VoiceManager.is_speaking()
	_text.text = _words if _sentences.is_empty() else ""
	_update()

func _process(_delta: float) -> void:
	if visible:
		_update()

func _update() -> void:
	if _sentences.is_empty() or not VoiceManager.is_speaking():
		return
	var at := VoiceManager.position() + 0.05
	var now := 0
	for i in _sentences.size():
		if at >= _sentences[i][0]:
			now = i
	if now != _shown:
		_shown = now
		_text.text = _words.substr(int(_sentences[now][1]), int(_sentences[now][2]) - int(_sentences[now][1])).strip_edges()
