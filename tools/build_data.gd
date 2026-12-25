extends SceneTree
## Creates the first version of every chapter, mission, enemy and arrow resource.
## After this, edit the .tres files in the Inspector. Running it again
## overwrites them, so do that only if you also keep your changes here.

const REACH := ObjectiveData.Kind.REACH
const DEFEAT := ObjectiveData.Kind.DEFEAT
const COLLECT := ObjectiveData.Kind.COLLECT
const TALK := ObjectiveData.Kind.TALK
const HIT := ObjectiveData.Kind.HIT
const LIGHT := ObjectiveData.Kind.LIGHT
const WATCH := ObjectiveData.Kind.WATCH
const CHASE := ObjectiveData.Kind.CHASE

func _initialize() -> void:
	for folder in ["chapters", "missions", "enemies", "arrows"]:
		DirAccess.make_dir_recursive_absolute("res://resources/" + folder)
	_arrows()
	_enemies()
	_chapters()
	quit()

func _save(resource: Resource, path: String) -> Resource:
	resource.take_over_path(path)
	var error := ResourceSaver.save(resource, path)
	if error != OK:
		push_error("Could not save " + path)
	return resource

func _goal(text: String, kind: ObjectiveData.Kind, target: StringName, count := 1, after: Array = [], unlock: StringName = &"") -> ObjectiveData:
	var goal := ObjectiveData.new()
	goal.text = text
	goal.kind = kind
	goal.target_id = target
	goal.count = count
	goal.after = PackedStringArray(after)
	goal.unlock_ability = unlock
	return goal

func _shot(from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, duration: float, speaker: String, text: String, fov := 50.0) -> CinematicShot:
	var shot := CinematicShot.new()
	shot.from = from
	shot.to = to
	shot.look_from = look_from
	shot.look_to = look_to
	shot.duration = duration
	shot.speaker = speaker
	shot.text = text
	shot.fov = fov
	return shot

func _scene(shots: Array) -> CinematicData:
	var data := CinematicData.new()
	data.shots.assign(shots)
	return data

func _arrows() -> void:
	var normal := ArrowData.new()
	normal.display_name = "Arrow"
	_save(normal, "res://resources/arrows/normal.tres")
	var agni := ArrowData.new()
	agni.id = &"agni"
	agni.display_name = "Agni arrow"
	agni.ability = &"agni_arrow"
	agni.min_damage = 22.0
	agni.max_damage = 46.0
	agni.energy = 20.0
	agni.burn_damage = 9.0
	agni.color = Color(1.0, 0.55, 0.2)
	agni.fire = true
	_save(agni, "res://resources/arrows/agni.tres")

func _enemies() -> void:
	var mace: PackedScene = load("res://assets/environments/mace.glb")
	var rows := [
		# id, name, model, weapon, scale, health, damage, walk, run, sight, range, cooldown, ranged, boss
		["forest_demon", "Forest demon", "demon", mace, 1.04, 60, 10, 1.5, 4.0, 22, 1.9, 1.9, false, false],
		["demon_archer", "Demon archer", "demon_archer", null, 1.0, 45, 9, 1.5, 3.4, 28, 16.0, 3.0, true, false],
		["heavy_demon", "Heavy demon", "viradha", mace, 1.12, 150, 22, 1.3, 3.0, 22, 2.2, 2.6, false, false],
		["khara_demon", "Forest demon", "demon", mace, 1.04, 48, 9, 1.5, 4.0, 60, 1.9, 2.1, false, false],
		["khara", "Khara", "khara", mace, 1.45, 520, 18, 1.6, 4.1, 70, 2.6, 2.0, false, true],
		["kabandha", "Kabandha", "kabandha", null, 2.25, 760, 22, 1.5, 3.4, 70, 3.8, 2.3, false, true],
		["viradha", "Viradha", "viradha", mace, 1.85, 620, 20, 1.6, 3.7, 40, 3.1, 2.2, false, true],
	]
	for row: Array in rows:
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
		data.sight = row[9]
		data.attack_range = row[10]
		data.attack_cooldown = row[11]
		data.ranged = row[12]
		data.boss = row[13]
		_save(data, "res://resources/enemies/%s.tres" % row[0])

## Adds the name of the voice recording to each "Speaker|Text".
func _with_ids(lines: Array, start: String) -> PackedStringArray:
	var result := PackedStringArray()
	for i in lines.size():
		result.append("%s|%s_%d" % [lines[i], start, i + 1])
	return result

func _name_shots(film: CinematicData, start: String) -> void:
	if film:
		for i in film.shots.size():
			film.shots[i].voice = "%s_film_%d" % [start, i + 1]

## The same colour over some shots, for example blue for the night.
func _tint(film: CinematicData, shade: Color, first: int, last: int) -> CinematicData:
	for i in range(first, last + 1):
		film.shots[i].shade = shade
	return film

func _mission(id: String, title: String, summary: String, goals: Array = [], options := {}) -> MissionData:
	var mission := MissionData.new()
	mission.id = id
	mission.title = title
	mission.chapter = int(id.substr(2, 1))
	mission.summary = summary
	mission.objectives.assign(goals)
	mission.outfit = options.get("outfit", "exile")
	mission.intro = _with_ids(options.get("intro", []), id + "_intro")
	for i in goals.size():
		goals[i].after = _with_ids(goals[i].after, "%s_step%d" % [id, i + 1])
	mission.cinematic = options.get("cinematic")
	_name_shots(mission.cinematic, id)
	mission.quiet = options.get("quiet", false)
	return _save(mission, "res://resources/missions/%s.tres" % id)

func _chapter(number: int, title: String, place: String, summary: String, accent: Color, level: String, missions: Array, film: CinematicData = null) -> void:
	var chapter := ChapterData.new()
	chapter.number = number
	chapter.title = title
	chapter.place = place
	chapter.summary = summary
	chapter.accent = accent
	chapter.level_scene = level
	chapter.missions.assign(missions)
	chapter.film = film
	_name_shots(film, "ch%d" % number)
	_save(chapter, "res://resources/chapters/chapter_%d.tres" % number)

