class_name CueStick3D
extends Node3D

## Authentic 58-inch (1.47m) 3D American Pool Cue Stick
## Features chalked blue tip, ivory ferrule, tapered maple shaft, joint ring,
## black Irish linen wrap, glossy ebony butt, and strike animation.

var _stick_pivot: Node3D
var _pullback: float = 0.0
var _strike_anim: float = 0.0
var _striking: bool = false
var _strike_start_pull: float = 0.0

func _ready() -> void:
	_stick_pivot = Node3D.new()
	add_child(_stick_pivot)
	# Subtle authentic cue elevation so the butt clears the rails
	_stick_pivot.rotation_degrees.x = 4.2
	_build_cue_meshes()

func _build_cue_meshes() -> void:
	# Luxury Pro Custom Cue (58-inch): domed chalked Kamui tip, black fiber pad, ivory ferrule,
	# birdseye Canadian maple wood-grain shaft, stainless/gold joint rings, inlaid forearm points,
	# woven Irish linen wrap, ebony butt with pearl diamond inlays, and sculpted rubber bumper!
	var mat_tip := _make_mat(Color(0.16, 0.46, 0.78), 0.88, 0.0)
	var mat_pad := _make_mat(Color(0.06, 0.06, 0.07), 0.7, 0.0)
	var mat_ferrule := _make_mat(Color(0.96, 0.95, 0.90), 0.14, 0.04, true)
	var mat_maple := StandardMaterial3D.new()
	mat_maple.albedo_texture = ProMeshGen.get_maple_wood_texture()
	mat_maple.roughness = 0.20
	mat_maple.clearcoat_enabled = true
	mat_maple.clearcoat = 0.72
	var mat_steel := _make_mat(Color(0.84, 0.86, 0.88), 0.16, 0.92)
	var mat_collar := _make_mat(Color(0.82, 0.66, 0.28), 0.22, 0.88)
	var mat_wrap := _make_mat(Color(0.10, 0.10, 0.12), 0.88, 0.0)
	mat_wrap.albedo_texture = ProMeshGen.get_fabric_texture(Color(0.11, 0.11, 0.13))
	var mat_ebony := _make_mat(Color(0.07, 0.04, 0.03), 0.12, 0.05, true)
	var mat_pearl := _make_mat(Color(0.95, 0.93, 0.86), 0.12, 0.22, true)
	var mat_bumper := _make_mat(Color(0.05, 0.05, 0.05), 0.9, 0.0)

	# Domed chalked leather tip (lathed curve!)
	var tip_mesh := ProMeshGen.make_lathe([
		Vector2(0.0005, 0.0045), Vector2(0.0042, 0.0034), Vector2(0.0063, 0.0010), Vector2(0.0065, -0.0035)
	], 20)
	var tip_mi := MeshInstance3D.new()
	tip_mi.mesh = tip_mesh
	tip_mi.rotation_degrees.x = -90.0
	tip_mi.position = Vector3(0.0, 0.0, 0.0045)
	tip_mi.material_override = mat_tip
	_stick_pivot.add_child(tip_mi)

	var z_cursor: float = 0.008
	z_cursor = _add_segment(z_cursor, 0.0022, 0.0065, 0.0065, mat_pad)
	z_cursor = _add_segment(z_cursor, 0.023, 0.0065, 0.0067, mat_ferrule)
	z_cursor = _add_segment(z_cursor, 0.695, 0.0067, 0.0106, mat_maple)
	# Steel & gold pro joint collar
	z_cursor = _add_segment(z_cursor, 0.006, 0.0106, 0.0107, mat_collar)
	z_cursor = _add_segment(z_cursor, 0.018, 0.0107, 0.0109, mat_steel)
	z_cursor = _add_segment(z_cursor, 0.006, 0.0109, 0.0110, mat_collar)
	# Ebony forearm with 4 inlaid pearl spear points
	var forearm_z := z_cursor
	z_cursor = _add_segment(z_cursor, 0.165, 0.0110, 0.0124, mat_ebony)
	for pi in range(4):
		var ang: float = float(pi) * PI * 0.5
		var inlay := MeshInstance3D.new()
		var ibox := BoxMesh.new()
		ibox.size = Vector3(0.0036, 0.0022, 0.095)
		inlay.mesh = ibox
		inlay.position = Vector3(cos(ang) * 0.0114, sin(ang) * 0.0114, forearm_z + 0.085)
		inlay.rotation.z = ang
		inlay.material_override = mat_pearl
		_stick_pivot.add_child(inlay)

	z_cursor = _add_segment(z_cursor, 0.007, 0.0124, 0.0125, mat_collar)
	z_cursor = _add_segment(z_cursor, 0.30, 0.0125, 0.0145, mat_wrap)
	z_cursor = _add_segment(z_cursor, 0.007, 0.0145, 0.0146, mat_collar)
	var butt_z := z_cursor
	z_cursor = _add_segment(z_cursor, 0.215, 0.0146, 0.0160, mat_ebony)
	# 4 Pearl diamond butt inlays
	for bi in range(4):
		var ang: float = float(bi) * PI * 0.5 + PI * 0.25
		var dia := MeshInstance3D.new()
		var dbox := BoxMesh.new()
		dbox.size = Vector3(0.005, 0.002, 0.016)
		dia.mesh = dbox
		dia.position = Vector3(cos(ang) * 0.0151, sin(ang) * 0.0151, butt_z + 0.11)
		dia.rotation.z = ang
		dia.material_override = mat_pearl
		_stick_pivot.add_child(dia)
	z_cursor = _add_segment(z_cursor, 0.016, 0.0160, 0.0161, mat_pearl)
	_add_segment(z_cursor, 0.018, 0.0156, 0.0142, mat_bumper)

