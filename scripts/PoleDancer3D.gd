class_name PoleDancer3D
extends Node3D

## Procedural neon club pole stage and stylized dancer.
## The stage is self-contained: call setup() before adding it to the room.

const FLOOR_Y: float = -0.78
const STAGE_RADIUS: float = 0.72
const POLE_HEIGHT: float = 2.18

var dancing: bool = true
var _anim_time: float = 0.0
var _phase: float = 0.0
var _dancer: Node3D
var _body_root: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _pole: Node3D
var _neon_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _spot: OmniLight3D

var skin_color: Color = Color(0.86, 0.60, 0.47)
var hair_color: Color = Color(0.035, 0.018, 0.012)
var outfit_color: Color = Color(0.75, 0.08, 0.32)

func setup(pos: Vector3) -> void:
	position = pos

func set_dancing(value: bool) -> void:
	dancing = value

func _ready() -> void:
	_build_stage()
	_build_dancer()

func _make_mat(col: Color, rough: float = 0.55, metal: float = 0.0, emission: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emission:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.8
	return m

func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(parent, mesh, pos, mat)

func _add_sphere(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 18
	mesh.rings = 12
	return _add_mesh(parent, mesh, pos, mat)

func _add_cyl(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 28
	return _add_mesh(parent, mesh, pos, mat)

func _build_stage() -> void:
	var deck_mat := _make_mat(Color(0.045, 0.025, 0.07), 0.3, 0.45)
	_neon_mat = _make_mat(Color(0.16, 0.82, 1.0), 0.2, 0.2, true)
	_ring_mat = _make_mat(Color(1.0, 0.08, 0.42), 0.18, 0.35, true)
	_add_cyl(self, Vector3(0.0, 0.035, 0.0), STAGE_RADIUS, 0.07, deck_mat)
	var ring := TorusMesh.new()
	ring.inner_radius = STAGE_RADIUS - 0.035
	ring.outer_radius = STAGE_RADIUS
	ring.rings = 32
	_add_mesh(self, ring, Vector3(0.0, 0.08, 0.0), _ring_mat)
	_pole = Node3D.new()
	add_child(_pole)
	var chrome := _make_mat(Color(0.72, 0.86, 0.91), 0.12, 0.96)
	_add_cyl(_pole, Vector3(0.0, POLE_HEIGHT * 0.5 + 0.08, 0.0), 0.045, POLE_HEIGHT, chrome)
	_add_cyl(_pole, Vector3(0.0, 0.09, 0.0), 0.13, 0.035, chrome)
	_add_cyl(_pole, Vector3(0.0, POLE_HEIGHT + 0.08, 0.0), 0.085, 0.035, chrome)
	_spot = OmniLight3D.new()
	_spot.light_color = Color(0.24, 0.76, 1.0)
	_spot.light_energy = 2.2
	_spot.omni_range = 3.4
	_spot.position = Vector3(0.0, 1.1, 0.0)
	add_child(_spot)

func _build_dancer() -> void:
	_dancer = Node3D.new()
	_dancer.position = Vector3(0.0, 0.10, 0.0)
	add_child(_dancer)
	var mat_skin := _make_mat(skin_color, 0.5)
	var mat_hair := _make_mat(hair_color, 0.32, 0.08)
	var mat_outfit := _make_mat(outfit_color, 0.34, 0.12, true)
	var mat_shoe := _make_mat(Color(0.04, 0.025, 0.04), 0.18, 0.65)
	_body_root = Node3D.new()
	_dancer.add_child(_body_root)
	_hips = Node3D.new()
	_hips.position = Vector3(0.0, 0.88, 0.0)
	_body_root.add_child(_hips)
	_add_mesh(_hips, ProMeshGen.make_elliptical_loft([{"y": -0.08, "rx": 0.14, "rz": 0.095}, {"y": 0.08, "rx": 0.16, "rz": 0.10}], 20), Vector3.ZERO, mat_outfit)
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.05, 0.0)
	_hips.add_child(_torso)
	_add_mesh(_torso, ProMeshGen.make_elliptical_loft([{"y": 0.0, "rx": 0.145, "rz": 0.095}, {"y": 0.22, "rx": 0.17, "rz": 0.10}, {"y": 0.40, "rx": 0.13, "rz": 0.075}], 22), Vector3.ZERO, mat_outfit)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.45, 0.0)
	_torso.add_child(_head)
	_add_sphere(_head, Vector3(0.0, 0.13, 0.0), 0.105, mat_skin)
	_add_sphere(_head, Vector3(0.0, 0.19, 0.025), 0.12, mat_hair)
	_add_sphere(_head, Vector3(-0.08, 0.13, 0.02), 0.055, mat_hair)
	_add_sphere(_head, Vector3(0.08, 0.13, 0.02), 0.055, mat_hair)
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.085, -0.04, 0.0)
		_hips.add_child(leg)
		_add_mesh(leg, ProMeshGen.make_tapered_limb(0.38, 0.055, 0.047, 0.034, 14), Vector3(0.0, -0.20, 0.0), mat_skin)
		_add_mesh(leg, ProMeshGen.make_tapered_limb(0.36, 0.043, 0.036, 0.028, 14), Vector3(0.0, -0.56, 0.0), mat_skin)
		_add_mesh(leg, ProMeshGen.make_elliptical_loft([{"y": 0.0, "rx": 0.045, "rz": 0.08}, {"y": 0.05, "rx": 0.04, "rz": 0.045}], 14), Vector3(0.0, -0.76, -0.025), mat_shoe)
		if side < 0.0: _leg_l = leg
		else: _leg_r = leg
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.17, 0.34, 0.0)
		_torso.add_child(arm)
		_add_mesh(arm, ProMeshGen.make_tapered_limb(0.25, 0.045, 0.04, 0.032, 14), Vector3(0.0, -0.13, 0.0), mat_skin)
		var elbow := Node3D.new()
		elbow.position = Vector3(0.0, -0.27, 0.0)
		arm.add_child(elbow)
		_add_mesh(elbow, ProMeshGen.make_tapered_limb(0.22, 0.034, 0.03, 0.022, 14), Vector3(0.0, -0.11, 0.0), mat_skin)
		if side < 0.0: _arm_l = arm; _elbow_l = elbow
		else: _arm_r = arm; _elbow_r = elbow

