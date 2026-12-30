extends Node
## Plays with simulated fingers, as on a phone, then with the keyboard.
## Run: godot --headless res://tests/touch_test.tscn -- --touch
## It uses save slot 99, so your own progress is safe.

var failures := 0
var tree: SceneTree
var root: Window
var game: Node
var missions: Node

func _ready() -> void:
	tree = get_tree()
	root = tree.root
	process_mode = Node.PROCESS_MODE_ALWAYS
	await tree.process_frame
	reparent(root)
	tree.current_scene = null
	game = root.get_node("GameManager")
	missions = root.get_node("MissionManager")
	var saves := root.get_node("SaveManager")
	saves.slot = 99
	saves.backend.remove(99)
	var phone: bool = game.is_touch()
	print("== %s controls" % ("Touch" if phone else "Keyboard"))
	# These checks walk the streets of Chapter 1, which follows the Bal Kand.
	saves.new_game()
	for number in [9, 10, 11, 12]:
		for mission in game.chapter(number).missions:
			saves.complete_mission(mission.id)
	game.start_chapter(1)
	await watch_loading()
	await ready_to_play()
	if phone:
		await touch()
		await war()
	else:
		await keyboard()
	saves.backend.remove(99)
	print("RESULT: %s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	tree.quit(failures)

func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + text)
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout

## Skips the film and the opening words.
func ready_to_play() -> void:
	var quiet := 0.0
	for i in 4000:
		await tree.process_frame
		var scene := tree.current_scene
		if scene == null or root.get_node("SceneLoader").busy or missions.mission == null:
			continue
		var box := scene.get_node_or_null("DialogueBox")
		if game.state == 3:
			scene.cinematics._next = true
			quiet = 0.0
		elif box and box.visible:
			box.advance()
			quiet = 0.0
		elif game.state == 1:
			quiet += get_process_delta_time()
			if quiet > 1.0:
				return

## Nothing may be heard or filmed while the loading screen is up.
func watch_loading() -> void:
	var loader := root.get_node("SceneLoader")
	var voice := root.get_node("VoiceManager")
	var early := 0
	var covered := 0
	for i in 3000:
		await tree.process_frame
		if loader.is_covering():
			covered += 1
			if voice.is_speaking():
				early += 1
		elif covered > 0:
			break
	await wait(0.6)
	check(early == 0, "no voice behind the loading screen (%d of %d covered frames)" % [early, covered])
	check(game.state == 3 and voice.is_speaking(), "the opening film starts after it")

func player() -> CharacterBody3D:
	return game.player

func flat_speed() -> float:
	return Vector2(player().velocity.x, player().velocity.z).length()

func screen() -> Vector2:
	return root.get_visible_rect().size

func to_window(at: Vector2) -> Vector2:
	return root.get_final_transform() * at

