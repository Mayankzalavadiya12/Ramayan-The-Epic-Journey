extends Node
## Builds the level scenes: ground, plants, buildings, people, light.
## Run (with a window, because plant positions need the renderer): godot res://tools/build_levels.tscn
##
## The result is a normal scene that you can open and edit. Running this again
## REPLACES the level scenes, so once you start editing them by hand, stop
## using this tool for that level (see SKIP below).

const SKIP: PackedStringArray = [] # for example ["chapter_1", "chapter_2"]
const PROP := "res://assets/environments/%s.glb"
const MAT := "res://resources/materials/%s.tres"
const MESHES := "res://assets/environments/meshes/"

var root: Node3D
var world: Node3D
var solid: StaticBody3D
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var size := 200.0
var hills := 2.5
var edge_start := 100.0
var flats: Array = []      # [x, z, radius, height]
var paths: Array = []      # [PackedVector2Array, width]
var sands: Array = []      # [x, z, radius]
var rivers: Array = []     # [PackedVector2Array, width, depth]
var seas: Array = []       # [Rect2, depth]
var blocked: Array = []    # [x, z, radius]: no plants here
var paved: Array = []      # [Rect2]: stone floor
var meshes := {}

func _ready() -> void:
	noise.frequency = 0.017
	noise.fractal_octaves = 4
	detail.frequency = 0.09
	DirAccess.make_dir_recursive_absolute(MESHES)
	# To build only one level: godot res://tools/build_levels.tscn -- chapter_3
	var wanted := OS.get_cmdline_user_args()
	for item: String in ["chapter_1", "chapter_2", "chapter_3", "chapter_4", "chapter_5", "chapter_6", "chapter_7", "chapter_8_shore", "chapter_8_ayodhya", "chapter_9", "chapter_10", "chapter_11", "chapter_12"]:
		if not SKIP.has(item) and (wanted.is_empty() or wanted.has(item)):
			call("_build_" + item)
	get_tree().quit()

# ------------------------------------------------------------------ ground

func _reset(name: String, level_size: float) -> void:
	size = level_size
	for list in [flats, paths, sands, rivers, seas, blocked, paved]:
		list.clear()
	root = Node3D.new()
	root.name = name
	world = _group("World")
	solid = StaticBody3D.new()
	solid.name = "Solid"
	_add(world, solid)

func _group(name: String, parent: Node = null) -> Node3D:
	var node := Node3D.new()
	node.name = name
	_add(parent if parent else root, node)
	return node

func _add(parent: Node, child: Node) -> Node:
	parent.add_child(child, true)
	child.owner = root
	return child

func _along(line: PackedVector2Array, at: Vector2) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])))
	return best

func height(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var h := noise.get_noise_2d(x, z) * hills + detail.get_noise_2d(x, z) * 0.25 * minf(hills, 1.0)
	for sea: Array in seas:
		var inside := minf(at.y - sea[0].position.y, sea[0].end.y - at.y)
		h = lerpf(h, -sea[1], smoothstep(-6.0, 8.0, inside))
	for flat: Array in flats:
		var d := at.distance_to(Vector2(flat[0], flat[1]))
		h = lerpf(flat[3], h, smoothstep(flat[2] * 0.75, flat[2] * 1.5, d))
	for path: Array in paths:
		h = lerpf(lerpf(h, noise.get_noise_2d(x * 0.4, z * 0.4) * hills * 0.7, 0.0), h, 1.0) - 0.08 * (1.0 - smoothstep(path[1] * 0.4, path[1] * 0.9, _along(path[0], at)))
	var r := maxf(absf(x), absf(z)) * 0.6 + at.length() * 0.4
	h += pow(maxf(r - edge_start, 0.0) / 14.0, 1.7) * (3.0 + noise.get_noise_2d(x * 2.0, z * 2.0) * 3.0)
	for river: Array in rivers:
		var d := _along(river[0], at)
		h = lerpf(-river[2], h, smoothstep(river[1] * 0.28, river[1] * 0.78, d))
	return h

func _paint(x: float, z: float, slope: float) -> Color:
	var at := Vector2(x, z)
	var n := noise.get_noise_2d(x * 2.6 + 90.0, z * 2.6)
	var c := Color(smoothstep(0.0, 0.45, n + 0.05), 0, smoothstep(0.22, 0.42, slope))
	for path: Array in paths:
		c.g = maxf(c.g, 1.0 - smoothstep(path[1] * 0.35, path[1] * 0.75, _along(path[0], at) + n * 1.2))
	for sand: Array in sands:
		c.g = maxf(c.g, 1.0 - smoothstep(sand[2] * 0.7, sand[2] * 1.05, at.distance_to(Vector2(sand[0], sand[1])) + n * 3.0))
	for river: Array in rivers:
		c.g = maxf(c.g, 1.0 - smoothstep(river[1] * 0.45, river[1] * 0.8, _along(river[0], at) + n * 2.0))
	return c

func _terrain(file: String, step := 1.6) -> void:
	var count := int(size / step) + 1
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for j in count:
		for i in count:
			heights[j * count + i] = height(i * step - size / 2, j * step - size / 2)
	var chunk := 32
	var part := 0
	for cj in range(0, count - 1, chunk):
		for ci in range(0, count - 1, chunk):
			var w := mini(chunk, count - 1 - ci) + 1
			var d := mini(chunk, count - 1 - cj) + 1
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in d:
				for i in w:
					var gx := ci + i
					var gz := cj + j
					var h := heights[gz * count + gx]
					var hx := heights[gz * count + mini(gx + 1, count - 1)] - heights[gz * count + maxi(gx - 1, 0)]
					var hz := heights[mini(gz + 1, count - 1) * count + gx] - heights[maxi(gz - 1, 0) * count + gx]
					var normal := Vector3(-hx, step * 2.0, -hz).normalized()
					var x := gx * step - size / 2
					var z := gz * step - size / 2
					tool.set_normal(normal)
					tool.set_color(_paint(x, z, 1.0 - normal.y))
					tool.add_vertex(Vector3(x, h, z))
			for j in d - 1:
				for i in w - 1:
					var a := j * w + i
					for k: int in [a, a + 1, a + w, a + 1, a + w + 1, a + w]:
						tool.add_index(k)
			var mesh := tool.commit()
			mesh.surface_set_material(0, load(MAT % ("terrain" if file == "ayodhya" else "terrain_forest")))
			var path := "res://scenes/levels/data/%s_ground_%d.res" % [file, part]
			ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
			mesh.take_over_path(path)
			var node := MeshInstance3D.new()
			node.name = "Ground%d" % part
			node.mesh = mesh
			_add(world, node)
			part += 1
	var shape := HeightMapShape3D.new()
	shape.map_width = count
	shape.map_depth = count
	shape.map_data = heights
	var shape_path := "res://scenes/levels/data/%s_collision.res" % file
	ResourceSaver.save(shape, shape_path, ResourceSaver.FLAG_COMPRESS)
	shape.take_over_path(shape_path)
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	_add(world, body)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.scale = Vector3(step, 1, step)
	collision.position = Vector3((count - 1) * step - size, 0, (count - 1) * step - size) * 0.5
	# A height map needs uniform scale, so it is stored at the real spacing.
	collision.scale = Vector3.ONE * step
	for i in heights.size():
		heights[i] /= step
	shape.map_data = heights
	ResourceSaver.save(shape, shape_path, ResourceSaver.FLAG_COMPRESS)
	_add(body, collision)
	# Invisible walls at the edge of the level.
	for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var box := BoxShape3D.new()
		box.size = Vector3(2 if side.x != 0 else size, 60, 2 if side.y != 0 else size)
		_collide(box, Vector3(side.x, 0, side.y) * (edge_start + 13.0) + Vector3.UP * 20)

func _water(level: float, rect: Rect2, material := "water") -> void:
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = load(MAT % material)
	var node := MeshInstance3D.new()
	node.name = "Water"
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(rect.get_center().x, level, rect.get_center().y)
	_add(world, node)

func _mountains(snow: float, base: Color, seed_value: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ridge := FastNoiseLite.new()
	ridge.seed = seed_value
	ridge.frequency = 0.011
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 4
	var around := 120
	var deep := 12
	for j in deep + 1:
		for i in around + 1:
			var angle := TAU * i / around
			var t := float(j) / deep
			var radius := size * 0.62 + t * 210.0
			var at := Vector2(cos(angle), sin(angle)) * radius
			var h := (ridge.get_noise_2dv(at) * 0.5 + 0.62) * 78.0 * sin(PI * clampf(t * 0.93 + 0.05, 0, 1)) * (0.7 + 0.5 * noise.get_noise_2dv(at * 0.35))
			tool.set_color(base.lerp(Color(0.40, 0.38, 0.36), smoothstep(12.0, 40.0, h)).lerp(Color(0.93, 0.94, 0.96), smoothstep(snow, snow + 14.0, h)))
			tool.add_vertex(Vector3(at.x, h - 6.0, at.y))
	for j in deep:
		for i in around:
			var a := j * (around + 1) + i
			for k: int in [a, a + 1, a + around + 1, a + 1, a + around + 2, a + around + 1]:
				tool.add_index(k)
	tool.generate_normals()
	var mesh := tool.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var node := MeshInstance3D.new()
	node.name = "Mountains"
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(world, node)

# ------------------------------------------------------------------ objects

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

func _collide(shape: Shape3D, at: Vector3, turn := 0.0, tilt := 0.0) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt), at)
	_add(solid, node)

func _box(base: Transform3D, center: Vector3, extent: Vector3, tilt := 0.0) -> void:
	var box := BoxShape3D.new()
	box.size = extent
	_collide(box, base * center, base.basis.get_euler().y, tilt)

func _cylinder(at: Vector3, radius: float, tall: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	_collide(shape, at + Vector3.UP * tall / 2)

func _prop(name: String, at: Vector3, turn := 0.0, grow := 1.0, landmark := false) -> Node3D:
	var node: Node3D = load(PROP % name).instantiate()
	node.name = name.to_pascal_case()
	node.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * grow), at)
	_add(world, node)
	if landmark:
		node.add_to_group("landmark", true)
	var base := Transform3D(Basis(Vector3.UP, turn), at)
	match name:
		"palace":
			_box(base, Vector3(0, 0.7, 0), Vector3(34, 1.44, 20))
			_box(base, Vector3(0, 6, -2), Vector3(30, 10, 13))
			_box(base, Vector3(0, 0.40, 11.6), Vector3(11, 0.4, 4.4), 0.40)
			for i in 8:
				_box(base, Vector3(-14 + i * 4.0, 4, 7.2), Vector3(0.8, 6, 0.8))
			blocked.append([at.x, at.z, 24.0])
		"temple":
			_box(base, Vector3(0, 0.6, 0), Vector3(12, 1.25, 15))
			_box(base, Vector3(0, 5, -2.5), Vector3(6.6, 9, 6.6))
			_box(base, Vector3(0, 0.38, 8.4), Vector3(4, 0.35, 3.4), 0.42)
			for i in 4:
				_box(base, Vector3(-3.6 if i < 2 else 3.6, 3, 5.6 if i % 2 else 2.0), Vector3(0.7, 4, 0.7))
			blocked.append([at.x, at.z, 13.0])
		"gate":
			for side in [-1, 1]:
				_box(base, Vector3(side * 4.6, 4, 0), Vector3(3.6, 8, 4.4))
			_box(base, Vector3(0, 7.8, 0), Vector3(6.4, 1.8, 2.6))
		"wall":
			_box(base, Vector3(0, 2.2, 0), Vector3(8, 4.6, 1.3))
		"house_a": _box(base, Vector3(0, 2.2, 0), Vector3(7.2, 4.6, 6.2))
		"house_b": _box(base, Vector3(0, 3.4, 0), Vector3(6.7, 7, 6.2))
		"house_c": _box(base, Vector3(0, 2.0, 0), Vector3(6.2, 4.2, 5.7))
		"house_d": _box(base, Vector3(0, 3.4, 0), Vector3(7.7, 7, 6.2))
		"hut": _cylinder(at, 2.5 * grow, 3.0)
		"stall": _box(base, Vector3(0, 0.6, 0.5), Vector3(2.8, 1.3, 1.1))
		"lamp_post": _cylinder(at, 0.35, 2.4)
		"fire_altar": _box(base, Vector3(0, 0.3, 0), Vector3(1.7, 0.6, 1.7))
		"cave":
			for part: Array in [[-3.9, 1.0, 2.6], [3.9, 1.0, 2.6], [0.0, -4.2, 3.2], [-3.4, -2.4, 3.0], [3.4, -2.4, 3.0]]:
				_cylinder(base * Vector3(part[0], 0, part[1]), part[2] * 0.9, 5.0)
			blocked.append([at.x, at.z, 8.5])
		"boat": _box(base, Vector3(0, 0.4, 0), Vector3(1.5, 0.8, 5.6))
	if name.begins_with("house"):
		blocked.append([at.x, at.z, 6.0])
	elif name in ["hut", "stall", "fire_altar", "boat"]:
		blocked.append([at.x, at.z, 3.6 * grow])
	return node

func _mesh(name: String) -> Mesh:
	if meshes.has(name):
		return meshes[name]
	var scene: Node = load(PROP % name).instantiate()
	var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh.duplicate()
	var path := MESHES + name + ".res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	meshes[name] = mesh
	scene.free()
	return mesh

## Places many copies of one mesh, grouped in squares so far ones can be skipped.
func _many(name: String, places: Array, cell: float, group := "", seen_until := 0.0, shadows := true) -> void:
	var cells := {}
	for place: Transform3D in places:
		var key := Vector2i(floori(place.origin.x / cell), floori(place.origin.z / cell))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(place)
	var holder := _group(name.to_pascal_case() + "Group", world)
	for key: Vector2i in cells:
		var list: Array = cells[key]
		var center := Vector3((key.x + 0.5) * cell, 0, (key.y + 0.5) * cell)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _mesh(name)
		multi.instance_count = list.size()
		for i in list.size():
			var place: Transform3D = list[i]
			place.origin -= center
			multi.set_instance_transform(i, place)
		var node := MultiMeshInstance3D.new()
		node.name = "Cell"
		node.multimesh = multi
		node.position = center
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if seen_until > 0.0:
			node.visibility_range_end = seen_until + cell * 0.7
		if group:
			node.add_to_group(group, true)
		_add(holder, node)

func _is_clear(x: float, z: float, margin: float) -> bool:
	var at := Vector2(x, z)
	for sea: Array in seas: # Nothing grows in the sea.
		if sea[0].grow(9.0).has_point(at):
			return false
	for item: Array in blocked:
		if at.distance_to(Vector2(item[0], item[1])) < item[2] + margin:
			return false
	for path: Array in paths:
		if _along(path[0], at) < path[1] * 0.5 + margin:
			return false
	for river: Array in rivers:
		if _along(river[0], at) < river[1] * 0.62 + margin * 0.5:
			return false
	for sand: Array in sands:
		if at.distance_to(Vector2(sand[0], sand[1])) < sand[2] * 0.85 + margin * 0.5:
			return false
	return true

func _scatter(count: int, area: Rect2, margin: float, gap: float, low: float, high: float, avoid: Array = [], sink := 0.05) -> Array:
	var result: Array = []
	var points: Array[Vector2] = []
	var tries := 0
	while result.size() < count and tries < count * 14:
		tries += 1
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		if not _is_clear(x, z, margin):
			continue
		var at := Vector2(x, z)
		var ok := true
		if gap > 0.0:
			for other: Vector2 in points + avoid:
				if other.distance_to(at) < gap:
					ok = false
					break
		if not ok:
			continue
		points.append(at)
		var grow := rng.randf_range(low, high)
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(grow, grow * rng.randf_range(0.9, 1.12), grow))
		result.append(Transform3D(turn, _ground(x, z) - Vector3.UP * sink * grow))
	avoid.append_array(points)
	return result

func _trees(kinds: Dictionary, area: Rect2, gap: float, margin := 3.0) -> void:
	var taken: Array = []
	for kind: String in kinds:
		var places := _scatter(kinds[kind], area, margin, gap, 0.8, 1.3, taken, 0.25)
		_many(kind, places, 44.0)
		for place: Transform3D in places:
			if maxf(absf(place.origin.x), absf(place.origin.z)) < edge_start + 14.0:
				_cylinder(place.origin, 0.42 * place.basis.get_scale().x, 4.0)

func _rocks(kinds: Dictionary, area: Rect2) -> void:
	for kind: String in kinds:
		var places := _scatter(kinds[kind], area, 1.5, 3.0, 0.7, 1.4, [], 0.35)
		_many(kind, places, 60.0)
		var shape := _mesh(kind).create_convex_shape(true, true)
		for place: Transform3D in places:
			var node := CollisionShape3D.new()
			var grow := place.basis.get_scale().x
			var scaled := ConvexPolygonShape3D.new()
			var points := PackedVector3Array()
			for point in (shape as ConvexPolygonShape3D).points:
				points.append(point * grow)
			scaled.points = points
			node.shape = scaled
			node.transform = Transform3D(place.basis.orthonormalized(), place.origin)
			_add(solid, node)

func _rock(name: String, at: Vector3, turn: float, grow: float) -> void:
	_prop(name, at, turn, grow)
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for point in (_mesh(name).create_convex_shape(true, true) as ConvexPolygonShape3D).points:
		points.append(point * grow)
	shape.points = points
	_collide(shape, at, turn)
	blocked.append([at.x, at.z, 3.0 * grow])

## The scanned undergrowth. Near plants are real models; ferns fill the gaps.
func _jungle(area: Rect2, amount: float) -> void:
	var kinds := {
		"bush": [230, 1.0, 1.5, 0.7, 1.4, 70.0], "shrub_tall": [150, 1.4, 2.0, 0.8, 1.5, 80.0], "sapling": [90, 1.6, 3.0, 0.8, 1.5, 80.0],
		"calathea": [260, 0.6, 0.8, 0.7, 1.4, 42.0], "anthurium": [150, 0.7, 1.0, 0.7, 1.3, 46.0], "fern_big": [420, 0.6, 0.8, 0.8, 1.7, 60.0],
		"roots": [34, 2.0, 7.0, 0.6, 1.1, 70.0], "stump": [30, 1.6, 6.0, 0.7, 1.3, 70.0],
	}
	for kind: String in kinds:
		var k: Array = kinds[kind]
		_many(kind, _scatter(ceili(k[0] * amount), area, k[1], k[2], k[3], k[4], [], 0.06), 32.0, "plants", k[5], k[5] > 60.0)
	_many("fern", _scatter(int(1500 * amount), area, 0.3, 0.0, 0.6, 1.4), 26.0, "grass", 46.0, false)

## A thick green wall beside the paths, where the player looks most.
func _path_sides() -> void:
	var kinds := {"bush": [230, 0.9, 1.6], "shrub_tall": [190, 1.0, 1.8], "sapling": [110, 0.9, 1.7], "calathea": [420, 0.8, 1.6], "anthurium": [260, 0.8, 1.5], "fern_big": [640, 0.8, 1.7]}
	for kind: String in kinds:
		var k: Array = kinds[kind]
		var places: Array = []
		var tries := 0
		while places.size() < k[0] and tries < k[0] * 12:
			tries += 1
			var line: PackedVector2Array = paths[rng.randi() % paths.size()][0]
			var from := rng.randi() % (line.size() - 1)
			var at := line[from].lerp(line[from + 1], rng.randf_range(-0.1, 1.1))
			var side := (line[from + 1] - line[from]).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
			at += side * (2.4 + 11.0 * pow(rng.randf(), 1.5)) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			if not _is_clear(at.x, at.y, 0.35):
				continue
			var grow := rng.randf_range(k[1], k[2])
			places.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * grow), _ground(at.x, at.y) - Vector3.UP * 0.05 * grow))
		_many(kind, places, 24.0, "plants", 46.0, kind in ["bush", "shrub_tall", "sapling"])

func _grass(count: int, area: Rect2) -> void:
	_many("grass_tuft", _scatter(count, area, 0.1, 0.0, 0.7, 1.45), 14.0, "grass", 38.0, false)

# ------------------------------------------------------------------ light

func _light(sun_turn: Vector3, sun_color: Color, sun_energy: float, sky: Dictionary, fog: Color, fog_density: float, ambient := 0.9) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = sun_turn
	sun.light_color = sun_color
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 48.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_blur = 1.2
	sun.shadow_normal_bias = 1.4
	_add(root, sun)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sky.gdshader")
	for key: String in sky:
		material.set_shader_parameter(key, sky[key])
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = material
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = ambient
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.12
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.06
	environment.glow_hdr_threshold = 1.05
	environment.fog_enabled = true
	environment.fog_light_color = fog
	environment.fog_density = fog_density
	environment.fog_sun_scatter = 0.22
	environment.fog_aerial_perspective = 0.35
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.08
	environment.adjustment_contrast = 1.04
	var node := WorldEnvironment.new()
	node.name = "WorldEnvironment"
	node.environment = environment
	_add(root, node)
	return sun

func _sunbeams(places: Array, tilt: float, turn: float) -> void:
	var holder := _group("Sunbeams", world)
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 17)
	quad.material = load(MAT % "sunbeam")
	for at: Vector2 in places:
		for i in 2:
			var node := MeshInstance3D.new()
			node.name = "Beam"
			node.mesh = quad
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position = _ground(at.x, at.y) + Vector3(i * 1.7, 6.6, i * 1.1)
			node.rotation = Vector3(0, turn + i * 0.7, tilt)
			_add(holder, node)

func _motes(at: Vector3, extent: Vector3, amount: int, color: Color, fall := 0.12) -> void:
	var node := CPUParticles3D.new()
	node.name = "Motes"
	node.amount = amount
	node.lifetime = 9.0
	node.preprocess = 9.0
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = extent
	node.gravity = Vector3(0, -0.01, 0)
	node.direction = Vector3(1, -0.4, 0.4)
	node.spread = 60.0
	node.initial_velocity_min = fall * 0.5
	node.initial_velocity_max = fall * 2.0
	node.scale_amount_min = 0.5
	node.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.075)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/textures/soft_dot.png")
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = material
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	_add(world, node)

