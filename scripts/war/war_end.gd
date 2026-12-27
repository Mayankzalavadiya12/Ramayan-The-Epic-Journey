class_name WarEnd
extends CanvasLayer
## Shown when a battle is won or lost.

var _next := ""
var _stars := Label.new()
var _stats := Label.new()
var _again := Button.new()
var _purse := Label.new()
var _sign_in := Button.new()
var _level: WarLevel
var _won := false
## The wave that can be bought back, or 0.
var _wave := 0
## One fall has one request, so trying again never charges twice.
var _request := ""
var _paying := false

func _ready() -> void:
	visible = false
	var box := $Root/Center/Box
	for label: Label in [_stars, _stats]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
		box.move_child(label, box.get_node("Next").get_index())
	_stars.add_theme_font_size_override("font_size", 62)
	_stars.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	_stats.theme_type_variation = &"Subtitle"
	_again.text = "Fight again"
	_again.theme_type_variation = &"NavButton"
	_again.custom_minimum_size = $Root/Center/Box/Menu.custom_minimum_size
	_again.size_flags_horizontal = $Root/Center/Box/Menu.size_flags_horizontal
	box.add_child(_again)
	box.move_child(_again, box.get_node("Menu").get_index())
	box.add_theme_constant_override("separation", 10)
	$Root/Center/Box/Next.pressed.connect(_on_next)
	_again.pressed.connect(func() -> void: _from_the_start(""))
	$Root/Center/Box/Menu.pressed.connect(GameManager.to_menu)
	_purse.name = "Purse"
	_sign_in.name = "SignIn"
	for label: Label in [_purse]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 700
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.theme_type_variation = &"Subtitle"
		box.add_child(label)
		box.move_child(label, box.get_node("Next").get_index())
	_sign_in.text = "Sign In"
	_sign_in.theme_type_variation = &"NavButton"
	_sign_in.custom_minimum_size = $Root/Center/Box/Menu.custom_minimum_size
	_sign_in.size_flags_horizontal = $Root/Center/Box/Menu.size_flags_horizontal
	box.add_child(_sign_in)
	box.move_child(_sign_in, box.get_node("Menu").get_index())
	_sign_in.pressed.connect(func() -> void:
		GameManager.to_menu()
		GameManager.open_war_page = false
		GameManager.open_account_page = true)
	Wallet.changed.connect(_show_purse)

func _on_next() -> void:
	if _paying:
		return
	if _wave > 0:
		_pay_and_continue()
	else:
		_from_the_start(_next)

## A free start: the next mission, or this battle from its first wave.
func _from_the_start(mission: String) -> void:
	if _paying:
		return
	if mission.is_empty():
		GameManager.battle.erase("from_wave")
		GameManager.battle.erase("seconds")
		GameManager.restart_checkpoint()
	else:
		GameManager.start_mission(mission)

func _pay_and_continue() -> void:
	_paying = true
	$Root/Center/Box/Next.disabled = true
	var result: Wallet.Result = await Wallet.pay_revive(_request)
	_paying = false
	# DUPLICATE: already paid for this fall.
	if result == Wallet.Result.OK or result == Wallet.Result.DUPLICATE:
		GameManager.battle["from_wave"] = _wave
		GameManager.battle["seconds"] = _level.seconds
		GameManager.restart_checkpoint()
		return
	$Root/Center/Box/Next.disabled = false
	_purse.text = tr("Not enough diamonds.") if result == Wallet.Result.NOT_ENOUGH else tr("No connection. Please try again.")

## The diamonds, or for a guest why to sign in.
func _show_purse() -> void:
	if not Account.is_signed_in():
		_purse.text = tr("You are playing as a guest.") + "\n" + (tr("Sign in or create an account with Google to earn diamonds for your victories.") if _won
				else tr("The battle starts again from the first wave. Sign in or create an account with Google to earn diamonds and continue lost wars."))
	else:
		_purse.text = " %d" % Wallet.balance

func open(won: bool, level: WarLevel, stars: int) -> void:
	$Root/Center/Box/Small.text = "Victory" if won else "The battle is lost"
	$Root/Center/Box/Title.text = level.title()
	$Root/Center/Box/Text.text = "Dharma has won the day." if won else "Rise again. Dharma needs you."
	_stars.visible = won and not level.mission.is_empty()
	_stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	var time := int(level.seconds)
	_stats.text = tr("Time %d:%02d    Enemies defeated %d    Health %d%%") % [time / 60, time % 60, level.kills,
		roundi(100.0 * level.player.health.value / level.player.health.maximum)]
	_level = level
	_won = won
	_next = ""
	_wave = 0
	var index := WarCatalog.mission_index(level.mission_id)
	if won and index >= 0 and index < WarCatalog.MISSIONS.size() - 1:
		_next = WarCatalog.MISSIONS[index + 1]["id"]
	$Root/Center/Box/Next.text = "Fight again" if _next.is_empty() else "Next mission"
	$Root/Center/Box/Next.disabled = false
	_again.visible = not _next.is_empty()
	_again.text = "Fight again"
	_sign_in.visible = not Account.is_signed_in()
	_show_purse()
	if not won and Account.is_signed_in() and level.fallen_wave > 0:
		if Wallet.can_revive():
			# Buy back the waves already broken, or begin anew for free.
			_wave = level.fallen_wave
			_request = Wallet.new_request()
			$Root/Center/Box/Next.text = tr("Continue from wave %d:  %d") % [_wave + 1, Wallet.REVIVE_PRICE]
			_again.text = "Start from the first wave (free)"
			_again.visible = true
		else:
			_purse.text += "\n" + tr("Continuing from wave %d costs  %d.") % [level.fallen_wave + 1, Wallet.REVIVE_PRICE]
	visible = true
	GameManager.update_mouse()
	UiEffects.cascade($Root/Center/Box, Vector2(0, 40), 0.1, 0.1)
	$Root/Center/Box/Next.grab_focus()
