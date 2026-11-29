class_name PoolRoom3D
extends Node3D

## Cozy 3D American Billiards Hall / Pool Lounge Interior
## Surrounds the 9-foot table with oak plank floor, wainscoted walls,
## 3-shade emerald billiard chandelier, wall cue rack, chalk scoreboard,
## framed club art, warm wall sconces, and corner pub tables with bar stools.

const ROOM_HALF_X: float = 4.2
const ROOM_HALF_Z: float = 3.4
const FLOOR_Y: float = -0.78
const CEIL_Y: float = 2.45

var _wood_dark: StandardMaterial3D
var _wood_mid: StandardMaterial3D
var _brass_mat: StandardMaterial3D
var _wall_upper: StandardMaterial3D
var _ceil_mat: StandardMaterial3D

func _ready() -> void:
	_init_materials()
	_build_floor_and_ceiling()
	_build_walls()
	_build_chandelier()
	_build_cue_rack()
	_build_scoreboard_and_art()
	_build_wall_sconces()
	_build_corner_furniture()

func _init_materials() -> void:
	_wood_dark = StandardMaterial3D.new()
	_wood_dark.albedo_texture = BallTextureGen.create_wood_texture()
	_wood_dark.albedo_color = Color(0.65, 0.55, 0.48)
	_wood_dark.uv1_scale = Vector3(4.0, 2.0, 1.0)
	_wood_dark.roughness = 0.42

	_wood_mid = StandardMaterial3D.new()
	_wood_mid.albedo_texture = BallTextureGen.create_wood_texture()
	_wood_mid.albedo_color = Color(1.05, 0.92, 0.78)
	_wood_mid.uv1_scale = Vector3(2.0, 1.0, 1.0)
	_wood_mid.roughness = 0.35

	_brass_mat = StandardMaterial3D.new()
	_brass_mat.albedo_color = Color(0.78, 0.62, 0.28)
	_brass_mat.metallic = 0.85
	_brass_mat.roughness = 0.28

	_wall_upper = StandardMaterial3D.new()
	_wall_upper.albedo_color = Color(0.11, 0.16, 0.14)  # Deep classic pool-club green-charcoal
	_wall_upper.roughness = 0.92

	_ceil_mat = StandardMaterial3D.new()
	_ceil_mat.albedo_color = Color(0.08, 0.075, 0.07)
	_ceil_mat.roughness = 0.95

func _create_plank_floor_texture() -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base_a := Color(0.19, 0.12, 0.075)
	var base_b := Color(0.13, 0.08, 0.048)
	var seam := Color(0.055, 0.035, 0.022)
	var plank_h: int = 32
	for y in range(h):
		var row: int = y / plank_h
		var in_row: int = y % plank_h
		var row_tint: float = fmod(float(row) * 0.37, 1.0) * 0.22
		for x in range(w):
			var seam_x: int = (x + row * 97) % 128
			if in_row == 0 or seam_x == 0:
				img.set_pixel(x, y, seam)
			else:
				var grain: float = sin(float(y) * 0.6 + sin(float(x) * 0.07) * 1.8) * 0.5 + 0.5
				var col := base_a.lerp(base_b, clampf(grain * 0.65 + row_tint, 0.0, 1.0))
				img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _build_floor_and_ceiling() -> void:
	var floor_mi := MeshInstance3D.new()
	var fmesh := PlaneMesh.new()
	fmesh.size = Vector2(ROOM_HALF_X * 2.0, ROOM_HALF_Z * 2.0)
	floor_mi.mesh = fmesh
	floor_mi.position = Vector3(0.0, FLOOR_Y, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = _create_plank_floor_texture()
	fmat.uv1_scale = Vector3(7.0, 5.5, 1.0)
	fmat.roughness = 0.48
	fmat.metallic = 0.04
	floor_mi.material_override = fmat
	add_child(floor_mi)

	# Dark rug under the pool table
	var rug := MeshInstance3D.new()
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(3.75, 0.008, 2.45)
	rug.mesh = rmesh
	rug.position = Vector3(0.0, FLOOR_Y + 0.004, 0.0)
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color(0.18, 0.065, 0.07)
	rug_mat.roughness = 0.96
	rug.material_override = rug_mat
	add_child(rug)

	# Gold rug trim border
	var rug_trim := MeshInstance3D.new()
	var rtmesh := BoxMesh.new()
	rtmesh.size = Vector3(3.82, 0.005, 2.52)
	rug_trim.mesh = rtmesh
	rug_trim.position = Vector3(0.0, FLOOR_Y + 0.0025, 0.0)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.45, 0.34, 0.14)
	trim_mat.roughness = 0.9
	rug_trim.material_override = trim_mat
	add_child(rug_trim)

	# Ceiling
	var ceil_mi := MeshInstance3D.new()
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(ROOM_HALF_X * 2.0 + 0.2, 0.1, ROOM_HALF_Z * 2.0 + 0.2)
	ceil_mi.mesh = cmesh
	ceil_mi.position = Vector3(0.0, CEIL_Y + 0.05, 0.0)
	ceil_mi.material_override = _ceil_mat
	add_child(ceil_mi)

	# Overhead dark wooden ceiling beams
	for bx in [-2.6, 0.0, 2.6]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18, 0.16, ROOM_HALF_Z * 2.0)
		beam.mesh = bm
		beam.position = Vector3(bx, CEIL_Y - 0.08, 0.0)
		beam.material_override = _wood_dark
		add_child(beam)

