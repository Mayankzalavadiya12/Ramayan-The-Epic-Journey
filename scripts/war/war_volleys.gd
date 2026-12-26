class_name WarVolleys
extends MultiMeshInstance3D
## Flights of arrows that cross the sky between the two great armies. They are
## only scenery and hurt nobody.

const FLIGHT := 3.2
const PER_VOLLEY := 36
const VOLLEYS := 4

var half := 34.0
var _time: Array[float] = []
var _from: Array[Vector3] = []
var _to: Array[Vector3] = []

func _ready() -> void:
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.05, 0.05, 1.1)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.16, 0.09, 0.05)
	shaft.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shaft
	multimesh.instance_count = PER_VOLLEY * VOLLEYS
	custom_aabb = AABB(Vector3(-120, 0, -120), Vector3(240, 40, 240))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in VOLLEYS:
		_time.append(0.0)
		_from.append(Vector3.ZERO)
		_to.append(Vector3.ZERO)
		_launch(i)
		_time[i] = FLIGHT * i / VOLLEYS

func _launch(i: int) -> void:
	var side := -1.0 if i % 2 == 0 else 1.0
	var north := i < 2
	var x := side * randf_range(half + 8.0, half + 40.0)
	_from[i] = Vector3(x, 2.0, -25.0 if north else 30.0)
	_to[i] = Vector3(x + randf_range(-10, 10), 0.0, 30.0 if north else -25.0)
	_time[i] = -randf_range(0.0, 1.5)

func _process(delta: float) -> void:
	for i in VOLLEYS:
		_time[i] += delta
		if _time[i] > FLIGHT:
			_launch(i)
		for n in PER_VOLLEY:
			var t := clampf((_time[i] - (n % 7) * 0.04) / FLIGHT, 0.0, 1.0)
			var spread := Vector3((n % 6) * 1.3 - 3.2, 0, (n / 6) * 0.9 - 2.6 + sin(n * 7.1))
			var at := _from[i].lerp(_to[i], t) + spread + Vector3.UP * sin(t * PI) * 17.0
			var ahead := (_to[i] - _from[i]) + Vector3.UP * cos(t * PI) * 17.0 * PI
			var basis := Basis.looking_at(ahead.normalized()) if t > 0.0 and t < 1.0 else Basis.from_scale(Vector3.ZERO)
			multimesh.set_instance_transform(i * PER_VOLLEY + n, Transform3D(basis, at))