func _fire(at: Vector3, grow := 1.0, light := true) -> void:
	var node := MeshInstance3D.new()
	node.name = "Fire"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5 * grow
	quad.material = load(MAT % "glow_fire")
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(world, node)
	if light:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1, 0.6, 0.28)
		lamp.light_energy = 1.6
		lamp.omni_range = 7.0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 30.0
		_add(node, lamp)

# ------------------------------------------------------------------ gameplay

func _marker(name: String, x: float, z: float, turn := 0.0, teleport := false) -> void:
	var node := Marker3D.new()
	node.name = name
	node.position = _ground(x, z) + Vector3.UP * 0.15
	node.rotation.y = turn
	if teleport:
		node.add_to_group("teleport", true)
	_add(root, node)

func _place(id: String, x: float, z: float, radius: float) -> void:
	var node := LocationTrigger.new()
	node.name = id.to_pascal_case()
	node.location_id = StringName(id)
	node.radius = radius
	node.position = _ground(x, z)
	_add(root.get_node("Places"), node)

var chapter_number := 1

func _person(parent: Node, id: String, shown: String, model: String, at: Vector3, face: float, lines: Array = [], options := {}) -> Npc:
	var node: Npc = load("res://scenes/characters/npc.tscn").instantiate()
	node.name = id.to_pascal_case()
	node.npc_id = StringName(id)
	node.display_name = shown
	node.character = load("res://assets/characters/%s.glb" % model)
	# Each line also gets the name of its voice recording.
	for i in lines.size():
		node.lines.append("%s|ch%d_%s_%d" % [lines[i], chapter_number, id, i + 1])
	node.talkable = not lines.is_empty()
	node.position = at
	node.rotation.y = face
	node.idle_clip = StringName(options.get("clip", "Idle"))
	node.has_bow = options.get("bow", false)
	if options.has("hand"):
		node.right_hand = load(PROP % options["hand"])
		node.hold_upright = options["hand"] == "spear"
	_add(parent, node)
	return node

func _content(name: String, from: String, until := "", objective := 0, last := -1) -> MissionContent:
	var node := MissionContent.new()
	node.name = name
	node.from_mission = from
	node.until_mission = until
	node.from_objective = objective
	node.until_objective = last
	_add(root, node)
	return node

func _scene(parent: Node, path: String, at: Vector3, turn := 0.0) -> Node3D:
	var node: Node3D = load(path).instantiate()
	node.position = at
	node.rotation.y = turn
	_add(parent, node)
	return node

func _finish_level(chapter: int, ambience: String, sun: DirectionalLight3D, path: String) -> void:
	var parts := [["res://scenes/player/player.tscn", "Player"], ["res://scenes/ui/hud.tscn", "Hud"], ["res://scenes/ui/dialogue_box.tscn", "DialogueBox"],
		["res://scenes/ui/chapter_end.tscn", "ChapterEnd"], ["res://scenes/ui/pause_menu.tscn", "PauseMenu"]]
	for part: Array in parts:
		var node: Node = load(part[0]).instantiate()
		node.name = part[1]
		_add(root, node)
	root.get_node("Player").position = root.get_node("Spawn").position
	var film := CinematicPlayer.new()
	film.name = "CinematicPlayer"
	_add(root, film)
	root.set_script(load("res://scripts/world/level.gd"))
	root.set("chapter", chapter)
	root.set("ambience", ambience)
	root.set("sun", sun)
	_save(path)

func _save(path: String) -> void:
	var packed := PackedScene.new()
	packed.pack(root)
	var error := ResourceSaver.save(packed, path)
	print("%s: %s, %d nodes" % [path.get_file(), error_string(error), root.find_children("*", "", true, true).size()])
	root.free()

## An animal that can stand, speak or fly in a film.
func _animal(parent: Node, id: String, shown: String, model: String, at: Vector3, face: float, grow: float, lines: Array = [], clip := "Idle") -> Npc:
	var node: Npc = load("res://scenes/characters/animal_npc.tscn").instantiate()
	node.name = id.to_pascal_case()
	node.npc_id = StringName(id)
	node.display_name = shown
	node.character = load("res://assets/characters/%s.glb" % model)
	for i in lines.size():
		node.lines.append("%s|ch%d_%s_%d" % [lines[i], chapter_number, id, i + 1])
	node.talkable = not lines.is_empty()
	node.position = at
	node.rotation.y = face
	node.idle_clip = StringName(clip)
	node.size = grow
	_add(parent, node)
	return node

## Something to pick up or look at, for a "collect" goal.
func _item(parent: Node, prop: String, id: String, prompt: String, at: Vector3, grow := 1.0, turn := 0.0) -> Collectible:
	var node := Collectible.new()
	node.name = prop.to_pascal_case()
	node.item_id = StringName(id)
	node.prompt = prompt
	node.position = at
	node.rotation.y = turn
	_add(parent, node)
	var model: Node3D = load(PROP % prop).instantiate()
	model.name = "Model"
	model.scale = Vector3.ONE * grow
	_add(node, model)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 1.0
	shape.position.y = 0.6
	_add(node, shape)
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 1.7)
	quad.material = load(MAT % "glow_gold")
	glow.mesh = quad
	glow.position.y = 0.45
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(node, glow)
	return node

# ------------------------------------------------------------------ Chapter 1

func _ayodhya() -> DirectionalLight3D:
	rng.seed = 11
	noise.seed = 4
	hills = 0.7
	edge_start = 98.0
	_reset("Ayodhya", 250.0)
	var avenue := PackedVector2Array([Vector2(0, 112), Vector2(0, -36)])
	var cross := PackedVector2Array([Vector2(-72, 20), Vector2(64, 20)])
	paths.append([avenue, 10.0])
	paths.append([cross, 7.0])
	paths.append([PackedVector2Array([Vector2(-6, -10), Vector2(-40, -10)]), 6.0])
	sands.append([64.0, 20.0, 21.0])
	sands.append([0.0, -36.0, 20.0])
	sands.append([0.0, 66.0, 11.0])
	flats.append([0.0, 0.0, 78.0, 0.0])
	flats.append([64.0, 20.0, 26.0, 0.0])
	rivers.append([PackedVector2Array([Vector2(-92, 125), Vector2(-88, 50), Vector2(-94, -20), Vector2(-90, -125)]), 26.0, 3.4])
	_group("Places")
	var people := _group("People")
	_prop("palace", Vector3(0, 0, -60), 0, 1, true)
	_prop("temple", Vector3(-52, 0, -10), PI / 2, 1, true)
	# The royal pavilion, where the story scene takes place.
	var stone := BoxMesh.new()
	stone.size = Vector3(11, 0.9, 11)
	stone.material = load(MAT % "floor")
	var dais := MeshInstance3D.new()
	dais.name = "Dais"
	dais.mesh = stone
	dais.position = Vector3(0, 0.45, -40)
	_add(world, dais)
	var here := Transform3D(Basis(), Vector3(0, 0, -40))
	_box(here, Vector3(0, 0.67, 0), Vector3(11, 1.34, 11))
	_box(here, Vector3(0, 0.50, 6.6), Vector3(6, 0.3, 4.2), 0.34)
	for i in 3:
		var step := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(6, 0.3, 0.9)
		mesh.material = load(MAT % "sandstone")
		step.name = "Step"
		step.mesh = mesh
		step.position = Vector3(0, 0.75 - i * 0.3, -34.1 + i * 0.8)
		_add(world, step)
	_prop("pavilion", Vector3(0, 0.9, -40), 0, 2.3, true)
	# Streets.
	var houses := ["house_a", "house_b", "house_c", "house_d"]
	var index := 0
	for z: float in [76, 64, 52, 40, 4, -8, -20]:
		for side: float in [-1.0, 1.0]:
			if side < 0 and z < 0 and z > -12:
				continue
			_prop(houses[index % 4], Vector3(side * 17.5, 0, z), PI / 2 if side < 0 else -PI / 2, 1.0, index % 3 == 0)
			index += 1
	for z: float in [70, 58, 46, 34]:
		_prop(houses[(index + 1) % 4], Vector3(-36, 0, z), PI / 2)
		_prop(houses[index % 4], Vector3(35, 0, z + 2), -PI / 2)
		index += 1
	for spot: Vector2 in [Vector2(36, -6), Vector2(48, -18), Vector2(34, -26), Vector2(56, -34)]:
		_prop(houses[index % 4], Vector3(spot.x, 0, spot.y), -PI / 2)
		index += 1
	for item: Array in [[-9, 50, 1], [9, 38, -1], [-9, 60, 1], [9, 56, -1]]:
		_prop("stall", Vector3(item[0], 0, item[1]), item[2] * PI / 2)
	for z: float in [80, 68, 56, 44, 32, 8, -4, -16, -27]:
		for side: float in [-1.0, 1.0]:
			_prop("lamp_post", Vector3(side * 6.2, 0, z))
			if int(z) % 24 == 8:
				_fire(Vector3(side * 6.2, 2.55, z), 0.55, false)
	for z: float in [74, 26, -26]:
		for side: float in [-1.0, 1.0]:
			_prop("banner", Vector3(side * 7.4, 0, z), rng.randf_range(-0.5, 0.5))
	# City wall and gate.
	_prop("gate", Vector3(0, 0, 90), 0, 1, true)
	for i in 9:
		for side: float in [-1.0, 1.0]:
			_prop("wall", Vector3(side * (10.4 + i * 8.0), 0, 90))
	for i in 19:
		_prop("wall", Vector3(86, 0, 86 - i * 8.0), PI / 2)
	for i in 19:
		_prop("wall", Vector3(82 - i * 8.0, 0, -66 if absf(82 - i * 8.0) > 18 else -76), 0)
	# River steps.
	for i in 5:
		var ghat := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.3, 0.5, 34)
		mesh.material = load(MAT % "sandstone")
		ghat.name = "Ghat"
		ghat.mesh = mesh
		ghat.position = Vector3(-74.5 - i * 1.25, -0.12 - i * 0.36, 20)
		_add(world, ghat)
		_box(Transform3D(Basis(), ghat.position), Vector3.ZERO, mesh.size)
	blocked.append([-74.0, 20.0, 15.0])
	_prop("pavilion", Vector3(-66, 0, 40), 0, 1.3, true)
	_prop("pavilion", Vector3(-66, 0, 0), 0, 1.3)
	_prop("boat", Vector3(-84, -1.0, 34), 0.3)
	_terrain("ayodhya")
	_water(-1.35, Rect2(-122, -125, 52, 250))
	_mountains(52.0, Color(0.19, 0.25, 0.13), 3)
	var inside := Rect2(-76, -62, 160, 150)
	_trees({"tree_wide": 16, "tree_flower": 22, "tree_broad": 14}, inside, 9.0, 3.2)
	_trees({"tree_broad": 70, "tree_tall": 30}, Rect2(-124, -124, 248, 248), 7.0, 6.0)
	_many("bush_flower", _scatter(70, inside, 1.2, 2.0, 0.6, 1.1), 40.0, "", 90.0)
	_grass(9000, inside)
	var lotus: Array = []
	for i in 26:
		lotus.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), Vector3(rng.randf_range(-93, -83), -1.33, rng.randf_range(-20, 70))))
	_many("lotus", lotus, 50.0, "", 80.0)
	_motes(Vector3(0, 3, 40), Vector3(20, 3, 50), 60, Color(1, 0.75, 0.35, 0.55))
	var sun := _light(Vector3(-32, -128, 0), Color(1.0, 0.86, 0.66), 1.65, {"top": Color(0.20, 0.40, 0.66), "horizon": Color(0.95, 0.80, 0.60), "clouds": 0.48}, Color(0.86, 0.76, 0.62), 0.0022)
	return sun

func _build_chapter_1() -> void:
	var sun := _ayodhya()
	var people := root.get_node("People")
	# Practice targets.
	for item: Array in [[80, 10, 0.0], [82, 15, 0.0], [83, 20, 0.0], [82, 25, 0.0], [80, 30, 0.0], [74, 8, 0.0], [74, 32, 0.0], [77, 13, 1.6], [78, 20, 2.4], [77, 27, 1.6]]:
		var target: ArcheryTarget = load("res://scenes/world/archery_target.tscn").instantiate()
		target.position = _ground(item[0], item[1])
		target.rotation.y = -PI / 2
		target.slide = item[2]
		target.slide_speed = rng.randf_range(0.8, 1.2)
		var holder := root.get_node_or_null("Training") as MissionContent
		if holder == null:
			holder = _content("Training", "ch1_m02", "", 1)
		_add(holder, target)
	_place("palace_court", 0, -31, 5.0)
	_place("training_ground", 58, 20, 7.0)
	_place("city_gate", 0, 96, 7.0)
	_person(people, "flower_seller", "Flower seller", "citizen_woman", Vector3(-6.7, 0, 50), PI / 2, [
		"|Prince! These marigolds are for tomorrow. The whole city is making garlands for you.",
		"Rama|Keep the best one for your daughter. How is her fever?",
		"|She is well again, and she says it is because you asked about her."], {"clip": "Idle_Talking"})
	_person(people, "merchant", "Merchant", "citizen_man", Vector3(6.7, 0, 38), -PI / 2, [
		"|In Ayodhya I leave my shop open at night, prince. No one steals here.",
		"|My father said: a king is known by how well his people sleep."], {"clip": "Idle_Talking"})
	_person(people, "temple_sage", "Temple sage", "sage", Vector3(-41.5, 0, -6), PI / 2, [
		"|You come with your head bowed, though tomorrow all heads will bow to you.",
		"|Remember this, Rama. A crown is easy to wear on a good day. Dharma is what you do on a bad one."], {"clip": "Namaste"})
	_person(people, "gate_guard", "City guard", "guard", Vector3(4.6, 0, 84), PI, [
		"|All is quiet at the gate, prince. Even the birds seem to be waiting for tomorrow."], {"hand": "spear"})
	_person(people, "gate_guard_2", "City guard", "guard", Vector3(-4.6, 0, 84), PI, [], {"hand": "spear"})
	_person(people, "court_guard_1", "Palace guard", "guard", Vector3(-6.4, 0, -33), 0, [], {"hand": "spear"})
	_person(people, "court_guard_2", "Palace guard", "guard", Vector3(6.4, 0, -33), 0, [], {"hand": "spear"})
	for item: Array in [["citizen_man", -11.5, 57, 0.4], ["citizen_woman", -10.6, 58.4, 3.4], ["citizen_man", 11, 44, 2.6], ["citizen_woman", 10, 45.6, -0.4], ["citizen_woman", -8.5, 12, 1.2], ["citizen_man", -70, 30, -1.5], ["citizen_woman", -70, 11, -1.6], ["citizen_man", 9, 5, -1.2]]:
		_person(people, "citizen", "Citizen", item[0], Vector3(item[1], 0, item[2]), item[3], [], {"clip": "Idle_Talking"})
	# The king and his minister, so that they can be seen while they speak.
	_person(_content("Minister", "ch1_m01"), "sumantra", "Sumantra", "sumantra", Vector3(-1.9, 0, 58.4), 0.45)
	_person(_content("KingAtPalace", "ch1_m01", "ch1_m02", 0, 0), "king_at_palace", "King Dasharatha", "dasharatha", Vector3(0, 1.34, -36.2), 0)
	_person(_content("MinisterMorning", "ch1_m04", "", 0, 1), "sumantra", "Sumantra", "sumantra", Vector3(-1.9, 0, 74.4), 0.45)
	_person(_content("MinisterAtPalace", "ch1_m04", "", 2), "sumantra", "Sumantra", "sumantra", Vector3(1.8, 0, -32.6), 0)
	var brother := _content("LakshmanaTraining", "ch1_m02", "ch1_m03")
	_person(brother, "lakshmana_training", "Lakshmana", "lakshmana", Vector3(52, 0, 29), 1.9, ["|My turn next, brother."], {"bow": true})
	var items := _content("CoronationItems", "ch1_m04")
	for at: Vector2 in [Vector2(-8.4, 53.5), Vector2(-43, 0), Vector2(47, 14)]:
		_scene(items, "res://scenes/world/flower_basket.tscn", Vector3(at.x, 0, at.y))
	for at: Vector2 in [Vector2(-71.5, 14), Vector2(-71.5, 27)]:
		_scene(items, "res://scenes/world/sarayu_pot.tscn", Vector3(at.x, 0, at.y))
	var court := _content("Court", "ch1_m05")
	_person(court, "king", "King Dasharatha", "dasharatha", Vector3(1.4, 1.34, -41), -0.35)
	_person(court, "kaikeyi", "Kaikeyi", "kaikeyi", Vector3(-1.4, 1.34, -41), 0.3, [], {"clip": "Idle_Talking"})
	_person(court, "rama_actor", "Rama", "rama_royal", Vector3(0, 1.34, -37), PI, [], {"clip": "Namaste"})
	var farewell := _content("Farewell", "ch1_m06", "", 0, 0)
	_person(farewell, "sita_farewell", "Sita", "sita", Vector3(2.0, 0, -22), 0, [
		"|You asked me to stay in the palace, where it is safe.",
		"|But the forest with you is my palace, and the palace without you is only a forest.",
		"Rama|Then walk beside me, Sita.",
		"Lakshmana|And I will walk behind you both, with my bow. Do not try to stop me, brother."])
	_person(farewell, "lakshmana_farewell", "Lakshmana", "lakshmana", Vector3(3.6, 0, -23.4), 0, [], {"bow": true})
	var party := _content("Party", "ch1_m06", "", 1)
	_scene(party, "res://scenes/characters/sita.tscn", Vector3(2, 0.1, -22))
	_scene(party, "res://scenes/characters/lakshmana.tscn", Vector3(3.6, 0.1, -23.4))
	_marker("Spawn", 0, 62)
	_marker("Spawn_ch1_m02", 0, -30, PI)
	_marker("Spawn_ch1_m03", 54, 20, PI / 2)
	_marker("Spawn_ch1_m04", 0, 78)
	_marker("Spawn_ch1_m05", 0, -30)
	_marker("Spawn_ch1_m06", 0, -28, PI, true)
	_finish_level(1, "ambience_city", sun, "res://scenes/levels/chapter_1_ayodhya.tscn")

# ------------------------------------------------------------------ Chapter 2

