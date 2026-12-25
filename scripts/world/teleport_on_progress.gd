class_name TeleportOnProgress
extends Marker3D
## Moves the player here after something happens, with a short fade.
## Example: Guha takes Lord Rama across the river after they talk.

@export var kind: StringName = &"talk"
@export var target_id: StringName
@export var title := ""

func _ready() -> void:
	EventBus.progress.connect(_on_progress)

func _on_progress(what: StringName, id: StringName) -> void:
	if what == kind and id == target_id:
		SceneLoader.blink(func() -> void: GameManager.player.place(global_transform), title)
