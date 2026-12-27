class_name ArrowData
extends Resource

@export var id: StringName = &"normal"
@export var display_name := "Arrow"
## Ability needed to use it. Empty means always available.
@export var ability: StringName = &""
@export var min_damage := 15.0
@export var max_damage := 35.0
@export var energy := 0.0
@export var burn_damage := 0.0
@export var color := Color(1, 0.9, 0.7)
@export var fire := false
## Seconds before this astra can be loosed again. Lessons ignore it.
@export var cooldown := 0.0
## Given by the story once this mission is finished. Empty: see `ability`.
@export var unlock_after := ""
