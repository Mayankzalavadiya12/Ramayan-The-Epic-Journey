class_name StoryStage
extends Node
## Finds the person who is speaking and lets them act: lips, hands and, in
## conversations, a film camera that cuts to the speaker.
##
## A person who can speak is in the group "actor" and has actor_name() and model.

var _camera: Camera3D
var _speaker: Node3D
var _listener: Node3D
var _from := Vector3.ZERO
var _look := Vector3.ZERO
var _place := Vector3.ZERO
var _time := 0.0
var _filming := false

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 34.0
	_camera.near = 0.08
	add_child(_camera)

## The nearest visible person with this name, or null (for example the narrator).
func find(actor_name: String) -> Node3D:
	var best: Node3D = null
	var near := 26.0
	var centre := GameManager.player.global_position if not GameManager.state == GameManager.State.CINEMATIC else get_viewport().get_camera_3d().global_position
	for actor: Node3D in get_tree().get_nodes_in_group("actor"):
		if actor.actor_name() != actor_name or not actor.is_visible_in_tree():
			continue
		var distance := centre.distance_to(actor.global_position)
		if distance < near:
			near = distance
			best = actor
	return best

## Starts a line. With film, the camera also cuts to the speaker.
func speak(actor_name: String, listener_name := "", film := false) -> void:
	hush()
	_speaker = find(actor_name)
	if _speaker == null:
		if film:
			_release()
		return
	_speaker.model.talking = true
	if not film:
		return
	_listener = find(listener_name) if not listener_name.is_empty() else null
	if _listener == null or _listener == _speaker:
		_listener = _nearest_other(_speaker)
	for person: Node3D in [_speaker, _listener]:
		_face(person, 1.0)
	_frame()

func hush() -> void:
	if is_instance_valid(_speaker):
		_speaker.model.talking = false
		_speaker.model.mouth = 0.0
	_speaker = null

## True while the film camera is on a speaker.
func is_filming() -> bool:
	return _filming

## Gives the view back to the player.
func finish() -> void:
	hush()
	_release()

func _release() -> void:
	_listener = null
	if _filming:
		_filming = false
		GameManager.player.camera_rig.camera.make_current()

func _nearest_other(actor: Node3D) -> Node3D:
	var best: Node3D = null
	var near := 9.0
	for other: Node3D in get_tree().get_nodes_in_group("actor"):
		var distance := other.global_position.distance_to(actor.global_position)
		if other != actor and other.is_visible_in_tree() and distance < near and distance > 0.1:
			near = distance
			best = other
	return best

## Rama, Sita and Lakshmana turn to the person they talk with.
func _face(person: Node3D, weight: float) -> void:
	if not is_instance_valid(person) or person is Npc or person is Enemy:
		return
	var other := _listener if person == _speaker else _speaker
	if is_instance_valid(other):
		person.model.turn_to(other.global_position - person.global_position, weight)

func _head(actor: Node3D) -> Vector3:
	return actor.model.bone_position(&"DEF-head") + Vector3.UP * 0.07 * actor.model.scale.y

## Looks for a free place for the camera, beside the line between the two people.
func _frame() -> void:
	var size: float = _speaker.model.scale.y
	var head := _head(_speaker)
	var animal := _speaker.model is CreatureModel
	if head.y - _speaker.global_position.y < 1.0 * size and not animal:
		_release() # Lying on the ground: stay with the player's camera.
		return
	var front: Vector3 = _speaker.model.global_basis.z.normalized()
	if is_instance_valid(_listener):
		var to := (_listener.global_position - _speaker.global_position) * Vector3(1, 0, 1)
		if to.length() > 0.3:
			front = to.normalized()
	for distance: float in ([3.0, 2.3] if animal else [1.9, 1.4, 1.0]):
		for turn: float in [0.52, -0.52, 0.95, -0.95, 0.2]:
			var place := head + front.rotated(Vector3.UP, turn) * distance * size + Vector3.UP * 0.05
			if _is_free(head, place):
				_from = place
				_look = head - Vector3.UP * 0.10 * size
				_time = 0.0
				_filming = true
				_place = _speaker.global_position
				_move()
				_camera.make_current()
				return
	_release()

func _is_free(head: Vector3, place: Vector3) -> bool:
	var space := (_speaker as Node3D).get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(head, place + (place - head).normalized() * 0.25, 1)
	if not space.intersect_ray(query).is_empty():
		return false
	for other: Node3D in get_tree().get_nodes_in_group("actor"):
		if other == _speaker or not other.is_visible_in_tree():
			continue
		var beside := Geometry3D.get_closest_point_to_segment(_head(other), head, place)
		if beside.distance_to(_head(other)) < 0.42:
			return false
	return true

func _move() -> void:
	# A slow push towards the face.
	var closer := 1.0 - minf(_time * 0.018, 0.14)
	_camera.look_at_from_position(_look + (_from - _look) * closer, _look)

func _process(delta: float) -> void:
	if is_instance_valid(_speaker):
		_speaker.model.mouth = VoiceManager.loudness()
	if _filming:
		_time += delta
		if is_instance_valid(_speaker): # Stay with a speaker who is still walking.
			var step := _speaker.global_position - _place
			_place = _speaker.global_position
			_from += step
			_look += step
		_move()
		_face(_speaker, 6.0 * delta)
		_face(_listener, 6.0 * delta)