func _build_chapter_2() -> void:
	chapter_number = 2
	rng.seed = 23
	noise.seed = 9
	hills = 3.4
	edge_start = 108.0
	_reset("Forest", 280.0)
	flats.append([0.0, 92.0, 16.0, 0.4])
	flats.append([0.0, 46.0, 12.0, 0.2])
	flats.append([-4.0, 11.0, 21.0, 0.0])
	flats.append([48.0, -36.0, 25.0, 1.0])
	flats.append([-48.0, -58.0, 24.0, 0.5])
	flats.append([6.0, -94.0, 19.0, 1.5])
	paths.append([PackedVector2Array([Vector2(0, 104), Vector2(3, 78)]), 4.0])
	paths.append([PackedVector2Array([Vector2(0, 52), Vector2(3, 34), Vector2(-3, 18)]), 4.0])
	paths.append([PackedVector2Array([Vector2(2, 6), Vector2(16, -8), Vector2(28, -24), Vector2(42, -32)]), 4.0])
	paths.append([PackedVector2Array([Vector2(36, -42), Vector2(10, -48), Vector2(-14, -46), Vector2(-34, -54)]), 4.0])
	paths.append([PackedVector2Array([Vector2(-34, -64), Vector2(-16, -80), Vector2(-2, -88)]), 4.0])
	rivers.append([PackedVector2Array([Vector2(-150, 74), Vector2(-60, 60), Vector2(0, 65), Vector2(50, 58), Vector2(150, 72)]), 19.0, 3.6])
	sands.append([-4.0, 11.0, 7.0])
	sands.append([48.0, -36.0, 11.0])
	sands.append([-48.0, -58.0, 13.0])
	sands.append([6.0, -94.0, 8.0])
	_group("Places")
	_group("People")
	# The ashram of the sages.
	for item: Array in [[60, -46, -0.9], [38, -50, 0.5], [62, -28, -1.9]]:
		_prop("hut", _ground(item[0], item[1]), item[2], 1.0, true)
	_prop("fire_altar", _ground(48, -36))
	_fire(_ground(48, -36) + Vector3.UP * 1.0, 1.0)
	_prop("water_pot", _ground(57.4, -42.5))
	_prop("firewood", _ground(41, -46), 0.6)
	# Dark rocks around Viradha.
	for i in 11:
		var angle := TAU * i / 11.0 + 0.2
		var at := Vector2(-48, -58) + Vector2(cos(angle), sin(angle)) * 26.0
		if _along(paths[3][0], at) > 7.0 and _along(paths[4][0], at) > 7.0:
			_rock("cliff" if i % 2 else "rock_b", _ground(at.x, at.y) - Vector3.UP * 0.8, angle * 3.0, rng.randf_range(0.8, 1.15) if i % 2 else 1.6)
	# Agastya's ashram.
	_prop("hut", _ground(8, -112), 0.0, 1.1, true)
	_prop("fire_altar", _ground(6, -96))
	_fire(_ground(6, -96) + Vector3.UP * 1.0, 1.0)
	_prop("boat", Vector3(4.5, -1.0, 72.5), 1.25)
	blocked.append([0.0, 92.0, 6.0])
	blocked.append([48.0, -36.0, 14.0])
	# Keep the ground open around everything the player must reach.
	for at: Vector2 in [Vector2(-22, 20), Vector2(10, 24), Vector2(16, 4), Vector2(-20, -6), Vector2(-28, 10), Vector2(4, -14), Vector2(22, 18), Vector2(-10, 47.5), Vector2(-14, -100), Vector2(24, -86), Vector2(-9, -112), Vector2(27, -104), Vector2(-15, 5)]:
		blocked.append([at.x, at.y, 2.2])
	# Free view for the camera in the story scenes.
	for at: Vector2 in [Vector2(-6, 17), Vector2(-3.4, 16), Vector2(-9.2, 16), Vector2(2, 19), Vector2(6, 23), Vector2(1, 91)]:
		blocked.append([at.x, at.y, 2.6])
	# Open lines from Agastya's fire to the four lamps, so that arrows can reach them.
	for lamp: Vector2 in [Vector2(-14, -100), Vector2(24, -86), Vector2(-9, -112), Vector2(27, -104)]:
		for i in 9:
			var at := Vector2(6, -96).lerp(lamp, i / 8.0)
			blocked.append([at.x, at.y, 1.4])
	_terrain("forest")
	_water(-0.95, Rect2(-140, 40, 280, 52))
	_mountains(60.0, Color(0.13, 0.20, 0.09), 8)
	var everywhere := Rect2(-128, -128, 256, 256)
	_trees({"tree_tall": 190, "tree_broad": 210, "tree_wide": 90, "tree_flower": 26}, everywhere, 4.6, 1.8)
	_rocks({"rock_a": 46, "rock_b": 18}, Rect2(-112, -112, 224, 224))
	_many("rock_c", _scatter(130, everywhere, 0.2, 0.0, 0.6, 1.6, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 1.2)
	_path_sides()
	_many("grass_tuft", _scatter(12000, Rect2(-100, -114, 200, 222), 0.1, 0.0, 0.35, 0.85), 14.0, "grass", 34.0, false)
	_sunbeams([Vector2(-10, 30), Vector2(12, 26), Vector2(20, -10), Vector2(6, -30), Vector2(-20, -52), Vector2(-12, 2), Vector2(34, -48), Vector2(-8, -74), Vector2(10, 98), Vector2(-14, -96)], 0.5, -0.6)
	_motes(Vector3(-4, 3, 14), Vector3(26, 4, 26), 70, Color(1, 0.95, 0.6, 0.6))
	_motes(Vector3(46, 4, -36), Vector3(24, 4, 24), 60, Color(1, 0.9, 0.55, 0.6))
	var sun := _light(Vector3(-40, -38, 0), Color(1.0, 0.89, 0.70), 1.75, {"top": Color(0.24, 0.46, 0.64), "horizon": Color(0.86, 0.86, 0.68), "clouds": 0.42}, Color(0.66, 0.74, 0.58), 0.0055, 1.0)
	_place("clearing", -4, 13, 7.0)
	_place("ashram", 41, -33, 8.0)
	_place("viradha_rocks", -36, -57, 6.0)
	_place("agastya_ashram", 2, -88, 8.0)
	var party := _content("Party", "ch2_m01", "end")
	_scene(party, "res://scenes/characters/sita.tscn", _ground(-1.5, 97) + Vector3.UP * 0.2)
	_scene(party, "res://scenes/characters/lakshmana.tscn", _ground(1.8, 97) + Vector3.UP * 0.2)
	var bank := _content("RiverBank", "ch2_m01", "", 0, 0)
	_person(bank, "guha", "Guha", "guard", _ground(4.2, 77.5), 0, [
		"|Rama! My friend! This land is yours. Stay here, and my people will be your people.",
		"Rama|Your love is enough, Guha. But I promised to live as the sages live. Help us cross the river.",
		"|Then sit in my boat. I will row you myself, and I will guard this shore until you return."], {"clip": "Idle_Talking"})
	var ferry := TeleportOnProgress.new()
	ferry.name = "FarBank"
	ferry.target_id = &"guha"
	ferry.title = "Across the Ganga"
	ferry.position = _ground(0, 48) + Vector3.UP * 0.2
	_add(root, ferry)
	var supplies := _content("HutSupplies", "ch2_m02")
	for at: Vector2 in [Vector2(-22, 20), Vector2(10, 24), Vector2(16, 4), Vector2(-20, -6)]:
		_scene(supplies, "res://scenes/world/firewood.tscn", _ground(at.x, at.y), rng.randf() * TAU)
	for at: Vector2 in [Vector2(-28, 10), Vector2(4, -14), Vector2(22, 18)]:
		_scene(supplies, "res://scenes/world/leaves.tscn", _ground(at.x, at.y), rng.randf() * TAU)
	_scene(supplies, "res://scenes/world/water_pot.tscn", _ground(-10, 47.5))
	var home := _content("Home", "ch2_m02", "end", 3)
	var hut: Node3D = load(PROP % "hut").instantiate()
	hut.name = "Hut"
	hut.position = _ground(-15, 5)
	hut.rotation.y = 0.75
	_add(home, hut)
	var hut_body := StaticBody3D.new()
	hut_body.name = "HutBody"
	hut_body.position = hut.position + Vector3.UP * 1.5
	_add(home, hut_body)
	var hut_shape := CollisionShape3D.new()
	hut_shape.shape = CylinderShape3D.new()
	hut_shape.shape.radius = 2.5
	hut_shape.shape.height = 3.0
	_add(hut_body, hut_shape)
	var meeting := _content("Meeting", "ch2_m03")
	_person(meeting, "bharata", "Bharata", "bharata", _ground(-6.9, 13), PI / 2, [], {"clip": "Namaste"})
	_person(meeting, "rama_actor", "Rama", "rama", _ground(-5.2, 13), -PI / 2, [], {"bow": true})
	_person(meeting, "sita_actor", "Sita", "sita", _ground(-3.4, 11.6), -PI / 2)
	_person(meeting, "lakshmana_actor", "Lakshmana", "lakshmana", _ground(-4.6, 10.6), -1.2, [], {"bow": true})
	var sages := _content("Sages", "ch2_m04", "ch2_m05")
	_person(sages, "ashram_sage", "Sage", "sage", _ground(50.6, -39), -0.7, ["|The fire is safe with you here."], {"clip": "Namaste"})
	_person(sages, "ashram_sage_2", "Sage", "sage", _ground(52, -36.5), -1.2, [], {"clip": "Idle_Talking"})
	var forest: EnemyData = load("res://resources/enemies/forest_demon.tres")
	var archer: EnemyData = load("res://resources/enemies/demon_archer.tres")
	var heavy: EnemyData = load("res://resources/enemies/heavy_demon.tres")
	var attack := _content("AshramAttack", "ch2_m04", "", 1)
	_spawner(attack, Vector3(48, 1, -36), 15.0, [[forest, forest, forest], [forest, archer, forest, forest], [forest, heavy, forest, archer, forest]])
	var giant := _content("ViradhaFight", "ch2_m05", "", 1)
	_spawner(giant, Vector3(-52, 0.5, -60), 6.0, [[load("res://resources/enemies/viradha.tres")]])
	var hermitage := _content("Agastya", "ch2_m06", "end")
	_person(hermitage, "agastya", "Agastya", "sage", _ground(4, -92), 0.3, [
		"|I have waited for you, son of Dasharatha. You fought for others, and asked for nothing.",
		"|Take this. The Agni arrow carries fire itself. Use it only when dharma needs it.",
		"|Four lamps stand around my ashram. Light them from here with your bow, and show me that the fire obeys you."])
	for item: Vector2 in [Vector2(-14, -100), Vector2(24, -86), Vector2(-9, -112), Vector2(27, -104)]:
		_scene(hermitage, "res://scenes/world/sacred_lamp.tscn", _ground(item.x, item.y) - Vector3.UP * 0.05)
	_marker("Spawn", 0, 96)
	_marker("Spawn_ch2_m02", 0, 20)
	_marker("Spawn_ch2_m03", -4, 18)
	_marker("Spawn_ch2_m04", 3, 6, -0.8)
	_marker("Spawn_ch2_m05", 38, -40, PI / 2)
	_marker("Spawn_ch2_m06", -34, -62, -0.9)
	_finish_level(2, "ambience_forest", sun, "res://scenes/levels/chapter_2_forest.tscn")

# ------------------------------------------------------------------ Chapter 3

func _build_chapter_3() -> void:
	chapter_number = 3
	rng.seed = 41
	noise.seed = 17
	hills = 3.2
	edge_start = 118.0
	_reset("Panchavati", 300.0)
	var chase: Array[Vector2] = [Vector2(-7, 22), Vector2(-26, 2), Vector2(-14, -24), Vector2(12, -22), Vector2(34, -38), Vector2(46, -56), Vector2(60, -40), Vector2(62, -52), Vector2(50, -46)]
	flats.append([0.0, 38.0, 22.0, 0.0])       # the hut
	flats.append([-58.0, 34.0, 25.0, 0.4])     # Khara's battlefield
	flats.append([54.0, -47.0, 18.0, 0.8])     # where the deer is stopped
	flats.append([-46.0, -46.0, 17.0, 0.3])    # where Jatayu fell
	flats.append([2.0, -80.0, 20.0, 0.6])      # Kabandha
	flats.append([42.0, -98.0, 14.0, 0.5])     # Shabari
	paths.append([PackedVector2Array([Vector2(8, 108), Vector2(4, 82), Vector2(0, 58)]), 4.0])
	paths.append([PackedVector2Array([Vector2(12, 74), Vector2(28, 66), Vector2(42, 58)]), 3.2])
	paths.append([PackedVector2Array([Vector2(-14, 40), Vector2(-28, 38), Vector2(-42, 35)]), 4.0])
	paths.append([PackedVector2Array([Vector2(-4, 24), Vector2(-26, 2), Vector2(-14, -24), Vector2(12, -22), Vector2(34, -38), Vector2(46, -46)]), 4.0])
	paths.append([PackedVector2Array([Vector2(-26, 2), Vector2(-34, -16), Vector2(-42, -34)]), 3.6])
	paths.append([PackedVector2Array([Vector2(-38, -56), Vector2(-24, -72), Vector2(-10, -78)]), 3.8])
	paths.append([PackedVector2Array([Vector2(16, -84), Vector2(28, -92), Vector2(36, -96)]), 3.8])
	paths.append([PackedVector2Array([Vector2(50, -102), Vector2(68, -106), Vector2(84, -102)]), 3.6])
	rivers.append([PackedVector2Array([Vector2(64, 170), Vector2(56, 100), Vector2(60, 40), Vector2(80, 4), Vector2(170, -16)]), 21.0, 3.6]) # Godavari
	rivers.append([PackedVector2Array([Vector2(60, -82), Vector2(74, -80)]), 25.0, 2.8]) # lake Pampa
	sands.append([0.0, 38.0, 9.0])
	sands.append([-58.0, 34.0, 15.0])
	sands.append([54.0, -47.0, 9.0])
	sands.append([-46.0, -46.0, 10.0])
	sands.append([2.0, -80.0, 13.0])
	sands.append([42.0, -98.0, 7.0])
	_group("Places")
	_group("People")
	_prop("hut", _ground(0, 29.5), 0.0, 1.15, true)
	_prop("water_pot", _ground(3.2, 31.5))
	_prop("firewood", _ground(-3.6, 31.0), 0.5)
	_prop("fire_altar", _ground(-6.5, 40.0), 0.3, 0.8)
	_fire(_ground(-6.5, 40.0) + Vector3.UP * 0.85, 0.8)
	_prop("hut", _ground(41, -106.5), 0.15, 1.0, true)
	_prop("water_pot", _ground(44.4, -103.5))
	_prop("flower_basket", _ground(38.4, -102.6))
	# The five great banyan trees that gave Panchavati its name.
	var banyans: Array = []
	for item: Array in [[-17, 27, 0.4], [16, 27, 2.0], [21, 47, 3.1], [-15, 54, 4.4], [2, 63.5, 5.2]]:
		banyans.append(Transform3D(Basis(Vector3.UP, item[2]).scaled(Vector3(1.9, 1.75, 1.9)), _ground(item[0], item[1]) - Vector3.UP * 0.5))
		_cylinder(_ground(item[0], item[1]), 1.1, 5.0)
		blocked.append([item[0], item[1], 3.0])
	_many("tree_wide", banyans, 60.0)
	_rock("rock_b", _ground(17.5, 81.5) - Vector3.UP * 0.6, 0.6, 1.3)
	# Dark rocks around Kabandha and the battlefield.
	for i in 12:
		var angle := TAU * i / 12.0 + 0.15
		for ring: Array in [[Vector2(2, -80), 22.5], [Vector2(-58, 34), 28.0]]:
			var at: Vector2 = ring[0] + Vector2(cos(angle), sin(angle)) * ring[1]
			var free := true
			for path: Array in paths:
				free = free and _along(path[0], at) > 6.5
			if free and (i % 2 == 0 or ring[1] < 25.0):
				_rock("cliff" if i % 3 == 0 else "rock_b", _ground(at.x, at.y) - Vector3.UP * 0.8, angle * 3.0, rng.randf_range(0.7, 1.0) if i % 3 == 0 else 1.5)
	# Keep the ground open around everything the player must reach.
	var open: Array[Vector2] = [Vector2(9, 76), Vector2(40, 74), Vector2(41, 60), Vector2(43, 46), Vector2(47, 32), Vector2(-5, 20), Vector2(-22, 6), Vector2(-32, -10), Vector2(-39, -27), Vector2(-46, -46), Vector2(-60, -44), Vector2(-48, -61), Vector2(-33, -48), Vector2(44, -94)]
	open.append_array(chase)
	for at in open:
		blocked.append([at.x, at.y, 2.4])
	for i in chase.size() - 1: # a free line for the running deer
		for k in 7:
			var at := chase[i].lerp(chase[i + 1], k / 7.0)
			blocked.append([at.x, at.y, 1.5])
	# Free view for the camera in the story scenes.
	for at: Vector2 in [Vector2(6, 45), Vector2(9, 48), Vector2(12, 50), Vector2(-4, 45), Vector2(-3, 44), Vector2(-14, 49), Vector2(-34, -35), Vector2(-38, -38)]:
		blocked.append([at.x, at.y, 2.6])
	_terrain("panchavati")
	_water(-1.0, Rect2(34, -20, 116, 170))
	_water(-0.75, Rect2(44, -100, 46, 40), "water_lake")
	_mountains(64.0, Color(0.15, 0.20, 0.09), 27)
	var everywhere := Rect2(-136, -136, 272, 272)
	_trees({"tree_tall": 170, "tree_broad": 200, "tree_wide": 70, "tree_flower": 80}, everywhere, 4.8, 1.8)
	_rocks({"rock_a": 40, "rock_b": 14}, Rect2(-118, -118, 236, 236))
	_many("rock_c", _scatter(130, everywhere, 0.2, 0.0, 0.6, 1.6, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 1.15)
	_path_sides()
	_many("grass_tuft", _scatter(12000, Rect2(-110, -122, 220, 238), 0.1, 0.0, 0.35, 0.85), 14.0, "grass", 34.0, false)
	# Lotus flowers on the river and the lake.
	var lotus: Array = []
	while lotus.size() < 90:
		var lake := lotus.size() > 45
		var at := Vector2(rng.randf_range(52, 84), rng.randf_range(-94, -68)) if lake else Vector2(rng.randf_range(44, 66), rng.randf_range(22, 96))
		if height(at.x, at.y) < -1.15:
			lotus.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(at.x, -0.74 if lake else -0.99, at.y)))
	_many("lotus", lotus, 40.0, "", 70.0, false)
	_sunbeams([Vector2(-10, 20), Vector2(9, 60), Vector2(-24, -4), Vector2(0, -26), Vector2(26, -32), Vector2(-36, -20), Vector2(-30, -66), Vector2(26, -90), Vector2(8, 92), Vector2(-34, 40)], 0.5, -0.6)
	_motes(Vector3(0, 3, 40), Vector3(26, 4, 26), 70, Color(1, 0.9, 0.55, 0.6))
	_motes(Vector3(52, 3, -86), Vector3(26, 4, 20), 60, Color(1, 0.85, 0.7, 0.6))
	var sun := _light(Vector3(-32, -56, 0), Color(1.0, 0.86, 0.64), 1.85, {"top": Color(0.22, 0.42, 0.66), "horizon": Color(0.96, 0.82, 0.62), "clouds": 0.48}, Color(0.76, 0.72, 0.56), 0.0045, 1.0)
	_place("panchavati_hut", 0, 38, 7.0)
	_place("janasthana", -46, 35, 7.0)
	_place("jatayu_rest", -44, -42, 5.0)
	_place("kabandha_forest", -8, -78, 7.0)
	_place("pampa", 36, -95, 6.0)
	_place("rishyamukha", 80, -103, 6.0)

	# Sita and Lakshmana walk with Rama until the army comes.
	var party := _content("Party", "ch3_m01", "ch3_m02", 0, 0)
	_scene(party, "res://scenes/characters/sita.tscn", _ground(5.5, 103) + Vector3.UP * 0.2)
	_scene(party, "res://scenes/characters/lakshmana.tscn", _ground(9.5, 103) + Vector3.UP * 0.2)
	var brothers := _content("Brothers", "ch3_m05", "end")
	_scene(brothers, "res://scenes/characters/lakshmana.tscn", _ground(-20, 10) + Vector3.UP * 0.2)

	var bird := _content("JatayuMeeting", "ch3_m01", "ch3_m03")
	_animal(bird, "jatayu", "Jatayu", "jatayu", _ground(11, 76.5), -0.45, 1.3, [
		"|Do not raise your bow, child. I am Jatayu, king of the vultures, and an old friend of your father Dasharatha.",
		"Rama|My father's friend is a father to me. I bow to you.",
		"|When you and Lakshmana go into the forest, I will watch over Sita. While I have wings, she is not alone."])
	var flowers := _content("LotusFlowers", "ch3_m01", "", 1, 1)
	for at: Vector2 in [Vector2(40, 74), Vector2(41, 60), Vector2(43, 46), Vector2(47, 32)]:
		_item(flowers, "lotus", "lotus", "Take the lotus", _ground(at.x, at.y), 1.25, rng.randf() * TAU)

	var visit := _content("Visit", "ch3_m02", "", 0, 0)
	_person(visit, "rama_visit", "Rama", "rama", _ground(-1.0, 38.0), 1.0, [], {"bow": true})
	_person(visit, "sita_visit", "Sita", "sita", _ground(0.7, 36.6), 0.8)
	_person(visit, "lakshmana_visit", "Lakshmana", "lakshmana", _ground(-2.4, 36.6), 0.9)
	_person(visit, "shurpanakha_visit", "Shurpanakha", "shurpanakha", _ground(11, 47), -2.2).size = 1.12
	var soldier: EnemyData = load("res://resources/enemies/khara_demon.tres")
	var archer: EnemyData = load("res://resources/enemies/demon_archer.tres")
	var army := _content("KharaArmy", "ch3_m02", "", 2, 2)
	_spawner(army, Vector3(-60, 1, 34), 15.0, [[soldier, soldier, soldier, soldier], [soldier, archer, soldier, soldier, soldier], [soldier, archer, soldier, archer, soldier]])
	var lord := _content("KharaFight", "ch3_m02", "", 3)
	_spawner(lord, Vector3(-64, 1, 32), 7.0, [[load("res://resources/enemies/khara.tres")]])

	var home := _content("DeerMorning", "ch3_m03")
	_person(home, "sita_home", "Sita", "sita", _ground(1.6, 35.2), 0.1)
	_person(home, "lakshmana_home", "Lakshmana", "lakshmana", _ground(-1.8, 35.4), 0.1, [], {"bow": true})
	var deer := GoldenDeer.new()
	deer.name = "GoldenDeer"
	for at in chase:
		deer.path.append(_ground(at.x, at.y))
	deer.position = deer.path[0]
	_add(home, deer)
	var deer_model: Node3D = load("res://scenes/characters/creature_model.tscn").instantiate()
	deer_model.name = "Model"
	deer_model.character = load("res://assets/characters/golden_deer.glb")
	deer_model.scale = Vector3.ONE * 1.15
	_add(deer, deer_model)
	var deer_shape := CollisionShape3D.new()
	deer_shape.shape = SphereShape3D.new()
	deer_shape.shape.radius = 0.85
	deer_shape.position.y = 1.05
	_add(deer, deer_shape)
	var shine := OmniLight3D.new()
	shine.name = "Shine"
	shine.position = Vector3(0, 2.0, 0.9)
	shine.light_color = Color(1.0, 0.78, 0.36)
	shine.light_energy = 0.45
	shine.omni_range = 4.5
	_add(deer, shine)
	var maricha := _person(deer, "maricha", "Maricha", "demon", Vector3.ZERO, 0.6)
	maricha.visible = false

	_film_of_loss()

	var signs := _content("Signs", "ch3_m05", "ch3_m07", 1)
	_item(signs, "garland", "signs", "Look at the flowers", _ground(-5, 20), 1.6, 0.4)
	_item(signs, "garland", "signs", "Look at the flowers", _ground(-22, 6), 1.6, 1.7)
	_item(signs, "fallen_feathers", "signs", "Look at the feathers", _ground(-32, -10), 1.5, 0.8)
	_item(signs, "garland", "signs", "Look at the flowers", _ground(-39, -27), 1.6, 2.7)
	_item(signs, "fallen_feathers", "signs", "Look at the feathers", _ground(-42, -37), 1.7, 2.2)
	var wreck := _content("Wreck", "ch3_m05", "end")
	var broken: Node3D = load(PROP % "chariot_broken").instantiate()
	broken.name = "BrokenChariot"
	broken.transform = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.42), _ground(-53, -51) + Vector3.UP * 0.12)
	_add(wreck, broken)
	var wheel: Node3D = load(PROP % "chariot_wheel").instantiate()
	wheel.name = "FallenWheel"
	wheel.transform = Transform3D(Basis(Vector3.BACK, 1.45), _ground(-49.6, -52.4) + Vector3.UP * 0.12)
	_add(wreck, wheel)
	var wounded := _content("WoundedJatayu", "ch3_m05", "", 0)
	_animal(wounded, "jatayu_wounded", "Jatayu", "jatayu", _ground(-46, -46), 0.5, 1.3, [
		"|Rama... I could not save her. Ravana, the king of Lanka, has taken her to the south.",
		"Rama|You gave your life for her. No father could do more.",
		"|Do not lose hope, my child. You will find her... and you will win."], "Fallen").walks = false
	var wood := _content("PyreWood", "ch3_m05", "", 3, 3)
	for at: Vector2 in [Vector2(-60, -44), Vector2(-48, -61), Vector2(-33, -48)]:
		_item(wood, "firewood", "pyre_wood", "Pick up wood", _ground(at.x, at.y), 1.0, rng.randf() * TAU)
	var pyre := _content("Pyre", "ch3_m06", "end")
	var logs: Node3D = load(PROP % "pyre").instantiate()
	logs.name = "Logs"
	logs.position = _ground(-46, -46)
	_add(pyre, logs)
	for at: Vector3 in [Vector3(0, 1.3, 0), Vector3(-0.7, 1.0, 0.4), Vector3(0.7, 1.0, -0.3)]:
		var flame := MeshInstance3D.new()
		flame.name = "Flame"
		flame.mesh = QuadMesh.new()
		flame.mesh.size = Vector2(1.9, 2.3)
		flame.mesh.material = load(MAT % "glow_fire")
		flame.position = _ground(-46, -46) + at
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(pyre, flame)

	var monster := _content("KabandhaFight", "ch3_m06", "", 1)
	_spawner(monster, Vector3(6, 1, -82), 5.0, [[load("res://resources/enemies/kabandha.tres")]])
	var ashram := _content("ShabariAshram", "ch3_m07", "end")
	_person(ashram, "shabari", "Shabari", "shabari", _ground(41.5, -100), 0.0, [
		"|Rama! My teachers told me that you would come. Every day, I have swept this path for you.",
		"Rama|Your love has called me here, mother.",
		"|I have only the fruits of the forest. I chose the sweetest ones for you."])
	var fruit := _content("Fruit", "ch3_m07", "", 2, 2)
	_item(fruit, "berries", "fruit", "Accept the fruit", _ground(43.6, -97.6), 1.5)
	_marker("Spawn", 8, 105)
	_marker("Spawn_ch3_m02", 0, 43)
	_marker("Spawn_ch3_m03", 0, 38.6, 0.0, true)
	_marker("Spawn_ch3_m04", 0, 44)
	_marker("Spawn_ch3_m05", -17, 9, PI, true)
	_marker("Spawn_ch3_m06", -36, -58, -0.8)
	_marker("Spawn_ch3_m07", 14, -84, -1.2)
	_finish_level(3, "ambience_forest", sun, "res://scenes/levels/chapter_3_panchavati.tscn")

