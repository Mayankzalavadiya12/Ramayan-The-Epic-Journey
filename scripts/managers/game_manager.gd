extends Node
## High-level flow: menu, chapters, pause, and what the player may do right now.

enum State { MENU, PLAYING, DIALOGUE, CINEMATIC, DEFEATED }

const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const CHAPTER_PATH := "res://resources/chapters/chapter_%d.tres"
const CHAPTER_COUNT := 12
## The story in the order it is told. Chapters 9 to 12 are the Bal Kand: they
## were added later, and saves and rewards go by these inside
## numbers, so the older ones never change.
const STORY: Array[int] = [9, 10, 11, 12, 1, 2, 3, 4, 5, 6, 7, 8]
## Chapters that are announced but still to be built.
const COMING: Array[int] = []
const WAR_SCENE := "res://scenes/war/war_lanka.tscn"

signal state_changed(state: State)
signal back_pressed

var state := State.MENU:
	set(value):
		state = value
		state_changed.emit(value)
		update_mouse()
var chapters: Array[ChapterData] = []
## The chapters that are still to be built.
var coming: Array[ChapterData] = []
var player: Player
## The battle of the War section that is being played, or empty in the story.
var battle := {}
## Set when the player leaves a battle, so the menu opens the War page.
var open_war_page := false
## The same for the account page.
var open_account_page := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	if is_touch():
		_leave_the_mouse_to_the_menus()
	for i in range(1, CHAPTER_COUNT + 1):
		chapters.append(load(CHAPTER_PATH % i))
	for i in COMING:
		coming.append(load(CHAPTER_PATH % i))

## Android reports every finger also as a left mouse click, which the menus
## need. But that click is bound to "shoot", so walking with the stick drew the
## bow. On a touch screen the bow has its own button.
func _leave_the_mouse_to_the_menus() -> void:
	for action in ["shoot", "aim"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)

## How far the notch and rounded edges reach in: left, top, right, bottom,
## in the units of the interface. All zero on a computer.
func safe_margins() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or safe.size.x <= 0.0:
		return Vector4.ZERO
	var unit := get_viewport().get_visible_rect().size / window
	return Vector4(maxf(safe.position.x, 0.0) * unit.x, maxf(safe.position.y, 0.0) * unit.y,
		maxf(window.x - safe.end.x, 0.0) * unit.x, maxf(window.y - safe.end.y, 0.0) * unit.y)

func can_play() -> bool:
	return state == State.PLAYING and not get_tree().paused

func is_touch() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")

## The number the player sees, in story order.
func shown_number(number: int) -> int:
	if number <= 8:
		return number + 4
	return number - 8

## The chapter that follows in the story, or 0 after the last one.
func next_chapter(number: int) -> int:
	var at := STORY.find(number)
	return STORY[at + 1] if at >= 0 and at + 1 < STORY.size() else 0

## The built chapters, first to last as the story is told.
func in_story_order() -> Array[ChapterData]:
	var result: Array[ChapterData] = []
	for number in STORY:
		result.append(chapter(number))
	return result

func chapter(number: int) -> ChapterData:
	return chapters[number - 1]

func find_mission(id: String) -> MissionData:
	for item in chapters:
		for mission in item.missions:
			if mission.id == id:
				return mission
	return null

func in_war() -> bool:
	return not battle.is_empty()

## A chapter opens only when the ones before it are complete. The Bal Kand has
## its own line, so that no one who began before it existed is locked out.
func is_chapter_open(number: int) -> bool:
	if OS.is_debug_build() and SettingsManager.test_unlock_all:
		return true
	var needed: Array[int] = []
	if number > 8:
		needed.assign(range(9, number))
	else:
		if not _began_without_bal_kand():
			needed.assign([9, 10, 11, 12])
		needed.append_array(range(1, number))
	return needed.all(func(before: int) -> bool: return SaveManager.is_chapter_complete(chapter(before)))

## Has a mission of Chapters 1 to 8 already been completed?
func _began_without_bal_kand() -> bool:
	return SaveManager.data.get("without_bal_kand", false) or SaveManager.data.get("completed_missions", []).any(func(id: String) -> bool:
		return not ["ch9", "ch10", "ch11", "ch12"].has(id.get_slice("_", 0)))

