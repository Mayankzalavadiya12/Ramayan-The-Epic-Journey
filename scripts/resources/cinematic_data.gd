class_name CinematicData
extends Resource
## A story scene made of camera shots. Positions are in level space.

@export var shots: Array[CinematicShot] = []
@export var music := "music_calm"
## Shows the real player and companions instead of actors.
@export var show_party := false
