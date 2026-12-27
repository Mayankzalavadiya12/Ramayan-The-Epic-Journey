extends Node
## Checks the chapter and mission locks, plays the six missions and every free
## battle of the War section. "-- m3" plays only that mission.
## Run: godot --headless res://tests/war_test.tscn
## Add "-- mortal" to see how long the hero lasts without protection.
## It uses save slot 99 and keeps your war victories as they were.

var failures := 0
var game: Node
var saves: Node
var tree: SceneTree

func _ready() -> void:
	tree = get_tree()
	process_mode = Node.PROCESS_MODE_ALWAYS
	await tree.process_frame
	reparent(tree.root)
	tree.current_scene = null
	game = tree.root.get_node("GameManager")
	saves = tree.root.get_node("SaveManager")
	saves.slot = 99
	saves.backend.remove(99)
	var wins := FileAccess.get_file_as_bytes(WarCatalog.path) if FileAccess.file_exists(WarCatalog.path) else PackedByteArray()
	DirAccess.remove_absolute(WarCatalog.path)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	var mortal := OS.get_cmdline_user_args().has("mortal")
	_test_lock()
	saves.backend.remove(99)
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("m") and a.length() == 2)
	if not Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.contains("_")).is_empty():
		only = ["none"]
	check(WarCatalog.is_mission_open("m1") and not WarCatalog.is_mission_open("m2"), "only the first mission is open at the start")
	game.start_mission("m6")
	check(not game.in_war(), "a locked mission cannot be started")
	for item: Dictionary in WarCatalog.MISSIONS:
		if only.is_empty() or only.has(item["id"]):
			for before in WarCatalog.mission_index(item["id"]):
				if WarCatalog.stars(WarCatalog.MISSIONS[before]["id"]) == 0:
					WarCatalog.set_stars(WarCatalog.MISSIONS[before]["id"], 1)
			await _battle(item["hero"], item["foe"], mortal, item["id"])
	var duel := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.contains("_"))
	for pair: String in duel:
		await _battle(pair.get_slice("_", 0), pair.get_slice("_", 1), mortal)
	if only.is_empty() and duel.is_empty():
		for hero: String in WarCatalog.duel_heroes():
			for foe: String in WarCatalog.duel_foes():
				await _battle(hero, foe, mortal)
	check(not saves.has_save(), "battles never write the story save")
	tree.change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	await tree.create_timer(1.0).timeout
	tree.current_scene._open_war()
	await tree.process_frame
	check(tree.current_scene.war_page.visible and tree.current_scene.war_page._grid.get_child_count() == 9 and tree.current_scene.war_page._mission_grid.get_child_count() == 6, "War page shows 6 missions and 9 free battles")
	var page: WarPage = tree.current_scene.war_page
	page._tabs[false].pressed.emit()
	page._buttons["hanuman_meghnad"].pressed.emit()
	check(page.hero == "hanuman" and page.foe == "meghnad" and page._buttons["hanuman_meghnad"].button_pressed, "choosing a battle changes both sides")
	page._tabs[true].pressed.emit()
	page._mission_buttons["m2"].pressed.emit()
	check(page.mission == "m2" and page.hero == "angada", "choosing a mission changes both sides")
	saves.backend.remove(99)
	DirAccess.remove_absolute(WarCatalog.path)
	if not wins.is_empty():
		FileAccess.open(WarCatalog.path, FileAccess.WRITE).store_buffer(wins)
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	tree.quit(failures)

func _test_lock() -> void:
	saves.new_game()
	check(game.is_chapter_open(9) and not game.is_chapter_open(10) and not game.is_chapter_open(1), "new game: only the first chapter of the story is open")
	for number in [9, 10, 11, 12]:
		for mission in game.chapter(number).missions:
			saves.complete_mission(mission.id)
	check(game.is_chapter_open(1) and not game.is_chapter_open(2), "the Bal Kand opens the chapter after it")
	var missions: Array = game.chapter(1).missions
	for i in missions.size() - 1:
		saves.complete_mission(missions[i].id)
	check(not game.is_chapter_open(2), "chapter 2 stays locked with one mission left")
	game.start_chapter(2)
	check(saves.data["mission"] == "ch1_m01", "a locked chapter cannot be started")
	saves.complete_mission(missions[-1].id)
	check(game.is_chapter_open(2) and not game.is_chapter_open(3), "completing chapter 1 opens only chapter 2")

