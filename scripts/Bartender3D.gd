class_name Bartender3D
extends Node3D

## Stylized procedural bartender character in PoolPlayer3D style.
## Idle: polishing a glass with a cloth. On drink order: pouring animation.

enum AnimState {
	IDLE = 0,
	POUR = 1,
}

var anim_state: int = AnimState.IDLE
var _anim_time: float = 0.0
var _pour_timer: float = 0.0
const POUR_DURATION: float = 2.2

# Skeleton pivots
var _body_root: Node3D
var _torso: Node3D
var _head: Node3D
var _shoulder_l: Node3D
var _elbow_l: Node3D
var _shoulder_r: Node3D
var _elbow_r: Node3D
var _hand_r: Node3D          # holds the glass
var _glass: Node3D
var _bottle_in_hand: Node3D  # visible only while pouring
var _cloth: MeshInstance3D

var vest_color: Color = Color(0.10, 0.12, 0.16)
var shirt_color: Color = Color(0.96, 0.95, 0.92)
var apron_color: Color = Color(0.14, 0.20, 0.24)
var skin_color: Color = Color(0.85, 0.68, 0.54)
var hair_color: Color = Color(0.06, 0.05, 0.05)

func _ready() -> void:
	_build_character()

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

func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _build_character() -> void:
	var mat_vest := _mat(vest_color, 0.84, 0.0, true)
	var mat_shirt := _mat(shirt_color, 0.78, 0.0, true)
	var mat_apron := _mat(apron_color, 0.86, 0.0, true)
	var mat_pants := _mat(Color(0.10, 0.10, 0.12), 0.8, 0.0, true)
	var mat_skin := _mat(skin_color, 0.52)
	var mat_hair := _mat(hair_color, 0.42, 0.06)
	var mat_shoe := _mat(Color(0.06, 0.04, 0.03), 0.22, 0.1)
	var mat_bow := _mat(Color(0.09, 0.09, 0.11), 0.4, 0.05)
	var mat_glass := _mat(Color(0.88, 0.93, 0.96, 0.55), 0.08, 0.05)
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_body_root = Node3D.new()
	add_child(_body_root)

	# Hips at ~0.91m (same proportions as PoolPlayer3D)
	var hips := Node3D.new()
	hips.position = Vector3(0.0, 0.91, 0.0)
	_body_root.add_child(hips)
	_add_mesh(hips, ProMeshGen.make_elliptical_loft([
		{"y": -0.10, "rx": 0.165, "rz": 0.105},
		{"y": -0.02, "rx": 0.178, "rz": 0.118},
		{"y": 0.06, "rx": 0.162, "rz": 0.108},
	], 24), Vector3.ZERO, mat_pants)

	# Legs + shoes
	var thigh := ProMeshGen.make_tapered_limb(0.38, 0.088, 0.082, 0.064, 20)
	var shin := ProMeshGen.make_tapered_limb(0.39, 0.064, 0.058, 0.048, 20)
	var shoe := ProMeshGen.make_elliptical_loft([
		{"y": 0.0, "rx": 0.044, "rz": 0.098, "oz": -0.02},
		{"y": 0.022, "rx": 0.048, "rz": 0.108, "oz": -0.025},
		{"y": 0.048, "rx": 0.044, "rz": 0.088, "oz": -0.008},
		{"y": 0.072, "rx": 0.042, "rz": 0.052, "oz": 0.022},
	], 20)
	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.102, -0.04, 0.0)
		hips.add_child(leg)
		var knee := Node3D.new()
		knee.position = Vector3(0.0, -0.20, 0.0)
		leg.add_child(knee)
		_add_mesh(leg, thigh, Vector3(0.0, 0.19, 0.0), mat_pants)
		_add_mesh(knee, shin, Vector3(0.0, -0.195, 0.0), mat_pants)
		_add_mesh(knee, shoe, Vector3(0.0, -0.40, 0.02), mat_shoe)

	# Torso: shirt + vest + apron
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.08, 0.0)
	hips.add_child(_torso)
	_add_mesh(_torso, ProMeshGen.make_elliptical_loft([
		{"y": 0.0, "rx": 0.165, "rz": 0.105},
		{"y": 0.16, "rx": 0.185, "rz": 0.115},
		{"y": 0.34, "rx": 0.172, "rz": 0.105},
		{"y": 0.48, "rx": 0.138, "rz": 0.088},
	], 24), Vector3.ZERO, mat_shirt)
	# Waistcoat shell (front-open style, slightly larger)
	_add_mesh(_torso, ProMeshGen.make_elliptical_loft([
		{"y": 0.02, "rx": 0.172, "rz": 0.110},
		{"y": 0.20, "rx": 0.192, "rz": 0.121},
		{"y": 0.40, "rx": 0.178, "rz": 0.110},
		{"y": 0.50, "rx": 0.140, "rz": 0.090},
	], 24), Vector3(0.0, 0.02, -0.004), mat_vest)
	# Apron (tied at waist)
	_add_box(_torso, Vector3(0.0, 0.08, 0.115), Vector3(0.26, 0.42, 0.012), mat_apron)
	_add_box(_torso, Vector3(0.0, 0.30, 0.108), Vector3(0.10, 0.14, 0.010), mat_apron)
	# Bow tie
	_add_box(_torso, Vector3(0.0, 0.505, 0.082), Vector3(0.09, 0.035, 0.02), mat_bow)

	# Head
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.58, 0.0)
	_torso.add_child(_head)
	_add_mesh(_head, ProMeshGen.make_elliptical_loft([
		{"y": -0.03, "rx": 0.052, "rz": 0.058},
		{"y": 0.06, "rx": 0.082, "rz": 0.092},
		{"y": 0.16, "rx": 0.088, "rz": 0.096},
		{"y": 0.22, "rx": 0.080, "rz": 0.086},
	], 20), Vector3(0.0, 0.0, 0.0), mat_skin)
	# Slicked-back hair + neat mustache
	_add_mesh(_head, ProMeshGen.make_elliptical_loft([
		{"y": 0.16, "rx": 0.089, "rz": 0.097},
		{"y": 0.22, "rx": 0.082, "rz": 0.088},
		{"y": 0.245, "rx": 0.060, "rz": 0.064},
	], 20), Vector3(0.0, 0.004, -0.004), mat_hair)
	_add_box(_head, Vector3(0.0, 0.10, 0.088), Vector3(0.055, 0.014, 0.014), mat_hair)
	# Eyes
	var mat_eye := _mat(Color(0.05, 0.05, 0.06), 0.1)
	_add_box(_head, Vector3(-0.032, 0.155, 0.080), Vector3(0.024, 0.014, 0.010), mat_eye)
	_add_box(_head, Vector3(0.032, 0.155, 0.080), Vector3(0.024, 0.014, 0.010), mat_eye)

	# Arms (shoulder -> elbow -> hand)
	var upper := ProMeshGen.make_tapered_limb(0.26, 0.062, 0.055, 0.048, 16)
	var fore := ProMeshGen.make_tapered_limb(0.26, 0.048, 0.044, 0.038, 16)
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.165, 0.44, 0.0)
		_torso.add_child(shoulder)
		var elbow := Node3D.new()
		elbow.position = Vector3(side * 0.05, -0.26, 0.0)
		shoulder.add_child(elbow)
		_add_mesh(shoulder, upper, Vector3(side * 0.02, -0.13, 0.0), mat_shirt)
		_add_mesh(elbow, fore, Vector3(0.0, -0.13, 0.0), mat_skin)
		if side < 0.0:
			_shoulder_l = shoulder
			_elbow_l = elbow
			# Polishing cloth in left hand
			_cloth = _add_box(elbow, Vector3(0.0, -0.27, 0.0), Vector3(0.10, 0.02, 0.10), mat_apron)
		else:
			_shoulder_r = shoulder
			_elbow_r = elbow
			_hand_r = Node3D.new()
			_hand_r.position = Vector3(0.0, -0.27, 0.0)
			elbow.add_child(_hand_r)

	# Glass held in right hand (rocks glass, lathed)
	_glass = Node3D.new()
	_hand_r.add_child(_glass)
	_add_mesh(_glass, ProMeshGen.make_lathe([
		Vector2(0.001, 0.0), Vector2(0.036, 0.004), Vector2(0.036, 0.075),
		Vector2(0.032, 0.082), Vector2(0.001, 0.082),
	], 16), Vector3(0.0, 0.0, 0.0), mat_glass)
	# Bottle that appears during pour (held above the glass)
	_bottle_in_hand = Node3D.new()
	_bottle_in_hand.position = Vector3(0.0, 0.16, 0.0)
	_bottle_in_hand.visible = false
	_glass.add_child(_bottle_in_hand)
	var mat_amber := _mat(Color(0.75, 0.50, 0.10), 0.15, 0.1)
	mat_amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_amber.albedo_color.a = 0.85
	_add_mesh(_bottle_in_hand, ProMeshGen.make_lathe([
		Vector2(0.001, 0.0), Vector2(0.04, 0.01), Vector2(0.042, 0.16),
		Vector2(0.018, 0.24), Vector2(0.016, 0.30), Vector2(0.001, 0.315),
	], 14), Vector3(0.0, 0.0, 0.0), mat_amber)

