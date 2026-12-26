class_name WarField
## Builds the battlefield before the burning fortress of Lanka.

const ENV := "res://assets/environments/%s.glb"
const MESH := "res://assets/environments/meshes/%s.res"
const TEXTURE := "res://assets/textures/%s.jpg"

const SKY := "
shader_type sky;
uniform sampler2D clouds : repeat_enable;
void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(vec3(0.95, 0.42, 0.16), vec3(0.36, 0.13, 0.19), smoothstep(0.0, 0.22, up));
	color = mix(color, vec3(0.06, 0.05, 0.14), smoothstep(0.2, 0.75, up));
	vec2 uv = EYEDIR.xz / (up + 0.18) * 0.16;
	float a = texture(clouds, uv + vec2(TIME * 0.004, 0.0)).r;
	float b = texture(clouds, uv * 2.3 - vec2(TIME * 0.007, TIME * 0.002)).r;
	float cover = smoothstep(0.42, 0.78, a * 0.7 + b * 0.45) * smoothstep(0.015, 0.14, up);
	vec3 cloud = mix(vec3(1.0, 0.45, 0.14), vec3(0.11, 0.06, 0.09), smoothstep(0.45, 0.85, b));
	color = mix(color, cloud, cover * 0.85);
	float sun = max(dot(EYEDIR, normalize(vec3(-0.55, 0.14, -0.8))), 0.0);
	color += vec3(1.0, 0.5, 0.2) * (pow(sun, 220.0) * 1.4 + pow(sun, 12.0) * 0.35);
	if (EYEDIR.y < 0.0) {
		color = vec3(0.2, 0.11, 0.08);
	}
	COLOR = color;
}"

const FLAG := "
shader_type spatial;
render_mode cull_disabled;
uniform vec3 color : source_color;
void vertex() {
	float free = UV.x;
	VERTEX.z += sin(TIME * 4.0 + UV.x * 6.0 + NODE_POSITION_WORLD.x) * 0.22 * free;
	VERTEX.y += sin(TIME * 3.0 + UV.x * 4.0 + NODE_POSITION_WORLD.z) * 0.08 * free;
}
void fragment() {
	// A golden border and a sun in the middle.
	float edge = step(UV.y, 0.1) + step(0.9, UV.y) + step(0.92, UV.x);
	float emblem = step(distance(UV * vec2(1.6, 1.0), vec2(0.72, 0.5)), 0.2);
	ALBEDO = mix(color, vec3(0.95, 0.66, 0.16), clamp(edge + emblem, 0.0, 1.0));
	ROUGHNESS = 0.85;
}"

static func build(level: Node3D, half: float) -> void:
	var field := Node3D.new()
	field.name = "Field"
	level.add_child(field)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var quality := SettingsManager.quality
	_sky(level)
	_ground(field, half)
	_fortress(field, half, quality)
	_mountains(field, random)
	_forests(field, random, quality)
	_debris(field, half, random)
	_flags(field, half, quality)
	_armies(field, half, quality)
	field.add_child(WarFx.embers(half, [40, 90, 160][quality]))
	var volleys := WarVolleys.new()
	volleys.half = half
	field.add_child(volleys)

static func _sky(level: Node3D) -> void:
	var environment: Environment = level.get_node("WorldEnvironment").environment.duplicate()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var clouds := NoiseTexture2D.new()
	clouds.width = 512
	clouds.height = 512
	clouds.seamless = true
	clouds.noise = noise
	var shader := Shader.new()
	shader.code = SKY
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("clouds", clouds)
	var sky := Sky.new()
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.sky = sky
	environment.fog_sky_affect = 0.15
	environment.fog_density = 0.0038
	environment.fog_light_color = Color(0.5, 0.3, 0.26)
	level.get_node("WorldEnvironment").environment = environment

static func _ground(field: Node3D, half: float) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 520.0
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = load(TEXTURE % "soil_albedo")
	earth.normal_enabled = true
	earth.normal_texture = load(TEXTURE % "soil_normal")
	earth.albedo_color = Color(0.68, 0.64, 0.62)
	earth.uv1_scale = Vector3.ONE * 130.0
	earth.roughness = 0.95
	plane.material = earth
	ground.mesh = plane
	field.add_child(ground)
	_block(field, Vector3(0, -0.5, 0), Vector3(half * 6.0, 1.0, half * 6.0))
	for side: Array in [[Vector3(0, 0, -half), Vector3(half * 2.2, 12, 1.6)], [Vector3(0, 0, half), Vector3(half * 2.2, 12, 1.6)],
			[Vector3(-half, 0, 0), Vector3(1.6, 12, half * 2.2)], [Vector3(half, 0, 0), Vector3(1.6, 12, half * 2.2)]]:
		_block(field, side[0] + Vector3.UP * 6.0, side[1])

