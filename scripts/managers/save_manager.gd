extends Node
## Holds the player's progress and writes it through a SaveBackend.

const SAVE_VERSION := 1

## The progress on disk changed through play.
signal saved

var backend: SaveBackend = LocalSaveBackend.new()
var slot := 1
var data: Dictionary = {}

func new_game() -> void:
	data = {
		"version": SAVE_VERSION,
		"updated_at": 0,
		"mission": "ch1_m01",
		"unlocked_chapters": [1],
		"completed_missions": [],
		"abilities": [],
		"arrow": "normal",
		"seen_films": [],
	}

func has_save() -> bool:
	return not backend.read(slot).is_empty()

func save_game() -> bool:
	if data.is_empty():
		return false
	data["updated_at"] = int(Time.get_unix_time_from_system())
	var ok := backend.write(slot, data)
	if ok:
		saved.emit()
	return ok

## The progress as it is on disk, for the current user.
func stored() -> Dictionary:
	return backend.read(slot)

## Takes a newer save from the cloud.
func replace(other: Dictionary) -> void:
	backend.write(slot, other)
	data = {}

## Switches to the progress of one user ("" is the guest).
func use_account(uid: String) -> void:
	(backend as LocalSaveBackend).account = uid
	WarCatalog.path = "user://war.cfg" if uid.is_empty() else "user://war_%s.cfg" % uid.validate_filename()
	data = {}

func copy_guest_to(uid: String) -> void:
	var guest := LocalSaveBackend.new()
	var mine := LocalSaveBackend.new()
	mine.account = uid
	if guest.exists(slot) and not mine.exists(slot):
		mine.write(slot, guest.read(slot))
	var war := "user://war_%s.cfg" % uid.validate_filename()
	if FileAccess.file_exists("user://war.cfg") and not FileAccess.file_exists(war):
		DirAccess.copy_absolute("user://war.cfg", war)

func load_game() -> bool:
	var loaded := backend.read(slot)
	if loaded.is_empty():
		return false
	# Start from the defaults so that fields added in later versions always exist.
	new_game()
	data.merge(loaded, true)
	_pass_new_lessons()
	return true

## Stories saved before the astra lessons existed, and already past their place,
## count them as done. They pay no diamonds until really played.
func _pass_new_lessons() -> void:
	var done: Array = data["completed_missions"]
	var past: bool = done.has("ch9_m04") or data["mission"] in ["ch9_m04", "ch9_m05"]
	if not past:
		return
	for id in ["ch9_m06", "ch9_m07", "ch9_m08"]:
		if not done.has(id):
			done.append(id)
			var granted: Array = data.get("granted", [])
			granted.append(id)
			data["granted"] = granted

func unlocked_chapters() -> Array[int]:
	var result: Array[int] = []
	for number: Variant in data.get("unlocked_chapters", [1]):
		result.append(int(number))
	return result

func unlock_chapter(number: int) -> void:
	var list := unlocked_chapters()
	if not list.has(number):
		list.append(number)
		data["unlocked_chapters"] = list

func is_chapter_complete(chapter: ChapterData) -> bool:
	var done: Array = data.get("completed_missions", [])
	return not chapter.missions.is_empty() and chapter.missions.all(func(mission: MissionData) -> bool: return done.has(mission.id))

## Chapter films are shown once, and again when the player starts the chapter again.
func has_seen_film(chapter: int) -> bool:
	return data.get("seen_films", []).any(func(number: Variant) -> bool: return int(number) == chapter)

func mark_film(chapter: int, seen := true) -> void:
	var films: Array = data.get("seen_films", []).filter(func(number: Variant) -> bool: return int(number) != chapter)
	if seen:
		films.append(chapter)
	data["seen_films"] = films

func has_ability(id: StringName) -> bool:
	return data.get("abilities", []).has(String(id))

func unlock_ability(id: StringName) -> void:
	if id == &"" or has_ability(id):
		return
	data["abilities"].append(String(id))
	EventBus.ability_unlocked.emit(id)

func complete_mission(id: String) -> void:
	data.get("granted", []).erase(id)
	if not data["completed_missions"].has(id):
		data["completed_missions"].append(id)