func start_pour() -> void:
	anim_state = AnimState.POUR
	_pour_timer = 0.0
	_bottle_in_hand.visible = true

func _process(delta: float) -> void:
	_anim_time += delta
	var t := _anim_time

	if anim_state == AnimState.IDLE:
		# Subtle breathing + cloth-polish circular rubbing motion
		var breathe: float = sin(t * 1.6) * 0.012
		_torso.position.y = 0.08 + breathe
		_head.rotation.y = sin(t * 0.5) * 0.22
		var rub := sin(t * 5.2) * 0.35
		_shoulder_r.rotation.x = -1.15 + sin(t * 5.2) * 0.06
		_shoulder_r.rotation.z = 0.25 + rub * 0.15
		_elbow_r.rotation.x = -0.85 + rub * 0.22
		_elbow_r.rotation.y = rub * 0.35
		_glass.rotation.z = rub * 0.8
		_shoulder_l.rotation.x = -0.9
		_shoulder_l.rotation.z = -0.30 - rub * 0.15
		_elbow_l.rotation.x = -0.55 - rub * 0.15
		if _cloth:
			_cloth.rotation.y = rub * 1.4
	else:
		# Pour animation: tilt bottle over glass, small liquid stream, head looks down
		_pour_timer += delta
		var k := clampf(_pour_timer / POUR_DURATION, 0.0, 1.0)
		var tilt := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.8, 1.0, k))
		_bottle_in_hand.rotation.z = -1.25 * tilt
		_shoulder_r.rotation.x = -1.6 * tilt - 0.3
		_elbow_r.rotation.x = -0.5 * tilt
		_head.rotation.x = 0.35 * tilt
		_head.rotation.y = 0.0
		_glass.rotation.z = lerpf(_glass.rotation.z, 0.0, delta * 6.0)
		if _pour_timer >= POUR_DURATION:
			anim_state = AnimState.IDLE
			_bottle_in_hand.visible = false

func smoothstep(from: float, to: float, x: float) -> float:
	var t: float = clampf((x - from) / (to - from), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