func _add_segment(z_start: float, length: float, r_front: float, r_back: float, mat: StandardMaterial3D) -> float:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_front
	cyl.bottom_radius = r_back
	cyl.height = length
	cyl.radial_segments = 18
	m.mesh = cyl
	# CylinderMesh axis is Y; rotate +90° around X so top points toward -Z and bottom toward +Z
	m.rotation_degrees.x = -90.0
	m.position = Vector3(0.0, 0.0, z_start + length * 0.5)
	m.material_override = mat
	_stick_pivot.add_child(m)
	return z_start + length

func _make_mat(col: Color, rough: float, metal: float, glossy: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	if glossy:
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.7
		mat.clearcoat_roughness = 0.12
	return mat

func update_pose(cue_ball_pos: Vector2, aim_dir: Vector2, power_01: float, english_xy: Vector2) -> void:
	if _striking:
		return
	var dir := aim_dir.normalized()
	var right := Vector2(-dir.y, dir.x)
	var r: float = PoolConstants.BALL_RADIUS

	# Offset cue tip slightly to visually reflect chosen English (spin)!
	var tip_side_off: Vector2 = right * (english_xy.x * r * 0.55)
	var tip_vert_off: float = english_xy.y * r * 0.52

	position = Vector3(cue_ball_pos.x + tip_side_off.x, r + tip_vert_off, cue_ball_pos.y + tip_side_off.y)
	# Rotate node so local -Z faces aim_dir (x, 0, y)
	rotation.y = atan2(-dir.x, -dir.y)

	_pullback = r + 0.016 + power_01 * 0.34
	_stick_pivot.position = Vector3(0.0, 0.0, _pullback)

func trigger_strike_animation(power_01: float) -> void:
	_striking = true
	_strike_anim = 0.0
	_strike_start_pull = PoolConstants.BALL_RADIUS + 0.016 + power_01 * 0.34

func _process(delta: float) -> void:
	if not _striking:
		return
	_strike_anim += delta * 14.0
	if _strike_anim < 1.0:
		# Snap swiftly through the cue ball
		var z: float = lerpf(_strike_start_pull, -0.04, _strike_anim)
		_stick_pivot.position = Vector3(0.0, 0.0, z)
	elif _strike_anim < 2.4:
		pass  # Brief follow-through pause
	else:
		_striking = false
		visible = false
