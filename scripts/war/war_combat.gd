class_name WarCombat
extends Node
## The hero's battle skills: the shield, the sword or the great gada blow, and
## the divine weapon (Divya Astra) with its own bar.

signal astra_used

const FULL := 100.0
const SWORD_DAMAGE := 42.0
const SMASH_DAMAGE := 48.0
const ASTRA_DAMAGE := 330.0

var level: WarLevel
var hero: Dictionary
var astra := 35.0
var casting := false
var touch_block := false

var _wait := 0.0
var _sword: Node3D
var _shield: MeshInstance3D
var _ui := CanvasLayer.new()
var _bar := ProgressBar.new()
var _name := Label.new()
var _base_time := 1.0

func setup(war_level: WarLevel, hero_data: Dictionary) -> void:
	level = war_level
	hero = hero_data
	_actions()
	var player := level.player
	EventBus.damage_dealt.connect(func(_at: Vector3, amount: float, _critical: bool) -> void: charge(amount * 0.1))
	player.health.damaged.connect(func(amount: float) -> void: charge(amount * 0.3))
	player.blocked.connect(_on_blocked)
	if not hero["mace"]:
		_sword = _make_sword()
		player.model._attach(&"DEF-hand.R", _sword)
		_sword.visible = false
	_shield = _make_shield()
	player.add_child(_shield)
	_build_ui()
	level.hud.touch.war = self

static func _actions() -> void:
	for item: Array in [["war_astra", KEY_F, JOY_BUTTON_Y], ["war_block", KEY_V, JOY_BUTTON_LEFT_SHOULDER], ["war_strike", KEY_R, JOY_BUTTON_X]]:
		if InputMap.has_action(item[0]):
			continue
		InputMap.add_action(item[0])
		var key := InputEventKey.new()
		key.physical_keycode = item[1]
		InputMap.action_add_event(item[0], key)
		var button := InputEventJoypadButton.new()
		button.button_index = item[2]
		InputMap.action_add_event(item[0], button)

func charge(amount: float) -> void:
	if not casting:
		astra = minf(astra + amount, FULL)

func _process(delta: float) -> void:
	var playing := GameManager.state == GameManager.State.PLAYING
	_ui.visible = playing and not level.over and not level.cinema.playing
	_bar.value = astra
	_name.text = tr(hero["astra"]) + ("  -  " + tr("READY") if astra >= FULL else "")
	_name.modulate = hero["color"].lerp(Color.WHITE, 0.3 + 0.3 * sin(Time.get_ticks_msec() * 0.008)) if astra >= FULL else Color(0.9, 0.86, 0.78)

func _physics_process(delta: float) -> void:
	_wait -= delta
	var player := level.player
	var active := GameManager.can_play() and not player.health.is_dead() and not level.over
	if active:
		charge(1.1 * delta)
	var block := active and not casting and (touch_block or Input.is_action_pressed("war_block")) and player.stamina.value > 6.0
	if block:
		var near := player._enemy_within(14.0, -1.0)
		player.model.turn_to(near.global_position - player.global_position if near else player.camera_rig.flat_forward(), 14.0 * delta)
		player.bow.cancel()
	player.blocking = block
	_shield.visible = block
	_shield.position = player.model.global_basis.z.normalized() * 0.65 + Vector3.UP * 1.1
	_shield.basis = Basis(Vector3.UP, player.model.global_rotation.y) * Basis(Vector3.RIGHT, PI / 2.0)
	if not active:
		return
	if Input.is_action_just_pressed("war_strike"):
		strike()
	if Input.is_action_just_pressed("war_astra"):
		use_astra()

func _on_blocked(from: Vector3) -> void:
	AudioManager.play("clash", -5.0)
	var at := level.player.global_position + Vector3.UP * 1.2
	WarFx.burst(level, at + (from - at).limit_length(0.7), Color(1.0, 0.8, 0.3), 10, 0.07, 4.0)

