class_name BowVisual
extends Node3D
## The bow in the left hand, its moving string and the arrow on it.

const BOW := preload("res://assets/environments/bow.glb")
const ARROW := preload("res://assets/environments/arrow.glb")
const TIP := Vector3(0, 0.72, -0.2)
## Turns the bow so that it stands upright in the fist while aiming.
const GRIP := Basis(Vector3(-1, 0, 0), Vector3(0, 0.168, 0.986), Vector3(0, 0.986, -0.168))

var pull := 0.0
var _model: HumanoidModel
var _strings: Array[MeshInstance3D] = []
var _arrow: Node3D

func setup(model: HumanoidModel) -> void:
	_model = model
	transform = Transform3D(GRIP, Vector3(0, 0.1, 0))
	add_child(BOW.instantiate())
	var line := CylinderMesh.new()
	line.top_radius = 0.0025
	line.bottom_radius = 0.0025
	line.height = 1.0
	line.radial_segments = 4
	line.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.93, 0.88, 0.75)
	line.material = material
	for i in 2:
		var part := MeshInstance3D.new()
		part.mesh = line
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		_strings.append(part)
	_arrow = ARROW.instantiate()
	_arrow.visible = false
	add_child(_arrow)

func nock_position() -> Vector3:
	return global_transform * Vector3(0, 0, -0.2)

func _process(_delta: float) -> void:
	var nock := Vector3(0, 0, TIP.z)
	if pull > 0.01:
		var hand := global_transform.affine_inverse() * _model.bone_position(&"DEF-f_index.01.R")
		nock = nock.lerp(Vector3(hand.x * 0.4, hand.y, hand.z), pull)
	_stretch(_strings[0], TIP, nock)
	_stretch(_strings[1], Vector3(TIP.x, -TIP.y, TIP.z), nock)
	_arrow.visible = pull > 0.01
	if _arrow.visible:
		var forward := (Vector3(0, 0.02, 0.05) - nock).normalized()
		_arrow.transform = Transform3D(Basis(Quaternion(Vector3.UP, forward)), nock + forward * 0.4)

func _stretch(part: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var along := b - a
	var up := along.normalized()
	var side := up.cross(Vector3.RIGHT).normalized()
	part.transform = Transform3D(Basis(side.cross(up), along, side), (a + b) * 0.5)
