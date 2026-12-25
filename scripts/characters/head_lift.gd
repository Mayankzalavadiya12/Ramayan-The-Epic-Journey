class_name HeadLift
extends SkeletonModifier3D
## Lifts the head of someone who lies on the ground and still speaks.

@export var angle := 0.62

func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for bone: StringName in [&"DEF-neck", &"DEF-head"]:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			var pose := skeleton.get_bone_global_pose(index)
			pose.basis = Basis(pose.basis.x.normalized(), angle) * pose.basis
			skeleton.set_bone_global_pose(index, pose)
