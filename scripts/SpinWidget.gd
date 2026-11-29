class_name SpinWidget
extends Control

## Modern AAA Interactive Cue-Ball English (Spin) Selector
## Features soft 3D spherical shading, miscue-safe ring, precision reticle,
## subtle outer glass ring, and responsive drag/right-click reset.

signal spin_changed(spin_xy: Vector2)

const MAX_SPIN_R: float = 0.72
var spin_xy: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _hovered: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(76, 76)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Винт (ЛКМ — точка удара, ПКМ — сброс в центр)"
	mouse_entered.connect(func(): _hovered = true; queue_redraw())
	mouse_exited.connect(func(): _hovered = false; queue_redraw())

func reset_spin() -> void:
	spin_xy = Vector2.ZERO
	queue_redraw()
	spin_changed.emit(spin_xy)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			reset_spin()
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if _dragging:
				_update_from_pos(mb.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_update_from_pos(mm.position)
		accept_event()

func _update_from_pos(local_pos: Vector2) -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.43
	if r < 1.0:
		return
	var offset: Vector2 = (local_pos - c) / r
	offset.y = -offset.y
	if offset.length() > MAX_SPIN_R:
		offset = offset.normalized() * MAX_SPIN_R
	if offset.length() < 0.08:
		offset = Vector2.ZERO
	spin_xy = offset
	queue_redraw()
	spin_changed.emit(spin_xy)

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.43

	# Outer recessed precision dial bezel
	draw_circle(c, r + 4.0, Color(0.03, 0.05, 0.07, 0.72))
	var bezel_col := Color(0.96, 0.78, 0.28, 0.75) if (_hovered or _dragging) else Color(1.0, 1.0, 1.0, 0.16)
	draw_arc(c, r + 4.0, 0.0, TAU, 48, bezel_col, 1.25, true)

	# Drop shadow beneath sphere
	draw_circle(c + Vector2(0.0, 2.0), r, Color(0.0, 0.0, 0.0, 0.45))

	# Layered 3D-shaded ivory cue ball
	draw_circle(c, r, Color(0.76, 0.74, 0.69))
	draw_circle(c + Vector2(-r * 0.06, -r * 0.07), r * 0.92, Color(0.91, 0.89, 0.84))
	draw_circle(c + Vector2(-r * 0.14, -r * 0.16), r * 0.74, Color(0.98, 0.97, 0.94))
	# Crisp specular sheen
	draw_circle(c + Vector2(-r * 0.32, -r * 0.34), r * 0.22, Color(1.0, 1.0, 1.0, 0.68))

	# Safe spin limit ring + delicate ticks
	draw_arc(c, r * MAX_SPIN_R, 0.0, TAU, 40, Color(0.28, 0.34, 0.40, 0.32), 1.1, true)
	draw_line(c + Vector2(-r * 0.68, 0.0), c + Vector2(r * 0.68, 0.0), Color(0.22, 0.28, 0.34, 0.22), 1.0)
	draw_line(c + Vector2(0.0, -r * 0.68), c + Vector2(0.0, r * 0.68), Color(0.22, 0.28, 0.34, 0.22), 1.0)

	# Outer rim
	draw_arc(c, r, 0.0, TAU, 44, Color(0.96, 0.95, 0.92, 0.55), 1.2, true)

	# Tip contact point (glowing crimson-gold target!)
	var dot_pos := c + Vector2(spin_xy.x * r, -spin_xy.y * r)
	if spin_xy.length() > 0.02:
		draw_line(c, dot_pos, Color(0.92, 0.24, 0.20, 0.45), 1.5, true)
	draw_circle(dot_pos, 6.8, Color(0.94, 0.20, 0.18, 0.28))
	draw_circle(dot_pos, 4.6, Color(0.92, 0.18, 0.16))
	draw_arc(dot_pos, 4.6, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.92), 1.3, true)