func finger(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = to_window(at)
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to_window(to)
	event.relative = to_window(to) - to_window(from)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func controls() -> Control:
	return tree.current_scene.get_node("Hud/Touch")

func button(key: String) -> Vector2:
	return controls().get_global_transform() * controls()._center(key)

func action_place() -> Vector2:
	return controls().get_global_transform() * controls().interact_rect().get_center()

## A phone with a camera hole on the left and a rounded edge on the right.
func notch() -> void:
	var hud := tree.current_scene.get_node("Hud")
	for part: Control in [hud.get_node("Play"), hud.get_node("Touch")]:
		part.offset_left = 130.0
		part.offset_right = -90.0
		part.offset_bottom = -30.0

func tap(at: Vector2, index := 0) -> void:
	finger(index, at, true)
	await wait(0.1)
	finger(index, at, false)
	await wait(0.1)

## A clear stretch of the royal road.
func put_on_road() -> void:
	player().place(Transform3D(Basis(), Vector3(0, 0.3, 70)))
	await wait(0.5)

func touch() -> void:
	check(controls().is_visible_in_tree(), "touch controls are shown")
	notch()
	await put_on_road()
	# Each small button must answer where it is drawn.
	for key: String in ["jump", "dodge", "arrow", "bow"]:
		var middle: Vector2 = button(key)
		var edge: float = controls().BUTTONS[key]["radius"] * 0.8
		for to: Vector2 in [Vector2.ZERO, Vector2(edge, 0), Vector2(-edge, 0), Vector2(0, edge)]:
			await wait(0.05)
			finger(0, middle + to, true)
			var got: String = controls()._pressed.get(0, "")
			finger(0, middle + to, false)
			if got != key:
				check(false, "%s button answers at %s (got '%s')" % [key, to, got])
				break
		check(true, "%s button checked with a notch" % key)
	await wait(1.0)
	await astras()
	await put_on_road()
	var stick := Vector2(200, screen().y - 200)
	# Half a push walks.
	finger(0, stick, true)
	drag(0, stick, stick + Vector2(0, -45))
	await wait(1.0)
	check(flat_speed() > 1.5 and flat_speed() < 2.3, "a small push walks (%.1f m/s)" % flat_speed())
	check(not player().bow.drawing and not player().camera_rig.aiming, "the stick does not draw the bow")
	drag(0, stick + Vector2(0, -45), stick + Vector2(0, -95))
	await wait(1.0)
	check(flat_speed() > 4.4, "a full push runs (%.1f m/s)" % flat_speed())
	drag(0, stick + Vector2(0, -95), stick + Vector2(0, -170))
	await wait(0.8)
	check(flat_speed() > 6.5, "pushing past the edge sprints (%.1f m/s)" % flat_speed())
	for way: Array in [[Vector2(90, 0), Vector3(1, 0, 0), "right"], [Vector2(-90, 0), Vector3(-1, 0, 0), "left"], [Vector2(0, 90), Vector3(0, 0, 1), "back"], [Vector2(0, -90), Vector3(0, 0, -1), "forward"]]:
		player().camera_rig.yaw = 0.0
		drag(0, stick, stick + way[0])
		await wait(0.7)
		var moving: Vector3 = (player().velocity * Vector3(1, 0, 1)).normalized()
		var faces: Vector3 = player().model.global_basis.z.normalized()
		check(moving.dot(way[1]) > 0.9 and faces.dot(way[1]) > 0.9, "moves and turns %s" % way[2])
	# A second finger turns the camera while walking.
	var look := Vector2(screen().x * 0.65, screen().y * 0.35)
	var yaw: float = player().camera_rig.yaw
	finger(1, look, true)
	drag(1, look, look + Vector2(120, 0))
	await wait(0.3)
	check(absf(angle_difference(yaw, player().camera_rig.yaw)) > 0.2 and flat_speed() > 4.0, "a second finger turns the camera while running")
	finger(1, look + Vector2(120, 0), false)
	finger(2, button("jump"), true)
	await wait(0.25)
	check(player().velocity.y > 0.5 or not player().is_on_floor(), "jump works while running")
	finger(2, button("jump"), false)
	finger(0, stick, false)
	await wait(1.2)
	check(flat_speed() < 0.3, "lifting the finger stops him (%.1f m/s)" % flat_speed())
	# The bow button.
	finger(0, button("bow"), true)
	await wait(0.9)
	check(player().bow.drawing and player().bow.amount > 0.9, "holding the bow button draws the bow")
	finger(0, button("bow"), false)
	await wait(1.0)
	check(not player().bow.drawing, "lifting it shoots")
	# Pause while a finger is down must not leave the stick stuck.
	await put_on_road()
	finger(0, stick, true)
	drag(0, stick, stick + Vector2(0, -90))
	await wait(0.3)
	game.back_pressed.emit()
	await wait(0.2)
	finger(0, stick, false)
	await wait(0.2)
	game.back_pressed.emit()
	await wait(0.6)
	check(flat_speed() < 0.3, "he stands still after a pause (%.1f m/s)" % flat_speed())
	finger(0, stick, true)
	drag(0, stick, stick + Vector2(0, -90))
	await wait(0.8)
	check(flat_speed() > 4.0, "the stick works again after a pause (%.1f m/s)" % flat_speed())
	finger(0, stick, false)
	await wait(0.5)
	# Holding Jump in the air rises, as holding Space does.
	await put_on_road()
	player().set_flying(true)
	await wait(1.5)
	var low: float = player().global_position.y
	finger(0, button("jump"), true)
	await wait(1.5)
	check(player().global_position.y - low > 3.0, "holding Jump flies higher (%.1f m)" % (player().global_position.y - low))
	finger(0, button("jump"), false)
	player().set_flying(false)
	await put_on_road()
	await interaction()

func astras() -> void:
	var bar: Control = tree.current_scene.get_node("Hud").astra_bar
	var held: Array[int] = bar._held()
	check(held.size() == 7 and bar.is_visible_in_tree(), "all the arrows are on the row (%d)" % held.size())
	var words := [""]
	root.get_node("EventBus").hint.connect(func(text: String) -> void: words[0] = text)
	var slot := func(i: int) -> Vector2: return bar.get_global_transform() * bar._rect(i, held.size()).get_center()
	var chosen: int = player().bow.current
	var locked := -1
	var open := -1
	for i in held.size():
		if not player().bow.available(held[i]) and locked < 0:
			locked = i
		elif player().bow.available(held[i]) and held[i] != chosen:
			open = i
	if locked >= 0:
		await tap(slot.call(locked))
		check(player().bow.current == chosen and not str(words[0]).is_empty(), "a locked astra stays locked and says why: \"%s\"" % words[0])
	check(open >= 0, "an astra is unlocked after the Bal Kand")
	if open >= 0:
		await tap(slot.call(open))
		check(player().bow.current == held[open], "tapping it chooses it")
		player().bow.select(chosen)
	# The pause menu has a way out, which asks first.
	game.back_pressed.emit()
	await wait(0.4)
	var pause := tree.current_scene.get_node("PauseMenu")
	var leave: Button = pause.get_node("Root/Center/Panel/Margin/Box/Exit")
	check(leave.is_visible_in_tree(), "the pause menu offers Exit game")
	await tap(leave.get_global_rect().get_center())
	await wait(0.4)
	var ask := pause.get_node_or_null("ExitConfirm")
	check(ask != null, "tapping it asks first")
	if ask:
		var no: Button = ask.find_child("No", true, false)
		await tap(no.get_global_rect().get_center())
		await wait(0.3)
		check(pause.get_node_or_null("ExitConfirm") == null and pause.visible, "Keep playing goes back")
	game.back_pressed.emit()
	await wait(0.4)

func interaction() -> void:
	var person: Node3D = null
	for npc: Node in tree.current_scene.find_children("*", "Npc", true, false):
		if npc.talkable and npc.is_visible_in_tree():
			person = npc
			break
	check(person != null, "someone to talk to")
	if person == null:
		return
	player().place(Transform3D(Basis(), person.global_position + Vector3(0, 0.2, 1.3)))
	await wait(0.8)
	check(player().interactor.focus != null, "standing near offers an action")
	var rect: Rect2 = controls().interact_rect()
	check(rect.size.y >= 90.0 and Rect2(Vector2.ZERO, screen()).encloses(rect), "a large button is on screen: \"%s\"" % controls()._interact)
	var at: Vector2 = action_place()
	var box := tree.current_scene.get_node("DialogueBox")
	var said := [0]
	root.get_node("EventBus").dialogue_requested.connect(func(_l: PackedStringArray) -> void: said[0] += 1)
	for i in 4: # Quick repeated taps, on the button's place.
		await tap(at)
		if i == 0:
			check(box.visible, "tapping the button starts the talk")
	check(said[0] == 1, "repeated taps start it only once (%d)" % said[0])
	# One tap on the screen moves on by exactly one line.
	for i in 20:
		if not box.visible:
			break
		box.advance()
		await wait(0.1)
	# A fresh talk: one tap on the picture is exactly one line.
	player().place(Transform3D(Basis(), person.global_position + Vector3(0, 0.2, 1.3)))
	await wait(0.8)
	await tap(action_place())
	await wait(0.6)
	var line: int = box._index
	await tap(screen() * Vector2(0.5, 0.45))
	check(box.visible and box._index == line + 1, "one tap, one line (%d to %d)" % [line, box._index])
	for i in 20:
		if not box.visible:
			break
		box.advance()
		await wait(0.1)
	player().place(Transform3D(Basis(), person.global_position + Vector3(0, 0.3, 9.0)))
	await wait(0.6)
	check(player().interactor.focus == null and controls()._interact.is_empty(), "walking away hides the button")

func keyboard() -> void:
	check(not controls().visible, "no touch controls on a computer")
	await put_on_road()
	for way: Array in [[KEY_W, Vector3(0, 0, -1)], [KEY_S, Vector3(0, 0, 1)], [KEY_A, Vector3(-1, 0, 0)], [KEY_D, Vector3(1, 0, 0)], [KEY_UP, Vector3(0, 0, -1)]]:
		player().camera_rig.yaw = 0.0
		key(way[0], true)
		await wait(0.7)
		check((player().velocity * Vector3(1, 0, 1)).normalized().dot(way[1]) > 0.9, "%s key moves" % OS.get_keycode_string(way[0]))
		key(way[0], false)
		await wait(0.5)
	key(KEY_SPACE, true)
	await wait(0.2)
	check(player().velocity.y > 0.5 or not player().is_on_floor(), "Space jumps")
	key(KEY_SPACE, false)
	await wait(1.2)
	mouse(true)
	await wait(0.9)
	check(player().bow.drawing, "the left mouse button draws the bow")
	mouse(false)
	await wait(0.8)
	var person: Node3D = null
	for npc: Node in tree.current_scene.find_children("*", "Npc", true, false):
		if npc.talkable and npc.is_visible_in_tree():
			person = npc
			break
	player().place(Transform3D(Basis(), person.global_position + Vector3(0, 0.2, 1.3)))
	await wait(0.8)
	check(tree.current_scene.get_node("Hud/Play/Prompt").visible, "the [E] prompt shows")
	key(KEY_E, true)
	await wait(0.2)
	key(KEY_E, false)
	check(tree.current_scene.get_node("DialogueBox").visible, "E starts the talk")

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = to_window(screen() * 0.5)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

## One battle of the War section, started and walked with fingers.
func war() -> void:
	root.get_node("SettingsManager").test_unlock_all = true
	await enter_war("hanuman")
	await wait(1.0)
	check(controls().is_visible_in_tree(), "war: touch controls are shown")
	var stick := Vector2(200, screen().y - 200)
	var from: Vector3 = player().global_position
	finger(0, stick, true)
	drag(0, stick, stick + Vector2(0, -95))
	await wait(1.0)
	check(player().global_position.distance_to(from) > 3.0 and flat_speed() > 4.0, "war: the stick runs (%.1f m/s)" % flat_speed())
	finger(1, button("block"), true)
	await wait(0.3)
	check(player().blocking, "war: the shield button blocks while walking")
	finger(1, button("block"), false)
	finger(0, stick, false)
	await wait(0.4)
	finger(0, button("bow"), true)
	await wait(0.15)
	check(player().model != null and not player().bow.drawing, "war: the gada button swings, no bow")
	finger(0, button("bow"), false)
	await war_astras()

func enter_war(hero: String) -> void:
	game.start_war(hero, "ravana")
	var loader := root.get_node("SceneLoader")
	await tree.process_frame
	for i in 6000:
		await tree.process_frame
		if tree.current_scene == null or loader.is_covering() or tree.current_scene.name == "":
			continue
		var scene := tree.current_scene
		if not scene is WarLevel:
			continue
		if scene.cinema.playing:
			scene.cinema.skip()
		elif scene.dialogue.visible:
			scene.dialogue.advance()
		elif game.state == 1:
			break

## Rama's war, with a notch: every slot chooses its own arrow, and the bow
## then looses that one.
func war_astras() -> void:
	await enter_war("rama")
	await wait(1.0)
	notch()
	await wait(0.3)
	var bar: Control = tree.current_scene.get_node("Hud").astra_bar
	var held: Array[int] = bar._held()
	check(held.size() == 6, "war: the arrow and five astras on the row (%d)" % held.size())
	var fired := [""]
	root.get_node("EventBus").arrow_shot.connect(func(shot: Node) -> void: fired[0] = String(shot.data.id))
	var stick := Vector2(330, screen().y - 200)
	finger(0, stick, true) # One thumb walks while the other chooses.
	for i in [1, 2, 3, 4, 5, 0]:
		var id := String(player().bow.arrows[held[i]].id)
		var rect: Rect2 = bar._rect(i, held.size())
		# A thumb lands a little high of the slot, or near its corner.
		var spot: Vector2 = bar.get_global_transform() * Vector2(rect.position.x + rect.size.x * (0.1 if i % 2 else 0.9), rect.position.y - 18.0)
		await tap(spot, 1)
		player().energy.value = player().energy.maximum # Enough for every astra.
		check(player().bow.current == held[i], "war: tapping %s chooses it" % id)
		finger(1, button("bow"), true)
		await wait(1.0)
		finger(1, button("bow"), false)
		await wait(0.8)
		check(fired[0] == id, "war: the bow looses %s (got %s)" % [id, fired[0]])
	finger(0, stick, false)
