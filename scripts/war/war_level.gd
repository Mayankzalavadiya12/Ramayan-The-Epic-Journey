class_name WarLevel
extends Level
## A battle before the gates of Lanka: the hero and the vanara sena against the
## rakshasa army, and then against one great enemy. It plays the six missions
## and the free battles.

const SOLDIER := preload("res://scripts/war/soldier.gd")
const DIALOGUE := preload("res://scenes/ui/dialogue_box.tscn")
const ARROW := preload("res://resources/arrows/normal.tres")
const FIRE_ARROW := preload("res://resources/arrows/agni.tres")
const ARENA := 34.0
## The great warriors of the sena: model, name, colour laid over the model.
const CAPTAINS := [["sugriva", "Sugriva", Color(0, 0, 0, 0)], ["angada", "Angada", Color(0, 0, 0, 0)],
	["sumantra", "Vibhishana", Color(0, 0, 0, 0)], ["jambavan", "Jambavan", Color(0, 0, 0, 0)]]
## Seconds within which a mission earns its third star.
const PAR := [200.0, 220.0, 230.0, 230.0, 250.0, 290.0]

var hero_id := "rama"
var foe_id := "ravana"
var mission_id := ""
var mission := {}
var boss: Enemy
var over := false
var kills := 0
var seconds := 0.0
var combat := WarCombat.new()
var cinema := WarCinema.new()
var dialogue: DialogueBox
var _spawner: EnemySpawner
var _sena_size := 8
var _reserve := 8
var _reinforce := 12.0
var _power_wait := 9.0
var _raged := false
var _held := false
var _fighting := false
var _announced := false

@onready var war_end: WarEnd = $WarEnd
@onready var hud: Hud = $Hud

func _ready() -> void:
	if not GameManager.battle.is_empty():
		hero_id = GameManager.battle["hero"]
		foe_id = GameManager.battle["foe"]
		mission_id = GameManager.battle.get("mission", "")
	elif SaveManager.data.is_empty(): # Started directly from the editor.
		SaveManager.new_game()
		GameManager.battle = {"hero": hero_id, "foe": foe_id}
	mission = WarCatalog.mission(mission_id)
	_started = true
	MissionManager.stop()
	WarField.build(self, ARENA)
	_apply_quality()
	SettingsManager.changed.connect(_apply_quality)
	EventBus.player_defeated.connect(_on_hero_fallen)
	EventBus.boss_engaged.connect(_on_boss_engaged)
	EventBus.boss_defeated.connect(_on_boss_fallen)
	EventBus.progress.connect(_on_progress)
	AudioManager.ambience(ambience)
	AudioManager.music("music_war")
	dialogue = DIALOGUE.instantiate()
	add_child(dialogue)
	cinema.dialogue = dialogue
	add_child(cinema)
	_setup_hero()
	add_child(combat)
	combat.setup(self, WarCatalog.HEROES[hero_id])
	_deploy_sena()
	_setup_enemies()
	_open()

## The flight over the two armies, the words before battle, and the conch.
func _open() -> void:
	GameManager.state = GameManager.State.CINEMATIC
	var first_view := Vector3(-8, 30, 66)
	cinema.camera.look_at_from_position(first_view, Vector3(0, 8, -40))
	cinema.camera.make_current()
	await SceneLoader.until_revealed()
	if not is_inside_tree():
		return
	AudioManager.play("war_drums", -2.0, 0.0)
	var shots := [[Vector3(-8, 30, 66), Vector3(6, 17, 40), Vector3(0, 8, -40), Vector3(0, 3, -30), 4.5]]
	if not mission.is_empty():
		shots.append([Vector3(-30, 11, 30), Vector3(-34, 8, -16), Vector3(-66, 0, 14), Vector3(-62, 0, -12), 4.0])
		shots.append([Vector3(7, 3.0, -8), Vector3(2.4, 2.4, 9.0), Vector3(0, 2, -30), Vector3(0, 1.4, 14), 3.5])
	await cinema.fly(shots)
	if not is_inside_tree():
		return
	AudioManager.play("war_cry", -4.0, 0.0)
	GameManager.state = GameManager.State.PLAYING
	await _talk(mission.get("intro", []))
	_fighting = true
	_announce("Break the rakshasa army")
	# The name of the battle fades before the first wave is called.
	await get_tree().create_timer(2.6, false).timeout
	# The ground must be in the physics world before the demons look for it.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_spawner.activate()

## Plays spoken lines and waits until they end.
func _talk(lines: Array) -> void:
	if lines.is_empty() or not is_inside_tree():
		return
	var request := PackedStringArray()
	for line: Array in lines:
		request.append("%s|%s|%s" % [line[0], line[1], line[1]])
	EventBus.dialogue_requested.emit(request)
	await EventBus.dialogue_finished

