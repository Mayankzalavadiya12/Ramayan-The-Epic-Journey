class_name MissionData
extends Resource
## A mission. Never change an id after release, because save files use it.

@export var id := ""
@export var title := ""
@export var chapter := 1
@export_multiline var summary := ""
## Which model Lord Rama uses: "royal" or "exile".
@export_enum("royal", "exile", "hanuman", "hanuman_small", "angada", "lakshmana") var outfit := "royal"
@export var objectives: Array[ObjectiveData] = []
## Spoken at the start. Each line is "Speaker|Text|id".
@export var intro: PackedStringArray = []
## Story scene played when the mission starts (optional).
@export var cinematic: CinematicData
## A second story scene, for a later step (optional).
@export var finale: CinematicData
## This mission is played in another level than the chapter's (optional).
@export_file("*.tscn") var level := ""
## Skips the "mission complete" banner, for story scenes.
@export var quiet := false
