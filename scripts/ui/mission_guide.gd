class_name MissionGuide
extends CanvasLayer
## Says what to do before a mission begins, and waits for the player.
## Only the missions listed here have a card.

signal closed

## mission id: [what to do, how to do it on a computer, how to do it on a phone]
const CARDS := {
	"ch9_m02": [["Meet your three brothers: Lakshmana, Bharata and Shatrughna.", "Follow the golden marker to each of them."],
		"Move with W A S D and look with the mouse. When you are close, press E to speak.",
		"Move with your left thumb and look with your right. When you are close, tap the talk button."],
	"ch9_m03": [["Go east to the training ground and speak with Guru Vasishtha.", "Then hit the targets with 8 arrows."],
		"Press E to speak. Hold the left mouse button to draw the bow, aim, and let go.",
		"Tap the talk button to speak. Hold the bow button to draw, drag to aim, and let go."],
	"ch9_m06": [["Change to the Agni arrow, then light the three fire altars.", "One miss or one wrong arrow fails the mission."],
		"Press Q to change arrow. Hold the left mouse button to draw, aim at the glowing ring, and let go.",
		"Tap the arrow button to change arrow. Hold the bow button to draw, drag to aim at the glowing ring, and let go."],
	"ch9_m07": [["Change to the Varuna arrow, then put out the three fires.", "One miss or one wrong arrow fails the mission."],
		"Press Q to change arrow. Hold the left mouse button to draw, aim at the glowing ring, and let go.",
		"Tap the arrow button to change arrow. Hold the bow button to draw, drag to aim at the glowing ring, and let go."],
	"ch9_m08": [["Change to the Vayu arrow, then turn the three wind wheels.", "One miss or one wrong arrow fails the mission."],
		"Press Q to change arrow. Hold the left mouse button to draw, aim at the glowing ring, and let go.",
		"Tap the arrow button to change arrow. Hold the bow button to draw, drag to aim at the glowing ring, and let go."],
	"ch9_m04": [["Collect 3 flower baskets and 2 pots of Sarayu water.", "Then return to the palace."],
		"Follow the golden marker. When you are close, press E to pick up.",
		"Follow the golden marker. When you are close, tap the button to pick up."],
}

var _button := Button.new()
var _age := 0.0
var _done := false

static func has_card(id: String) -> bool:
	return CARDS.has(id)

func open(mission: MissionData) -> void:
	layer = 15
	var card: Array = CARDS[mission.id]
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 900
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	_label(box, tr(mission.title), &"Speaker", 40)
	for i in card[0].size():
		_label(box, "%d.  %s" % [i + 1, tr(card[0][i])], &"Subtitle", 30)
	var how := _label(box, tr(card[2 if GameManager.is_touch() else 1]), &"Subtitle", 26)
	how.modulate = Color(1.0, 0.86, 0.55)
	_button.text = "Start mission"
	_button.custom_minimum_size = Vector2(340, 80)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(close)
	box.add_child(_button)
	GameManager.state = GameManager.State.DIALOGUE
	_button.grab_focus.call_deferred()

func _label(parent: Node, text: String, variation: StringName, size: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	parent.add_child(label)
	return label

func _process(delta: float) -> void:
	_age += delta

func _unhandled_input(event: InputEvent) -> void:
	for action in ["interact", "jump", "ui_accept"]:
		if event.is_action_pressed(action):
			close()
			get_viewport().set_input_as_handled()
			return

## A press left over from the film must not close the card at once.
func close() -> void:
	if _done or _age < 0.4:
		return
	_done = true
	AudioManager.play("ui_click", -14.0)
	GameManager.state = GameManager.State.PLAYING
	closed.emit()
	queue_free()
