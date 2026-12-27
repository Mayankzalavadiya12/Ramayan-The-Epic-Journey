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
const PAR := [420.0, 480.0, 480.0, 480.0, 540.0, 660.0]
## The war is lost when fewer than this part of the Vanar Sena still stand.
const BROKEN := 0.15
## Each kind of rakshasa: the enemy it is made from, and what is changed.
const KINDS := {
	"d": ["forest_demon", {"health": 90.0, "damage": 11.0, "attack_cooldown": 1.5, "dodge": 0.2}],
	"f": ["forest_demon", {"health": 70.0, "damage": 9.0, "attack_cooldown": 1.3, "run_speed": 5.6, "scale": 0.94, "dodge": 0.45, "flank": true}],
	"a": ["demon_archer", {"health": 70.0, "attack_cooldown": 2.3, "attack_range": 18.0, "dodge": 0.35}],
	"s": ["forest_demon", {"health": 130.0, "damage": 13.0, "attack_cooldown": 1.7, "run_speed": 3.5, "scale": 1.1, "guard": 0.7}],
	"h": ["heavy_demon", {"health": 260.0, "damage": 26.0, "attack_cooldown": 2.1, "run_speed": 3.3, "guard": 0.25}],
	"c": ["heavy_demon", {"health": 430.0, "damage": 24.0, "attack_cooldown": 1.7, "run_speed": 4.2, "scale": 1.32, "guard": 0.45, "dodge": 0.35, "flank": true}],
}
## Where the waves come from: ahead, from a flank, and from behind the lines.
const SIDES: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3(-17, 0, 6), Vector3(17, 0, 6), Vector3.ZERO, Vector3(-14, 0, 24), Vector3.ZERO]

var hero_id := "rama"
var foe_id := "ravana"
var mission_id := ""
var mission := {}
var boss: Enemy
var over := false
var kills := 0
var seconds := 0.0
var combat := WarCombat.new()
var army: BattleSwarm
var cinema := WarCinema.new()
var dialogue: DialogueBox
var _spawner: EnemySpawner
var _sena_size := 8
var _reserve := 8
var _reinforce := 12.0
var _power_wait := 9.0
var _held := false
var _fighting := false
var _announced := false
var _wave := 0
## Where the hero fell, for taking the war up again.
var fallen_wave := 0
## Seconds since the hero was last struck.
var _calm := 0.0
var _waves := 1
var _phase := 0
var _sena_at_first := 0
var _sena_warned := false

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
	weather = Weather.new()
	add_child(weather)
	weather.setup(get_node_or_null("WorldEnvironment"), sun)
	# The great duels are fought under an angry sky.
	weather.change("storm" if foe_id in ["ravana", "indrajit"] else ["clear", "cloudy", "windy", "rain"].pick_random(), true)
	weather._story = weather.kind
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
	player.health.damaged.connect(func(_amount: float) -> void: _calm = 0.0)
	add_child(combat)
	combat.setup(self, WarCatalog.HEROES[hero_id])
	_deploy_sena()
	_setup_enemies()
	_array_armies()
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

## The two great armies, locked together across the arena.
func _array_armies() -> void:
	army = BattleSwarm.new()
	army.name = "Battle"
	army.centre = Vector2(0, -5)
	army.field = Vector2(ARENA * 1.7, 36.0)
	army.strength = [90, 110]
	army.reserve = [240, 280]
	# The hosts wear each other down slowly: a long war, but not an endless one.
	army.blows = [0.11, 0.125]
	army.attackers = 4
	# A great enemy needs room in the middle.
	army.lane = 0.0 if foe_id.is_empty() else 8.0
	army.harm = 2.5 + (float(mission["difficulty"]) * 0.7 if not mission.is_empty() else 2.0)
	add_child(army)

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
	var harm: float = [0.65, 0.8, 0.95, 1.1, 1.25][int(mission["difficulty"]) - 1] if not mission.is_empty() else 0.95
	var kinds := {}
	for letter: String in KINDS:
		var data: EnemyData = load("res://resources/enemies/%s.tres" % KINDS[letter][0]).duplicate()
		for property: String in KINDS[letter][1]:
			data.set(property, KINDS[letter][1][property])
		data.damage *= harm
		# A gada strikes all around at once, so its foes are sturdier.
		if WarCatalog.HEROES[hero_id]["mace"]:
			data.health *= 1.6
		data.pack = 4
		kinds[letter] = data
	if not foe_id.is_empty():
		kinds["B"] = WarCatalog.foe_data(foe_id)
		kinds["B"].damage *= harm
		if WarCatalog.HEROES[hero_id]["mace"]:
			kinds["B"].health *= 1.6
	_spawner = EnemySpawner.new()
	_spawner.position = Vector3(0, 0, -14)
	_spawner.radius = 7.0
	_spawner.arrow = ARROW
	var waves: Array[EnemyWave] = []
	var plan: Array = mission.get("waves", WarCatalog.DUEL_WAVES)
	for i in plan.size():
		var list: Array = []
		for letter: String in plan[i]:
			var data: EnemyData = kinds[letter]
			if not data.boss:
				# Every wave is tougher, hits harder and strikes sooner.
				data = data.duplicate()
				data.health *= 1.0 + 0.09 * i
				data.damage *= 1.0 + 0.05 * i
				data.attack_cooldown *= 1.0 - 0.03 * i
				data.dodge = minf(data.dodge + 0.03 * i, 0.6) if data.dodge > 0.0 else 0.0
			list.append(data)
		var wave := EnemyWave.new()
		wave.enemies.assign(list)
		waves.append(wave)
	_spawner.waves = waves
	_waves = waves.size()
	_spawner.sides = SIDES
	_spawner.pause = 7.0
	_spawner.first = clampi(GameManager.battle.get("from_wave", 0), 0, _waves - 1)
	_wave = _spawner.first
	# The time already fought still counts for the stars.
	seconds = GameManager.battle.get("seconds", 0.0) if _spawner.first > 0 else 0.0
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_spawner.finished.connect(_on_waves_finished)
	add_child(_spawner)

