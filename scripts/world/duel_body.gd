class_name DuelBody
extends AnimatableBody3D
## The part of a fighter that an arrow can hit.

signal hit(source: Node)

func take_hit(_amount: float, _at: Vector3, source: Node = null, _data: ArrowData = null) -> void:
	hit.emit(source)
