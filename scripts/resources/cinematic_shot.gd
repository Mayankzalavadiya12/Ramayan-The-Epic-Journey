class_name CinematicShot
extends Resource

@export var from := Vector3.ZERO
@export var to := Vector3.ZERO
@export var look_from := Vector3.ZERO
@export var look_to := Vector3.ZERO
@export var fov := 50.0
@export var duration := 5.0
@export var speaker := ""
@export_multiline var text := ""
## Name of the voice recording and of the translated text.
@export var voice := ""
## Colour laid over the picture, for example dark red for danger.
@export var shade := Color(0, 0, 0, 0)
## Extra sound at the start of the shot, from assets/audio (optional).
@export var sound := ""
## What the actors do in this shot. See scripts/world/film_cues.gd.
@export var cues: PackedStringArray = []
