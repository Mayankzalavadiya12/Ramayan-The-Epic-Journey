class_name Weather
extends Node3D
## Sun, cloud, wind, rain and storm over a level. Each mission starts with the
## weather its moment in the story calls for, and it drifts while you play.
## The astras can bring a shower, a gust or a flash of lightning.

## cover: cloud in the sky. sun: part of the sunlight left. fog: how much
## thicker the air. rain, wind: 0 or 1.
const KINDS := {
	"clear": {"cover": 0.45, "sun": 1.0, "fog": 1.0, "grey": 0.0, "rain": 0.0, "wind": 0.0},
	"cloudy": {"cover": 0.9, "sun": 0.65, "fog": 1.3, "grey": 0.45, "rain": 0.0, "wind": 0.0},
	"windy": {"cover": 0.65, "sun": 0.9, "fog": 1.1, "grey": 0.15, "rain": 0.0, "wind": 1.0},
	"rain": {"cover": 1.0, "sun": 0.45, "fog": 1.8, "grey": 0.75, "rain": 1.0, "wind": 0.0},
	"storm": {"cover": 1.0, "sun": 0.3, "fog": 2.2, "grey": 0.95, "rain": 1.0, "wind": 1.0},
}
## What a kind of weather may turn into if a mission goes on for long.
const DRIFT := {"clear": ["cloudy", "windy"], "cloudy": ["clear", "windy"], "windy": ["clear", "cloudy"],
	"rain": ["storm", "cloudy"], "storm": ["rain"]}
const BY_MISSION := {
	"ch9_m03": "windy", "ch9_m04": "cloudy", "ch9_m05": "cloudy",
	"ch10_m02": "storm", "ch10_m04": "windy", "ch10_m05": "storm",
	"ch11_m02": "rain", "ch11_m03": "windy", "ch12_m03": "cloudy",
	"ch1_m03": "windy", "ch1_m05": "storm", "ch1_m06": "rain",
	"ch2_m01": "cloudy", "ch2_m03": "cloudy", "ch2_m04": "windy", "ch2_m05": "storm",
	"ch3_m02": "windy", "ch3_m04": "cloudy", "ch3_m05": "storm", "ch3_m06": "cloudy", "ch3_m07": "rain",
	"ch4_m01": "windy", "ch4_m03": "windy", "ch4_m04": "cloudy", "ch4_m05": "storm", "ch4_m06": "rain",
	"ch5_m01": "windy", "ch5_m02": "storm", "ch5_m03": "cloudy", "ch5_m05": "cloudy", "ch5_m06": "windy",
	"ch6_m02": "windy", "ch6_m03": "storm", "ch6_m05": "rain",
	"ch7_m01": "cloudy", "ch7_m02": "windy", "ch7_m03": "rain", "ch7_m04": "cloudy", "ch7_m05": "storm", "ch7_m06": "storm",
	"ch8_m02": "cloudy", "ch8_m03": "windy",
}
const GREY := {"top": Color(0.2, 0.23, 0.3), "horizon": Color(0.45, 0.47, 0.52), "sun_color": Color(0.35, 0.36, 0.4),
	"cloud_light": Color(0.55, 0.57, 0.63), "cloud_dark": Color(0.2, 0.22, 0.28)}
const DRIFT_AFTER := 100.0
## The sky shader's own colours, for a level that does not set one.
const PLAIN := {"top": Color(0.2, 0.42, 0.68), "horizon": Color(0.92, 0.78, 0.58), "sun_color": Color(1.0, 0.8, 0.5),
	"cloud_light": Color(1.0, 0.92, 0.8), "cloud_dark": Color(0.6, 0.6, 0.66)}

static var current: Weather

var kind := "clear"
## The weather of the story, to return to after an astra's shower or gust.
var _story := "clear"
var _borrowed := 0.0
var _drift := DRIFT_AFTER
var _now := {}
var _step := 0.0
var _flash := 0.0
var _next_bolt := 6.0
var _environment: Environment
var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _base := {}
var _rain: CPUParticles3D
var _dust: CPUParticles3D
var _sound: AudioStreamPlayer

static func shower(_tree: SceneTree, seconds: float) -> void:
	if is_instance_valid(current):
		current.borrow("storm" if current.kind == "storm" else "rain", seconds)

static func gust(_tree: SceneTree, seconds: float) -> void:
	if is_instance_valid(current):
		current.borrow("storm" if current.kind in ["rain", "storm"] else "windy", seconds)

static func flash(_tree: SceneTree) -> void:
	if is_instance_valid(current):
		current._flash = 0.3

