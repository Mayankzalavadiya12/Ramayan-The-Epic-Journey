extends SceneTree
## Makes assets/crowd/*.res from the game's own characters and animations:
##   godot --headless --path . -s res://tools/bake_crowd.gd

const MOST_POINTS := 1500
const CLIPS := {
	"idle": ["Sword_Idle", 0.0, 1.0, 4], "run": ["Jog_Fwd", 0.0, 1.0, 8],
	"attack": ["Sword_Attack", 0.0, 1.0, 12], "block": ["Sword_Idle", 0.3, 0.3, 1],
	"hit": ["Hit_Chest", 0.0, 1.0, 4], "fall": ["Death01", 0.0, 1.0, 9],
}
const BOW_CLIPS := {
	"idle": ["Idle", 0.0, 1.0, 4], "run": ["Jog_Fwd", 0.0, 1.0, 8],
	"attack": ["Bow_Draw", 0.0, 1.0, 6], "block": ["Bow_Aim", 0.0, 0.0, 1],
	"release": ["Bow_Release", 0.0, 1.0, 4],
	"hit": ["Hit_Chest", 0.0, 1.0, 4], "fall": ["Death01", 0.0, 1.0, 9],
}

var _done := false

func _process(_delta: float) -> bool:
	if not _done:
		_done = true
		DirAccess.make_dir_recursive_absolute("res://assets/crowd")
		_bake("vanara", "vanara", "mace", CLIPS)
		_bake("rakshasa", "demon", "mace", CLIPS)
		_bake("rakshasa_archer", "demon_archer", "bow", BOW_CLIPS)
	return true