func _chapters() -> void:
	_chapter(1, "The Kingdom of Ayodhya", "Ayodhya", "Learn to walk, shoot and serve the people before the exile.", Color("d9952e"),
		"res://scenes/levels/chapter_1_ayodhya.tscn", _chapter_one(), _film_one())
	_chapter(2, "The Fourteen Years of Exile", "The forest", "Live in the forest and protect the sages.", Color("4f8a3c"),
		"res://scenes/levels/chapter_2_forest.tscn", _chapter_two(), _film_two())
	_chapter(3, "The Abduction of Sita", "Panchavati", "From peaceful days to a great loss.", Color("8f3b2a"),
		"res://scenes/levels/chapter_3_panchavati.tscn", _chapter_three(), _film_three())
	_chapter(4, "Meeting Hanuman and Sugriva", "Kishkindha", "Friends and hope in the land of the vanaras.", Color("b5742a"),
		"res://scenes/levels/chapter_4_kishkindha.tscn", _chapter_four(), _film_four())
	_chapter(5, "Hanuman's Journey to Lanka", "The ocean and Lanka", "Play as Hanuman and find Sita.", Color("d2691e"), "", [
		_mission("ch5_m01", "Remember your strength", "Learn the great leap."),
		_mission("ch5_m02", "Across the ocean", "Fly over the ocean to Lanka."),
		_mission("ch5_m03", "The gate of Lanka", "Pass the guardian of the city."),
		_mission("ch5_m04", "City of gold", "Search Lanka without being seen."),
		_mission("ch5_m05", "Rama's message", "Give Sita the ring."),
		_mission("ch5_m06", "Lanka on fire", "Escape from the burning city.")])
	_chapter(6, "The Construction of Ram Setu", "The sea shore", "Build the bridge together.", Color("3f86a0"), "", [
		_mission("ch6_m01", "March to the sea", "Lead the army to the shore."),
		_mission("ch6_m02", "Vibhishana comes", "Story scene."),
		_mission("ch6_m03", "The ocean answers", "Story scene."),
		_mission("ch6_m04", "Stones and trees", "Carry material for the bridge."),
		_mission("ch6_m05", "Building the bridge", "Place every part of the bridge."),
		_mission("ch6_m06", "Crossing to Lanka", "Lead the army across.")])
	_chapter(7, "The Great War of Lanka", "Lanka", "The greatest battles, and the victory of dharma.", Color("a3231c"), "", [
		_mission("ch7_m01", "Angada's message", "A last offer of peace."),
		_mission("ch7_m02", "The gates of Lanka", "Open the gate of the city."),
		_mission("ch7_m03", "Kumbhakarna", "Face the giant."),
		_mission("ch7_m04", "The mountain of herbs", "Bring the healing herbs in time."),
		_mission("ch7_m05", "Lakshmana and Indrajit", "Fight beside Lakshmana."),
		_mission("ch7_m06", "Rama and Ravana", "The final battle.")])
	_chapter(8, "Return to Ayodhya", "Ayodhya", "Lamps, joy and the coronation.", Color("e0b040"), "", [
		_mission("ch8_m01", "Meeting Sita again", "Story scene.", [], {"outfit": "royal"}),
		_mission("ch8_m02", "The Pushpaka Vimana", "See the whole journey from above.", [], {"outfit": "royal"}),
		_mission("ch8_m03", "Bharata's wait", "The brothers meet again.", [], {"outfit": "royal"}),
		_mission("ch8_m04", "City of lamps", "Light the lamps of Ayodhya.", [], {"outfit": "royal"}),
		_mission("ch8_m05", "The coronation", "Story scene.", [], {"outfit": "royal"})])

func _sound(shot: CinematicShot, sound: String, shade := Color(0, 0, 0, 0)) -> CinematicShot:
	shot.sound = sound
	shot.shade = shade
	return shot

func _film_one() -> CinematicData:
	var film := _scene([
		_sound(_shot(Vector3(34, 24, 110), Vector3(12, 13, 84), Vector3(0, 6, -20), Vector3(0, 7, -50), 7.0, "Narrator", "Long ago, in the land of Kosala, stood Ayodhya, the city that no enemy could conquer."), "conch"),
		_shot(Vector3(-1.5, 2.0, 57), Vector3(-1.0, 1.9, 46), Vector3(-7, 1.4, 44), Vector3(4, 2.5, 20), 7.0, "Narrator", "King Dasharatha ruled it with justice, and his four sons were the joy of the people."),
		_sound(_shot(Vector3(0, 5, 20), Vector3(0, 7, 18), Vector3(-30, 50, -90), Vector3(-10, 68, -90), 7.0, "Narrator", "But far across the ocean, in Lanka, the demon king Ravana grew proud and cruel. Even the gods feared him."), "thunder", Color(0.07, 0.01, 0.03, 0.62)),
		_sound(_shot(Vector3(0, 7, 18), Vector3(0, 8, 14), Vector3(-10, 68, -90), Vector3(24, 84, -90), 6.0, "Ravana", "Gods, demons and spirits, none of them can kill me. And men? Men are only grass under my feet!"), "thunder", Color(0.22, 0.0, 0.0, 0.74)),
		_shot(Vector3(2.3, 1.5, 57.6), Vector3(0.7, 1.62, 60.0), Vector3(0, 1.3, 62), Vector3(0, 1.56, 62), 7.0, "Narrator", "He had forgotten only one thing: to fear a man. This is the story of that man. This is the story of Rama.", 40)])
	film.show_party = true
	return film

func _film_two() -> CinematicData:
	var film := _scene([
		_sound(_shot(Vector3(16, 22, 128), Vector3(6, 14, 112), Vector3(0, 3, 70), Vector3(0, 2, 40), 6.5, "Narrator", "The road left the fields behind, and the great forest opened before them."), "conch"),
		_sound(_shot(Vector3(28, 3.0, 22), Vector3(26, 2.6, 10), Vector3(34, 2.2, -4), Vector3(36, 2.4, -22), 6.5, "Narrator", "Here the sages lived in prayer. But when night came, demons walked among the trees."), "growl", Color(0.01, 0.03, 0.09, 0.55)),
		_shot(Vector3(2.6, 2.6, 90.0), Vector3(0.9, 2.4, 92.2), Vector3(0, 1.9, 96.4), Vector3(0, 2.0, 96.4), 7.5, "Narrator", "A prince without a crown, a princess without a palace, and a brother who would not sleep. Fourteen years had begun.", 46)])
	film.show_party = true
	return film