func _build_walls() -> void:
	var wall_h: float = CEIL_Y - FLOOR_Y
	var mid_y: float = FLOOR_Y + wall_h * 0.5
	var wainscot_h: float = 1.05
	var wainscot_y: float = FLOOR_Y + wainscot_h * 0.5
	var chair_rail_y: float = FLOOR_Y + wainscot_h

	# 4 walls: Back (-Z), Front (+Z), Left (-X), Right (+X)
	var wall_defs := [
		{"pos": Vector3(0, mid_y, -ROOM_HALF_Z), "size": Vector3(ROOM_HALF_X * 2.0, wall_h, 0.16), "w_pos": Vector3(0, wainscot_y, -ROOM_HALF_Z + 0.09), "w_size": Vector3(ROOM_HALF_X * 2.0, wainscot_h, 0.04), "r_pos": Vector3(0, chair_rail_y, -ROOM_HALF_Z + 0.105), "r_size": Vector3(ROOM_HALF_X * 2.0, 0.055, 0.06)},
		{"pos": Vector3(0, mid_y, ROOM_HALF_Z), "size": Vector3(ROOM_HALF_X * 2.0, wall_h, 0.16), "w_pos": Vector3(0, wainscot_y, ROOM_HALF_Z - 0.09), "w_size": Vector3(ROOM_HALF_X * 2.0, wainscot_h, 0.04), "r_pos": Vector3(0, chair_rail_y, ROOM_HALF_Z - 0.105), "r_size": Vector3(ROOM_HALF_X * 2.0, 0.055, 0.06)},
		{"pos": Vector3(-ROOM_HALF_X, mid_y, 0), "size": Vector3(0.16, wall_h, ROOM_HALF_Z * 2.0), "w_pos": Vector3(-ROOM_HALF_X + 0.09, wainscot_y, 0), "w_size": Vector3(0.04, wainscot_h, ROOM_HALF_Z * 2.0), "r_pos": Vector3(-ROOM_HALF_X + 0.105, chair_rail_y, 0), "r_size": Vector3(0.06, 0.055, ROOM_HALF_Z * 2.0)},
		{"pos": Vector3(ROOM_HALF_X, mid_y, 0), "size": Vector3(0.16, wall_h, ROOM_HALF_Z * 2.0), "w_pos": Vector3(ROOM_HALF_X - 0.09, wainscot_y, 0), "w_size": Vector3(0.04, wainscot_h, ROOM_HALF_Z * 2.0), "r_pos": Vector3(ROOM_HALF_X - 0.105, chair_rail_y, 0), "r_size": Vector3(0.06, 0.055, ROOM_HALF_Z * 2.0)},
	]

	for wd in wall_defs:
		_add_box(wd["pos"], wd["size"], _wall_upper)
		_add_box(wd["w_pos"], wd["w_size"], _wood_dark)
		_add_box(wd["r_pos"], wd["r_size"], _wood_mid)

