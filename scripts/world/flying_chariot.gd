class_name FlyingChariot
extends Node3D
## Ravana's chariot: the animals run, and it rocks a little in the air.

var _time := 0.0

func _ready() -> void:
	for animal in find_children("Donkey*", "Node3D", false, false):
		if animal is CreatureModel:
			animal.play(&"Run", 1.1, 0.0)

func _process(delta: float) -> void:
	_time += delta
	rotation.z = sin(_time * 1.7) * 0.045
	rotation.x = sin(_time * 1.1) * 0.03
