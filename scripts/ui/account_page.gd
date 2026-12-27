class_name AccountPage
extends Control
## Sign-in, diamonds, the daily reward and achievements.

signal back

var _box: VBoxContainer
var _message := ""
var _focus: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 760
	_box.add_theme_constant_override("separation", 14)
	margin.add_child(_box)
	Account.changed.connect(_on_changed)
	Wallet.changed.connect(_on_changed)
	Account.failed.connect(func(message: String) -> void:
		_message = message
		_on_changed())

func _on_changed() -> void:
	if visible:
		refresh()
		focus_first()

func focus_first() -> void:
	if _focus:
		_focus.grab_focus.call_deferred()

func refresh() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_focus = null
	if Account.is_signed_in():
		_show_profile()
	else:
		_show_sign_in()
	var leave := _button(_box, "Back", func() -> void:
		_message = ""
		back.emit())
	if _focus == null:
		_focus = leave

func _show_sign_in() -> void:
	_label("Your account", &"Speaker")
	_label("Sign in to keep your story and your diamonds. You can also keep playing as a guest.")
	if Account.busy:
		_label("Please wait...")
	elif Account.can_use_google():
		_focus = _button(_box, "Continue with Google", func() -> void:
			_message = ""
			Account.sign_in(), &"PrimaryButton")
	else:
		_label("Google sign-in works in the Android app once it is set up.")
	if not _message.is_empty():
		_label(_message)

func _show_profile() -> void:
	_label(Account.display_name if not Account.display_name.is_empty() else Account.email, &"Speaker", false)
	_label(" %d" % Wallet.balance, &"Speaker", false)
	if not Wallet.synced:
		_label("Connecting... diamonds need the internet.")
	else:
		var day := Wallet.daily_day()
		var taken := Wallet.daily_taken()
		var daily := _button(_box, tr("Daily reward taken. Come back tomorrow.") if taken
			else tr("Daily reward, day %d:  %d") % [day, Wallet.DAILY_REWARDS[day - 1]], _claim_daily, &"PrimaryButton")
		daily.disabled = taken
		if not taken:
			_focus = daily
		var chapters := GameManager.chapters.filter(func(c: ChapterData) -> bool: return Wallet.ledger.has("chapter_%d" % c.number)).size()
		_label(tr("Achievements: %d of %d chapters complete") % [chapters, GameManager.CHAPTER_COUNT], &"", false)
		_label("Each mission:  10.  Each chapter:  25.  Whole story:  100.  Revive after a fall:  20.")
		_label("Each war battle won:  10.  Continue a lost war:  20.")
		var recent := Wallet.ledger.keys()
		recent.sort_custom(func(a: String, b: String) -> bool: return Wallet.ledger[a].at > Wallet.ledger[b].at)
		for id: String in recent.slice(0, 4):
			_label("%+d   %s" % [Wallet.ledger[id].amount, _reason(id)], &"", false)
	_button(_box, "Sign out", Account.sign_out)

func _reason(id: String) -> String:
	if id.begins_with("daily_"):
		return tr("Daily reward")
	if id.begins_with("war_"):
		return tr("Battle won")
	if id.begins_with("revive_"):
		return tr("Revive")
	if id.begins_with("chapter_"):
		return tr("Chapter %d") % GameManager.shown_number(int(id.get_slice("_", 1)))
	if id == "all_chapters":
		return tr("Whole story")
	var mission := GameManager.find_mission(id)
	return tr(mission.title) if mission else id

func _claim_daily() -> void:
	if await Wallet.claim_daily() == Wallet.Result.OFFLINE:
		_message = "No connection. Please try again."
		Account.failed.emit(_message)

func _label(text: String, variation := &"", translate := true) -> void:
	var label := Label.new()
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	if not translate:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_box.add_child(label)

func _button(parent: Node, text: String, action: Callable, variation := &"NavButton") -> Button:
	var button := Button.new()
	button.theme_type_variation = variation
	button.text = text
	button.custom_minimum_size.y = 60
	button.pressed.connect(func() -> void:
		AudioManager.play("ui_click", -8.0)
		action.call())
	parent.add_child(button)
	return button