## The actors of "The false sage". The film moves them, see tools/build_data.gd.
func _film_of_loss() -> void:
	var stage := _content("FalseSage", "ch3_m04")
	_person(stage, "sita_hut", "Sita", "sita", _ground(0.9, 34.6), -1.37)
	_person(stage, "lakshmana_hut", "Lakshmana", "lakshmana", _ground(-1.2, 35.0), 1.8, [], {"bow": true})
	_person(stage, "sage_ravana", "Wandering sage", "ravana_sage", _ground(13, 49), -2.4, [], {"hand": "staff"}).visible = false
	var king := _person(stage, "ravana_king", "Ravana", "ravana", _ground(3.4, 37.4), -2.4)
	king.size = 1.35
	king.visible = false
	var glare := OmniLight3D.new()
	glare.name = "Glare"
	glare.position = Vector3(0.5, 2.0, 2.0)
	glare.light_color = Color(1.0, 0.62, 0.38)
	glare.light_energy = 3.2
	glare.omni_range = 6.0
	_add(king, glare)
	var chariot := FlyingChariot.new()
	chariot.name = "Chariot"
	chariot.position = Vector3(6, 0.6, 39)
	_add(stage, chariot)
	var car: Node3D = load(PROP % "chariot").instantiate()
	car.name = "Car"
	_add(chariot, car)
	for side: float in [-0.62, 0.62]:
		var donkey: Node3D = load("res://scenes/characters/creature_model.tscn").instantiate()
		donkey.name = "Donkey"
		donkey.character = load("res://assets/characters/donkey.glb")
		donkey.scale = Vector3.ONE * 1.08
		donkey.position = Vector3(side, 0.0, 2.75)
		_add(chariot, donkey)
	var driver := _person(chariot, "ravana_driver", "Ravana", "ravana", Vector3(0.0, 0.92, 0.42), 0.0)
	driver.size = 0.98
	_person(chariot, "sita_captive", "Sita", "sita", Vector3(0.40, 0.92, -0.72), 2.6).size = 0.96
	chariot.visible = false
	_animal(stage, "jatayu_sky", "Jatayu", "jatayu", Vector3(-34, 44, -78), 0.0, 1.45, [], "Fly").visible = false
	var flight := _group("RavanaFlight", stage)
	flight.position = Vector3(1.5, 44, -80)
	_person(flight, "ravana_away", "Ravana", "ravana", Vector3.ZERO, 0.0, [], {"clip": "Jump"}).size = 1.3
	_person(flight, "sita_away", "Sita", "sita", Vector3(0.95, 0.35, 0.25), 0.4, [], {"clip": "Jump"})
	flight.visible = false

func _build_chapter_4() -> void:
	chapter_number = 4
	rng.seed = 77
	noise.seed = 29
	hills = 3.0
	edge_start = 120.0
	_reset("Kishkindha", 300.0)
	flats.append([0.0, 60.0, 17.0, 0.0])       # where the monk waits
	flats.append([-46.0, 27.0, 25.0, 7.0])     # the top of Rishyamukha
	flats.append([-50.0, -34.0, 22.0, 1.0])    # the seven sala trees
	flats.append([-17.0, -42.0, 9.0, 0.8])     # where Sugriva rests
	flats.append([16.0, -70.0, 29.0, 0.5])     # the ground before Kishkindha
	flats.append([16.0, -106.0, 22.0, 0.5])    # the city gate
	paths.append([PackedVector2Array([Vector2(8, 108), Vector2(3, 86), Vector2(0, 62)]), 4.0])
	paths.append([PackedVector2Array([Vector2(-2, 58), Vector2(-14, 50), Vector2(-26, 41), Vector2(-38, 31)]), 4.0])
	paths.append([PackedVector2Array([Vector2(-42, 22), Vector2(-38, 6), Vector2(-33, -14), Vector2(-30, -28)]), 3.8])
	paths.append([PackedVector2Array([Vector2(-26, -38), Vector2(-14, -44), Vector2(-2, -49), Vector2(8, -58)]), 4.0])
	paths.append([PackedVector2Array([Vector2(16, -70), Vector2(16, -96), Vector2(16, -116)]), 5.0])
	rivers.append([PackedVector2Array([Vector2(48, 92), Vector2(64, 86)]), 34.0, 3.0]) # lake Pampa
	sands.append([0.0, 60.0, 9.0])
	sands.append([-44.0, 28.0, 11.0])
	sands.append([-34.0, -34.0, 9.0])
	sands.append([16.0, -70.0, 19.0])
	_group("Places")
	_group("People")
	# The hill Rishyamukha, with the cave of Sugriva.
	_prop("cave", _ground(-60, 22) - Vector3.UP * 0.25, 1.21, 1.0, true)
	_prop("fire_altar", _ground(-42, 29), 0.3, 0.7)
	_fire(_ground(-42, 29) + Vector3.UP * 0.72, 0.8)
	_prop("firewood", _ground(-49.5, 16.5), 0.8)
	_prop("water_pot", _ground(-52.4, 15.4))
	for item: Array in [["cliff", -62, 36, 1.0, 0.9], ["cliff", -52, 8, 2.4, 0.8], ["rock_b", -38, 43, 0.6, 1.3], ["rock_b", -46.5, 43.5, 2.2, 1.6], ["rock_b", -27, 27.5, 3.0, 1.1]]:
		_rock(item[0], _ground(item[1], item[2]) - Vector3.UP * 0.7, item[3], item[4])
		blocked.append([float(item[1]), float(item[2]), 4.0])
	# Kishkindha, the city of the vanaras, between high rocks.
	_prop("gate", _ground(16, -98), 0.0, 1.0, true)
	for side in [-1.0, 1.0]:
		_prop("wall", _ground(16 + side * 10.3, -98))
		_prop("wall", _ground(16 + side * 18.0, -97.2), -side * 0.22)
		_prop("lamp_post", _ground(16 + side * 5.2, -91))
		_prop("banner", _ground(16 + side * 7.6, -94.6))
		_prop("house_d" if side < 0 else "house_b", _ground(16 + side * 12.0, -112), -side * 0.4)
		for item: Array in [[27.0, -95.0, 1.15], [33.0, -86.0, 1.0], [37.0, -74.0, 0.9], [24.0, -108.0, 1.4], [36.0, -100.0, 1.5]]:
			var at := Vector2(16 + side * item[0], item[1])
			_rock("cliff", _ground(at.x, at.y) - Vector3.UP * 0.9, at.x * 1.7, item[2])
			blocked.append([at.x, at.y, 6.0])
	_prop("palace", _ground(16, -134), 0.0, 0.8)
	blocked.append([16.0, -104.0, 12.0])
	# The great tree, where Lord Rama waits with his bow.
	var great: Array = [Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3(1.8, 1.7, 1.8)), _ground(0.2, -54) - Vector3.UP * 0.5)]
	_cylinder(_ground(0.2, -54), 1.0, 5.0)
	blocked.append([0.2, -54.0, 3.0])
	_many("tree_wide", great, 60.0)
	# The seven sala trees stand in one line.
	var row := SevenTrees.new()
	row.name = "SevenTrees"
	row.collision_layer = 8
	row.collision_mask = 0
	row.position = _ground(-42, -34)
	row.rotation.y = PI
	_add(world, row)
	for i in 7:
		var tree: Node3D = load(PROP % "tree_tall").instantiate()
		tree.name = "Tree%d" % (i + 1)
		tree.position = Vector3(row.gap * i, -0.25, 0)
		tree.rotation.y = i * 1.3
		tree.scale = Vector3(1.5, 1.15 + 0.05 * (i % 3), 1.5)
		_add(row, tree)
		blocked.append([-42.0 - row.gap * i, -34.0, 2.6])
		if i > 0:
			_cylinder(_ground(-42.0 - row.gap * i, -34), 0.5, 5.0)
	var trunk := CollisionShape3D.new()
	trunk.shape = CylinderShape3D.new()
	trunk.shape.radius = 0.75
	trunk.shape.height = 6.0
	trunk.position.y = 3.0
	_add(row, trunk)
	# A light on the ground shows where to stand.
	var stand := MeshInstance3D.new()
	stand.name = "Stand"
	stand.mesh = QuadMesh.new()
	stand.mesh.size = Vector2(2.6, 2.6)
	stand.mesh.material = load(MAT % "glow_gold")
	stand.position = Vector3(-9, 0.5, 0)
	stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.visible = false
	_add(row, stand)
	_rock("cliff", _ground(-74, -34) - Vector3.UP * 0.8, 0.7, 1.0)
	blocked.append([-74.0, -34.0, 6.0])
	# Keep the ground open around everything the player must reach, and in front of the film camera.
	for at: Vector3 in [Vector3(4, 63.5, 3), Vector3(3, 40, 4), Vector3(-2, 45, 5), Vector3(-9, 52, 4), Vector3(4, 57, 3), Vector3(-30, 38, 4), Vector3(-22, 47, 4), Vector3(-37, 35, 4), Vector3(-54, 26, 4), Vector3(-47, 31, 4),
			Vector3(-51, 38, 2.5), Vector3(-45, 14, 2.5), Vector3(-34, 20, 2.5), Vector3(-28, -34, 6), Vector3(-37, -34, 4), Vector3(-17, -42, 4), Vector3(4, -51, 3.5), Vector3(8, -52, 4), Vector3(16, -46, 5), Vector3(-10, -36, 2), Vector3(-6, -52, 2), Vector3(-20, -50, 2), Vector3(4, -43, 2), Vector3(11, -52, 4), Vector3(20, -51, 4), Vector3(16, -52, 4), Vector3(-13, 47, 4), Vector3(-7, 50, 4)]:
		blocked.append([at.x, at.y, at.z])
	_terrain("kishkindha")
	_water(-0.8, Rect2(20, 60, 74, 60), "water_lake")
	_mountains(58.0, Color(0.17, 0.21, 0.10), 41)
	var everywhere := Rect2(-136, -136, 272, 272)
	_trees({"tree_tall": 150, "tree_broad": 190, "tree_wide": 60, "tree_flower": 90}, everywhere, 5.0, 1.8)
	_rocks({"rock_a": 60, "rock_b": 34}, Rect2(-118, -118, 236, 236))
	_many("rock_c", _scatter(220, everywhere, 0.2, 0.0, 0.6, 1.7, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 1.0)
	_path_sides()
	_many("grass_tuft", _scatter(11000, Rect2(-110, -122, 220, 238), 0.1, 0.0, 0.35, 0.85), 14.0, "grass", 34.0, false)
	var lotus: Array = []
	while lotus.size() < 80:
		var at := Vector2(rng.randf_range(34, 80), rng.randf_range(72, 106))
		if height(at.x, at.y) < -1.0:
			lotus.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(at.x, -0.79, at.y)))
	_many("lotus", lotus, 40.0, "", 80.0, false)
	_sunbeams([Vector2(6, 90), Vector2(-14, 52), Vector2(-36, 2), Vector2(-34, -20), Vector2(-20, -44), Vector2(2, -46), Vector2(-52, -26)], 0.5, -0.6)
	_motes(Vector3(-46, 10, 27), Vector3(18, 4, 18), 60, Color(1, 0.88, 0.55, 0.6))
	_motes(Vector3(-48, 4, -34), Vector3(20, 4, 12), 60, Color(1, 0.9, 0.55, 0.6))
	_motes(Vector3(16, 4, -72), Vector3(24, 4, 20), 60, Color(1, 0.85, 0.6, 0.6))
	var sun := _light(Vector3(-38, 38, 0), Color(1.0, 0.89, 0.70), 1.8, {"top": Color(0.20, 0.42, 0.70), "horizon": Color(0.94, 0.86, 0.70), "clouds": 0.55}, Color(0.74, 0.75, 0.62), 0.0042, 1.0)
	_place("rishyamukha_foot", 1, 74, 6.0)
	_place("sala_grove", -30, -27, 6.0)
	_place("kishkindha", 5, -51, 6.0)
	_place("hiding_tree", 4.5, -51, 3.5)
	_actors_of_chapter_4()
	_marker("Spawn", 8, 106)
	_marker("Spawn_ch4_m02", -37.5, 33, 0.0, true)
	_marker("Spawn_ch4_m03", -45, 27)
	_marker("Spawn_ch4_m04", -27, -36)
	_marker("Spawn_ch4_m05", -12, -45)
	_marker("Spawn_ch4_m06", 6, -52, 0.0, true)
	_marker("Spawn_ch4_m07", 16, -78)
	_finish_level(4, "ambience_forest", sun, "res://scenes/levels/chapter_4_kishkindha.tscn")

## People of one kind, standing in a loose group.
func _crowd(parent: Node, start: int, places: Array, face: float) -> void:
	for i in places.size():
		var at: Vector2 = places[i]
		var person := _person(parent, "vanara_%d" % (start + i), "Vanara", "vanara", _ground(at.x, at.y), face + (i % 3 - 1) * 0.25, [], {"hand": "mace"} if i % 3 == 0 else {})
		person.size = 0.94 + 0.05 * (i % 4)

## A group that walks away together in the last film.
func _troop(parent: Node, name: String, x: float, z: float, captain := "", model := "") -> void:
	var troop := _group(name, parent)
	troop.position = Vector3(x, 0.5, z)
	troop.visible = false
	for i in 5:
		var at := Vector3([0.0, -1.5, 1.6, -0.8, 2.5][i], 0, [1.6, 0.2, 0.4, -1.7, -1.9][i])
		var person := _person(troop, "%s_%d" % [name.to_snake_case(), i], captain if i == 0 and not captain.is_empty() else "Vanara", model if i == 0 and not model.is_empty() else "vanara", at, 0.0, [], {"hand": "mace"} if i % 2 == 1 else {})
		person.size = 1.05 if i == 0 else 0.95 + 0.03 * i

