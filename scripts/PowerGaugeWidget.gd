class_name PowerGaugeWidget
extends Control

## Crisp Pro Vertical Shot Power Meter with 20 glowing gradient segments,
## tick marks (25/50/75/100%), and glowing active indicator bar.

var power_01: float = 0.0:
	set(v):
		power_01 = clampf(v, 0.0, 1.0)
		queue_redraw()

var power_mult: float = 1.0:
	set(v):
		power_mult = maxf(0.5, v)
		queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(46, 250)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 20.0:
		return

	var bar_x: float = 10.0
	var bar_w: float = w - 20.0
	var pad_y: float = 6.0
	var bar_h: float = h - pad_y * 2.0

	# Dark recessed meter track
	draw_rect(Rect2(bar_x - 3.0, pad_y - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0.03, 0.05, 0.07, 0.94), true)
	draw_rect(Rect2(bar_x - 3.0, pad_y - 3.0, bar_w + 6.0, bar_h + 6.0), Color(1.0, 1.0, 1.0, 0.20), false, 1.5)

	# 20 crisp horizontal power segments from bottom (0%) to top (100%)
	var seg_count: int = 20
	var gap: float = 2.5
	var seg_h: float = (bar_h - gap * float(seg_count - 1)) / float(seg_count)
	var lit_exact: float = power_01 * float(seg_count)

	for i in range(seg_count):
		var frac: float = float(i + 1) / float(seg_count)
		var sy: float = pad_y + bar_h - float(i + 1) * seg_h - float(i) * gap
		var seg_rect := Rect2(bar_x, sy, bar_w, seg_h)

		# Gradient: emerald green -> gold -> fiery orange -> crimson (supercharged purple-gold when mult > 1.5!)
		var seg_col := _color_for_frac(frac)
		var fill_amt: float = clampf(lit_exact - float(i), 0.0, 1.0)
		if fill_amt > 0.01:
			# Lit segment with subtle bright inner highlight
			var col_lit := seg_col
			col_lit.a = lerpf(0.35, 1.0, fill_amt)
			draw_rect(seg_rect, col_lit, true)
			if fill_amt > 0.5:
				draw_rect(Rect2(bar_x + 2.0, sy + 1.0, bar_w - 4.0, maxf(1.5, seg_h * 0.35)), col_lit.lightened(0.32), true)
		else:
			# Dim unlit background segment showing scale clearly
			var dim := seg_col
			dim.a = 0.14
			draw_rect(seg_rect, dim, true)

	# Side tick marks at 25%, 50%, 75%, 100%
	for pct in [0.25, 0.50, 0.75, 1.0]:
		var ty: float = pad_y + bar_h * (1.0 - pct)
		var tick_col := Color(1.0, 0.92, 0.55, 0.72) if pct >= 0.75 else Color(0.85, 0.90, 0.94, 0.45)
		draw_line(Vector2(2.0, ty), Vector2(bar_x - 3.5, ty), tick_col, 1.5)
		draw_line(Vector2(bar_x + bar_w + 3.5, ty), Vector2(w - 2.0, ty), tick_col, 1.5)

	# Crisp glowing needle across current exact power level!
	if power_01 > 0.005:
		var ny: float = pad_y + bar_h * (1.0 - power_01)
		draw_line(Vector2(bar_x - 6.0, ny), Vector2(bar_x + bar_w + 6.0, ny), Color(1.0, 1.0, 1.0, 0.96), 2.5)

func _color_for_frac(frac: float) -> Color:
	if frac < 0.42:
		return Color(0.18, 0.88, 0.46).lerp(Color(0.96, 0.84, 0.18), frac / 0.42)
	elif frac < 0.76:
		return Color(0.96, 0.84, 0.18).lerp(Color(1.0, 0.44, 0.10), (frac - 0.42) / 0.34)
	else:
		var top_col := Color(1.0, 0.14, 0.32) if power_mult > 1.4 else Color(0.98, 0.18, 0.16)
		return Color(1.0, 0.44, 0.10).lerp(top_col, (frac - 0.76) / 0.24)