## The wall and gate behind the demon army, with towers and the burning city.
static func _fortress(field: Node3D, half: float, quality: int) -> void:
	var back := -half - 1.0
	_prop(field, "gate", Vector3(0, 0, back), 0.0)
	for i in range(1, 9):
		for side: float in [-1.0, 1.0]:
			_prop(field, "wall", Vector3(side * (2.6 + i * 8.0), 0, back), 0.0)
	var stone := _plain(Color(0.36, 0.27, 0.2))
	var gold := _plain(Color(0.85, 0.6, 0.18), 0.6)
	for x: float in [-52.0, -34.0, -17.0, 17.0, 34.0, 52.0]:
		var tall := 13.0 + absf(x) * 0.08
		_mesh(field, _tube(2.3, 2.9, tall), Vector3(x, tall / 2.0, back - 2.0), stone)
		_mesh(field, _tube(3.0, 3.0, 0.7), Vector3(x, tall, back - 2.0), stone)
		_mesh(field, _tube(0.0, 2.5, 3.6), Vector3(x, tall + 2.1, back - 2.0), gold)
	for at: Vector3 in [Vector3(0, 6, back - 26.0), Vector3(-44, 3, back - 30.0), Vector3(46, 4, back - 34.0)]:
		var palace := _prop(field, "palace", at, 0.0)
		palace.scale = Vector3.ONE * (1.5 if at.x == 0.0 else 1.0)
	# Parts of the city burn.
	var fires: Array = [Vector3(-34, 13.5, back - 2), Vector3(17, 13.5, back - 2), Vector3(-20, 9, back - 18),
		Vector3(30, 11, back - 26), Vector3(52, 16, back - 2), Vector3(-7, 14, back - 24)]
	for i in fires.size():
		var fire := WarFx.fire(2.6, [10, 18, 28][quality])
		fire.position = fires[i]
		field.add_child(fire)
		if i < [2, 3, 4][quality]:
			var smoke := WarFx.smoke(5.0, [8, 12, 18][quality])
			smoke.position = fires[i] + Vector3.UP * 3.0
			field.add_child(smoke)
		if i < quality + 1:
			var glow := OmniLight3D.new()
			glow.light_color = Color(1.0, 0.45, 0.12)
			glow.light_energy = 3.0
			glow.omni_range = 16.0
			glow.position = fires[i] + Vector3(0, 1.5, 2.0)
			field.add_child(glow)

static func _mountains(field: Node3D, random: RandomNumberGenerator) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.05
	var rock := _plain(Color(0.14, 0.09, 0.11))
	for i in 22:
		var angle := TAU * i / 22.0 + random.randf_range(-0.1, 0.1)
		var distance := random.randf_range(190.0, 235.0)
		var height := random.randf_range(30.0, 72.0)
		var radius := random.randf_range(38.0, 60.0)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings: Array = []
		for r in 5:
			var t := r / 4.0
			var ring := PackedVector3Array()
			for s in 14:
				var a := TAU * s / 14.0
				var rough := 1.0 + noise.get_noise_3d(cos(a) * 40.0, i * 30.0, sin(a) * 40.0 + r * 9.0) * 0.8
				ring.append(Vector3(cos(a) * radius * (1.0 - t * 0.95) * rough, height * pow(t, 1.25) * (1.0 if r < 4 else rough), sin(a) * radius * (1.0 - t * 0.95) * rough))
			rings.append(ring)
		for r in 4:
			for s in 14:
				var a: Vector3 = rings[r][s]
				var b: Vector3 = rings[r][(s + 1) % 14]
				var c: Vector3 = rings[r + 1][s]
				var d: Vector3 = rings[r + 1][(s + 1) % 14]
				for v: Vector3 in [a, b, c, b, d, c]:
					tool.add_vertex(v)
		tool.generate_normals()
		_mesh(field, tool.commit(), Vector3(cos(angle) * distance, -2.0, sin(angle) * distance), rock)

static func _forests(field: Node3D, random: RandomNumberGenerator, quality: int) -> void:
	for kind: Array in [["tree_tall", 0], ["tree_wide", 1], ["tree_broad", 2]]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = load(MESH % kind[0])
		multi.instance_count = [40, 70, 110][quality]
		for i in multi.instance_count:
			var angle := random.randf() * TAU
			var distance := random.randf_range(108.0, 175.0)
			var at := Vector3(cos(angle) * distance, 0, sin(angle) * distance)
			# The city of Lanka stands on the north side.
			if at.z < -50.0 and absf(at.x) < 75.0:
				at.z = -at.z
			var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(1.0, 1.8))
			multi.set_instance_transform(i, Transform3D(basis, at))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		field.add_child(node)

