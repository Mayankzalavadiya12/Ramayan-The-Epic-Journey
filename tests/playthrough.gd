extends Node
## Plays all finished chapters from start to end by itself and reports problems.
## Run: godot --headless res://tests/playthrough.tscn
## It uses save slot 99, so your own progress is safe.

var failures := 0
var game: Node
var missions: Node
var saves: Node
var bus: Node

var tree: SceneTree
var root: Window

func _ready() -> void:
	tree = get_tree()
	root = tree.root
	process_mode = Node.PROCESS_MODE_ALWAYS
	await tree.process_frame
	# Leave the scene, so that this test survives scene changes.
	reparent(root)
	tree.current_scene = null
	game = root.get_node("GameManager")
	missions = root.get_node("MissionManager")
	saves = root.get_node("SaveManager")
	bus = root.get_node("EventBus")
	saves.slot = 99
	saves.backend.remove(99)
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = 240
	root.get_node("EventBus").hint.connect(func(text: String) -> void: print("        hint: " + text))
	check(game.chapters.size() == 12, "12 chapters load")
	tree.change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	await wait(0.5)
	check(tree.current_scene.name == "MainMenu", "main menu opens")
	check(tree.current_scene.buttons.get_node("Continue").disabled, "Continue is off without a save")
	game.new_game()
	await until(func() -> bool: return missions.mission != null, 20)
	var only := OS.get_cmdline_user_args() # for example: -- chapter_4
	if not only.is_empty():
		var number := int(only[0].get_slice("_", 1))
		await until(func() -> bool: return not root.get_node("SceneLoader").busy, 20)
		await wait(3.0)
		# A chapter opens only after the ones before it are complete.
		for before in game.STORY.slice(0, game.STORY.find(number)):
			for mission in game.chapter(before).missions:
				saves.complete_mission(mission.id)
		game.start_chapter(number)
		for data in game.chapter(number).missions:
			await play(data.id)
		saves.backend.remove(99)
		print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
		tree.quit(failures)
		return
	check(not game.is_chapter_open(1) and not game.is_chapter_open(10) and not game.is_chapter_open(12), "a new player starts with the Bal Kand only")
	for number in [9, 10, 11, 12]:
		if number > 9:
			game.start_chapter(number)
		for data in game.chapter(number).missions:
			await play(data.id)
		await until(func() -> bool: return missions.mission == null, 10)
	check(game.is_chapter_open(1), "the story goes on after the Bal Kand")
	game.start_chapter(1)
	await until(func() -> bool: return missions.mission != null and missions.mission.id == "ch1_m01", 20)
	for id in ["ch1_m01", "ch1_m02", "ch1_m03", "ch1_m04", "ch1_m05", "ch1_m06"]:
		await play(id)
	await until(func() -> bool: return missions.mission == null, 10)
	check(saves.unlocked_chapters().has(2), "chapter 2 unlocks")
	# Saving and loading in the middle.
	saves.data = {}
	check(saves.load_game() and saves.data["completed_missions"].size() == 29, "progress is saved and loads again")
	game.start_chapter(2)
	await until(func() -> bool: return missions.mission != null and missions.mission.id == "ch2_m01", 20)
	for id in ["ch2_m01", "ch2_m02", "ch2_m03", "ch2_m04", "ch2_m05", "ch2_m06"]:
		await play(id)
	check(saves.has_ability(&"agni_arrow"), "Agni arrow is unlocked")
	await until(func() -> bool: return missions.mission == null, 10)
	check(saves.unlocked_chapters().has(3), "chapter 3 unlocks")
	game.start_chapter(3)
	await until(func() -> bool: return missions.mission != null and missions.mission.id == "ch3_m01", 20)
	for id in ["ch3_m01", "ch3_m02", "ch3_m03", "ch3_m04", "ch3_m05", "ch3_m06", "ch3_m07"]:
		await play(id)
	await until(func() -> bool: return missions.mission == null, 10)
	check(saves.unlocked_chapters().has(4), "chapter 4 unlocks")
	game.start_chapter(4)
	await until(func() -> bool: return missions.mission != null and missions.mission.id == "ch4_m01", 20)
	for id in ["ch4_m01", "ch4_m02", "ch4_m03", "ch4_m04", "ch4_m05", "ch4_m06", "ch4_m07"]:
		await play(id)
	await until(func() -> bool: return missions.mission == null, 10)
	check(saves.unlocked_chapters().has(5) and game.chapter(5).is_playable(), "chapter 5 unlocks and can be played")
	for number in [5, 6, 7, 8]:
		game.start_chapter(number)
		for data in game.chapter(number).missions:
			await play(data.id)
		await until(func() -> bool: return missions.mission == null, 10)
		if number < 8:
			check(saves.unlocked_chapters().has(number + 1), "chapter %d unlocks" % (number + 1))
		else:
			check(saves.is_chapter_complete(game.chapter(8)), "the whole story is complete")
	saves.backend.remove(99)
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	tree.quit(failures)

