class_name Level
extends Node3D
## Base for every chapter level.
##
## A level needs: a Player, a Marker3D called "Spawn", and optional markers
## called "Spawn_<mission id>". Add a marker to the group "teleport" to move the
## player there whenever that mission starts, not only after loading.

@export var chapter := 1
@export var ambience := "ambience_forest"
@export var sun: DirectionalLight3D

@onready var player: Player = $Player
@onready var cinematics: CinematicPlayer = $CinematicPlayer

var _started := false
var weather: Weather
## The battle of the mission in hand, and the one still waiting for its film to end.
var battle: BattleSwarm
var _battle_due := ""

func _ready() -> void:
	EventBus.mission_started.connect(_on_mission_started)
	EventBus.objective_changed.connect(_on_objective_changed)
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.player_defeated.connect(_on_player_defeated)
	EventBus.chapter_completed.connect(_on_chapter_completed)
	SettingsManager.changed.connect(_apply_quality)
	_apply_quality()
	weather = Weather.new()
	add_child(weather)
	weather.setup(get_node_or_null("WorldEnvironment"), sun)
	AudioManager.ambience(ambience)
	AudioManager.music("music_calm")
	GameManager.state = GameManager.State.PLAYING
	if SaveManager.data.is_empty(): # The scene was started directly from the editor.
		SaveManager.new_game()
		SaveManager.data["mission"] = GameManager.chapter(chapter).missions[0].id
	MissionManager.briefing = _brief
	var mission := GameManager.find_mission(SaveManager.data["mission"])
	if mission == null or mission.chapter != chapter:
		mission = GameManager.chapter(chapter).missions[0]
	player.place(_spawn(mission.id).global_transform)
	var data := GameManager.chapter(chapter)
	if data.film and mission == data.missions[0] and not SaveManager.has_seen_film(chapter):
		SaveManager.mark_film(chapter)
		GameManager.state = GameManager.State.CINEMATIC
		MissionManager.before_intro = cinematics.play.bind(data.film, true)
	MissionManager.start.call_deferred(mission.id)

func _spawn(id: String) -> Marker3D:
	var marker := get_node_or_null("Spawn_" + id) as Marker3D
	return marker if marker else $Spawn as Marker3D

func _on_mission_started(mission: MissionData) -> void:
	if not scene_file_path.is_empty() and GameManager.level_of(mission) != scene_file_path:
		MissionManager.stop()
		GameManager.travel(mission.chapter)
		return
	player.set_outfit(mission.outfit)
	_dress_hud(mission.outfit.get_slice("_", 0))
	player.health.heal(999.0)
	player.energy.value = player.energy.maximum
	weather.begin(mission.id, not _started)
	if battle:
		battle.queue_free()
		battle = null
	_battle_due = mission.id if Battles.LIST.has(mission.id) else ""
	var marker := _spawn(mission.id)
	if _started and marker.is_in_group("teleport"):
		SceneLoader.blink(func() -> void: player.place(marker.global_transform))
	# A film that opens the level starts behind the loading screen, so that
	# nothing of the game is seen before it.
	var opening := not _started
	_started = true
	if mission.cinematic and mission.objectives[0].kind == ObjectiveData.Kind.WATCH:
		if not opening:
			await get_tree().create_timer(0.7).timeout
		await _play_film(mission, opening)

## The armies take the field when play begins.
func _process(_delta: float) -> void:
	if _battle_due.is_empty() or GameManager.state != GameManager.State.PLAYING or MissionManager.is_switching():
		return
	battle = Battles.make(_battle_due)
	_battle_due = ""
	add_child(battle)
	AudioManager.music("music_war")
	AudioManager.play("war_cry", -6.0, 0.0)

## The battle is won: the rakshasas run, and soon the field is empty.
func _on_mission_completed(_mission: MissionData) -> void:
	_battle_due = ""
	if not battle:
		return
	var won := battle
	battle = null
	won.rout()
	AudioManager.play("war_cry", -4.0, 0.0)
	AudioManager.music("music_calm")
	get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
		if is_instance_valid(won):
			won.queue_free())

## The card that says what to do, for the missions that have one.
func _brief(mission: MissionData) -> void:
	var lesson: AstraChallenge
	for node: AstraChallenge in get_tree().get_nodes_in_group("astra_challenge"):
		if node.mission_id == mission.id:
			lesson = node
	if lesson:
		if SaveManager.data.get("failed", {}).get("mission", "") == mission.id:
			# Failed and not yet paid for or restarted. This never returns:
			# both choices load the level again.
			lesson.show_failure()
			await lesson.tree_exited
			return
		# The rishi shows the arrow once; a retry goes straight to the targets.
		var seen: Array = SaveManager.data.get("seen_lessons", [])
		if mission.cinematic and not seen.has(mission.id):
			await cinematics.play(mission.cinematic)
			seen.append(mission.id)
			SaveManager.data["seen_lessons"] = seen
			SaveManager.save_game()
	if not MissionGuide.has_card(mission.id):
		return
	var guide := MissionGuide.new()
	guide.name = "MissionGuide"
	add_child(guide)
	guide.open(mission)
	await guide.closed
	if lesson:
		lesson.begin()

