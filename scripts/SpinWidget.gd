class_name SpinWidget
extends Control

## Interactive Cue-Ball English (Spin) Selector
## Drag the red tip point to apply Follow (top), Draw (bottom), or Left/Right English.
## Right-click to reset to dead center.

signal spin_changed(spin_xy: Vector2)

const MAX_SPIN_R: float = 0.72
var spin_xy: Vector2 = Vector2.ZERO  # x in [-0.72, 0.72], y in [-0.72, 0.72] (+y = topspin/follow)
var _dragging: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(78, 78)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Винт (накат / оттяжка / боковой). ПКМ — сброс в центр"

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
	var r: float = minf(size.x, size.y) * 0.44
	if r < 1.0:
		return
	var offset: Vector2 = (local_pos - c) / r
	# Screen Y is down, spin Y is up (+y = topspin)
	offset.y = -offset.y
	if offset.length() > MAX_SPIN_R:
		offset = offset.normalized() * MAX_SPIN_R
	# Snap softly to center when very close
	if offset.length() < 0.08:
		offset = Vector2.ZERO
	spin_xy = offset
	queue_redraw()
	spin_changed.emit(spin_xy)

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.44

	# Subtle shadow ring
	draw_circle(c + Vector2(0, 2), r + 2.0, Color(0.0, 0.0, 0.0, 0.45))
	# Ivory cue ball body
	draw_circle(c, r, Color(0.96, 0.95, 0.90))
	# Specular highlight
	draw_circle(c + Vector2(-r * 0.30, -r * 0.32), r * 0.24, Color(1.0, 1.0, 1.0, 0.55))
	# Safe miscue limit ring
	draw_arc(c, r * MAX_SPIN_R, 0.0, TAU, 36, Color(0.55, 0.52, 0.48, 0.40), 1.2, true)
	# Crosshair guides
	draw_line(c + Vector2(-r * 0.8, 0), c + Vector2(r * 0.8, 0), Color(0.45, 0.43, 0.40, 0.28), 1.0)
	draw_line(c + Vector2(0, -r * 0.8), c + Vector2(0, r * 0.8), Color(0.45, 0.43, 0.40, 0.28), 1.0)
	# Outer rim
	draw_arc(c, r, 0.0, TAU, 40, Color(0.75, 0.72, 0.65, 0.8), 1.6, true)

	# Red tip contact dot
	var dot_pos := c + Vector2(spin_xy.x * r, -spin_xy.y * r)
	draw_circle(dot_pos, 5.5, Color(0.86, 0.14, 0.14))
	draw_arc(dot_pos, 5.5, 0.0, TAU, 18, Color(1.0, 1.0, 1.0, 0.9), 1.3, true)