## Rocks, broken chariots, fallen arrows and small fires in and around the arena.
static func _debris(field: Node3D, half: float, random: RandomNumberGenerator) -> void:
	for i in 40:
		var at := Vector3(random.randf_range(-half, half), 0, random.randf_range(-half, half))
		var rock := _prop(field, "rock_a", at, random.randf() * TAU)
		rock.scale = Vector3.ONE * random.randf_range(0.08, 0.25)
	for side: float in [-1.0, 1.0]:
		_prop(field, "banner", Vector3(side * 8.0, 0, -half + 1.5), 0.0)
		for i in 5:
			var z := -half + 6.0 + i * 14.0
			var rubble := _prop(field, "rock_b", Vector3(side * (half + 1.0), -0.3, z), i * 1.7)
			rubble.scale = Vector3.ONE * 0.45
		_prop(field, "chariot_broken", Vector3(side * 19.0, 0, -side * 12.0), side * 0.8)
		_prop(field, "chariot", Vector3(side * (half + 3.0), 0, side * 9.0), side * 2.0)
		_prop(field, "chariot", Vector3(side * 12.0, 0, half + 6.0), PI - side * 0.4)
		var wheel := _prop(field, "chariot_wheel", Vector3(side * 9.0, 0.15, side * 21.0), side)
		wheel.rotation.x = 1.4
		for i in 5:
			_prop(field, "spear", Vector3(side * random.randf_range(14.0, 30.0), -0.3, random.randf_range(-28.0, 28.0)), random.randf()) \
				.rotation.z = random.randf_range(-0.5, 0.5)
		for at: Vector3 in [Vector3(side * 26.0, 0, -22.0), Vector3(side * 29.0, 0, 17.0)]:
			var fire := WarFx.fire(0.9, 14)
			fire.position = at
			field.add_child(fire)
			var smoke := WarFx.smoke(1.8, 8)
			smoke.position = at + Vector3.UP * 1.5
			field.add_child(smoke)
	# Arrows standing in the ground.
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.012
	shaft.bottom_radius = 0.012
	shaft.height = 0.8
	shaft.radial_segments = 4
	shaft.rings = 0
	shaft.material = _plain(Color(0.45, 0.3, 0.14))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = shaft
	multi.instance_count = 260
	for i in multi.instance_count:
		var at := Vector3(random.randf_range(-half, half), 0.28, random.randf_range(-half, half))
		var basis := Basis.from_euler(Vector3(random.randf_range(-0.6, 0.6), 0, random.randf_range(-0.6, 0.6)))
		multi.set_instance_transform(i, Transform3D(basis, at))
	var arrows := MultiMeshInstance3D.new()
	arrows.multimesh = multi
	arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(arrows)

static func _flags(field: Node3D, half: float, quality: int) -> void:
	var shader := Shader.new()
	shader.code = FLAG
	var materials: Array = []
	for color: Color in [Color(0.95, 0.42, 0.04), Color(0.42, 0.03, 0.05)]:
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("color", color)
		materials.append(material)
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(2.4, 1.4)
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 10
	var wood := _plain(Color(0.25, 0.15, 0.07))
	var count: int = [5, 8, 11][quality]
	for side: float in [-1.0, 1.0]:
		for i in count:
			var z := -52.0 + i * 104.0 / (count - 1)
			var at := Vector3(side * (half + 4.0 + (i % 3) * 7.0), 0, z)
			_mesh(field, _tube(0.06, 0.09, 6.0), at + Vector3.UP * 3.0, wood)
			# Vanara colours in the south, the colours of Lanka in the north.
			var flag := _mesh(field, cloth, at + Vector3(1.2, 5.2, 0), materials[0 if z > 0.0 else 1])
			flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The two great armies face each other across the field, beside the arena.
static func _armies(field: Node3D, half: float, quality: int) -> void:
	var total: int = [700, 1800, 3200][quality]
	var side_count := total * 2 / 9
	var index := 0
	for side: float in [-1.0, 1.0]:
		var x := half + 4.0 if side > 0.0 else -half - 58.0
		WarCrowd.army(field, false, Rect2(x, 3.0, 54.0, 50.0), side_count, PI, 20 + index)
		WarCrowd.army(field, true, Rect2(x, -half + 1.0, 54.0, half - 6.0), side_count, 0.0, 30 + index)
		index += 1
	WarCrowd.army(field, false, Rect2(-30.0, half + 9.0, 60.0, 26.0), total - side_count * 4, PI, 40)

static func _plain(color: Color, metal := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = 0.5 if metal > 0.0 else 0.92
	return material

static func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 0
	return mesh

static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

static func _prop(parent: Node3D, file: String, at: Vector3, turn: float) -> Node3D:
	var item: Node3D = load(ENV % file).instantiate()
	item.position = at
	item.rotation.y = turn
	parent.add_child(item)
	return item

static func _block(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.add_child(shape)
	parent.add_child(body)
