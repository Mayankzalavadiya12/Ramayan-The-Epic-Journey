extends Node
## Tests voices, subtitles and languages. Run the scene; it prints RESULT.
var failures := 0
func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + text)
	if not ok: failures += 1
func frames(count: int) -> void:
	for i in count: await get_tree().process_frame
func _ready() -> void:
	reparent.call_deferred(get_tree().root)
	await frames(2)
	get_tree().current_scene = null
	var settings := get_node("/root/SettingsManager")
	var voice := get_node("/root/VoiceManager")
	var saves := get_node("/root/SaveManager")
	settings.set("language", "en"); settings.voice = true; settings.subtitles = true; settings.apply()
	# Every spoken line in the game must have both recordings, both texts and matching timing.
	var lines: Array[PackedStringArray] = []
	for chapter in get_node("/root/GameManager").chapters:
		if chapter.film:
			for shot in chapter.film.shots: lines.append(PackedStringArray([shot.speaker, shot.text, shot.voice]))
		for mission in chapter.missions:
			for line in mission.intro: lines.append(line.split("|"))
			for goal in mission.objectives:
				for line in goal.after: lines.append(line.split("|"))
			if mission.cinematic:
				for shot in mission.cinematic.shots: lines.append(PackedStringArray([shot.speaker, shot.text, shot.voice]))
	for path in ["res://scenes/levels/chapter_1_ayodhya.tscn", "res://scenes/levels/chapter_2_forest.tscn", "res://scenes/levels/chapter_3_panchavati.tscn", "res://scenes/levels/chapter_4_kishkindha.tscn"]:
		var level: Node = load(path).instantiate()
		for npc in level.find_children("*", "Npc", true, false):
			for line in npc.lines: lines.append(line.split("|"))
		level.free()
	var bad := 0
	for line in lines:
		for language in ["en", "hi"]:
			settings.language = language; TranslationServer.set_locale(language)
			var words: String = voice.words(line[2], line[1])
			var marks: Array = voice.sentences(line[2])
			var good: bool = line.size() == 3 and voice.has_voice(line[2]) and tr(line[2]) != line[2] and not marks.is_empty() and int(marks[-1][2]) == words.length()
			if language == "en" and words != line[1]: good = false
			if language == "hi" and words == line[1]: good = false
			if not good: bad += 1; print("    problem: ", language, " ", line)
	check(bad == 0, "%d lines: recording, text and timing in English and Hindi" % lines.size())
	settings.language = "en"; settings.apply()
	# Run a level and talk.
	saves.slot = 98; saves.new_game(); saves.data["mission"] = "ch1_m03"; saves.mark_film(1)
	get_tree().change_scene_to_file("res://scenes/levels/chapter_1_ayodhya.tscn")
	while get_node("/root/MissionManager").objective() == null: await frames(1)
	var level := get_tree().current_scene
	var box: Node = level.get_node("DialogueBox")
	get_node("/root/EventBus").dialogue_requested.emit(PackedStringArray(["Rama|Go in peace.|ch2_m05_step2_2", "Lakshmana|My turn next, brother.|ch1_lakshmana_training_1"]))
	await frames(3)
	check(voice.is_speaking() and box._subtitle.visible, "the voice plays with a subtitle")
	check(box._subtitle._text.text == "Go in peace.", "English subtitle: " + box._subtitle._text.text)
	settings.language = "hi"; settings.apply()
	await frames(3)
	check(box._subtitle._text.text.contains("शांति") and voice._player.stream.resource_path.contains("/hi/"), "Hindi from the middle of a line: " + box._subtitle._text.text)
	settings.subtitles = false; settings.apply()
	await frames(2)
	check(not box._subtitle.visible and voice.is_speaking(), "subtitles off: only the voice")
	var time := 0.0
	while box._index == 0 and time < 12.0: await frames(1); time += get_process_delta_time()
	check(box._index == 1, "the next line starts by itself after %.1f s" % time)
	settings.voice = false; settings.apply()
	await frames(3)
	check(not voice.is_speaking() and box.panel.visible, "voices off: the text panel is shown")
	box.advance(); box.advance()
	await frames(2)
	check(not box.visible and get_node("/root/GameManager").state == 1, "the game goes on after the talk")
	settings.voice = true; settings.voice_volume = 0.5; settings.apply()
	check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")) + 6.0) < 0.1, "voice volume changes only the voices")
	check(level.get_node("Hud").mission_text.text.contains("बात"), "the goal is in Hindi: " + level.get_node("Hud").mission_text.text)
	saves.backend.remove(98)
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(failures)
