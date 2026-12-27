class_name AstraFx
## The fire, rain and wind of the divine arrows, made from particles.

const COLORS := {"agni": Color(1.0, 0.5, 0.15), "varuna": Color(0.35, 0.65, 1.0), "vayu": Color(0.75, 1.0, 0.9)}

static func _particles(amount: int, life: float, size: Vector2, color: Color, add := true, stretch := false) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.amount = amount
	node.lifetime = life
	var quad := QuadMesh.new()
	quad.size = size
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/textures/soft_dot.png")
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if stretch else BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	quad.material = material
	node.mesh = quad
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	node.scale_amount_curve = fade
	return node

## Burns until put out with `stop`.
static func flames(parent: Node3D, at: Vector3, size := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Flames"
	parent.add_child(root)
	root.position = at
	var fire := _particles(int(40 * size), 0.9, Vector2.ONE * 0.55 * size, Color(1.0, 0.45, 0.1))
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.35 * size
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0, 2.2, 0)
	fire.initial_velocity_min = 0.4
	fire.initial_velocity_max = 1.3 * size
	root.add_child(fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 2.5
	light.omni_range = 6.0 * size
	light.position.y = 0.8
	root.add_child(light)
	return root

static func stop(effect: Node3D) -> void:
	if not is_instance_valid(effect):
		return
	for child in effect.get_children():
		if child is CPUParticles3D:
			child.emitting = false
		elif child is Light3D:
			child.visible = false
	effect.create_tween().tween_callback(effect.queue_free).set_delay(2.0)

static func rain(parent: Node3D, at: Vector3, seconds := 6.0) -> void:
	var drops := _particles(420, 0.55, Vector2(0.09, 1.1), Color(0.25, 0.5, 0.95, 0.95), false, true)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(2.0, 0.3, 2.0)
	drops.direction = Vector3.DOWN
	drops.spread = 2.0
	drops.gravity = Vector3(0, -8, 0)
	drops.initial_velocity_min = 7.0
	drops.initial_velocity_max = 9.0
	drops.scale_amount_curve = null
	_for_a_while(parent, drops, at + Vector3.UP * 4.2, seconds)
	var cloud := _particles(40, 3.0, Vector2.ONE * 2.4, Color(0.16, 0.2, 0.32, 0.95), false)
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(1.8, 0.25, 1.8)
	cloud.gravity = Vector3.ZERO
	_for_a_while(parent, cloud, at + Vector3.UP * 4.5, seconds)
	var steam := _particles(30, 2.0, Vector2.ONE * 1.1, Color(0.8, 0.82, 0.85, 0.35), false)
	steam.direction = Vector3.UP
	steam.spread = 25.0
	steam.gravity = Vector3(0, 0.6, 0)
	steam.initial_velocity_max = 0.8
	_for_a_while(parent, steam, at, seconds * 0.6)
	AudioManager.play("rain", -4.0, 0.0)
	AudioManager.play("thunder", -10.0, 0.0)

static func wind(parent: Node3D, at: Vector3, direction: Vector3, seconds := 4.0) -> void:
	var way := direction.normalized()
	for item: Array in [[Color(0.3, 0.85, 0.75, 0.75), Vector2(0.3, 0.3), 110], [Color(0.75, 0.4, 0.08, 1.0), Vector2(0.28, 0.18), 70]]:
		var gust := _particles(item[2], 1.2, item[1], item[0], false)
		gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		gust.emission_sphere_radius = 1.6
		gust.direction = way
		gust.spread = 16.0
		gust.gravity = Vector3(0, 0.5, 0)
		gust.initial_velocity_min = 5.0
		gust.initial_velocity_max = 11.0
		gust.tangential_accel_min = 3.0
		gust.tangential_accel_max = 8.0
		_for_a_while(parent, gust, at - way * 2.0, seconds)
	_vortex(parent, at, way, seconds)
	AudioManager.play("wind", -3.0, 0.0)

## Rings of air that widen as they are blown along.
static func _vortex(parent: Node3D, at: Vector3, way: Vector3, seconds: float) -> void:
	for i in 6:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.9
		torus.outer_radius = 1.0
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.25, 0.8, 0.72, 0.75)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		torus.material = material
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		parent.add_child(ring)
		ring.global_position = at
		ring.global_basis = Basis(Quaternion(Vector3.UP, way))
		ring.scale = Vector3.ONE * 0.2
		ring.visible = false
		var tween := ring.create_tween()
		tween.tween_interval(i * seconds / 9.0)
		tween.tween_callback(ring.show)
		tween.tween_property(ring, "global_position", at + way * 5.0, 1.3)
		tween.parallel().tween_property(ring, "scale", Vector3.ONE * 2.4, 1.3)
		tween.parallel().tween_property(material, "albedo_color:a", 0.0, 1.3)
		tween.tween_callback(ring.queue_free)

static func _for_a_while(parent: Node3D, node: CPUParticles3D, at: Vector3, seconds: float) -> void:
	parent.add_child(node)
	node.global_position = at
	var tween := node.create_tween()
	tween.tween_callback(node.set_emitting.bind(false)).set_delay(seconds)
	tween.tween_callback(node.queue_free).set_delay(node.lifetime)

## The arrow of a film: flies from one place to the other, then its power wakes.
static func demo(parent: Node3D, kind: String, from: Vector3, to: Vector3) -> void:
	var arrow := Node3D.new()
	parent.add_child(arrow)
	var glow := _particles(30, 0.35, Vector2.ONE * 0.35, COLORS[kind])
	glow.local_coords = false
	glow.gravity = Vector3.ZERO
	arrow.add_child(glow)
	arrow.global_position = from
	var burning: Node3D = null
	if kind == "varuna": # There must be a fire for the rain to put out.
		burning = flames(parent, parent.to_local(to))
	AudioManager.play("fire_arrow", -4.0, 0.0)
	var tween := arrow.create_tween()
	tween.tween_interval(0.5)
	tween.tween_property(arrow, "global_position", to, 1.2)
	tween.tween_callback(func() -> void:
		Sparkle.burst(parent, to, COLORS[kind], 90, 4.0)
		match kind:
			"agni":
				var fire := flames(parent, parent.to_local(to), 1.3)
				AudioManager.play("explosion", -12.0, 0.0)
				fire.create_tween().tween_callback(stop.bind(fire)).set_delay(5.0)
			"varuna":
				rain(parent, to, 4.0)
				stop(burning)
			"vayu":
				wind(parent, to, to - from, 3.5)
		arrow.queue_free())
