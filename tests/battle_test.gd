extends Node
## The fighting armies: in the War section and in the story's battles.

var _failed := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	SaveManager.new_game()

	print("== War section")
	GameManager.start_war("rama", "ravana")
	var level := await _level() as WarLevel
	level.skip_scene()
	level.skip_scene()
	await _playing(level)
	var army := level.army
	var player := GameManager.player as Player
	_check(army.fighters.size() > 100, "%d warriors on the field" % army.fighters.size())
	var names := PackedStringArray()
	for i in player.bow.arrows.size():
		if player.bow.available(i):
			names.append(String(player.bow.arrows[i].id))
	_check(names.size() == 6, "Rama brings his astras to war (%s)" % ",".join(names))
	player.health.invulnerable = true
	var start := [army.alive(0), army.alive(1)]
	var seen := {}
	for i in 30:
		await _wait(1.0)
		for f in army.fighters:
			seen[f.state] = true
	var fighting := 0
	var standing := 0
	for f in army.fighters:
		if f.state < BattleSwarm.DEAD:
			standing += 1
			fighting += int(f.state != BattleSwarm.MARCH)
	_check(fighting > standing / 3, "the armies are locked in battle (%d of %d fighting)" % [fighting, standing])
	_check(army.alive(0) > start[0] / 2, "the Vanar Sena holds its ground")
	for state: Array in [[BattleSwarm.ATTACK, "attack"], [BattleSwarm.BLOCK, "block"], [BattleSwarm.HURT, "are hurt"], [BattleSwarm.BACK, "spring back"], [BattleSwarm.DEAD, "fall"]]:
		_check(seen.has(state[0]), "warriors %s" % state[1])
	var astray := 0
	for f in army.fighters:
		astray += int(f.state < BattleSwarm.DEAD and (absf(f.at.x - army.centre.x) > army.field.x * 0.5 + 5.0))
	_check(astray == 0, "nobody wanders off the field")

	print("== The hero's weapons")
	var foe := _rakshasa(army)
	var from := Vector3(foe.at.x, foe.height + 1.0, foe.at.y + 4.0)
	var health := foe.health
	var shot: Arrow = BowController.ARROW_SCENE.instantiate()
	level.add_child(shot)
	shot.launch(from, Vector3(0, 0, -1), 0.8, player.bow.arrows[0], player)
	await _wait(0.5)
	var hurt := 0
	for f in army.fighters:
		hurt += int(f.side == 1 and (f.health < 45.0 or f.state >= BattleSwarm.DEAD))
	_check(not is_instance_valid(shot) and hurt > 0, "an arrow strikes a warrior (%.0f before)" % health)
	var before := army.struck_by_player
	foe = _rakshasa(army)
	var burst: Arrow = BowController.ARROW_SCENE.instantiate()
	level.add_child(burst)
	burst.launch(Vector3(foe.at.x, foe.height + 4.0, foe.at.y), Vector3.DOWN, 1.0, player.bow.arrows[6], player)
	await _wait(1.0)
	_check(army.struck_by_player - before >= 8, "the Brahmastra fells many (%d)" % (army.struck_by_player - before))

	print("== They turn on Rama")
	player.health.invulnerable = false
	player.health.value = player.health.maximum
	foe = _rakshasa(army)
	player.global_position = Vector3(foe.at.x, foe.height + 0.2, foe.at.y + 1.5)
	var least := player.health.value
	for i in 16:
		await _wait(0.5)
		least = minf(least, player.health.value)
	_check(least < player.health.maximum, "rakshasas strike him (lowest %.0f of %.0f)" % [least, player.health.maximum])
	army.rout()
	await _wait(1.0)
	_check(army.alive(1) <= army.fighters.size() and army.routed, "the beaten army runs")

	print("== Story battles")
	for mission: String in Battles.LIST:
		GameManager.battle = {}
		SaveManager.data["mission"] = mission
		var done := []
		for number in GameManager.STORY:
			for entry in GameManager.chapter(number).missions:
				if entry.id != mission:
					done.append(entry.id)
		SaveManager.data["completed_missions"] = done
		SaveManager.save_game()
		GameManager.continue_game()
		var story := await _level() as Level
		await _wait(2.0)
		for i in 60:
			if story.battle != null and not story.battle.fighters.is_empty():
				break
			story.cinematics._skip = true
			for child in story.get_children():
				if child is DialogueBox:
					child.queue_free()
			if MissionManager.is_switching():
				EventBus.dialogue_finished.emit()
			GameManager.state = GameManager.State.PLAYING
			await _wait(0.5)
		await _wait(1.0)
		var found := story.battle
		if found == null or found.fighters.is_empty():
			print("     state ", GameManager.state, " due '", story._battle_due, "' switching ", MissionManager.is_switching(), " battle ", found)
		print("     at ", MissionManager.mission.id if MissionManager.mission else "none")
		if found == null or found.fighters.is_empty():
			_check(false, "%s has its battle" % mission)
			continue
		var on_ground := 0
		var low := 0
		for f in found.fighters:
			on_ground += int(f.state != BattleSwarm.GONE)
			low += int(f.height < -1.0)
		var ys := found.fighters.map(func(f: BattleSwarm.Fighter) -> float: return f.height)
		_check(on_ground == found.fighters.size(), "%s: %d warriors, ground %.1f to %.1f, player at %.1f" % [mission, on_ground, ys.min(), ys.max(), GameManager.player.global_position.y])

	print("RESULT: ", "ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	tree.quit(_failed)

func _rakshasa(army: BattleSwarm) -> BattleSwarm.Fighter:
	for f in army.fighters:
		if f.side == 1 and f.state < BattleSwarm.DEAD:
			return f
	return army.fighters[-1]

func _level() -> Node:
	await get_tree().process_frame
	while SceneLoader.busy or get_tree().current_scene == null:
		await get_tree().process_frame
	await _wait(1.0)
	return get_tree().current_scene

func _playing(level: WarLevel) -> void:
	for i in 60:
		if GameManager.state == GameManager.State.PLAYING and not level.dialogue.visible:
			return
		level.skip_scene()
		await _wait(0.5)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
