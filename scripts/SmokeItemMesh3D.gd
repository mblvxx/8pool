class_name SmokeItemMesh3D
extends RefCounted

## Procedural meshes for smoking items (lathe-of-revolution via ProMeshGen).

static var _cache: Dictionary = {}

static func get_mesh(type: int) -> ArrayMesh:
	if _cache.has(type):
		return _cache[type]
	var m: ArrayMesh
	match type:
		SmokingSystem.Item.CIGARETTE: m = _make_cigarette()
		SmokingSystem.Item.CIGAR: m = _make_cigar()
		SmokingSystem.Item.IQOS: m = _make_iqos_holder()
		_: m = _make_iqos_stick()
	_cache[type] = m
	return m

static func get_materials(type: int) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	match type:
		SmokingSystem.Item.CIGARETTE:
			out.append(_mat(Color(0.94, 0.93, 0.90), 0.65))
			out.append(_mat(Color(0.80, 0.66, 0.46), 0.60))
		SmokingSystem.Item.CIGAR:
			out.append(_mat(Color(0.40, 0.24, 0.13), 0.45))
			out.append(_mat(Color(0.62, 0.38, 0.16), 0.55))
			out.append(_mat(Color(0.50, 0.10, 0.14), 0.50))
		SmokingSystem.Item.IQOS:
			out.append(_mat(Color(0.16, 0.16, 0.18), 0.35))
			out.append(_mat(Color(0.86, 0.30, 0.28), 0.30, true))
			out.append(_mat(Color(0.10, 0.10, 0.12), 0.40))
		_:
			out.append(_mat(Color(0.95, 0.95, 0.94), 0.70))
			out.append(_mat(Color(0.55, 0.20, 0.22), 0.55))
	return out

## Shrink toward base (filter end) as stick burns. remaining_ratio: 1.0 fresh -> burn_ratio at end.
static func apply_burn_ratio(mi: MeshInstance3D, full_len: float, remaining_ratio: float, burn_ratio: float = 0.30) -> void:
	var vis: float = clampf(remaining_ratio, burn_ratio, 1.0)
	mi.scale = Vector3(1.0, vis, 1.0)
	mi.position.y = full_len * (1.0 - vis) * 0.5

static func make_ember_mesh(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 10
	s.rings = 6
	return s

static func make_ember_material() -> StandardMaterial3D:
	var m := _mat(Color(1.0, 0.32, 0.10), 0.2, true)
	m.emission_energy_multiplier = 2.4
	return m

static func make_flame_mesh() -> ArrayMesh:
	var prof: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.006, 0.008), Vector2(0.010, 0.020),
		Vector2(0.006, 0.032), Vector2(0.0, 0.042),
	]
	return ProMeshGen.make_lathe(prof, 12)

static func make_flame_material() -> StandardMaterial3D:
	var m := _mat(Color(1.0, 0.75, 0.25), 0.0, true)
	m.emission_energy_multiplier = 3.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.85
	return m

static func _make_cigarette() -> ArrayMesh:
	const L := 0.084
	const F := 0.30
	const R := 0.0038
	var paper: Array[Vector2] = [Vector2(R, F * L), Vector2(R, L), Vector2(R * 0.85, L + 0.001), Vector2(0.0, L + 0.002)]
	var filter: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(R * 1.05, 0.001), Vector2(R * 1.05, F * L - 0.001), Vector2(R, F * L)]
	var am := ArrayMesh.new()
	_append(am, ProMeshGen.make_lathe(paper, 14))
	_append(am, ProMeshGen.make_lathe(filter, 14))
	return am

static func _make_cigar() -> ArrayMesh:
	const L := 0.155
	const R := 0.0093
	var body: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(R * 0.92, 0.004), Vector2(R, 0.020), Vector2(R * 1.02, L * 0.5), Vector2(R * 0.98, L * 0.85), Vector2(R * 0.80, L - 0.006), Vector2(0.0, L)]
	var band: Array[Vector2] = [Vector2(R * 1.03, L * 0.30), Vector2(R * 1.03, L * 0.38)]
	var cap: Array[Vector2] = [Vector2(R * 0.80, L - 0.006), Vector2(0.0, L)]
	var am := ArrayMesh.new()
	_append(am, ProMeshGen.make_lathe(body, 16))
	_append(am, ProMeshGen.make_lathe(band, 16))
	_append(am, ProMeshGen.make_lathe(cap, 16))
	return am

static func _make_iqos_holder() -> ArrayMesh:
	const L := 0.105
	const R := 0.0095
	var body: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(R * 1.05, 0.003), Vector2(R * 1.08, 0.012), Vector2(R, L * 0.62), Vector2(R, L * 0.80)]
	var led: Array[Vector2] = [Vector2(R * 1.02, L * 0.80), Vector2(R * 1.02, L * 0.84)]
	var cap: Array[Vector2] = [Vector2(R, L * 0.84), Vector2(R * 0.90, L - 0.004), Vector2(0.0, L)]
	var am := ArrayMesh.new()
	_append(am, ProMeshGen.make_lathe(body, 16))
	_append(am, ProMeshGen.make_lathe(led, 16))
	_append(am, ProMeshGen.make_lathe(cap, 16))
	return am

static func _make_iqos_stick() -> ArrayMesh:
	const L := 0.064
	const R := 0.0037
	var body: Array[Vector2] = [Vector2(R, 0.0), Vector2(R, L - 0.008), Vector2(R * 0.85, L - 0.004), Vector2(0.0, L)]
	var tip: Array[Vector2] = [Vector2(R * 1.02, L - 0.012), Vector2(R * 1.02, L - 0.006)]
	var am := ArrayMesh.new()
	_append(am, ProMeshGen.make_lathe(body, 12))
	_append(am, ProMeshGen.make_lathe(tip, 12))
	return am

static func _append(dst: ArrayMesh, src: ArrayMesh) -> void:
	if src == null:
		return
	for i in range(src.get_surface_count()):
		dst.add_surface(src.surface_get_arrays(i), src.surface_get_material(i))

static func _mat(col: Color, rough: float, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emissive:
		m.emission_enabled = true
		m.emission = col
	return m