## Skips the camera flight or the line that is being spoken.
func skip_scene() -> void:
	cinema.skip()
	if dialogue.visible:
		dialogue.advance()

func _setup_hero() -> void:
	var hero: Dictionary = WarCatalog.HEROES[hero_id]
	player.become_hero(hero)
	player.place($Spawn.global_transform)
	if hero_id != "rama":
		hud.get_node("Play/Portrait").texture = load("res://assets/textures/ui/portrait_%s.png" % hero_id)
	var keys: Label = hud.get_node("Play/Keys")
	keys.text = "WASD move   Space jump   Ctrl dodge   Left mouse: bow   F astra   V shield   R sword   Esc pause"
	if hero["mace"]:
		hud.touch.bow_icon = load("res://assets/textures/ui/icon_mace.png")
		keys.text = "WASD move   Space jump   Ctrl dodge   Left mouse: gada   F astra   V shield   R gada blow   Esc pause"
		hud.arrow_name.text = "Gada"
		hud.arrow_name.modulate = Color(1.0, 0.86, 0.5)

func _deploy_sena() -> void:
	_sena_size = mission.get("sena", 9)
	if SettingsManager.quality == 0:
		_sena_size = ceili(_sena_size * 0.6)
	var captains := CAPTAINS.filter(func(c: Array) -> bool: return c[1] != WarCatalog.HEROES[hero_id]["name"])
	for i in _sena_size:
		var row := i / 4
		var column := i % 4
		var slot := Vector3((column - 1.5) * 2.6, 0, row * 2.2 - 2.0)
		var captain: Array = captains[i] if i < captains.size() else ["vanara", "", Color(0, 0, 0, 0)]
		_add_soldier(captain, slot, $Spawn.position + slot)

func _add_soldier(who: Array, slot: Vector3, at: Vector3) -> void:
	var soldier: Soldier = SOLDIER.new()
	soldier.model_name = who[0]
	soldier.title = who[1]
	soldier.tint = who[2]
	soldier.captain = not soldier.title.is_empty()
	soldier.slot = slot
	soldier.position = at
	add_child(soldier)

func _setup_enemies() -> void:
	# Free battles keep the plain strength.
	var harm: float = [0.8, 1.0, 1.2, 1.35, 1.5][int(mission["difficulty"]) - 1] if not mission.is_empty() else 1.0
	var kinds := {}
	for pair: Array in [["d", "forest_demon"], ["a", "demon_archer"], ["h", "heavy_demon"]]:
		var data: EnemyData = load("res://resources/enemies/%s.tres" % pair[1]).duplicate()
		data.damage *= harm
		kinds[pair[0]] = data
	if not foe_id.is_empty():
		kinds["B"] = WarCatalog.foe_data(foe_id)
		kinds["B"].damage *= harm
	_spawner = EnemySpawner.new()
	_spawner.position = Vector3(0, 0, -14)
	_spawner.radius = 7.0
	_spawner.arrow = ARROW
	var waves: Array[EnemyWave] = []
	for letters: String in mission.get("waves", ["dddda", "dddha", "Bdd"]):
		var list: Array = []
		for letter in letters:
			list.append(kinds[letter])
		var wave := EnemyWave.new()
		wave.enemies.assign(list)
		waves.append(wave)
	_spawner.waves = waves
	_spawner.finished.connect(_on_waves_finished)
	add_child(_spawner)

func title() -> String:
	if not mission.is_empty():
		return tr(mission["name"])
	return tr("%s vs %s") % [tr(WarCatalog.HEROES[hero_id]["name"]), tr(WarCatalog.FOES[foe_id]["name"])]

func _announce(goal: String) -> void:
	var data := MissionData.new()
	data.title = title()
	data.quiet = true
	var objective := ObjectiveData.new()
	objective.text = goal
	EventBus.mission_started.emit(data)
	EventBus.objective_changed.emit(objective, 0)
	if not _announced:
		_announced = true
		hud._show_banner("War", title())

func _on_boss_engaged(_display_name: String, health: HealthComponent) -> void:
	# Ravana holds the nectar of life: only the Brahmastra can end him.
	if mission_id == "m6":
		health.floor_value = health.maximum * 0.1
	# The signal comes while the enemy is still being set up.
	_find_boss.call_deferred()

