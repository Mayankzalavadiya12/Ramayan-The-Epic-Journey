extends Node
## Shared signals. Systems talk through here so they do not depend on each other.

## Something happened that a mission may be counting.
## kind: "reach", "defeat", "collect", "talk", "hit", "light"
signal progress(kind: StringName, id: StringName)

signal mission_started(mission: MissionData)
signal objective_changed(objective: ObjectiveData, count: int)
signal mission_completed(mission: MissionData)
signal chapter_completed(chapter: ChapterData)

signal dialogue_requested(lines: PackedStringArray)
signal dialogue_finished
signal cinematic_started
signal cinematic_finished

signal ability_unlocked(id: StringName)
signal hint(text: String)
signal player_ready(player: Node3D)
signal player_defeated
signal arrow_shot(arrow: Node3D)
signal boss_engaged(display_name: String, health: HealthComponent)
signal boss_defeated
signal damage_dealt(position: Vector3, amount: float, critical: bool)