func _chapter_one() -> Array:
	var royal := {"outfit": "royal"}
	return [
		_mission("ch1_m01", "Morning in Ayodhya", "Walk through the city to the palace.", [
			_goal("Walk up the main road to the palace", REACH, &"palace_court")],
			royal.merged({"intro": ["Narrator|Ayodhya, on the bank of the Sarayu. The people of Kosala live without fear, and they love their eldest prince.",
				"Sumantra|Prince Rama, the king has sent for you. He is waiting at the palace."]})),
		_mission("ch1_m02", "Training with Lakshmana", "Practise with the bow.", [
			_goal("Go to the training ground in the east", REACH, &"training_ground", 1, [
				"Lakshmana|Brother! Everyone says you never miss. Show me.",
				"Lakshmana|Hold to draw the bow, and release to shoot. The longer you draw, the stronger the arrow."]),
			_goal("Hit the targets", HIT, &"practice_target", 10, [
				"Lakshmana|Not one arrow wasted! With you beside me, I fear nothing.",
				"Rama|Skill is for protecting others, Lakshmana. Remember that before strength."])],
			royal.merged({"intro": ["King Dasharatha|Rama, my son. I am old, and the people ask for you. Tomorrow I will crown you as their prince-regent.",
				"Rama|If that is your wish, father, I will serve them with all my heart.",
				"King Dasharatha|Then go, spend this day among your brothers and your people."]})),
		_mission("ch1_m03", "Voices of the people", "Listen to the people of the city.", [
			_goal("Speak with the flower seller", TALK, &"flower_seller"),
			_goal("Speak with the merchant in the market", TALK, &"merchant"),
			_goal("Speak with the sage at the temple", TALK, &"temple_sage"),
			_goal("Speak with the guard at the city gate", TALK, &"gate_guard")], royal),
		_mission("ch1_m04", "Preparing the coronation", "Collect what the ceremony needs.", [
			_goal("Collect the flower baskets", COLLECT, &"flowers", 3),
			_goal("Collect the pots of Sarayu water", COLLECT, &"sarayu_water", 2),
			_goal("Bring everything to the palace", REACH, &"palace_court", 1, [
				"Sumantra|Flowers, and water from the Sarayu. All is ready for the morning.",
				"Sumantra|But prince... the king asks you to come to him at once. Queen Kaikeyi is with him."])],
			royal.merged({"intro": ["Sumantra|The whole city is awake, prince! The priests need fresh flowers and water from the Sarayu for the ceremony."]})),
		_mission("ch1_m05", "Kaikeyi's two boons", "Story scene.", [_goal("", WATCH, &"ch1_m05")],
			royal.merged({"quiet": true, "cinematic": _tint(_scene([
				_shot(Vector3(-7, 5.5, -26), Vector3(-4, 4.0, -30), Vector3(0, 3.2, -44), Vector3(0, 2.8, -44), 6.0, "Narrator", "Long ago, King Dasharatha promised Queen Kaikeyi two boons. That night, she asked for them."),
				_shot(Vector3(2.6, 3.2, -38.2), Vector3(2.2, 3.1, -38.6), Vector3(-1.4, 2.75, -41), Vector3(-1.4, 2.75, -41), 6.5, "Kaikeyi", "Let my son Bharata be crowned. And let Rama live in the forest for fourteen years.", 25),
				_shot(Vector3(-3.6, 3.1, -38.4), Vector3(-3.2, 3.1, -38.6), Vector3(1.4, 2.75, -41), Vector3(1.4, 2.75, -41), 6.0, "King Dasharatha", "Rama... my son... forgive me. I am bound by my own word.", 25),
				_shot(Vector3(-1.6, 3.0, -40.2), Vector3(-1.1, 3.0, -40.0), Vector3(0, 2.8, -37), Vector3(0, 2.8, -37), 7.0, "Rama", "A father's promise must be kept. I will go today, mother, and I will go gladly.", 24),
				_shot(Vector3(0, 6, -28), Vector3(0, 9, -20), Vector3(0, 3, -42), Vector3(0, 5, -48), 6.0, "Narrator", "Without anger, he gave away his royal clothes and put on the simple dress of the forest.")]), Color(0.02, 0.04, 0.16, 0.42), 0, 3)})),
		_mission("ch1_m06", "Leaving Ayodhya", "Walk out of the city with Sita and Lakshmana.", [
			_goal("Speak with Sita", TALK, &"sita_farewell"),
			_goal("Leave through the city gate", REACH, &"city_gate", 1, [
				"Narrator|The people of Ayodhya followed them, weeping, far beyond the gate.",
				"Narrator|Rama looked back once, joined his hands to his city, and turned towards the forest."])]),
	]

func _chapter_two() -> Array:
	return [
		_mission("ch2_m01", "Crossing the Ganga", "Ask Guha for help to cross the river.", [
			_goal("Find Guha by the river", TALK, &"guha"),
			_goal("Walk to the clearing", REACH, &"clearing")],
			{"intro": ["Sita|How quiet it is here. Even the river seems to be waiting for us.",
				"Lakshmana|That must be the boat of Guha, chief of the Nishadas. He is a friend, brother."]}),
		_mission("ch2_m02", "A home at Chitrakoot", "Collect what is needed for a hut.", [
			_goal("Collect firewood", COLLECT, &"wood", 4),
			_goal("Collect leaves for the roof", COLLECT, &"leaves", 3),
			_goal("Fill the pot at the stream", COLLECT, &"water", 1),
			_goal("Return to the clearing", REACH, &"clearing", 1, [
				"Lakshmana|It is finished! Small, but strong.",
				"Sita|I would not exchange it for any palace."])],
			{"intro": ["Rama|This is a good place. Clear water, and shade from the great trees.",
				"Lakshmana|Rest, both of you. Only bring me wood and leaves, and I will build our home before evening."]}),
		_mission("ch2_m03", "Bharata's request", "Story scene.", [_goal("", WATCH, &"ch2_m03")],
			{"quiet": true, "cinematic": _scene([
				_shot(Vector3(8, 5, 26), Vector3(6, 4, 23), Vector3(-6, 1.4, 11), Vector3(-6, 1.4, 11), 6.0, "Narrator", "Bharata refused the throne. He came to the forest to bring his brother home."),
				_shot(Vector3(-3.2, 1.9, 16.4), Vector3(-3.6, 1.8, 16.0), Vector3(-6.9, 1.45, 13), Vector3(-6.9, 1.45, 13), 6.5, "Bharata", "The kingdom is yours. Our father has left this world. Come back, and rule us.", 27),
				_shot(Vector3(-9.4, 1.9, 16.2), Vector3(-9.0, 1.8, 16.0), Vector3(-5.2, 1.45, 13), Vector3(-5.2, 1.45, 13), 6.5, "Rama", "I gave my word, Bharata, and so did our father. I will return when fourteen years have passed.", 27),
				_shot(Vector3(-6, 2.4, 19.0), Vector3(-6, 1.9, 17.4), Vector3(-6, 1.2, 13), Vector3(-6, 1.2, 13), 6.5, "Bharata", "Then give me your sandals. They will sit on the throne, and I will only serve in your name.", 34),
				_shot(Vector3(0, 7, 24), Vector3(4, 11, 30), Vector3(-6, 1, 11), Vector3(-4, 3, 6), 6.0, "Narrator", "So Rama's sandals ruled Ayodhya, and the three walked deeper into the forest.")])}),
		_mission("ch2_m04", "Protect the ashram", "Defend the sages from the demons.", [
			_goal("Go to the ashram", REACH, &"ashram", 1, [
				"Sage|Prince Rama! Demons break our altars and put out our sacred fire. We have no protector.",
				"Rama|You have one now. Stay behind us."]),
			_goal("Defeat the demons", DEFEAT, &"", 12, [
				"Sage|The fire burns again, and there is peace. May your bow always protect the good."])]),
		_mission("ch2_m05", "Viradha", "Face the giant of the forest.", [
			_goal("Follow the path to the dark rocks", REACH, &"viradha_rocks", 1, [
				"Viradha|Two men and a woman, in MY forest? No weapon can kill me, little archers!",
				"Lakshmana|Brother, he is enormous.",
				"Rama|Stay with Sita. Watch his feet: he lowers his head before he charges."]),
			_goal("Defeat Viradha", DEFEAT, &"viradha", 1, [
				"Viradha|I was once a gandharva, bound to this body by a curse. You have freed me, Rama. Go to the great sages. They will guide you.",
				"Rama|Go in peace."])]),
		_mission("ch2_m06", "The blessing of Agastya", "Receive the Agni arrow and light the lamps.", [
			_goal("Meet the sage Agastya", TALK, &"agastya", 1, [], &"agni_arrow"),
			_goal("Light the four lamps with the Agni arrow", LIGHT, &"sacred_lamp", 4, [
				"Agastya|The fire obeys you, because you do not desire it for yourself.",
				"Agastya|Go south, to Panchavati by the Godavari. It is a beautiful place. But stay watchful, Rama. The demons will not forget you."])]),
	]