func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + text)
	if not ok:
		failures += 1

func _battle(hero: String, foe: String, mortal: bool, mission := "") -> void:
	Engine.time_scale = 4.0
	if mission.is_empty():
		game.start_war(hero, foe)
	else:
		check(WarCatalog.is_mission_open(mission), "mission %s is open" % mission)
		game.start_mission(mission)
	var level: Node = null
	var time := 0.0
	while level == null:
		await tree.process_frame
		var scene := tree.current_scene
		if scene is WarLevel and scene.hero_id == hero and scene.foe_id == foe and scene.mission_id == mission and not tree.root.get_node("SceneLoader").busy:
			level = scene
	var player: Player = game.player
	var hold := 0.0
	var most_allies := 0
	var saw_boss := false
	var astras := 0
	while not level.war_end.visible and time < 900.0:
		await tree.process_frame
		var delta := get_process_delta_time()
		time += delta
		if not mortal:
			player.health.value = player.health.maximum
		most_allies = maxi(most_allies, tree.get_nodes_in_group("ally").size())
		saw_boss = saw_boss or is_instance_valid(level.boss)
		if game.state != 1:
			level.skip_scene()
		if player.health.is_dead() or game.state != 1:
			player.touch_move = Vector2.ZERO
			Input.action_release("shoot")
			continue
		if level.combat.astra >= WarCombat.FULL and level.boss != null:
			var before: float = level.combat.astra
			level.combat.use_astra()
			astras += int(level.combat.astra < before)
		elif randf() < 0.01:
			level.combat.strike()
		var goals: Array = level.goals()
		if goals.is_empty():
			player.touch_move = Vector2.ZERO
			Input.action_release("shoot")
			continue
		var target: Node3D = null
		for enemy: Node3D in tree.get_nodes_in_group("enemy"):
			if enemy.visible and (target == null or enemy.data.boss or (not target.data.boss and enemy.global_position.distance_to(player.global_position) < target.global_position.distance_to(player.global_position))):
				target = enemy
		if target == null:
			continue
		var rig: CameraRig = player.camera_rig
		var aim: Vector3 = target.global_position + Vector3.UP * 1.1 * target.data.scale
		var flat: float = Vector2(aim.x - player.global_position.x, aim.z - player.global_position.z).length()
		var from := rig.camera.global_position
		var direction := (aim - from).normalized()
		rig.yaw = atan2(-direction.x, -direction.z)
		rig.pitch = asin(direction.y) + flat * 0.0009
		hold += delta
		if player.melee:
			player.touch_move = Vector2(0, -1) if flat > 2.0 else Vector2.ZERO
			Input.action_press("shoot")
		else:
			player.touch_move = Vector2(0, -1) if flat > 22.0 else (Vector2(0.8, 0.3) if fmod(time, 5.0) < 1.5 else Vector2.ZERO)
			if hold < 1.0:
				Input.action_press("shoot")
			else:
				Input.action_release("shoot")
				if hold > 1.4:
					hold = 0.0
	Input.action_release("shoot")
	var won: bool = level.war_end.visible and level.war_end.get_node("Root/Center/Box/Small").text == "Victory"
	var label := "%s vs %s" % [hero, foe] if mission.is_empty() else "mission %s" % mission
	var line := "%s: %s after %.0f s (fight %.0f s), sena %d, astras %d, hero health %.0f" % [label, "won" if won else ("lost" if level.war_end.visible else "no result"), time, level.seconds, most_allies, astras, player.health.value]
	if mortal:
		print("  info  " + line)
	else:
		var recorded := WarCatalog.is_won(hero, foe) if mission.is_empty() else WarCatalog.stars(mission) > 0
		check(won and (saw_boss or foe.is_empty()) and most_allies >= 5 and recorded, line)
		check(is_equal_approx(Engine.time_scale, 4.0), label + ": normal speed again")
