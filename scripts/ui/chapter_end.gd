class_name ChapterEnd
extends CanvasLayer
## Shown after the last mission of a chapter.

var _next := 0

func _ready() -> void:
	visible = false
	EventBus.chapter_completed.connect(_on_completed)
	$Root/Center/Box/Next.pressed.connect(func() -> void: GameManager.start_chapter(_next))
	$Root/Center/Box/Menu.pressed.connect(GameManager.to_menu)

func _on_completed(chapter: ChapterData) -> void:
	await get_tree().create_timer(2.8).timeout
	GameManager.state = GameManager.State.MENU
	_next = chapter.number + 1
	var playable := _next <= GameManager.CHAPTER_COUNT and GameManager.chapter(_next).is_playable()
	$Root/Center/Box/Title.text = chapter.title
	$Root/Center/Box/Next.visible = playable
	if playable:
		$Root/Center/Box/Text.text = tr("Next: %s") % tr(GameManager.chapter(_next).title)
	elif _next <= GameManager.CHAPTER_COUNT:
		$Root/Center/Box/Text.text = tr("The journey continues in Chapter %d, %s. It is still being built.") % [_next, tr(GameManager.chapter(_next).title)]
	visible = true
	UiEffects.cascade($Root/Center/Box, Vector2(0, 40), 0.12, 0.1)
	create_tween().set_loops().tween_property($Root/Wheel, "rotation", TAU, 60.0).from(0.0)
	$Root/Wheel.pivot_offset = $Root/Wheel.size / 2
	($Root/Center/Box/Next if playable else $Root/Center/Box/Menu).grab_focus()
