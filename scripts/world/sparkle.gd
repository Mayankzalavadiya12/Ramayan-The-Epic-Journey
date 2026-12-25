class_name Sparkle
## A short burst of golden light, for magic.

static func burst(parent: Node, at: Vector3, color := Color(1.0, 0.78, 0.32), amount := 46, spread := 2.4) -> void:
	var node := CPUParticles3D.new()
	node.one_shot = true
	node.explosiveness = 0.85
	node.amount = amount
	node.lifetime = 1.3
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	node.emission_sphere_radius = 0.6
	node.direction = Vector3.UP
	node.spread = 180.0
	node.gravity = Vector3(0, 0.6, 0)
	node.initial_velocity_min = spread * 0.3
	node.initial_velocity_max = spread
	node.damping_min = 1.0
	node.damping_max = 2.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	node.scale_amount_curve = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/textures/soft_dot.png")
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	node.mesh = quad
	parent.add_child(node)
	node.global_position = at
	node.emitting = true
	node.finished.connect(node.queue_free)
