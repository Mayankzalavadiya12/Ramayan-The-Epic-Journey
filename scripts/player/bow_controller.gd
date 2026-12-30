class_name BowController
extends Node
## Drawing, aiming and releasing the bow.

signal draw_changed(amount: float)
signal arrow_changed(arrow: ArrowData)

const ARROW_SCENE := preload("res://scenes/combat/arrow.tscn")
const DRAW_TIME := 0.75
const MIN_DRAW := 0.25
const COOLDOWN := 0.42
const HIT_MASK := 1 | 4 | 8
const ASSIST_ANGLE := 0.09

@export var arrows: Array[ArrowData] = []

var player: Player
var drawing := false
var amount := 0.0
var current := 0
var _cooldown := 0.0
var _held := false
## Set during a lesson: says if an arrow may be loosed from here.
var gate := Callable()
var _lesson := PackedStringArray()
## Arrow id to the seconds left before it can be loosed again.
var recharge := {}
## Lent for the fight in hand: the arrow that can end the enemy.
var granted: StringName = &""
var _before := "normal"

func arrow() -> ArrowData:
	return arrows[current]

func available(index: int) -> bool:
	var data := arrows[index]
	if not _lesson.is_empty():
		return _lesson.has(String(data.id))
	if data.id == &"normal" or data.id == granted:
		return true
	if data.id == &"brahma":
		return false # Only when the story calls for it.
	if GameManager.in_war():
		return true # By the war in Lanka, every astra has been given.
	if data.id == &"agni" and SaveManager.has_ability(data.ability):
		return true
	return Astra.unlocked(data)

## A lesson puts only its own arrows in the hand.
func in_lesson() -> bool:
	return not _lesson.is_empty()

func recharging(index: int) -> float:
	return recharge.get(arrows[index].id, 0.0)

func next_arrow() -> void:
	for step in range(1, arrows.size() + 1):
		var index := (current + step) % arrows.size()
		if available(index):
			if index != current:
				select(index)
			return

func select(index: int) -> void:
	current = index
	SaveManager.data["arrow"] = String(arrow().id)
	arrow_changed.emit(arrow())

func restore() -> void:
	for i in arrows.size():
		if String(arrows[i].id) == SaveManager.data.get("arrow", "normal") and available(i):
			current = i
	arrow_changed.emit(arrow())

func begin_lesson(choice: PackedStringArray) -> void:
	if _lesson.is_empty():
		_before = String(SaveManager.data.get("arrow", "normal"))
	_lesson = choice
	select(0)

func end_lesson() -> void:
	_lesson = PackedStringArray()
	SaveManager.data["arrow"] = _before
	current = 0
	restore()

func update(delta: float, wants_draw: bool) -> void:
	_cooldown -= delta
	for id: StringName in recharge:
		recharge[id] = maxf(recharge[id] - delta, 0.0)
	if not available(current):
		select(0)
	if wants_draw and not drawing and _cooldown <= 0.0:
		if gate.is_valid() and not gate.call():
			_cooldown = 0.8
			return
		if _lesson.is_empty() and recharging(current) > 0.0:
			EventBus.hint.emit("This astra is gathering its power")
			_cooldown = 0.8
			return
		if arrow().id != granted and not player.energy.can_spend(arrow().energy):
			EventBus.hint.emit("Not enough divine energy")
			_cooldown = 0.8
			return
		drawing = true
		_held = false
		amount = 0.0
		player.model.start_aim()
		AudioManager.play("bow_draw", -8.0)
	if drawing:
		amount = minf(amount + delta / DRAW_TIME, 1.0)
		if amount >= 0.65 and not _held:
			_held = true
			player.model.hold_aim()
		player.model.bow.pull = amount
		draw_changed.emit(amount)
		if not wants_draw:
			_release()

func cancel() -> void:
	if drawing:
		drawing = false
		amount = 0.0
		player.model.bow.pull = 0.0
		draw_changed.emit(0.0)
	player.model.stop_aim()

func _release() -> void:
	var strength := amount
	drawing = false
	amount = 0.0
	player.model.bow.pull = 0.0
	draw_changed.emit(0.0)
	_cooldown = COOLDOWN
	if strength < MIN_DRAW:
		return
	if arrow().id != granted:
		player.energy.spend(arrow().energy)
	if _lesson.is_empty():
		# The arrow lent to end a foe is ready again at once.
		recharge[arrow().id] = 1.5 if arrow().id == granted else arrow().cooldown
	player.model.release_bow()
	AudioManager.play("fire_arrow" if arrow().fire else "bow_release", -3.0)
	var from := player.model.bow.global_position
	var point := player.camera_rig.aim_point(HIT_MASK, [player.get_rid()])
	var direction := (point - from).normalized()
	if direction.dot(-player.camera_rig.camera.global_basis.z) < 0.3:
		direction = -player.camera_rig.camera.global_basis.z
	if GameManager.is_touch():
		direction = _assist(from, direction)
	var shot: Arrow = ARROW_SCENE.instantiate()
	player.get_parent().add_child(shot)
	shot.launch(from + direction * 0.3, direction, strength, arrow(), player)
	EventBus.arrow_shot.emit(shot)

## Gently bends touch-screen shots towards an enemy near the crosshair.
func _assist(from: Vector3, direction: Vector3) -> Vector3:
	var best := direction
	var best_angle := ASSIST_ANGLE
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("target"):
		if not enemy.is_visible_in_tree():
			continue
		var centre := enemy.global_position + Vector3.UP * (1.2 if enemy.is_in_group("enemy") else 0.0)
		var angle := direction.angle_to(centre - from)
		if angle < best_angle:
			best_angle = angle
			best = (centre - from).normalized()
	if best == direction:
		for swarm: BattleSwarm in get_tree().get_nodes_in_group("swarm"):
			var at := swarm.nearest(from, direction, ASSIST_ANGLE)
			if at != Vector3.INF:
				best = (at - from).normalized()
	return best
