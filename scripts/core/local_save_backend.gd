class_name LocalSaveBackend
extends SaveBackend
## Saves to JSON files in the game's private folder on this device.

## Empty for a guest. A signed-in user has files of their own.
var account := ""

func _path(slot: int) -> String:
	if account.is_empty():
		return "user://save_%d.json" % slot
	return "user://save_%s_%d.json" % [account.validate_filename(), slot]

func exists(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))

func write(slot: int, data: Dictionary) -> bool:
	# Write a temporary file first, so a crash cannot destroy the old save.
	var tmp := _path(slot) + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return DirAccess.rename_absolute(tmp, _path(slot)) == OK

func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path(slot))) != OK or not json.data is Dictionary:
		push_warning("Save slot %d is damaged and was ignored." % slot)
		return {}
	return json.data

func remove(slot: int) -> void:
	if exists(slot):
		DirAccess.remove_absolute(_path(slot))
