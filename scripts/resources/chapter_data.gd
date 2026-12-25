class_name ChapterData
extends Resource

@export var number := 1
@export var title := ""
@export var place := ""
@export_multiline var summary := ""
@export var accent := Color.GOLDENROD
## Empty until the level is built. The menu shows such chapters as "coming".
@export_file("*.tscn") var level_scene := ""
## Introduction film with the narrator, shown when the chapter starts.
@export var film: CinematicData
@export var missions: Array[MissionData] = []

func is_playable() -> bool:
	return not level_scene.is_empty() and ResourceLoader.exists(level_scene)