func _film_three() -> CinematicData:
	var film := _scene([
				_sound(_shot(Vector3(46, 20, 112), Vector3(30, 14, 96), Vector3(20, 2, 60), Vector3(4, 2, 44), 6.5, "Narrator", "Beside the river Godavari, where five great banyan trees grow, lies Panchavati.", 52), "conch"),
				_shot(Vector3(9, 2.6, 48), Vector3(6.5, 2.3, 46), Vector3(-1, 1.6, 32), Vector3(-1, 1.6, 32), 7, "Narrator", "Here Lakshmana built a new home, and the last years of the exile passed like a gentle dream.", 46),
				_sound(_shot(Vector3(0, 8, 54), Vector3(0, 9, 50), Vector3(-30, 40, -90), Vector3(0, 62, -90), 5.5, "Narrator", "But far away in Lanka, a shadow had begun to move.", 52), "thunder", Color(0.12, 0.0, 0.02, 0.68))])
	film.show_party = true
	return film

# chapter 4 begin
func _film_four() -> CinematicData:
	var film := _scene([
				_sound(_shot(Vector3(66, 11, 98), Vector3(56, 7.5, 96), Vector3(24, 1, 80), Vector3(-6, 6, 58), 7, "Narrator", "At the foot of the hill Rishyamukha lies lake Pampa, full of lotus flowers. Here came Rama and Lakshmana, searching for Sita.", 50), "conch"),
				_shot(Vector3(-20, 9.8, 49), Vector3(-22.5, 9.2, 46), Vector3(-31, 8.13, 36.5), Vector3(-31, 8.23, 36.5), 7, "Narrator", "On the hill lived Sugriva, a vanara king who had lost his throne. He saw two warriors with great bows, and he was afraid.", 38),
				_shot(Vector3(-28.6, 8.75, 38.9), Vector3(-28.8, 8.75, 38.7), Vector3(-30, 8.33, 37), Vector3(-30, 8.33, 37), 6, "Sugriva", "Hanuman! My brother Vali has sent them to kill me. Go down, and find out who they are!", 34),
				_shot(Vector3(-30.2, 8.8, 39.0), Vector3(-30.5, 8.75, 38.6), Vector3(-32.2, 8.38, 36.6), Vector3(-32.2, 8.38, 36.6), 6, "Hanuman", "Do not fear, my king. I will go to them as a young monk, and listen to their hearts.", 34)])
	return film

