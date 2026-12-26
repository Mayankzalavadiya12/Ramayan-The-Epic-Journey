class_name WarEnd
extends CanvasLayer
## Shown when a battle is won or lost.

var _next := ""
var _stars := Label.new()
var _stats := Label.new()
var _again := Button.new()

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
	$Root/Center/Box/Next.pressed.connect(func() -> void:
		if _next.is_empty():
			GameManager.restart_checkpoint()
		else:
			GameManager.start_mission(_next))
	_again.pressed.connect(GameManager.restart_checkpoint)
	$Root/Center/Box/Menu.pressed.connect(GameManager.to_menu)

func open(won: bool, level: WarLevel, stars: int) -> void:
	$Root/Center/Box/Small.text = "Victory" if won else "The battle is lost"
	$Root/Center/Box/Title.text = level.title()
	$Root/Center/Box/Text.text = "Dharma has won the day." if won else "Rise again. Dharma needs you."
	_stars.visible = won and not level.mission.is_empty()
	_stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	var time := int(level.seconds)
	_stats.text = tr("Time %d:%02d    Enemies defeated %d    Health %d%%") % [time / 60, time % 60, level.kills,
		roundi(100.0 * level.player.health.value / level.player.health.maximum)]
	_next = ""
	var index := WarCatalog.mission_index(level.mission_id)
	if won and index >= 0 and index < WarCatalog.MISSIONS.size() - 1:
		_next = WarCatalog.MISSIONS[index + 1]["id"]
	$Root/Center/Box/Next.text = "Fight again" if _next.is_empty() else "Next mission"
	_again.visible = not _next.is_empty()
	visible = true
	GameManager.update_mouse()
	UiEffects.cascade($Root/Center/Box, Vector2(0, 40), 0.1, 0.1)
	$Root/Center/Box/Next.grab_focus()
