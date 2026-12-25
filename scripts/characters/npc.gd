class_name Npc
extends Node3D
## A person who stands, talks and looks at the player.

@export var npc_id: StringName
@export var display_name := ""
@export var character: PackedScene
@export var idle_clip: StringName = &"Idle"
@export var right_hand: PackedScene
@export var hold_upright := false
@export var has_bow := false
@export var talkable := true
@export var size := 1.0
## Walks with its legs when a film moves it.
@export var walks := true
## Each line is "Speaker|Text|id". The id is the name of the voice file. Leave the speaker empty to use display_name.
@export var lines: PackedStringArray = []

var _home_yaw := 0.0

## A HumanoidModel, or a CreatureModel for animals.
@onready var model: Node3D = $Model
@onready var talk: Interactable = $Talk

func _ready() -> void:
	model.scale = Vector3.ONE * size
	model.idle_clip = idle_clip
	model.right_hand = right_hand
	model.hold_upright = hold_upright
	model.has_bow = has_bow
	model.character = character
	_home_yaw = model.rotation.y
	talk.enabled = talkable and not lines.is_empty()
	_update_prompt()
	add_to_group("actor")
	talk.used.connect(_on_talk)

## Looks in this direction from now on.
func face(yaw: float) -> void:
	model.global_rotation.y = yaw
	_home_yaw = yaw - global_rotation.y

func actor_name() -> String:
	return display_name

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_prompt()

func _update_prompt() -> void:
	talk.prompt = tr("Talk to %s") % tr(display_name)

func _process(delta: float) -> void:
	var player := GameManager.player
	var wanted := global_rotation.y + _home_yaw
	if talkable and is_instance_valid(player):
		var to := player.global_position - global_position
		if to.length() < 5.0:
			wanted = atan2(to.x, to.z)
	model.global_rotation.y = lerp_angle(model.global_rotation.y, wanted, 1.0 - exp(-4.0 * delta))

func _on_talk() -> void:
	var spoken := PackedStringArray()
	for line in lines:
		spoken.append(line if not line.begins_with("|") else display_name + line)
	EventBus.dialogue_requested.emit(spoken)
	await EventBus.dialogue_finished
	EventBus.progress.emit(&"talk", npc_id)
