class_name Hud
extends CanvasLayer
## Everything on screen during play. It only listens to signals.

const BAR_COLORS := {"Health": Color("c8382c"), "Stamina": Color("d9a441"), "Energy": Color("4d9fc4")}

var _player: Player
var _level: Level
var _bars := {}
var _hint_tween: Tween
var _banner_tween: Tween
var _boss_health: HealthComponent
var astra_bar := AstraBar.new()

@onready var play_ui: Control = $Play
@onready var mission_title: Label = $Play/Mission/Title
@onready var mission_text: Label = $Play/Mission/Text
@onready var prompt: Label = $Play/Prompt
@onready var crosshair: Crosshair = $Play/Crosshair
@onready var hint: Label = $Play/Hint
@onready var arrow_name: Label = $Play/Arrow
@onready var marker: Control = $Play/Marker
@onready var marker_text: Label = $Play/Marker/Distance
@onready var boss_box: Control = $Play/Boss
@onready var boss_name: Label = $Play/Boss/Name
@onready var boss_bar: ProgressBar = $Play/Boss/Bar
@onready var banner: Control = $Banner
@onready var banner_small: Label = $Banner/Small
@onready var banner_big: Label = $Banner/Big
@onready var vignette: ColorRect = $Vignette
@onready var minimap: Minimap = $Play/Minimap
@onready var touch: TouchControls = $Touch
@onready var defeat: Control = $Defeat

func _ready() -> void:
	_level = get_parent() as Level
	for key in ["Health", "Stamina", "Energy"]:
		var bar: ProgressBar = play_ui.get_node("Bars/" + key)
		var fill: StyleBoxFlat = bar.get_theme_stylebox("fill").duplicate()
		fill.bg_color = BAR_COLORS[key]
		fill.border_color = BAR_COLORS[key].lightened(0.35)
		bar.add_theme_stylebox_override("fill", fill)
		_bars[key] = bar
	for node in [prompt, hint, boss_box, banner, defeat, marker]:
		node.visible = false
	touch.visible = GameManager.is_touch()
	$Play/Keys.visible = not GameManager.is_touch()
	if GameManager.is_touch(): # Larger words for a small screen.
		for label: Label in [mission_title, mission_text, hint, arrow_name]:
			label.add_theme_font_size_override("font_size", label.get_theme_font_size("font_size") + 6)
	EventBus.mission_started.connect(_on_mission_started)
	EventBus.objective_changed.connect(_on_objective_changed)
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.hint.connect(show_hint)
	EventBus.ability_unlocked.connect(_on_ability)
	EventBus.mission_completed.connect(_on_astra_gift)
	EventBus.boss_engaged.connect(_on_boss)
	EventBus.boss_defeated.connect(func() -> void: boss_box.visible = false)
	EventBus.damage_dealt.connect(_on_damage)
	EventBus.player_defeated.connect(func() -> void:
		defeat.visible = true
		UiEffects.open(defeat.get_node("Text")))
	GameManager.state_changed.connect(_on_state)
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_connect_player(_level.get_node("Player"))
	_on_state(GameManager.state)

## Keeps the bars and buttons clear of a notch or rounded corners.
func _fit_screen() -> void:
	var edge := GameManager.safe_margins()
	for part: Control in [play_ui, touch]:
		part.offset_left = edge.x
		part.offset_top = edge.y
		part.offset_right = -edge.z
		part.offset_bottom = -edge.w

func _exit_tree() -> void:
	GameManager.state_changed.disconnect(_on_state)

func _connect_player(player: Player) -> void:
	if not player.is_node_ready():
		await player.ready
	_player = player
	player.health.changed.connect(_set_bar.bind("Health"))
	player.stamina.changed.connect(_set_bar.bind("Stamina"))
	player.energy.changed.connect(_set_bar.bind("Energy"))
	player.health.damaged.connect(func(_a: float) -> void: _pulse_vignette())
	player.bow.draw_changed.connect(crosshair.set_draw)
	player.bow.arrow_changed.connect(_on_arrow)
	player.interactor.focus_changed.connect(_on_focus)
	_on_arrow(player.bow.arrow())
	touch.setup(player)
	astra_bar.setup(player)
	touch.astra_bar = astra_bar
	play_ui.add_child(astra_bar)
	minimap.setup(player, _level)

func _set_bar(value: float, maximum: float, key: String) -> void:
	_bars[key].max_value = maximum
	_bars[key].value = value

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and MissionManager.objective():
		_on_objective_changed(MissionManager.objective(), MissionManager.count)
		_on_focus(_player.interactor.focus if _player else null)

func _on_state(state: GameManager.State) -> void:
	play_ui.visible = state == GameManager.State.PLAYING
	touch.visible = play_ui.visible and GameManager.is_touch()

## The strength of both armies, at the top of the screen.
func watch(swarm: BattleSwarm) -> void:
	var tally := Label.new()
	tally.name = "Tally"
	tally.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tally.offset_left = -360
	tally.offset_right = 360
	tally.offset_top = 92
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tally.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tally.add_theme_font_size_override("font_size", 24 if GameManager.is_touch() else 20)
	tally.add_theme_constant_override("outline_size", 8)
	tally.add_theme_color_override("font_outline_color", Color.BLACK)
	tally.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6))
	play_ui.add_child(tally)
	var write := func() -> void:
		var parts := PackedStringArray()
		if swarm.strength[0] > 0:
			parts.append("%s %d" % [tr("Vanar Sena"), swarm.alive(0)])
		parts.append("%s %d" % [tr("Rakshasa Sena"), swarm.alive(1)])
		parts.append("%s %d" % [tr("Struck by you"), swarm.struck_by_player])
		if GameManager.in_war() and Account.is_signed_in():
			parts.append(" %d" % Wallet.balance)
		tally.text = "   |   ".join(parts)
	swarm.tally_changed.connect(write)
	Wallet.changed.connect(write)
	swarm.tree_exiting.connect(func() -> void: Wallet.changed.disconnect(write))
	swarm.tree_exiting.connect(tally.queue_free)
	write.call()

