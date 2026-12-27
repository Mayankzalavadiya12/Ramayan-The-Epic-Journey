class_name ReviveOffer
extends CanvasLayer
## Shown after a fall: get up here for diamonds, or start again for free.

signal answered(revived: bool)

var _request := ""
var _pay: Button
var _again: Button
var _note: Label

func _ready() -> void:
	layer = 20
	# One fall has one request, so trying again never charges twice.
	_request = Wallet.new_request()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 390.0 # Below the words of the defeat screen.
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 560
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_note.text = " %d" % Wallet.balance
	box.add_child(_note)
	_pay = _button(box, tr("Revive here:  %d") % Wallet.REVIVE_PRICE, &"PrimaryButton", _revive)
	_again = _button(box, tr("Start mission again (free)"), &"NavButton", _finish.bind(false))
	_pay.grab_focus.call_deferred()

func _button(box: Node, text: String, variation: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = variation
	button.text = text
	button.custom_minimum_size.y = 76
	button.pressed.connect(action)
	box.add_child(button)
	return button

func _revive() -> void:
	_pay.disabled = true
	_again.disabled = true
	var result: Wallet.Result = await Wallet.pay_revive(_request)
	if result == Wallet.Result.OK:
		_finish(true)
		return
	_note.text = tr("Not enough diamonds.") if result == Wallet.Result.NOT_ENOUGH else tr("No connection. Please try again.")
	_pay.disabled = result == Wallet.Result.NOT_ENOUGH
	_again.disabled = false

func _finish(revived: bool) -> void:
	answered.emit(revived)
	queue_free()
