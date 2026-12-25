class_name SevenTrees
extends StaticBody3D
## The seven sala trees. Its children called Tree1 to Tree7 stand in a line
## along +X. One strong arrow, shot along the line, goes through all of them.

@export var target_id: StringName = &"sala_trees"
@export var gap := 4.0

var done := false

func _ready() -> void:
	add_to_group("target")
	EventBus.objective_changed.connect(func(goal: ObjectiveData, _count: int) -> void: $Stand.visible = goal.target_id == target_id)
	$Stand.visible = false

func take_hit(amount: float, at: Vector3, source: Node = null, data: ArrowData = null) -> void:
	var mission := MissionManager.objective()
	if done or not source is Player or mission == null or mission.target_id != target_id:
		return
	var along := global_basis.x.normalized()
	var way := ((at - (source as Player).global_position) * Vector3(1, 0, 1)).normalized()
	if way.dot(along) < 0.88:
		EventBus.hint.emit("Stand in line with all seven trees.")
		return
	if amount < lerpf(data.min_damage, data.max_damage, 0.6):
		EventBus.hint.emit("Draw the bow fully before you shoot.")
		return
	done = true
	$Stand.visible = false
	remove_from_group("target")
	_pierce(at, along)

func _pierce(at: Vector3, along: Vector3) -> void:
	AudioManager.play("seven_trees", 2.0, 0.0)
	var streak := MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = 0.05
	shape.height = 3.4
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(1.0, 0.86, 0.5)
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shape.material = light
	streak.mesh = shape
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(streak)
	streak.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)), at)
	var tween := streak.create_tween()
	for i in 7:
		var place := at + along * gap * i
		tween.tween_property(streak, "global_position", place, 0.13 if i > 0 else 0.02)
		tween.tween_callback(_shake.bind(i + 1, place))
	tween.tween_property(streak, "global_position", at + along * gap * 9.0, 0.2)
	tween.tween_callback(func() -> void: GameManager.player.camera_rig.shake(0.9))
	tween.tween_interval(0.3)
	# The arrow comes back to the quiver.
	tween.tween_property(streak, "global_position", at + along * gap * 3.0 + Vector3.UP * 9.0, 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_property(streak, "global_position", GameManager.player.global_position + Vector3.UP * 1.5, 0.45).set_ease(Tween.EASE_IN)
	await tween.finished
	streak.queue_free()
	Sparkle.burst(get_parent(), GameManager.player.global_position + Vector3.UP * 1.5)
	await get_tree().create_timer(0.7).timeout
	EventBus.progress.emit(&"hit", target_id)

func _shake(number: int, place: Vector3) -> void:
	Sparkle.burst(get_parent(), place, Color(1.0, 0.75, 0.3), 26, 3.4)
	var tree := get_node_or_null("Tree%d" % number) as Node3D
	if tree:
		var tween := tree.create_tween()
		for turn: float in [-0.05, 0.035, -0.02, 0.0]:
			tween.tween_property(tree, "rotation:z", turn, 0.16)