## Missions after which the story gives Rama new astras.
func _on_astra_gift(mission: MissionData) -> void:
	if _player == null or _player.melee:
		return
	var given := PackedStringArray()
	for arrow: ArrowData in _player.bow.arrows:
		if arrow.unlock_after == mission.id:
			given.append(tr(arrow.display_name).trim_suffix(" arrow"))
	if not given.is_empty():
		_show_banner("New astra", ", ".join(given))

func _on_arrow(arrow: ArrowData) -> void:
	arrow_name.text = arrow.display_name
	arrow_name.modulate = arrow.color.lerp(Color.WHITE, 0.4)

func _on_focus(target: Interactable) -> void:
	prompt.visible = target != null and not GameManager.is_touch()
	touch.set_interact(tr(target.prompt) if target else "")
	if target:
		prompt.text = "[E]  " + tr(target.prompt)

func _on_mission_started(mission: MissionData) -> void:
	mission_title.text = mission.title
	mission_text.text = ""
	if not mission.quiet:
		if GameManager.state == GameManager.State.CINEMATIC:
			await EventBus.cinematic_finished
		if not mission.intro.is_empty():
			await EventBus.dialogue_finished
		_show_banner("Mission", mission.title)

func _on_objective_changed(objective: ObjectiveData, count: int) -> void:
	mission_text.text = tr(objective.text)
	if objective.count > 1:
		mission_text.text += "  (%d/%d)" % [count, objective.count]

func _on_mission_completed(mission: MissionData) -> void:
	mission_text.text = ""
	if not mission.quiet:
		_show_banner("Mission complete", mission.title)

func _on_ability(id: StringName) -> void:
	for i in _player.bow.arrows.size():
		if _player.bow.arrows[i].ability == id:
			_show_banner("New arrow", _player.bow.arrows[i].display_name)
			_player.bow.select(i)
	AudioManager.play("mission_complete", -4.0, 0.0)

func _show_banner(small: String, big: String) -> void:
	if _banner_tween:
		_banner_tween.kill()
	banner_small.text = small
	banner_big.text = big
	banner.visible = true
	banner.modulate.a = 0.0
	UiEffects.cascade(banner, Vector2(0, 24), 0.08)
	_banner_tween = create_tween()
	_banner_tween.tween_property(banner, "modulate:a", 1.0, 0.35)
	_banner_tween.tween_interval(1.8)
	_banner_tween.tween_property(banner, "modulate:a", 0.0, 0.5)
	_banner_tween.tween_callback(banner.hide)

func show_hint(text: String) -> void:
	if _hint_tween:
		_hint_tween.kill()
	hint.text = text
	hint.visible = true
	hint.modulate.a = 1.0
	_hint_tween = create_tween()
	_hint_tween.tween_interval(2.2)
	_hint_tween.tween_property(hint, "modulate:a", 0.0, 0.4)
	_hint_tween.tween_callback(hint.hide)

func _on_boss(display_name: String, health: HealthComponent) -> void:
	_boss_health = health
	boss_box.visible = true
	var fill: StyleBoxFlat = boss_bar.get_theme_stylebox("fill").duplicate()
	fill.bg_color = Color("b3201a")
	fill.border_color = Color("ff7a5c")
	boss_bar.add_theme_stylebox_override("fill", fill)
	boss_name.text = display_name
	boss_bar.max_value = health.maximum
	boss_bar.value = health.value
	health.changed.connect(func(value: float, _m: float) -> void: boss_bar.value = value)

func _on_damage(at: Vector3, amount: float, critical: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(at):
		return
	var label := Label.new()
	label.text = str(roundi(amount))
	label.theme_type_variation = &"Speaker" if critical else &""
	label.add_theme_constant_override("outline_size", 8)
	play_ui.add_child(label)
	label.position = camera.unproject_position(at) + Vector2(randf_range(-24, 24), -20)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 56, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tween.tween_callback(label.queue_free)
	crosshair.confirm(critical)

func _pulse_vignette() -> void:
	vignette.visible = true
	vignette.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(vignette, "modulate:a", 0.0, 0.6)

func _process(_delta: float) -> void:
	if not play_ui.visible or _player == null:
		return
	crosshair.visible = _player.camera_rig.aiming
	_update_marker()

func _update_marker() -> void:
	var goals := _level.goals()
	minimap.goals = goals
	marker.visible = not goals.is_empty() and not _player.camera_rig.aiming
	if goals.is_empty():
		return
	var nearest := goals[0]
	for goal in goals:
		if goal.distance_squared_to(_player.global_position) < nearest.distance_squared_to(_player.global_position):
			nearest = goal
	var camera := _player.camera_rig.camera
	var size := play_ui.size
	var at := camera.unproject_position(nearest)
	if camera.is_position_behind(nearest):
		at = Vector2(size.x - at.x, size.y - 150)
	marker.position = at.clamp(Vector2(70, 130), size - Vector2(70, 130))
	marker_text.text = "%d m" % roundi(nearest.distance_to(_player.global_position))