func start_mission(id: String) -> void:
	var data := WarCatalog.mission(id)
	if data.is_empty() or not WarCatalog.is_mission_open(id):
		return
	_enter_war({"hero": data["hero"], "foe": data["foe"], "mission": id}, tr(data["name"]))

## Battles never write the story save.
func start_war(hero: String, foe: String) -> void:
	var title := tr("%s vs %s") % [tr(WarCatalog.HEROES[hero]["name"]), tr(WarCatalog.FOES[foe]["name"])]
	_enter_war({"hero": hero, "foe": foe}, title)

func _enter_war(data: Dictionary, title: String) -> void:
	if SaveManager.data.is_empty() and not SaveManager.load_game():
		SaveManager.new_game()
	battle = data
	SceneLoader.change_scene(WAR_SCENE, title)

func new_game() -> void:
	SaveManager.new_game()
	SaveManager.data["mission"] = chapter(STORY[0]).missions[0].id
	SaveManager.save_game()
	start_chapter(STORY[0])

func continue_game() -> void:
	if not SaveManager.load_game():
		return
	var mission := find_mission(SaveManager.data["mission"])
	if mission == null or not chapter(mission.chapter).is_playable():
		start_chapter(STORY[0])
		return
	if not is_chapter_open(mission.chapter):
		# Go back to the first chapter that is not finished yet.
		for number in STORY:
			if is_chapter_open(number) and not SaveManager.is_chapter_complete(chapter(number)):
				start_chapter(number)
				return
		return
	_open(chapter(mission.chapter))

## Starts a chapter from its first mission.
func start_chapter(number: int) -> void:
	var data := chapter(number)
	if not data.is_playable() or not is_chapter_open(number):
		return
	SaveManager.data["mission"] = data.missions[0].id
	SaveManager.data.erase("failed")
	SaveManager.mark_film(number, false)
	SaveManager.save_game()
	_open(data)

func _open(data: ChapterData) -> void:
	battle = {}
	var mission := find_mission(SaveManager.data.get("mission", ""))
	var scene := level_of(mission) if mission and mission.chapter == data.number else data.level_scene
	SceneLoader.change_scene(scene, tr("Chapter %d") % shown_number(data.number) + "\n" + tr(data.title))

func level_of(mission: MissionData) -> String:
	return mission.level if not mission.level.is_empty() else chapter(mission.chapter).level_scene

## Moves on to the other level of the same chapter.
func travel(number: int) -> void:
	_open(chapter(number))

## A guest who is beaten loses the chapter in hand and must play it from its
## first mission. It is saved at once, so that leaving the game keeps nothing.
## A chapter that was finished before stays finished.
func lose_chapter() -> void:
	var mission := find_mission(str(SaveManager.data.get("mission", "")))
	if mission == null:
		return
	var data := chapter(mission.chapter)
	if _began_without_bal_kand():
		SaveManager.data["without_bal_kand"] = true
	if not SaveManager.is_chapter_complete(data):
		for entry: MissionData in data.missions:
			SaveManager.data["completed_missions"].erase(entry.id)
	SaveManager.data["mission"] = data.missions[0].id
	SaveManager.data.erase("failed")
	SaveManager.mark_film(data.number, false)
	SaveManager.save_game()

func restart_checkpoint() -> void:
	if in_war():
		# The same battle, from the wave that was reached.
		var title: String = tr(WarCatalog.mission(battle["mission"])["name"]) if battle.has("mission") \
				else tr("%s vs %s") % [tr(WarCatalog.HEROES[battle["hero"]]["name"]), tr(WarCatalog.FOES[battle["foe"]]["name"])]
		_enter_war(battle, title)
		return
	SaveManager.load_game()
	continue_game()

func to_menu() -> void:
	if in_war():
		battle = {}
		open_war_page = true
	else:
		SaveManager.save_game()
	state = State.MENU
	AudioManager.ambience("")
	SceneLoader.change_scene(MENU_SCENE)

func set_paused(value: bool) -> void:
	get_tree().paused = value
	update_mouse()

func update_mouse() -> void:
	if is_touch() or DisplayServer.get_name() == "headless":
		return
	var capture := state == State.PLAYING and not get_tree().paused
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			if state != State.MENU and not in_war():
				SaveManager.save_game()
			# A phone call or another app: come back to the pause menu.
			if state in [State.PLAYING, State.DIALOGUE] and not get_tree().paused and OS.has_feature("mobile"):
				back_pressed.emit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_pressed.emit()
