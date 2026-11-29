class_name PoolPlayer3D
extends Node3D

## Stylized Articulated 3D American Billiards Player Character
## Supports smooth table-perimeter walking, idle breathing & ball-watching,
## leaning forward into a realistic 3D aiming stance with bridge hand & cue stroke,
## and celebratory reaction animation.

enum AnimState {
	IDLE = 0,
	WALK = 1,
	AIM = 2,
	STRIKE = 3,
	SWING = 4,
	STUNNED = 5,
	KO = 6,
}

const FLOOR_Y: float = -0.78
const WALK_SPEED: float = 1.65
const TABLE_CLEAR_X: float = 1.76
const TABLE_CLEAR_Z: float = 1.12

var anim_state: int = AnimState.IDLE
var world_pos: Vector2 = Vector2(0.0, -1.65)
var facing_yaw: float = 0.0

var _waypoints: Array[Vector2] = []
var _aim_dir: Vector2 = Vector2.RIGHT
var _aim_cue_pos: Vector2 = Vector2.ZERO
var _aim_power: float = 0.0
var _look_target: Vector3 = Vector3.ZERO
var _anim_time: float = 0.0
var _walk_cycle: float = 0.0
var _lean_blend: float = 0.0
var _strike_timer: float = 0.0
var _celebrate_timer: float = 0.0
var _swing_timer: float = 0.0
var _stun_timer: float = 0.0
var _vape_timer: float = 0.0
var _vape_blend: float = 0.0
var _knock_vel: Vector2 = Vector2.ZERO
var _ko_blend: float = 0.0
var brawl_armed: bool = false
var network_controlled: bool = false
var _net_target_pos: Vector2 = Vector2(0.0, -1.65)
var _net_target_yaw: float = 0.0
var _net_walking: bool = false
var _net_sprinting: bool = false
var _net_jump_y: float = 0.0
var world_y_offset: float = 0.0

# Skeleton pivots
var _body_root: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _shoulder_l: Node3D
var _elbow_l: Node3D
var _shoulder_r: Node3D
var _elbow_r: Node3D
var _idle_cue: Node3D
var _combat_cue: Node3D
var _vape_mod: Node3D
var _vape_led_mat: StandardMaterial3D
var _vape_juice_mat: StandardMaterial3D
var _dizzy_stars: Node3D

# Appearance palette
var vest_color: Color = Color(0.14, 0.24, 0.22)
var shirt_color: Color = Color(0.93, 0.92, 0.89)
var pants_color: Color = Color(0.11, 0.12, 0.14)
var skin_color: Color = Color(0.86, 0.70, 0.56)
var hair_color: Color = Color(0.14, 0.10, 0.07)
var tie_color: Color = Color(0.68, 0.14, 0.16)
var has_goatee: bool = false

func configure_appearance(is_player_one: bool) -> void:
	if is_player_one:
		vest_color = Color(0.38, 0.09, 0.12)   # Rich burgundy tournament waistcoat
		shirt_color = Color(0.96, 0.95, 0.92)
		pants_color = Color(0.09, 0.09, 0.11)
		skin_color = Color(0.88, 0.71, 0.57)
		hair_color = Color(0.18, 0.12, 0.07)
		tie_color = Color(0.84, 0.68, 0.26)
		has_goatee = false
	else:
		vest_color = Color(0.09, 0.20, 0.24)   # Sleek midnight-teal hustler waistcoat (AI / P2)
		shirt_color = Color(0.92, 0.94, 0.96)
		pants_color = Color(0.08, 0.09, 0.10)
		skin_color = Color(0.82, 0.65, 0.51)
		hair_color = Color(0.08, 0.07, 0.07)
		tie_color = Color(0.72, 0.14, 0.16)
		has_goatee = true

func _ready() -> void:
	_build_character_mesh()
	position = Vector3(world_pos.x, FLOOR_Y + world_y_offset, world_pos.y)
	rotation.y = facing_yaw

