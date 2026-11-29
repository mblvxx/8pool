class_name PoolTable3D
extends Node3D

## Authentic 9-foot American 8-Ball Pool Table (2.54m x 1.27m playing surface)
## Includes woven felt cloth, angled rubber cushions, mahogany rails, 18 diamond sights,
## leather & brass pockets, table markings, pocket-call highlights, and kitchen overlay.

var _cloth_mat: StandardMaterial3D
var _cushion_mat: StandardMaterial3D
var _wood_mat: StandardMaterial3D
var _brass_mat: StandardMaterial3D
var _leather_mat: StandardMaterial3D
var _pearl_mat: StandardMaterial3D

var _pocket_rings: Array[MeshInstance3D] = []
var _pocket_ring_mats: Array[StandardMaterial3D] = []
var _pocket_labels: Array[Label3D] = []
var _kitchen_overlay: MeshInstance3D
var _kitchen_mat: StandardMaterial3D
var _pulse_time: float = 0.0

var _highlighted_pocket: int = -1
var _show_all_pockets: bool = false
var _hovered_pocket: int = -1

func _ready() -> void:
	_init_materials(PoolConstants.FeltTheme.CLASSIC_GREEN)
	_build_table_body()
	_build_playing_surface()
	_build_markings()
	_build_cushions()
	_build_wood_rails()
	_build_diamonds()
	_build_chalk_cubes()
	_build_pockets()
	_build_kitchen_overlay()

func _process(delta: float) -> void:
	_pulse_time += delta
	_update_pocket_ring_visuals()

func _init_materials(theme: int) -> void:
	var cols := PoolConstants.get_felt_colors(theme)
	var felt_tex := BallTextureGen.create_felt_texture(cols["cloth"], cols["cloth_dark"])

	_cloth_mat = StandardMaterial3D.new()
	_cloth_mat.albedo_texture = felt_tex
	_cloth_mat.uv1_scale = Vector3(12.0, 6.0, 1.0)
	_cloth_mat.roughness = 0.88
	_cloth_mat.metallic = 0.0

	_cushion_mat = StandardMaterial3D.new()
	_cushion_mat.albedo_texture = felt_tex
	_cushion_mat.albedo_color = Color(0.88, 0.90, 0.88)
	_cushion_mat.uv1_scale = Vector3(6.0, 1.0, 1.0)
	_cushion_mat.roughness = 0.84

	_wood_mat = StandardMaterial3D.new()
	_wood_mat.albedo_texture = BallTextureGen.create_wood_texture()
	_wood_mat.uv1_scale = Vector3(3.0, 1.0, 1.0)
	_wood_mat.roughness = 0.24
	_wood_mat.metallic = 0.05
	_wood_mat.clearcoat_enabled = true
	_wood_mat.clearcoat = 0.65
	_wood_mat.clearcoat_roughness = 0.14

	_brass_mat = StandardMaterial3D.new()
	_brass_mat.albedo_color = Color(0.76, 0.60, 0.28)
	_brass_mat.roughness = 0.28
	_brass_mat.metallic = 0.86

	_leather_mat = StandardMaterial3D.new()
	_leather_mat.albedo_color = Color(0.08, 0.06, 0.05)
	_leather_mat.roughness = 0.65

	_pearl_mat = StandardMaterial3D.new()
	_pearl_mat.albedo_color = Color(0.95, 0.93, 0.85)
	_pearl_mat.roughness = 0.15
	_pearl_mat.metallic = 0.15
	_pearl_mat.emission_enabled = true
	_pearl_mat.emission = Color(0.95, 0.93, 0.85)
	_pearl_mat.emission_energy_multiplier = 0.12

func set_felt_theme(theme: int) -> void:
	var cols := PoolConstants.get_felt_colors(theme)
	var felt_tex := BallTextureGen.create_felt_texture(cols["cloth"], cols["cloth_dark"])
	if _cloth_mat:
		_cloth_mat.albedo_texture = felt_tex
	if _cushion_mat:
		_cushion_mat.albedo_texture = felt_tex