## The great enemy enters: the camera circles him and he speaks.
func _find_boss() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.data.boss:
			boss = enemy
	if boss == null:
		return
	Soldier.paint(boss.model, WarCatalog.FOES[foe_id]["tint"])
	await _between_blows()
	if over or not is_instance_valid(boss):
		return
	GameManager.state = GameManager.State.CINEMATIC
	AudioManager.play("war_drums", 0.0, 0.0)
	AudioManager.play("roar", -6.0, 0.0)
	boss.model.turn_to(player.global_position - boss.global_position, 1.0)
	var size := boss.data.scale
	await cinema.orbit(boss.global_position + Vector3.UP * (size - 0.6), 3.4 + size * 1.8, 0.8 + size * 0.5, 3.0, true, true)
	if not is_inside_tree():
		return
	GameManager.state = GameManager.State.PLAYING
	await _talk(mission.get("boss", []))
	_announce(tr("Defeat %s") % tr(WarCatalog.FOES[foe_id]["name"]))

## A cinema moment waits until an astra or other talk is over.
func _between_blows() -> void:
	while is_inside_tree() and (combat.casting or cinema.playing or dialogue.visible):
		await get_tree().process_frame

## An astra has struck the great enemy: now he can fall.
func release_boss() -> void:
	if is_instance_valid(boss):
		boss.health.floor_value = 0.0

func _physics_process(delta: float) -> void:
	if over or not _fighting or GameManager.state != GameManager.State.PLAYING:
		return
	seconds += delta
	_reinforce -= delta
	if _reinforce <= 0.0:
		_reinforce = 12.0
		var alive := get_tree().get_nodes_in_group("ally").size()
		while _reserve > 0 and alive < _sena_size - 2:
			_reserve -= 1
			alive += 1
			var slot := Vector3(randf_range(-5, 5), 0, randf_range(-1, 3))
			_add_soldier(["vanara", "", Color(0, 0, 0, 0)], slot, $Spawn.position + slot + Vector3(0, 0, 4))
	if not is_instance_valid(boss) or boss.state == Enemy.State.FALLEN:
		return
	if not _held and boss.health.floor_value > 0.0 and boss.health.value <= boss.health.floor_value + 0.5:
		_reveal_secret()
		return
	# If the astra was missed or spent on others, it fills again.
	if _held and boss.health.floor_value > 0.0:
		combat.charge(9.0 * delta)
	_power_wait -= delta
	var power: String = WarCatalog.FOES[foe_id]["power"]
	if power == "rage" and not _raged and boss.health.value < boss.health.maximum * 0.5:
		_rage()
	if _power_wait > 0.0 or combat.casting:
		return
	match power:
		"vanish":
			_power_wait = 11.0
			_vanish()
		"slam":
			_power_wait = 8.0
			_slam()
		"rage":
			_power_wait = 9.0
			_volley()

func _reveal_secret() -> void:
	_held = true
	combat.astra = WarCombat.FULL
	await _talk([["Vibhishana", "war6_secret"]])
	EventBus.hint.emit("Use the Brahmastra now!")
	_announce("Strike with the Brahmastra")

## Indrajit hides by his magic and appears somewhere else.
func _vanish() -> void:
	var enemy := boss
	EventBus.hint.emit(tr("%s has vanished!") % tr(WarCatalog.FOES[foe_id]["name"]))
	AudioManager.play("thunder", -10.0)
	WarFx.burst(self, enemy.global_position + Vector3.UP, Color(0.35, 0.3, 1.0), 30, 0.5, 4.0)
	enemy.visible = false
	enemy.shape.disabled = true
	enemy.set_physics_process(false)
	await get_tree().create_timer(1.6, false).timeout
	if not is_instance_valid(enemy):
		return
	if enemy.state != Enemy.State.FALLEN:
		var angle := randf() * TAU
		var at := player.global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(10.0, 15.0)
		at.x = clampf(at.x, -ARENA + 4.0, ARENA - 4.0)
		at.z = clampf(at.z, -ARENA + 4.0, ARENA - 4.0)
		at.y = 0.2
		enemy.global_position = at
		enemy.reset_physics_interpolation()
		enemy.shape.disabled = false
		enemy.set_physics_process(true)
		WarFx.burst(self, at + Vector3.UP, Color(0.35, 0.3, 1.0), 30, 0.5, 4.0)
	enemy.visible = true