func _make_mat(col: Color, rough: float = 0.65, metal: float = 0.0, fabric: bool = false) -> StandardMaterial3D:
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _build_character_mesh() -> void:
	var mat_vest := _make_mat(vest_color, 0.84, 0.0, true)
	var mat_shirt := _make_mat(shirt_color, 0.78, 0.0, true)
	var mat_pants := _make_mat(pants_color, 0.80, 0.0, true)
	var mat_skin := _make_mat(skin_color, 0.52)
	var mat_skin_lip := _make_mat(skin_color.lerp(Color(0.62, 0.34, 0.30), 0.45), 0.44)
	var mat_hair := _make_mat(hair_color, 0.42, 0.06)
	var mat_shoe := _make_mat(Color(0.06, 0.04, 0.03), 0.22, 0.10)
	mat_shoe.clearcoat_enabled = true
	mat_shoe.clearcoat = 0.55
	var mat_belt := _make_mat(Color(0.09, 0.06, 0.04), 0.35, 0.05)
	var mat_tie := _make_mat(tie_color, 0.38, 0.08)
	var mat_eye := _make_mat(Color(0.05, 0.05, 0.06), 0.06)
	var mat_iris := _make_mat(Color(0.22, 0.38, 0.46) if not has_goatee else Color(0.32, 0.22, 0.14), 0.12)
	var mat_eye_w := _make_mat(Color(0.96, 0.96, 0.95), 0.12)
	var mat_gold := _make_mat(Color(0.85, 0.68, 0.28), 0.24, 0.90)

	_body_root = Node3D.new()
	add_child(_body_root)

	# Hips at ~0.91m above floor
	_hips = Node3D.new()
	_hips.position = Vector3(0.0, 0.91, 0.0)
	_body_root.add_child(_hips)

	# Sculpted anatomical pelvis & tailored trouser seat
	var pelvis_mesh := ProMeshGen.make_elliptical_loft([
		{"y": -0.10, "rx": 0.165, "rz": 0.105},
		{"y": -0.02, "rx": 0.178, "rz": 0.118},
		{"y": 0.06, "rx": 0.162, "rz": 0.108},
	], 24)
	_add_mesh(_hips, pelvis_mesh, Vector3.ZERO, mat_pants)

	# Tailored leather belt + polished brass buckle
	var belt_mesh := ProMeshGen.make_elliptical_loft([
		{"y": 0.045, "rx": 0.168, "rz": 0.112},
		{"y": 0.082, "rx": 0.166, "rz": 0.110},
	], 24)
	_add_mesh(_hips, belt_mesh, Vector3.ZERO, mat_belt)
	_add_box(_hips, Vector3(0.0, 0.064, -0.112), Vector3(0.048, 0.036, 0.012), mat_gold)

	# Sculpted Trousers & Oxford Dress Shoes (Left & Right)
	var thigh_mesh := ProMeshGen.make_tapered_limb(0.38, 0.088, 0.082, 0.064, 20)
	var shin_mesh := ProMeshGen.make_tapered_limb(0.39, 0.064, 0.058, 0.048, 20)
	var shoe_mesh := ProMeshGen.make_elliptical_loft([
		{"y": 0.0, "rx": 0.044, "rz": 0.098, "oz": -0.02},
		{"y": 0.022, "rx": 0.048, "rz": 0.108, "oz": -0.025},
		{"y": 0.048, "rx": 0.044, "rz": 0.088, "oz": -0.008},
		{"y": 0.072, "rx": 0.042, "rz": 0.052, "oz": 0.022},
	], 20)

	for side in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.102, -0.04, 0.0)
		_hips.add_child(leg)
		_add_mesh(leg, thigh_mesh, Vector3(0.0, -0.21, 0.0), mat_pants)

		var knee := Node3D.new()
		knee.position = Vector3(0.0, -0.43, 0.0)
		leg.add_child(knee)
		_add_mesh(knee, shin_mesh, Vector3(0.0, -0.20, 0.0), mat_pants)
		# Sculpted leather Oxford shoe + stacked heel
		_add_mesh(knee, shoe_mesh, Vector3(0.0, -0.44, -0.02), mat_shoe)
		_add_box(knee, Vector3(0.0, -0.432, 0.045), Vector3(0.068, 0.022, 0.058), mat_shoe)

		if side < 0.0:
			_leg_l = leg
			_knee_l = knee
		else:
			_leg_r = leg
			_knee_r = knee

	# Sculpted Tailored Waistcoat Torso (smooth athletic V-taper!)
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.06, 0.0)
	_hips.add_child(_torso)

	var torso_mesh := ProMeshGen.make_elliptical_loft([
		{"y": 0.00, "rx": 0.162, "rz": 0.106},
		{"y": 0.11, "rx": 0.156, "rz": 0.104, "oz": -0.004},
		{"y": 0.24, "rx": 0.184, "rz": 0.122, "oz": -0.010},
		{"y": 0.37, "rx": 0.210, "rz": 0.126, "oz": -0.008},
		{"y": 0.46, "rx": 0.215, "rz": 0.112, "oz": 0.0},
		{"y": 0.51, "rx": 0.140, "rz": 0.088, "oz": 0.006},
	], 28)
	_add_mesh(_torso, torso_mesh, Vector3.ZERO, mat_vest)

	# Crisp white dress-shirt V-plastron & tailored standing collar
	var shirt_v := ProMeshGen.make_elliptical_loft([
		{"y": 0.29, "rx": 0.022, "rz": 0.015, "oz": -0.118},
		{"y": 0.38, "rx": 0.064, "rz": 0.028, "oz": -0.116},
		{"y": 0.48, "rx": 0.095, "rz": 0.045, "oz": -0.086},
		{"y": 0.525, "rx": 0.072, "rz": 0.068, "oz": -0.012},
	], 20)
	_add_mesh(_torso, shirt_v, Vector3.ZERO, mat_shirt)

	# Sculpted waistcoat lapels + silk pocket square + brass buttons
	for s_lap in [-1.0, 1.0]:
		var lapel := _add_box(_torso, Vector3(s_lap * 0.056, 0.38, -0.120), Vector3(0.036, 0.21, 0.018), mat_vest)
		lapel.rotation_degrees = Vector3(-4.0, s_lap * 14.0, -s_lap * 18.0)
	# Silk pocket square on left chest
	var hanky := _add_box(_torso, Vector3(-0.098, 0.34, -0.118), Vector3(0.048, 0.018, 0.010), mat_tie)
	hanky.rotation_degrees = Vector3(0.0, -18.0, 8.0)
	# Windsor tie knot & blade
	_add_mesh(_torso, ProMeshGen.make_lathe([
		Vector2(0.002, -0.022), Vector2(0.016, -0.006), Vector2(0.022, 0.016), Vector2(0.002, 0.022)
	], 14), Vector3(0.0, 0.465, -0.106), mat_tie)
	var tie_blade := _add_box(_torso, Vector3(0.0, 0.365, -0.126), Vector3(0.036, 0.165, 0.010), mat_tie)
	tie_blade.rotation_degrees.x = -5.0
	# 4 polished brass vest buttons
	for bi in range(4):
		_add_sphere(_torso, Vector3(0.0, 0.07 + float(bi) * 0.058, -0.116 - float(bi) * 0.003), 0.0085, mat_gold)

	# Sculpted Neck & Anatomically Contoured Head
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.53, 0.0)
	_torso.add_child(_head)

	# Tapered neck
	var neck_mesh := ProMeshGen.make_tapered_limb(0.095, 0.048, 0.050, 0.058, 18)
	_add_mesh(_head, neck_mesh, Vector3(0.0, 0.04, 0.0), mat_skin)

	# Anatomically contoured head (chin -> jawline -> cheeks -> temples -> crown!)
	var head_loft := ProMeshGen.make_elliptical_loft([
		{"y": 0.068, "rx": 0.036, "rz": 0.046, "oz": -0.034},  # Sculpted chin
		{"y": 0.095, "rx": 0.068, "rz": 0.076, "oz": -0.018},  # Jawline
		{"y": 0.132, "rx": 0.088, "rz": 0.096, "oz": -0.008},  # Cheekbones
		{"y": 0.172, "rx": 0.094, "rz": 0.104, "oz": 0.000},   # Brow & temples
		{"y": 0.215, "rx": 0.092, "rz": 0.105, "oz": 0.008},   # Forehead / cranium
		{"y": 0.252, "rx": 0.076, "rz": 0.088, "oz": 0.010},   # Upper crown
		{"y": 0.274, "rx": 0.036, "rz": 0.044, "oz": 0.008},   # Top
	], 28)
	_add_mesh(_head, head_loft, Vector3.ZERO, mat_skin)

	# Sculpted Ears (angled slightly back)
	for es in [-1.0, 1.0]:
		var ear := _add_sphere(_head, Vector3(es * 0.094, 0.155, 0.008), 0.022, mat_skin)
		ear.scale = Vector3(0.45, 1.15, 0.78)
		ear.rotation_degrees.y = es * -18.0

	# Sculpted Nose bridge + tip + nostrils
	var nose_mesh := ProMeshGen.make_elliptical_loft([
		{"y": -0.020, "rx": 0.014, "rz": 0.015, "oz": -0.008},
		{"y": -0.005, "rx": 0.013, "rz": 0.016, "oz": -0.006},
		{"y": 0.024, "rx": 0.008, "rz": 0.010, "oz": 0.004},
	], 14)
	_add_mesh(_head, nose_mesh, Vector3(0.0, 0.150, -0.098), mat_skin)

	# Sculpted Lips / Mouth
	var mouth := _add_sphere(_head, Vector3(0.0, 0.108, -0.086), 0.018, mat_skin_lip)
	mouth.scale = Vector3(1.35, 0.38, 0.55)

	# Detailed Glossy Eyes (sclera + colored iris + pupil + brow ridge!)
	for es in [-1.0, 1.0]:
		var ex: float = es * 0.035
		_add_sphere(_head, Vector3(ex, 0.168, -0.088), 0.0145, mat_eye_w)
		_add_sphere(_head, Vector3(ex, 0.168, -0.098), 0.0088, mat_iris)
		_add_sphere(_head, Vector3(ex, 0.168, -0.103), 0.0052, mat_eye)
		# Expressive angled eyebrow
		var brow := _add_box(_head, Vector3(ex, 0.190, -0.094), Vector3(0.032, 0.0075, 0.012), mat_hair)
		brow.rotation_degrees.z = es * (-10.0 if has_goatee else -4.0)

	# Sculpted Slicked-Back Tournament Hair (multi-volume silhouette!)
	var hair_crown := ProMeshGen.make_elliptical_loft([
		{"y": 0.158, "rx": 0.096, "rz": 0.094, "oz": 0.022},
		{"y": 0.205, "rx": 0.102, "rz": 0.112, "oz": 0.016},
		{"y": 0.248, "rx": 0.094, "rz": 0.106, "oz": 0.014},
		{"y": 0.282, "rx": 0.062, "rz": 0.074, "oz": 0.012},
		{"y": 0.295, "rx": 0.022, "rz": 0.028, "oz": 0.010},
	], 24)
	_add_mesh(_head, hair_crown, Vector3.ZERO, mat_hair)
	# Swept front quiff / side-part volume
	var quiff := _add_sphere(_head, Vector3(-0.018, 0.246, -0.056), 0.052, mat_hair)
	quiff.scale = Vector3(1.45, 0.58, 0.92)
	quiff.rotation_degrees = Vector3(-16.0, 12.0, -8.0)

	# Rival hustler goatee / sharp chin beard for clear visual distinction!
	if has_goatee:
		var beard := ProMeshGen.make_elliptical_loft([
			{"y": 0.064, "rx": 0.036, "rz": 0.044, "oz": -0.037},
			{"y": 0.092, "rx": 0.052, "rz": 0.042, "oz": -0.044},
			{"y": 0.112, "rx": 0.038, "rz": 0.022, "oz": -0.068},
		], 18)
		_add_mesh(_head, beard, Vector3.ZERO, mat_hair)

	# Sculpted Rolled-Sleeve Arms & Articulated Hands
	var upper_arm_mesh := ProMeshGen.make_tapered_limb(0.27, 0.060, 0.054, 0.048, 18)
	var forearm_mesh := ProMeshGen.make_tapered_limb(0.24, 0.046, 0.042, 0.031, 18)
	var cuff_mesh := ProMeshGen.make_lathe([
		Vector2(0.048, -0.032), Vector2(0.055, -0.022), Vector2(0.054, 0.022), Vector2(0.048, 0.032)
	], 18)
	var palm_mesh := ProMeshGen.make_elliptical_loft([
		{"y": -0.058, "rx": 0.032, "rz": 0.014},
		{"y": -0.024, "rx": 0.036, "rz": 0.016},
		{"y": 0.004, "rx": 0.028, "rz": 0.015},
	], 16)
	var finger_mesh := ProMeshGen.make_tapered_limb(0.042, 0.0075, 0.0068, 0.0052, 10)

	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.228, 0.44, 0.0)
		_torso.add_child(shoulder)
		# Shoulder cap
		_add_sphere(shoulder, Vector3.ZERO, 0.058, mat_shirt)
		_add_mesh(shoulder, upper_arm_mesh, Vector3(0.0, -0.145, 0.0), mat_shirt)

		var elbow := Node3D.new()
		elbow.position = Vector3(0.0, -0.29, 0.0)
		shoulder.add_child(elbow)
		# Rolled shirt sleeve cuff + tapered muscular forearm
		_add_mesh(elbow, cuff_mesh, Vector3(0.0, -0.022, 0.0), mat_shirt)
		_add_mesh(elbow, forearm_mesh, Vector3(0.0, -0.145, 0.0), mat_skin)

		# Sculpted Hand with curved fingers
		var hand := Node3D.new()
		hand.position = Vector3(0.0, -0.268, 0.0)
		elbow.add_child(hand)
		_add_mesh(hand, palm_mesh, Vector3.ZERO, mat_skin)
		for fi in range(4):
			var fx: float = -0.022 + float(fi) * 0.0145
			var f_len_sc: float = 1.05 if (fi == 1 or fi == 2) else 0.88
			var fmi := _add_mesh(hand, finger_mesh, Vector3(fx, -0.072, -0.008), mat_skin, Vector3(18.0, 0.0, 0.0))
			fmi.scale.y = f_len_sc
		var thumb := _add_mesh(hand, finger_mesh, Vector3(-side * 0.036, -0.036, -0.016), mat_skin, Vector3(22.0, 0.0, side * 38.0))
		thumb.scale = Vector3(1.15, 0.82, 1.15)

		if side < 0.0:
			_shoulder_l = shoulder
			_elbow_l = elbow
		else:
			_shoulder_r = shoulder
			_elbow_r = elbow

	# Resting personal luxury cue stick held upright by right side
	_idle_cue = Node3D.new()
	_idle_cue.position = Vector3(0.32, 0.0, -0.08)
	_body_root.add_child(_idle_cue)
	var mat_ebony := _make_mat(Color(0.08, 0.045, 0.035), 0.16, 0.05)
	mat_ebony.clearcoat_enabled = true
	var mat_maple := StandardMaterial3D.new()
	mat_maple.albedo_texture = ProMeshGen.get_maple_wood_texture()
	mat_maple.roughness = 0.22
	mat_maple.clearcoat_enabled = true
	var mat_tip := _make_mat(Color(0.18, 0.48, 0.78), 0.85)
	_add_cyl(_idle_cue, Vector3(0.0, 0.38, 0.0), 0.012, 0.016, 0.76, mat_ebony)
	_add_cyl(_idle_cue, Vector3(0.0, 0.765, 0.0), 0.0122, 0.0124, 0.024, mat_gold)
	_add_cyl(_idle_cue, Vector3(0.0, 1.12, 0.0), 0.0065, 0.012, 0.70, mat_maple)
	_add_cyl(_idle_cue, Vector3(0.0, 1.475, 0.0), 0.0063, 0.0065, 0.012, mat_tip)

	# Hand-held combat cue attached to right forearm for Brawl mode swings!
	_combat_cue = Node3D.new()
	_combat_cue.position = Vector3(0.0, -0.31, -0.02)
	_combat_cue.rotation_degrees = Vector3(88.0, 0.0, 0.0)
	_combat_cue.visible = false
	_elbow_r.add_child(_combat_cue)
	_add_cyl(_combat_cue, Vector3(0.0, 0.14, 0.0), 0.012, 0.016, 0.56, mat_ebony)
	_add_cyl(_combat_cue, Vector3(0.0, 0.43, 0.0), 0.0122, 0.0124, 0.024, mat_gold)
	_add_cyl(_combat_cue, Vector3(0.0, 0.78, 0.0), 0.0065, 0.012, 0.68, mat_maple)
	_add_cyl(_combat_cue, Vector3(0.0, 1.125, 0.0), 0.0063, 0.0065, 0.012, mat_tip)

	# 3D Vape Mod held in right hand (visible to other players in LAN & Orbit 3D!)
	_vape_mod = Node3D.new()
	_vape_mod.position = Vector3(-0.015, -0.31, -0.025)
	_vape_mod.rotation_degrees = Vector3(72.0, 0.0, 14.0)
	_vape_mod.visible = false
	_elbow_r.add_child(_vape_mod)

	var mat_vbody := _make_mat(Color(0.08, 0.10, 0.14), 0.22, 0.85)
	var mat_vtip := _make_mat(Color(0.04, 0.04, 0.06), 0.30, 0.10)
	_vape_juice_mat = StandardMaterial3D.new()
	_vape_juice_mat.albedo_color = Color(0.24, 0.92, 1.0, 0.80)
	_vape_juice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vape_juice_mat.emission_enabled = true
	_vape_juice_mat.emission = Color(0.24, 0.92, 1.0)
	_vape_juice_mat.emission_energy_multiplier = 0.8

	_vape_led_mat = StandardMaterial3D.new()
	_vape_led_mat.albedo_color = Color(0.24, 0.92, 1.0)
	_vape_led_mat.emission_enabled = true
	_vape_led_mat.emission = Color(0.24, 0.92, 1.0)
	_vape_led_mat.emission_energy_multiplier = 4.2

	_add_box(_vape_mod, Vector3(0.0, 0.0, 0.0), Vector3(0.028, 0.098, 0.018), mat_vbody)
	_add_box(_vape_mod, Vector3(0.0, 0.064, 0.0), Vector3(0.024, 0.028, 0.015), _vape_juice_mat)
	_add_cyl(_vape_mod, Vector3(0.0, 0.088, 0.0), 0.006, 0.009, 0.024, mat_vtip)
	_add_box(_vape_mod, Vector3(0.0, 0.014, -0.010), Vector3(0.010, 0.032, 0.004), _vape_led_mat)

	# Orbiting golden comic dizzy stars above head when stunned/knocked down
	_dizzy_stars = Node3D.new()
	_dizzy_stars.position = Vector3(0.0, 0.36, 0.0)
	_dizzy_stars.visible = false
	_head.add_child(_dizzy_stars)
	for si in range(3):
		var ang: float = float(si) * TAU / 3.0
		var star := Label3D.new()
		star.text = "★"
		star.font_size = 54
		star.pixel_size = 0.0022
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.modulate = Color(1.0, 0.88, 0.18)
		star.outline_size = 8
		star.position = Vector3(cos(ang) * 0.17, 0.0, sin(ang) * 0.17)
		_dizzy_stars.add_child(star)

