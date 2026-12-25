class_name Interactable
extends Area3D
## Base for everything with an "interact" button.

signal used

@export var prompt := "Interact"
@export var enabled := true

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitoring = false

func can_interact() -> bool:
	return enabled and is_visible_in_tree()

func interact(_player: Node) -> void:
	used.emit()
