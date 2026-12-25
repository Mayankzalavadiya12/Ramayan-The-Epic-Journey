extends SceneTree
## Creates project settings, input actions, shared materials and the UI theme.
## Run: godot --headless --script res://tools/setup_project.gd

const TEX := "res://assets/textures/"
const MAT := "res://resources/materials/"

func _initialize() -> void:
	_settings()
	_inputs()
	_materials()
	_theme()
	ProjectSettings.save()
	quit()

func _settings() -> void:
	var values := {
		"application/config/name": "Ramayan - The Epic Journey",
		"application/config/description": "A 3D adventure that follows Lord Rama's journey.",
		"application/config/version": "0.6.0",
		"application/config/icon": "res://icon.png",
		"application/run/main_scene": "res://scenes/main_menu/splash.tscn",
		"application/config/features": PackedStringArray(["4.8", "Mobile"]),
		"application/boot_splash/bg_color": Color(0.022, 0.034, 0.066),
		"application/boot_splash/show_image": true,
		"application/boot_splash/image": "res://assets/app_icon/boot_splash.png",
		"display/window/size/viewport_width": 1600,
		"display/window/size/viewport_height": 900,
		"display/window/stretch/mode": "canvas_items",
		"display/window/stretch/aspect": "expand",
		"display/window/handheld/orientation": 4,
		"rendering/renderer/rendering_method": "mobile",
		"rendering/renderer/rendering_method.mobile": "mobile",
		"rendering/textures/vram_compression/import_etc2_astc": true,
		"rendering/lights_and_shadows/directional_shadow/size": 2048,
		"rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality": 2,
		"rendering/anti_aliasing/quality/msaa_3d": 1,
		"rendering/textures/canvas_textures/default_texture_filter": 3,
		"physics/3d/physics_engine": "Jolt Physics",
		"physics/common/physics_interpolation": true,
		"gui/theme/custom": "res://resources/ui_theme.tres",
		"audio/buses/default_bus_layout": "res://resources/audio_bus_layout.tres",
		"internationalization/locale/translations": PackedStringArray(["res://localization/story.en.translation", "res://localization/story.hi.translation", "res://localization/ui.hi.translation"]),
		"internationalization/locale/fallback": "en",
		"input_devices/pointing/emulate_touch_from_mouse": false,
		"layer_names/3d_physics/layer_1": "World",
		"layer_names/3d_physics/layer_2": "Player",
		"layer_names/3d_physics/layer_3": "Enemies",
		"layer_names/3d_physics/layer_4": "Targets",
		"layer_names/3d_physics/layer_5": "Interactables",
	}
	for key: String in values:
		ProjectSettings.set_setting(key, values[key])
	for item: String in ["EventBus:event_bus", "SettingsManager:settings_manager", "SaveManager:save_manager", "AudioManager:audio_manager", "VoiceManager:voice_manager", "SceneLoader:scene_loader", "UiEffects:ui_effects", "MissionManager:mission_manager", "GameManager:game_manager"]:
		ProjectSettings.set_setting("autoload/" + item.get_slice(":", 0), "*res://scripts/managers/%s.gd" % item.get_slice(":", 1))
	# The sound buses are in resources/audio_bus_layout.tres. Edit them in the Audio panel.

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.device = -1
	return event

func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.device = -1
	return event

func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	return event

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.device = -1
	event.axis_value = value
	return event

func _inputs() -> void:
	var map := {
		"move_left": [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1)],
		"move_forward": [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1)],
		"move_back": [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1)],
		"look_left": [_axis(JOY_AXIS_RIGHT_X, -1)],
		"look_right": [_axis(JOY_AXIS_RIGHT_X, 1)],
		"look_up": [_axis(JOY_AXIS_RIGHT_Y, -1)],
		"look_down": [_axis(JOY_AXIS_RIGHT_Y, 1)],
		"run": [_key(KEY_SHIFT), _pad(JOY_BUTTON_LEFT_STICK)],
		"jump": [_key(KEY_SPACE), _pad(JOY_BUTTON_A)],
		"dodge": [_key(KEY_CTRL), _key(KEY_C), _pad(JOY_BUTTON_B)],
		"interact": [_key(KEY_E), _pad(JOY_BUTTON_X)],
		"shoot": [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)],
		"aim": [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1)],
		"next_arrow": [_key(KEY_Q), _pad(JOY_BUTTON_Y)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P), _pad(JOY_BUTTON_START)],
	}
	for action: String in map:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.25, "events": map[action]})

