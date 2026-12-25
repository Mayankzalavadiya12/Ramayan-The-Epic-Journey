class_name JawModifier
extends SkeletonModifier3D
## Opens the mouth while a character speaks.

## Name of the jaw bone, and how far it turns when fully open.
var bone: StringName = &"DEF-jaw"
var angle := 0.20
var open := 0.0
var _bone := -1

func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if _bone < 0:
		_bone = skeleton.find_bone(bone)
	if _bone < 0:
		return
	var pose := skeleton.get_bone_global_pose(_bone)
	var head := skeleton.get_bone_global_pose(skeleton.get_bone_parent(_bone))
	pose.basis = Basis(head.basis.x.normalized(), open * angle) * pose.basis
	skeleton.set_bone_global_pose(_bone, pose)