func _actors_of_chapter_4() -> void:
	var party := _content("Party", "ch4_m01", "end")
	_scene(party, "res://scenes/characters/lakshmana.tscn", _ground(9.5, 104) + Vector3.UP * 0.2)

	# The introduction film, seen from the hill.
	var watchers := _content("Watchers", "ch4_m01", "", 0, 1)
	_person(watchers, "sugriva_watch", "Sugriva", "sugriva", _ground(-30, 37), 0.75)
	_person(watchers, "hanuman_watch", "Hanuman", "hanuman", _ground(-32.2, 36.6), 0.75, [], {"hand": "mace"})
	_crowd(watchers, 0, [Vector2(-34.6, 35.2), Vector2(-31.6, 33.6), Vector2(-28.4, 33.8)], 0.7)

	var meeting := _content("Meeting", "ch4_m01", "", 0, 1)
	_person(meeting, "hanuman_monk", "Young monk", "hanuman_monk", _ground(0, 60), 0.0, [
		"|Welcome, strangers. You wear the clothes of sages, but you have the arms of kings. Who are you?",
		"Rama|Listen to him, Lakshmana. Not one wrong word. Only someone who has studied all the Vedas can speak like this.",
		"Lakshmana|We are the sons of King Dasharatha. This is Rama, and I am his brother Lakshmana. We are looking for Sugriva.",
		"|Then hear the truth. I am no monk. I am Hanuman, son of the wind, and minister of King Sugriva."])

	var reveal := _content("TrueForm", "ch4_m01", "", 2, 2)
	_person(reveal, "monk_film", "Young monk", "hanuman_monk", _ground(0, 60), 0.0)
	var shown := _person(reveal, "hanuman_true", "Hanuman", "hanuman", _ground(0, 60), 0.0)
	shown.size = 1.06
	shown.visible = false
	_person(reveal, "rama_foot", "Rama", "rama", _ground(-0.9, 62.6), 2.8, [], {"bow": true})
	_person(reveal, "lakshmana_foot", "Lakshmana", "lakshmana", _ground(1.0, 63.0), -2.9, [], {"bow": true})
	var carry := _group("Carry", reveal)
	carry.position = _ground(5, 57)
	_person(carry, "hanuman_giant", "Hanuman", "hanuman", Vector3.ZERO, 0.0).size = 2.5
	for side: float in [-1.0, 1.0]:
		var rider := _person(carry, "rama_rider" if side > 0 else "lakshmana_rider", "Rama" if side > 0 else "Lakshmana", "rama" if side > 0 else "lakshmana", Vector3(side * 0.62, 3.32, 0.02), 0.0, [], {"clip": "Sitting_Idle"})
		rider.walks = false
	carry.visible = false

	# Friendship beside the fire.
	var friends := _content("Friends", "ch4_m02", "", 0, 0)
	_person(friends, "sugriva", "Sugriva", "sugriva", _ground(-46, 23.4), 0.9, [
		"|Rama, I too have lost everything. My brother Vali took my kingdom, and my wife. I hide on this hill, because he cannot come here.",
		"Rama|Then our sorrow is the same, Sugriva. Give me your hand."])
	_person(friends, "hanuman_friend", "Hanuman", "hanuman", _ground(-43.6, 23.0), 0.3, [], {"hand": "mace"})
	var fire := _content("FireFilm", "ch4_m02", "", 1, 1)
	_person(fire, "rama_fire", "Rama", "rama", _ground(-40.1, 29.8), -2.0)
	_person(fire, "sugriva_fire", "Sugriva", "sugriva", _ground(-44.0, 28.2), 1.2)
	_person(fire, "hanuman_fire", "Hanuman", "hanuman", _ground(-45.6, 26.4), 0.9, [], {"hand": "mace"})
	_person(fire, "lakshmana_fire", "Lakshmana", "lakshmana", _ground(-38.6, 27.0), -1.0, [], {"bow": true})
	var hill := _content("HillVanaras", "ch4_m02", "ch4_m03", 0, 0)
	_crowd(hill, 10, [Vector2(-50.5, 34.0), Vector2(-52.6, 32.6), Vector2(-52.5, 18.6)], 1.2)
	var cave := _content("AtTheCave", "ch4_m02", "ch4_m03", 2, 0)
	_person(cave, "sugriva_cave", "Sugriva", "sugriva", _ground(-47.0, 25.0), 0.9)
	_person(cave, "hanuman_cave", "Hanuman", "hanuman", _ground(-48.4, 28.0), 0.9, [], {"hand": "mace"})
	var jewels := _content("Jewels", "ch4_m02", "", 2, 2)
	_item(jewels, "jewel_necklace", "sita_jewel", "Take the jewels", _ground(-51, 38), 1.5, 0.4)
	_item(jewels, "jewel_armlet", "sita_jewel", "Take the jewels", _ground(-45, 14), 1.5, 2.0)
	_item(jewels, "jewel_anklets", "sita_jewel", "Take the jewels", _ground(-34, 20), 1.5, 3.6)

	# The seven trees.
	var trial := _content("Trial", "ch4_m03", "", 1)
	_person(trial, "sugriva_grove", "Sugriva", "sugriva", _ground(-31.5, -28.6), 2.6)
	_person(trial, "hanuman_grove", "Hanuman", "hanuman", _ground(-29.2, -27.4), 2.6, [], {"hand": "mace"})
	var remains := _content("Bones", "ch4_m03", "", 0, 1)
	var bones := KickAway.new()
	bones.name = "Dundubhi"
	bones.item_id = &"dundubhi"
	bones.prompt = "Throw it away"
	bones.position = _ground(-31, -36.5)
	bones.rotation.y = 1.9
	_add(remains, bones)
	var skeleton: Node3D = load(PROP % "dundubhi").instantiate()
	skeleton.name = "Model"
	skeleton.scale = Vector3.ONE * 1.15
	_add(bones, skeleton)
	var reach := CollisionShape3D.new()
	reach.shape = SphereShape3D.new()
	reach.shape.radius = 3.0
	_add(bones, reach)

	# The first fight.
	var first := _content("FirstFight", "ch4_m04", "", 1, 1)
	_person(first, "sugriva_calls", "Sugriva", "sugriva", _ground(16, -78), PI)
	var lord := _person(first, "vali_comes", "Vali", "vali", _ground(16, -90), 0.0)
	lord.size = 1.06
	lord.visible = false
	var fight := _duel(first, "FirstDuel", "sugriva", false)
	fight.visible = false
	_person(first, "rama_hides", "Rama", "rama", _ground(3.8, -51), 2.5, [], {"bow": true})
	_person(first, "sugriva_fled", "Sugriva", "sugriva", _ground(-17, -42), 0.7).visible = false
	var hurt := _content("SugrivaRests", "ch4_m04", "", 2)
	_person(hurt, "sugriva_hurt", "Sugriva", "sugriva", _ground(-17, -42), 0.7, [
		"Rama|Forgive me, my friend. Your faces, your voices, even your steps are the same. I could not tell who was Vali.",
		"Rama|Wear this garland of white flowers. Now I will know you, even in a storm.",
		"|Then I will go once more, for our friendship."])
	_person(hurt, "hanuman_rests", "Hanuman", "hanuman", _ground(-19.4, -42.8), 0.7, [], {"hand": "mace"})
	var flowers := _content("Gajapushpi", "ch4_m04", "", 2, 2)
	for at: Vector2 in [Vector2(-10, -36), Vector2(-6, -52), Vector2(-20, -50), Vector2(4, -43)]:
		_item(flowers, "gajapushpi", "gajapushpi", "Pick the flowers", _ground(at.x, at.y), 1.6, rng.randf() * TAU)

	# The second fight.
	var second := _content("SecondFight", "ch4_m05", "", 0, 1)
	_duel(second, "SecondDuel", "sugriva_garland", true)
	var last := _content("LastWords", "ch4_m05", "", 2)
	var fallen := _person(last, "vali_fallen", "Vali", "vali", _ground(16, -68), 0.4, [], {"clip": "Death01"})
	fallen.size = 1.06
	_person(last, "rama_last", "Rama", "rama", _ground(14.0, -66.2), 2.3, [], {"bow": true})
	_person(last, "lakshmana_last", "Lakshmana", "lakshmana", _ground(12.6, -65.4), 2.2, [], {"bow": true})
	_person(last, "sugriva_last", "Sugriva", "sugriva_garland", _ground(18.0, -68.4), -1.0)
	_person(last, "hanuman_last", "Hanuman", "hanuman", _ground(19.6, -69.6), -0.9)
	_person(last, "angada_last", "Angada", "angada", _ground(17.4, -71.0), -0.3)

	# King Sugriva, the rain, and the promise.
	var crown := _content("Crowning", "ch4_m06", "", 0, 0)
	_person(crown, "sugriva_crowned", "Sugriva", "sugriva", _ground(16, -90), 0.0)
	_person(crown, "angada_crowned", "Angada", "angada", _ground(17.7, -89.4), -0.1)
	_person(crown, "hanuman_crowned", "Hanuman", "hanuman", _ground(14.2, -89.4), 0.1, [], {"hand": "mace"})
	_person(crown, "rama_waits", "Rama", "rama", _ground(-55.4, 23.9), 1.21)
	_person(crown, "rama_cave", "Rama", "rama", _ground(-54.0, 25.2), 1.08).visible = false
	_person(crown, "lakshmana_cave", "Lakshmana", "lakshmana", _ground(-53.4, 27.0), 1.9, [], {"bow": true})
	_crowd(crown, 20, [Vector2(11.4, -87.6), Vector2(20.6, -87.6), Vector2(10.6, -85.0), Vector2(21.4, -85.0)], 0.0)
	_rain(crown, Vector3(-50, 17, 28))
	var court := _content("Court", "ch4_m06", "ch4_m07", 1, 0)
	_person(court, "sugriva_king", "Sugriva", "sugriva", _ground(16, -85), 0.0, [
		"Lakshmana|King Sugriva! You have your throne again. Have you forgotten who gave it back to you?",
		"|You are right to be angry. I was lost in comfort, and I am ashamed. Rama, forgive me.",
		"Rama|A friend who comes late is still a friend. Let us begin.",
		"|The vanaras are coming from every mountain and every forest! Speak with my captains."])
	_person(court, "angada", "Angada", "angada", _ground(7.5, -78), 0.8, [
		"|My father gave me into your care, Rama. I will search the whole earth for mother Sita."])
	_person(court, "nila", "Nila", "vanara", _ground(25, -78), -0.8, [
		"|I am Nila, son of the fire god, and commander of this army. Thousands came today, and more are on the road."], {"hand": "mace"}).size = 1.12
	_person(court, "jambavan", "Jambavan", "jambavan", _ground(27, -69), -1.2, [
		"|I am old, Rama. I have seen this world when it was young. Listen to me. Watch Hanuman. He is stronger than he knows."], {"hand": "staff"}).size = 1.08
	court.get_node("Jambavan").hold_upright = true
	_crowd(court, 30, [Vector2(5.0, -74.6), Vector2(4.0, -71.4), Vector2(5.4, -80.4), Vector2(28.0, -80.6), Vector2(28.6, -75.4), Vector2(30.0, -72.0)], 0.0)
	var wait := _content("HanumanAtCourt", "ch4_m06", "", 1)
	_person(wait, "hanuman_court", "Hanuman", "hanuman", _ground(13.4, -84.2), 0.2, [], {"hand": "mace"})
	var chosen := _content("Chosen", "ch4_m07", "", 0, 0)
	_person(chosen, "hanuman", "Hanuman", "hanuman", _ground(13.4, -84.2), 0.2, [
		"Rama|Hanuman, my heart says that you will find her. Take this ring. My name is written on it.",
		"Rama|When she sees it, she will know that you come from me, and she will not be afraid.",
		"|I will not rest, my lord, until I have put it into her hands."])

	# The army goes out.
	var leaving := _content("Leaving", "ch4_m07", "", 1)
	_person(leaving, "hanuman_ring", "Hanuman", "hanuman", _ground(18, -72.6), 0.0)
	var ring: Node3D = load(PROP % "ring").instantiate()
	ring.name = "RingShown"
	ring.position = Vector3(18, 1.94, -71.4)
	ring.rotation.y = 0.5
	ring.scale = Vector3.ONE * 0.62
	_add(leaving, ring)
	_troop(leaving, "ArmyEast", 24, -72, "Nila")
	_troop(leaving, "ArmyWest", 8, -72)
	_troop(leaving, "ArmySouth", 16, -74, "Angada", "angada")
	_person(leaving, "hanuman_leads", "Hanuman", "hanuman", _ground(18, -60), 0.2, [], {"hand": "mace"}).visible = false
	var flying := _person(leaving, "hanuman_flies", "Hanuman", "hanuman", _ground(18, -60), 0.0, [], {"clip": "Jump", "hand": "mace"})
	flying.walks = false
	flying.size = 1.8
	flying.visible = false

func _duel(parent: Node, name: String, friend: String, playable: bool) -> Duel:
	var duel := Duel.new()
	duel.name = name
	duel.vali = load("res://assets/characters/vali.glb")
	duel.sugriva = load("res://assets/characters/%s.glb" % friend)
	duel.playable = playable
	duel.position = _ground(16, -68)
	_add(parent, duel)
	return duel

func _rain(parent: Node, at: Vector3) -> void:
	var node := CPUParticles3D.new()
	node.name = "Rain"
	node.amount = 1200
	node.lifetime = 0.9
	node.preprocess = 1.0
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = Vector3(13, 0.5, 13)
	node.direction = Vector3(0.08, -1, 0)
	node.spread = 1.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 17.0
	node.initial_velocity_max = 21.0
	node.particle_flag_align_y = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.6)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.82, 0.88, 0.95, 0.55)
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = look
	node.mesh = quad
	node.position = at
	node.visible = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(parent, node)

func _spawner(parent: Node, at: Vector3, radius: float, waves: Array) -> void:
	var node := EnemySpawner.new()
	node.name = "Spawner"
	node.position = at
	node.radius = radius
	node.arrow = load("res://resources/arrows/normal.tres")
	for list: Array in waves:
		var wave := EnemyWave.new()
		wave.enemies.assign(list)
		node.waves.append(wave)
	_add(parent, node)

# ------------------------------------------------------------------ Chapters 5 and 6

var story: Dictionary

func _story(chapter: int) -> Dictionary:
	if story.is_empty():
		story = JSON.parse_string(FileAccess.get_file_as_string("res://tools/voice/chapters_5_6.json"))
	return story[str(chapter)]

## A person whose words are written in story_5_6.py under "who".
func _teller(parent: Node, who: String, shown: String, model: String, at: Vector2, face: float, options := {}) -> Npc:
	var node := _person(parent, who, shown, model, _ground(at.x, at.y), face, [], options)
	node.lines = PackedStringArray(_story(chapter_number)["talk"][who])
	node.talkable = true
	return node

## An actor who only stands or moves.
func _actor(parent: Node, id: String, shown: String, model: String, at: Vector2, face: float, grow := 1.0, options := {}) -> Npc:
	var node := _person(parent, id, shown, model, _ground(at.x, at.y), face, [], options)
	node.size = grow
	return node

## A part of the army, standing in ranks.
func _host(parent: Node, start: int, x: float, z: float, columns: int, rows: int, face: float) -> void:
	for i in columns * rows:
		var at := Vector2(x + (i % columns) * 2.1 + rng.randf_range(-0.4, 0.4), z + (i / columns) * 2.3 + rng.randf_range(-0.4, 0.4))
		var person := _person(parent, "vanara_%d" % (start + i), "Vanara", "vanara", _ground(at.x, at.y), face + rng.randf_range(-0.2, 0.2), [], {"hand": "mace"} if i % 3 == 0 else {})
		person.size = 0.92 + 0.05 * (i % 4)

func _enemy(name: String) -> EnemyData:
	return load("res://resources/enemies/%s.tres" % name)

func _walls(z: float, reach: int) -> void:
	for side in [-1.0, 1.0]:
		for i in reach:
			_prop("wall", _ground(side * (10.3 + i * 7.8), z))

func _cliffs(places: Array) -> void:
	for item: Array in places:
		_rock("cliff", _ground(item[0], item[1]) - Vector3.UP * 0.9, item[0] * 1.7, item[2])
		blocked.append([item[0], item[1], 6.0])