func _process(delta: float) -> void:
	update(delta)

func update(delta: float) -> void:
	_anim_time += delta
	if not dancing:
		_body_root.rotation = _body_root.rotation.lerp(Vector3.ZERO, clampf(delta * 5.0, 0.0, 1.0))
		return
	_phase = fmod(_anim_time, 12.0)
	var orbit := _anim_time * 1.1
	_dancer.position = Vector3(cos(orbit) * 0.27, 0.10, sin(orbit) * 0.27)
	_dancer.rotation.y = -orbit + PI * 0.5
	# Four authored phrases: orbit, pole pose, inverted silhouette, controlled descent.
	var inverted := _phase >= 6.2 and _phase < 8.3
	var descending := _phase >= 8.3
	var pose := sin(_anim_time * 3.0)
	var height := 0.0
	if inverted:
		height = 0.82 + sin((_phase - 6.2) / 2.1 * PI) * 0.28
		_dancer.rotation.z = lerpf(_dancer.rotation.z, PI, clampf(delta * 5.0, 0.0, 1.0))
	else:
		_dancer.rotation.z = lerpf(_dancer.rotation.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if descending:
		height = maxf(0.0, 0.82 - (_phase - 8.3) * 0.25)
	_dancer.position.y = 0.10 + height
	_hips.position.y = 0.88 + sin(_anim_time * 5.0) * 0.018
	_torso.rotation = Vector3(0.08 * pose, 0.14 * sin(_anim_time * 2.0), 0.08 * cos(_anim_time * 2.5))
	_head.rotation = Vector3(-0.12 + 0.10 * pose, 0.28 * sin(_anim_time * 1.7), 0.0)
	_leg_l.rotation = Vector3(0.42 * sin(_anim_time * 2.4), 0.0, 0.16)
	_leg_r.rotation = Vector3(-0.42 * sin(_anim_time * 2.4), 0.0, -0.16)
	_arm_l.rotation = Vector3(-0.65 + 0.25 * pose, 0.0, -0.55)
	_arm_r.rotation = Vector3(-0.9 - 0.25 * pose, 0.0, 0.55)
	_elbow_l.rotation.x = 0.9
	_elbow_r.rotation.x = 0.85
	if inverted:
		_arm_l.rotation.x = -1.2
		_arm_r.rotation.x = -1.0
	_spot.light_color = Color(0.22 + 0.20 * (sin(_anim_time * 2.0) * 0.5 + 0.5), 0.55, 1.0)
