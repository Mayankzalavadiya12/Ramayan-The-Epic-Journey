class_name WarCrowd
## The great armies far from the arena: thousands of small warriors drawn in a
## few calls. A shader makes each of them move by himself.

const SHADER := "
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
varying vec3 tint;
void vertex() {
	float phase = INSTANCE_CUSTOM.r * 6.2831;
	float beat = TIME * (3.0 + INSTANCE_CUSTOM.g * 3.0) + phase;
	// Hopping and pushing forward, as in a battle cry.
	VERTEX.y += max(sin(beat), 0.0) * 0.16 * INSTANCE_CUSTOM.b;
	VERTEX.z += sin(beat * 0.5) * 0.12;
	// The raised weapon (marked by alpha) swings.
	float arm = 1.0 - COLOR.a;
	VERTEX.z += arm * sin(beat * 1.3) * 0.28;
	tint = COLOR.rgb * (0.75 + INSTANCE_CUSTOM.g * 0.35);
}
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.9;
	// Lifted a little, or the far ranks are only black shapes against the sky.
	EMISSION = tint * 0.14;
}"

static var _shader: Shader

## Fills a rectangle with ranks of warriors that look towards "face" (radians).
static func army(parent: Node3D, rakshasa: bool, area: Rect2, count: int, face: float, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	# Without instance colours some phones draw the warriors black.
	multi.use_colors = true
	multi.mesh = _warrior(rakshasa)
	multi.instance_count = count
	var columns := maxi(int(sqrt(count * area.size.x / area.size.y)), 1)
	var rows := ceili(float(count) / columns)
	var cell := Vector2(area.size.x / columns, area.size.y / rows)
	# Instances are shuffled, so that a lower quality thins the ranks evenly.
	var order: Array = range(count)
	for i in range(count - 1, 0, -1):
		var j := random.randi_range(0, i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	for i in count:
		var n: int = order[i]
		var at := area.position + Vector2((n % columns + 0.5) * cell.x, (n / columns + 0.5) * cell.y)
		at += Vector2(random.randf_range(-0.35, 0.35) * cell.x, random.randf_range(-0.3, 0.3) * cell.y)
		var size := random.randf_range(0.9, 1.12) * (1.1 if rakshasa else 1.0)
		var basis := Basis(Vector3.UP, face + random.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size)
		multi.set_instance_transform(i, Transform3D(basis, Vector3(at.x, 0, at.y)))
		multi.set_instance_color(i, Color.WHITE)
		multi.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf_range(0.2, 1.0), 1))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group("war_crowd")
	parent.add_child(node)

## A warrior of about 150 triangles.
static func _warrior(rakshasa: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := Color(0.2, 0.27, 0.2) if rakshasa else Color(0.55, 0.32, 0.15)
	var cloth := Color(0.33, 0.05, 0.04) if rakshasa else Color(0.85, 0.48, 0.08)
	var metal := Color(0.3, 0.3, 0.33)
	var wood := Color(0.28, 0.17, 0.08)
	for side: float in [-1.0, 1.0]:
		_part(tool, _cylinder(0.075, 0.1, 0.78), Vector3(side * 0.13, 0.39, 0), Vector3.ZERO, skin)
		_part(tool, _cylinder(0.055, 0.065, 0.62), Vector3(side * 0.34, 1.22, 0.06), Vector3(-0.3, 0, side * 0.35), skin)
	_part(tool, _cylinder(0.2, 0.25, 0.28), Vector3(0, 0.84, 0), Vector3.ZERO, cloth)
	_part(tool, _cylinder(0.27, 0.18, 0.56), Vector3(0, 1.24, 0), Vector3.ZERO, skin if not rakshasa else metal.darkened(0.3))
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.3
	ball.radial_segments = 6
	ball.rings = 3
	_part(tool, ball, Vector3(0, 1.66, 0), Vector3.ZERO, skin)
	if rakshasa:
		for side: float in [-1.0, 1.0]:
			_part(tool, _cylinder(0.0, 0.045, 0.22), Vector3(side * 0.13, 1.82, 0), Vector3(0, 0, -side * 0.5), Color(0.75, 0.68, 0.5))
		# Spear and shield.
		_part(tool, _cylinder(0.02, 0.02, 2.0), Vector3(0.45, 1.3, 0.2), Vector3(0.12, 0, 0), wood, 0.0)
		_part(tool, _cylinder(0.0, 0.06, 0.3), Vector3(0.45, 2.42, 0.33), Vector3(0.12, 0, 0), metal.lightened(0.4), 0.0)
		_part(tool, _cylinder(0.26, 0.26, 0.05), Vector3(-0.4, 1.1, 0.25), Vector3(PI / 2, 0, 0), cloth.lightened(0.1))
	else:
		# Tail and mace.
		_part(tool, _cylinder(0.03, 0.06, 0.7), Vector3(0, 0.9, -0.35), Vector3(-1.0, 0, 0), skin)
		_part(tool, _cylinder(0.025, 0.035, 0.75), Vector3(0.45, 1.55, 0.2), Vector3(0.4, 0, 0), wood, 0.0)
		_part(tool, ball, Vector3(0.45, 1.95, 0.37), Vector3.ZERO, Color(0.75, 0.55, 0.15), 0.0)
	var mesh := tool.commit()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = _shader
	mesh.surface_set_material(0, material)
	return mesh

static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 5
	mesh.rings = 0
	mesh.cap_bottom = false
	return mesh

## Adds a coloured piece. Alpha 0 marks the parts that swing with the arm.
static func _part(tool: SurfaceTool, piece: PrimitiveMesh, at: Vector3, turn: Vector3, color: Color, still := 1.0) -> void:
	var data := piece.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var place := Transform3D(Basis.from_euler(turn), at)
	for index: int in data[Mesh.ARRAY_INDEX]:
		tool.set_color(Color(color.r, color.g, color.b, still))
		tool.set_normal(place.basis * normals[index])
		tool.add_vertex(place * points[index])