func _build_chandelier() -> void:
	# Iconic 3-shade emerald/brass billiard table hanging lamp above the table
	var bar_y: float = 1.62
	# Horizontal brass bar
	var bar := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.016
	bcyl.bottom_radius = 0.016
	bcyl.height = 1.72
	bar.mesh = bcyl
	bar.rotation_degrees.z = 90.0
	bar.position = Vector3(0.0, bar_y, 0.0)
	bar.material_override = _brass_mat
	add_child(bar)

	# 2 vertical suspension rods up to ceiling
	for sx in [-0.55, 0.55]:
		var rod := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.010
		rcyl.bottom_radius = 0.010
		rcyl.height = CEIL_Y - bar_y
		rod.mesh = rcyl
		rod.position = Vector3(sx, (CEIL_Y + bar_y) * 0.5, 0.0)
		rod.material_override = _brass_mat
		add_child(rod)

	var shade_mat := StandardMaterial3D.new()
	shade_mat.albedo_color = Color(0.06, 0.34, 0.18)
	shade_mat.roughness = 0.18
	shade_mat.metallic = 0.12
	shade_mat.emission_enabled = true
	shade_mat.emission = Color(0.08, 0.32, 0.14)
	shade_mat.emission_energy_multiplier = 0.35

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.95, 0.80)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.92, 0.72)
	bulb_mat.emission_energy_multiplier = 3.2
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for lx in [-0.74, 0.0, 0.74]:
		# Brass bell cap
		var cap := MeshInstance3D.new()
		var ccyl := CylinderMesh.new()
		ccyl.top_radius = 0.03
		ccyl.bottom_radius = 0.06
		ccyl.height = 0.08
		cap.mesh = ccyl
		cap.position = Vector3(lx, bar_y - 0.04, 0.0)
		cap.material_override = _brass_mat
		add_child(cap)

		# Classic conical emerald lamp shade
		var shade := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.06
		scyl.bottom_radius = 0.21
		scyl.height = 0.18
		scyl.radial_segments = 24
		shade.mesh = scyl
		shade.position = Vector3(lx, bar_y - 0.15, 0.0)
		shade.material_override = shade_mat
		add_child(shade)

		# Gold trim ring on bottom of shade
		var rim := MeshInstance3D.new()
		var rtor := TorusMesh.new()
		rtor.inner_radius = 0.205
		rtor.outer_radius = 0.218
		rim.mesh = rtor
		rim.position = Vector3(lx, bar_y - 0.24, 0.0)
		rim.material_override = _brass_mat
		add_child(rim)

		# Glowing warm bulb inside shade
		var bulb := MeshInstance3D.new()
		var bsph := SphereMesh.new()
		bsph.radius = 0.042
		bsph.height = 0.084
		bulb.mesh = bsph
		bulb.position = Vector3(lx, bar_y - 0.19, 0.0)
		bulb.material_override = bulb_mat
		add_child(bulb)

func _build_cue_rack() -> void:
	# Wall-mounted wooden cue rack on back wall (-Z) holding 6 house cues
	var z_wall: float = -ROOM_HALF_Z + 0.14
	var x_center: float = -1.65
	_add_box(Vector3(x_center, 0.12, z_wall), Vector3(0.95, 0.06, 0.09), _wood_mid)
	_add_box(Vector3(x_center, 1.12, z_wall), Vector3(0.95, 0.06, 0.09), _wood_mid)
	_add_box(Vector3(x_center, 0.62, z_wall - 0.03), Vector3(0.92, 1.06, 0.02), _wood_dark)

	var maple_mat := StandardMaterial3D.new()
	maple_mat.albedo_color = Color(0.84, 0.72, 0.50)
	maple_mat.roughness = 0.28

	var butt_mat := StandardMaterial3D.new()
	butt_mat.albedo_color = Color(0.11, 0.07, 0.05)
	butt_mat.roughness = 0.22

	for i in range(6):
		var cx: float = x_center - 0.35 + float(i) * 0.14
		# Lower butt
		var b := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.012
		bc.bottom_radius = 0.016
		bc.height = 0.65
		b.mesh = bc
		b.position = Vector3(cx, 0.45, z_wall + 0.02)
		b.material_override = butt_mat
		add_child(b)
		# Upper maple shaft
		var s := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.0065
		sc.bottom_radius = 0.012
		sc.height = 0.78
		s.mesh = sc
		s.position = Vector3(cx, 1.16, z_wall + 0.02)
		s.material_override = maple_mat
		add_child(s)