func _build_chapter_5() -> void:
	chapter_number = 5
	rng.seed = 91
	noise.seed = 41
	hills = 2.4
	edge_start = 143.0
	_reset("Lanka", 320.0)
	seas.append([Rect2(-200, -18, 400, 106), 5.0])
	flats.append([0.0, 118.0, 22.0, 1.0])     # the shore where the vanaras sit
	flats.append([-48.0, 112.0, 22.0, 9.0])   # Mount Mahendra
	flats.append([22.0, 56.0, 9.0, 2.6])      # Mainaka
	flats.append([-18.0, 30.0, 10.0, 1.2])    # where Surasa waits
	flats.append([6.0, 4.0, 13.0, 1.0])       # the rock of Simhika
	flats.append([0.0, -34.0, 16.0, 1.0])     # the landing
	flats.append([0.0, -62.0, 14.0, 1.0])
	flats.append([0.0, -92.0, 34.0, 1.0])     # the city
	flats.append([22.0, -118.0, 22.0, 1.0])   # the palace
	flats.append([-46.0, -106.0, 22.0, 1.0])  # the Ashoka grove
	paths.append([PackedVector2Array([Vector2(0, 142), Vector2(0, 116), Vector2(-20, 112), Vector2(-40, 112)]), 3.6])
	paths.append([PackedVector2Array([Vector2(0, -26), Vector2(0, -52), Vector2(0, -74), Vector2(10, -92), Vector2(22, -108)]), 5.0])
	paths.append([PackedVector2Array([Vector2(0, -74), Vector2(-18, -86), Vector2(-36, -98)]), 4.0])
	sands.append([0.0, 100.0, 16.0])
	sands.append([0.0, -30.0, 14.0])
	paved.append(Rect2(-12, -124, 50, 62))
	_group("Places")
	_group("People")
	# The city behind its wall, with the gate that Lankini guards.
	_prop("gate", _ground(0, -52), 0.0, 1.0, true)
	_walls(-52, 8)
	_cliffs([[-78, -52, 1.5], [78, -52, 1.5], [-80, -76, 1.4], [80, -76, 1.4], [-80, -104, 1.5], [80, -104, 1.5], [-70, -130, 1.6], [70, -130, 1.6], [-30, -138, 1.3], [-52, -136, 1.4]])
	_prop("palace", _ground(22, -134), 0.0, 0.9, true)
	for item: Array in [["house_a", -16, -68, 0.5], ["house_b", 17, -70, -0.5], ["house_c", -22, -80, 1.2], ["house_d", 30, -86, -1.57], ["house_a", -8, -90, 0.2],
			["house_b", 40, -72, -0.9], ["house_c", -36, -72, 1.0], ["house_d", 46, -100, -1.4], ["house_a", -14, -114, 1.57], ["house_b", -8, -130, 0.3], ["house_c", 52, -86, -1.2], ["house_d", -52, -74, 0.9]]:
		_prop(item[0], _ground(item[1], item[2]), item[3])
	for x: float in [-7.0, 7.0]:
		for z: float in [-60.0, -74.0, -96.0]:
			_prop("lamp_post", _ground(x, z))
			_fire(_ground(x, z) + Vector3.UP * 2.6, 0.45, z == -74.0)
		_prop("banner", _ground(x, -57))
	for item: Array in [[12, -108], [32, -108], [12, -122], [32, -122]]:
		_prop("lamp_stone", _ground(item[0], item[1]))
		_fire(_ground(item[0], item[1]) + Vector3.UP * 1.3, 0.55)
	# Sita's tree in the grove.
	var great: Array = [Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(1.6, 1.5, 1.6)), _ground(-50, -110) - Vector3.UP * 0.4)]
	_cylinder(_ground(-50, -110), 0.9, 5.0)
	_many("tree_wide", great, 60.0)
	var grove: Array = []
	for i in 22:
		var angle := TAU * i / 22.0
		var at := Vector2(-46, -106) + Vector2(cos(angle), sin(angle)) * (15.0 + (i % 3) * 2.4)
		if at.x < -38 or absf(at.y + 98) > 6.0:
			grove.append(Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * (0.9 + (i % 4) * 0.08)), _ground(at.x, at.y) - Vector3.UP * 0.1))
	_many("tree_flower", grove, 40.0)
	blocked.append([-46.0, -106.0, 20.0])
	# Keep open where the films are taken and where the player walks.
	for at: Vector3 in [Vector3(0, 118, 16), Vector3(14, 132, 8), Vector3(0, -34, 14), Vector3(0, -92, 34), Vector3(22, -112, 18), Vector3(-45, 112, 12), Vector3(8, 70, 6)]:
		blocked.append([at.x, at.y, at.z])
	for i in 25:
		blocked.append([-84.0 + i * 7.0, -52.0, 7.0])
	blocked.append([0.0, -95.0, 52.0])
	blocked.append([2.0, 134.0, 9.0])
	_terrain("lanka")
	_water(-0.8, Rect2(-160, -40, 320, 150), "water_sea")
	_mountains(70.0, Color(0.14, 0.19, 0.10), 57)
	var everywhere := Rect2(-148, -150, 296, 296)
	_trees({"tree_tall": 130, "tree_broad": 150, "tree_wide": 40, "tree_flower": 60}, everywhere, 5.5, 1.8)
	_rocks({"rock_a": 70, "rock_b": 40}, Rect2(-130, -130, 260, 260))
	_many("rock_c", _scatter(200, everywhere, 0.2, 0.0, 0.6, 1.7, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 0.7)
	_path_sides()
	_many("grass_tuft", _scatter(6500, Rect2(-110, 90, 220, 55), 0.1, 0.0, 0.35, 0.85), 14.0, "grass", 34.0, false)
	for item: Array in [["rock_a", 22, 56], ["rock_b", -18, 30], ["rock_b", 6, 4]]:
		for i in 6:
			var angle := TAU * i / 6.0 + float(item[1])
			_prop(item[0], Vector3(item[1] + cos(angle) * 9.0, -1.1, item[2] + sin(angle) * 9.0), angle, 2.0)
	_motes(Vector3(-46, 4, -106), Vector3(18, 4, 18), 70, Color(1, 0.8, 0.5, 0.6))
	_motes(Vector3(0, 6, 40), Vector3(40, 6, 40), 90, Color(0.9, 0.95, 1.0, 0.5))
	var sun := _light(Vector3(-24, 52, 0), Color(1.0, 0.77, 0.52), 1.7, {"top": Color(0.16, 0.28, 0.56), "horizon": Color(0.95, 0.66, 0.44), "clouds": 0.6}, Color(0.66, 0.56, 0.55), 0.0036, 1.05)
	var flight := SeaFlight.new()
	flight.name = "SeaFlight"
	flight.sea = Rect2(-200, -16, 400, 102)
	flight.islands.assign([Vector3(22, 56, 8.5), Vector3(-18, 30, 9.5), Vector3(6, 4, 12.0)])
	_add(root, flight)
	var size_change := SizeChange.new()
	size_change.name = "SizeChange"
	_add(root, size_change)
	_place("mahendra_peak", -45, 112, 6.0)
	_place("mainaka", 22, 56, 8.0)
	_place("simhika_rock", 6, 8, 9.0)
	_place("lanka_shore", 0, -30, 12.0)
	_place("lanka_gate", 0, -42, 6.0)
	_place("inside_lanka", 0, -64, 6.0)
	_place("ravana_palace", 22, -108, 6.0)
	_place("ashoka_grove", -36, -99, 6.0)
	_place("ashoka_return", -45, -104, 6.0)
	_actors_of_chapter_5()
	_marker("Spawn", 2, 136)
	_marker("Spawn_ch5_m02", -45, 110, 0.0, true)
	_marker("Spawn_ch5_m03", 0, -30)
	_marker("Spawn_ch5_m04", 0, -66, 0.0, true)
	_marker("Back_palace", 20, -106)
	_marker("Spawn_ch5_m05", -35, -98, 1.0, true)
	_marker("Spawn_ch5_m06", -34, -96, -2.2)
	_finish_level(5, "ambience_forest", sun, "res://scenes/levels/chapter_5_lanka.tscn")

func _watch(parent: Node, at: Vector2, to: Vector2, back: String, model := "demon") -> void:
	var guard := Watchman.new()
	guard.name = "Watchman"
	guard.character = load("res://assets/characters/%s.glb" % model)
	guard.position = _ground(at.x, at.y)
	guard.beat_end = _ground(to.x, to.y)
	guard.back_to = NodePath("../../" + back)
	_add(parent, guard)

func _actors_of_chapter_5() -> void:
	# On the southern shore.
	var council := _content("Council", "ch5_m01", "")
	_teller(council, "jambavan", "Jambavan", "jambavan", Vector2(0, 116), 0.1)
	_actor(council, "angada", "Angada", "angada", Vector2(-2.6, 116.6), 0.5)
	_host(council, 0, -13, 108, 4, 3, 0.4)
	_host(council, 20, 6, 108, 4, 3, -0.4)
	var growing := _content("Growing", "ch5_m01", "", 1, 1)
	_actor(growing, "hanuman_film", "Hanuman", "hanuman", Vector2(3, 117), -0.4, 1.1, {"clip": "Sitting_Idle"})
	# Surasa rises from the sea, and Simhika waits on her rock.
	var serpent := _content("Serpent", "ch5_m02", "", 0, 1)
	_teller(serpent, "surasa", "Surasa", "shurpanakha", Vector2(-18, 26), 0.6).size = 3.4
	var shadow := _content("ShadowSeen", "ch5_m02", "", 2, 2)
	_actor(shadow, "simhika_seen", "Simhika", "shurpanakha", Vector2(6, 0), 0.0, 2.4)
	var catcher := _content("ShadowFight", "ch5_m02", "", 3, 3)
	_spawner(catcher, _ground(6, 0), 0.5, [[_enemy("simhika")]])
	var lady := _content("Guardian", "ch5_m03", "", 0, 0)
	_actor(lady, "lankini_stands", "Lankini", "shurpanakha", Vector2(0, -47), 0.0, 1.55)
	var fight := _content("GuardianFight", "ch5_m03", "", 1, 1)
	_spawner(fight, _ground(0, -46), 0.5, [[_enemy("lankini")]])
	# The watchmen of the sleeping city.
	var night := _content("Night", "ch5_m04", "", 0, 0)
	_watch(night, Vector2(-6, -76), Vector2(8, -76), "Spawn_ch5_m04")
	_watch(night, Vector2(14, -90), Vector2(2, -84), "Spawn_ch5_m04", "demon_archer")
	_watch(night, Vector2(26, -100), Vector2(14, -100), "Spawn_ch5_m04")
	var deeper := _content("DeepNight", "ch5_m04", "", 1, 1)
	_watch(deeper, Vector2(4, -90), Vector2(-4, -78), "Back_palace")
	_watch(deeper, Vector2(-18, -96), Vector2(-24, -84), "Back_palace", "demon_archer")
	_watch(deeper, Vector2(-30, -90), Vector2(-42, -92), "Back_palace")
	# Sita under her tree.
	var sorrow := _content("Grove", "ch5_m04", "end")
	_teller(sorrow, "sita", "Sita", "sita", Vector2(-48, -108), 0.9, {"clip": "Sitting_Idle"})
	_actor(sorrow, "grove_guard_1", "Demoness", "shurpanakha", Vector2(-53, -104), 1.9, 1.0, {"clip": "Sitting_Idle"})
	_actor(sorrow, "grove_guard_2", "Demoness", "shurpanakha", Vector2(-45, -114), -0.4, 0.95, {"clip": "Sitting_Idle"})
	var visit := _content("Visit", "ch5_m05", "", 0, 0)
	_actor(visit, "ravana_grove", "Ravana", "ravana", Vector2(-40, -98), -2.3, 1.3)
	_actor(visit, "trijata_film", "Trijata", "shabari", Vector2(-46, -106), -1.0).visible = false
	# The destruction of the grove, and the princes of Lanka.
	var broken := _content("GroveFight", "ch5_m06", "", 0, 0)
	_spawner(broken, _ground(-24, -90), 7.0, [[_enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon")],
		[_enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon")]])
	var prince := _content("AkshaFight", "ch5_m06", "", 1, 1)
	_spawner(prince, _ground(-14, -84), 3.0, [[_enemy("aksha")]])
	var court := _content("Court", "ch5_m06", "", 2, 2)
	_actor(court, "ravana_court", "Ravana", "ravana", Vector2(22, -117), 0.0, 1.35)
	_actor(court, "hanuman_court", "Hanuman", "hanuman", Vector2(20, -112), 2.9, 1.1)
	_actor(court, "vibhishana_court", "Vibhishana", "sumantra", Vector2(17, -115), 0.9)
	for i in 6:
		_actor(court, "court_guard_%d" % i, "Demon", "demon" if i % 2 else "demon_archer", Vector2(13.0 + (i % 3) * 9.0 + (i % 3) * 0.3, -113.0 - (i / 3) * 5.0), (1.2 if i % 3 == 0 else -1.2), 1.0, {"hand": "spear"})
	var towers := _content("Towers", "ch5_m06", "")
	for at: Vector2 in [Vector2(-16, -68), Vector2(17, -70), Vector2(-22, -80), Vector2(30, -86), Vector2(-8, -90), Vector2(40, -72), Vector2(-36, -72), Vector2(46, -100)]:
		var spot := BurnSpot.new()
		spot.name = "BurnSpot"
		spot.position = _ground(at.x, at.y)
		spot.radius = 6.5
		_add(towers, spot)
	var home := _content("Home", "ch5_m06", "", 5, 5)
	_teller(home, "rama_waits", "Rama", "rama", Vector2(0, 118), 0.0, {"bow": true})
	_actor(home, "lakshmana_waits", "Lakshmana", "lakshmana", Vector2(2.2, 118.4), -0.3, 1.0, {"bow": true})
	_actor(home, "sugriva_waits", "Sugriva", "sugriva", Vector2(-2.4, 118.6), 0.3)
	_host(home, 40, -10, 122, 4, 2, 0.2)

## One length of Nala's bridge: stones and trunks, flat on the water.
func _bridge_part(holder: Node, index: int, z: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Span%d" % index
	body.position = Vector3(0, 0, z)
	_add(holder, body)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(7.0, 1.0, 4.2)
	shape.position.y = 0.0
	_add(body, shape)
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = BoxMesh.new()
	deck.mesh.size = Vector3(7.0, 0.9, 4.1)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://assets/textures/real_rock_albedo.jpg")
	stone.normal_enabled = true
	stone.normal_texture = load("res://assets/textures/real_rock_normal.jpg")
	stone.albedo_color = Color(0.85, 0.76, 0.64)
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.3
	deck.mesh.material = stone
	_add(body, deck)
	# A low wall that cannot be seen, so that nobody steps off the side.
	for side: float in [-1.0, 1.0]:
		var rail := CollisionShape3D.new()
		rail.name = "Rail"
		rail.shape = BoxShape3D.new()
		rail.shape.size = Vector3(0.4, 1.8, 4.3)
		rail.position = Vector3(side * 3.6, 1.2, 0)
		_add(body, rail)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var rock: Node3D = load(PROP % ["rock_a", "rock_b"][(index + i) % 2]).instantiate()
			rock.name = "Edge"
			rock.position = Vector3(side * 3.7, 0.0, -1.0 + i * 2.0)
			rock.rotation.y = index * 1.7 + i
			rock.scale = Vector3.ONE * (0.34 + ((index + i) % 3) * 0.06)
			_add(body, rock)
	return body

func _build_chapter_6() -> void:
	chapter_number = 6
	rng.seed = 33
	noise.seed = 53
	hills = 2.6
	edge_start = 143.0
	_reset("Setu", 320.0)
	seas.append([Rect2(-200, -78, 400, 104), 5.0])
	flats.append([0.0, 118.0, 18.0, 1.2])
	flats.append([0.0, 72.0, 24.0, 1.0])      # the camp of the army
	flats.append([0.0, 36.0, 17.0, 0.7])      # the shore
	flats.append([0.0, -96.0, 30.0, 0.9])     # the beach of Lanka
	paths.append([PackedVector2Array([Vector2(0, 142), Vector2(6, 118), Vector2(-4, 96), Vector2(0, 72), Vector2(0, 26)]), 5.0])
	paths.append([PackedVector2Array([Vector2(0, -78), Vector2(0, -112)]), 5.0])
	sands.append([0.0, 36.0, 24.0])
	sands.append([0.0, -92.0, 24.0])
	_group("Places")
	_group("People")
	_cliffs([[-17, 112, 1.3], [23, 112, 1.3], [-22, 100, 1.1], [18, 98, 1.0]])
	# The camp, the city beyond the sea, and its wall.
	for item: Array in [[-18, 66], [20, 68], [-22, 82], [18, 86]]:
		_prop("hut", _ground(item[0], item[1]), item[0] * 0.1)
	for x: float in [-9.0, 9.0]:
		_prop("banner", _ground(x, 58))
		_prop("banner", _ground(x, 30))
	_fire(_ground(-10, 74) + Vector3.UP * 0.5, 1.0)
	_prop("firewood", _ground(-10, 74))
	_prop("gate", _ground(0, -122), 0.0, 1.0, true)
	_walls(-122, 7)
	_prop("palace", _ground(0, -142), 0.0, 1.0, true)
	for x: float in [-6.0, 6.0]:
		_fire(_ground(x, -117) + Vector3.UP * 3.0, 0.9)
	for at: Vector3 in [Vector3(0, 36, 20), Vector3(0, 72, 26), Vector3(0, -96, 24), Vector3(10, 52, 10)]:
		blocked.append([at.x, at.y, at.z])
	for i in 17:
		blocked.append([-56.0 + i * 7.0, -122.0, 7.0])
	blocked.append([0.0, 134.0, 9.0])
	_terrain("setu")
	_water(-0.8, Rect2(-160, -96, 320, 140), "water_sea")
	_mountains(70.0, Color(0.15, 0.20, 0.11), 71)
	var everywhere := Rect2(-148, -150, 296, 296)
	_trees({"tree_tall": 160, "tree_broad": 150, "tree_wide": 40, "tree_flower": 40}, everywhere, 5.5, 2.0)
	_rocks({"rock_a": 80, "rock_b": 50}, Rect2(-130, -130, 260, 260))
	_many("rock_c", _scatter(200, everywhere, 0.2, 0.0, 0.6, 1.7, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 0.6)
	_path_sides()
	_many("grass_tuft", _scatter(6000, Rect2(-100, 45, 200, 95), 0.1, 0.0, 0.35, 0.8), 14.0, "grass", 34.0, false)
	var sun := _light(Vector3(-34, 40, 0), Color(1.0, 0.86, 0.66), 1.75, {"top": Color(0.20, 0.40, 0.68), "horizon": Color(0.96, 0.80, 0.62), "clouds": 0.5}, Color(0.70, 0.70, 0.68), 0.0036, 1.0)
	var holder := _group("Bridge", world)
	var parts: Array[NodePath] = []
	for i in 24:
		var span := _bridge_part(holder, i, 24.0 - i * 4.3)
		parts.append(NodePath("../World/Bridge/Span%d" % i))
	var work := BridgeWork.new()
	work.name = "BridgeWork"
	work.pile = _ground(2.5, 35)
	work.start = Vector3(0, 0.6, 26)
	work.step = Vector3(0, 0, -4.3)
	work.parts = parts
	work.per_stone = 4
	_add(root, work)
	for item: Array in [["rock_a", 0, 0, 2.2], ["rock_b", 1.4, 0.6, 1.8], ["rock_a", -1.2, 1.0, 1.5]]:
		_rock(item[0], _ground(7.5 + item[1], 35 + item[2]) - Vector3.UP * 0.3, item[1], item[3])
	_place("pass", 2, 100, 7.0)
	_place("sea_shore", 0, 38, 7.0)
	_place("prayer", 0, 28, 4.0)
	_place("mid_sea", 0, -28, 5.0)
	_place("lanka_beach", 0, -90, 8.0)
	_actors_of_chapter_6()
	_marker("Spawn", 0, 138)
	_marker("Spawn_ch6_m02", 0, 46)
	_marker("Spawn_ch6_m03", 0, 44)
	_marker("Spawn_ch6_m04", 0, 50)
	_marker("Spawn_ch6_m05", 0, 38)
	_marker("Spawn_ch6_m06", 0, 34, 0.0, true)
	_finish_level(6, "ambience_forest", sun, "res://scenes/levels/chapter_6_setu.tscn")

func _actors_of_chapter_6() -> void:
	var march := _content("March", "ch6_m01", "", 0, 1)
	_host(march, 0, -9, 56, 8, 4, PI)
	_actor(march, "sugriva_march", "Sugriva", "sugriva", Vector2(3, 42), PI)
	var camp := _content("Camp", "ch6_m02", "ch6_m05")
	_host(camp, 40, -20, 56, 6, 3, PI)
	_host(camp, 70, 14, 56, 5, 3, PI)
	_actor(camp, "lakshmana", "Lakshmana", "lakshmana", Vector2(-3.4, 40), 2.8, 1.0, {"bow": true})
	_actor(camp, "nala", "Nala", "vanara", Vector2(-3, 31), 2.6, 1.1, {"hand": "mace"})
	_teller(camp, "sugriva", "Sugriva", "sugriva", Vector2(-6, 45), 2.2)
	_teller(camp, "hanuman", "Hanuman", "hanuman", Vector2(6, 45), -2.2, {"hand": "mace"})
	var welcome := _content("Welcome", "ch6_m02", "")
	_teller(welcome, "vibhishana", "Vibhishana", "sumantra", Vector2(0, 42), 0.0)
	var flying := _content("Arrival", "ch6_m02", "", 0, 0)
	_actor(flying, "vibhishana_air", "Vibhishana", "sumantra", Vector2(4, 20), 0.0, 1.0, {"clip": "Jump"}).walks = false
	var waiting := _content("Ocean", "ch6_m03", "", 1, 1)
	_actor(waiting, "rama_prays", "Rama", "rama", Vector2(0, 26), PI, 1.0, {"bow": true})
	var sea := _actor(waiting, "sagara_film", "Sagara", "sage", Vector2(0, 8), 0.0, 3.2)
	sea.visible = false
	var stones := _content("Stones", "ch6_m04", "")
	for i in 6:
		_item(stones, "rock_a", "boulder", "Lift the rock", _ground(-24 + i * 9.6, 50 + (i % 3) * 7.0), 0.8, i)
	for i in 4:
		_item(stones, "stump", "trunk", "Carry the trunk", _ground(-20 + i * 13.0, 80 + (i % 2) * 6.0), 1.0, i * 2.0)
	var crossing := _content("Crossing", "ch6_m06", "")
	for i in 14:
		var vanara := _person(crossing, "vanara_%d" % (100 + i), "Vanara", "vanara", Vector3((i % 3 - 1) * 2.2, 0.5, 14.0 - i * 6.0), PI, [], {"hand": "mace"} if i % 3 == 0 else {})
		vanara.size = 0.92 + 0.04 * (i % 4)
	_actor(crossing, "lakshmana_crosses", "Lakshmana", "lakshmana", Vector2(3, -90), PI, 1.0, {"bow": true})

# ------------------------------------------------------------------ Chapters 7 and 8

func _sena(parent: Node, at: Vector2, count: int, captains: Array = []) -> void:
	var node := Sena.new()
	node.name = "Sena"
	node.count = count
	node.captains = PackedStringArray(captains)
	node.position = _ground(at.x, at.y)
	_add(parent, node)

func _flight(mission: String, vimana: bool, islands: Array, carry := -1) -> void:
	var node := MissionFlight.new()
	node.name = "MissionFlight"
	node.mission_id = mission
	node.vimana = vimana
	node.carry_from_step = carry
	node.islands.assign(islands)
	_add(root, node)

func _build_chapter_7() -> void:
	chapter_number = 7
	rng.seed = 61
	noise.seed = 71
	hills = 2.0
	edge_start = 143.0
	_reset("WarOfLanka", 320.0)
	flats.append([0.0, 92.0, 26.0, 1.0])      # the camp of Rama
	flats.append([0.0, 36.0, 42.0, 0.8])      # the battlefield
	flats.append([0.0, -10.0, 34.0, 0.8])
	flats.append([0.0, -44.0, 18.0, 1.0])     # the gate
	flats.append([0.0, -82.0, 34.0, 1.0])     # the court of Ravana
	flats.append([-62.0, 22.0, 20.0, 1.0])    # Nikumbhila
	flats.append([100.0, 80.0, 22.0, 16.0])   # the mountain of herbs
	paths.append([PackedVector2Array([Vector2(0, 112), Vector2(0, 40), Vector2(0, -40), Vector2(0, -92)]), 5.0])
	paths.append([PackedVector2Array([Vector2(-4, 56), Vector2(-30, 40), Vector2(-60, 24)]), 4.0])
	sands.append([0.0, 36.0, 30.0])
	sands.append([0.0, -12.0, 26.0])
	sands.append([0.0, 92.0, 16.0])
	paved.append(Rect2(-18, -108, 36, 50))
	_group("Places")
	_group("People")
	_prop("gate", _ground(0, -40), 0.0, 1.0, true)
	_walls(-40, 8)
	_cliffs([[-78, -40, 1.5], [78, -40, 1.5], [-80, -68, 1.4], [80, -68, 1.4], [-76, -100, 1.5], [76, -100, 1.5], [-50, -130, 1.6], [50, -130, 1.6]])
	_prop("palace", _ground(0, -116), 0.0, 0.9, true)
	for item: Array in [["house_a", -30, -60, 1.0], ["house_b", 32, -62, -1.0], ["house_c", -40, -84, 1.4], ["house_d", 40, -88, -1.4], ["house_a", -34, -104, 0.6], ["house_b", 36, -108, -0.7]]:
		_prop(item[0], _ground(item[1], item[2]), item[3])
	for x: float in [-9.0, 9.0]:
		for z: float in [-56.0, -74.0, -94.0]:
			_prop("lamp_post", _ground(x, z))
			_fire(_ground(x, z) + Vector3.UP * 2.6, 0.45, z == -74.0)
		_prop("banner", _ground(x, -45))
		_prop("banner", _ground(x, 80))
		_prop("banner", _ground(x * 1.6, 98))
	for item: Array in [[-20, 90], [22, 92], [-24, 104], [20, 108]]:
		_prop("hut", _ground(item[0], item[1]), item[0] * 0.1)
	# What is left of broken chariots, and fires on the field.
	for item: Array in [[-22, 28, 0.6], [24, 8, 2.3], [-18, -14, 4.0], [27, 42, 1.2]]:
		_prop("chariot_broken", _ground(item[0], item[1]), item[2])
		_fire(_ground(item[0], item[1]) + Vector3.UP * 0.6, 1.3)
	_prop("fire_altar", _ground(-66, 18), 0.4, 1.3)
	_fire(_ground(-66, 18) + Vector3.UP * 1.2, 1.4)
	var grove: Array = []
	for i in 18:
		var angle := TAU * i / 18.0
		var at := Vector2(-62, 22) + Vector2(cos(angle), sin(angle)) * (17.0 + (i % 3) * 2.0)
		if at.x < -52:
			grove.append(Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * 1.1), _ground(at.x, at.y) - Vector3.UP * 0.1))
	_many("tree_wide", grove, 40.0)
	for at: Vector3 in [Vector3(0, 92, 30), Vector3(0, 36, 44), Vector3(0, -10, 36), Vector3(0, -82, 40), Vector3(-62, 22, 18), Vector3(100, 80, 18), Vector3(-30, 40, 10)]:
		blocked.append([at.x, at.y, at.z])
	for i in 25:
		blocked.append([-84.0 + i * 7.0, -40.0, 7.0])
	_terrain("war_of_lanka")
	_mountains(70.0, Color(0.16, 0.16, 0.12), 83)
	var everywhere := Rect2(-148, -150, 296, 296)
	_trees({"tree_tall": 130, "tree_broad": 140, "tree_wide": 30}, everywhere, 6.0, 2.2)
	_rocks({"rock_a": 90, "rock_b": 60}, Rect2(-130, -130, 260, 260))
	_many("rock_c", _scatter(260, everywhere, 0.2, 0.0, 0.6, 1.7, [], 0.2), 50.0, "", 60.0)
	_jungle(everywhere, 0.5)
	_many("grass_tuft", _scatter(4500, Rect2(-100, 50, 200, 90), 0.1, 0.0, 0.3, 0.7), 14.0, "grass", 34.0, false)
	for i in 14:
		var angle := TAU * i / 14.0
		_prop("rock_b", _ground(100 + cos(angle) * 17.0, 80 + sin(angle) * 17.0) - Vector3.UP * 0.6, angle * 3.0, 2.4)
	_motes(Vector3(0, 3, 20), Vector3(40, 3, 50), 130, Color(1, 0.55, 0.25, 0.7))
	_motes(Vector3(100, 19, 80), Vector3(12, 3, 12), 80, Color(0.6, 1.0, 0.7, 0.8))
	var sun := _light(Vector3(-20, -46, 0), Color(1.0, 0.70, 0.46), 1.75, {"top": Color(0.17, 0.20, 0.42), "horizon": Color(0.90, 0.52, 0.34), "clouds": 0.68}, Color(0.60, 0.45, 0.42), 0.0046, 1.05)
	_place("ravana_hall", 0, -76, 7.0)
	_place("camp", 0, 86, 9.0)
	_place("nikumbhila", -55, 23, 8.0)
	_place("herb_peak", 100, 80, 12.0)
	_flight("ch7_m04", false, [Vector3(100, 80, 14)], 3)
	_actors_of_chapter_7()
	_marker("Spawn", 0, 82)
	_marker("Spawn_ch7_m02", 0, 52, 0.0, true)
	_marker("Spawn_ch7_m03", 0, 14)
	_marker("Spawn_ch7_m04", 0, 82, 0.0, true)
	_marker("Spawn_ch7_m05", -34, 42, 1.0, true)
	_marker("Spawn_ch7_m06", 0, 24, 0.0, true)
	_finish_level(7, "ambience_forest", sun, "res://scenes/levels/chapter_7_war.tscn")

func _actors_of_chapter_7() -> void:
	var camp := _content("RamaCamp", "ch7_m01", "ch7_m03")
	_actor(camp, "rama_camp", "Rama", "rama", Vector2(0, 90), PI, 1.0, {"bow": true})
	_actor(camp, "lakshmana_camp", "Lakshmana", "lakshmana", Vector2(2.4, 90.6), PI, 1.0, {"bow": true})
	_actor(camp, "sugriva_camp", "Sugriva", "sugriva", Vector2(-2.6, 90.6), 2.8)
	_host(camp, 0, -15, 96, 5, 3, PI)
	_host(camp, 20, 6, 96, 5, 3, PI)
	var court := _content("Court", "ch7_m01", "", 0, 1)
	_teller(court, "ravana_throne", "Ravana", "ravana", Vector2(0, -92), 0.0).size = 1.4
	for i in 4:
		_actor(court, "hall_guard_%d" % i, "Demon", "demon" if i % 2 else "demon_archer", Vector2([-7.0, 7.0, -7.0, 7.0][i], [-88.0, -88.0, -80.0, -80.0][i]), [1.4, -1.4, 1.4, -1.4][i], 1.0, {"hand": "spear"})
	var seize := _content("Seize", "ch7_m01", "", 2, 2)
	_spawner(seize, _ground(0, -80), 6.0, [[_enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon"), _enemy("khara_demon")]])
	var army := _content("Army", "ch7_m02", "")
	_sena(army, Vector2(0, 46), 10, ["Sugriva", "Angada"])
	var ranks := _content("Ranks", "ch7_m02", "", 0, 0)
	var forest := _enemy("khara_demon")
	var archer := _enemy("demon_archer")
	_spawner(ranks, _ground(0, 6), 10.0, [[forest, forest, forest, forest, archer], [forest, archer, forest, forest, forest]])
	var gatekeeper := _content("Gatekeeper", "ch7_m02", "", 1, 1)
	_spawner(gatekeeper, _ground(0, -24), 1.0, [[_enemy("dhumraksha")]])
	var risen := _content("Risen", "ch7_m03", "", 0, 0)
	_actor(risen, "kumbhakarna_film", "Kumbhakarna", "viradha", Vector2(0, -44), 0.0, 3.0, {"hand": "mace"})
	var giant := _content("Giant", "ch7_m03", "", 1, 1)
	_spawner(giant, _ground(0, -18), 0.5, [[_enemy("kumbhakarna")]])
	var help := _content("Help", "ch7_m03", "")
	_sena(help, Vector2(0, 16), 8, ["Sugriva"])
	var fallen := _content("Fallen", "ch7_m04", "")
	_actor(fallen, "jambavan", "Jambavan", "jambavan", Vector2(0, 86), 0.0, 1.0, {"clip": "Sitting_Idle"})
	_actor(fallen, "lakshmana_fallen", "Lakshmana", "lakshmana", Vector2(-3, 88), 1.0, 1.0, {"clip": "Death01"}).walks = false
	for i in 9:
		_actor(fallen, "wounded_%d" % i, "Vanara", "vanara", Vector2(-12 + i * 3.0, 92.0 + (i % 3) * 3.0), i * 1.3, 0.95, {"clip": "Death01"}).walks = false
	var herbs := _content("Herbs", "ch7_m04", "", 2)
	for i in 4:
		_item(herbs, "bush_flower", "herb", "Gather the herb", _ground([93.0, 106.0, 101.0, 96.0][i], [77.0, 75.0, 87.0, 85.0][i]), 1.0, i)
	var side := _content("Nikumbhila", "ch7_m05", "")
	_actor(side, "vibhishana_guide", "Vibhishana", "sumantra", Vector2(-50, 30), 2.4)
	_actor(side, "hanuman_guide", "Hanuman", "hanuman", Vector2(-46, 27), 2.6, 1.0, {"hand": "mace"})
	var rite := _content("Rite", "ch7_m05", "", 0, 0)
	_actor(rite, "indrajit_rite", "Indrajit", "khara", Vector2(-64, 19), 1.4, 1.2, {"clip": "Sitting_Idle"})
	var wardens := _content("Wardens", "ch7_m05", "", 1, 1)
	_spawner(wardens, _ground(-58, 22), 6.0, [[forest, forest, forest], [forest, archer, forest]])
	var prince := _content("Prince", "ch7_m05", "", 2, 2)
	_spawner(prince, _ground(-64, 19), 0.5, [[_enemy("indrajit")]])
	var comes := _content("RavanaComes", "ch7_m06", "", 0, 0)
	_actor(comes, "ravana_film", "Ravana", "ravana", Vector2(0, -8), 0.0, 1.55)
	_actor(comes, "agastya", "Agastya", "sage", Vector2(0, 30), 0.0)
	var duel := _content("Duel", "ch7_m06", "", 1, 1)
	_spawner(duel, _ground(0, -10), 0.5, [[_enemy("ravana")]])
	var last := _content("LastArrow", "ch7_m06", "", 2, 2)
	_actor(last, "ravana_end", "Ravana", "ravana", Vector2(0, -8), 0.0, 1.55)
	var host := _content("WarHost", "ch7_m06", "")
	_sena(host, Vector2(0, 34), 8, ["Hanuman", "Sugriva"])
	var car: Node3D = load(PROP % "chariot").instantiate()
	car.name = "ChariotOfIndra"
	car.position = _ground(8, 30)
	car.rotation.y = PI
	_add(host, car)

func _build_chapter_8_shore() -> void:
	chapter_number = 8
	rng.seed = 19
	noise.seed = 37
	hills = 2.6
	edge_start = 143.0
	_reset("FarewellToLanka", 320.0)
	seas.append([Rect2(-200, -32, 400, 78), 5.0])
	flats.append([0.0, 86.0, 28.0, 1.0])
	flats.append([-32.0, -66.0, 22.0, 9.0])   # the hills of Kishkindha
	flats.append([20.0, -118.0, 22.0, 1.0])   # Panchavati
	paths.append([PackedVector2Array([Vector2(0, 112), Vector2(0, 52)]), 5.0])
	sands.append([0.0, 56.0, 18.0])
	_group("Places")
	_group("People")
	for x: float in [-10.0, 10.0]:
		_prop("banner", _ground(x, 76))
		_prop("banner", _ground(x, 96))
	_fire(_ground(0, 79) + Vector3.UP * 0.3, 1.6)
	_prop("pavilion", _ground(0, 108), PI, 1.6, true)
	_cliffs([[-50, -70, 1.6], [-20, -82, 1.3], [-46, -52, 1.2]])
	_prop("cave", _ground(-36, -72), 0.4, 1.0, true)
	_prop("hut", _ground(20, -122), 0.2, 1.3, true)
	_prop("fire_altar", _ground(24, -114), 0.3, 0.9)
	var great: Array = []
	for i in 5:
		great.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * 1.5), _ground(20 + cos(i * 1.26) * 16.0, -118 + sin(i * 1.26) * 14.0) - Vector3.UP * 0.4))
	_many("tree_wide", great, 60.0)
	var holder := _group("Bridge", world)
	for i in 21:
		_bridge_part(holder, i, 46.0 - i * 4.0)
	for at: Vector3 in [Vector3(0, 86, 32), Vector3(-32, -66, 20), Vector3(20, -118, 20)]:
		blocked.append([at.x, at.y, at.z])
	_terrain("farewell")
	_water(-0.8, Rect2(-160, -52, 320, 118), "water_sea")
	_mountains(70.0, Color(0.15, 0.21, 0.11), 97)
	var everywhere := Rect2(-148, -150, 296, 296)
	_trees({"tree_tall": 160, "tree_broad": 160, "tree_wide": 40, "tree_flower": 80}, everywhere, 5.5, 2.0)
	_rocks({"rock_a": 70, "rock_b": 40}, Rect2(-130, -130, 260, 260))
	_jungle(everywhere, 0.6)
	_many("grass_tuft", _scatter(4500, Rect2(-100, 50, 200, 90), 0.1, 0.0, 0.3, 0.7), 14.0, "grass", 34.0, false)
	_motes(Vector3(0, 4, 82), Vector3(20, 4, 20), 70, Color(1, 0.85, 0.5, 0.7))
	var sun := _light(Vector3(-30, 30, 0), Color(1.0, 0.84, 0.62), 1.7, {"top": Color(0.20, 0.38, 0.68), "horizon": Color(0.98, 0.78, 0.56), "clouds": 0.5}, Color(0.74, 0.68, 0.62), 0.0030, 1.05)
	_place("view_setu", 0, 0, 16.0)
	_place("view_hills", -28, -62, 18.0)
	_place("view_hut", 20, -114, 18.0)
	_flight("ch8_m02", true, [])
	var gathering := _content("Gathering", "ch8_m01", "")
	_teller(gathering, "vibhishana", "Vibhishana", "sumantra", Vector2(3, 72), 0.0)
	_actor(gathering, "lakshmana_farewell", "Lakshmana", "lakshmana", Vector2(-4, 83), 2.6, 1.0, {"bow": true})
	_actor(gathering, "hanuman_farewell", "Hanuman", "hanuman", Vector2(5, 84), -2.4)
	_host(gathering, 0, -18, 90, 5, 3, PI)
	_host(gathering, 20, 9, 90, 5, 3, PI)
	var reunion := _content("Reunion", "ch8_m01", "", 1, 1)
	_actor(reunion, "rama_reunion", "Rama", "rama", Vector2(-1.4, 82), PI, 1.0, {"bow": true})
	_actor(reunion, "sita_film", "Sita", "sita", Vector2(0, 70), 0.0)
	_actor(reunion, "agni_film", "Agni", "sage", Vector2(1.6, 78), 0.0, 1.5).visible = false
	var hills_folk := _content("HillFolk", "ch8_m02", "")
	_host(hills_folk, 40, -38, -66, 4, 3, 0.0)
	_marker("Spawn", 0, 90)
	_marker("Spawn_ch8_m02", 0, 58, 0.0, true)
	_finish_level(8, "ambience_forest", sun, "res://scenes/levels/chapter_8_shore.tscn")

func _build_chapter_8_ayodhya() -> void:
	chapter_number = 8
	rng.seed = 11
	noise.seed = 4
	hills = 0.7
	edge_start = 98.0
	var sun := _ayodhya()
	var people := root.get_node("People")
	_prop("hut", _ground(-58, 66), 1.2, 1.2)
	_fire(_ground(-54, 62) + Vector3.UP * 0.4, 0.8)
	var homecoming := _content("Homecoming", "ch8_m03", "")
	_teller(homecoming, "bharata", "Bharata", "bharata", Vector2(-50, 60), 1.9)
	var lamps := _content("Lamps", "ch8_m04", "")
	for i in 10:
		var at := Vector2(-4.2 if i % 2 == 0 else 4.2, 64.0 - (i / 2) * 18.0)
		var stone: Node3D = load(PROP % "lamp_stone").instantiate()
		stone.name = "LampStone"
		stone.position = _ground(at.x, at.y)
		_add(lamps, stone)
		var spot := BurnSpot.new()
		spot.name = "LampSpot"
		spot.target_id = &"diya"
		spot.gentle = true
		spot.radius = 2.4
		spot.position = _ground(at.x, at.y)
		_add(lamps, spot)
	var feast := _content("Feast", "ch8_m04", "end")
	for i in 16:
		var side := -1.0 if i % 2 else 1.0
		_person(feast, "joyful_%d" % i, "Citizen", "citizen_woman" if i % 3 else "citizen_man", Vector3(side * (8.0 + (i % 3)), 0, 60.0 - i * 5.0), -side * PI / 2, [], {"clip": "Idle_Talking"})
	var crown := _content("Coronation", "ch8_m05", "")
	_person(crown, "rama_king", "Rama", "rama_royal", Vector3(0, 1.34, -40), 0.0, [], {"clip": "Namaste"})
	_person(crown, "sita_queen", "Sita", "sita", Vector3(-1.3, 1.34, -40), 0.0, [], {"clip": "Namaste"})
	_person(crown, "vasishtha", "Vasishtha", "sage", Vector3(1.6, 1.34, -39.4), -1.2)
	_person(crown, "lakshmana_court", "Lakshmana", "lakshmana", Vector3(-3.4, 1.34, -39), 0.3, [], {"bow": true})
	_person(crown, "bharata_court", "Bharata", "bharata", Vector3(3.6, 1.34, -39), -0.3)
	_teller(crown, "hanuman", "Hanuman", "hanuman", Vector2(3.0, -27), 0.0)
	_host(crown, 0, -12, -28, 3, 3, PI)
	_marker("Spawn", -44, 62, 1.4)
	_marker("Spawn_ch8_m04", 0, 74, 0.0, true)
	_marker("Spawn_ch8_m05", 0, -22, 0.0, true)
	_finish_level(8, "ambience_city", sun, "res://scenes/levels/chapter_8_ayodhya.tscn")

# ------------------------------------------------------------------ Bal Kand (chapters 9 and 10)

func _build_chapter_9() -> void:
	chapter_number = 9
	var sun := _ayodhya()
	var people := root.get_node("People")
	for item: Array in [[80, 10, 0.0], [82, 15, 0.0], [83, 20, 0.0], [82, 25, 0.0], [80, 30, 0.0], [74, 8, 0.0], [74, 32, 0.0], [78, 20, 2.0]]:
		var target: ArcheryTarget = load("res://scenes/world/archery_target.tscn").instantiate()
		target.position = _ground(item[0], item[1])
		target.rotation.y = -PI / 2
		target.slide = item[2]
		var holder := root.get_node_or_null("Training") as MissionContent
		if holder == null:
			holder = _content("Training", "ch9_m03", "", 2)
		_add(holder, target)
	_place("palace_court", 0, -31, 5.0)
	_place("training_ground", 58, 20, 7.0)
	for item: Array in [["citizen_man", -11.5, 57, 0.4], ["citizen_woman", -10.6, 58.4, 3.4], ["citizen_man", 11, 44, 2.6], ["citizen_woman", 10, 45.6, -0.4], ["citizen_woman", -8.5, 12, 1.2], ["citizen_man", 9, 5, -1.2]]:
		_person(people, "citizen", "Citizen", item[0], Vector3(item[1], 0, item[2]), item[3], [], {"clip": "Idle_Talking"})
	_person(people, "court_guard_1", "Palace guard", "guard", Vector3(-6.4, 0, -33), 0, [], {"hand": "spear"})
	_person(people, "court_guard_2", "Palace guard", "guard", Vector3(6.4, 0, -33), 0, [], {"hand": "spear"})
	var yagna := _content("Yagna", "ch9_m01", "")
	var altar: Node3D = load(PROP % "fire_altar").instantiate()
	altar.name = "Altar"
	altar.position = Vector3(0, 1.34, -37)
	_add(yagna, altar)
	_person(yagna, "king_yagna", "King Dasharatha", "dasharatha", Vector3(1.4, 1.34, -40), -0.35, [], {"clip": "Namaste"})
	_person(yagna, "vasishtha_yagna", "Vasishtha", "sage", Vector3(-1.4, 1.34, -40), 0.3)
	_person(yagna, "rishyashringa", "Temple sage", "sage", Vector3(-3.4, 1.34, -37), 1.4, [], {"clip": "Namaste"})
	# The three queens stand by the sacred fire.
	_person(yagna, "kausalya", "Kausalya", "citizen_woman", Vector3(0.0, 1.34, -39.6), 0.0, [], {"clip": "Namaste"})
	_person(yagna, "kaikeyi_yagna", "Kaikeyi", "kaikeyi", Vector3(-2.7, 1.34, -38.4), 0.4)
	_person(yagna, "sumitra", "Sumitra", "citizen_woman", Vector3(2.7, 1.34, -38.4), -0.4, [], {"clip": "Namaste"})
	_nursery(_content("Birth", "ch9_m01", ""))
	var brothers := _content("Brothers", "ch9_m02", "")
	_teller(brothers, "lakshmana_young", "Lakshmana", "lakshmana", Vector2(3.5, 50), -1.4, {"bow": true})
	_teller(brothers, "bharata_young", "Bharata", "bharata", Vector2(-6, 30), 1.4)
	_teller(brothers, "shatrughna_young", "Shatrughna", "lakshmana", Vector2(6, 14), -1.4)
	var guru := _content("Guru", "ch9_m03", "")
	_teller(guru, "vasishtha_guru", "Vasishtha", "sage", Vector2(60, 27), 3.0)
	_lesson("AgniLesson", "ch9_m06", "agni", ["normal", "agni"], "vasishtha_agni", "Vasishtha", Color(0.55, 0.3, 0.1))
	_lesson("VarunaLesson", "ch9_m07", "varuna", ["normal", "agni", "varuna"], "vamadeva", "Vamadeva", Color(0.1, 0.3, 0.55))
	_lesson("VayuLesson", "ch9_m08", "vayu", ["normal", "agni", "varuna", "vayu"], "jabali", "Jabali", Color(0.15, 0.45, 0.35))
	var items := _content("Offerings", "ch9_m04", "")
	for at: Vector2 in [Vector2(-8.4, 53.5), Vector2(-43, 0), Vector2(47, 14)]:
		_scene(items, "res://scenes/world/flower_basket.tscn", Vector3(at.x, 0, at.y))
	for at: Vector2 in [Vector2(-71.5, 14), Vector2(-71.5, 27)]:
		_scene(items, "res://scenes/world/sarayu_pot.tscn", Vector3(at.x, 0, at.y))
	_person(_content("MinisterEvening", "ch9_m04", ""), "sumantra", "Sumantra", "sumantra", Vector3(-1.9, 0, 58.4), 0.45)
	var court := _content("Arrival", "ch9_m05", "")
	_person(court, "vishwamitra_court", "Vishwamitra", "sage", Vector3(0, 1.34, -37), PI)
	_person(court, "king_court", "King Dasharatha", "dasharatha", Vector3(1.4, 1.34, -40), -0.35)
	_person(court, "vasishtha_court", "Vasishtha", "sage", Vector3(-1.4, 1.34, -40), 0.3)
	_marker("Spawn", 0, 62)
	_marker("Spawn_ch9_m01", 0, -28, PI)
	_marker("Spawn_ch9_m02", 0, 64, 0.0, true)
	_marker("Spawn_ch9_m05", 0, -28, PI, true)
	_finish_level(9, "ambience_city", sun, "res://scenes/levels/chapter_9_ayodhya.tscn")

func _build_chapter_10() -> void:
	chapter_number = 10
	rng.seed = 47
	noise.seed = 33
	hills = 3.0
	edge_start = 118.0
	_reset("Siddhashrama", 280.0)
	flats.append([0.0, 96.0, 16.0, 0.4])      # the river bank
	flats.append([0.0, 46.0, 12.0, 0.2])
	flats.append([0.0, 6.0, 26.0, 0.2])       # the woods of Tataka
	flats.append([0.0, -58.0, 30.0, 0.6])     # Siddhashrama
	paths.append([PackedVector2Array([Vector2(0, 108), Vector2(2, 78)]), 4.0])
	paths.append([PackedVector2Array([Vector2(0, 52), Vector2(-4, 30), Vector2(0, 6)]), 4.0])
	paths.append([PackedVector2Array([Vector2(0, 0), Vector2(6, -22), Vector2(0, -44)]), 4.0])
	rivers.append([PackedVector2Array([Vector2(-150, 72), Vector2(-60, 62), Vector2(0, 65), Vector2(60, 60), Vector2(150, 70)]), 17.0, 1.0])
	sands.append([0.0, 6.0, 16.0])
	sands.append([0.0, -58.0, 14.0])
	_group("Places")
	_group("People")
	for item: Array in [[-17, -58, 1.4], [17, -62, -1.4], [-10, -78, 0.4], [11, -80, -0.4]]:
		_prop("hut", _ground(item[0], item[1]), item[2], 1.0, true)
	_prop("fire_altar", _ground(0, -62), 0.0, 1.3, true)
	_fire(_ground(0, -62) + Vector3.UP * 0.9, 0.9)
	for at: Vector3 in [Vector3(0, 96, 16), Vector3(0, 46, 12), Vector3(0, 6, 24), Vector3(0, -58, 28)]:
		blocked.append([at.x, at.y, at.z])
	_terrain("siddhashrama")
	_water(-0.55, Rect2(-150, 40, 300, 50))
	_mountains(64.0, Color(0.14, 0.22, 0.12), 57)
	var everywhere := Rect2(-132, -132, 264, 264)
	_trees({"tree_tall": 160, "tree_broad": 170, "tree_wide": 50, "tree_flower": 20}, everywhere, 6.0, 2.6)
	_rocks({"rock_a": 50, "rock_b": 30}, everywhere)
	_jungle(everywhere, 0.6)
	_grass(9000, Rect2(-60, -90, 120, 200))
	_motes(Vector3(0, 3, 6), Vector3(24, 3, 24), 90, Color(0.75, 0.85, 0.5, 0.6))
	var sun := _light(Vector3(-28, -60, 0), Color(1.0, 0.80, 0.58), 1.6, {"top": Color(0.16, 0.28, 0.48), "horizon": Color(0.82, 0.66, 0.48), "clouds": 0.55}, Color(0.55, 0.58, 0.45), 0.0052)
	_place("river_far", 0, 46, 6.0)
	_place("tataka_woods", 0, 18, 7.0)
	_place("siddhashrama", 0, -48, 8.0)
	var start := _content("RiverBank", "ch10_m01", "")
	_teller(start, "vishwamitra_start", "Vishwamitra", "sage", Vector2(0, 94), 0.0)
	_actor(start, "lakshmana_road", "Lakshmana", "lakshmana", Vector2(2.6, 97), -0.4, 1.0, {"bow": true})
	var woods := _content("Woods", "ch10_m02", "")
	_actor(woods, "vishwamitra_woods", "Vishwamitra", "sage", Vector2(-4, 24), 3.0)
	_actor(woods, "lakshmana_woods", "Lakshmana", "lakshmana", Vector2(4, 24), 3.0, 1.0, {"bow": true})
	var hunt := _content("Hunt", "ch10_m02", "", 1, 1)
	_spawner(hunt, _ground(0, -2), 0.5, [[_enemy("tataka")]])
	var gift := _content("Weapons", "ch10_m03", "")
	_teller(gift, "vishwamitra_weapons", "Vishwamitra", "sage", Vector2(0, 14), 0.0)
	_actor(gift, "lakshmana_weapons", "Lakshmana", "lakshmana", Vector2(3, 15), -0.5, 1.0, {"bow": true})
	var vigil := _content("Vigil", "ch10_m04", "end")
	_actor(vigil, "vishwamitra_vigil", "Vishwamitra", "sage", Vector2(0, -65), 0.0, 1.0, {"clip": "Sitting_Idle"})
	_actor(vigil, "lakshmana_vigil", "Lakshmana", "lakshmana", Vector2(5, -57), 0.0, 1.0, {"bow": true})
	var lamps := _content("Lamps", "ch10_m04", "end")
	for i in 6:
		var angle := TAU * i / 6.0 + 0.5
		var at := Vector2(cos(angle) * 10.0, -60.0 + sin(angle) * 10.0)
		var stone: Node3D = load(PROP % "lamp_stone").instantiate()
		stone.name = "LampStone"
		stone.position = _ground(at.x, at.y)
		_add(lamps, stone)
		var spot := BurnSpot.new()
		spot.name = "LampSpot"
		spot.target_id = &"diya"
		spot.gentle = true
		spot.radius = 2.4
		spot.position = _ground(at.x, at.y)
		_add(lamps, spot)
	var raid := _content("Raid", "ch10_m04", "", 1, 1)
	var demon := _enemy("khara_demon")
	_spawner(raid, _ground(0, -36), 9.0, [[demon, demon, demon, demon], [demon, demon, demon, demon]])
	var sky := _content("Sky", "ch10_m05", "", 0, 0)
	_actor(sky, "maricha_film", "Maricha", "demon", Vector2(0, -90), 0.0, 2.0)
	var last := _content("Subahu", "ch10_m05", "", 1, 1)
	_spawner(last, _ground(0, -40), 0.5, [[_enemy("subahu")]])
	_marker("Spawn", 0, 102)
	_marker("Spawn_ch10_m02", 0, 42)
	_marker("Spawn_ch10_m03", 0, 22)
	_marker("Spawn_ch10_m04", 0, -46, 0.0, true)
	_marker("Spawn_ch10_m05", 0, -50, 0.0, true)
	_finish_level(10, "ambience_forest", sun, "res://scenes/levels/chapter_10_forest.tscn")

# ------------------------------------------------------------------ Bal Kand (chapters 11 and 12)

func _lamp_ring(parent: Node, centre: Vector2, radius: float, count: int) -> void:
	for i in count:
		var angle := TAU * i / count + 0.5
		var at := centre + Vector2(cos(angle), sin(angle)) * radius
		var stone: Node3D = load(PROP % "lamp_stone").instantiate()
		stone.name = "LampStone"
		stone.position = _ground(at.x, at.y)
		_add(parent, stone)
		var spot := BurnSpot.new()
		spot.name = "LampSpot"
		spot.target_id = &"diya"
		spot.gentle = true
		spot.radius = 2.4
		spot.position = _ground(at.x, at.y)
		_add(parent, spot)

func _baskets(parent: Node, places: Array) -> void:
	for at: Vector2 in places:
		_scene(parent, "res://scenes/world/flower_basket.tscn", _ground(at.x, at.y))

func _build_chapter_11() -> void:
	chapter_number = 11
	rng.seed = 61
	noise.seed = 19
	hills = 2.4
	edge_start = 118.0
	_reset("MithilaRoad", 280.0)
	flats.append([0.0, 92.0, 16.0, 0.3])      # where the journey starts
	flats.append([0.0, 66.0, 16.0, 0.2])      # the bank of the Ganga
	flats.append([0.0, 0.0, 26.0, 0.3])       # the ashram of Gautama
	flats.append([0.0, -74.0, 28.0, 0.2])     # before Mithila
	paths.append([PackedVector2Array([Vector2(0, 108), Vector2(1, 68)]), 4.0])
	paths.append([PackedVector2Array([Vector2(0, 36), Vector2(4, 18), Vector2(0, 2)]), 4.0])
	paths.append([PackedVector2Array([Vector2(0, -8), Vector2(-5, -36), Vector2(0, -74), Vector2(0, -100)]), 5.0])
	rivers.append([PackedVector2Array([Vector2(-150, 46), Vector2(-60, 56), Vector2(0, 50), Vector2(60, 55), Vector2(150, 44)]), 20.0, 1.0])
	sands.append([0.0, 2.0, 15.0])
	sands.append([0.0, -74.0, 12.0])
	_group("Places")
	_group("People")
	for item: Array in [[-13, -4, 1.3], [13, -6, -1.3], [-9, -16, 0.4]]:
		_prop("hut", _ground(item[0], item[1]), item[2], 1.0, true)
	_prop("fire_altar", _ground(0, -9), 0.0, 1.0, true)
	_prop("gate", _ground(0, -86), 0.0, 1.0, true)
	for i in 8:
		for side: float in [-1.0, 1.0]:
			_prop("wall", _ground(side * (10.4 + i * 8.0), -86))
	for side: float in [-1.0, 1.0]:
		_prop("banner", _ground(side * 8.0, -78), 0.0)
		_prop("lamp_post", _ground(side * 6.0, -68))
	_prop("temple", _ground(-28, -112), 0.0, 1.0, true)
	for at: Vector3 in [Vector3(0, 92, 14), Vector3(0, 66, 14), Vector3(0, 0, 24), Vector3(0, -76, 26)]:
		blocked.append([at.x, at.y, at.z])
	_terrain("mithila_road")
	_water(-0.55, Rect2(-150, 24, 300, 54))
	_mountains(64.0, Color(0.18, 0.27, 0.15), 71)
	var everywhere := Rect2(-132, -132, 264, 264)
	_trees({"tree_tall": 90, "tree_broad": 150, "tree_wide": 60, "tree_flower": 60}, everywhere, 6.0, 2.6)
	_rocks({"rock_a": 40, "rock_b": 30}, everywhere)
	_many("bush_flower", _scatter(80, Rect2(-50, -60, 100, 160), 1.2, 2.0, 0.6, 1.1), 40.0, "", 90.0)
	_grass(9000, Rect2(-60, -80, 120, 185))
	_motes(Vector3(0, 3, 0), Vector3(22, 3, 22), 80, Color(1.0, 0.85, 0.45, 0.6))
	var sun := _light(Vector3(-36, -110, 0), Color(1.0, 0.87, 0.68), 1.6, {"top": Color(0.20, 0.40, 0.66), "horizon": Color(0.92, 0.80, 0.62), "clouds": 0.45}, Color(0.74, 0.76, 0.62), 0.0028)
	_place("ganga_bank", 0, 70, 7.0)
	_place("gautama_ashram", 0, 9, 7.0)
	_place("mithila_gate", 0, -68, 8.0)
	var road := _content("Road", "ch11_m01", "")
	_teller(road, "vishwamitra_road", "Vishwamitra", "sage", Vector2(0, 92), 0.0)
	_actor(road, "lakshmana_road", "Lakshmana", "lakshmana", Vector2(2.6, 95), -0.4, 1.0, {"bow": true})
	var bank := _content("Bank", "ch11_m02", "")
	_teller(bank, "vishwamitra_ganga", "Vishwamitra", "sage", Vector2(-3, 69), 0.3)
	_actor(bank, "lakshmana_bank", "Lakshmana", "lakshmana", Vector2(3, 71), -0.5, 1.0, {"bow": true})
	var flowers := _content("GangaFlowers", "ch11_m02", "", 2)
	_baskets(flowers, [Vector2(-16, 70), Vector2(14, 73), Vector2(-9, 80), Vector2(22, 68)])
	var ashram := _content("AshramParty", "ch11_m03", "")
	_actor(ashram, "vishwamitra_ashram", "Vishwamitra", "sage", Vector2(-3.5, 11), 0.3)
	_actor(ashram, "lakshmana_ashram", "Lakshmana", "lakshmana", Vector2(3.5, 12), -0.4, 1.0, {"bow": true})
	var lamps := _content("AshramLamps", "ch11_m03", "ch11_m04")
	_lamp_ring(lamps, Vector2(0, 1), 8.0, 5)
	var freeing := _content("Freeing", "ch11_m04", "", 0, 0)
	_actor(freeing, "ahalya_film", "Ahalya", "citizen_woman", Vector2(0, 0), 0.0).visible = false
	_actor(freeing, "rama_ashram", "Rama", "rama_royal", Vector2(-0.7, 2.6), PI, 1.0, {"bow": true})
	_actor(freeing, "lakshmana_film", "Lakshmana", "lakshmana", Vector2(0.8, 2.7), PI, 1.0, {"bow": true})
	var freed := _content("Freed", "ch11_m04", "", 1)
	_teller(freed, "ahalya", "Ahalya", "citizen_woman", Vector2(0, 0), 0.0, {"clip": "Namaste"})
	_teller(freed, "gautama", "Gautama", "sage", Vector2(3.4, -1.5), -0.6)
	var gate := _content("Welcome", "ch11_m05", "")
	_teller(gate, "janaka_gate", "King Janaka", "sumantra", Vector2(0, -74), 0.0, {"clip": "Namaste"})
	_actor(gate, "vishwamitra_gate", "Vishwamitra", "sage", Vector2(-3, -70), PI)
	_actor(gate, "lakshmana_gate", "Lakshmana", "lakshmana", Vector2(3, -69), PI, 1.0, {"bow": true})
	_person(gate, "mithila_guard_1", "Palace guard", "guard", _ground(-6, -82), 0, [], {"hand": "spear"})
	_person(gate, "mithila_guard_2", "Palace guard", "guard", _ground(6, -82), 0, [], {"hand": "spear"})
	_marker("Spawn", 0, 101)
	_marker("Spawn_ch11_m02", 0, 74)
	_marker("Spawn_ch11_m03", 0, 33)
	_marker("Spawn_ch11_m04", 0, 14, 0.0, true)
	_marker("Spawn_ch11_m05", 0, -40)
	_finish_level(11, "ambience_forest", sun, "res://scenes/levels/chapter_11_road.tscn")

## A curve of gold: one piece of the great bow, from one end of it to another.
func _bow_part(parent: Node3D, name: String, from: float, to: float) -> Node3D:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.86, 0.62, 0.2)
	gold.metallic = 0.85
	gold.roughness = 0.3
	var part := Node3D.new()
	part.name = name
	_add(parent, part)
	var steps := 14
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		var p := Vector3(a * 2.8, 0.75 * (1.0 - a * a), 0)
		var q := Vector3(b * 2.8, 0.75 * (1.0 - b * b), 0)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.13 - absf(b) * 0.07
		mesh.bottom_radius = 0.13 - absf(a) * 0.07
		mesh.height = p.distance_to(q) * 1.08
		mesh.radial_segments = 8
		mesh.material = gold
		var piece := MeshInstance3D.new()
		piece.name = "Piece"
		piece.mesh = mesh
		piece.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) * 0.5)
		_add(part, piece)
	return part

func _bow_chest(parent: Node) -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.17, 0.16)
	iron.metallic = 0.6
	iron.roughness = 0.55
	var mesh := BoxMesh.new()
	mesh.size = Vector3(6.4, 0.9, 1.4)
	mesh.material = iron
	var chest := MeshInstance3D.new()
	chest.name = "Chest"
	chest.mesh = mesh
	chest.position = _ground(0, -26) + Vector3.UP * 0.55
	_add(parent, chest)
	var body := StaticBody3D.new()
	body.name = "ChestBody"
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = mesh.size
	shape.shape = box
	body.position = chest.position
	_add(parent, body)
	_add(body, shape)

func _build_chapter_12() -> void:
	chapter_number = 12
	var sun := _ayodhya()
	var people := root.get_node("People")
	for z: float in [62, 38, 14, -12, -30]:
		for side: float in [-1.0, 1.0]:
			_prop("banner", Vector3(side * 8.6, 0, z), side * 0.3)
	for item: Array in [["citizen_man", -11.5, 57, 0.4], ["citizen_woman", -10.6, 58.4, 3.4], ["citizen_man", 11, 44, 2.6], ["citizen_woman", 10, 45.6, -0.4], ["citizen_woman", -8.5, 12, 1.2], ["citizen_man", 9, 5, -1.2], ["bharata", -13, -25, 1.2], ["citizen_man", 13, -22, -1.4]]:
		_person(people, "citizen", "Citizen", item[0], Vector3(item[1], 0, item[2]), item[3], [], {"clip": "Idle_Talking"})
	_person(people, "court_guard_1", "Palace guard", "guard", Vector3(-6.4, 0, -33), 0, [], {"hand": "spear"})
	_person(people, "court_guard_2", "Palace guard", "guard", Vector3(6.4, 0, -33), 0, [], {"hand": "spear"})
	_place("janaka_court", 0, -30, 5.0)
	_place("bow_place", 0, -22.5, 3.0)
	var street := _content("Street", "ch12_m01", "")
	_teller(street, "mithila_flowers", "Flower seller", "citizen_woman", Vector2(-6.7, 50), PI / 2)
	_teller(street, "mithila_elder", "Old man", "citizen_man", Vector2(6.5, 24), -PI / 2)
	var court := _content("Court", "ch12_m02", "")
	_teller(court, "janaka_court_talk", "King Janaka", "sumantra", Vector2(0, -28), 0.0)
	# The same three on the pavilion, for the king's story.
	var vow := _content("Vow", "ch12_m02", "", 1)
	_person(vow, "janaka_vow", "King Janaka", "sumantra", Vector3(1.4, 1.34, -40), -0.35)
	_person(vow, "vishwamitra_vow", "Vishwamitra", "sage", Vector3(-1.4, 1.34, -40), 0.3)
	var flowers := _content("BowFlowers", "ch12_m03", "")
	_baskets(flowers, [Vector2(-8.4, 2), Vector2(9, 14), Vector2(30, 20)])
	var lamps := _content("BowLamps", "ch12_m03", "ch12_m04")
	_lamp_ring(lamps, Vector2(0, -26), 6.5, 6)
	var bow := _content("GreatBow", "ch12_m03", "ch12_m04")
	_bow_chest(bow)
	var whole := _bow_part(bow, "BowWhole", -1.0, 1.0)
	whole.position = _ground(0, -26) + Vector3.UP * 1.1
	var cord := CylinderMesh.new()
	cord.top_radius = 0.02
	cord.bottom_radius = 0.02
	cord.height = 5.6
	var string := MeshInstance3D.new()
	string.name = "String"
	string.mesh = cord
	string.rotation.z = PI / 2
	_add(whole, string)
	var broken := Node3D.new()
	broken.name = "BowBroken"
	broken.position = whole.position
	broken.visible = false
	_add(bow, broken)
	var left := _bow_part(broken, "Left", -1.0, -0.08)
	left.position = Vector3(-0.5, -0.1, 0.25)
	left.rotation.z = 0.5
	var right := _bow_part(broken, "Right", 0.08, 1.0)
	right.position = Vector3(0.5, -0.1, -0.25)
	right.rotation.z = -0.5
	var watch := _content("BowWatch", "ch12_m04", "")
	_actor(watch, "janaka_bow", "King Janaka", "sumantra", Vector2(3.0, -25), -0.9)
	_actor(watch, "vishwamitra_bow", "Vishwamitra", "sage", Vector2(-3.4, -25), 0.9)
	_actor(watch, "lakshmana_bow", "Lakshmana", "lakshmana", Vector2(-4.4, -23), 1.2, 1.0, {"bow": true})
	var lifting := _content("Lifting", "ch12_m04", "", 1)
	_actor(lifting, "rama_bow", "Rama", "rama_royal", Vector2(0, -24.6), PI)
	var guests := _content("Guests", "ch12_m05", "")
	_teller(guests, "dasharatha_mithila", "King Dasharatha", "dasharatha", Vector2(-4, -18), 0.5)
	_actor(guests, "bharata_guest", "Bharata", "bharata", Vector2(-6.2, -19), 0.7)
	_actor(guests, "shatrughna_guest", "Shatrughna", "lakshmana", Vector2(-7.8, -17.5), 0.9)
	_teller(guests, "sita_mithila", "Sita", "sita", Vector2(5, -28), -0.6, {"clip": "Namaste"})
	var garlands := _content("Garlands", "ch12_m05", "")
	_baskets(garlands, [Vector2(-9, 40), Vector2(8.5, 30), Vector2(-20, 20), Vector2(24, -8)])
	var wedding := _content("Wedding", "ch12_m05", "", 3)
	_person(wedding, "janaka_wed", "King Janaka", "sumantra", Vector3(1.4, 1.34, -40), -0.35)
	_person(wedding, "vasishtha_wed", "Vasishtha", "sage", Vector3(-1.4, 1.34, -40), 0.3)
	_person(wedding, "rama_wed", "Rama", "rama_royal", Vector3(-0.55, 1.34, -37.4), 0.15, [], {"clip": "Namaste"})
	_person(wedding, "sita_wed", "Sita", "sita", Vector3(0.55, 1.34, -37.4), -0.15, [], {"clip": "Namaste"})
	var x := 2.1
	for pair: Array in [["lakshmana", "Urmila"], ["bharata", "Mandavi"], ["lakshmana", "Shrutakirti"]]:
		var side := -1.0 if pair[1] == "Mandavi" else 1.0
		var at := side * (x if pair[1] != "Shrutakirti" else 3.9)
		_person(wedding, "groom", pair[0].capitalize(), pair[0], Vector3(at, 1.34, -37.8), 0.0)
		_person(wedding, "bride", pair[1], "citizen_woman", Vector3(at + 0.8 * side, 1.34, -37.8), 0.0, [], {"clip": "Namaste"})
	_marker("Spawn", 0, 62)
	_marker("Spawn_ch12_m02", 0, -16, 0.0)
	_marker("Spawn_ch12_m03", 0, -8, 0.0, true)
	_marker("Spawn_ch12_m04", 0, -14, 0.0, true)
	_marker("Spawn_ch12_m05", 0, -12, 0.0, true)
	_finish_level(12, "ambience_city", sun, "res://scenes/levels/chapter_12_mithila.tscn")

## Four cradles, shown by the birth film. Rama's is in the middle.
func _nursery(parent: Node) -> void:
	var nursery := Node3D.new()
	nursery.name = "Nursery"
	nursery.visible = false
	_add(parent, nursery)
	var fair := Color(0.78, 0.52, 0.36)
	_cradle(nursery, Vector3(0.0, 1.34, -37.3), Color(0.46, 0.45, 0.60), Color(0.96, 0.74, 0.12))
	_cradle(nursery, Vector3(-1.7, 1.34, -37.6), fair, Color(0.80, 0.16, 0.12))
	_cradle(nursery, Vector3(1.7, 1.34, -37.6), fair, Color(0.14, 0.50, 0.24))
	_cradle(nursery, Vector3(3.0, 1.34, -37.2), fair, Color(0.62, 0.20, 0.50))

func _shape(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, turn := Vector3.ZERO, shine := 0.0) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = shine
	paint.roughness = 0.75 - shine * 0.5
	var piece := MeshInstance3D.new()
	piece.name = "Piece"
	piece.mesh = mesh
	piece.material_override = paint
	piece.position = at
	piece.rotation = turn
	_add(parent, piece)

func _ball(radius: float, height := 0.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	return mesh

func _cradle(parent: Node3D, at: Vector3, skin: Color, cloth: Color) -> void:
	var cradle := Node3D.new()
	cradle.name = "Cradle"
	cradle.position = at
	cradle.rotation.y = PI / 2 # Head to the west, so the film sees his face.
	_add(parent, cradle)
	var wood := Color(0.36, 0.20, 0.10)
	var gold := Color(0.90, 0.68, 0.22)
	for side: float in [-1.0, 1.0]:
		var post := CylinderMesh.new()
		post.top_radius = 0.035
		post.bottom_radius = 0.05
		post.height = 0.62
		_shape(cradle, post, gold, Vector3(0, 0.31, side * 0.52), Vector3.ZERO, 0.8)
		var rail := BoxMesh.new()
		rail.size = Vector3(0.05, 0.16, 0.96)
		_shape(cradle, rail, wood, Vector3(side * 0.27, 0.52, 0))
		var end := BoxMesh.new()
		end.size = Vector3(0.59, 0.2, 0.05)
		_shape(cradle, end, wood, Vector3(0, 0.54, side * 0.49))
		_shape(cradle, _ball(0.05), gold, Vector3(0, 0.66, side * 0.52), Vector3.ZERO, 0.8)
	var bed := BoxMesh.new()
	bed.size = Vector3(0.52, 0.08, 0.94)
	_shape(cradle, bed, Color(0.93, 0.89, 0.80), Vector3(0, 0.47, 0))
	# The child lies on his back, head to the north, wrapped to the chest.
	var wrap := CapsuleMesh.new()
	wrap.radius = 0.14
	wrap.height = 0.56
	_shape(cradle, wrap, cloth, Vector3(0, 0.60, 0.11), Vector3(PI / 2, 0, 0))
	_shape(cradle, _ball(0.17, 0.10), Color(0.95, 0.92, 0.86), Vector3(0, 0.53, -0.28)) # pillow
	_shape(cradle, _ball(0.12), skin, Vector3(0, 0.64, -0.24))
	_shape(cradle, _ball(0.123, 0.14), Color(0.07, 0.05, 0.04), Vector3(0, 0.650, -0.30))
	var lid := BoxMesh.new() # closed eyes: the child sleeps
	lid.size = Vector3(0.030, 0.005, 0.007)
	for side: float in [-1.0, 1.0]:
		_shape(cradle, lid, Color(0.10, 0.06, 0.05), Vector3(side * 0.040, 0.756, -0.232))
		_shape(cradle, _ball(0.032), skin, Vector3(side * 0.075, 0.73, -0.04)) # hands
	_shape(cradle, _ball(0.016, 0.012), skin.darkened(0.12), Vector3(0, 0.762, -0.205))
	_shape(cradle, _ball(0.018, 0.008), skin.lerp(Color(0.75, 0.20, 0.18), 0.6), Vector3(0, 0.750, -0.170))
	var mark := BoxMesh.new()
	mark.size = Vector3(0.010, 0.006, 0.040)
	_shape(cradle, mark, Color(0.85, 0.12, 0.08), Vector3(0, 0.752, -0.275))

## A rishi, three targets to the east, and the rope to shoot from behind.
func _lesson(name: String, mission: String, kind: String, choice: Array, who: String, shown: String, mark: Color) -> void:
	var content := _content(name, mission, "")
	_person(content, who, shown, "sage", _ground(60, 25.5), -PI / 2, [], {"bow": true})
	var lesson := AstraChallenge.new()
	lesson.name = "Challenge"
	lesson.mission_id = mission
	lesson.arrow_id = StringName(kind)
	lesson.choice = PackedStringArray(choice)
	_add(content, lesson)
	var number := 0
	for at: Vector2 in [Vector2(74, 13), Vector2(77, 20), Vector2(74, 27)]:
		var target := AstraTarget.new()
		number += 1
		target.name = "Target%d" % number
		target.kind = kind
		target.target_id = StringName("astra_" + kind)
		target.position = _ground(at.x, at.y) + Vector3(0, 1.9, 0)
		_add(lesson, target)
	var rope := BoxMesh.new()
	rope.size = Vector3(0.12, 0.08, 20.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = mark
	var line := MeshInstance3D.new()
	line.name = "Rope"
	line.mesh = rope
	line.material_override = paint
	line.position = _ground(64.2, 20) + Vector3(0, 0.06, 0)
	_add(content, line)
	var spot := Marker3D.new()
	spot.name = "Spawn_" + mission
	spot.position = _ground(58, 20)
	spot.rotation.y = -PI / 2
	spot.add_to_group("teleport", true)
	_add(root, spot)
