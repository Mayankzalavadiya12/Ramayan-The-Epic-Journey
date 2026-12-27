class_name GuestNotice
extends CanvasLayer
## Shown when a guest is beaten: the chapter must be played from its beginning,
## and signing in keeps the progress safe.

var _busy := false

func _ready() -> void:
	name = "GuestNotice"
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.0, 0.0, 0.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 760
	box.add_theme_constant_override("separation", 18)
	centre.add_child(box)
	_label(box, "Chapter failed", &"Speaker", 52)
	_label(box, "You are playing as a guest.", &"Subtitle", 34)
	_label(box, "The chapter starts again from the beginning. Sign in or create an account with Google to save your progress and earn diamonds.", &"Subtitle", 26)
	var sign_in := _button(box, "Sign In", &"PrimaryButton", _sign_in)
	sign_in.name = "SignIn"
	_button(box, "Restart chapter", &"NavButton", _restart).name = "Restart"
	sign_in.grab_focus.call_deferred()
	GameManager.update_mouse()

func _label(box: Node, text: String, variation: StringName, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)

func _button(box: Node, text: String, variation: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size.y = 76
	button.pressed.connect(func() -> void:
		if not _busy:
			_busy = true
			AudioManager.play("ui_click", -8.0)
			action.call())
	box.add_child(button)
	return button

## To the sign-in page. The chapter is already set back to its beginning.
func _sign_in() -> void:
	GameManager.open_account_page = true
	GameManager.to_menu()

func _restart() -> void:
	var mission := GameManager.find_mission(str(SaveManager.data.get("mission", "")))
	GameManager.start_chapter(mission.chapter)
