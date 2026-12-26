class_name Sena
extends Node3D
## Vanara warriors who fight beside the hero while this part of the story lasts.

@export var count := 8
@export var captains: PackedStringArray = []

var _soldiers: Array[Soldier] = []

func _ready() -> void:
	visibility_changed.connect(_check)
	_check.call_deferred()

func _physics_process(_delta: float) -> void:
	if _soldiers.is_empty():
		_check()

func _check() -> void:
	if not is_visible_in_tree():
		for soldier in _soldiers:
			if is_instance_valid(soldier):
				soldier.queue_free()
		_soldiers.clear()
		return
	if not _soldiers.is_empty():
		return
	for i in count:
		var soldier := Soldier.new()
		# In two wings, so that they do not stand between the camera and the hero.
		var side := -1.0 if i % 2 else 1.0
		soldier.slot = Vector3(side * (5.0 + (i / 2 % 2) * 2.4), 0, (i / 4) * 2.6 - 3.0)
		if i < captains.size():
			soldier.captain = true
			soldier.model_name = captains[i].to_lower()
			soldier.title = captains[i]
		add_child(soldier)
		soldier.global_position = global_position + soldier.slot + Vector3.UP * 0.3
		_soldiers.append(soldier)
