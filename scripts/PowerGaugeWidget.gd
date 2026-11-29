class_name PowerGaugeWidget
extends Control

## Modern AAA Broadcast Vertical Shot Power Gauge
## Features 22 sleek rounded-look glowing segments, smooth color ramp,
## subtle percentage rail ticks (25/50/75/100%), and a glowing precision needle.

var power_01: float = 0.0:
	set(v):
		power_01 = clampf(v, 0.0, 1.0)
		queue_redraw()

var power_mult: float = 1.0:
	set(v):
		power_mult = maxf(0.5, v)
		queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(42, 236)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 20.0:
		return

	var bar_x: float = 11.0
	var bar_w: float = w - 22.0
	var pad_y: float = 6.0
	var bar_h: float = h - pad_y * 2.0

	# Deep frosted recess track
	draw_rect(Rect2(bar_x - 3.0, pad_y - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0.02, 0.04, 0.06, 0.88), true)
	draw_rect(Rect2(bar_x - 3.0, pad_y - 3.0, bar_w + 6.0, bar_h + 6.0), Color(1.0, 1.0, 1.0, 0.14), false, 1.0)

	var seg_count: int = 22
	var gap: float = 2.2
	var seg_h: float = (bar_h - gap * float(seg_count - 1)) / float(seg_count)
	var lit_exact: float = power_01 * float(seg_count)

	for i in range(seg_count):
		var frac: float = float(i + 1) / float(seg_count)
		var sy: float = pad_y + bar_h - float(i + 1) * seg_h - float(i) * gap
		var seg_rect := Rect2(bar_x, sy, bar_w, seg_h)
		var seg_col := _color_for_frac(frac)
		var fill_amt: float = clampf(lit_exact - float(i), 0.0, 1.0)

		if fill_amt > 0.01:
			var col_lit := seg_col
			col_lit.a = lerpf(0.32, 1.0, fill_amt)
			draw_rect(seg_rect, col_lit, true)
			if fill_amt > 0.45:
				draw_rect(Rect2(bar_x + 1.5, sy + 0.8, bar_w - 3.0, maxf(1.2, seg_h * 0.34)), col_lit.lightened(0.35), true)
		else:
			var dim := seg_col
			dim.a = 0.10
			draw_rect(seg_rect, dim, true)

	# Precision rail ticks at 25%, 50%, 75%, 100%
	for pct in [0.25, 0.50, 0.75, 1.0]:
		var ty: float = pad_y + bar_h * (1.0 - pct)
		var tick_col := Color(1.0, 0.86, 0.36, 0.65) if pct >= 0.75 else Color(0.85, 0.90, 0.96, 0.32)
		draw_line(Vector2(2.0, ty), Vector2(bar_x - 4.0, ty), tick_col, 1.3)
		draw_line(Vector2(bar_x + bar_w + 4.0, ty), Vector2(w - 2.0, ty), tick_col, 1.3)

	# Glowing precision cursor bar at current power
	if power_01 > 0.005:
		var ny: float = pad_y + bar_h * (1.0 - power_01)
		draw_line(Vector2(bar_x - 6.0, ny), Vector2(bar_x + bar_w + 6.0, ny), Color(1.0, 1.0, 1.0, 0.95), 2.2)

func _color_for_frac(frac: float) -> Color:
	if frac < 0.40:
		return Color(0.16, 0.86, 0.54).lerp(Color(0.98, 0.82, 0.22), frac / 0.40)
	elif frac < 0.74:
		return Color(0.98, 0.82, 0.22).lerp(Color(1.0, 0.44, 0.12), (frac - 0.40) / 0.34)
	else:
		var top_col := Color(1.0, 0.16, 0.42) if power_mult > 1.4 else Color(0.98, 0.20, 0.18)
		return Color(1.0, 0.44, 0.12).lerp(top_col, (frac - 0.74) / 0.26)