func _build_chalk_cubes() -> void:
	var chalk_paper := StandardMaterial3D.new()
	chalk_paper.albedo_color = Color(0.14, 0.34, 0.62)
	chalk_paper.roughness = 0.85

	var chalk_top := StandardMaterial3D.new()
	chalk_top.albedo_color = Color(0.24, 0.56, 0.86)
	chalk_top.roughness = 0.95

	var rail_z: float = PoolConstants.HALF_W + PoolConstants.CUSHION_WIDTH + PoolConstants.RAIL_WIDTH * 0.52
	var y_base: float = PoolConstants.RAIL_HEIGHT + 0.011
	var spots: Array[Vector3] = [
		Vector3(-0.85, y_base, -rail_z),
		Vector3(0.92, y_base, rail_z),
	]
	for i in range(spots.size()):
		var cube := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.024, 0.024, 0.024)
		cube.mesh = box
		cube.position = spots[i]
		cube.rotation_degrees.y = 18.0 if i == 0 else -27.0
		cube.material_override = chalk_paper
		add_child(cube)

		var top := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.009
		cyl.bottom_radius = 0.009
		cyl.height = 0.002
		top.mesh = cyl
		top.position = spots[i] + Vector3(0.0, 0.0122, 0.0)
		top.material_override = chalk_top
		add_child(top)

func _build_table_body() -> void:
	var total_l: float = PoolConstants.TABLE_LENGTH + (PoolConstants.CUSHION_WIDTH + PoolConstants.RAIL_WIDTH) * 2.0
	var total_w: float = PoolConstants.TABLE_WIDTH + (PoolConstants.CUSHION_WIDTH + PoolConstants.RAIL_WIDTH) * 2.0

	# Under-slate apron cabinet
	var apron := MeshInstance3D.new()
	var apron_box := BoxMesh.new()
	apron_box.size = Vector3(total_l - 0.08, 0.24, total_w - 0.08)
	apron.mesh = apron_box
	apron.position = Vector3(0.0, -0.14, 0.0)
	apron.material_override = _wood_mat
	add_child(apron)

	# 4 Classical turned mahogany baluster legs
	var turned_leg_mesh := ProMeshGen.make_turned_table_leg()
	var leg_positions: Array[Vector3] = [
		Vector3(-total_l * 0.40, -0.50, -total_w * 0.37),
		Vector3(total_l * 0.40, -0.50, -total_w * 0.37),
		Vector3(-total_l * 0.40, -0.50, total_w * 0.37),
		Vector3(total_l * 0.40, -0.50, total_w * 0.37),
	]
	for pos in leg_positions:
		var leg := MeshInstance3D.new()
		leg.mesh = turned_leg_mesh
		leg.position = pos
		leg.material_override = _wood_mat
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(leg)

		# Sculpted brass foot collar & leveler pad
		var foot := MeshInstance3D.new()
		var fcyl := CylinderMesh.new()
		fcyl.top_radius = 0.068
		fcyl.bottom_radius = 0.074
		fcyl.height = 0.048
		fcyl.radial_segments = 24
		foot.mesh = fcyl
		foot.position = Vector3(pos.x, -0.756, pos.z)
		foot.material_override = _brass_mat
		add_child(foot)

	# Brass lower apron trim molding
	var trim := MeshInstance3D.new()
	var trim_box := BoxMesh.new()
	trim_box.size = Vector3(total_l - 0.05, 0.018, total_w - 0.05)
	trim.mesh = trim_box
	trim.position = Vector3(0.0, -0.252, 0.0)
	trim.material_override = _brass_mat
	add_child(trim)

func _build_playing_surface() -> void:
	var bed := MeshInstance3D.new()
	var box := BoxMesh.new()
	var pad: float = PoolConstants.CUSHION_WIDTH * 1.4
	box.size = Vector3(PoolConstants.TABLE_LENGTH + pad * 2.0, 0.04, PoolConstants.TABLE_WIDTH + pad * 2.0)
	bed.mesh = box
	bed.position = Vector3(0.0, -0.02, 0.0)
	bed.material_override = _cloth_mat
	add_child(bed)

func _build_markings() -> void:
	# Subtle chalked Head String line at X = -HALF_L * 0.5
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.94, 0.90, 0.24)
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.roughness = 0.95

	var head_line := MeshInstance3D.new()
	var lbox := BoxMesh.new()
	lbox.size = Vector3(0.004, 0.0005, PoolConstants.TABLE_WIDTH - 0.02)
	head_line.mesh = lbox
	head_line.position = Vector3(PoolConstants.HEAD_STRING_X, 0.0005, 0.0)
	head_line.material_override = line_mat
	add_child(head_line)

	# Foot spot (black sticker with tiny white center dot)
	_create_spot(Vector3(PoolConstants.FOOT_SPOT_X, 0.0006, 0.0), 0.011, Color(0.08, 0.08, 0.09, 0.85))
	_create_spot(Vector3(PoolConstants.FOOT_SPOT_X, 0.0008, 0.0), 0.0035, Color(0.94, 0.93, 0.88, 0.9))

	# Head spot & Center spot (subtle)
	_create_spot(Vector3(PoolConstants.HEAD_SPOT_X, 0.0006, 0.0), 0.007, Color(0.92, 0.94, 0.90, 0.35))
	_create_spot(Vector3(PoolConstants.CENTER_SPOT_X, 0.0006, 0.0), 0.006, Color(0.92, 0.94, 0.90, 0.28))