## The giant raises his weapon, the ground glows, and then it breaks.
func _slam() -> void:
	var enemy := boss
	var radius := 3.5 + enemy.data.scale * 1.4
	if enemy.global_position.distance_to(player.global_position) > radius + 4.0:
		_power_wait = 1.0
		return
	enemy.set_physics_process(false)
	enemy.velocity = Vector3.ZERO
	enemy.model.set_move(0.0)
	enemy.model.action(&"Sword_Attack", 0.65)
	var at := enemy.global_position
	WarFx.ring(self, at, radius, Color(1.0, 0.2, 0.05, 1.0), 1.3)
	AudioManager.play_at("growl", at, 6.0, 0.55)
	await get_tree().create_timer(1.2, false).timeout
	if not is_instance_valid(enemy) or enemy.state == Enemy.State.FALLEN:
		return
	enemy.set_physics_process(true)
	if over or GameManager.state != GameManager.State.PLAYING:
		return
	WarFx.dust(self, at, radius)
	WarFx.ring(self, at, radius, Color(1.0, 0.6, 0.2), 0.35)
	AudioManager.play("explosion", -4.0)
	player.camera_rig.shake(0.9)
	# A jump or a dodge saves the hero.
	if player.global_position.distance_to(at) < radius and player.is_on_floor():
		player.take_hit(enemy.data.damage * 1.3, at, enemy)
	for ally: Node3D in get_tree().get_nodes_in_group("ally"):
		if ally.global_position.distance_to(at) < radius:
			ally.take_hit(enemy.data.damage, at, enemy)

## Ravana looses a fan of burning arrows.
func _volley() -> void:
	var enemy := boss
	var from := enemy.global_position + Vector3.UP * 2.2
	EventBus.hint.emit("Ravana looses burning arrows. Move!")
	WarFx.flash(self, from, Color(1.0, 0.3, 0.05), 5.0, 9.0)
	await get_tree().create_timer(0.9, false).timeout
	if over or not is_instance_valid(enemy) or enemy.state == Enemy.State.FALLEN:
		return
	from = enemy.global_position + Vector3.UP * 2.0
	var aim := (player.global_position + Vector3.UP - from).normalized()
	AudioManager.play("fire_arrow", -4.0)
	for i in 5:
		var direction := aim.rotated(Vector3.UP, (i - 2) * 0.13)
		var shot: Arrow = Enemy.ARROW_SCENE.instantiate()
		add_child(shot)
		shot.mask = 1 | 2
		shot.launch(from + direction, direction, 0.0, FIRE_ARROW, enemy)
		shot.damage = enemy.data.damage * 0.8

## At half strength Ravana becomes faster and calls his guards.
func _rage() -> void:
	_raged = true
	EventBus.hint.emit("Ravana is furious. His guards are coming!")
	AudioManager.play("conch", -6.0)
	boss.data.attack_cooldown *= 0.7
	var demon: EnemyData = load("res://resources/enemies/forest_demon.tres")
	for side: float in [-6.0, 6.0]:
		var guard: Enemy = EnemySpawner.ENEMY.instantiate()
		guard.data = demon
		guard.arrow = ARROW
		guard.alert = true
		guard.position = Vector3(side, 0.2, -ARENA + 6.0)
		add_child(guard)

func _on_progress(kind: StringName, _id: StringName) -> void:
	if kind == &"defeat":
		kills += 1

func _on_waves_finished() -> void:
	# Battles with a great enemy end when he falls.
	if foe_id.is_empty():
		_win(player.global_position)

func _on_boss_fallen() -> void:
	_win(boss.global_position if is_instance_valid(boss) else player.global_position)

func _win(at: Vector3) -> void:
	if over or player.health.is_dead():
		return
	over = true
	player.shielded = true
	player.health.invulnerable = true
	var count := 0
	if mission.is_empty():
		WarCatalog.mark_won(hero_id, foe_id)
	else:
		count = 1 + int(player.health.value >= player.health.maximum * 0.5) + int(seconds <= PAR[WarCatalog.mission_index(mission_id)])
		WarCatalog.set_stars(mission_id, count)
	AudioManager.music("music_calm")
	AudioManager.play("mission_complete", -4.0, 0.0)
	await _between_blows()
	if not is_inside_tree():
		return
	# The last blow is seen slowly, from all sides.
	GameManager.state = GameManager.State.CINEMATIC
	var base := Engine.time_scale
	Engine.time_scale = base * 0.3
	await cinema.orbit(at + Vector3.UP, 7.0, 2.6, 2.6)
	Engine.time_scale = base
	if not is_inside_tree():
		return
	AudioManager.play("war_cry", -4.0, 0.0)
	GameManager.state = GameManager.State.PLAYING
	await _talk(mission.get("win", []))
	if not is_inside_tree():
		return
	GameManager.state = GameManager.State.MENU
	war_end.open(true, self, count)

func _on_hero_fallen() -> void:
	if over:
		return
	over = true
	await get_tree().create_timer(2.4, false).timeout
	war_end.open(false, self, 0)

func goals() -> Array[Vector3]:
	var result: Array[Vector3] = []
	if over:
		return result
	if is_instance_valid(boss) and boss.visible and boss.state != Enemy.State.FALLEN:
		result.append(boss.global_position + Vector3.UP * (2.0 * boss.data.scale))
		return result
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if enemy.visible:
			result.append(enemy.global_position + Vector3.UP * 2.0)
	return result