func _on_wave_started(index: int) -> void:
	_wave = index
	# Lanka sends fresh rakshasas into the ranks with every wave.
	army.reinforce(BattleSwarm.RAKSHASA, 30 + 4 * index)
	if not is_instance_valid(boss):
		_announce(tr("Break the rakshasa army") + "  " + tr("Wave %d of %d") % [index + 1, _waves])
	var kinds := {}
	for data: EnemyData in _spawner.waves[index].enemies:
		kinds[data.guard >= 0.5] = true
		if data.flank and data.scale < 1.0:
			kinds["flank"] = true
	if kinds.has("flank"):
		EventBus.hint.emit("Swift rakshasas are coming round your sides. Keep moving!")
	elif kinds.has(true):
		EventBus.hint.emit("Shield bearers! Strike the head, go round them, or use an astra.")

## A breath between waves: some strength returns, and fresh vanaras come up.
func _on_wave_cleared(_index: int) -> void:
	if over:
		return
	player.health.heal(player.health.maximum * 0.3)
	combat.charge(12.0)
	army.reinforce(BattleSwarm.VANARA, 14)
	AudioManager.play("war_cry", -8.0, 0.0)
	EventBus.hint.emit("The wave is broken. Catch your breath: more are coming.")

## The Vanar Sena must not be overrun while the hero fights.
func _watch_the_sena() -> void:
	if army.fighters.is_empty():
		return
	var standing := army.alive(BattleSwarm.VANARA)
	_sena_at_first = maxi(_sena_at_first, standing)
	if not _sena_warned and standing < _sena_at_first * 0.45:
		_sena_warned = true
		AudioManager.play("conch", -4.0, 0.0)
		EventBus.hint.emit("The Vanar Sena is falling! Use your astras on the rakshasa ranks.")
	if standing < _sena_at_first * BROKEN:
		EventBus.hint.emit("The Vanar Sena is broken")
		_on_hero_fallen()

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
	_phase = 0
	# While the two great ones fight, the hosts hang back a little.
	army.blows[BattleSwarm.RAKSHASA] = 0.08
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
	# Keep out of reach for a while, and strength comes back.
	_calm += delta
	if _calm > 4.0:
		player.health.heal(4.0 * delta)
	_watch_the_sena()
	if over:
		return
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
	# Twice, as he weakens, the great enemy calls his guard and fights harder.
	var left := boss.health.value / boss.health.maximum
	if (_phase == 0 and left < 0.66) or (_phase == 1 and left < 0.33):
		_next_phase()
	_power_wait -= delta * (1.0 + 0.25 * _phase)
	var power: String = WarCatalog.FOES[foe_id]["power"]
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

## The great enemy becomes faster and calls his guards.
func _next_phase() -> void:
	_phase += 1
	EventBus.hint.emit(tr("%s is furious. His guards are coming!") % tr(WarCatalog.FOES[foe_id]["name"]))
	AudioManager.play("conch", -6.0)
	AudioManager.play("roar", -8.0, 0.0)
	boss.data.attack_cooldown *= 0.82
	var demon: EnemyData = load("res://resources/enemies/forest_demon.tres").duplicate()
	var kind: String = "f" if _phase == 1 else "s"
	for property: String in KINDS[kind][1]:
		demon.set(property, KINDS[kind][1][property])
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
	GameManager.battle.erase("from_wave")
	army.rout()
	player.shielded = true
	player.health.invulnerable = true
	var count := 0
	if mission.is_empty():
		WarCatalog.mark_won(hero_id, foe_id)
	else:
		count = 1 + int(player.health.value >= player.health.maximum * 0.5) + int(seconds <= PAR[WarCatalog.mission_index(mission_id)])
		WarCatalog.set_stars(mission_id, count)
	WarCatalog.record_winner(WarCatalog.reward_id(mission_id, hero_id, foe_id), Account.uid)
	Wallet.claim_due()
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
	# A signed-in player may pay to take the fight up again from this wave.
	fallen_wave = _wave
	player.shielded = true
	player.health.invulnerable = true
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