func _create_spot(pos: Vector3, radius: float, col: Color) -> void:
	var spot := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.0005
	cyl.radial_segments = 20
	spot.mesh = cyl
	spot.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.9
	spot.material_override = mat
	add_child(spot)

func _build_cushions() -> void:
	# Build 6 felt-wrapped rubber cushion rails with accurately mitered pocket jaw ends
	var hl: float = PoolConstants.HALF_L
	var hw: float = PoolConstants.HALF_W
	var cm: float = PoolConstants.CORNER_MOUTH_HALF * 1.38
	var sm: float = PoolConstants.SIDE_MOUTH_HALF * 1.05
	var cw: float = PoolConstants.CUSHION_WIDTH
	var ch: float = PoolConstants.CUSHION_HEIGHT

	# Top-left & Top-right long cushions (z = -hw outward to -hw - cw)
	_build_trapezoid_cushion(Vector2(-hl + cm, -hw), Vector2(-sm, -hw), Vector2(0, -1), cw, ch, 0.036, 0.016)
	_build_trapezoid_cushion(Vector2(sm, -hw), Vector2(hl - cm, -hw), Vector2(0, -1), cw, ch, 0.016, 0.036)
	# Bottom-left & Bottom-right long cushions (z = +hw outward to +hw + cw)
	_build_trapezoid_cushion(Vector2(-hl + cm, hw), Vector2(-sm, hw), Vector2(0, 1), cw, ch, 0.036, 0.016)
	_build_trapezoid_cushion(Vector2(sm, hw), Vector2(hl - cm, hw), Vector2(0, 1), cw, ch, 0.016, 0.036)
	# Left (Head) & Right (Foot) short cushions
	_build_trapezoid_cushion(Vector2(-hl, -hw + cm), Vector2(-hl, hw - cm), Vector2(-1, 0), cw, ch, 0.036, 0.036)
	_build_trapezoid_cushion(Vector2(hl, -hw + cm), Vector2(hl, hw - cm), Vector2(1, 0), cw, ch, 0.036, 0.036)

func _build_trapezoid_cushion(a: Vector2, b: Vector2, outward: Vector2, depth: float, height: float, bevel_a: float, bevel_b: float) -> void:
	var dir: Vector2 = (b - a).normalized()
	var back_a: Vector2 = a + outward * depth - dir * bevel_a
	var back_b: Vector2 = b + outward * depth + dir * bevel_b
	# Slight inset for nose profile
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var v0 := Vector3(a.x, 0.0, a.y)
	var v1 := Vector3(b.x, 0.0, b.y)
	var v2 := Vector3(back_b.x, 0.0, back_b.y)
	var v3 := Vector3(back_a.x, 0.0, back_a.y)

	var t0 := Vector3(a.x, height, a.y)
	var t1 := Vector3(b.x, height, b.y)
	var t2 := Vector3(back_b.x, height, back_b.y)
	var t3 := Vector3(back_a.x, height, back_a.y)

	# Ensure consistent outward winding regardless of segment orientation
	var cross_check: float = dir.x * outward.y - dir.y * outward.x
	if cross_check > 0.0:
		# Top face
		_add_quad(st, t0, t1, t2, t3)
		# Front nose face
		_add_quad(st, v0, v1, t1, t0)
		# Jaw A face
		_add_quad(st, v3, v0, t0, t3)
		# Jaw B face
		_add_quad(st, v1, v2, t2, t1)
		# Back face
		_add_quad(st, v2, v3, t3, t2)
	else:
		_add_quad(st, t3, t2, t1, t0)
		_add_quad(st, t0, t1, v1, v0)
		_add_quad(st, t3, t0, v0, v3)
		_add_quad(st, t1, t2, v2, v1)
		_add_quad(st, t2, t3, v3, v2)

	st.generate_normals()
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = st.commit()
	mesh_inst.material_override = _cushion_mat
	add_child(mesh_inst)

