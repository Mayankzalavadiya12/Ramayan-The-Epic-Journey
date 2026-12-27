class_name WarPage
extends Control
## The War section of the main menu: the Ram Sena on the left, the army of
## Ravana on the right, and the choice of battle in the middle.

signal back
## The diamonds were tapped: show the account page.
signal account

const PHOTO := "res://assets/textures/war/%s.png"
const BACK_ICON := preload("res://assets/textures/ui/icon_back.png")
const WAR_ICON := preload("res://assets/textures/ui/icon_war.png")
const LOCK_ICON := preload("res://assets/textures/ui/icon_lock.png")
## The warriors shown under the great fighter of each side.
const RAM_SENA := [["sugriva", "Sugriva"], ["angada", "Angada"], ["vibhishana", "Vibhishana"], ["jambavan", "Jambavan"]]
const LANKA_SENA := [["demon", "Rakshasa"], ["demon_archer", "Demon archer"]]
const GOLD := Color(1.0, 0.8, 0.4)
const RED := Color(1.0, 0.42, 0.3)

var hero := "rama"
var foe := "ravana"
## The chosen mission, or empty when a free battle is chosen.
var mission := "m1"

var _mission_box: VBoxContainer
var _mission_grid: GridContainer
var _mission_buttons := {}
var _duel_box: VBoxContainer
var _tabs := {}
var _brief: Label
var _progress: Label
var _purse: Button

var _grid: GridContainer
var _buttons := {}
var _hero_photo: TextureRect
var _hero_name: Label
var _foe_photo: TextureRect
var _foe_name: Label
var _chosen: Label
var _start: Button
var _columns: Array[Control] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The title picture stays behind, but must not compete with the two armies.
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.07, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	center.add_child(row)

	var left := _side(row, "Ram Sena", GOLD, RAM_SENA)
	_hero_photo = left[0]
	_hero_name = left[1]
	_battle_column(row)
	var right := _side(row, "Ravan Sena", RED, LANKA_SENA)
	_foe_photo = right[0]
	_foe_name = right[1]
	_select_mission(mission)
	_show_tab(true)

