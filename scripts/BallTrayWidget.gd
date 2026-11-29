class_name BallTrayWidget
extends Control

## Modern Broadcast-Grade Miniature Pool Ball Rack
## Renders 7 compact glossy Aramith balls (with real colors, stripes, subtle specular & empty slots).

var ball_ids: Array[int] = []
var align_right: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(182, 24)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_balls(ids: Array[int]) -> void:
	ball_ids = ids.duplicate()
	queue_redraw()

func _draw() -> void:
	var r: float = 9.5
	var spacing: float = 23.0
	var cy: float = size.y * 0.5
	var font := ThemeDB.fallback_font

	# Subtle recessed empty-slot dots when table is open so layout never jumps!
	if ball_ids.is_empty():
		var slots: int = 7
		var tot_w: float = float(slots - 1) * spacing + r * 2.0
		var sx: float = (size.x - tot_w + r) if align_right else r + 2.0
		for i in range(slots):
			var c := Vector2(sx + float(i) * spacing, cy)
			draw_circle(c, r * 0.55, Color(1.0, 1.0, 1.0, 0.07))
			draw_arc(c, r * 0.55, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.12), 1.0, true)
		return

	var total_w: float = float(ball_ids.size() - 1) * spacing + r * 2.0
	var start_x: float = (size.x - total_w + r) if align_right else r + 2.0

	for i in range(ball_ids.size()):
		var bid: int = ball_ids[i]
		var cx: float = start_x + float(i) * spacing
		var c := Vector2(cx, cy)
		var col: Color = PoolConstants.get_ball_color(bid)
		var is_stripe: bool = PoolConstants.is_stripe(bid)

		# Soft drop shadow
		draw_circle(c + Vector2(0.0, 1.4), r, Color(0.0, 0.0, 0.0, 0.50))

		if is_stripe:
			draw_circle(c, r, Color(0.95, 0.94, 0.89))
			var band_h: float = r * 1.12
			var band_w: float = sqrt(maxf(0.0, r * r - (band_h * 0.5) * (band_h * 0.5))) * 2.0
			draw_rect(Rect2(cx - band_w * 0.5, cy - band_h * 0.5, band_w, band_h), col, true)
			draw_arc(c, r - 0.5, 0.0, TAU, 24, Color(0.92, 0.90, 0.85, 0.90), 1.2, true)
		else:
			draw_circle(c, r, col.darkened(0.18))
			draw_circle(c + Vector2(-0.8, -0.8), r * 0.88, col)

		# Glossy specular highlight
		draw_circle(c + Vector2(-r * 0.30, -r * 0.34), r * 0.24, Color(1.0, 1.0, 1.0, 0.38))

		# White number medallion (golden halo if 8-ball!)
		if bid == 8:
			draw_arc(c, r + 1.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.28, 0.85), 1.4, true)
		draw_circle(c, r * 0.50, Color(0.98, 0.97, 0.93))

		var txt := str(bid)
		var fsize: int = 9 if bid < 10 else 8
		var tsize: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		draw_string(font, c + Vector2(-tsize.x * 0.5, tsize.y * 0.30), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.05, 0.05, 0.06))
