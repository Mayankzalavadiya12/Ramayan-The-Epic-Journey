class_name ObjectiveData
extends Resource
## One step of a mission.

enum Kind { REACH, DEFEAT, COLLECT, TALK, HIT, LIGHT, WATCH, CHASE }

@export var text := ""
@export var kind := Kind.REACH
@export var target_id: StringName = &""
@export_range(1, 99) var count := 1
@export var unlock_ability: StringName = &""
## Spoken when this step is finished. Each line is "Speaker|Text|id".
@export var after: PackedStringArray = []

func kind_name() -> StringName:
	return StringName(String(Kind.keys()[kind]).to_lower())
