class_name Crosshair
extends Control
## Aim point. The ring closes as the bow is drawn.

var _amount := 0.0
var _confirm := 0.0
var _critical := false

func set_draw(amount: float) -> void:
	_amount = amount
	queue_redraw()

func confirm(critical: bool) -> void:
	_confirm = 1.0
	_critical = critical

func _process(delta: float) -> void:
	if _confirm > 0.0:
		_confirm = maxf(_confirm - delta * 4.0, 0.0)
		queue_redraw()

func _draw() -> void:
	var color := Color("ffe7b0")
	draw_circle(Vector2.ZERO, 3.2, Color(0, 0, 0, 0.45))
	draw_circle(Vector2.ZERO, 2.2, color)
	if _amount > 0.0:
		var radius := lerpf(44.0, 15.0, _amount)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, color if _amount < 1.0 else Color("ffb52e"), 2.0, true)
	if _confirm > 0.0:
		var hit := Color("ff5a3c") if _critical else Color.WHITE
		hit.a = _confirm
		for i in 4:
			var ray := Vector2.from_angle(PI / 4 + i * PI / 2)
			draw_line(ray * 9.0, ray * 19.0, hit, 2.5, true)
