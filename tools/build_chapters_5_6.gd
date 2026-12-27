extends SceneTree
## Creates the chapters, missions and enemies of Chapters 5 to 8 from
## tools/voice/chapters_5_6.json (written by tools/voice/make_text.py).
## It overwrites only those .tres files.

func _initialize() -> void:
	_enemies()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/voice/chapters_5_6.json"))
	for key: String in data:
		_chapter(int(key), data[key])
	quit()

func _save(resource: Resource, path: String) -> Resource:
	resource.take_over_path(path)
	if ResourceSaver.save(resource, path) != OK:
		push_error("Could not save " + path)
	return resource

func _v(list: Array) -> Vector3:
	return Vector3(list[0], list[1], list[2])

func _film(shots: Array) -> CinematicData:
	var film := CinematicData.new()
	for item: Dictionary in shots:
		var shot := CinematicShot.new()
		shot.from = _v(item["f"])
		shot.to = _v(item["t"])
		shot.look_from = _v(item["lf"])
		shot.look_to = _v(item["lt"])
		shot.fov = item["fov"]
		shot.duration = 6.0
		shot.speaker = item["line"][0]
		shot.text = item["line"][1]
		shot.voice = item["voice"]
		shot.sound = item["sound"]
		if item["shade"] != null:
			var c: Array = item["shade"]
			shot.shade = Color(c[0], c[1], c[2], c[3])
		for cue: String in item["cues"]:
			var words := cue.split(" ")
			if words[0] != "burst" and words[0] != "astra": # Nodes are named in PascalCase.
				words[1] = words[1].to_pascal_case()
			shot.cues.append(" ".join(words))
		film.shots.append(shot)
	return film

func _chapter(number: int, data: Dictionary) -> void:
	var chapter := ChapterData.new()
	chapter.number = number
	chapter.title = data["title"]
	chapter.place = data["place"]
	chapter.summary = data["summary"]
	chapter.accent = Color(data["color"])
	chapter.level_scene = data["level"]
	chapter.film = _film(data["film"]) if not data["film"].is_empty() else null
	for item: Dictionary in data["missions"]:
		var mission := MissionData.new()
		mission.id = item["id"]
		mission.title = item["title"]
		mission.chapter = number
		mission.summary = item["summary"]
		mission.outfit = item["outfit"]
		mission.intro = PackedStringArray(item["intro"])
		mission.quiet = item["quiet"]
		if item["film"] != null:
			mission.cinematic = _film(item["film"])
		if item.has("finale"):
			mission.finale = _film(item["finale"])
		mission.level = item.get("level", "")
		for step: Dictionary in item["goals"]:
			var goal := ObjectiveData.new()
			goal.text = step["text"]
			goal.kind = ObjectiveData.Kind[step["kind"]]
			goal.target_id = StringName(step["target"])
			goal.count = int(step["count"])
			goal.after = PackedStringArray(step["after"])
			mission.objectives.append(goal)
		chapter.missions.append(_save(mission, "res://resources/missions/%s.tres" % mission.id))
	_save(chapter, "res://resources/chapters/chapter_%d.tres" % number)

## The astra that ends a foe is written by hand in its file; keep it.
func _keep_finisher(data: EnemyData) -> void:
	var path := "res://resources/enemies/%s.tres" % data.id
	if ResourceLoader.exists(path):
		var old: EnemyData = load(path)
		data.finisher = old.finisher
		data.finisher_below = old.finisher_below
		data.finisher_line = old.finisher_line

func _enemies() -> void:
	var mace: PackedScene = load("res://assets/environments/mace.glb")
	# id, name, model, weapon, scale, health, damage, walk, run, range, cooldown, boss
	for row: Array in [["dhumraksha", "Dhumraksha", "viradha", mace, 1.15, 320, 14, 1.3, 3.4, 2.3, 2.3, true],
			["kumbhakarna", "Kumbhakarna", "viradha", mace, 2.8, 900, 20, 1.4, 2.6, 4.2, 2.8, true],
			["indrajit", "Indrajit", "khara", mace, 1.2, 480, 15, 1.8, 4.2, 2.3, 2.0, true],
			["ravana", "Ravana", "ravana", mace, 1.55, 800, 17, 1.5, 3.4, 3.0, 2.2, true],
			["simhika", "Simhika", "shurpanakha", null, 2.4, 240, 12, 0.8, 1.8, 3.0, 2.6, true],
			["lankini", "Lankini", "shurpanakha", mace, 1.55, 300, 13, 1.2, 3.0, 2.4, 2.3, true],
			["aksha", "Prince Aksha", "khara", mace, 1.0, 360, 14, 1.6, 4.2, 2.1, 2.0, true],
			["tataka", "Tataka", "shurpanakha", null, 1.9, 260, 10, 1.2, 3.2, 2.8, 2.5, true],
			["subahu", "Subahu", "khara", mace, 1.35, 300, 11, 1.4, 3.4, 2.5, 2.4, true]]:
		var data := EnemyData.new()
		data.id = StringName(row[0])
		data.display_name = row[1]
		data.model = load("res://assets/characters/%s.glb" % row[2])
		data.weapon = row[3]
		data.scale = row[4]
		data.health = row[5]
		data.damage = row[6]
		data.walk_speed = row[7]
		data.run_speed = row[8]
		data.sight = 60.0
		data.attack_range = row[9]
		data.attack_cooldown = row[10]
		data.boss = row[11]
		_keep_finisher(data)
		_save(data, "res://resources/enemies/%s.tres" % row[0])
