class_name AimGuide3D
extends Node3D

## Precision 3D Billiard Aim Guide:
## Renders cue trajectory line, translucent ghost ball ring at contact point,
## predicted target ball trajectory line, and cue ball tangent deflection line.

var _cue_line: MeshInstance3D
var _target_line: MeshInstance3D
var _deflect_line: MeshInstance3D
var _ghost_ring: MeshInstance3D
var _ghost_dot: MeshInstance3D

var _cue_mat: StandardMaterial3D
var _target_mat: StandardMaterial3D
var _deflect_mat: StandardMaterial3D
var _ghost_mat: StandardMaterial3D

func _ready() -> void:
	_cue_mat = _make_unshaded(Color(1.0, 1.0, 1.0, 0.78))
	_target_mat = _make_unshaded(Color(0.32, 0.96, 0.56, 0.88))
	_deflect_mat = _make_unshaded(Color(0.55, 0.85, 1.0, 0.52))
	_ghost_mat = _make_unshaded(Color(1.0, 1.0, 1.0, 0.75))

	_cue_line = _create_beam(_cue_mat, 0.0024)
	_target_line = _create_beam(_target_mat, 0.0028)
	_deflect_line = _create_beam(_deflect_mat, 0.0019)

	_ghost_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = PoolConstants.BALL_RADIUS * 0.86
	torus.outer_radius = PoolConstants.BALL_RADIUS * 1.0
	torus.rings = 32
	torus.ring_segments = 8
	_ghost_ring.mesh = torus
	_ghost_ring.scale = Vector3(1.0, 0.25, 1.0)
	_ghost_ring.material_override = _ghost_mat
	add_child(_ghost_ring)

	_ghost_dot = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0045
	cyl.bottom_radius = 0.0045
	cyl.height = 0.001
	_ghost_dot.mesh = cyl
	_ghost_dot.material_override = _ghost_mat
	add_child(_ghost_dot)

func _make_unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = false
	return m

func _create_beam(mat: StandardMaterial3D, width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.0014, 1.0)
	mi.mesh = box
	mi.material_override = mat
	add_child(mi)
	return mi

func update_guide(cue_pos: Vector2, _aim_dir: Vector2, preview: Dictionary, is_legal_target: bool, hit_ball_pos: Vector2, jade_level: int = 0) -> void:
	var jade_sight: bool = jade_level > 0
	var jade_mult: float = 1.0 + float(mini(jade_level, 4)) * 0.55
	visible = true
	var y: float = PoolConstants.BALL_RADIUS * 0.55
	var ghost_pos: Vector2 = preview["ghost_pos"]
	var hit_type: String = preview["hit_type"]
	var hit_ball_id: int = preview["hit_ball_id"]

	# Color warning if aiming at illegal ball (opponent's ball or premature 8-ball)
	if hit_type == "ball" and not is_legal_target:
		_cue_mat.albedo_color = Color(1.0, 0.30, 0.26, 0.88)
		_ghost_mat.albedo_color = Color(1.0, 0.30, 0.26, 0.85)
		_target_mat.albedo_color = Color(1.0, 0.35, 0.30, 0.72)
	elif jade_sight:
		# Glowing Imperial Jade Sight!
		_cue_mat.albedo_color = Color(0.32, 1.0, 0.72, 0.94)
		_ghost_mat.albedo_color = Color(0.28, 1.0, 0.68, 0.95)
		_target_mat.albedo_color = Color(1.0, 0.92, 0.28, 0.96) if preview["predicted_pocket"] != -1 else Color(0.25, 0.98, 0.68, 0.92)
	elif hit_type == "ball" and preview["predicted_pocket"] != -1:
		# Highlight crisp golden-green when target ball lines up with a pocket!
		_cue_mat.albedo_color = Color(1.0, 0.96, 0.80, 0.86)
		_ghost_mat.albedo_color = Color(0.32, 0.98, 0.58, 0.90)
		_target_mat.albedo_color = Color(0.32, 0.98, 0.58, 0.92)
	else:
		_cue_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.74)
		_ghost_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.74)
		_target_mat.albedo_color = Color(1.0, 0.88, 0.35, 0.82)

	# 1. Main cue line from cue ball to ghost position
	_place_beam(_cue_line, cue_pos, ghost_pos, y)

	# 2. Ghost ball ring
	_ghost_ring.visible = (hit_type != "none")
	_ghost_dot.visible = (hit_type != "none")
	_ghost_ring.position = Vector3(ghost_pos.x, 0.003, ghost_pos.y)
	_ghost_dot.position = Vector3(ghost_pos.x, 0.003, ghost_pos.y)

	# 3. Target ball trajectory line (scales with Jade Sight level!)
	if hit_type == "ball" and hit_ball_id != -1:
		var t_dir: Vector2 = preview["target_dir"]
		var base_len: float = 0.58 if preview["predicted_pocket"] != -1 else 0.34
		var t_len: float = base_len * (1.45 * jade_mult if jade_sight else 1.0)
		_target_line.visible = true
		_place_beam(_target_line, hit_ball_pos, hit_ball_pos + t_dir * t_len, y)
	else:
		_target_line.visible = false

	# 4. Cue ball deflection / spin-adjusted exit or cushion reflection line
	var spin_end: Vector2 = preview.get("cue_spin_curve_end", Vector2.ZERO)
	if hit_type == "ball" and spin_end != Vector2.ZERO:
		_deflect_line.visible = true
		var s_end: Vector2 = ghost_pos + (spin_end - ghost_pos) * (jade_mult if jade_sight else 1.0)
		_place_beam(_deflect_line, ghost_pos, s_end, y)
	else:
		var d_dir: Vector2 = preview["cue_deflect_dir"]
		if d_dir.length_squared() > 0.01:
			_deflect_line.visible = true
			var d_base: float = 0.24 if hit_type == "ball" else 0.34
			var d_len: float = d_base * (1.35 * jade_mult if jade_sight else 1.0)
			_place_beam(_deflect_line, ghost_pos, ghost_pos + d_dir * d_len, y)
		else:
			_deflect_line.visible = false

func _place_beam(beam: MeshInstance3D, a: Vector2, b: Vector2, y: float) -> void:
	var diff: Vector2 = b - a
	var length: float = diff.length()
	if length < 0.002:
		beam.visible = false
		return
	beam.visible = true
	var mid: Vector2 = (a + b) * 0.5
	beam.position = Vector3(mid.x, y, mid.y)
	beam.rotation.y = atan2(-diff.x, -diff.y)
	beam.scale = Vector3(1.0, 1.0, length)
