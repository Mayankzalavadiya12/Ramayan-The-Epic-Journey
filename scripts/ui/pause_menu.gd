class_name PauseMenu
extends CanvasLayer

@onready var menu: Control = $Root/Center
@onready var settings: SettingsPanel = $Root/Settings

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$Root/Center/Panel/Margin/Box/Resume.pressed.connect(toggle)
	$Root/Center/Panel/Margin/Box/Restart.pressed.connect(_restart)
	$Root/Center/Panel/Margin/Box/Settings.pressed.connect(_open_settings)
	$Root/Center/Panel/Margin/Box/Menu.pressed.connect(_to_menu)
	$Root/Center/Panel/Margin/Box/Exit.pressed.connect(func() -> void: ExitConfirm.ask(self))
	settings.closed.connect(func() -> void:
		menu.visible = true
		UiEffects.open($Root/Center/Panel)
		$Root/Center/Panel/Margin/Box/Settings.grab_focus())
	GameManager.back_pressed.connect(_on_back)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_on_back()
		get_viewport().set_input_as_handled()

func _on_back() -> void:
	var asking := get_node_or_null("ExitConfirm") as ExitConfirm
	if asking:
		asking.close()
	elif settings.visible:
		settings.close()
	else:
		toggle()

func toggle() -> void:
	if SceneLoader.busy or GameManager.state in [GameManager.State.CINEMATIC, GameManager.State.DEFEATED]:
		return
	visible = not visible
	menu.visible = true
	AudioManager.play("ui_click", -8.0)
	GameManager.set_paused(visible)
	if visible:
		UiEffects.open($Root/Center/Panel)
		UiEffects.cascade($Root/Center/Panel/Margin/Box, Vector2(0, 26), 0.04, 0.06)
		$Root/Center/Panel/Margin/Box/Resume.grab_focus()

func _open_settings() -> void:
	AudioManager.play("ui_click", -8.0)
	menu.visible = false
	settings.open()

func _restart() -> void:
	toggle()
	GameManager.restart_checkpoint()

func _to_menu() -> void:
	toggle()
	GameManager.to_menu()