func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 0)); st.add_vertex(p1)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p2)
	st.set_uv(Vector2(0, 0)); st.add_vertex(p0)
	st.set_uv(Vector2(1, 1)); st.add_vertex(p2)
	st.set_uv(Vector2(0, 1)); st.add_vertex(p3)

func _build_wood_rails() -> void:
	var hl: float = PoolConstants.HALF_L
	var hw: float = PoolConstants.HALF_W
	var cw: float = PoolConstants.CUSHION_WIDTH
	var rw: float = PoolConstants.RAIL_WIDTH
	var rh: float = PoolConstants.RAIL_HEIGHT
	var outer_l: float = (hl + cw + rw) * 2.0
	var outer_w: float = (hw + cw + rw) * 2.0

	# Top & Bottom long hardwood rails
	for sign_z in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(outer_l - 0.14, rh, rw)
		rail.mesh = box
		rail.position = Vector3(0.0, rh * 0.5 - 0.002, sign_z * (hw + cw + rw * 0.5))
		rail.material_override = _wood_mat
		add_child(rail)

	# Left & Right short hardwood rails
	for sign_x in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(rw, rh, outer_w - 0.14)
		rail.mesh = box
		rail.position = Vector3(sign_x * (hl + cw + rw * 0.5), rh * 0.5 - 0.002, 0.0)
		rail.material_override = _wood_mat
		add_child(rail)

	# Corner brass castings (4 rounded corner caps)
	var corner_x: float = hl + cw + rw * 0.45
	var corner_z: float = hw + cw + rw * 0.45
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cap := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = rw * 0.62
			cyl.bottom_radius = rw * 0.65
			cyl.height = rh + 0.004
			cyl.radial_segments = 24
			cap.mesh = cyl
			cap.position = Vector3(sx * corner_x, rh * 0.5 - 0.001, sz * corner_z)
			cap.material_override = _brass_mat
			add_child(cap)

	# Side pocket brass plates (top & bottom center)
	for sz in [-1.0, 1.0]:
		var plate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.16, rh + 0.003, rw * 0.96)
		plate.mesh = box
		plate.position = Vector3(0.0, rh * 0.5 - 0.001, sz * (hw + cw + rw * 0.5))
		plate.material_override = _brass_mat
		add_child(plate)

func _build_diamonds() -> void:
	# Official WPA 18 diamond sights embedded in the wood rails
	var hl: float = PoolConstants.HALF_L
	var hw: float = PoolConstants.HALF_W
	var rail_mid_z: float = hw + PoolConstants.CUSHION_WIDTH + PoolConstants.RAIL_WIDTH * 0.5
	var rail_mid_x: float = hl + PoolConstants.CUSHION_WIDTH + PoolConstants.RAIL_WIDTH * 0.5
	var y_top: float = PoolConstants.RAIL_HEIGHT - 0.0005

	# Long rails: 6 diamonds each (at +/- 1/8, 2/8, 3/8 of TABLE_LENGTH)
	var long_fracs: Array[float] = [-0.75, -0.5, -0.25, 0.25, 0.5, 0.75]
	for f in long_fracs:
		for sz in [-1.0, 1.0]:
			_create_diamond(Vector3(f * hl, y_top, sz * rail_mid_z))

	# Short rails: 3 diamonds each (at -0.5, 0.0, +0.5 of HALF_W)
	var short_fracs: Array[float] = [-0.5, 0.0, 0.5]
	for f in short_fracs:
		for sx in [-1.0, 1.0]:
			_create_diamond(Vector3(sx * rail_mid_x, y_top, f * hw))

func _create_diamond(pos: Vector3) -> void:
	var d := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.014, 0.003, 0.014)
	d.mesh = box
	d.position = pos
	d.rotation_degrees.y = 45.0
	d.material_override = _pearl_mat
	add_child(d)

