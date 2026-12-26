class_name EnemyData
extends Resource

@export var id: StringName = &"forest_demon"
@export var display_name := "Forest demon"
@export var model: PackedScene
@export var weapon: PackedScene
@export var scale := 1.0
@export var health := 60.0
@export var damage := 10.0
@export var walk_speed := 1.6
@export var run_speed := 4.2
@export var sight := 22.0
@export var attack_range := 1.9
@export var attack_cooldown := 1.8
## Shoots arrows and keeps its distance instead of running in.
@export var ranged := false
@export var boss := false
## A boss rushes at the player now and then.
@export var charges := true