func _build_scoreboard_and_art() -> void:
	# Classic dark-green club chalkboard sign on back wall (-Z)
	var z_wall: float = -ROOM_HALF_Z + 0.13
	_add_box(Vector3(0.65, 0.92, z_wall), Vector3(1.55, 0.88, 0.05), _wood_mid)
	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.05, 0.09, 0.07)
	board_mat.roughness = 0.9
	_add_box(Vector3(0.65, 0.92, z_wall + 0.02), Vector3(1.42, 0.76, 0.02), board_mat)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "8-BALL BILLIARDS CLUB\nWPA 9-FOOT CHAMPIONSHIP"
	sign_lbl.font_size = 42
	sign_lbl.pixel_size = 0.0022
	sign_lbl.modulate = Color(0.96, 0.86, 0.50)
	sign_lbl.position = Vector3(0.65, 0.96, z_wall + 0.045)
	add_child(sign_lbl)

	# Framed vintage art panels on left & right walls
	for sx in [-1.0, 1.0]:
		var wx: float = sx * (ROOM_HALF_X - 0.13)
		var rot_y: float = 90.0 if sx < 0.0 else -90.0
		var frame := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.05, 0.78, 1.12)
		frame.mesh = fb
		frame.position = Vector3(wx, 0.95, 0.0)
		frame.material_override = _wood_mid
		add_child(frame)

		var canvas := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.02, 0.66, 0.98)
		canvas.mesh = cb
		canvas.position = Vector3(wx - sx * 0.025, 0.95, 0.0)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.16, 0.11, 0.08)
		cmat.roughness = 0.85
		canvas.material_override = cmat
		add_child(canvas)

		var art_lbl := Label3D.new()
		art_lbl.text = "AMERICAN\n8-BALL" if sx < 0.0 else "PRO\nTABLE"
		art_lbl.font_size = 56
		art_lbl.pixel_size = 0.0022
		art_lbl.modulate = Color(0.92, 0.76, 0.36)
		art_lbl.position = Vector3(wx - sx * 0.045, 0.95, 0.0)
		art_lbl.rotation_degrees.y = rot_y
		add_child(art_lbl)

func _build_wall_sconces() -> void:
	# 4 warm ambient wall sconces along the long walls
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(1.0, 0.86, 0.58)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.78, 0.42)
	glass_mat.emission_energy_multiplier = 2.2

	var positions: Array[Vector3] = [
		Vector3(-2.6, 1.18, -ROOM_HALF_Z + 0.18),
		Vector3(2.6, 1.18, -ROOM_HALF_Z + 0.18),
		Vector3(-2.6, 1.18, ROOM_HALF_Z - 0.18),
		Vector3(2.6, 1.18, ROOM_HALF_Z - 0.18),
	]
	for p in positions:
		var backplate := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.055
		cyl.bottom_radius = 0.055
		cyl.height = 0.03
		backplate.mesh = cyl
		backplate.rotation_degrees.x = 90.0
		backplate.position = p
		backplate.material_override = _brass_mat
		add_child(backplate)

		var globe := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.075
		sph.height = 0.14
		globe.mesh = sph
		globe.position = p + Vector3(0.0, 0.05, 0.07 * (-1.0 if p.z > 0.0 else 1.0))
		globe.material_override = glass_mat
		add_child(globe)

		var light := OmniLight3D.new()
		light.position = globe.position + Vector3(0.0, 0.0, 0.12 * (-1.0 if p.z > 0.0 else 1.0))
		light.light_color = Color(1.0, 0.78, 0.48)
		light.light_energy = 0.85
		light.omni_range = 4.6
		add_child(light)

func _build_corner_furniture() -> void:
	# Small high-top pub tables & leather bar stools tucked cleanly in the 4 corners
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.24, 0.07, 0.06)
	leather.roughness = 0.55

	var corners: Array[Vector2] = [
		Vector2(-3.45, -2.65),
		Vector2(3.45, -2.65),
		Vector2(-3.45, 2.65),
		Vector2(3.45, 2.65),
	]
	for c in corners:
		# Round high-top pub table
		var top := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.34
		tc.bottom_radius = 0.34
		tc.height = 0.04
		top.mesh = tc
		top.position = Vector3(c.x, FLOOR_Y + 0.96, c.y)
		top.material_override = _wood_mid
		add_child(top)

		var post := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.045
		pc.bottom_radius = 0.055
		pc.height = 0.94
		post.mesh = pc
		post.position = Vector3(c.x, FLOOR_Y + 0.47, c.y)
		post.material_override = _wood_dark
		add_child(post)

		var base := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.18
		bc.bottom_radius = 0.24
		bc.height = 0.05
		base.mesh = bc
		base.position = Vector3(c.x, FLOOR_Y + 0.025, c.y)
		base.material_override = _brass_mat
		add_child(base)

		# Adjacent bar stool tucked toward the wall
		var sx: float = c.x - signf(c.x) * 0.55
		var sz: float = c.y
		var seat := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.18
		sc.bottom_radius = 0.18
		sc.height = 0.07
		seat.mesh = sc
		seat.position = Vector3(sx, FLOOR_Y + 0.72, sz)
		seat.material_override = leather
		add_child(seat)

		var sleg := MeshInstance3D.new()
		var slc := CylinderMesh.new()
		slc.top_radius = 0.032
		slc.bottom_radius = 0.036
		slc.height = 0.70
		sleg.mesh = slc
		sleg.position = Vector3(sx, FLOOR_Y + 0.35, sz)
		sleg.material_override = _brass_mat
		add_child(sleg)

func _add_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