func _build_pockets() -> void:
	var centers := PoolConstants.get_pocket_centers()
	var radii := PoolConstants.get_pocket_radii()

	var hole_mat := StandardMaterial3D.new()
	hole_mat.albedo_color = Color(0.018, 0.018, 0.022)
	hole_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(centers.size()):
		var c: Vector2 = centers[i]
		var r: float = radii[i]

		# Deep dark pocket opening disc right on the bed surface
		var hole := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = r * 1.12
		disc.bottom_radius = r * 1.12
		disc.height = 0.002
		disc.radial_segments = 28
		hole.mesh = disc
		hole.position = Vector3(c.x, 0.0008, c.y)
		hole.material_override = hole_mat
		add_child(hole)

		# Dark leather pocket cup rim
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = r * 1.02
		torus.outer_radius = r * 1.24
		torus.rings = 28
		torus.ring_segments = 12
		rim.mesh = torus
		rim.position = Vector3(c.x, 0.008, c.y)
		rim.scale = Vector3(1.0, 0.45, 1.0)
		rim.material_override = _leather_mat
		add_child(rim)

		# Interactive Pocket-Call highlight ring
		var ring := MeshInstance3D.new()
		var rtorus := TorusMesh.new()
		rtorus.inner_radius = r * 1.18
		rtorus.outer_radius = r * 1.44
		rtorus.rings = 32
		rtorus.ring_segments = 10
		ring.mesh = rtorus
		ring.position = Vector3(c.x, 0.047, c.y)
		ring.scale = Vector3(1.0, 0.3, 1.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.82, 0.22, 0.0)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.82, 0.22)
		rmat.emission_energy_multiplier = 1.6
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rmat
		ring.visible = false
		add_child(ring)
		_pocket_rings.append(ring)
		_pocket_ring_mats.append(rmat)

		# Billboard 3D Pocket Number Label ([1]..[6]) visible from any walking angle!
		var lbl := Label3D.new()
		lbl.text = str(i + 1)
		lbl.font_size = 56
		lbl.pixel_size = 0.0018
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.outline_size = 10
		lbl.outline_modulate = Color(0.02, 0.03, 0.04, 0.92)
		lbl.modulate = Color(1.0, 0.92, 0.55)
		lbl.position = Vector3(c.x, 0.145, c.y)
		lbl.visible = false
		add_child(lbl)
		_pocket_labels.append(lbl)

func _build_kitchen_overlay() -> void:
	# Translucent highlight over the head string area (behind baulk line)
	_kitchen_overlay = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var kw: float = PoolConstants.HALF_L + PoolConstants.HEAD_STRING_X  # 0.635
	plane.size = Vector2(kw, PoolConstants.TABLE_WIDTH - 0.01)
	_kitchen_overlay.mesh = plane
	_kitchen_overlay.position = Vector3(-PoolConstants.HALF_L + kw * 0.5, 0.0016, 0.0)
	_kitchen_mat = StandardMaterial3D.new()
	_kitchen_mat.albedo_color = Color(0.35, 0.85, 1.0, 0.14)
	_kitchen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_kitchen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_kitchen_overlay.material_override = _kitchen_mat
	_kitchen_overlay.visible = false
	add_child(_kitchen_overlay)

func set_kitchen_highlight(active: bool) -> void:
	if _kitchen_overlay:
		_kitchen_overlay.visible = active

func set_pocket_indicators(called_pocket: int, show_all: bool, hovered_pocket: int = -1) -> void:
	_highlighted_pocket = called_pocket
	_show_all_pockets = show_all
	_hovered_pocket = hovered_pocket
	_update_pocket_ring_visuals()

func _update_pocket_ring_visuals() -> void:
	var pulse: float = 0.72 + 0.28 * sin(_pulse_time * 4.5)
	for i in range(_pocket_rings.size()):
		var ring: MeshInstance3D = _pocket_rings[i]
		var mat: StandardMaterial3D = _pocket_ring_mats[i]
		var lbl: Label3D = _pocket_labels[i]
		var bob_y: float = 0.145 + 0.012 * sin(_pulse_time * 3.8 + float(i))
		lbl.position.y = bob_y
		if i == _highlighted_pocket:
			ring.visible = true
			mat.albedo_color = Color(1.0, 0.84, 0.20, 0.90 * pulse)
			mat.emission = Color(1.0, 0.84, 0.20)
			lbl.visible = true
			lbl.text = "★ " + str(i + 1)
			lbl.modulate = Color(1.0, 0.88, 0.22)
		elif i == _hovered_pocket and _show_all_pockets:
			ring.visible = true
			mat.albedo_color = Color(0.45, 0.96, 0.65, 0.80)
			mat.emission = Color(0.45, 0.96, 0.65)
			lbl.visible = true
			lbl.text = "[" + str(i + 1) + "]"
			lbl.modulate = Color(0.45, 0.98, 0.65)
		elif _show_all_pockets:
			ring.visible = true
			mat.albedo_color = Color(1.0, 0.95, 0.72, 0.38 * pulse)
			mat.emission = Color(1.0, 0.95, 0.72)
			lbl.visible = true
			lbl.text = str(i + 1)
			lbl.modulate = Color(1.0, 0.95, 0.78)
		else:
			ring.visible = false
			lbl.visible = false
