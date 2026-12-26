class_name MissionFlight
extends Node3D
## During one mission the hero travels through the sky: Hanuman to the mountain
## of herbs, or Rama and Sita in the Pushpaka Vimana.

@export var mission_id := ""
@export var vimana := false
## From this step on a mountain peak is carried overhead (-1 for never).
@export var carry_from_step := -1
## Places to come down to: x, z and radius.
@export var islands: Array[Vector3] = []

var _car: Node3D
var _sita: HumanoidModel
var _was := false
var _peak: Node3D

func _ready() -> void:
	if vimana:
		_car = load("res://assets/environments/chariot.glb").instantiate()
		_car.visible = false
		add_child(_car)
		_sita = HumanoidModel.new()
		_sita.character = load("res://assets/characters/sita.glb")
		_sita.position = Vector3(0.65, 0.9, 0.1)
		_sita.rotation.y = 0.0
		_car.add_child(_sita)
	if carry_from_step >= 0:
		_peak = load("res://assets/environments/cliff.glb").instantiate()
		_peak.scale = Vector3.ONE * 0.16
		_peak.visible = false
		add_child(_peak)

func _physics_process(_delta: float) -> void:
	var player := GameManager.player
	if not is_instance_valid(player):
		return
	var mission := MissionManager.mission
	var here := mission != null and mission.id == mission_id
	if here:
		var at := Vector2(player.global_position.x, player.global_position.z)
		var up := true
		for island in islands:
			up = up and at.distance_to(Vector2(island.x, island.y)) > island.z
		if up != player.flying:
			player.riding = vimana
			player.set_flying(up)
	elif _was:
		player.riding = false
		player.set_flying(false)
	_was = here
	if _peak:
		_peak.visible = here and MissionManager.objective_index >= carry_from_step
		if _peak.visible:
			_peak.global_position = player.global_position + Vector3.UP * 3.4
	if _car:
		_car.visible = here
		if here:
			_car.global_position = player.global_position + Vector3.DOWN * 0.9
			_car.rotation.y = player.model.global_rotation.y