func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 18
	sm.rings = 12
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_capsule(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

# --- PUBLIC CONTROL API ---

func teleport_to(pos: Vector2, look_at_pt: Vector2 = Vector2.ZERO) -> void:
	world_pos = _push_outside_table(pos)
	_waypoints.clear()
	var d := look_at_pt - world_pos
	if d.length() > 0.05:
		facing_yaw = atan2(-d.x, -d.y)
	position = Vector3(world_pos.x, FLOOR_Y + world_y_offset, world_pos.y)
	rotation.y = facing_yaw

func walk_to(target_pos: Vector2) -> void:
	var clean_target := _push_outside_table(target_pos)
	_waypoints = _build_perimeter_path(world_pos, clean_target)
	if _waypoints.is_empty():
		anim_state = AnimState.IDLE
	else:
		anim_state = AnimState.WALK

func is_walking() -> bool:
	return anim_state == AnimState.WALK and not _waypoints.is_empty()

func set_idle_watching(target_3d: Vector3) -> void:
	if network_controlled:
		return
	_look_target = target_3d
	if anim_state != AnimState.WALK:
		anim_state = AnimState.IDLE

func apply_network_pose(pos: Vector2, yaw: float, walking: bool, in_stance: bool, cue_pos: Vector2, aim_dir: Vector2, power_01: float, jump_y: float = 0.0, sprinting: bool = false) -> void:
	network_controlled = true
	_waypoints.clear()
	_net_jump_y = maxf(0.0, jump_y)
	_net_sprinting = sprinting
	if anim_state == AnimState.STRIKE or anim_state == AnimState.SWING or anim_state == AnimState.STUNNED or anim_state == AnimState.KO:
		return
	if in_stance:
		set_aiming_pose(cue_pos, aim_dir, power_01)
		_net_target_pos = world_pos
		_net_target_yaw = facing_yaw
		_net_walking = false
	else:
		_net_target_pos = _push_outside_table(pos)
		_net_target_yaw = yaw
		_net_walking = walking or world_pos.distance_to(_net_target_pos) > 0.08
		anim_state = AnimState.WALK if _net_walking else AnimState.IDLE

func set_aiming_pose(cue_pos: Vector2, aim_dir: Vector2, power_01: float) -> void:
	anim_state = AnimState.AIM
	_aim_cue_pos = cue_pos
	_aim_dir = aim_dir.normalized()
	_aim_power = power_01
	# Position character neatly behind cue ball along -aim_dir (pushed outside table)
	var desired := _push_outside_table(cue_pos - _aim_dir * 0.92)
	world_pos = world_pos.lerp(desired, 0.25)
	facing_yaw = lerp_angle(facing_yaw, atan2(-_aim_dir.x, -_aim_dir.y), 0.25)
	_look_target = Vector3(cue_pos.x + _aim_dir.x * 0.5, PoolConstants.BALL_RADIUS, cue_pos.y + _aim_dir.y * 0.5)

func trigger_strike() -> void:
	anim_state = AnimState.STRIKE
	_strike_timer = 0.45

func trigger_celebrate() -> void:
	_celebrate_timer = 1.4

func trigger_cue_swing(target_pos: Vector2) -> void:
	if anim_state == AnimState.KO or anim_state == AnimState.STUNNED:
		return
	var d := target_pos - world_pos
	if d.length() > 0.05:
		facing_yaw = atan2(-d.x, -d.y)
	_waypoints.clear()
	anim_state = AnimState.SWING
	_swing_timer = 0.42

func apply_hit(knock_dir: Vector2, stun_dur: float = 1.15) -> void:
	if anim_state == AnimState.KO:
		return
	_waypoints.clear()
	anim_state = AnimState.STUNNED
	_stun_timer = maxf(_stun_timer, stun_dur)
	_knock_vel = knock_dir.normalized() * 3.2

func trigger_knockdown(knock_dir: Vector2, duration: float = 3.1) -> void:
	_waypoints.clear()
	anim_state = AnimState.KO
	_stun_timer = duration
	_knock_vel = knock_dir.normalized() * 4.4

func trigger_ko() -> void:
	_waypoints.clear()
	anim_state = AnimState.KO
	_stun_timer = 999.0

func reset_brawl_state() -> void:
	_stun_timer = 0.0
	_swing_timer = 0.0
	_knock_vel = Vector2.ZERO
	_ko_blend = 0.0
	anim_state = AnimState.IDLE

func is_stunned_or_ko() -> bool:
	return anim_state == AnimState.STUNNED or anim_state == AnimState.KO

func _process(delta: float) -> void:
	_anim_time += delta
	if _celebrate_timer > 0.0:
		_celebrate_timer = maxf(0.0, _celebrate_timer - delta)

	# Knockback impulse slide (clamped outside table & inside walls)
	if _knock_vel.length_squared() > 0.001:
		world_pos = _push_outside_table(world_pos + _knock_vel * delta)
		_knock_vel = _knock_vel.lerp(Vector2.ZERO, clampf(delta * 8.5, 0.0, 1.0))

	# 1. Movement & State Timers
	if anim_state == AnimState.KO:
		_ko_blend = lerpf(_ko_blend, 1.0, clampf(delta * 7.0, 0.0, 1.0))
		_stun_timer -= delta
		if _stun_timer <= 0.0:
			anim_state = AnimState.IDLE
	else:
		_ko_blend = lerpf(_ko_blend, 0.0, clampf(delta * 7.5, 0.0, 1.0))

	if anim_state == AnimState.STUNNED:
		_stun_timer -= delta
		if _stun_timer <= 0.0:
			anim_state = AnimState.IDLE
	elif anim_state == AnimState.SWING:
		_swing_timer -= delta
		if _swing_timer <= 0.0:
			anim_state = AnimState.IDLE
	elif network_controlled and anim_state != AnimState.STRIKE:
		var net_w: float = clampf(delta * 14.0, 0.0, 1.0)
		world_y_offset = lerpf(world_y_offset, _net_jump_y, net_w)
		if anim_state != AnimState.AIM:
			var dist_net: float = world_pos.distance_to(_net_target_pos)
			world_pos = world_pos.lerp(_net_target_pos, net_w)
			facing_yaw = lerp_angle(facing_yaw, _net_target_yaw, net_w)
			if _net_walking or dist_net > 0.05:
				anim_state = AnimState.WALK
				_walk_cycle += delta * (11.5 if _net_sprinting else 6.8)
			else:
				anim_state = AnimState.IDLE
	elif anim_state == AnimState.WALK:
		if _waypoints.is_empty():
			anim_state = AnimState.IDLE
		else:
			var next_wp := _waypoints[0]
			var diff := next_wp - world_pos
			var dist := diff.length()
			var step_d: float = WALK_SPEED * (1.62 if brawl_armed else 1.0) * delta
			if dist <= step_d + 0.02:
				world_pos = next_wp
				_waypoints.pop_front()
				if _waypoints.is_empty():
					anim_state = AnimState.IDLE
			else:
				var move_dir := diff / dist
				world_pos += move_dir * step_d
				var target_yaw := atan2(-move_dir.x, -move_dir.y)
				facing_yaw = lerp_angle(facing_yaw, target_yaw, clampf(delta * 10.5, 0.0, 1.0))
			_walk_cycle += delta * (10.5 if brawl_armed else 6.8)
	elif anim_state == AnimState.IDLE:
		var to_look := Vector2(_look_target.x, _look_target.z) - world_pos
		if to_look.length() > 0.1:
			var desired_yaw := atan2(-to_look.x, -to_look.y)
			facing_yaw = lerp_angle(facing_yaw, desired_yaw, clampf(delta * 4.5, 0.0, 1.0))
	elif anim_state == AnimState.STRIKE:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			anim_state = AnimState.IDLE

	if _vape_timer > 0.0:
		_vape_timer = maxf(0.0, _vape_timer - delta)
		var vp: float = 1.0 - (_vape_timer / 1.55)
		if vp < 0.22:
			_vape_blend = ease(vp / 0.22, -2.0)
		elif vp < 0.58:
			_vape_blend = 1.0
		else:
			_vape_blend = 1.0 - ease((vp - 0.58) / 0.42, 1.8)
		if _vape_led_mat:
			_vape_led_mat.emission_energy_multiplier = 5.5 if (vp >= 0.20 and vp <= 0.58) else 1.5
	else:
		_vape_blend = 0.0

	position = Vector3(world_pos.x, FLOOR_Y + world_y_offset, world_pos.y)
	rotation.y = facing_yaw
	_body_root.rotation.x = _ko_blend * 1.48
	_body_root.position.y = _ko_blend * 0.12

	# Dizzy stars orbit when stunned or knocked out
	_dizzy_stars.visible = (anim_state == AnimState.STUNNED or anim_state == AnimState.KO)
	if _dizzy_stars.visible:
		_dizzy_stars.rotation.y += delta * 5.2

	# 2. Procedural Skeletal Pose Animation
	var target_lean: float = 1.0 if (anim_state == AnimState.AIM or anim_state == AnimState.STRIKE) else 0.0
	_lean_blend = lerpf(_lean_blend, target_lean, clampf(delta * 6.5, 0.0, 1.0))

	# Cue stick & Vape visibility
	var is_vaping_now: bool = _vape_timer > 0.0 and _lean_blend < 0.25 and anim_state != AnimState.KO and anim_state != AnimState.STUNNED and anim_state != AnimState.SWING
	if _vape_mod:
		_vape_mod.visible = is_vaping_now
	var show_combat: bool = brawl_armed and not is_vaping_now and _lean_blend < 0.25 and anim_state != AnimState.KO
	_combat_cue.visible = show_combat
	_idle_cue.visible = (not show_combat) and (not is_vaping_now) and (_lean_blend < 0.25) and (anim_state != AnimState.KO)

	var breath: float = sin(_anim_time * 2.1) * 0.012
	var walk_bob: float = absf(sin(_walk_cycle)) * 0.032 if anim_state == AnimState.WALK else 0.0

	_hips.position.y = lerpf(0.90 + walk_bob, 0.80, _lean_blend)

	# Legs animation
	if anim_state == AnimState.WALK:
		var swing: float = sin(_walk_cycle) * 0.42
		_leg_l.rotation = Vector3(swing, 0.0, 0.0)
		_leg_r.rotation = Vector3(-swing, 0.0, 0.0)
		_knee_l.rotation.x = maxf(0.0, -swing * 0.65)
		_knee_r.rotation.x = maxf(0.0, swing * 0.65)
	else:
		var stance_l := Vector3(0.22 * _lean_blend, 0.0, 0.08 * _lean_blend)
		var stance_r := Vector3(-0.26 * _lean_blend, 0.0, -0.10 * _lean_blend)
		_leg_l.rotation = _leg_l.rotation.lerp(stance_l, clampf(delta * 7.0, 0.0, 1.0))
		_leg_r.rotation = _leg_r.rotation.lerp(stance_r, clampf(delta * 7.0, 0.0, 1.0))
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, 0.24 * _lean_blend, clampf(delta * 7.0, 0.0, 1.0))
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, 0.14 * _lean_blend, clampf(delta * 7.0, 0.0, 1.0))

	if anim_state == AnimState.STUNNED:
		# Wobbly dizzy torso sway!
		_torso.rotation = Vector3(0.24 + sin(_anim_time * 11.0) * 0.12, sin(_anim_time * 7.5) * 0.22, cos(_anim_time * 9.0) * 0.16)
		_head.rotation = Vector3(-0.2, sin(_anim_time * 13.0) * 0.35, cos(_anim_time * 10.0) * 0.22)
		_shoulder_l.rotation = Vector3(0.75, 0.2, 0.45)
		_elbow_l.rotation = Vector3(1.1, 0.0, 0.0)
		_shoulder_r.rotation = Vector3(0.75, -0.2, -0.45)
		_elbow_r.rotation = Vector3(1.1, 0.0, 0.0)
		return

	if anim_state == AnimState.SWING:
		var p: float = 1.0 - clampf(_swing_timer / 0.42, 0.0, 1.0)
		# Wind-up -> snappy horizontal whack -> follow-through!
		var torso_twist: float = lerpf(-0.65, 0.82, ease(p, -2.0))
		_torso.rotation = Vector3(-0.18, torso_twist, 0.0)
		_head.rotation = Vector3(0.15, -torso_twist * 0.6, 0.0)
		_shoulder_r.rotation = Vector3(1.35, lerpf(-0.95, 1.15, ease(p, -2.2)), -0.35)
		_elbow_r.rotation = Vector3(0.45, 0.0, 0.0)
		_shoulder_l.rotation = Vector3(0.45, 0.2, 0.35)
		_elbow_l.rotation = Vector3(0.85, 0.0, 0.0)
		return

	_torso.rotation.x = lerpf(breath, -0.78, _lean_blend)
	_torso.rotation.y = lerpf(0.0, -0.26, _lean_blend)
	_torso.rotation.z = lerpf(_torso.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	_head.rotation.x = lerpf(-0.14 + breath * 0.5, 0.64, _lean_blend)
	_head.rotation.y = lerpf(sin(_anim_time * 0.7) * 0.08, 0.24, _lean_blend)
	_head.rotation.z = lerpf(_head.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))

	if anim_state == AnimState.WALK:
		var a_sw: float = sin(_walk_cycle) * 0.34
		_shoulder_l.rotation = Vector3(-a_sw, 0.0, 0.06)
		_elbow_l.rotation = Vector3(0.28, 0.0, 0.0)
		if show_combat:
			_shoulder_r.rotation = Vector3(0.75 + a_sw * 0.25, -0.15, -0.18)
			_elbow_r.rotation = Vector3(0.85, 0.0, 0.0)
		else:
			_shoulder_r.rotation = Vector3(a_sw * 0.4 + 0.18, 0.0, -0.06)
			_elbow_r.rotation = Vector3(0.55, 0.0, 0.0)
	elif _lean_blend > 0.05:
		var l_sh := Vector3(1.42, -0.22, -0.12)
		var l_el := Vector3(0.22, 0.0, 0.0)
		var stroke_pull: float = _aim_power * 0.48
		if anim_state == AnimState.STRIKE:
			stroke_pull = -0.35 * clampf(_strike_timer / 0.45, 0.0, 1.0)
		var r_sh := Vector3(0.52 - stroke_pull, 0.12, -0.18)
		var r_el := Vector3(1.18 + stroke_pull * 0.55, 0.0, 0.0)

		_shoulder_l.rotation = _shoulder_l.rotation.lerp(l_sh, clampf(delta * 9.0, 0.0, 1.0))
		_elbow_l.rotation = _elbow_l.rotation.lerp(l_el, clampf(delta * 9.0, 0.0, 1.0))
		_shoulder_r.rotation = _shoulder_r.rotation.lerp(r_sh, clampf(delta * 12.0, 0.0, 1.0))
		_elbow_r.rotation = _elbow_r.rotation.lerp(r_el, clampf(delta * 12.0, 0.0, 1.0))
	else:
		var celeb: float = sin(_anim_time * 10.0) * 0.25 if _celebrate_timer > 0.0 else 0.0
		_shoulder_l.rotation = _shoulder_l.rotation.lerp(Vector3(0.06 + celeb, 0.0, 0.08), clampf(delta * 6.0, 0.0, 1.0))
		_elbow_l.rotation = _elbow_l.rotation.lerp(Vector3(0.24 + absf(celeb) * 0.8, 0.0, 0.0), clampf(delta * 6.0, 0.0, 1.0))
		if show_combat:
			_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.65, -0.15, -0.14), clampf(delta * 6.0, 0.0, 1.0))
			_elbow_r.rotation = _elbow_r.rotation.lerp(Vector3(0.92, 0.0, 0.0), clampf(delta * 6.0, 0.0, 1.0))
		else:
			_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.24, 0.0, -0.10), clampf(delta * 6.0, 0.0, 1.0))
			_elbow_r.rotation = _elbow_r.rotation.lerp(Vector3(0.62, 0.0, 0.0), clampf(delta * 6.0, 0.0, 1.0))

	# Overlay smooth right-arm-to-mouth vape pose when vaping!
	if is_vaping_now and _vape_blend > 0.01:
		var v_sh := Vector3(1.18, 0.36, -0.22)
		var v_el := Vector3(1.68, 0.0, 0.25)
		_shoulder_r.rotation = _shoulder_r.rotation.lerp(v_sh, _vape_blend)
		_elbow_r.rotation = _elbow_r.rotation.lerp(v_el, _vape_blend)
		# Slight upward chin tilt during exhale!
		var exhale_tilt: float = 0.22 if (_vape_timer < 0.65) else -0.05
		_head.rotation.x = lerpf(_head.rotation.x, exhale_tilt, _vape_blend * 0.75)