func _bake(out: String, model: String, weapon: String, clips: Dictionary) -> void:
	var body: Node3D = load("res://assets/characters/%s.glb" % model).instantiate()
	root.add_child(body)
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var player := AnimationPlayer.new()
	body.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library(&"", HumanoidModel._shared_library())

	# Every point of the character, with its colour and the bones it follows.
	var source := [] # [position, normal, colour, bones, weights]
	var faces := PackedInt32Array()
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var skin := node.skin
		var binds: Array[int] = []
		var poses: Array[Transform3D] = []
		for i in skin.get_bind_count():
			var bone := skin.get_bind_bone(i)
			if bone < 0:
				bone = skeleton.find_bone(skin.get_bind_name(i))
			binds.append(bone)
			poses.append(skin.get_bind_pose(i))
		for surface in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(surface) as ShaderMaterial
			var kind := material.resource_path.get_file().get_basename() if material else ""
			if kind.begins_with("eye") or kind.begins_with("lash") or kind.begins_with("brow"):
				continue # Too small to be seen on a warrior in a crowd.
			var data := node.mesh.surface_get_arrays(surface)
			var places: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var per := (data[Mesh.ARRAY_BONES] as PackedInt32Array).size() / places.size()
			var colour := _colours(material, data, places.size())
			var first := source.size()
			for v in places.size():
				var bones := []
				var weights := []
				for k in per:
					var weight: float = data[Mesh.ARRAY_WEIGHTS][v * per + k]
					if weight > 0.001:
						var bind: int = data[Mesh.ARRAY_BONES][v * per + k]
						bones.append([binds[bind], poses[bind]])
						weights.append(weight)
				source.append([places[v], facing[v], colour[v], bones, weights])
			for index: int in data[Mesh.ARRAY_INDEX]:
				faces.append(first + index)

	# Fewer points: all that fall in one small box, on one bone, become one.
	var cell := 0.035
	var points := []
	var triangles := PackedInt32Array()
	while true:
		points.clear()
		triangles.clear()
		var boxes := {}
		var place := PackedInt32Array()
		var counts := PackedInt32Array()
		for p: Array in source:
			var main: int = -1
			var most := 0.0
			for k in p[3].size():
				if p[4][k] > most:
					most = p[4][k]
					main = p[3][k][0]
			var key := [Vector3i((p[0] / cell).floor()), main]
			if not boxes.has(key):
				boxes[key] = points.size()
				points.append(p.duplicate())
				counts.append(1)
			else:
				var at: int = boxes[key]
				counts[at] += 1
				var share := 1.0 / counts[at]
				points[at][0] = points[at][0].lerp(p[0], share)
				points[at][2] = (points[at][2] as Color).lerp(p[2], share)
				points[at][1] += p[1]
			place.append(boxes[key])
		var seen := {}
		for i in range(0, faces.size(), 3):
			var a := place[faces[i]]
			var b := place[faces[i + 1]]
			var c := place[faces[i + 2]]
			if a == b or b == c or a == c:
				continue
			var sorted := [a, b, c]
			sorted.sort()
			if not seen.has(sorted):
				seen[sorted] = true
				triangles.append_array([a, b, c])
		if points.size() <= MOST_POINTS:
			break
		cell *= 1.12
	_add_weapon(weapon, skeleton, points, triangles)

	var total := 0
	for clip: Array in clips.values():
		total += clip[3]
	var positions := Image.create_empty(points.size(), total, false, Image.FORMAT_RGBAH)
	var normals := Image.create_empty(points.size(), total, false, Image.FORMAT_RGBAH)
	var outer := Transform3D.IDENTITY
	var step: Node = skeleton
	while step != body:
		outer = (step as Node3D).transform * outer
		step = step.get_parent()
	var frames := {}
	var row := 0
	for name: String in clips:
		var clip: Array = clips[name]
		frames[name] = Vector2i(row, clip[3])
		var length := player.get_animation(clip[0]).length
		for f in clip[3]:
			var part: float = clip[1]
			if clip[3] > 1:
				# A movement that repeats does not show its first pose twice.
				var last: int = clip[3] if name in ["idle", "run"] else clip[3] - 1
				part = lerpf(clip[1], clip[2], float(f) / last)
			player.play(clip[0])
			player.seek(part * length, true)
			var bones: Array[Transform3D] = []
			for b in skeleton.get_bone_count():
				bones.append(skeleton.get_bone_global_pose(b))
			for v in points.size():
				var p: Array = points[v]
				var at := Vector3.ZERO
				var way := Vector3.ZERO
				var sum := 0.0
				for k in p[3].size():
					var move: Transform3D = bones[p[3][k][0]] * (p[3][k][1] as Transform3D)
					at += (move * (p[0] as Vector3)) * p[4][k]
					way += (move.basis * (p[1] as Vector3)) * p[4][k]
					sum += p[4][k]
				at = outer * (at / maxf(sum, 0.001))
				way = (outer.basis * way).normalized()
				positions.set_pixel(v, row, Color(at.x, at.y, at.z, 1))
				normals.set_pixel(v, row, Color(way.x, way.y, way.z, 0))
			row += 1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var rest := PackedVector3Array()
	var colours := PackedColorArray()
	var up := PackedVector3Array()
	for v in points.size():
		var first := positions.get_pixel(v, 0)
		rest.append(Vector3(first.r, first.g, first.b))
		colours.append(points[v][2])
		up.append(Vector3.UP)
	arrays[Mesh.ARRAY_VERTEX] = rest
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var look := CrowdLook.new()
	look.mesh = mesh
	look.points = positions
	look.normals = normals
	look.clips = frames
	var error := ResourceSaver.save(look, "res://assets/crowd/%s.res" % out, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d points, %d triangles (from %d), %d frames: %s" % [out, points.size(), triangles.size() / 3, faces.size() / 3, total, error_string(error)])
	body.queue_free()

## The colour each point has in the game: its own colour, over its texture.
func _colours(material: ShaderMaterial, data: Array, count: int) -> PackedColorArray:
	var result := PackedColorArray()
	var picture: Image = null
	var grey := false
	var gold := false
	if material:
		var texture: Variant = material.get_shader_parameter("albedo_map")
		if texture == null:
			texture = material.get_shader_parameter("pattern_map")
			grey = texture != null
		if texture is Texture2D:
			picture = (texture as Texture2D).get_image()
			if picture.is_compressed():
				picture.decompress()
		var all: Variant = material.get_shader_parameter("all_gold")
		gold = all is float and all > 0.5
	for v in count:
		var colour: Color = data[Mesh.ARRAY_COLOR][v] if data[Mesh.ARRAY_COLOR] != null else Color.WHITE
		if picture and data[Mesh.ARRAY_TEX_UV] != null:
			var uv: Vector2 = data[Mesh.ARRAY_TEX_UV][v]
			var texel := picture.get_pixel(posmod(int(uv.x * picture.get_width()), picture.get_width()),
				posmod(int(uv.y * picture.get_height()), picture.get_height()))
			if grey:
				colour = Color(colour.r * texel.r, colour.g * texel.r, colour.b * texel.r)
			else:
				texel = texel.srgb_to_linear()
				colour = Color(colour.r * texel.r, colour.g * texel.g, colour.b * texel.b)
		if gold:
			colour = Color(0.8, 0.55, 0.2)
		colour.a = 1.0
		result.append(colour)
	return result

## A mace in the right hand, or a bow in the left.
func _add_weapon(kind: String, skeleton: Skeleton3D, points: Array, triangles: PackedInt32Array) -> void:
	var bone := skeleton.find_bone("DEF-hand.R" if kind == "mace" else "DEF-hand.L")
	var hold := Transform3D(BowVisual.GRIP, Vector3(0, 0.1, 0))
	var places := PackedVector3Array()
	var facing := PackedVector3Array()
	var colours := PackedColorArray()
	var faces := PackedInt32Array()
	if kind == "mace":
		var mace: Node3D = load("res://assets/environments/mace.glb").instantiate()
		for node: MeshInstance3D in mace.find_children("*", "MeshInstance3D", true, false):
			for surface in node.mesh.get_surface_count():
				var data := node.mesh.surface_get_arrays(surface)
				var first := places.size()
				for v in data[Mesh.ARRAY_VERTEX].size():
					places.append(node.transform * data[Mesh.ARRAY_VERTEX][v])
					facing.append(node.transform.basis * data[Mesh.ARRAY_NORMAL][v])
					colours.append(Color(0.3, 0.21, 0.09))
				for index: int in data[Mesh.ARRAY_INDEX]:
					faces.append(first + index)
		mace.free()
	else:
		# A curved bow of a few flat pieces.
		var last := Vector3.ZERO
		for i in 9:
			var t := i / 8.0 * 2.0 - 1.0
			var here := Vector3(0, t * 0.75, -(t * t) * 0.3)
			if i > 0:
				var first := places.size()
				for p: Vector3 in [last - Vector3(0.022, 0, 0), last + Vector3(0.022, 0, 0), here + Vector3(0.022, 0, 0), here - Vector3(0.022, 0, 0)]:
					places.append(p)
					facing.append(Vector3.BACK)
					colours.append(Color(0.1, 0.05, 0.02))
				faces.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
			last = here
	# Bound wholly to the hand: its bind pose is the grip itself.
	var offset := points.size()
	for v in places.size():
		points.append([places[v], facing[v], colours[v], [[bone, hold]], [1.0]])
	for index in faces:
		triangles.append(offset + index)