func _chapter_four() -> Array:
	return [
		_mission("ch4_m01", "A visitor on the hill", "Meet the young monk who comes down from the hill.", [
			_goal("Walk to the foot of Rishyamukha", REACH, &"rishyamukha_foot"),
			_goal("Speak with the young monk", TALK, &"hanuman_monk"),
			_goal("", WATCH, &"ch4_m01")],
			{"intro": ["Lakshmana|This is the hill that Shabari told us about, brother. Someone is watching us from above.", "Rama|Then let us walk slowly, and keep our arrows in the quiver."],
			"cinematic": _scene([
				_cue(_sound(_shot(Vector3(3.4, 1.9, 63.6), Vector3(2.8, 1.8, 63.0), Vector3(0, 1.03, 60), Vector3(0, 1.08, 60), 4.5, "Narrator", "And the young monk took his true form.", 40), "mission_complete"), ["hide MonkFilm", "burst 0,1.2,60", "show HanumanTrue"]),
				_cue(_shot(Vector3(1.1, 1.75, 62.2), Vector3(0.95, 1.72, 61.9), Vector3(0, 1.45, 60), Vector3(0, 1.45, 60), 6, "Hanuman", "Forgive me, my lord. I came to test you, and I have found the one I want to serve all my life.", 32), ["clip HanumanTrue Interact .7"]),
				_shot(Vector3(-0.1, 1.65, 60.6), Vector3(-0.2, 1.62, 60.8), Vector3(-0.9, 1.35, 62.6), Vector3(-0.9, 1.35, 62.6), 6, "Rama", "A king who has such a messenger can never fail. Come, Hanuman, take us to Sugriva.", 32),
				_cue(_shot(Vector3(-11.5, 1.4, 48.6), Vector3(-12.5, 1.2, 47.6), Vector3(4, 2.53, 56), Vector3(-4, 2.63, 52.6), 7, "Narrator", "Hanuman grew as tall as a tree. He took both brothers on his shoulders, and climbed the hill.", 34), ["hide HanumanTrue", "hide RamaFoot", "hide LakshmanaFoot", "show Carry", "move Carry 5,0,57 -4,0,52.4"])])}),
		_mission("ch4_m02", "Sita's jewels", "Become the friend of Sugriva, and find the jewels of Sita.", [
			_goal("Speak with Sugriva", TALK, &"sugriva"),
			_goal("", WATCH, &"ch4_m02"),
			_goal("Find Sita's jewels around the cave", COLLECT, &"sita_jewel", 3, ["Rama|These are hers. My eyes are full of tears, and I cannot see. Lakshmana, look at them. Are they Sita's?", "Lakshmana|I do not know the necklace, and I do not know the armlets. But the anklets I know. I bowed at her feet every morning.", "Rama|Which way did he take her, Sugriva?", "Sugriva|To the south. I do not know where he lives. But I promise you, we will find her."])],
			{"intro": ["Hanuman|King Sugriva, this is Rama, the son of Dasharatha. He never breaks his word, and he has come for your friendship."],
			"cinematic": _scene([
				_cue(_shot(Vector3(-37.6, 9.1, 35.2), Vector3(-39.0, 8.9, 35.6), Vector3(-42, 7.83, 29), Vector3(-42, 7.83, 29), 6, "Narrator", "Hanuman lit a fire between them. And the two friends walked around it, side by side.", 42), ["move RamaFire -40.1,7,29.8 -42.3,7,31.1", "move SugrivaFire -44.0,7,28.2 -41.8,7,26.9"]),
				_cue(_shot(Vector3(-41.6, 8.75, 29.4), Vector3(-41.65, 8.75, 29.2), Vector3(-41.8, 8.35, 26.9), Vector3(-41.8, 8.35, 26.9), 6, "Sugriva", "Now you are my friend. Your joy is my joy, and your sorrow is my sorrow.", 40), ["turn SugrivaFire 0", "turn RamaFire 180"]),
				_shot(Vector3(-41.6, 8.75, 28.7), Vector3(-41.7, 8.72, 28.9), Vector3(-42.3, 8.35, 31.1), Vector3(-42.3, 8.35, 31.1), 6, "Rama", "I will give you back your home. This is my promise, and I have never spoken a lie.", 40),
				_cue(_shot(Vector3(-40.6, 8.7, 29.4), Vector3(-40.7, 8.7, 29.2), Vector3(-41.8, 8.35, 26.9), Vector3(-41.8, 8.37, 26.9), 7, "Sugriva", "Not long ago, a demon flew over us with a weeping woman. She saw us, and dropped her jewels. We hid them around this cave.", 38), ["turn SugrivaFire 28"])])}),
		_mission("ch4_m03", "One arrow, seven trees", "Show Sugriva your strength.", [
			_goal("Go down to the seven sala trees", REACH, &"sala_grove"),
			_goal("Throw away the bones of Dundubhi", COLLECT, &"dundubhi", 1, ["Sugriva|You threw them away with one foot! But the bones are dry now. Do you see the seven sala trees? Send one arrow through them.", "Lakshmana|Stand in line with the trees, brother, and draw the bow fully."]),
			_goal("Send one arrow through the seven trees", HIT, &"sala_trees", 1, ["Narrator|One arrow went through all seven trees, and through the rock behind them. And then it came back to his quiver.", "Sugriva|Now I have no doubt. With you beside me, I fear no one!", "Rama|Then go to Kishkindha, Sugriva, and call your brother."])],
			{"intro": ["Sugriva|Rama, forgive my fear. Vali is as strong as a storm. No one has ever defeated him.", "Lakshmana|What must my brother do, so that you believe in him?", "Sugriva|Come down to the grove of the seven sala trees. There lie the bones of the giant Dundubhi."]}),
		_mission("ch4_m04", "Vali and Sugriva", "Two brothers, as alike as a face and its mirror.", [
			_goal("Go to Kishkindha", REACH, &"kishkindha"),
			_goal("", WATCH, &"ch4_m04"),
			_goal("Collect white gajapushpi flowers", COLLECT, &"gajapushpi", 4),
			_goal("Give the garland to Sugriva", TALK, &"sugriva_hurt")],
			{"cinematic": _with_music(_scene([
				_sound(_shot(Vector3(18.6, 1.5, -81.6), Vector3(18.2, 1.6, -81.2), Vector3(16, 1.75, -78), Vector3(16, 1.75, -78), 5, "Narrator", "Sugriva stood before the gate of Kishkindha, and roared.", 44), "roar"),
				_cue(_shot(Vector3(17.9, 2.0, -77.0), Vector3(17.6, 1.95, -77.4), Vector3(16, 1.83, -85), Vector3(16, 1.88, -80.6), 6, "Vali", "Who dares to wake the king of the vanaras? Sugriva! Have you come here to die?", 38), ["show ValiComes", "move ValiComes 16,.5,-90 16,.5,-80.4"]),
				_cue(_sound(_shot(Vector3(20.4, 1.5, -63.2), Vector3(12.4, 1.7, -63.0), Vector3(16, 1.33, -68), Vector3(16, 1.33, -68), 6, "Narrator", "The two brothers fought like two storms. Rama lifted his bow, but he did not shoot.", 42), "growl"), ["hide SugrivaCalls", "hide ValiComes", "show FirstDuel"]),
				_shot(Vector3(5.2, 1.95, -53.6), Vector3(5.0, 1.95, -53.4), Vector3(3.8, 1.81, -51.0), Vector3(3.8, 1.81, -51.0), 6, "Rama", "They look the same, like a face and its mirror. If I am wrong, I will kill my friend.", 34),
				_cue(_shot(Vector3(-15.2, 2.45, -39.6), Vector3(-15.4, 2.45, -39.8), Vector3(-17, 2.18, -42), Vector3(-17, 2.18, -42), 5, "Sugriva", "Where was your arrow, Rama? I trusted you, and he almost killed me!", 36), ["show SugrivaFled"])]), "music_battle")}),
		_mission("ch4_m05", "The fall of Vali", "Know your friend by his garland, and stop Vali.", [
			_goal("Stand beside the great tree", REACH, &"hiding_tree", 1, ["Lakshmana|There they are, brother. Sugriva wears the garland."]),
			_goal("Shoot Vali. Sugriva wears the garland.", HIT, &"vali"),
			_goal("", WATCH, &"ch4_m05")],
			{"intro": ["Narrator|Tara, the wise queen, begged Vali not to go. But he was proud, and he went out to fight."],
			"cinematic": _with_music(_scene([
				_shot(Vector3(20.6, 2.6, -63.6), Vector3(19.8, 2.2, -64.4), Vector3(16, 0.9, -68), Vector3(16, 0.8, -68), 5, "Narrator", "And mighty Vali fell, like a great tree in the forest.", 44),
				_shot(Vector3(16.25, 1.6, -67.9), Vector3(16.15, 1.5, -68.1), Vector3(15.55, 0.62, -69.2), Vector3(15.55, 0.62, -69.2), 7, "Vali", "Rama! They say you are the home of dharma. I was fighting someone else. Why did you strike me from hiding?", 36),
				_shot(Vector3(15.4, 1.55, -68.3), Vector3(15.3, 1.6, -68.1), Vector3(14.0, 1.83, -66.2), Vector3(14.0, 1.83, -66.2), 7, "Rama", "You drove out your younger brother, and took his wife while he was alive. A king must protect dharma, even when it is hard.", 34),
				_shot(Vector3(15.0, 1.6, -67.9), Vector3(15.0, 1.5, -68.1), Vector3(15.45, 0.62, -69.2), Vector3(15.45, 0.62, -69.2), 7, "Vali", "Now I see my own fault. I ask only one thing. My son Angada is still young. Take care of him.", 34),
				_shot(Vector3(15.4, 1.7, -67.8), Vector3(15.3, 1.7, -67.6), Vector3(14.0, 1.83, -66.2), Vector3(14.0, 1.83, -66.2), 5, "Rama", "He will be like a son to us. Go in peace, great Vali.", 32),
				_shot(Vector3(13.2, 1.6, -71.2), Vector3(13.3, 1.5, -71.0), Vector3(16.6, 1.0, -68.9), Vector3(16.6, 1.0, -68.9), 7, "Vali", "Sugriva, my brother. Take my golden necklace, and be a good king to our people.", 44),
				_shot(Vector3(16.6, 1.85, -66.8), Vector3(16.5, 1.85, -66.9), Vector3(18.0, 1.78, -68.4), Vector3(18.0, 1.73, -68.4), 6, "Sugriva", "What have I done? I wanted my kingdom, and I have lost my brother.", 34)]), "music_sorrow"),
			"quiet": true}),
		_mission("ch4_m06", "After the rains", "Remind Sugriva of his promise, and meet his captains.", [
			_goal("", WATCH, &"ch4_m06"),
			_goal("Speak with King Sugriva", TALK, &"sugriva_king"),
			_goal("Speak with Angada", TALK, &"angada"),
			_goal("Speak with Nila", TALK, &"nila"),
			_goal("Speak with old Jambavan", TALK, &"jambavan")],
			{"cinematic": _scene([
				_sound(_shot(Vector3(16, 2.8, -74), Vector3(16, 2.3, -78), Vector3(16, 2.6, -90), Vector3(16, 2.4, -90), 6, "Narrator", "Sugriva became the king of Kishkindha, and young Angada became the crown prince.", 44), "conch"),
				_cue(_sound(_shot(Vector3(-44, 8.8, 33.0), Vector3(-47, 8.6, 31.0), Vector3(-56, 8.6, 25), Vector3(-56, 8.5, 25), 7, "Narrator", "Then came the rains, four long months of rain. Rama waited in a cave, and counted the days.", 46), "rain", Color(0.03, 0.05, 0.09, 0.34)), ["show Rain"]),
				_cue(_sound(_shot(Vector3(-52.0, 8.6, 26.6), Vector3(-52.2, 8.6, 26.5), Vector3(-54.0, 8.33, 25.2), Vector3(-54.0, 8.33, 25.2), 6, "Rama", "The rain has stopped, and the roads are open. But Sugriva has not come.", 36), "bell", Color(0, 0, 0, 0)), ["hide Rain", "show RamaCave", "hide RamaWaits", "turn RamaCave 62"]),
				_shot(Vector3(-51.6, 8.65, 25.6), Vector3(-51.7, 8.65, 25.6), Vector3(-53.4, 8.35, 27.0), Vector3(-53.4, 8.35, 27.0), 6, "Lakshmana", "He sits in his palace, and has forgotten his promise! I will remind him with my bow!", 36),
				_shot(Vector3(-52.4, 8.65, 26.4), Vector3(-52.5, 8.65, 26.4), Vector3(-54.0, 8.33, 25.2), Vector3(-54.0, 8.33, 25.2), 4, "Rama", "Speak gently, Lakshmana. He is our friend.", 34)])}),
		_mission("ch4_m07", "The ring", "Give Hanuman the ring for Sita.", [
			_goal("Give the ring to Hanuman", TALK, &"hanuman"),
			_goal("", WATCH, &"ch4_m07")],
			{"intro": ["Sugriva|Hear me, vanaras! Go to the east, the west, the north and the south. Find Sita, and come back within one month!"],
			"cinematic": _scene([
				_cue(_shot(Vector3(18.3, 2.05, -70.55), Vector3(18.22, 2.02, -70.75), Vector3(18, 1.94, -71.4), Vector3(18, 1.94, -71.4), 6, "Narrator", "It was only a small ring. But it carried all the hope of Rama.", 24), ["show RingShown"]),
				_cue(_sound(_shot(Vector3(16, 3.0, -52), Vector3(16, 2.2, -54.5), Vector3(16, 1.5, -70), Vector3(16, 1.4, -68), 7, "Narrator", "The great army went out in four directions, and the earth shook under their feet.", 64), "wings"), ["show ArmyEast", "show ArmyWest", "show ArmySouth", "hide RingShown", "hide HanumanRing", "move ArmyEast 23,.5,-73 35,.5,-59", "move ArmyWest 9,.5,-73 -3,.5,-58", "move ArmySouth 16,.5,-76 16,.5,-65"]),
				_cue(_sound(_shot(Vector3(19.6, 1.7, -56.9), Vector3(19.4, 1.7, -57.2), Vector3(18, 1.81, -60), Vector3(18, 1.81, -60), 4, "Hanuman", "Victory to Rama!", 38), "roar"), ["show HanumanLeads"]),
				_cue(_sound(_shot(Vector3(14, 1.8, -54), Vector3(14, 2.0, -54), Vector3(18, 2.43, -60), Vector3(32, 14.83, -79), 7, "Narrator", "And Hanuman turned to the south, towards the great ocean. Beyond it, in Lanka, Sita was waiting.", 42), "wings"), ["hide HanumanLeads", "show HanumanFlies", "burst 18,.8,-60", "move HanumanFlies 18,.6,-60 34,17,-82"])])})]