## Bow heroes draw a sword. Gada heroes bring the gada down with all their might.
func strike() -> void:
	var player := level.player
	if _wait > 0.0 or casting or level.over or not GameManager.can_play() or player.health.is_dead():
		return
	var mace: bool = hero["mace"]
	if mace and not player.stamina.spend(30.0):
		EventBus.hint.emit("Too tired")
		return
	_wait = 3.0 if mace else 0.8
	player.bow.cancel()
	var near := player._enemy_within(6.0, -1.0)
	player.model.turn_to(near.global_position - player.global_position if near else player.camera_rig.flat_forward(), 1.0)
	if _sword:
		_sword.visible = true
	player.model.action(&"Sword_Attack", 1.1 if mace else 1.7)
	AudioManager.play("swing", -2.0, 0.15)
	await get_tree().create_timer(0.45 if mace else 0.25, false).timeout
	if not player.health.is_dead() and GameManager.can_play():
		var hit := false
		for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
			if enemy is Enemy and enemy.visible and player._in_reach(enemy, 4.2 if mace else 2.6, -1.0 if mace else 0.1):
				enemy.take_hit(SMASH_DAMAGE if mace else SWORD_DAMAGE, enemy.global_position + Vector3.UP, player)
				hit = true
		if mace:
			WarFx.ring(level, player.global_position, 4.2, hero["color"], 0.4)
			WarFx.dust(level, player.global_position, 4.0)
			AudioManager.play("explosion", -12.0)
			player.camera_rig.shake(0.6)
		if hit:
			AudioManager.play("clash", -8.0)
	await get_tree().create_timer(0.35, false).timeout
	if _sword:
		_sword.visible = false

## The great enemy, or else the nearest demon.
func _target() -> Enemy:
	var boss := level.boss
	if is_instance_valid(boss) and boss.visible and boss.state != Enemy.State.FALLEN:
		return boss
	return level.player._enemy_within(60.0, -1.0)

func use_astra() -> void:
	var player := level.player
	if casting or level.over or not GameManager.can_play() or player.health.is_dead():
		return
	if astra < FULL:
		EventBus.hint.emit("The astra is not ready yet")
		return
	var target := _target()
	if target == null:
		EventBus.hint.emit("No enemy to strike")
		return
	casting = true
	astra = 0.0
	player.shielded = true
	player.health.invulnerable = true
	player.bow.cancel()
	astra_used.emit()
	EventBus.hint.emit(tr(hero["astra"]) + "!")
	AudioManager.play("astra", 0.0, 0.0)
	var color: Color = hero["color"]
	var at := target.global_position
	at.y = 0.0
	_base_time = Engine.time_scale
	Engine.time_scale = _base_time * 0.35
	var toward := (at - player.global_position) * Vector3(1, 0, 1)
	player.model.turn_to(toward, 1.0)
	level.cinema.orbit(player.global_position.lerp(at, 0.6), clampf(toward.length() * 0.55, 8.0, 15.0), 4.5, 2.4)
	WarFx.ring(level, player.global_position, 3.0, color, 0.5)
	WarFx.flash(level, player.global_position + Vector3.UP * 2.0, color, 4.0, 10.0)
	if hero["mace"]:
		await _leap(at - toward.normalized() * 1.8)
	else:
		player.model.start_aim()
		await get_tree().create_timer(0.25, false).timeout
		player.model.release_bow()
		if hero["name"] == "Lakshmana":
			await _rain(at, color)
		else:
			await _arrow_of_light(player.global_position + Vector3.UP * 3.0, at + Vector3.UP, color)
	if is_instance_valid(target) and target.visible:
		at = target.global_position
		at.y = 0.0
	_blast(at, color)
	await get_tree().create_timer(0.35, false).timeout
	Engine.time_scale = _base_time
	player.model.stop_aim()
	casting = false
	await get_tree().create_timer(0.6, false).timeout
	if not level.over:
		player.shielded = false

func _blast(at: Vector3, color: Color) -> void:
	var radius := 9.0
	WarFx.explosion(level, at, color, radius)
	level.player.camera_rig.shake(1.0)
	for swarm: BattleSwarm in get_tree().get_nodes_in_group("swarm"):
		swarm.blast(at, 13.0, 300.0, 18.0)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if enemy is Enemy and Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z).length() < radius:
			if enemy == level.boss:
				level.release_boss()
			enemy.take_hit(ASTRA_DAMAGE, enemy.global_position + Vector3.UP, level.player)

