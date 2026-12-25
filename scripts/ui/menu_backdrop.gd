class_name MenuBackdrop
extends Control
## The living picture behind the title screen: river, sun, leaves, birds and
## falling petals. Rama stands completely still in front of it. It is a painting moved by shaders, so it costs a
## phone far less than a 3D scene.

const PICTURE := Vector2(1632, 964)
## The bottom middle of Rama's image in the picture, and its height there.
const FEET := Vector2(1320, 920)
const HERO_HEIGHT := 780.0

## How dark the picture is behind a page. 0 is the clear title screen.
var dim := 0.0:
	set(value):
		dim = value
		(picture.material as ShaderMaterial).set_shader_parameter("dim", value)
		(hero.material as ShaderMaterial).set_shader_parameter("dim", value)

var _birds: Array[Dictionary] = []
var _tween: Tween

@onready var picture: TextureRect = $Picture
@onready var hero: TextureRect = $Hero
@onready var sky: Control = $Sky
@onready var petals: CPUParticles2D = $Petals
@onready var dust: CPUParticles2D = $Dust

func _ready() -> void:
	sky.draw.connect(_draw_birds)
	resized.connect(_arrange)
	for i in 8:
		_birds.append({"at": Vector2(randf(), randf()), "speed": randf_range(0.010, 0.018), "size": randf_range(9.0, 17.0), "beat": randf_range(5.0, 7.5), "phase": randf() * TAU})
	_arrange()

func _arrange() -> void:
	# The picture and Rama only change place when the window changes size.
	var fit := maxf(size.x / PICTURE.x, size.y / PICTURE.y) * 1.03
	picture.size = PICTURE * fit
	picture.position = -(picture.size - size) * Vector2(0.5, 0.86)
	var height := minf(HERO_HEIGHT * fit, size.y * 0.90)
	var width := height * 880.0 / 1560.0
	var feet := picture.position + FEET * fit
	hero.size = Vector2(width, height)
	hero.position = Vector2(feet.x - width * 0.5, minf(feet.y, size.y * 1.01) - height)
	petals.position = Vector2(size.x * 0.62, -30)
	petals.emission_rect_extents = Vector2(size.x * 0.5, 10)
	dust.position = Vector2(size.x * 0.55, size.y * 0.72)
	dust.emission_rect_extents = Vector2(size.x * 0.5, size.y * 0.3)

## Moves softly between the bright title screen and a dark page background.
func focus(page_open: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(self, "dim", 0.82 if page_open else 0.0, 0.55)

func _process(_delta: float) -> void:
	sky.queue_redraw()

func _draw_birds() -> void:
	var time := Time.get_ticks_msec() * 0.001
	var ink := Color(0.16, 0.10, 0.13, 0.85 * (1.0 - dim))
	var ratio := picture.size.x / PICTURE.x
	for bird in _birds:
		var along := fposmod(bird["at"].x + time * bird["speed"], 1.0)
		var at := Vector2(picture.position.x + lerpf(620.0, 1240.0, along) * ratio, size.y * (0.07 + bird["at"].y * 0.19 + sin(time * 0.5 + bird["phase"]) * 0.01))
		var fade := smoothstep(0.0, 0.08, along) * (1.0 - smoothstep(0.90, 1.0, along))
		# Birds beat their wings for a while, then glide.
		var lift: float = sin(time * bird["beat"] + bird["phase"]) * smoothstep(-0.3, 0.3, sin(time * 0.7 + bird["phase"])) * 0.6 + 0.25
		var wing: float = bird["size"] * ratio
		var color := Color(ink, ink.a * fade)
		for side: float in [-1.0, 1.0]:
			var elbow := at + Vector2(side * wing * 0.55, -wing * (0.18 + lift * 0.45))
			var tip := at + Vector2(side * wing * 1.25, -wing * (lift * 0.75 - 0.12))
			sky.draw_polyline(PackedVector2Array([at, at.lerp(elbow, 0.5) + Vector2(0, -wing * 0.05), elbow, elbow.lerp(tip, 0.5) + Vector2(0, -wing * 0.06), tip]), color, wing * 0.17, true)
		sky.draw_line(at + Vector2(-wing * 0.10, -wing * 0.03), at + Vector2(wing * 0.26, wing * 0.06), color, wing * 0.24, true)
