class_name WarCatalog
## The heroes, enemies and missions of the War section, and what has been won.
## To add a hero, an enemy or a mission, add it here.

static var path := "user://war.cfg"
const CHARACTER := "res://assets/characters/%s.glb"

## "astra" is the divine attack of the hero. "extra" heroes only fight in missions.
const HEROES := {
	"rama": {"name": "Rama", "model": "rama", "health": 170.0, "size": 1.0, "mace": false, "jump": 1.0,
		"astra": "Brahmastra", "color": Color(1.0, 0.78, 0.25)},
	"lakshmana": {"name": "Lakshmana", "model": "lakshmana", "health": 160.0, "size": 1.0, "mace": false, "jump": 1.0,
		"astra": "Indrastra", "color": Color(0.45, 0.75, 1.0)},
	"hanuman": {"name": "Hanuman", "model": "hanuman", "health": 240.0, "size": 1.12, "mace": true, "jump": 1.8,
		"astra": "Gada Prahar", "color": Color(1.0, 0.55, 0.15)},
	"angada": {"name": "Angada", "model": "angada", "health": 230.0, "size": 1.08, "mace": true, "jump": 1.4,
		"astra": "Bhumi Prahar", "color": Color(0.65, 1.0, 0.4), "extra": true},
}

## "power" is a special trick: "rage" shoots volleys and calls guards, "vanish"
## hides and moves, "slam" shakes the ground around him.
const FOES := {
	"ravana": {"name": "Ravana", "model": "ravana", "size": 1.3, "health": 900.0, "damage": 13.0,
		"range": 15.0, "cooldown": 1.9, "ranged": true, "power": "rage", "tint": Color(0, 0, 0, 0)},
	"meghnad": {"name": "Meghnad", "model": "khara", "size": 1.15, "health": 650.0, "damage": 12.0,
		"range": 17.0, "cooldown": 1.7, "ranged": true, "power": "vanish", "tint": Color(0.05, 0.08, 0.45, 0.5)},
	"kumbhakarna": {"name": "Kumbhakarna", "model": "viradha", "size": 2.7, "health": 1300.0, "damage": 24.0,
		"range": 4.3, "cooldown": 2.6, "ranged": false, "power": "slam", "tint": Color(0, 0, 0, 0)},
	"vajradamshtra": {"name": "Vajradamshtra", "model": "demon", "size": 1.6, "health": 520.0, "damage": 16.0,
		"range": 2.9, "cooldown": 2.0, "ranged": false, "power": "", "tint": Color(0.6, 0.3, 0.0, 0.35), "extra": true},
	"dhumraksha": {"name": "Dhumraksha", "model": "demon", "size": 1.75, "health": 700.0, "damage": 18.0,
		"range": 3.1, "cooldown": 2.1, "ranged": false, "power": "slam", "tint": Color(0.3, 0.3, 0.34, 0.55), "extra": true},
	"indrajit": {"name": "Indrajit", "model": "khara", "size": 1.18, "health": 750.0, "damage": 13.0,
		"range": 17.0, "cooldown": 1.6, "ranged": true, "power": "vanish", "tint": Color(0.05, 0.08, 0.45, 0.5), "extra": true},
}

## Waves: d = rakshasa, f = swift flanker, a = archer, s = shield bearer,
## h = heavy rakshasa, c = commander, B = the great enemy. Each wave is stronger
## than the one before it.
## Spoken lines are [speaker, id of the line in the story text].
const MISSIONS := [
	{"id": "m1", "name": "Lanka Battlefield Begins", "hero": "rama", "foe": "", "difficulty": 1,
		"brief": "Break the first line of the rakshasa army before the gates of Lanka.",
		"waves": ["ddddd", "dddaa", "ffffaa", "sssdaa", "ddffhaa", "sshaac"], "sena": 10,
		"intro": [["Narrator", "war1_1"], ["Sugriva", "war1_2"], ["Rama", "war1_3"]],
		"boss": [], "win": [["Rama", "war1_win"]]},
	{"id": "m2", "name": "Vanar Sena vs Rakshasa Sena", "hero": "angada", "foe": "vajradamshtra", "difficulty": 2,
		"brief": "Lead the vanaras as Angada and defeat the commander Vajradamshtra.",
		"waves": ["dddddd", "ffffaa", "sssdaa", "ddhhaa", "sscaaff", "Bsshaa"], "sena": 11,
		"intro": [["Angada", "war2_1"]],
		"boss": [["Vajradamshtra", "war2_boss"]], "win": [["Angada", "war2_win"]]},
	{"id": "m3", "name": "Hanuman's Powerful Battle", "hero": "hanuman", "foe": "dhumraksha", "difficulty": 3,
		"brief": "Win the western gate with the gada. Dhumraksha shakes the ground: jump or move away.",
		"waves": ["ddddaa", "sssffa", "hhddaa", "ffffffaa", "ssccaa", "Bsshaa"], "sena": 9,
		"intro": [["Hanuman", "war3_1"]],
		"boss": [["Dhumraksha", "war3_boss"]], "win": [["Hanuman", "war3_win"]]},
	{"id": "m4", "name": "Lakshmana vs Indrajit", "hero": "lakshmana", "foe": "indrajit", "difficulty": 3,
		"brief": "Indrajit vanishes by his magic. Watch for him and strike when he appears.",
		"waves": ["ffffaa", "sssaaa", "ddhffaa", "ssscaa", "ffffcaa", "Bssaaa"], "sena": 9,
		"intro": [["Vibhishana", "war4_1"]],
		"boss": [["Indrajit", "war4_boss"], ["Lakshmana", "war4_2"]], "win": [["Vibhishana", "war4_win"]]},
	{"id": "m5", "name": "Kumbhakarna Battle", "hero": "rama", "foe": "kumbhakarna", "difficulty": 4,
		"brief": "The giant has woken. Keep your distance and dodge when the ground glows.",
		"waves": ["ddddaaa", "sshhaa", "ffffffaa", "sssccaa", "hhhsaaa", "Bsshaa"], "sena": 12,
		"intro": [["Narrator", "war5_1"]],
		"boss": [["Kumbhakarna", "war5_boss"], ["Rama", "war5_2"]], "win": [["Narrator", "war5_win"]]},
	{"id": "m6", "name": "Final Battle: Rama vs Ravana", "hero": "rama", "foe": "ravana", "difficulty": 5,
		"brief": "Weaken Ravana, then end the war with the Brahmastra.",
		"waves": ["ffffaaa", "sssdaaa", "hhffaaa", "ssscaaa", "ccffaaa", "hhssaaa", "Bsscaa"], "sena": 12,
		"intro": [["Ravana", "war6_1"], ["Rama", "war6_2"], ["Ravana", "war6_3"]],
		"boss": [], "win": [["Narrator", "war6_win"], ["Rama", "war6_win2"]]},
]

