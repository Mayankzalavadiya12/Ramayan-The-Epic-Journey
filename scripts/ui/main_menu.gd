extends Control
## Title screen: the living picture, the menu and its pages.

const CARD := preload("res://scenes/ui/chapter_card.tscn")
const LOGOS := {"en": preload("res://assets/textures/ui/logo_en.png"), "hi": preload("res://assets/textures/ui/logo_hi.png")}
const SOUND_ON := preload("res://assets/textures/ui/icon_music.png")
const SOUND_OFF := preload("res://assets/textures/ui/icon_mute.png")

var _music_before := 0.7
var war_page: WarPage
var account_page: AccountPage
var account_button: Button

@onready var backdrop: MenuBackdrop = $Backdrop
@onready var title_page: Control = $UI/Title
@onready var chapters_page: Control = $UI/Chapters
@onready var settings: SettingsPanel = $UI/Settings
@onready var confirm: Control = $UI/Confirm
@onready var logo: Control = $UI/Title/Logo
@onready var buttons: VBoxContainer = $UI/Title/Buttons
@onready var grid: GridContainer = $UI/Chapters/Center/Box/Grid
@onready var music_button: Button = $UI/Title/Music

func _ready() -> void:
	GameManager.state = GameManager.State.MENU
	AudioManager.music("music_calm")
	AudioManager.ambience("ambience_forest")
	buttons.get_node("Continue").disabled = not SaveManager.has_save()
	buttons.get_node("Continue").pressed.connect(func() -> void: _click(GameManager.continue_game))
	buttons.get_node("NewGame").pressed.connect(func() -> void: _click(_new_game))
	buttons.get_node("Chapters").pressed.connect(func() -> void: _click(_open_chapters))
	war_page = WarPage.new()
	$UI.add_child(war_page)
	$UI.move_child(war_page, settings.get_index())
	war_page.back.connect(func() -> void: _click(_show_page.bind(title_page)))
	war_page.account.connect(func() -> void: _open_account())
	buttons.get_node("War").pressed.connect(func() -> void: _click(_open_war))
	_add_account()
	buttons.get_node("Settings").pressed.connect(func() -> void: _click(_open_settings))
	buttons.get_node("Quit").text = "Exit game"
	buttons.get_node("Quit").pressed.connect(func() -> void: _click(func() -> void: ExitConfirm.ask(self)))
	# The red button is the one most players want next.
	_first_button().theme_type_variation = &"PrimaryButton"
	music_button.pressed.connect(_toggle_music)
	settings.closed.connect(func() -> void: _show_page(title_page))
	$UI/Chapters/Center/Box/Back.pressed.connect(func() -> void: _click(_show_page.bind(title_page)))
	$UI/Confirm/Center/Panel/Margin/Box/Yes.pressed.connect(func() -> void: _click(GameManager.new_game))
	$UI/Confirm/Center/Panel/Margin/Box/No.pressed.connect(func() -> void: _click(_show_page.bind(title_page)))
	GameManager.back_pressed.connect(_on_back)
	SettingsManager.changed.connect(_refresh)
	_refresh()
	if GameManager.open_war_page:
		GameManager.open_war_page = false
		_open_war()
	elif GameManager.open_account_page:
		GameManager.open_account_page = false
		_open_account()
	else:
		_show_page(title_page)

## The sign-in and diamond button beside the music button.
func _add_account() -> void:
	account_page = AccountPage.new()
	$UI.add_child(account_page)
	$UI.move_child(account_page, settings.get_index())
	account_page.back.connect(func() -> void: _click(_show_page.bind(title_page)))
	account_button = Button.new()
	account_button.theme_type_variation = &"NavButton"
	account_button.anchor_left = 1.0
	account_button.anchor_right = 1.0
	account_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	account_button.offset_left = -130.0
	account_button.offset_right = -130.0
	account_button.offset_top = 32.0
	account_button.custom_minimum_size = Vector2(230, 64)
	title_page.add_child(account_button)
	account_button.pressed.connect(func() -> void: _click(_open_account))
	Account.changed.connect(_refresh_account)
	Wallet.changed.connect(_refresh_account)
	_refresh_account()

func _refresh_account() -> void:
	account_button.text = " %d" % Wallet.balance if Account.is_signed_in() else tr("Sign in")
	# Signing in or out changes whose story this is.
	buttons.get_node("Continue").disabled = not SaveManager.has_save()

func _open_account() -> void:
	account_page.refresh()
	_show_page(account_page)
	Wallet.sync()

func _first_button() -> Button:
	return buttons.get_node("NewGame" if buttons.get_node("Continue").disabled else "Continue")

func _refresh() -> void:
	logo.get_node("Art").texture = LOGOS.get(SettingsManager.language, LOGOS["en"])
	music_button.icon = SOUND_ON if SettingsManager.music >= 0.01 else SOUND_OFF

func _toggle_music() -> void:
	AudioManager.play("ui_click", -8.0)
	if SettingsManager.music >= 0.01:
		_music_before = SettingsManager.music
		SettingsManager.update("music", 0.0)
	else:
		SettingsManager.update("music", _music_before)

func _click(action: Callable) -> void:
	AudioManager.play("ui_click", -8.0)
	action.call()

func _show_page(page: Control) -> void:
	for other in [title_page, chapters_page, war_page, account_page, confirm]:
		other.visible = other == page
	backdrop.focus(page != title_page)
	match page:
		title_page:
			UiEffects.open(logo)
			UiEffects.cascade(buttons, Vector2(-90, 0), 0.06, 0.12)
			_first_button().grab_focus()
		chapters_page:
			UiEffects.open(chapters_page.get_node("Center/Box/Title"))
			UiEffects.cascade(grid, Vector2(0, 46), 0.05, 0.05)
			chapters_page.get_node("Center/Box/Back").grab_focus()
		war_page:
			war_page.focus_first()
		account_page:
			account_page.focus_first()
		confirm:
			UiEffects.open(page.get_node("Center/Panel"))
			page.get_node("Center/Panel/Margin/Box/No").grab_focus()

func _new_game() -> void:
	if SaveManager.has_save():
		_show_page(confirm)
	else:
		GameManager.new_game()

func _open_settings() -> void:
	_show_page(null)
	settings.open()

func _open_war() -> void:
	war_page.refresh()
	_show_page(war_page)
	Wallet.sync()

func _open_chapters() -> void:
	if not SaveManager.load_game():
		SaveManager.new_game()
	for child in grid.get_children():
		child.queue_free()
	var cards := GameManager.in_story_order()
	# The ones not built yet sit in their place, after the second chapter.
	for i in GameManager.coming.size():
		cards.insert(2 + i, GameManager.coming[i])
	for chapter in cards:
		var card: ChapterCard = CARD.instantiate()
		grid.add_child(card)
		card.setup(chapter, chapter.is_playable() and GameManager.is_chapter_open(chapter.number))
		card.pressed.connect(func() -> void: _click(GameManager.start_chapter.bind(chapter.number)))
	_show_page(chapters_page)

func _on_back() -> void:
	var asking := get_node_or_null("ExitConfirm") as ExitConfirm
	if asking:
		asking.close()
	elif settings.visible:
		settings.close()
	elif not title_page.visible:
		_show_page(title_page)
	elif GameManager.is_touch():
		ExitConfirm.ask(self)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_on_back()
