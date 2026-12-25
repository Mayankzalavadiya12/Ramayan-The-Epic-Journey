class_name AimPitchModifier
extends SkeletonModifier3D
## Bends the upper body up or down so that the bow follows the camera.

var pitch := 0.0

func _process_modification() -> void:
	if absf(pitch) < 0.01:
		return
	var skeleton := get_skeleton()
	var bone := skeleton.find_bone(&"DEF-spine.002")
	var pose := skeleton.get_bone_global_pose(bone)
	var turned := Basis(Vector3.RIGHT, -pitch) * pose.basis
	skeleton.set_bone_global_pose(bone, Transform3D(turned, pose.origin))
