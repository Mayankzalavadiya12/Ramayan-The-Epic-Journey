class_name ExitConfirm
extends CanvasLayer
## "Leave the game?" Asked from the title screen, the pause menu and the
## phone's back button, so that one stray tap never closes the game.

var _no := Button.new()

## Opens the question, unless it is already on screen.
static func ask(host: Node) -> ExitConfirm:
	var open := host.get_node_or_null("ExitConfirm") as ExitConfirm
	if open:
		return open
	var box := ExitConfirm.new()
	box.name = "ExitConfirm"
	host.add_child(box)
	return box

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 520
	box.add_theme_constant_override("separation", 20)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Exit the game?"
	title.theme_type_variation = &"Speaker"
	title.add_theme_font_size_override("font_size", 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var yes := Button.new()
	yes.name = "Yes"
	yes.text = "Exit"
	yes.theme_type_variation = &"PrimaryButton"
	yes.custom_minimum_size.y = 80
	yes.pressed.connect(_leave)
	box.add_child(yes)
	_no.name = "No"
	_no.text = "Keep playing"
	_no.custom_minimum_size.y = 80
	_no.pressed.connect(close)
	box.add_child(_no)
	_no.grab_focus.call_deferred()

func close() -> void:
	AudioManager.play("ui_click", -8.0)
	name = "ExitConfirmClosed"
	queue_free()

func _leave() -> void:
	# The story is kept; a war battle is never saved half way.
	if GameManager.state != GameManager.State.MENU and not GameManager.in_war():
		SaveManager.save_game()
	get_tree().quit()
