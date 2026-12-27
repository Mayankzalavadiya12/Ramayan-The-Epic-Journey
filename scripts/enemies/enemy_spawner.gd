class_name EnemySpawner
extends Node3D
## Sends groups of demons. The next group comes when the last one is beaten.

signal finished
signal wave_started(index: int)
signal wave_cleared(index: int)

const ENEMY := preload("res://scenes/enemies/enemy.tscn")

@export var waves: Array[EnemyWave] = []
@export var radius := 9.0
@export var arrow: ArrowData
@export var alert := true

## Where each wave comes from, set off from the spawner. Empty: always here.
var sides: Array[Vector3] = []
## Seconds of rest between waves.
var pause := 2.0
## The first wave to come: a war can be taken up again where it was lost.
var first := 0

var _wave := -1
var _alive := 0
var _running := false

func activate() -> void:
	if _running:
		return
	_running = true
	_wave = first - 1
	AudioManager.music("music_battle")
	_next_wave()

func _next_wave() -> void:
	_wave += 1
	if _wave >= waves.size():
		AudioManager.music("music_calm")
		finished.emit()
		return
	if waves.size() > 1:
		EventBus.hint.emit(tr("Wave %d of %d") % [_wave + 1, waves.size()])
	AudioManager.play("conch", -8.0)
	wave_started.emit(_wave)
	var enemies := waves[_wave].enemies
	_alive = enemies.size()
	for i in enemies.size():
		var angle := TAU * i / enemies.size() + _wave * 0.9
		var enemy: Enemy = ENEMY.instantiate()
		enemy.data = enemies[i]
		enemy.arrow = arrow
		enemy.alert = alert
		enemy.defeated.connect(_on_defeated)
		var at := global_position + Vector3(cos(angle), 0, sin(angle)) * radius
		if not sides.is_empty():
			at += sides[_wave % sides.size()]
		enemy.position = to_local(_on_ground(at))
		add_child(enemy)

func _on_ground(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 25.0, at + Vector3.DOWN * 25.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position + Vector3.UP * 0.1 if hit else at + Vector3.UP

func _on_defeated(_enemy: Enemy) -> void:
	_alive -= 1
	if _alive <= 0:
		if _wave < waves.size() - 1:
			wave_cleared.emit(_wave)
		await get_tree().create_timer(pause, false).timeout
		_next_wave()
