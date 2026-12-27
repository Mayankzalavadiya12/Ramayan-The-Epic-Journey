extends Node
## How long the armies hold with an idle hero, and what the player's skill meets.
var tree: SceneTree
var failed := 0
func _ready() -> void:
	_go.call_deferred()
func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	failed += int(not ok)
func _level() -> WarLevel:
	await tree.scene_changed
	var level := tree.current_scene as WarLevel
	while SceneLoader.busy:
		await tree.process_frame
	for i in 80:
		if level._fighting and GameManager.state == GameManager.State.PLAYING:
			break
		level.skip_scene()
		await tree.create_timer(0.5).timeout
	return level
func _go() -> void:
	tree = get_tree()
	reparent(tree.root)
	tree.current_scene = null
	SaveManager.slot = 99
	SaveManager.new_game()
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	GameManager.start_war("rama", "ravana")
	var level := await _level()
	var player: Player = GameManager.player
	player.health.invulnerable = true
	var told := 0.0
	while not level.over and level.seconds < 900.0:
		await tree.create_timer(0.5).timeout
		player.health.value = player.health.maximum
		if level.seconds > told:
			told += 60.0
			print("    %.0f s: vanara %d rakshasa %d" % [level.seconds, level.army.alive(0), level.army.alive(1)])
	print("    idle hero: the sena broke after %.0f s; wave %d, vanara %d of %d, won %s, state %d" % [level.seconds, level._wave + 1, level.army.alive(0), level._sena_at_first, level.war_end.visible, GameManager.state])
	_check(level.over and level.seconds > 240.0 and level.seconds < 720.0, "an idle hero loses the war, but not at once")
	GameManager.start_war("rama", "ravana")
	level = await _level()
	print("== Shields")
	await tree.create_timer(4.0).timeout
	var data: EnemyData = load("res://resources/enemies/forest_demon.tres").duplicate()
	data.guard = 1.0
	data.health = 1000.0
	var foe: Enemy = EnemySpawner.ENEMY.instantiate()
	foe.data = data
	foe.arrow = load("res://resources/arrows/normal.tres")
	foe.position = GameManager.player.global_position + Vector3(0, 0.2, -6)
	level.add_child(foe)
	foe.set_physics_process(false)
	foe.model.turn_to(GameManager.player.global_position - foe.global_position, 1.0)
	await tree.create_timer(0.5).timeout
	var chest := foe.global_position + Vector3.UP
	var full := foe.health.value
	foe.take_hit(30.0, chest, GameManager.player, load("res://resources/arrows/normal.tres"))
	_check(full - foe.health.value < 5.0, "a shield turns a common arrow (%.1f lost)" % (full - foe.health.value))
	full = foe.health.value
	foe.take_hit(30.0, chest, GameManager.player, load("res://resources/arrows/agni.tres"))
	_check(full - foe.health.value >= 29.0, "an astra gets through")
	var was := foe.health.value
	foe.take_hit(30.0, foe.global_position + Vector3.UP * 1.75, GameManager.player, load("res://resources/arrows/normal.tres"))
	_check(was - foe.health.value >= 59.0, "so does a head shot")
	print("RESULT: ", "ALL PASSED" if failed == 0 else "%d FAILED" % failed)
	tree.quit(failed)
