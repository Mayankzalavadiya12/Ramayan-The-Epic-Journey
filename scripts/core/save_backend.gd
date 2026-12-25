class_name SaveBackend
extends RefCounted
## Where save data lives. The game only knows these methods, so a cloud
## version can be added later without touching gameplay code.

func exists(_slot: int) -> bool:
	return false

func write(_slot: int, _data: Dictionary) -> bool:
	return false

func read(_slot: int) -> Dictionary:
	return {}

func remove(_slot: int) -> void:
	pass
