class_name MissionContent
extends Node3D
## Its children exist only during the chosen missions. Put characters, items
## and enemy spawners under this node, and set the mission ids in the Inspector.

@export var from_mission := ""
## Leave empty for only one mission. Use "end" to keep it until the chapter ends.
@export var until_mission := ""
## Step of the first mission at which the children appear (0 is the first).
@export var from_objective := 0
## Last step of the last mission at which they stay (-1 keeps them for all steps).
@export var until_objective := -1

var active := false

func _ready() -> void:
	EventBus.mission_started.connect(func(_m: MissionData) -> void: refresh())
	EventBus.objective_changed.connect(func(_o: ObjectiveData, _c: int) -> void: refresh())
	_set_active(false)

func refresh() -> void:
	var mission := MissionManager.mission
	if mission == null:
		return
	var missions := GameManager.chapter(mission.chapter).missions
	var now := missions.find(mission)
	var first := _index(missions, from_mission)
	var last := first
	if until_mission == "end":
		last = 999
	elif not until_mission.is_empty():
		last = _index(missions, until_mission)
	var wanted := now >= first and now <= last
	if now == first and MissionManager.objective_index < from_objective:
		wanted = false
	if now == last and until_objective >= 0 and MissionManager.objective_index > until_objective:
		wanted = false
	if wanted != active:
		_set_active(wanted)

func _index(missions: Array[MissionData], id: String) -> int:
	for i in missions.size():
		if missions[i].id == id:
			return i
	push_error("%s: unknown mission id '%s'" % [name, id])
	return -1

func _set_active(value: bool) -> void:
	active = value
	visible = value
	process_mode = Node.PROCESS_MODE_INHERIT if value else Node.PROCESS_MODE_DISABLED
	if value:
		for child in get_children():
			if child is EnemySpawner:
				child.activate()