func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + text)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout

func until(condition: Callable, seconds: float) -> bool:
	var time := 0.0
	while not condition.call():
		await tree.process_frame
		time += get_process_delta_time()
		if time > seconds:
			return false
	return true

func play(id: String) -> void:
	var started: bool = await until(func() -> bool: return missions.mission != null and missions.mission.id == id, 30)
	check(started, id + " starts")
	if not started:
		return
	var time := 0.0
	var last := ""
	var still := 0.0
	while missions.mission != null and missions.mission.id == id and saves.data["completed_missions"].has(id) == false:
		await tree.process_frame
		var delta := get_process_delta_time()
		time += delta
		step(delta)
		var now := "%d/%d" % [missions.objective_index, missions.count]
		still = 0.0 if now != last else still + delta
		last = now
		if still > 150.0:
			check(false, "%s is stuck at step %s (player %s, state %s)" % [id, now, game.player.global_position, game.state])
			tree.quit(1)
			return
	check(true, "%s finishes (%.0f s of game time)" % [id, time])

var _press := 0.0
var _hold := 0.0
var _since := 0.0
var _was := Vector3.ZERO
var _detour := 0.0
var _side := 1.0

func step(delta: float) -> void:
	var player: CharacterBody3D = game.player
	if not is_instance_valid(player):
		return
	_press -= delta
	if tree.current_scene == null or root.get_node("SceneLoader").busy:
		return
	var dialogue := tree.current_scene.get_node_or_null("DialogueBox")
	if dialogue and dialogue.visible:
		Input.action_release("shoot")
		if _press <= 0.0:
			_press = 0.15
			dialogue.advance()
		return
	var guide := tree.current_scene.get_node_or_null("MissionGuide")
	if guide:
		guide.close()
		return
	if game.state == 3:
		tree.current_scene.cinematics._next = true
		return
	if game.state != 1:
		player.touch_move = Vector2.ZERO
		return
	for guard: Node in tree.current_scene.find_children("Watchman*", "Node3D", true, false):
		guard.set_physics_process(false) # The guards are checked on their own.
	# The autopilot cannot dodge, and a fallen guest starts the chapter again.
	# The story is what is checked here; defeats have their own test.
	if player.health.value < player.health.maximum * 0.35 and not player.health.is_dead():
		print("        hint: autopilot healed (it would have fallen)")
		player.health.heal(player.health.maximum)
	var goals: Array = tree.current_scene.goals()
	if goals.is_empty():
		player.touch_move = Vector2.ZERO
		Input.action_release("shoot")
		return
	var goal: Vector3 = goals[0]
	for other: Vector3 in goals:
		if other.distance_to(player.global_position) < goal.distance_to(player.global_position):
			goal = other
	var kind: int = missions.objective().kind
	# In the astra lessons the right arrow is chosen first.
	for node: Node in tree.get_nodes_in_group("astra_challenge"):
		if node.running and player.bow.arrow().id != node.arrow_id:
			player.bow.next_arrow()
	var rig: Node3D = player.camera_rig
	var to := goal - player.global_position
	var flat := Vector2(to.x, to.z).length()
	if player.melee and kind == 1 and flat < 3.2: # strike with the gada
		rig.yaw = atan2(-to.x, -to.z)
		player.touch_move = Vector2.ZERO
		if _press <= 0.0:
			_press = 0.9
			Input.action_press("shoot")
		else:
			Input.action_release("shoot")
		return
	if kind in [1, 4, 5] and not player.melee and not (kind == 5 and missions.mission.id in ["ch8_m04", "ch10_m04", "ch11_m03", "ch12_m03"]): # defeat, hit, light (lamps are lit by walking up)
		var aim := goal - Vector3.UP * (0.85 if kind == 1 else (0.75 if kind == 4 else 0.9))
		if kind == 4 and not tree.get_nodes_in_group("deer").is_empty():
			aim.y -= 0.4 # a deer is lower than a practice target
		for spot: Node3D in tree.get_nodes_in_group("astra_target"):
			if not spot.done and spot.is_visible_in_tree() and (spot.global_position + Vector3.UP * 2.2).distance_to(goal) < 0.1:
				aim = spot.global_position
		for spot: Node3D in tree.get_nodes_in_group("arrow_goal"): # Vali, not Sugriva
			if spot.is_visible_in_tree():
				aim = spot.global_position + Vector3.UP * 1.2
		var from: Vector3 = rig.camera.global_position
		var direction := (aim - from).normalized()
		rig.yaw = atan2(-direction.x, -direction.z)
		rig.pitch = asin(direction.y) + flat * 0.0009
		player.touch_move = Vector2.ZERO
		var row := tree.current_scene.find_child("SevenTrees", true, false)
		if row and missions.objective().target_id == &"sala_trees":
			var spot: Vector3 = (row.get_node("Stand").global_position - player.global_position) * Vector3(1, 0, 1)
			if spot.length() > 2.2:
				Input.action_release("shoot")
				rig.yaw = atan2(-spot.x, -spot.z)
				player.touch_move = Vector2(0, -1)
				return
		elif flat > 26.0:
			player.touch_move = Vector2(sin(Time.get_ticks_msec() * 0.001) * 0.5, -1)
			Input.action_release("shoot")
			return
		if kind == 1 and flat < 5.0:
			player.touch_move = Vector2(0.4, 1)
			if player.stamina.value > 60.0 and _press <= 0.0:
				_press = 1.0
				player.dodge(-player.camera_rig.flat_forward())
		# Step aside now and then, in case something blocks the shot.
		elif missions.objective().target_id != &"sala_trees" and not missions.mission.id in ["ch9_m06", "ch9_m07", "ch9_m08"] and fmod(Time.get_ticks_msec() * 0.001, 6.0) < 1.6:
			player.touch_move = Vector2(0.8, -0.3)
		# A target already struck can stand in the way: step aside.
		var ray := PhysicsRayQueryParameters3D.create(from, aim, 1)
		var block: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray)
		if block and block.collider is ArcheryTarget and block.collider.done:
			player.touch_move = Vector2(-1, 0)
			Input.action_release("shoot")
			return
		_hold += delta
		if _hold < 1.0:
			Input.action_press("shoot")
		else:
			Input.action_release("shoot")
			if _hold > 1.4:
				_hold = 0.0
		return
	Input.action_release("shoot")
	rig.yaw = atan2(-to.x, -to.z)
	# Walk around obstacles in the way.
	var way := Steering.avoid(player, Vector3(to.x, 0, to.z).normalized(), 3.0)
	# Like a person would: if a rock is in the way, walk around it for a moment.
	_since += delta
	if _since > 1.5:
		if player.global_position.distance_to(_was) < 1.0 and flat > 3.0:
			_detour = 2.5
			_side = -_side
		_was = player.global_position
		_since = 0.0
	if _detour > 0.0:
		_detour -= delta
		way = Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, _side * 1.9)
	var local := way.rotated(Vector3.UP, -rig.yaw)
	player.touch_move = Vector2(local.x, local.z) if flat > 1.2 else Vector2.ZERO
	var focus: Node = player.interactor.focus
	if focus and focus.get_parent() is Npc and missions.objective().kind == 3 and focus.get_parent().npc_id != missions.objective().target_id:
		focus = null # A person would not keep asking someone else.
	if focus and _press <= 0.0:
		_press = 0.5
		player.interactor.interact()
