@tool
extends EditorScenePostImport
## Gives every imported model the project's shared materials, matched by name.
## Shared materials mean less memory and fewer draw calls.

const FOLDER := "res://resources/materials/%s.tres"

func _post_import(scene: Node) -> Object:
	_apply(scene)
	return scene

func _apply(node: Node) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var material: Material = node.mesh.surface_get_material(i)
			if material and ResourceLoader.exists(FOLDER % material.resource_name):
				node.mesh.surface_set_material(i, load(FOLDER % material.resource_name))
	for child in node.get_children():
		_apply(child)
