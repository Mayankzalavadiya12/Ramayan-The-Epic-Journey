class_name ChallengeFailed
extends CanvasLayer
## A lesson was failed. Retry it for diamonds (signed in with Google), or start
## the chapter again for free. The failure and its payment request are kept in
## the save, so the same failure is never charged twice.

var _box: VBoxContainer
var _note: Label
var _pay: Button
var _busy := false

func _ready() -> void:
	layer = 20
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.0, 0.0, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 700
	_box.add_theme_constant_override("separation", 16)
	centre.add_child(_box)
	Account.changed.connect(_fill)
	Wallet.changed.connect(_fill)
	_fill()
	if Account.is_signed_in():
		Wallet.sync()

func _fill() -> void:
	if _busy:
		return
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var record: Dictionary = SaveManager.data.get("failed", {})
	_label(tr("Mission failed"), &"Speaker", 52)
	_label(tr(record.get("reason", "")), &"Subtitle", 30)
	_pay = null
	var first: Button
	if Account.is_signed_in():
		_label(" %d" % Wallet.balance, &"Speaker", 30)
		_pay = _button(tr("Retry this mission:  %d") % Wallet.REVIVE_PRICE, &"PrimaryButton", _retry)
		first = _pay
		if Wallet.synced and Wallet.balance < Wallet.REVIVE_PRICE:
			_pay.disabled = true
			_label(tr("Not enough diamonds. Claim the daily reward or finish missions to earn more. Buying diamonds is coming soon."), &"Subtitle", 24)
			first = _button(tr("Get diamonds"), &"NavButton", _leave)
	else:
		first = _button(tr("Sign in with Google to retry from here"), &"PrimaryButton", _leave)
		if not Account.can_use_google():
			first.disabled = true
			_label(tr("Google sign-in works in the Android app."), &"Subtitle", 24)
	var restart := _button(tr("Restart chapter (free)"), &"NavButton", _restart)
	_note = _label("", &"Subtitle", 24)
	(restart if first.disabled else first).grab_focus.call_deferred()

func _label(text: String, variation: StringName, size: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text
	_box.add_child(label)
	return label

func _button(text: String, variation: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.theme_type_variation = variation
	button.text = text
	button.custom_minimum_size.y = 76
	button.pressed.connect(action)
	_box.add_child(button)
	return button

func _retry() -> void:
	if _busy:
		return
	_busy = true
	_pay.disabled = true
	var record: Dictionary = SaveManager.data.get("failed", {})
	var result: Wallet.Result = await Wallet.pay_revive(str(record.get("request", "")))
	_busy = false
	# DUPLICATE: this failure was already paid for, the game closed before retrying.
	if result == Wallet.Result.OK or result == Wallet.Result.DUPLICATE:
		SaveManager.data.erase("failed")
		SaveManager.save_game()
		GameManager.restart_checkpoint()
		return
	_fill()
	_note.text = tr("Not enough diamonds.") if result == Wallet.Result.NOT_ENOUGH else tr("No connection. Please try again.")

## To the account page. The failure stays saved: Continue brings it back.
func _leave() -> void:
	GameManager.open_account_page = true
	GameManager.to_menu()

func _restart() -> void:
	if _busy:
		return
	_busy = true
	var mission := GameManager.find_mission(str(SaveManager.data.get("mission", "")))
	GameManager.start_chapter(mission.chapter)
