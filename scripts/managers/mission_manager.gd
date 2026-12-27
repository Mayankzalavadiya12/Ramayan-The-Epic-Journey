extends Node
## Runs the missions of the current chapter, one objective at a time.

var mission: MissionData
var objective_index := 0
var count := 0
## Runs once after the next mission starts and before its first words.
var before_intro := Callable()
## Set by the level: shows what to do, after the words and before play.
var briefing := Callable()
var _switching := false

func _ready() -> void:
	EventBus.progress.connect(_on_progress)

func objective() -> ObjectiveData:
	if mission == null or objective_index >= mission.objectives.size():
		return null
	return mission.objectives[objective_index]

func start(id: String) -> void:
	mission = GameManager.find_mission(id)
	objective_index = 0
	count = 0
	_switching = true
	SaveManager.data["mission"] = id
	SaveManager.save_game()
	EventBus.mission_started.emit(mission)
	if before_intro.is_valid():
		var film := before_intro
		before_intro = Callable()
		await film.call()
		if mission == null or mission.id != id:
			return
	# Wait until the screen is clear, if the player is being moved.
	while SceneLoader.is_covering():
		await get_tree().process_frame
	if mission == null or mission.id != id:
		return
	if not mission.intro.is_empty():
		EventBus.dialogue_requested.emit(mission.intro)
		await EventBus.dialogue_finished
	if briefing.is_valid():
		await briefing.call(mission)
		if mission == null or mission.id != id:
			return
	_switching = false
	_announce()

## True while a mission or step is changing, when progress is not counted.
func is_switching() -> bool:
	return _switching

func stop() -> void:
	mission = null

func _announce() -> void:
	var current := objective()
	if current:
		EventBus.objective_changed.emit(current, count)

func _on_progress(kind: StringName, id: StringName) -> void:
	var current := objective()
	if current == null or _switching:
		return
	if current.kind_name() != kind or (current.target_id != &"" and current.target_id != id):
		return
	count += 1
	if count < current.count:
		_announce()
		return
	_switching = true
	SaveManager.unlock_ability(current.unlock_ability)
	if not current.after.is_empty():
		EventBus.dialogue_requested.emit(current.after)
		await EventBus.dialogue_finished
	objective_index += 1
	count = 0
	_switching = false
	if objective():
		_announce()
	else:
		_finish()

func _finish() -> void:
	var done := mission
	_switching = true
	SaveManager.complete_mission(done.id)
	EventBus.mission_completed.emit(done)
	if not done.quiet:
		AudioManager.play("mission_complete", -4.0, 0.0)
	var chapter := GameManager.chapter(done.chapter)
	var next := chapter.missions.find(done) + 1
	if next < chapter.missions.size():
		var tree := get_tree()
		await tree.create_timer(0.4 if done.quiet else 2.6).timeout
		if mission == done:
			start(chapter.missions[next].id)
	else:
		var after := GameManager.next_chapter(chapter.number)
		if after > 0:
			SaveManager.unlock_chapter(after)
			var following := GameManager.chapter(after)
			if following.is_playable():
				SaveManager.data["mission"] = following.missions[0].id
		SaveManager.save_game()
		mission = null
		EventBus.chapter_completed.emit(chapter)