# chapter 4 end

func _cue(shot: CinematicShot, cues: Array) -> CinematicShot:
	shot.cues = PackedStringArray(cues)
	return shot

func _with_music(film: CinematicData, music: String) -> CinematicData:
	film.music = music
	return film

func _chapter_three() -> Array:
	return [
		_mission("ch3_m01", "Life at Panchavati", "Meet Jatayu and bring lotus flowers for Sita.", [
			_goal("Speak with the great bird", TALK, &"jatayu"),
			_goal("Collect lotus flowers by the river", COLLECT, &"lotus", 4),
			_goal("Bring the flowers to the hut", REACH, &"panchavati_hut", 1, ["Sita|They are more beautiful than all the jewels of Ayodhya.", "Rama|Then I ask for nothing more in this world."])],
			{"intro": ["Sita|Look, the river is full of lotus flowers! I could stay here for ever.", "Lakshmana|Careful, brother. Something very large is sitting near that rock."]}),
		_mission("ch3_m02", "Khara's army", "Defeat the army sent against Panchavati.", [
			_goal("", WATCH, &"ch3_m02", 1, ["Rama|Lakshmana, an army is coming. Take Sita to the cave, and guard her.", "Lakshmana|You will face them alone, brother? As you command."]),
			_goal("Go to the clearing in the west", REACH, &"janasthana"),
			_goal("Defeat the fourteen demons", DEFEAT, &"", 14, ["Khara|Fourteen of my best, beaten by one man! Now you will face me, Khara!"]),
			_goal("Defeat Khara", DEFEAT, &"khara", 1, ["Rama|Now the sages can live in this forest without fear.", "Narrator|But one demon escaped, and carried the news across the ocean, to Ravana."])],
			{"cinematic": _scene([
				_cue(_shot(Vector3(-6, 2.6, 47), Vector3(-4, 2.2, 45.5), Vector3(1, 1.2, 38), Vector3(2, 1.3, 39), 6.5, "Narrator", "One morning, a demoness came to the hut. She was Shurpanakha, the sister of Ravana.", 42), ["move ShurpanakhaVisit 11,0,47 3.4,0,40.6"]),
				_cue(_shot(Vector3(1.0, 1.55, 39.0), Vector3(1.2, 1.58, 39.2), Vector3(3.4, 1.55, 40.6), Vector3(3.4, 1.58, 40.6), 5, "Shurpanakha", "Handsome prince! Leave this weak woman, and marry me!", 31), ["turn ShurpanakhaVisit -125"]),
				_shot(Vector3(1.6, 1.6, 40.3), Vector3(1.3, 1.6, 40.0), Vector3(-1.0, 1.5, 38.0), Vector3(-1.0, 1.52, 38.0), 5, "Rama", "I have a wife, and I love only her. Go in peace.", 28),
				_sound(_shot(Vector3(1.5, 1.15, 39.2), Vector3(1.7, 1.2, 39.4), Vector3(3.4, 1.5, 40.6), Vector3(3.0, 1.5, 40.2), 4.5, "Shurpanakha", "Then I will eat her, and you will be free!", 40), "growl", Color(0.16, 0.0, 0.01, 0.4)),
				_cue(_sound(_shot(Vector3(-3.4, 2.0, 45), Vector3(-4.0, 2.2, 46), Vector3(1.6, 1.2, 38.8), Vector3(2.6, 1.2, 40), 7, "Narrator", "She sprang at Sita, but Lakshmana's sword was faster. Wounded and screaming, she ran to her brother Khara.", 46), "swing"), ["move ShurpanakhaVisit 2.6,0,39.8 9,0,44", "clip LakshmanaVisit Sword_Attack 1.2"])])}),
		_mission("ch3_m03", "The golden deer", "Follow the strange golden deer.", [
			_goal("Follow the golden deer", CHASE, &"golden_deer", 6, ["Rama|It runs like no living deer. Lakshmana was right. This is a demon."]),
			_goal("Stop the deer with an arrow", HIT, &"golden_deer", 1, ["Maricha|Oh Sita! Oh Lakshmana! Help me!", "Rama|He called them in my voice! Sita is in danger. I must go back!"])],
			{"intro": ["Sita|Rama, look! A golden deer, with spots like silver moons! Will you bring it to me?", "Lakshmana|There is no such deer on this earth, brother. This is the magic of the demon Maricha.", "Rama|If it is Maricha, he must be stopped. Stay with Sita, Lakshmana. Do not leave her alone."]}),
		_mission("ch3_m04", "The false sage", "Story scene.", [_goal("", WATCH, &"ch3_m04")],
			{"quiet": true, "cinematic": _with_music(_scene([
				_sound(_shot(Vector3(9, 4.2, 48), Vector3(6, 3.0, 45), Vector3(0, 1.2, 33), Vector3(0, 1.3, 34), 5, "Narrator", "Far away, at the hut, the false cry reached Sita.", 46), "", Color(0.05, 0.02, 0.05, 0.22)),
				_cue(_sound(_shot(Vector3(-1.7, 1.6, 36.4), Vector3(-1.4, 1.58, 36.1), Vector3(0.9, 1.48, 34.6), Vector3(0.9, 1.48, 34.6), 5, "Sita", "That was Rama's voice! Go to him, Lakshmana, quickly!", 28), "", Color(0.05, 0.02, 0.05, 0.22)), ["turn SitaHut -78", "turn LakshmanaHut 102"]),
				_sound(_shot(Vector3(1.5, 1.7, 36.7), Vector3(1.2, 1.7, 36.4), Vector3(-1.2, 1.58, 35.0), Vector3(-1.2, 1.58, 35.0), 5, "Lakshmana", "No one can defeat my brother. He told me not to leave you alone.", 28), "", Color(0.05, 0.02, 0.05, 0.22)),
				_sound(_shot(Vector3(-1.0, 1.55, 36.2), Vector3(-0.7, 1.55, 35.9), Vector3(0.9, 1.5, 34.6), Vector3(0.9, 1.5, 34.6), 5, "Sita", "Your brother is calling for help, and you only stand here? Then you do not love him!", 25), "", Color(0.05, 0.02, 0.05, 0.22)),
				_sound(_shot(Vector3(0.9, 1.65, 36.4), Vector3(0.6, 1.65, 36.2), Vector3(-1.2, 1.58, 35.0), Vector3(-1.2, 1.56, 35.0), 6, "Lakshmana", "Your words wound me like arrows. I will go. May the gods of the forest protect you.", 27), "", Color(0.05, 0.02, 0.05, 0.22)),
				_cue(_sound(_shot(Vector3(-3.4, 2.3, 33.4), Vector3(-2.6, 2.0, 33.6), Vector3(5, 1.1, 42), Vector3(3.4, 1.2, 38), 7, "Narrator", "As soon as he was gone, a wandering sage came to the door.", 46), "", Color(0.05, 0.02, 0.05, 0.22)), ["move LakshmanaHut -16,0,50", "show SageRavana", "move SageRavana 13,0,49 3.4,0,37.4", "turn SitaHut 42"]),
				_cue(_sound(_shot(Vector3(1.5, 1.6, 35.4), Vector3(1.7, 1.6, 35.6), Vector3(3.4, 1.55, 37.4), Vector3(3.4, 1.56, 37.4), 5, "Wandering sage", "Who are you, gentle lady, alone in this wild forest?", 29), "", Color(0.05, 0.02, 0.05, 0.22)), ["hide LakshmanaHut", "turn SageRavana -138"]),
				_sound(_shot(Vector3(2.9, 1.65, 36.4), Vector3(2.7, 1.62, 36.2), Vector3(0.9, 1.48, 34.6), Vector3(0.9, 1.48, 34.6), 6, "Sita", "I am Sita, daughter of King Janaka, and the wife of Rama. Rest here, holy one. My husband will return soon.", 28), "", Color(0.05, 0.02, 0.05, 0.22)),
				_cue(_sound(_shot(Vector3(0.5, 0.95, 36.0), Vector3(-0.3, 0.75, 35.7), Vector3(3.4, 1.75, 37.4), Vector3(3.4, 1.95, 37.4), 7, "Ravana", "I am no sage. I am Ravana, king of Lanka! Forget Rama, and come with me!", 52), "thunder", Color(0.16, 0.0, 0.01, 0.4)), ["burst 3.4,1.4,37.4", "hide SageRavana", "show RavanaKing", "turn RavanaKing -138"]),
				_sound(_shot(Vector3(2.6, 1.55, 36.0), Vector3(2.3, 1.55, 35.8), Vector3(0.9, 1.5, 34.6), Vector3(0.9, 1.5, 34.6), 6, "Sita", "You are a jackal who wants a lioness! Rama's arrows will find you, even beyond the ocean!", 26), "", Color(0.16, 0.0, 0.01, 0.4)),
				_cue(_sound(_shot(Vector3(-5, 1.8, 53), Vector3(-6, 1.7, 54), Vector3(5, 1.6, 43), Vector3(4, 18, 33), 7, "Narrator", "But Ravana carried her away in his flying chariot, and rose into the sky.", 52), "conch", Color(0.05, 0.02, 0.05, 0.22)), ["hide SitaHut", "hide RavanaKing", "show Chariot", "move Chariot 5.5,0.4,45 4,19,33"]),
				_cue(_sound(_shot(Vector3(17.2, 32.3, -5.2), Vector3(5.2, 34.3, -35.2), Vector3(20.2, 31.6, -7.8), Vector3(8.2, 33.6, -37.8), 5.5, "Sita", "Jatayu! Tell Rama! Ravana is taking me away!", 40), "", Color(0.05, 0.02, 0.05, 0.22)), ["move Chariot 20,30,-8 8,32,-38"]),
				_cue(_sound(_shot(Vector3(6, 33, -52), Vector3(2, 34.5, -56), Vector3(-14, 38, -66), Vector3(-6, 36, -64), 6, "Jatayu", "Stop, Ravana! While I live, you shall not take her!", 50), "wings", Color(0.05, 0.02, 0.05, 0.22)), ["show JatayuSky", "clip JatayuSky Fly 1.2", "move JatayuSky -34,44,-78 -6,35.5,-64", "move Chariot 10,33,-46 8,33.5,-58"]),
				_cue(_sound(_shot(Vector3(-3, 35.5, -49), Vector3(16, 37, -50), Vector3(6, 34.6, -60), Vector3(4, 34.6, -62), 6.5, "Narrator", "The old bird broke the chariot, and fought with all his strength.", 50), "thunder", Color(0.16, 0.0, 0.01, 0.4)), ["clip JatayuSky Attack 1.3", "move JatayuSky 4.6,35.6,-62.4 4.2,35.0,-61.6", "turn JatayuSky 40", "move Chariot 7,33.4,-59 6,32.6,-60", "burst 6,34,-60"]),
				_cue(_sound(_shot(Vector3(-34, 3.2, -33), Vector3(-37, 2.2, -37), Vector3(-30, 24, -52), Vector3(-44, 1.0, -46), 6.5, "Narrator", "But Ravana's sword cut his wings, and Jatayu fell to the earth.", 52), "hurt", Color(0.02, 0.01, 0.05, 0.4)), ["hide Chariot", "clip JatayuSky Fallen", "move JatayuSky -26,34,-54 -46,0.3,-46"]),
				_cue(_sound(_shot(Vector3(0, 46, -70), Vector3(0, 47, -72), Vector3(0, 45.6, -84), Vector3(1, 49, -118), 7, "Narrator", "And Ravana carried Sita across the southern sky, towards Lanka.", 46), "", Color(0.05, 0.0, 0.03, 0.42)), ["hide JatayuSky", "show RavanaFlight", "move RavanaFlight 1.5,44.6,-80 2.6,49.5,-118"])]), "music_sorrow")}),
		_mission("ch3_m05", "The empty hut", "Search the forest for Sita.", [
			_goal("Run back to the hut", REACH, &"panchavati_hut", 1, ["Rama|Sita! Sita! The hut is empty.", "Rama|Trees of Panchavati, river Godavari, tell me, where is my Sita?"]),
			_goal("Follow the signs in the forest", COLLECT, &"signs", 5, ["Lakshmana|Flowers from her hair, and great feathers. There was a battle here, brother."]),
			_goal("Go to Jatayu", TALK, &"jatayu_wounded"),
			_goal("Collect wood for Jatayu's last rites", COLLECT, &"pyre_wood", 3),
			_goal("Return to Jatayu", REACH, &"jatayu_rest", 1, ["Narrator|Rama lit the fire with his own hands, and honoured the old bird as a son honours his father."])],
			{"intro": ["Lakshmana|Brother! You are safe! We heard you cry out for help.", "Rama|That was Maricha! Lakshmana, why did you leave her alone? Come, quickly!"]}),
		_mission("ch3_m06", "Kabandha", "Free the forest from a monster with no head.", [
			_goal("Walk on through the dark forest", REACH, &"kabandha_forest", 1, ["Kabandha|Food! Two little men walk straight into my arms!", "Lakshmana|He has no head, brother! His face is in his belly!"]),
			_goal("Defeat Kabandha", DEFEAT, &"kabandha", 1, ["Kabandha|The curse is broken! Go to lake Pampa, Rama. Sugriva, the king of the vanaras, will help you to find Sita."])],
			{"intro": ["Narrator|They walked south, day after day. Then, in a dark forest, the ground began to shake."]}),
		_mission("ch3_m07", "Shabari's welcome", "Accept Shabari's welcome and her blessing.", [
			_goal("Walk to lake Pampa", REACH, &"pampa"),
			_goal("Speak with Shabari", TALK, &"shabari"),
			_goal("Accept the fruit", COLLECT, &"fruit", 1, ["Rama|No feast in Ayodhya was ever so sweet.", "Shabari|Now my life is complete. Go to the hill of Rishyamukha. A true friend is waiting for you there."]),
			_goal("Take the path to Rishyamukha", REACH, &"rishyamukha", 1, ["Narrator|Sita was far away, but hope had returned. And from the hill, a wise vanara was watching them. His name was Hanuman."])]),
	]