## The waves of a free battle, when no mission gives them.
const DUEL_WAVES := ["ddddd", "dddaaf", "ffffaa", "sssdaa", "ddhhaaf", "ssscaa", "Bsshaa"]

static func mission(id: String) -> Dictionary:
	for item: Dictionary in MISSIONS:
		if item["id"] == id:
			return item
	return {}

static func mission_index(id: String) -> int:
	for i in MISSIONS.size():
		if MISSIONS[i]["id"] == id:
			return i
	return -1

## The heroes and enemies of the free battles.
static func duel_heroes() -> Array:
	return HEROES.keys().filter(func(id: String) -> bool: return not HEROES[id].has("extra"))

static func duel_foes() -> Array:
	return FOES.keys().filter(func(id: String) -> bool: return not FOES[id].has("extra"))

static func foe_data(id: String) -> EnemyData:
	var foe: Dictionary = FOES[id]
	var data := EnemyData.new()
	data.id = StringName(id)
	data.display_name = foe["name"]
	data.model = load(CHARACTER % foe["model"])
	if not foe["ranged"]:
		data.weapon = load("res://assets/environments/mace.glb")
	data.scale = foe["size"]
	data.health = foe["health"] * 1.8
	data.damage = foe["damage"] * 1.15
	data.walk_speed = 1.6
	data.run_speed = 3.6
	data.sight = 90.0
	data.attack_range = foe["range"]
	data.attack_cooldown = foe["cooldown"] * 0.85
	data.pack = 8
	data.ranged = foe["ranged"]
	data.boss = true
	data.charges = not foe["ranged"]
	return data

static func _file() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(path)
	return file

static func key(hero: String, foe: String) -> String:
	return "%s_%s" % [hero, foe]

static func is_won(hero: String, foe: String) -> bool:
	return bool(_file().get_value("wins", key(hero, foe), false))

static func mark_won(hero: String, foe: String) -> void:
	var file := _file()
	file.set_value("wins", key(hero, foe), true)
	file.save(path)

## 0 = not won yet, 1 to 3 = stars of the best victory.
static func stars(id: String) -> int:
	return int(_file().get_value("missions", id, 0))

static func set_stars(id: String, count: int) -> void:
	var file := _file()
	file.set_value("missions", id, maxi(count, stars(id)))
	file.save(path)

## The ledger id of a battle's reward: war_m1, or war_rama_ravana.
static func reward_id(mission: String, hero: String, foe: String) -> String:
	return "war_" + (mission if not mission.is_empty() else key(hero, foe))

## Remembers who won a battle: an account id, or "" for a guest.
static func record_winner(reward: String, uid: String) -> void:
	var file := _file()
	var winners: Array = file.get_value("winners", reward, [])
	if not winners.has(uid):
		winners.append(uid)
		file.set_value("winners", reward, winners)
		file.save(path)

## The rewards this account has earned on this device. What a guest won belongs
## to the first account of the device, as the guest's story does.
static func rewards_for(uid: String, takes_guest: bool) -> Array[String]:
	var won: Array[String] = []
	for item: Dictionary in MISSIONS:
		if stars(item["id"]) > 0:
			won.append(reward_id(item["id"], "", ""))
	for hero: String in duel_heroes():
		for foe: String in duel_foes():
			if is_won(hero, foe):
				won.append(reward_id("", hero, foe))
	var file := _file()
	var result: Array[String] = []
	for reward in won:
		# Wins from before this was remembered count as a guest's.
		var winners: Array = file.get_value("winners", reward, [""])
		if winners.has(uid) or (takes_guest and winners.has("")):
			result.append(reward)
	return result

## A mission opens when the one before it is won.
static func is_mission_open(id: String) -> bool:
	var index := mission_index(id)
	if index <= 0 or (OS.is_debug_build() and SettingsManager.test_unlock_all):
		return index >= 0
	return stars(MISSIONS[index - 1]["id"]) > 0
