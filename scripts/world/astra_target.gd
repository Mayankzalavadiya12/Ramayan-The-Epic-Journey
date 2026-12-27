class_name AstraTarget
extends StaticBody3D
## What one of the divine arrows must strike: a cold fire altar (agni), a
## burning pyre (varuna) or a wind wheel (vayu). Its origin is the heart of the
## glowing ring that marks where to aim.

signal struck(target: AstraTarget, arrow_id: StringName)

@export var target_id: StringName = &"astra_agni"
## "agni", "varuna" or "vayu".
@export var kind := "agni"

var done := false
var _ring: MeshInstance3D
var _wheel: Node3D
var _fire: Node3D
var _speed := 0.25

func _ready() -> void:
	# Arrows see this layer, the player walks through it.
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	shape.shape = ball
	add_child(shape)
	add_to_group("target")
	add_to_group("astra_target")
	var color: Color = AstraFx.COLORS[kind]
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.04
	_ring = _piece(torus, color, Vector3.ZERO, Vector3(0, 0, PI / 2), true)
	var ground := -position.y
	if kind == "vayu":
		_cylinder(0.1, -ground, Color(0.36, 0.22, 0.12), Vector3(0.15, ground * 0.5, 0))
		_wheel = Node3D.new()
		add_child(_wheel)
		for i in 6:
			var blade := BoxMesh.new()
			blade.size = Vector3(0.04, 0.72, 0.3)
			var turn := Basis(Vector3.RIGHT, TAU * i / 6.0)
			var piece := _piece(blade, [Color(0.85, 0.2, 0.12), Color(0.95, 0.7, 0.15)][i % 2], turn * Vector3(0, 0.45, 0), Vector3.ZERO, false, _wheel)
			piece.basis = turn
		var hub := SphereMesh.new()
		hub.radius = 0.13
		hub.height = 0.26
		_piece(hub, Color(0.9, 0.7, 0.2), Vector3(-0.05, 0, 0), Vector3.ZERO, false, _wheel)
	else:
		for step: Array in [[0.85, 0.35], [0.65, 0.3], [0.48, 0.25]]:
			var y: float = ground + [0.18, 0.5, 0.78][[0.85, 0.65, 0.48].find(step[0])]
			_cylinder(step[0], step[1], Color(0.55, 0.24, 0.16), Vector3(0, y, 0))
		for i in 3:
			_cylinder(0.08, 1.0, Color(0.25, 0.14, 0.07), Vector3(0, ground + 1.0, 0), Vector3(PI / 2, PI * i / 3.0, 0))
		if kind == "varuna":
			_fire = AstraFx.flames(self, Vector3(0, ground + 1.0, 0), 1.8)

func _cylinder(radius: float, height: float, color: Color, at: Vector3, turn := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	_piece(mesh, color, at, turn)

func _piece(mesh: Mesh, color: Color, at: Vector3, turn := Vector3.ZERO, glows := false, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glows:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.0
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = material
	node.position = at
	node.rotation = turn
	(parent if parent else self).add_child(node)
	return node

func _process(delta: float) -> void:
	if _ring.visible:
		_ring.scale = Vector3.ONE * (1.0 + 0.07 * sin(Time.get_ticks_msec() * 0.005))
	if _wheel:
		_wheel.rotate_x(_speed * delta)

func take_hit(_amount: float, _at: Vector3, source: Node = null, data: ArrowData = null) -> void:
	if source is Player and not done and data:
		struck.emit(self, data.id)

## The right arrow arrived.
func succeed(from: Vector3) -> void:
	done = true
	remove_from_group("target")
	_ring.visible = false
	collision_layer = 0
	Sparkle.burst(get_parent(), global_position, AstraFx.COLORS[kind], 90, 4.0)
	var ground := Vector3(0, -position.y + 1.0, 0)
	match kind:
		"agni":
			_fire = AstraFx.flames(self, ground, 2.0)
			AudioManager.play("explosion", -12.0, 0.0)
		"varuna":
			AstraFx.rain(self, to_global(ground), 5.0)
			AstraFx.stop(_fire)
		"vayu":
			_speed = 16.0
			AstraFx.wind(self, global_position, global_position - from, 5.0)