var _keys := ""

## The picture and controls of whoever is being played.
func _dress_hud(who: String) -> void:
	var hud := $Hud as Hud
	var keys: Label = hud.get_node("Play/Keys")
	if _keys.is_empty():
		_keys = keys.text
	var face := who if WarCatalog.HEROES.has(who) else "rama"
	hud.get_node("Play/Portrait").texture = load("res://assets/textures/ui/portrait_%s.png" % face)
	if player.melee:
		keys.text = "WASD move   Space jump   Ctrl dodge   Left mouse: gada   E speak   Esc pause"
		hud.touch.bow_icon = load("res://assets/textures/ui/icon_mace.png")
		hud.arrow_name.text = "Gada"
		hud.arrow_name.modulate = Color(1.0, 0.86, 0.5)
	else:
		keys.text = _keys
		hud.touch.bow_icon = null
		hud.arrow_name.text = player.bow.arrow().display_name

## The film of a mission can also be a later step.
func _on_objective_changed(goal: ObjectiveData, _count: int) -> void:
	if goal.kind == ObjectiveData.Kind.WATCH and MissionManager.objective_index > 0:
		await _play_film(MissionManager.mission)

func _play_film(mission: MissionData, cut := false) -> void:
	var later := MissionManager.objective_index > 0 and mission.finale != null
	await cinematics.play(mission.finale if later else mission.cinematic, cut)
	EventBus.progress.emit(&"watch", StringName(mission.id))

func _on_player_defeated() -> void:
	# A guest must take the chapter from its beginning.
	var guest := not Account.is_signed_in()
	if guest:
		GameManager.lose_chapter()
	await get_tree().create_timer(2.4).timeout
	if guest:
		add_child(GuestNotice.new())
		return
	# A signed-in player with enough diamonds may get up instead. Everyone
	# else starts the mission again, free, as before.
	if Wallet.can_revive():
		var offer := ReviveOffer.new()
		add_child(offer)
		if await offer.answered:
			($Hud as Hud).defeat.visible = false
			player.revive()
			return
	GameManager.restart_checkpoint()

func _on_chapter_completed(_data: ChapterData) -> void:
	AudioManager.music("music_calm")

## Where the current objective is, for the marker and the small map.
func goals() -> Array[Vector3]:
	var result: Array[Vector3] = []
	var goal := MissionManager.objective()
	if goal == null:
		return result
	for spot: Node3D in get_tree().get_nodes_in_group("goal_spot"):
		if spot.target_id == goal.target_id:
			return [spot.goal_position()] as Array[Vector3]
	match goal.kind:
		ObjectiveData.Kind.DEFEAT:
			for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
				result.append(enemy.global_position + Vector3.UP * 2.0)
		ObjectiveData.Kind.CHASE:
			for animal: Node3D in get_tree().get_nodes_in_group("deer"):
				if animal.is_visible_in_tree():
					result.append(animal.global_position + Vector3.UP * 2.0)
		ObjectiveData.Kind.HIT, ObjectiveData.Kind.LIGHT:
			for target: Node3D in get_tree().get_nodes_in_group("target"):
				if target.is_visible_in_tree():
					result.append(target.global_position + Vector3.UP * 2.2)
		_:
			_collect_goals(self, goal, result)
	return result

func _collect_goals(node: Node, goal: ObjectiveData, result: Array[Vector3]) -> void:
	for child in node.get_children():
		if child is LocationTrigger and goal.kind == ObjectiveData.Kind.REACH and child.location_id == goal.target_id:
			result.append(child.global_position + Vector3.UP * 1.6)
		elif child is Collectible and goal.kind == ObjectiveData.Kind.COLLECT and child.enabled \
				and child.is_visible_in_tree() and child.item_id == goal.target_id:
			result.append(child.global_position + Vector3.UP * 1.0)
		elif child is Npc and goal.kind == ObjectiveData.Kind.TALK and child.npc_id == goal.target_id and child.is_visible_in_tree():
			result.append(child.global_position + Vector3.UP * 2.2)
		elif child is MissionContent or child.name in [&"Places", &"People"]:
			_collect_goals(child, goal, result)

func _apply_quality() -> void:
	for grass: MultiMeshInstance3D in get_tree().get_nodes_in_group("grass"):
		grass.multimesh.visible_instance_count = int(grass.multimesh.instance_count * SettingsManager.grass_density())
	for plants: MultiMeshInstance3D in get_tree().get_nodes_in_group("plants"):
		plants.multimesh.visible_instance_count = ceili(plants.multimesh.instance_count * clampf(SettingsManager.grass_density() + 0.25, 0.4, 1.0))
	if sun:
		sun.directional_shadow_max_distance = SettingsManager.shadow_distance()
		sun.shadow_enabled = true