func trigger_vape(led_color: Color) -> void:
	_vape_timer = 1.55
	if _vape_led_mat:
		_vape_led_mat.albedo_color = led_color
		_vape_led_mat.emission = led_color
	if _vape_juice_mat:
		_vape_juice_mat.albedo_color = Color(led_color.r, led_color.g, led_color.b, 0.80)
		_vape_juice_mat.emission = led_color

func get_mouth_world_pos() -> Vector3:
	if _head != null:
		return _head.to_global(Vector3(0.0, 0.11, -0.14))
	return Vector3(world_pos.x, FLOOR_Y + world_y_offset + 1.54, world_pos.y)

func get_pelvis_world_pos() -> Vector3:
	if _hips != null:
		return _hips.to_global(Vector3(0.0, -0.02, -0.16))
	return Vector3(world_pos.x, FLOOR_Y + world_y_offset + 0.88, world_pos.y)

func get_look_forward_3d() -> Vector3:
	return (-global_transform.basis.z).normalized()

# --- TABLE-PERIMETER PATHFINDING ---

func _push_outside_table(p: Vector2) -> Vector2:
	# Allow walking freely through the open WC doorway (+X > 3.55) into the Restroom!
	var out := p
	if p.x > 3.55:
		out.x = clampf(p.x, -3.45, PoolRoom3D.WC_MAX_X - 0.50)
		out.y = clampf(p.y, -PoolRoom3D.WC_HALF_Z + 0.38, PoolRoom3D.WC_HALF_Z - 0.38)
	else:
		out = Vector2(clampf(p.x, -3.45, 3.60), clampf(p.y, -2.65, 2.65))
	if absf(out.x) < TABLE_CLEAR_X and absf(out.y) < TABLE_CLEAR_Z:
		var dx: float = TABLE_CLEAR_X - absf(out.x)
		var dz: float = TABLE_CLEAR_Z - absf(out.y)
		if dx < dz:
			out.x = TABLE_CLEAR_X * (1.0 if out.x >= 0.0 else -1.0)
		else:
			out.y = TABLE_CLEAR_Z * (1.0 if out.y >= 0.0 else -1.0)
	return out

