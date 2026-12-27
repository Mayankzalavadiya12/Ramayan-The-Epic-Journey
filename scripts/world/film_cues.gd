class_name FilmCues
extends RefCounted
## Lets actors move and act during a story scene. Every shot can have cues:
##   show Name            hide Name
##   clip Name Clip [speed]      play an animation
##   turn Name degrees           look in a direction (0 is +Z)
##   move Name x,y,z [x,y,z]     from here (or from the first place) to a place.
##                               Name can also be a group of people.
##   burst x,y,z                 golden light
##   grow Name times             become larger during the shot
##   shoot Name                  draw the bow and loose
##   astra kind x,y,z x,y,z      a divine arrow flies (agni, varuna or vayu)
## Name is the name of a node in the level.

var level: Node
var _moves: Array[Dictionary] = []
var _grows: Array[Dictionary] = []

func _init(level_node: Node) -> void:
	level = level_node

func start(cues: PackedStringArray) -> void:
	finish()
	for cue in cues:
		var words := cue.split(" ", false)
		if words[0] == "burst":
			Sparkle.burst(level, _point(words[1]), Color(1.0, 0.6, 0.25), 110, 4.5)
			continue
		if words[0] == "astra":
			AstraFx.demo(level, words[1], _point(words[2]), _point(words[3]))
			continue
		var actor := level.find_child(words[1], true, false) as Node3D
		if actor == null:
			push_error("Film cue: no actor called " + words[1])
			continue
		match words[0]:
			"grow": _grows.append({"actor": actor, "from": actor.scale, "to": actor.scale * float(words[2])})
			"shoot": _shoot(actor)
			"show": actor.visible = true
			"hide": actor.visible = false
			"turn": _turn(actor, deg_to_rad(float(words[2])))
			"clip": actor.model.action(StringName(words[2]), float(words[3]) if words.size() > 3 else 1.0)
			"move":
				var from := _point(words[2]) if words.size() > 3 else actor.global_position
				var to := _point(words[-1])
				_moves.append({"actor": actor, "from": from, "to": to})
				var way := to - from
				if Vector2(way.x, way.z).length() > 0.1:
					_turn(actor, atan2(way.x, way.z))
				actor.global_position = from
				actor.reset_physics_interpolation()

func _shoot(actor: Node3D) -> void:
	actor.model.start_aim()
	var tween := actor.create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(actor.model.release_bow)
	tween.tween_interval(0.8)
	tween.tween_callback(actor.model.stop_aim)

func _point(text: String) -> Vector3:
	var numbers := text.split_floats(",")
	return Vector3(numbers[0], numbers[1], numbers[2])

func _turn(actor: Node3D, yaw: float) -> void:
	if actor is Npc:
		actor.face(yaw)
	else:
		actor.global_rotation.y = yaw

## t runs from 0 to 1 during the shot, like the camera.
func update(t: float, seconds: float) -> void:
	for item in _grows:
		item["actor"].scale = item["from"].lerp(item["to"], smoothstep(0.0, 0.85, t))
	for item in _moves:
		var actor: Node3D = item["actor"]
		if not is_instance_valid(actor):
			continue
		var eased := smoothstep(0.0, 1.0, t)
		actor.global_position = item["from"].lerp(item["to"], eased)
		if actor is Npc and actor.model is HumanoidModel and actor.walks:
			var speed: float = item["from"].distance_to(item["to"]) / maxf(seconds, 0.1) * 6.0 * t * (1.0 - t)
			actor.model.set_move(speed)
		elif not actor is Npc: # A group: everyone in it walks.
			for person in actor.get_children():
				if person is Npc and person.model is HumanoidModel and person.walks:
					var pace: float = item["from"].distance_to(item["to"]) / maxf(seconds, 0.1) * 6.0 * t * (1.0 - t)
					person.model.set_move(pace / person.size)

## Puts everyone where the last shot would have left them.
func finish() -> void:
	for item in _moves:
		if is_instance_valid(item["actor"]):
			item["actor"].global_position = item["to"]
			if item["actor"] is Npc and item["actor"].model is HumanoidModel:
				item["actor"].model.set_move(0.0)
	_moves.clear()
	for item in _grows:
		if is_instance_valid(item["actor"]):
			item["actor"].scale = item["to"]
	_grows.clear()
