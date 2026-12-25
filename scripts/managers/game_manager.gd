extends Node
## High-level flow: menu, chapters, pause, and what the player may do right now.

enum State { MENU, PLAYING, DIALOGUE, CINEMATIC, DEFEATED }

const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const CHAPTER_PATH := "res://resources/chapters/chapter_%d.tres"
const CHAPTER_COUNT := 8

signal state_changed(state: State)
signal back_pressed

var state := State.MENU:
	set(value):
		state = value
		state_changed.emit(value)
		update_mouse()
var chapters: Array[ChapterData] = []
var player: Player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	for i in range(1, CHAPTER_COUNT + 1):
		chapters.append(load(CHAPTER_PATH % i))

func can_play() -> bool:
	return state == State.PLAYING and not get_tree().paused

func is_touch() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")

func chapter(number: int) -> ChapterData:
	return chapters[number - 1]

func find_mission(id: String) -> MissionData:
	for item in chapters:
		for mission in item.missions:
			if mission.id == id:
				return mission
	return null

func new_game() -> void:
	SaveManager.new_game()
	SaveManager.save_game()
	start_chapter(1)

func continue_game() -> void:
	if not SaveManager.load_game():
		return
	var mission := find_mission(SaveManager.data["mission"])
	if mission == null or not chapter(mission.chapter).is_playable():
		start_chapter(1)
		return
	_open(chapter(mission.chapter))

## Starts a chapter from its first mission.
func start_chapter(number: int) -> void:
	var data := chapter(number)
	if not data.is_playable():
		return
	SaveManager.data["mission"] = data.missions[0].id
	SaveManager.mark_film(number, false)
	SaveManager.save_game()
	_open(data)

func _open(data: ChapterData) -> void:
	SceneLoader.change_scene(data.level_scene, tr("Chapter %d") % data.number + "\n" + tr(data.title))

func restart_checkpoint() -> void:
	SaveManager.load_game()
	continue_game()

func to_menu() -> void:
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
			if state != State.MENU:
				SaveManager.save_game()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_pressed.emit()
