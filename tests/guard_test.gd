extends Node
## Checks that a watchman of Lanka sees Hanuman and sends him back.
func _ready() -> void:
	var tree := get_tree()
	await tree.process_frame
	reparent(tree.root)
	tree.current_scene = null
	SaveManager.slot = 99
	SaveManager.new_game()
	SaveManager.mark_film(5)
	SaveManager.data["mission"] = "ch5_m04"
	tree.change_scene_to_file(GameManager.chapter(5).level_scene)
	await tree.create_timer(4.0).timeout
	var level: Node = tree.current_scene
	var box := level.get_node("DialogueBox")
	for i in 10:
		if box.visible:
			box.advance()
		await tree.create_timer(0.4).timeout
	var guard: Watchman = level.find_children("Watchman*", "Node3D", true, false)[0]
	var player := GameManager.player
	var front: Vector3 = guard.get_child(0).global_basis.z.normalized()
	player.global_position = guard.global_position + front * 4.0 + Vector3.UP * 0.3
	await tree.create_timer(2.5).timeout
	var back: Node3D = level.get_node("Spawn_ch5_m04")
	var ok := player.global_position.distance_to(back.global_position) < 3.0
	print("RESULT: %s (player %s)" % ["CAUGHT AND SENT BACK" if ok else "FAILED", player.global_position])
	SaveManager.backend.remove(99)
	tree.quit()