func _shader(shader: String, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/%s.gdshader" % shader)
	for key: String in values:
		material.set_shader_parameter(key, values[key])
	return material

func _save(material: Material, name: String) -> void:
	ResourceSaver.save(material, MAT + name + ".tres")

func _materials() -> void:
	DirAccess.make_dir_recursive_absolute("res://resources/materials")
	var people := {
		"skin": [0.52, 0.0, 0.35, 0.45], "cloth": [0.85, 0.0, 0.22, 0.25], "gold": [0.3, 0.85, 0.15, 0.6],
		"gem": [0.12, 0.1, 0.6, 0.8], "hair": [0.5, 0.0, 0.25, 0.45], "eye": [0.12, 0.0, 0.0, 0.7],
		"metal": [0.42, 0.7, 0.2, 0.5], "leafmat": [0.7, 0.0, 0.2, 0.3],
	}
	for name: String in people:
		var v: Array = people[name]
		_save(_shader("character", {"roughness": v[0], "metallic": v[1], "rim": v[2], "specular": v[3], "brightness": 1.0}), name)
	_people()
	var surfaces := {
		"stone": ["real_blocks", 0.42, 0.8, 0.9, 0.0, 1.0], "plaster": ["real_marble", 0.30, 0.55, 0.7, 0.0, 1.1], "brick": ["real_bricks", 0.34, 0.85, 0.9, 0.0, 1.05],
		"redstone": ["real_red", 0.45, 0.85, 1.0, 0.0, 1.0], "floor": ["real_floor", 0.25, 0.3, 0.6, 0.0, 1.15], "wood": ["bark", 0.9, 0.8, 0.6, 0.0, 1.5],
		"rock": ["real_rock", 0.22, 0.9, 1.2, 0.35, 0.8], "thatch": ["thatch", 0.8, 0.95, 1.0, 0.0, 1.1], "soilmat": ["soil", 0.5, 0.95, 0.8, 0.0, 1.0], "bark": ["real_bark", 0.5, 0.92, 1.2, 0.12, 1.25],
	}
	for name: String in surfaces:
		var v: Array = surfaces[name]
		var brighten := _shader("surface", {"albedo_map": load(TEX + v[0] + "_albedo.jpg"), "normal_map": load(TEX + v[0] + "_normal.jpg"),
			"scale": v[1], "roughness": v[2], "normal_strength": v[3], "moss": v[4], "brightness": v[5]})
		_save(brighten, name)
	_save(_shader("surface", {"albedo_map": load(TEX + "real_blocks_albedo.jpg"), "normal_map": load(TEX + "real_blocks_normal.jpg"), "scale": 0.42, "roughness": 0.8, "tint": Color("dcbb8a")}), "sandstone")
	for name: String in ["leaf_broad", "leaf_flower", "leaf_feather"]:
		_save(_shader("foliage", {"albedo_map": load(TEX + name + ".png"), "wind": 0.10, "tint": Color(1.35, 1.4, 1.2)}), name)
	_save(_shader("foliage", {"albedo_map": load(TEX + "fern.png"), "wind": 0.05, "tint": Color(0.92, 0.92, 0.66)}), "fern")
	_save(_shader("foliage", {"albedo_map": load(TEX + "grass_blades.png"), "wind": 0.13, "wind_speed": 1.8, "fade_start": 24.0, "fade_end": 38.0, "cut": 0.35, "tint": Color(0.86, 0.92, 0.55)}), "grass_blades")
	_save(_shader("terrain", {"grass_map": load(TEX + "grass_albedo.jpg"), "soil_map": load(TEX + "soil_albedo.jpg"), "sand_map": load(TEX + "sand_albedo.jpg"),
		"rock_map": load(TEX + "rock_albedo.jpg"), "grass_normal": load(TEX + "grass_normal.jpg"), "soil_normal": load(TEX + "soil_normal.jpg"), "rock_normal": load(TEX + "rock_normal.jpg")}), "terrain")
	# The forest floor: fallen leaves, mud and moss scans.
	_save(_shader("terrain", {"grass_map": load(TEX + "real_leaves_albedo.jpg"), "soil_map": load(TEX + "real_mud_albedo.jpg"), "sand_map": load(TEX + "real_path_albedo.jpg"), "rock_map": load(TEX + "real_rock_albedo.jpg"),
		"grass_normal": load(TEX + "real_leaves_normal.jpg"), "soil_normal": load(TEX + "real_mud_normal.jpg"), "rock_normal": load(TEX + "real_rock_normal.jpg"), "bump": 1.0, "grass_tint": Color(0.80, 0.92, 0.66)}), "terrain_forest")
	for name: String in ["plant_shrub", "plant_calathea", "plant_anthurium", "plant_pachira", "plant_pachira_bark"]:
		_save(_shader("plant", {"albedo_map": load(TEX + name + ".jpg"), "normal_map": load(TEX + name + "_normal.jpg"), "tint": Color(1.25, 1.35, 1.1)}), name)
	for name: String in ["rock_moss", "roots", "stump"]:
		_save(_shader("scan", {"albedo_map": load(TEX + name + ".jpg"), "normal_map": load(TEX + name + "_normal.jpg")}), name)
	_save(_shader("water", {"ripple": load(TEX + "water_normal.jpg")}), "water")
	_save(_shader("water", {"ripple": load(TEX + "water_normal.jpg"), "sky": Color(0.50, 0.66, 0.74), "shine": 0.30, "glitter": 0.12, "flow": Vector2(0.012, 0.004)}), "water_lake")
	_save(_shader("glow", {"color": Color(1.0, 0.55, 0.15), "strength": 1.6, "flicker": 0.18, "billboard": true}), "glow_fire")
	_save(_shader("glow", {"color": Color(1.0, 0.82, 0.4), "strength": 0.9, "flicker": 0.06, "billboard": true}), "glow_gold")
	_save(_shader("glow", {"color": Color(1.0, 0.86, 0.6), "strength": 0.22, "beam": true}), "sunbeam")
	_save(_shader("glow", {"color": Color(1.0, 0.95, 0.85), "strength": 0.7, "beam": true}), "trail")
	for item: Array in [["flame", Color(1.0, 0.5, 0.12), 3.0], ["glow", Color(1.0, 0.6, 0.2), 2.0]]:
		var bright := StandardMaterial3D.new()
		bright.albedo_color = item[1]
		bright.emission_enabled = true
		bright.emission = item[1]
		bright.emission_energy_multiplier = item[2]
		_save(bright, item[0])

## Materials of the realistic characters. Each character has its own skin picture.
func _people() -> void:
	var dir := TEX + "characters/"
	var pores := load(dir + "skin_normal.jpg")
	for file in ResourceLoader.list_directory(dir):
		var name := file.get_basename()
		if name.ends_with("_skin"):
			var soft := name.begins_with("sita") or name.begins_with("kaikeyi") or name.contains("woman")
			_save(_shader("skin", {"albedo_map": load(dir + file), "normal_map": pores, "detail": 0.25 if soft else 0.5}), name)
		elif name.begins_with("hair_"):
			_save(_shader("hair", {"albedo_map": load(dir + file)}), name)
		elif name.begins_with("brow_") or name == "lash":
			_save(_shader("lashes", {"albedo_map": load(dir + file)}), name)
	_save(_shader("eye", {"albedo_map": load(dir + "eye_real.png")}), "eye_real")
	# name: picture, all gold, normal depth, roughness, sheen
	var textiles := {
		"silk": ["silk", 0.0, 0.8, 0.5, 0.3], "zari": ["zari", 0.0, 1.0, 0.55, 0.25], "cotton": ["cotton", 0.0, 1.0, 0.85, 0.15],
		"leather": ["cotton", 0.0, 0.8, 0.6, 0.1], "strands": ["strands", 0.0, 1.0, 0.55, 0.15], "gold_carved": ["gold_carved", 1.0, 1.1, 0.35, 0.2],
		"plume": ["plume", 0.0, 1.0, 0.7, 0.12], "fur": ["fur", 0.0, 0.7, 0.75, 0.15], "fur_gold": ["fur", 0.25, 0.7, 0.45, 0.45],
	}
	for name: String in textiles:
		var v: Array = textiles[name]
		_save(_shader("textile", {"pattern_map": load(dir + v[0] + ".png"), "normal_map": load(dir + v[0] + "_normal.png"), "all_gold": v[1], "depth": v[2], "roughness": v[3], "sheen": v[4]}), name)
	for item: Array in [["pearl", 0.18, 0.0, 0.3, 0.6], ["wood_bead", 0.5, 0.0, 0.15, 0.4], ["armor", 0.38, 0.75, 0.2, 0.5]]:
		_save(_shader("character", {"roughness": item[1], "metallic": item[2], "rim": item[3], "specular": item[4]}), item[0])

func _box(color: Color, border := Color.TRANSPARENT, width := 0, radius := 6, margin := 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	if margin > 0.0:
		style.content_margin_left = margin * 1.6
		style.content_margin_right = margin * 1.6
		style.content_margin_top = margin * 0.7
		style.content_margin_bottom = margin * 0.7
	return style

## A frame from assets/textures/ui, cut so that its corners never stretch.
## pad is the soft light around the frame, which lies outside the control.
func _frame(name: String, corner: int, pad: int, side := 24.0, top := 8.0) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/textures/ui/%s.png" % name)
	box.set_texture_margin_all(corner + pad)
	box.set_expand_margin_all(pad)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	return box

func _theme() -> void:
	var gold := Color("f3c766")
	var cream := Color("fdf3dd")
	var ink := Color("2a1204")
	var navy := Color("0d1728")
	var theme := Theme.new()
	var title: Font = load("res://assets/fonts/YatraOne-Regular.ttf")
	var bold: Font = load("res://assets/fonts/Mukta-SemiBold.ttf")
	theme.default_font = load("res://assets/fonts/Mukta-Regular.ttf")
	theme.default_font_size = 23
	for type: String in ["Label", "Button", "CheckButton", "OptionButton", "PopupMenu"]:
		theme.set_color("font_color", type, cream)
	theme.set_color("font_outline_color", "Label", Color(0.02, 0.02, 0.05, 0.72))
	theme.set_constant("outline_size", "Label", 4)
	var kinds := {
		"Title": [title, 50, gold, 10], "Heading": [title, 30, gold, 6], "Speaker": [title, 29, gold, 7], "LogoLine": [bold, 34, Color("ffe9b8"), 9],
		"CardTitle": [title, 23, gold, 5], "Subtitle": [theme.default_font, 26, cream, 7], "Muted": [theme.default_font, 20, Color("e9ddc6"), 4], "MissionTitle": [bold, 24, gold, 6],
	}
	for kind: String in kinds:
		theme.set_type_variation(kind, "Label")
		theme.set_font("font", kind, kinds[kind][0])
		theme.set_font_size("font_size", kind, kinds[kind][1])
		theme.set_color("font_color", kind, kinds[kind][2])
		theme.set_constant("outline_size", kind, kinds[kind][3])
	for kind: String in ["Title", "LogoLine", "Heading", "Speaker", "CardTitle"]:
		theme.set_color("font_outline_color", kind, Color(ink, 0.92))
		theme.set_color("font_shadow_color", kind, Color(0, 0, 0, 0.5))
		theme.set_constant("shadow_offset_y", kind, 3)
		theme.set_constant("shadow_offset_x", kind, 0)
	theme.set_constant("line_spacing", "CardTitle", -5)
	# type: [parent, normal, hover, pressed, disabled, focus, corner, light, side margin]
	var buttons := {
		"Button": ["", "button", "button_hover", "button_pressed", "button_off", "button_focus", 22, 12, 24.0],
		"NavButton": ["Button", "button", "button_hover", "button_pressed", "button_off", "button_focus", 22, 12, 34.0],
		"PrimaryButton": ["Button", "button_red", "button_red", "button_pressed", "button_off", "button_focus", 22, 12, 34.0],
		"CardButton": ["Button", "card", "card_hover", "card_hover", "card_off", "card_focus", 32, 12, 16.0],
		"OptionButton": ["", "field", "field_hover", "field_hover", "field", "field_focus", 14, 4, 18.0],
	}
	for type: String in buttons:
		var set_of: Array = buttons[type]
		if not set_of[0].is_empty():
			theme.set_type_variation(type, set_of[0])
		var states := ["normal", "hover", "pressed", "disabled", "focus"]
		for i in states.size():
			theme.set_stylebox(states[i], type, _frame(set_of[i + 1], set_of[6], set_of[7], set_of[8], 5.0))
		theme.set_stylebox("hover_pressed", type, theme.get_stylebox("pressed", type))
		theme.set_font("font", type, bold)
		theme.set_font_size("font_size", type, 28 if type in ["NavButton", "PrimaryButton"] else 24)
		theme.set_constant("h_separation", type, 26 if type in ["NavButton", "PrimaryButton"] else 12)
		theme.set_constant("icon_max_width", type, 42)
		theme.set_constant("outline_size", type, 5)
		theme.set_color("font_outline_color", type, Color(0.02, 0.02, 0.04, 0.6))
		for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(state, type, Color.WHITE)
		theme.set_color("font_disabled_color", type, Color(cream, 0.42))
		theme.set_color("icon_disabled_color", type, Color(0.7, 0.72, 0.8, 0.45))
	# Round gold button, for the music on the title screen.
	theme.set_type_variation("RoundButton", "Button")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var round := StyleBoxTexture.new()
		round.texture = load("res://assets/textures/ui/%s.png" % ("round_red" if "pressed" in state else "round"))
		round.set_content_margin_all(14)
		theme.set_stylebox(state, "RoundButton", round)
	theme.set_stylebox("focus", "RoundButton", StyleBoxEmpty.new())
	theme.set_constant("icon_max_width", "RoundButton", 48)
	# On and off
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", _box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 0, 4))
		if state != "normal":
			theme.set_color("font_%s_color" % state, "CheckButton", cream)
	theme.set_stylebox("focus", "CheckButton", _box(Color(gold, 0.10), Color(gold, 0.5), 1, 8, 4))
	theme.set_font_size("font_size", "CheckButton", 22)
	theme.set_constant("h_separation", "CheckButton", 14)
	theme.set_constant("icon_max_width", "CheckButton", 80)
	for icon: String in ["checked", "checked_disabled", "unchecked", "unchecked_disabled"]:
		theme.set_icon(icon, "CheckButton", load("res://assets/textures/ui/switch_%s.png" % ("off" if icon.begins_with("un") else "on")))
	# Panels
	theme.set_stylebox("panel", "PanelContainer", _frame("panel", 64, 16, 0.0, 0.0))
	theme.set_type_variation("StoryPanel", "PanelContainer")
	theme.set_stylebox("panel", "StoryPanel", _frame("card", 32, 12, 0.0, 0.0))
	theme.set_type_variation("Badge", "PanelContainer")
	theme.set_stylebox("panel", "Badge", _frame("badge", 20, 8, 26.0, 9.0))
	theme.set_stylebox("panel", "PopupMenu", _box(navy, gold, 2, 0, 10))
	theme.set_stylebox("hover", "PopupMenu", _box(Color("9c1b12"), Color.TRANSPARENT, 0, 0, 8))
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_font_size("font_size", "PopupMenu", 24)
	theme.set_constant("v_separation", "PopupMenu", 14)
	# Bars and sliders
	var bar := _box(Color("060a12", 0.86), Color("e0a83e"), 2, 6)
	bar.set_expand_margin_all(4)
	theme.set_stylebox("background", "ProgressBar", bar)
	var fill := _box(Color("e8a22c"), Color("ffe08a"), 0, 3)
	fill.border_width_top = 3
	fill.border_blend = true
	theme.set_stylebox("fill", "ProgressBar", fill)
	theme.set_stylebox("slider", "HSlider", _box(Color("060a12"), Color("8a6228"), 1, 5, 5))
	theme.set_stylebox("grabber_area", "HSlider", _box(Color("c98a24"), Color("ffe08a"), 1, 5, 5))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _box(Color("ffc64f"), Color("fff0b0"), 1, 5, 5))
	theme.set_icon("grabber", "HSlider", load("res://assets/textures/ui/knob.png"))
	theme.set_icon("grabber_highlight", "HSlider", load("res://assets/textures/ui/knob_hover.png"))
	theme.set_icon("grabber_disabled", "HSlider", load("res://assets/textures/ui/knob.png"))
	theme.set_stylebox("scroll", "VScrollBar", _box(Color("060a12"), Color("8a6228"), 1, 4, 4))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", _box(gold if state == "grabber" else Color("ffe08a"), Color.TRANSPARENT, 0, 4, 4))
	ResourceSaver.save(theme, "res://resources/ui_theme.tres")
