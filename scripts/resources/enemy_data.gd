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
## War skills. Chance to turn a common arrow or blade aside with his shield,
## when it comes from the front. A head shot or an astra gets through.
@export var guard := 0.0
## Chance to step aside when the hero draws his bow at him.
@export var dodge := 0.0
## Comes round the side instead of straight in.
@export var flank := false
## How many may press the same man at once.
@export var pack := 3
## A boss rushes at the player now and then.
@export var charges := true
## In the story, only this arrow can end him. Empty: any weapon.
@export var finisher: StringName = &""
## Other weapons cannot take his health below this part of the whole.
@export var finisher_below := 0.3
## Who tells Rama which weapon to use: "Speaker|English|voice id".
@export var finisher_line := ""
