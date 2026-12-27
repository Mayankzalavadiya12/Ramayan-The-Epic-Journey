class_name ChapterCard
extends Button
## One chapter on the chapter selection screen.

## One picture for each chapter, in order.
const ICONS: PackedStringArray = ["palace", "tree", "deer", "mace", "flame", "bridge", "war", "lamp"]
const FOLDER := "res://assets/textures/ui/icon_%s.png"

func setup(chapter: ChapterData, unlocked: bool) -> void:
	var playable := chapter.is_playable()
	$Number.text = tr("Chapter %d") % GameManager.shown_number(chapter.number)
	$Title.text = chapter.title
	var done := 0
	for mission in chapter.missions:
		if SaveManager.data["completed_missions"].has(mission.id):
			done += 1
	if not playable:
		$Status.text = "Being built"
	elif not unlocked:
		$Status.text = tr("Finish Chapter %d first") % (GameManager.shown_number(chapter.number) - 1)
	else:
		$Status.text = tr("%d of %d missions") % [done, chapter.missions.size()]
	disabled = not (playable and unlocked)
	$Lock.visible = disabled
	$Progress.visible = not disabled
	$Progress.max_value = maxi(chapter.missions.size(), 1)
	$Progress.value = done
	$Medal/Icon.texture = load(FOLDER % ICONS[(chapter.number - 1) % ICONS.size()])
	if disabled:
		for part: CanvasItem in [$Medal, $Number, $Title, $Status]:
			part.modulate = Color(0.72, 0.74, 0.82, 0.72)
