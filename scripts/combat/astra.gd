class_name Astra
## The divine arrows: when each is given, what it does where it strikes, and
## the lending of an arrow for the one fight that needs it.

## Chapters that come after Vishwamitra's gift in the story.
const AFTER_GIFT: PackedStringArray = ["ch1_", "ch2_", "ch3_", "ch4_", "ch5_", "ch6_", "ch7_", "ch8_"]

static func unlocked(arrow: ArrowData) -> bool:
	if arrow.unlock_after.is_empty():
		return false
	var done: Array = SaveManager.data.get("completed_missions", [])
	if done.has(arrow.unlock_after):
		return true
	# A save from before the Bal Kand was added has no Vishwamitra missions.
	return arrow.unlock_after == "ch10_m03" and done.any(func(id: String) -> bool:
		return AFTER_GIFT.has(id.get_slice("_", 0) + "_"))

## A foe that only one arrow can end has been worn down: lend that arrow, and
## have someone say so.
static func call_for(foe: Enemy) -> void:
	var player := GameManager.player
	if not is_instance_valid(player) or player.bow == null:
		return
	var bow := player.bow
	for i in bow.arrows.size():
		if bow.arrows[i].id != foe.data.finisher:
			continue
		bow.granted = foe.data.finisher
		bow.recharge.erase(bow.granted)
		bow.select(i)
		player.energy.value = player.energy.maximum
		EventBus.hint.emit(TranslationServer.translate("Only the %s can end him") % TranslationServer.translate(bow.arrows[i].display_name))
		if not foe.data.finisher_line.is_empty():
			EventBus.dialogue_requested.emit(PackedStringArray([foe.data.finisher_line]))
		var held := bow.granted
		foe.defeated.connect(func(_who: Enemy) -> void:
			if is_instance_valid(bow) and bow.granted == held:
				bow.granted = &"")

## What an astra does around the place it strikes. `body` has already taken the
## arrow itself.
static func strike(arrow: Arrow, at: Vector3, body: Node) -> void:
	var kind := String(arrow.data.id)
	if kind == "normal" or not arrow.shooter is Player or not arrow.is_inside_tree():
		return
	var world := arrow.get_parent() as Node3D
	if world == null:
		return
	var way := arrow.velocity.normalized()
	var tree := arrow.get_tree()
	# What it does to the ranks of a great army around that place.
	var army: Array = {"agni": [4.0, 40.0, 1.0, "burn"], "varuna": [7.0, 8.0, 0.0, "soak"], "vayu": [7.0, 12.0, 16.0, ""],
		"manava": [3.0, 30.0, 24.0, ""], "aindra": [6.0, 70.0, 5.0, ""], "brahma": [14.0, 300.0, 18.0, ""]}.get(kind, [])
	if not army.is_empty():
		for swarm: BattleSwarm in tree.get_nodes_in_group("swarm"):
			swarm.blast(at, army[0], army[1], army[2], army[3])
	match kind:
		"agni":
			var fire := AstraFx.flames(world, world.to_local(at), 1.4)
			# The wait belongs to the fire, so it ends with the level.
			fire.create_tween().tween_callback(AstraFx.stop.bind(fire)).set_delay(4.0)
			Sparkle.burst(world, at, Color(1.0, 0.5, 0.15), 60, 4.0)
			AudioManager.play_at("explosion", at, -10.0, 1.3)
			_around(arrow, at, 3.5, body, 14.0)
		"varuna":
			AstraFx.rain(world, at, 5.0)
			Sparkle.burst(world, at, Color(0.4, 0.7, 1.0), 70, 5.0)
			for foe: Enemy in _around(arrow, at, 6.0, body, 8.0):
				foe.soak(7.0)
			if body is Enemy:
				body.soak(7.0)
			Weather.shower(tree, 9.0)
		"vayu":
			AstraFx.wind(world, at, way, 2.5)
			for foe: Enemy in _around(arrow, at, 6.0, body, 6.0):
				foe.shove(_away(at, foe, way) * 14.0, 1.4)
			if body is Enemy:
				body.shove(way * Vector3(1, 0, 1) * 14.0, 1.4)
			Weather.gust(tree, 7.0)
		"manava":
			# The weapon that carried Maricha away: one foe is flung far.
			AstraFx.wind(world, at, way, 2.0)
			Sparkle.burst(world, at, arrow.data.color, 80, 6.0)
			if body is Enemy:
				body.shove(way * Vector3(1, 0, 1) * 30.0 + Vector3.UP * 7.0, 2.6)
		"aindra":
			_bolt(world, at)
			for foe: Enemy in _around(arrow, at, 4.5, body, 35.0):
				_bolt(world, foe.global_position)
			Weather.flash(tree)
			_shake(0.6)
		"brahma":
			_bolt(world, at)
			_shockwave(world, at)
			Sparkle.burst(world, at, Color(1.0, 0.92, 0.55), 160, 11.0)
			AudioManager.play_at("explosion", at, 4.0, 0.6)
			AudioManager.play("astra", -2.0, 0.0)
			_around(arrow, at, 12.0, body, 150.0)
			Weather.flash(tree)
			_shake(1.4)

## Hurts the foes near a place, and returns those still standing.
static func _around(arrow: Arrow, at: Vector3, radius: float, but: Node, damage: float) -> Array:
	var standing: Array = []
	for node: Node in arrow.get_tree().get_nodes_in_group("enemy"):
		var foe := node as Enemy
		if foe == null or foe == but or not foe.is_visible_in_tree():
			continue
		if foe.global_position.distance_to(at) > radius:
			continue
		foe.take_hit(damage, foe.global_position + Vector3.UP, arrow.shooter, arrow.data)
		if foe.state != Enemy.State.FALLEN:
			standing.append(foe)
	return standing

static func _away(from: Vector3, foe: Node3D, fallback: Vector3) -> Vector3:
	var away := (foe.global_position - from) * Vector3(1, 0, 1)
	return away.normalized() if away.length() > 0.3 else (fallback * Vector3(1, 0, 1)).normalized()

static func _shake(amount: float) -> void:
	if is_instance_valid(GameManager.player):
		GameManager.player.camera_rig.shake(amount)

## A lightning bolt from the sky.
static func _bolt(world: Node3D, at: Vector3) -> void:
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(0.75, 0.82, 1.0)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	var top := Vector3(randf_range(-3, 3), 22.0, randf_range(-3, 3))
	var last := top
	for i in range(1, 11):
		var next := top.lerp(Vector3.ZERO, i / 10.0)
		if i < 10:
			next += Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))
		for side: Vector3 in [Vector3(0.22, 0, 0), Vector3(0, 0, 0.22)]:
			for point: Vector3 in [last - side, last + side, next + side, last - side, next + side, next - side]:
				mesh.surface_add_vertex(point)
		last = next
	mesh.surface_end()
	var bolt := MeshInstance3D.new()
	bolt.mesh = mesh
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(bolt)
	bolt.global_position = at
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.8, 1.0)
	light.light_energy = 6.0
	light.omni_range = 12.0
	light.position.y = 2.0
	bolt.add_child(light)
	var tween := bolt.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.4).set_delay(0.3)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.4).set_delay(0.3)
	tween.tween_callback(bolt.queue_free)
	AudioManager.play_at("thunder", at, 0.0, 1.4)

static func _shockwave(world: Node3D, at: Vector3) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(1.0, 0.8, 0.35, 0.6)
	torus.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	world.add_child(ring)
	ring.global_position = at + Vector3.UP * 0.3
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(7, 1.2, 7), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.9)
	tween.tween_callback(ring.queue_free)
