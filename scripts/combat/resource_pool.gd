class_name ResourcePool
extends Node
## A bar that is spent and slowly refills: stamina and divine energy.

signal changed(value: float, maximum: float)

@export var maximum := 100.0
@export var refill := 22.0
@export var refill_delay := 0.8

var value := 100.0
var _wait := 0.0

func _ready() -> void:
	value = maximum

func can_spend(amount: float) -> bool:
	return value >= amount

func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	drain(amount)
	return true

func drain(amount: float) -> void:
	value = maxf(value - amount, 0.0)
	_wait = refill_delay
	changed.emit(value, maximum)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and value < maximum:
		value = minf(value + refill * delta, maximum)
		changed.emit(value, maximum)
