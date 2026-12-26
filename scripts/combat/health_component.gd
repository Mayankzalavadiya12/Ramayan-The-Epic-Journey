class_name HealthComponent
extends Node
## Health for the player, enemies and anything else that can be hurt.

signal changed(value: float, maximum: float)
signal damaged(amount: float)
signal died

@export var maximum := 100.0
@export var regeneration := 0.0
@export var regeneration_delay := 6.0

var value := 100.0
var invulnerable := false
## Health cannot fall below this. A story fight can hold an enemy here.
var floor_value := 0.0
var _since_hit := 99.0

func _ready() -> void:
	value = maximum

func setup(amount: float) -> void:
	maximum = amount
	value = amount
	changed.emit(value, maximum)

func is_dead() -> bool:
	return value <= 0.0

func take(amount: float) -> bool:
	if invulnerable or is_dead() or amount <= 0.0:
		return false
	_since_hit = 0.0
	value = maxf(value - amount, floor_value)
	changed.emit(value, maximum)
	damaged.emit(amount)
	if is_dead():
		died.emit()
	return true

func heal(amount: float) -> void:
	if is_dead():
		return
	value = minf(value + amount, maximum)
	changed.emit(value, maximum)

func _process(delta: float) -> void:
	_since_hit += delta
	if regeneration > 0.0 and value < maximum and _since_hit > regeneration_delay:
		heal(regeneration * delta)