## One blazing arrow (the Brahmastra).
func _arrow_of_light(from: Vector3, to: Vector3, color: Color) -> void:
	var bolt := _bolt(color, 1.0)
	level.add_child(bolt)
	bolt.global_position = from
	bolt.look_at(to)
	var tween := bolt.create_tween()
	tween.tween_property(bolt, "global_position", to, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	bolt.queue_free()

## Many arrows of light from the sky (the Indrastra).
func _rain(at: Vector3, color: Color) -> void:
	for i in 14:
		var spot := at + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		var bolt := _bolt(color, 0.5)
		level.add_child(bolt)
		bolt.global_position = spot + Vector3(-3, 16, 3)
		bolt.look_at(spot)
		var tween := bolt.create_tween()
		tween.tween_property(bolt, "global_position", spot, 0.32)
		tween.tween_callback(func() -> void:
			WarFx.burst(level, spot, color, 8, 0.25, 5.0)
			bolt.queue_free())
		await get_tree().create_timer(0.03, false).timeout
	await get_tree().create_timer(0.3, false).timeout

func _bolt(color: Color, size: float) -> Node3D:
	var bolt := Node3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.02 * size
	shaft.bottom_radius = 0.09 * size
	shaft.height = 2.6 * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color.lerp(Color.WHITE, 0.6)
	shaft.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = shaft
	mesh.rotation.x = -PI / 2.0
	bolt.add_child(mesh)
	var trail := WarFx.fire(0.8 * size, 26)
	trail.lifetime = 0.35
	trail.preprocess = 0.0
	trail.color_ramp = WarFx._ramp([Color.WHITE, color, Color(color.r, color.g, color.b, 0.0)])
	trail.gravity = Vector3.ZERO
	bolt.add_child(trail)
	return bolt

## Hanuman and Angada leap onto the enemy and strike the earth.
func _leap(to: Vector3) -> void:
	var player := level.player
	var limit := WarLevel.ARENA - 2.0
	to = Vector3(clampf(to.x, -limit, limit), player.global_position.y, clampf(to.z, -limit, limit))
	var from := player.global_position
	player.set_physics_process(false)
	player.model.action(&"Sword_Attack", 0.9)
	var tween := player.create_tween()
	tween.tween_method(func(t: float) -> void:
		player.global_position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 5.0, 0.0, 1.0, 0.6)
	await tween.finished
	player.velocity = Vector3.ZERO
	player.set_physics_process(true)
	player.reset_physics_interpolation()

func _exit_tree() -> void:
	if casting:
		Engine.time_scale = _base_time

func _make_sword() -> Node3D:
	var sword := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.85, 0.87, 0.92)
	steel.metallic = 0.85
	steel.roughness = 0.3
	var gold := steel.duplicate()
	gold.albedo_color = Color(0.95, 0.7, 0.2)
	for part: Array in [[Vector3(0.05, 0.85, 0.012), 0.52, steel], [Vector3(0.22, 0.035, 0.05), 0.08, gold], [Vector3(0.035, 0.16, 0.035), -0.01, gold]]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		box.material = part[2]
		mesh.mesh = box
		mesh.position.y = part[1]
		sword.add_child(mesh)
	sword.transform = Transform3D(BowVisual.GRIP, Vector3(0, 0.1, 0))
	return sword

func _make_shield() -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.6
	disc.height = 0.03
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(1.0, 0.72, 0.2, 0.28)
	disc.material = material
	var shield := MeshInstance3D.new()
	shield.mesh = disc
	shield.visible = false
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shield

## The astra bar, at the bottom of the screen.
func _build_ui() -> void:
	_ui.layer = 1
	add_child(_ui)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -230
	box.offset_right = 230
	box.offset_top = -150
	box.offset_bottom = -62
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(box)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 24)
	_name.add_theme_constant_override("outline_size", 8)
	_name.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_name)
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.03, 0.02, 0.75)
	back.border_color = Color(0.85, 0.65, 0.25)
	back.set_border_width_all(2)
	back.set_corner_radius_all(9)
	var fill := back.duplicate()
	fill.bg_color = hero["color"]
	_bar.add_theme_stylebox_override("background", back)
	_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_bar)
