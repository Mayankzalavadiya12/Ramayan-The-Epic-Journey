class_name WarFx
## Fire, smoke, dust, sparks and blasts of the War section.

static var _soft: GradientTexture2D

## A soft round spot, used by every particle.
static func soft() -> Texture2D:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.width = 64
		_soft.height = 64
	return _soft

static func _quad(size: float, additive: bool) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.albedo_texture = soft()
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.disable_receive_shadows = true
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	mesh.material = material
	return mesh

static func _ramp(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / (colors.size() - 1)))
	gradient.colors = PackedColorArray(colors)
	return gradient

static func _emitter(amount: int, life: float, size: float, additive: bool, colors: Array) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(amount, 1)
	particles.lifetime = life
	particles.mesh = _quad(size, additive)
	particles.color_ramp = _ramp(colors)
	particles.local_coords = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles

static func fire(size: float, amount: int) -> CPUParticles3D:
	var p := _emitter(amount, 1.1, size, true, [Color(1.0, 0.85, 0.35, 0.9), Color(1.0, 0.35, 0.05, 0.75), Color(0.4, 0.05, 0.0, 0.0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.45
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, size * 1.6, 0)
	p.initial_velocity_min = size * 0.3
	p.initial_velocity_max = size * 1.1
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.preprocess = 1.0
	return p

static func smoke(size: float, amount: int) -> CPUParticles3D:
	var p := _emitter(amount, 9.0, size, false, [Color(0.12, 0.09, 0.09, 0.0), Color(0.14, 0.11, 0.11, 0.6), Color(0.3, 0.24, 0.24, 0.0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.3
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 14.0
	p.gravity = Vector3(0.12, 0.05, 0)
	p.initial_velocity_min = size * 0.2
	p.initial_velocity_max = size * 0.45
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grow
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	p.preprocess = 9.0
	return p

## Slow glowing sparks that fill the air of the battlefield.
static func embers(half: float, amount: int) -> CPUParticles3D:
	var p := _emitter(amount, 7.0, 0.09, true, [Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.55, 0.15, 0.9), Color(0.8, 0.2, 0.05, 0.0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(half, 3.0, half)
	p.direction = Vector3(1, 0.4, 0.3)
	p.spread = 30.0
	p.gravity = Vector3(0.1, 0.12, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.preprocess = 7.0
	return p

static func _once(parent: Node, particles: CPUParticles3D, at: Vector3) -> void:
	particles.one_shot = true
	particles.explosiveness = 0.95
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	parent.get_tree().create_timer(particles.lifetime + 0.3, false).timeout.connect(particles.queue_free)

static func burst(parent: Node, at: Vector3, color: Color, amount: int, size: float, speed: float) -> void:
	var p := _emitter(amount, 0.8, size, true, [Color(1, 1, 1, 1), color, Color(color.r, color.g, color.b, 0.0)])
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -6.0, 0)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.damping_min = 2.0
	p.damping_max = 4.0
	_once(parent, p, at)

static func dust(parent: Node, at: Vector3, radius: float) -> void:
	var p := _emitter(22, 1.6, radius * 0.45, false, [Color(0.45, 0.34, 0.26, 0.55), Color(0.4, 0.32, 0.27, 0.0)])
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.3
	p.direction = Vector3.RIGHT
	p.spread = 180.0
	p.flatness = 0.85
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = radius * 0.4
	p.initial_velocity_max = radius
	p.damping_min = radius * 0.5
	p.damping_max = radius * 0.8
	_once(parent, p, at + Vector3.UP * 0.4)

## A ring on the ground that grows to the given radius.
static func ring(parent: Node, at: Vector3, radius: float, color: Color, seconds: float) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.88
	mesh.outer_radius = 1.0
	mesh.rings = 48
	mesh.ring_segments = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.global_position = at + Vector3.UP * 0.12
	node.scale = Vector3(0.2, 0.15, 0.2)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3(radius, 0.15, radius), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(node.queue_free)
	return node

static func flash(parent: Node, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	light.global_position = at
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.55)
	tween.tween_callback(light.queue_free)

static func explosion(parent: Node, at: Vector3, color: Color, radius: float) -> void:
	burst(parent, at + Vector3.UP, color, 40, radius * 0.22, radius * 2.2)
	burst(parent, at + Vector3.UP, Color(1.0, 0.45, 0.1), 24, radius * 0.45, radius * 0.9)
	dust(parent, at, radius)
	ring(parent, at, radius, color, 0.6)
	flash(parent, at + Vector3.UP * 2.0, color, 6.0, radius * 3.0)
	AudioManager.play("explosion", -3.0)
