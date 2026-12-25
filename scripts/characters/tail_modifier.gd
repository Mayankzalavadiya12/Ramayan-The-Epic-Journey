class_name TailModifier
extends SkeletonModifier3D
## Lets a vanara's tail sway, and lift while running.

const COUNT := 8

var speed := 0.0
var _bones: PackedInt32Array = []
var _time := randf() * 10.0
var _lift := 0.0

func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if _bones.is_empty():
		for i in COUNT:
			_bones.append(skeleton.find_bone("DEF-tail%d" % (i + 1)))
	_time += delta * (1.0 + minf(speed, 6.0) * 0.35)
	_lift = lerpf(_lift, minf(speed, 6.0) / 6.0, 1.0 - exp(-4.0 * delta))
	for i in COUNT:
		if _bones[i] < 0:
			return
		var wave := sin(_time * 1.5 - i * 0.55) * (0.05 + 0.012 * i)
		var nod := sin(_time * 1.1 - i * 0.4 + 1.0) * 0.045 + _lift * 0.05
		var rest := skeleton.get_bone_rest(_bones[i]).basis.get_rotation_quaternion()
		# Bend around the side axis and the front axis of the whole body.
		var body := skeleton.get_bone_global_rest(_bones[i]).basis.get_rotation_quaternion()
		var bend := Quaternion(Vector3.UP, wave) * Quaternion(Vector3.RIGHT, nod)
		skeleton.set_bone_pose_rotation(_bones[i], rest * (body.inverse() * bend * body))
