class_name Battles
## The story missions that are fought in the middle of two armies, or against a
## whole rakshasa host. To give a mission a battle, add a line here.
##
## at: middle of the field (x, z). field: width and depth. army: vanaras and
## rakshasas standing at once. more: how many wait behind. lane: half width of
## the middle left open for a duel. Where Rama or Hanuman fought alone, there
## are no vanaras.

const LIST := {
	# Valmiki: fourteen thousand of Khara's host, and Rama alone against them.
	"ch3_m02": {"at": Vector2(-60, 34), "field": Vector2(36, 34), "army": [0, 70], "more": [0, 80], "harm": 3.0},
	# The rakshasas who come to spoil the yagna.
	"ch10_m04": {"at": Vector2(0, -36), "field": Vector2(32, 24), "army": [0, 30], "more": [0, 24], "harm": 3.0},
	"ch10_m05": {"at": Vector2(0, -40), "field": Vector2(36, 24), "army": [0, 36], "more": [0, 24], "lane": 8.0, "harm": 3.0},
	"ch2_m04": {"at": Vector2(48, -36), "field": Vector2(32, 28), "army": [0, 28], "more": [0, 20], "harm": 3.0},
	# Hanuman against the servants of Ravana in the broken grove.
	"ch5_m06": {"at": Vector2(-18, -86), "field": Vector2(30, 24), "army": [0, 34], "more": [0, 30], "harm": 3.0},
	# The great war before Lanka.
	"ch7_m02": {"at": Vector2(0, 4), "field": Vector2(70, 40), "army": [100, 120], "more": [160, 240], "harm": 5.0},
	"ch7_m03": {"at": Vector2(0, -6), "field": Vector2(72, 40), "army": [90, 90], "more": [130, 170], "lane": 10.0, "harm": 5.0},
	"ch7_m05": {"at": Vector2(-58, 26), "field": Vector2(34, 30), "army": [32, 44], "more": [45, 70], "lane": 6.0, "harm": 5.0},
	"ch7_m06": {"at": Vector2(0, -4), "field": Vector2(84, 42), "army": [110, 130], "more": [200, 300], "lane": 11.0, "harm": 5.0},
}

static func make(mission: String) -> BattleSwarm:
	if not LIST.has(mission):
		return null
	var plan: Dictionary = LIST[mission]
	var swarm := BattleSwarm.new()
	swarm.name = "Battle"
	swarm.centre = plan["at"]
	swarm.field = plan["field"]
	swarm.strength = plan["army"].duplicate()
	swarm.reserve = plan["more"].duplicate()
	swarm.lane = plan.get("lane", 0.0)
	swarm.harm = plan["harm"]
	swarm.hide_in_films = true
	return swarm