## One army: its name, a large picture of the chosen fighter and its warriors.
func _side(row: HBoxContainer, title: String, tint: Color, sena: Array) -> Array:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 390
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.09, 0.82).lerp(tint, 0.06)
	style.border_color = tint.darkened(0.15)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	row.add_child(panel)
	_columns.append(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_label(box, title, &"Title").add_theme_color_override("font_color", tint)
	var photo := _picture(box, Vector2(362, 431))
	var fighter := _label(box, "", &"Subtitle")
	var warriors := HBoxContainer.new()
	warriors.alignment = BoxContainer.ALIGNMENT_CENTER
	warriors.add_theme_constant_override("separation", 8)
	box.add_child(warriors)
	for warrior: Array in sena:
		var one := VBoxContainer.new()
		one.add_theme_constant_override("separation", 0)
		warriors.add_child(one)
		_picture(one, Vector2(84, 84)).texture = load(PHOTO % warrior[0])
		var name_label := _label(one, warrior[1], &"Muted")
		name_label.add_theme_font_size_override("font_size", 17)
	return [photo, fighter]

func _battle_column(row: HBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 690
	row.add_child(box)
	_columns.append(box)
	_label(box, "War", &"Title")
	_purse = Button.new()
	_purse.name = "Purse"
	_purse.theme_type_variation = &"NavButton"
	_purse.custom_minimum_size = Vector2(420, 44)
	_purse.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_purse.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_purse.pressed.connect(func() -> void:
		AudioManager.play("ui_click", -8.0)
		account.emit())
	box.add_child(_purse)
	Wallet.changed.connect(_show_purse)
	Account.changed.connect(_show_purse)
	_show_purse()
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	box.add_child(tabs)
	var tab_group := ButtonGroup.new()
	for missions: bool in [true, false]:
		var tab := Button.new()
		tab.text = "Missions" if missions else "Free battle"
		tab.toggle_mode = true
		tab.button_group = tab_group
		tab.theme_type_variation = &"NavButton"
		tab.custom_minimum_size = Vector2(250, 56)
		tab.add_theme_color_override("font_pressed_color", GOLD)
		tab.pressed.connect(func() -> void:
			AudioManager.play("ui_click", -8.0)
			_show_tab(missions))
		tabs.add_child(tab)
		_tabs[missions] = tab
	_mission_box = VBoxContainer.new()
	_mission_box.add_theme_constant_override("separation", 8)
	box.add_child(_mission_box)
	_mission_list(_mission_box)
	_duel_box = VBoxContainer.new()
	box.add_child(_duel_box)
	_grid = GridContainer.new()
	_grid.columns = WarCatalog.duel_foes().size()
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_duel_box.add_child(_grid)
	var group := ButtonGroup.new()
	for hero_id: String in WarCatalog.duel_heroes():
		for foe_id: String in WarCatalog.duel_foes():
			var button := Button.new()
			button.toggle_mode = true
			button.button_group = group
			button.theme_type_variation = &"CardButton"
			button.custom_minimum_size = Vector2(212, 100)
			button.add_theme_font_size_override("font_size", 19)
			button.add_theme_color_override("font_pressed_color", GOLD)
			button.pressed.connect(func() -> void:
				AudioManager.play("ui_click", -8.0)
				_select(hero_id, foe_id))
			_grid.add_child(button)
			_gold_frame(button)
			_buttons[WarCatalog.key(hero_id, foe_id)] = button
	_chosen = _label(box, "", &"Speaker")
	_start = Button.new()
	_start.text = "Start battle"
	_start.icon = WAR_ICON
	_start.add_theme_constant_override("icon_max_width", 44)
	_start.theme_type_variation = &"PrimaryButton"
	_start.custom_minimum_size = Vector2(350, 68)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start.pressed.connect(func() -> void:
		AudioManager.play("ui_click", -8.0)
		if mission.is_empty():
			GameManager.start_war(hero, foe)
		else:
			GameManager.start_mission(mission))
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	box.add_child(actions)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.icon = BACK_ICON
	back_button.theme_type_variation = &"NavButton"
	back_button.custom_minimum_size = Vector2(230, 68)
	back_button.pressed.connect(func() -> void: back.emit())
	actions.add_child(back_button)
	actions.add_child(_start)

## The six missions, with their difficulty and the stars already won.
func _mission_list(box: VBoxContainer) -> void:
	_mission_grid = GridContainer.new()
	_mission_grid.columns = 2
	_mission_grid.add_theme_constant_override("h_separation", 10)
	_mission_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(_mission_grid)
	var group := ButtonGroup.new()
	for item: Dictionary in WarCatalog.MISSIONS:
		var id: String = item["id"]
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"CardButton"
		button.custom_minimum_size = Vector2(340, 108)
		button.add_theme_font_size_override("font_size", 19)
		button.add_theme_color_override("font_pressed_color", GOLD)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void:
			AudioManager.play("ui_click", -8.0)
			_select_mission(id))
		_gold_frame(button)
		_mission_grid.add_child(button)
		_mission_buttons[id] = button
	_brief = _label(box, "", &"Muted")
	_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief.custom_minimum_size = Vector2(690, 58)
	_brief.add_theme_font_size_override("font_size", 19)
	_progress = _label(box, "", &"Muted")
	_progress.add_theme_color_override("font_color", GOLD)

## A golden frame marks the chosen button.
func _gold_frame(button: Button) -> void:
	var frame := Panel.new()
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = GOLD
	border.set_border_width_all(5)
	border.set_corner_radius_all(16)
	frame.add_theme_stylebox_override("panel", border)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.visible = false
	button.add_child(frame)
	button.toggled.connect(func(on: bool) -> void: frame.visible = on)

func _show_tab(missions: bool) -> void:
	_tabs[missions].set_pressed_no_signal(true)
	_mission_box.visible = missions
	_duel_box.visible = not missions
	if missions:
		_select_mission(mission if not mission.is_empty() else "m1")
	else:
		_select(hero if WarCatalog.duel_heroes().has(hero) else "rama", foe if WarCatalog.duel_foes().has(foe) else "ravana")

func _select_mission(id: String) -> void:
	var data := WarCatalog.mission(id)
	var open := WarCatalog.is_mission_open(id)
	mission = id
	hero = data["hero"]
	foe = data["foe"]
	_mission_buttons[id].button_pressed = true
	_versus(hero, foe)
	_brief.text = data["brief"] if open else "Win the mission before this one to open it."
	_chosen.text = data["name"]
	_start.disabled = not open

func _versus(hero_id: String, foe_id: String) -> void:
	_hero_photo.texture = load(PHOTO % hero_id)
	_hero_name.text = WarCatalog.HEROES[hero_id]["name"]
	# Indrajit is Meghnad's title, so they share a picture.
	var picture := "meghnad" if foe_id == "indrajit" else foe_id
	_foe_photo.texture = load(PHOTO % (picture if not picture.is_empty() else "demon"))
	_foe_name.text = WarCatalog.FOES[foe_id]["name"] if not foe_id.is_empty() else "Rakshasa army"

func _label(parent: Node, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func _picture(parent: Node, size: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture

## Shows the two fighters of a free battle. It starts only with the red button.
func _select(hero_id: String, foe_id: String) -> void:
	mission = ""
	hero = hero_id
	foe = foe_id
	_versus(hero, foe)
	_buttons[WarCatalog.key(hero, foe)].set_pressed_no_signal(false)
	_buttons[WarCatalog.key(hero, foe)].button_pressed = true
	_chosen.text = tr("%s vs %s") % [tr(_hero_name.text), tr(_foe_name.text)]
	_start.disabled = false

func _show_purse() -> void:
	_purse.text = " %d" % Wallet.balance if Account.is_signed_in() else tr("Guest: sign in to earn diamonds")

## Writes the buttons again, so that new victories and the language are shown.
func refresh() -> void:
	_show_purse()
	for hero_id: String in WarCatalog.duel_heroes():
		for foe_id: String in WarCatalog.duel_foes():
			var text := "%s\n%s" % [tr(WarCatalog.HEROES[hero_id]["name"]), tr("vs %s") % tr(WarCatalog.FOES[foe_id]["name"])]
			if WarCatalog.is_won(hero_id, foe_id):
				text = "★ " + text
			_buttons[WarCatalog.key(hero_id, foe_id)].text = text
	var done := 0
	var newest := "m1"
	for i in WarCatalog.MISSIONS.size():
		var item: Dictionary = WarCatalog.MISSIONS[i]
		var id: String = item["id"]
		var stars := WarCatalog.stars(id)
		var open := WarCatalog.is_mission_open(id)
		done += int(stars > 0)
		if open and stars == 0:
			newest = id
		var level: int = item["difficulty"]
		var button: Button = _mission_buttons[id]
		button.icon = null if open else LOCK_ICON
		button.add_theme_constant_override("icon_max_width", 30)
		button.text = "%d. %s\n%s %s   %s" % [i + 1, tr(item["name"]), tr("Difficulty"),
			"◆".repeat(level) + "◇".repeat(5 - level), "★".repeat(stars) + "☆".repeat(3 - stars)]
		button.modulate = Color.WHITE if open else Color(0.62, 0.62, 0.68)
	_progress.text = tr("Missions won: %d of %d") % [done, WarCatalog.MISSIONS.size()]
	if _mission_box.visible:
		_select_mission(newest)
	else:
		_select(hero, foe)

func focus_first() -> void:
	for column in _columns:
		UiEffects.open(column)
	_start.grab_focus()
