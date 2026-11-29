class_name BallTrayWidget
extends Control

## Displays crisp miniature 2D American pool balls (with real colors, stripes, and numbers)
## representing the remaining balls for a player's group.

var ball_ids: Array[int] = []
var align_right: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(210, 30)

func set_balls(ids: Array[int]) -> void:
	ball_ids = ids.duplicate()
	queue_redraw()

func _draw() -> void:
	if ball_ids.is_empty():
		return
	var r: float = 11.5
	var spacing: float = 26.0
	var total_w: float = float(ball_ids.size() - 1) * spacing + r * 2.0
	var start_x: float = (size.x - total_w + r) if align_right else r + 2.0
	var cy: float = size.y * 0.5
	var font := ThemeDB.fallback_font

	for i in range(ball_ids.size()):
		var bid: int = ball_ids[i]
		var cx: float = start_x + float(i) * spacing
		var c := Vector2(cx, cy)
		var col: Color = PoolConstants.get_ball_color(bid)
		var is_stripe: bool = PoolConstants.is_stripe(bid)

		# Drop shadow
		draw_circle(c + Vector2(0, 1.5), r, Color(0, 0, 0, 0.45))

		if is_stripe:
			# Ivory base + colored horizontal band clipped nicely inside circle
			draw_circle(c, r, Color(0.96, 0.95, 0.90))
			var band_h: float = r * 1.15
			var band_w: float = sqrt(maxf(0.0, r * r - (band_h * 0.5) * (band_h * 0.5))) * 2.0
			draw_rect(Rect2(cx - band_w * 0.5, cy - band_h * 0.5, band_w, band_h), col, true)
			# Soft edge arcs to keep crisp circle look
			draw_arc(c, r - 0.5, 0.0, TAU, 24, Color(0.88, 0.86, 0.80, 0.9), 1.3, true)
		else:
			draw_circle(c, r, col)

		# Specular shine
		draw_circle(c + Vector2(-r * 0.30, -r * 0.32), r * 0.25, Color(1, 1, 1, 0.30))

		# White number medallion
		draw_circle(c, r * 0.52, Color(0.97, 0.96, 0.92))

		# Number text
		var txt := str(bid)
		var fsize: int = 10 if bid < 10 else 9
		var tsize: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		draw_string(font, c + Vector2(-tsize.x * 0.5, tsize.y * 0.32), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.06, 0.06, 0.07))