func setup(environment_node: WorldEnvironment, sun: DirectionalLight3D) -> void:
	current = self
	if environment_node:
		# A copy, so that what the weather changes is never saved to the level.
		_environment = environment_node.environment.duplicate()
		if _environment.sky:
			_environment.sky = _environment.sky.duplicate()
			_sky = _environment.sky.sky_material.duplicate() as ShaderMaterial
			_environment.sky.sky_material = _sky
		environment_node.environment = _environment
		_base["fog"] = _environment.fog_density
		_base["fog_color"] = _environment.fog_light_color
		_base["ambient"] = _environment.ambient_light_energy
	_sun = sun
	if sun:
		_base["sun"] = sun.light_energy
	if _sky:
		for key: String in GREY:
			var value: Variant = _sky.get_shader_parameter(key)
			_base[key] = value if value is Color else PLAIN[key]
	_rain = _make_rain()
	_dust = _make_dust()
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"Effects"
	var loop := (load("res://assets/audio/rain.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_sound.stream = loop
	_sound.volume_db = -10.0
	add_child(_sound)
	_now = KINDS["clear"].duplicate()
	_apply()

func _exit_tree() -> void:
	if current == self:
		current = null

## The weather for a mission. `at_once` skips the slow change.
func begin(mission: String, at_once := false) -> void:
	_story = BY_MISSION.get(mission, "clear")
	_borrowed = 0.0
	_drift = DRIFT_AFTER
	change(_story, at_once)

func change(to: String, at_once := false) -> void:
	kind = to
	if at_once:
		_now = KINDS[to].duplicate()
		_apply()

## A change that passes by itself.
func borrow(to: String, seconds: float) -> void:
	_borrowed = seconds
	change(to)

func _process(delta: float) -> void:
	if _borrowed > 0.0:
		_borrowed -= delta
		if _borrowed <= 0.0:
			change(_story)
	else:
		_drift -= delta
		if _drift <= 0.0:
			_drift = DRIFT_AFTER
			_story = (DRIFT[_story] as Array).pick_random()
			change(_story)
	# The sky is redrawn a few times a second, not every frame, to spare phones.
	_step -= delta
	var flashing := _flash > 0.0
	_flash -= delta
	if _step <= 0.0:
		_step = 0.25
		var goal: Dictionary = KINDS[kind]
		var changed := false
		for key: String in goal:
			if not is_equal_approx(_now[key], goal[key]):
				_now[key] = move_toward(_now[key], goal[key], 0.12)
				changed = true
		if changed:
			_apply()
	if flashing and _sun:
		_sun.light_energy = _base["sun"] * (_now["sun"] + (2.5 if _flash > 0.0 else 0.0))
	if kind == "storm":
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(5.0, 12.0)
			_flash = 0.22
			AudioManager.play("thunder", randf_range(-12.0, -5.0), 0.15)
	var camera := get_viewport().get_camera_3d()
	if camera:
		var ahead := -camera.global_basis.z * Vector3(1, 0, 1)
		var around := camera.global_position + ahead.normalized() * 6.0
		_rain.global_position = around + Vector3.UP * 8.0
		_dust.global_position = around + Vector3(-9.0, -1.0, 0.0)

func _apply() -> void:
	var grey: float = _now["grey"]
	if _environment:
		_environment.fog_density = _base["fog"] * _now["fog"]
		_environment.fog_light_color = (_base["fog_color"] as Color).lerp(GREY["horizon"], grey)
		# The grey sky gives less light of its own; keep the ground readable.
		_environment.ambient_light_energy = _base["ambient"] * (1.0 + grey * 0.55)
	if _sun:
		_sun.light_energy = _base["sun"] * _now["sun"]
	if _sky:
		_sky.set_shader_parameter("clouds", _now["cover"])
		for key: String in GREY:
			_sky.set_shader_parameter(key, (_base[key] as Color).lerp(GREY[key], grey))
	var wet: bool = _now["rain"] > 0.3
	_rain.emitting = wet
	_rain.visible = wet
	_rain.direction = Vector3(0.35 * _now["wind"], -1, 0).normalized()
	_dust.emitting = _now["wind"] > 0.3
	if wet and not _sound.playing:
		_sound.play()
	elif not wet:
		_sound.stop()

func _scale() -> float:
	return [0.4, 0.75, 1.0][SettingsManager.quality]

func _material(color: Color, billboard: BaseMaterial3D.BillboardMode) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = color
	look.albedo_texture = load("res://assets/textures/soft_dot.png")
	look.billboard_mode = billboard
	look.billboard_keep_scale = true
	return look

func _make_rain() -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.amount = int(900 * _scale())
	node.lifetime = 0.7
	node.preprocess = 0.7
	node.local_coords = false
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = Vector3(12, 0.5, 12)
	node.spread = 1.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 15.0
	node.initial_velocity_max = 19.0
	node.particle_flag_align_y = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.9)
	quad.material = _material(Color(0.8, 0.87, 0.97, 0.65), BaseMaterial3D.BILLBOARD_DISABLED)
	(quad.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	node.mesh = quad
	node.emitting = false
	add_child(node)
	return node

## Leaves and dust carried on the wind.
func _make_dust() -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.amount = int(90 * _scale())
	node.lifetime = 2.6
	node.local_coords = false
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = Vector3(3, 2.0, 10)
	node.direction = Vector3(1, 0.05, 0.15)
	node.spread = 12.0
	node.gravity = Vector3(0, -0.6, 0)
	node.initial_velocity_min = 6.0
	node.initial_velocity_max = 10.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.09)
	quad.material = _material(Color(0.62, 0.45, 0.18, 0.95), BaseMaterial3D.BILLBOARD_PARTICLES)
	node.mesh = quad
	node.emitting = false
	add_child(node)
	return node
