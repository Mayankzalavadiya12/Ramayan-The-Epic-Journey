extends Control
## Title screen: the living picture, the menu and its pages.

const CARD := preload("res://scenes/ui/chapter_card.tscn")
const LOGOS := {"en": preload("res://assets/textures/ui/logo_en.png"), "hi": preload("res://assets/textures/ui/logo_hi.png")}
const SOUND_ON := preload("res://assets/textures/ui/icon_music.png")
const SOUND_OFF := preload("res://assets/textures/ui/icon_mute.png")

var _music_before := 0.7
var war_page: WarPage

@onready var backdrop: MenuBackdrop = $Backdrop
@onready var title_page: Control = $UI/Title
@onready var chapters_page: Control = $UI/Chapters
@onready var credits_page: Control = $UI/Credits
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
	buttons.get_node("War").pressed.connect(func() -> void: _click(_open_war))
	buttons.get_node("Settings").pressed.connect(func() -> void: _click(_open_settings))
	buttons.get_node("Credits").pressed.connect(func() -> void: _click(_show_page.bind(credits_page)))
	buttons.get_node("Quit").pressed.connect(get_tree().quit)
	buttons.get_node("Quit").visible = not GameManager.is_touch()
	# The red button is the one most players want next.
	_first_button().theme_type_variation = &"PrimaryButton"
	music_button.pressed.connect(_toggle_music)
	settings.closed.connect(func() -> void: _show_page(title_page))
	$UI/Chapters/Center/Box/Back.pressed.connect(func() -> void: _click(_show_page.bind(title_page)))
	$UI/Credits/Center/Panel/Margin/Box/Back.pressed.connect(func() -> void: _click(_show_page.bind(title_page)))
	$UI/Confirm/Center/Panel/Margin/Box/Yes.pressed.connect(func() -> void: _click(GameManager.new_game))
	$UI/Confirm/Center/Panel/Margin/Box/No.pressed.connect(func() -> void: _click(_show_page.bind(title_page)))
	GameManager.back_pressed.connect(_on_back)
	SettingsManager.changed.connect(_refresh)
	_refresh()
	if GameManager.open_war_page:
		GameManager.open_war_page = false
		_open_war()
	else:
		_show_page(title_page)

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
	for other in [title_page, chapters_page, war_page, credits_page, confirm]:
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
		credits_page, confirm:
			UiEffects.open(page.get_node("Center/Panel"))
			page.get_node("Center/Panel/Margin/Box/" + ("Back" if page == credits_page else "No")).grab_focus()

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

func _open_chapters() -> void:
	if not SaveManager.load_game():
		SaveManager.new_game()
	for child in grid.get_children():
		child.queue_free()
	for chapter in GameManager.chapters:
		var card: ChapterCard = CARD.instantiate()
		grid.add_child(card)
		card.setup(chapter, GameManager.is_chapter_open(chapter.number))
		card.pressed.connect(func() -> void: _click(GameManager.start_chapter.bind(chapter.number)))
	_show_page(chapters_page)

func _on_back() -> void:
	if settings.visible:
		settings.close()
	elif not title_page.visible:
		_show_page(title_page)
	elif OS.has_feature("mobile"):
		get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_on_back()
