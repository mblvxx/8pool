class_name BarZone3D
extends Node3D

## Procedural Bar Zone: counter, back shelves with bottles, bar stools, neon sign.
## Pure GDScript geometry via ProMeshGen / StandardMaterial3D (no external assets).

const COUNTER_HEIGHT: float = 1.05
const COUNTER_LENGTH: float = 3.2
const COUNTER_DEPTH: float = 0.62

var _interact_points: Array[Vector3] = []

func setup(pos: Vector3, yaw_deg: float = 0.0) -> void:
	position = pos
	rotation.y = deg_to_rad(yaw_deg)
	_build_bar()
	_build_back_shelf()
	_build_bottles()
	_build_stools()
	_build_sign()

func get_interact_points() -> Array[Vector3]:
	return _interact_points

func _mat(col: Color, rough: float = 0.6, metal: float = 0.0, fabric: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if fabric:
		m.albedo_texture = ProMeshGen.get_fabric_texture(col)
		m.uv1_scale = Vector3(3.0, 3.0, 1.0)
	else:
		m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	(mi.mesh as BoxMesh).size = size
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _build_bar() -> void:
	var mat_wood := _mat(Color(0.30, 0.17, 0.09), 0.45, 0.05)
	mat_wood.albedo_texture = ProMeshGen.get_maple_wood_texture()
	mat_wood.uv1_scale = Vector3(2.0, 1.0, 1.0)
	var mat_top := _mat(Color(0.12, 0.13, 0.15), 0.16, 0.25)
	mat_top.clearcoat_enabled = true
	mat_top.clearcoat = 0.8
	var mat_brass := _mat(Color(0.80, 0.64, 0.26), 0.28, 0.9)

	# Counter body
	_add_box(self, Vector3(0.0, COUNTER_HEIGHT * 0.5, 0.0),
		Vector3(COUNTER_LENGTH, COUNTER_HEIGHT, COUNTER_DEPTH), mat_wood)
	# Polished top with overhang
	_add_box(self, Vector3(0.0, COUNTER_HEIGHT + 0.025, 0.0),
		Vector3(COUNTER_LENGTH + 0.12, 0.05, COUNTER_DEPTH + 0.10), mat_top)
	# Brass foot rail
	_add_box(self, Vector3(0.0, 0.14, COUNTER_DEPTH * 0.5 + 0.10),
		Vector3(COUNTER_LENGTH - 0.3, 0.035, 0.035), mat_brass)

	# Behind-bar working floor marker + staff side
	_add_box(self, Vector3(0.0, 0.02, -COUNTER_DEPTH * 0.5 - 0.45),
		Vector3(COUNTER_LENGTH, 0.04, 0.8), _mat(Color(0.14, 0.14, 0.16), 0.85))

	# Interact points along customer side (local, will be transformed via to_global by caller)
	_interact_points.clear()
	for i in range(3):
		var lx := -COUNTER_LENGTH * 0.5 + COUNTER_LENGTH * (0.25 + 0.25 * float(i))
		var local := Vector3(lx, 0.0, COUNTER_DEPTH * 0.5 + 0.75)
		_interact_points.append(to_global(local))

func _build_back_shelf() -> void:
	var mat_shelf := _mat(Color(0.24, 0.14, 0.08), 0.5, 0.05)
	var mat_wall := _mat(Color(0.11, 0.08, 0.07), 0.9)
	var wall_z := -COUNTER_DEPTH * 0.5 - 1.05
	# Wall panel
	_add_box(self, Vector3(0.0, 2.4, wall_z - 0.04), Vector3(COUNTER_LENGTH + 0.5, 4.8, 0.08), mat_wall)
	# Mirror strip between shelves
	var mat_mirror := _mat(Color(0.62, 0.68, 0.72), 0.06, 0.95)
	# Three shelf tiers
	for tier in range(3):
		var y := 1.25 + 0.62 * float(tier)
		_add_box(self, Vector3(0.0, y, wall_z), Vector3(COUNTER_LENGTH, 0.045, 0.30), mat_shelf)
		if tier == 1:
			_add_box(self, Vector3(0.0, y + 0.42, wall_z - 0.02), Vector3(COUNTER_LENGTH - 0.4, 0.75, 0.02), mat_mirror)
		# Shelf lip
		_add_box(self, Vector3(0.0, y + 0.035, wall_z + 0.14), Vector3(COUNTER_LENGTH, 0.03, 0.02), mat_shelf)

func _build_bottles() -> void:
	# Procedural lathed bottles with colored "liquid" glass, arranged on shelf tiers
	var wall_z := -COUNTER_DEPTH * 0.5 - 1.05
	var glass_colors: Array[Color] = [
		Color(0.85, 0.62, 0.10),  # whiskey amber
		Color(0.10, 0.45, 0.16),  # green glass
		Color(0.62, 0.10, 0.10),  # red wine
		Color(0.90, 0.90, 0.92),  # clear vodka
		Color(0.72, 0.30, 0.05),  # tequila
		Color(0.15, 0.55, 0.42),  # absinthe
		Color(0.55, 0.28, 0.08),  # rum
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var bottle_count: int = 0
	for tier in range(3):
		var y := 1.25 + 0.62 * float(tier)
		var x := -COUNTER_LENGTH * 0.5 + 0.30
		while x < COUNTER_LENGTH * 0.5 - 0.20:
			var col: Color = glass_colors[bottle_count % glass_colors.size()]
			var mat_glass := _mat(col * 0.8 + Color(0.2, 0.2, 0.2), 0.12, 0.1)
			mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_glass.albedo_color.a = 0.85
			var h := rng.randf_range(0.22, 0.34)
			var r := rng.randf_range(0.032, 0.045)
			var prof: Array[Vector2] = [
				Vector2(0.001, 0.0),
				Vector2(r, 0.01),
				Vector2(r * 1.06, h * 0.55),
				Vector2(r * 0.55, h * 0.78),
				Vector2(r * 0.42, h * 0.92),
				Vector2(r * 0.44, h),
				Vector2(0.001, h + 0.012),
			]
			var body := _add_mesh(self, ProMeshGen.make_lathe(prof, 14), Vector3(x, y + 0.025, wall_z), mat_glass)
			body.rotation_degrees.x = 0
			# Cap
			_add_mesh(self, ProMeshGen.make_lathe([
				Vector2(0.001, 0.0), Vector2(r * 0.30, 0.008), Vector2(r * 0.30, 0.028), Vector2(0.001, 0.030),
			], 10), Vector3(x, y + 0.025 + h, wall_z), _mat(Color(0.75, 0.62, 0.20), 0.3, 0.9))
			x += rng.randf_range(0.11, 0.15)
			bottle_count += 1

func _build_stools() -> void:
	# Three classic bar stools with turned legs & leather seats, matching interact points
	var mat_seat := _mat(Color(0.42, 0.14, 0.12), 0.45, 0.0, true)
	var mat_chrome := _mat(Color(0.72, 0.74, 0.76), 0.18, 0.95)
	for i in range(3):
		var ip := _interact_points[i]
		var local := to_local(ip)
		var stool := Node3D.new()
		stool.position = Vector3(local.x, 0.0, local.z + 0.12)
		add_child(stool)
		# Pedestal
		_add_mesh(stool, ProMeshGen.make_lathe([
			Vector2(0.16, 0.0), Vector2(0.16, 0.03), Vector2(0.035, 0.06), Vector2(0.032, 0.60),
			Vector2(0.030, 0.72), Vector2(0.001, 0.73),
		], 18), Vector3(0, 0, 0), mat_chrome)
		# Seat
		_add_mesh(stool, ProMeshGen.make_lathe([
			Vector2(0.001, -0.03), Vector2(0.15, -0.02), Vector2(0.16, 0.01), Vector2(0.15, 0.035), Vector2(0.001, 0.04),
		], 20), Vector3(0, 0.74, 0), mat_seat)
		# Foot ring
		_add_mesh(stool, ProMeshGen.make_lathe([
			Vector2(0.13, 0.0), Vector2(0.14, 0.012), Vector2(0.13, 0.024),
		], 16), Vector3(0, 0.22, 0), mat_chrome)

func _build_sign() -> void:
	# Hanging neon "BAR" sign: dark board + emissive tube letters frame
	var mat_board := _mat(Color(0.07, 0.07, 0.09), 0.7)
	var mat_neon := _mat(Color(1.0, 0.35, 0.15), 0.3)
	mat_neon.emission_enabled = true
	mat_neon.emission = Color(1.0, 0.35, 0.15)
	mat_neon.emission_energy_multiplier = 2.4
	var sign := Node3D.new()
	sign.position = Vector3(0.0, 3.0, -COUNTER_DEPTH * 0.5 - 1.10)
	add_child(sign)
	_add_box(sign, Vector3.ZERO, Vector3(1.5, 0.45, 0.05), mat_board)
	# Neon frame border
	_add_box(sign, Vector3(0.0, 0.20, 0.035), Vector3(1.44, 0.03, 0.02), mat_neon)
	_add_box(sign, Vector3(0.0, -0.20, 0.035), Vector3(1.44, 0.03, 0.02), mat_neon)
	_add_box(sign, Vector3(-0.70, 0.0, 0.035), Vector3(0.03, 0.40, 0.02), mat_neon)
	_add_box(sign, Vector3(0.70, 0.0, 0.035), Vector3(0.03, 0.40, 0.02), mat_neon)
	# Abstract glowing "bar glass" glyph (triangle + stem)
	var glyph := MeshInstance3D.new()
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector3(-0.10, 0.08, 0.045)
	var pts := [c + Vector3(-0.16, 0.0, 0), c + Vector3(0.16, 0.0, 0), c + Vector3(-0.08, -0.26, 0)]
	for p in pts:
		faces.add_vertex(p)
	faces.add_vertex(c + Vector3(-0.02, -0.26, 0))
	faces.add_vertex(c + Vector3(-0.02, -0.40, 0))
	faces.add_vertex(c + Vector3(0.06, -0.40, 0))
	faces.generate_normals()
	glyph.mesh = faces.commit()
	glyph.material_override = mat_neon
	sign.add_child(glyph)
	# Hanging chains
	var mat_chain := _mat(Color(0.35, 0.35, 0.38), 0.4, 0.8)
	_add_box(sign, Vector3(-0.55, 0.35, 0.0), Vector3(0.02, 0.5, 0.02), mat_chain)
	_add_box(sign, Vector3(0.55, 0.35, 0.0), Vector3(0.02, 0.5, 0.02), mat_chain)
