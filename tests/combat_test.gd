extends Node
## The six astras, the fights that need one, and the weather.

var _failed := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null

	print("== Unlocking")
	SaveManager.new_game()
	var level := await _enter("ch9_m01")
	var player := GameManager.player as Player
	var bow := player.bow
	_check(bow.arrows.size() == 7, "the plain arrow and six astras")
	_check(_names(bow) == "normal", "a new game has only the plain arrow (%s)" % _names(bow))
	_check((level.get_node("Hud") as Hud).astra_bar._held().size() == 7, "the row shows the locked astras")
	SaveManager.complete_mission("ch10_m03")
	_check(_names(bow) == "normal,agni,varuna,vayu,manava", "Vishwamitra's gift (%s)" % _names(bow))
	SaveManager.complete_mission("ch2_m06")
	_check(_names(bow) == "normal,agni,varuna,vayu,manava,aindra", "Agastya's gift (%s)" % _names(bow))
	SaveManager.data["completed_missions"] = ["ch1_m01"]
	_check(Astra.unlocked(bow.arrows[2]), "an older save that is past Vishwamitra has his gift")
	SaveManager.data["completed_missions"] = ["ch9_m01", "ch10_m03", "ch2_m06"]

	print("== Powers")
	SaveManager.data["completed_missions"] = ["ch9_m01", "ch10_m03", "ch2_m06"]
	level = await _enter("ch2_m02")
	player = GameManager.player
	bow = player.bow
	print("== Cooldown")
	_check(GameManager.state == GameManager.State.PLAYING, "the mission is being played")
	player.energy.value = player.energy.maximum
	bow.select(2)
	await _shoot(bow)
	_check(bow.recharging(2) > 3.0, "Varuna is gathering power after a shot (%.1f)" % bow.recharging(2))
	var energy := player.energy.value
	await _shoot(bow)
	_check(player.energy.value >= energy, "it cannot be loosed again yet")
	_check(not bow.available(6), "the Brahmastra cannot be chosen freely")

	for i in [1, 2, 3, 4, 5]:
		var near := _foe(level, "heavy_demon", player.global_position + Vector3(0, 0, -12))
		var far := _foe(level, "heavy_demon", player.global_position + Vector3(2.5, 0, -12))
		await _wait(0.3)
		var start := near.global_position
		var health := far.health.value
		_strike(level, player, bow.arrows[i], near)
		await _wait(0.6)
		match String(bow.arrows[i].id):
			"agni": _check(far.health.value < health and near._burn > 0.0, "Agni burns, and spreads")
			"varuna": _check(far._soak > 0.0 and near._soak > 0.0 and Weather.current.kind == "rain", "Varuna drenches and brings rain")
			"vayu": _check(near.global_position.distance_to(start) > 3.0, "Vayu pushes (%.1f m)" % near.global_position.distance_to(start))
			"manava": _check(near.global_position.distance_to(start) > 8.0, "Manava flings far (%.1f m)" % near.global_position.distance_to(start))
			"aindra": _check(far.health.value < health or not far.is_in_group("enemy"), "Aindra's lightning strikes those around")
		near.free()
		far.free()

	print("== Fights that need an astra")
	for row: Array in [["subahu", "agni"], ["khara", "aindra"], ["kumbhakarna", "aindra"], ["ravana", "brahma"]]:
		bow.granted = &""
		bow.select(0)
		var foe := _foe(level, row[0], player.global_position + Vector3(0, 0, -14))
		await _wait(0.2)
		for i in 60:
			foe.take_hit(100.0, foe.global_position + Vector3.UP, player, bow.arrows[0])
		_check(not foe.health.is_dead(), "%s does not fall to plain arrows (%d left)" % [row[0], foe.health.value])
		_check(String(bow.arrow().id) == row[1] and String(bow.granted) == row[1], "%s is lent the %s arrow" % [row[0], row[1]])
		var shots := 0
		while not foe.health.is_dead() and shots < 8:
			shots += 1
			foe.take_hit(bow.arrow().min_damage, foe.global_position + Vector3.UP, player, bow.arrow())
		_check(foe.health.is_dead() and shots <= 6, "%s falls to it in %d shots" % [row[0], shots])
		_check(bow.granted == &"", "the lent arrow is taken back")
		foe.free()

	print("== Weather")
	for mission: String in ["ch9_m01", "ch10_m05", "ch3_m07", "ch1_m03"]:
		Weather.current.begin(mission, true)
		await _wait(0.1)
		var rain: CPUParticles3D = Weather.current._rain
		_check(rain.emitting == (Weather.current.kind in ["rain", "storm"]), "%s: %s" % [mission, Weather.current.kind])
	Weather.current.begin("ch9_m01", true)
	Weather.current.borrow("rain", 0.5)
	_check(Weather.current.kind == "rain", "a shower starts")
	await _wait(0.8)
	_check(Weather.current.kind == "clear", "and passes")

	print("RESULT: ", "ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	tree.quit(_failed)

func _names(bow: BowController) -> String:
	var held := PackedStringArray()
	for i in bow.arrows.size():
		if bow.available(i):
			held.append(String(bow.arrows[i].id))
	return ",".join(held)

func _shoot(bow: BowController) -> void:
	bow.player.touch_shoot = true
	await _wait(1.0)
	bow.player.touch_shoot = false
	await _wait(0.6)

func _foe(level: Node, id: String, at: Vector3) -> Enemy:
	var foe: Enemy = EnemySpawner.ENEMY.instantiate()
	foe.data = load("res://resources/enemies/%s.tres" % id)
	foe.arrow = load("res://resources/arrows/normal.tres")
	foe.position = at + Vector3.UP * 0.5
	level.add_child(foe)
	return foe

func _strike(level: Node, player: Player, data: ArrowData, foe: Enemy) -> void:
	var shot: Arrow = BowController.ARROW_SCENE.instantiate()
	level.add_child(shot)
	var aim := foe.global_position + Vector3.UP * 1.0
	shot.launch(aim + Vector3(0, 0, 1.5), Vector3(0, 0, -1), 0.5, data, player)

func _enter(mission: String) -> Level:
	SaveManager.data["mission"] = mission
	SaveManager.data["seen_films"] = range(1, 13)
	SaveManager.save_game()
	GameManager.continue_game()
	await get_tree().process_frame
	while SceneLoader.busy or get_tree().current_scene == null:
		await get_tree().process_frame
	await _wait(3.0)
	# Leave any opening talk behind: these checks are about play.
	var box := get_tree().current_scene.get_node_or_null("DialogueBox")
	if box:
		box.queue_free()
	GameManager.state = GameManager.State.PLAYING
	await _wait(0.5)
	return get_tree().current_scene

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