func _segment_hits_table(a: Vector2, b: Vector2) -> bool:
	# Sample 12 points along segment to check intersection with table exclusion rect
	for i in range(1, 12):
		var t: float = float(i) / 12.0
		var pt := a.lerp(b, t)
		if absf(pt.x) < TABLE_CLEAR_X - 0.05 and absf(pt.y) < TABLE_CLEAR_Z - 0.05:
			return true
	return false

func _build_perimeter_path(start: Vector2, goal: Vector2) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if start.distance_to(goal) < 0.08:
		return pts
	if not _segment_hits_table(start, goal):
		pts.append(goal)
		return pts

	# Route smoothly around the 4 outer corners of the pool table (pick shortest clean route!)
	var cx: float = TABLE_CLEAR_X + 0.22
	var cz: float = TABLE_CLEAR_Z + 0.22
	var corners: Array[Vector2] = [
		Vector2(-cx, -cz),
		Vector2(cx, -cz),
		Vector2(cx, cz),
		Vector2(-cx, cz),
	]

	# Try 1-corner routes first
	var best_path: Array[Vector2] = []
	var best_len: float = 999.0
	for c in corners:
		if not _segment_hits_table(start, c) and not _segment_hits_table(c, goal):
			var d: float = start.distance_to(c) + c.distance_to(goal)
			if d < best_len:
				best_len = d
				best_path = [c, goal]
	if not best_path.is_empty():
		return best_path

	# Try 2-adjacent-corner routes (opposite side of table!)
	for i in range(4):
		var c1: Vector2 = corners[i]
		for step_dir in [-1, 1]:
			var c2: Vector2 = corners[(i + step_dir + 4) % 4]
			if not _segment_hits_table(start, c1) and not _segment_hits_table(c2, goal):
				var d: float = start.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(goal)
				if d < best_len:
					best_len = d
					best_path = [c1, c2, goal]
	if not best_path.is_empty():
		return best_path

	pts.append(goal)
	return pts
