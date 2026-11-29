class_name FirstPersonHands3D
extends Node3D

## High-Craft Anatomically Sculpted 3D First-Person Billiards Hands
## Features smooth elliptical palms, 2-segment articulated fingers with knuckles & nails,
## tapered forearms, tailored shirt cuffs with gold cufflinks, luxury chronograph watch,
## and camera-relative Brawl mode melee cue & held 3D pool ball.

var _aim_root: Node3D
var _bridge_hand: Node3D
var _grip_hand: Node3D
var _place_hand: Node3D
var _brawl_root: Node3D
var _brawl_cue_pivot: Node3D
var _brawl_left_hand: Node3D
var _brawl_held_ball: MeshInstance3D
var _chalk_root: Node3D
var _chalk_cue_pivot: Node3D
var _chalk_hand_pivot: Node3D
var _vape_root: Node3D
var _vape_pivot: Node3D
var _vape_led_mat: StandardMaterial3D
var _vape_juice_mat: StandardMaterial3D

var _striking: bool = false
var _strike_t: float = 0.0
var _strike_start_z: float = 0.68
var _grip_base_z: float = 0.66

var _brawl_swing_t: float = 0.0
var _brawl_blocking: bool = false
var _brawl_block_blend: float = 0.0
var _brawl_bob: float = 0.0
var _brawl_throw_t: float = 0.0
var _chalk_anim_t: float = 0.0
var _vape_anim_t: float = 0.0
var _vape_exhale_emitted: bool = false

func _ready() -> void:
	_build_hands()
	visible = false

func _make_mat(col: Color, rough: float = 0.54, metal: float = 0.0, fabric: bool = false) -> StandardMaterial3D:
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

func _add_articulated_finger(parent: Node3D, base_pos: Vector3, base_rot_deg: Vector3, prox_len: float, dist_len: float, base_r: float, bend_deg: float, mat_skin: Material, mat_nail: Material) -> void:
	var f_root := Node3D.new()
	f_root.position = base_pos
	f_root.rotation_degrees = base_rot_deg
	parent.add_child(f_root)

	# Knuckle joint sphere
	var kn := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = base_r * 1.08
	ks.height = base_r * 2.16
	ks.radial_segments = 12; ks.rings = 8
	kn.mesh = ks; kn.material_override = mat_skin
	f_root.add_child(kn)

	# Proximal phalanx along -Z
	var prox := ProMeshGen.make_tapered_limb(prox_len, base_r * 0.88, base_r * 0.94, base_r * 1.0, 12)
	_add_mesh(f_root, prox, Vector3(0.0, 0.0, -prox_len * 0.5), mat_skin, Vector3(90.0, 0.0, 0.0))

	# Middle / distal joint angled downward along bend_deg
	var mid_joint := Node3D.new()
	mid_joint.position = Vector3(0.0, 0.0, -prox_len)
	mid_joint.rotation_degrees = Vector3(-bend_deg, 0.0, 0.0)
	f_root.add_child(mid_joint)

	var dist := ProMeshGen.make_tapered_limb(dist_len, base_r * 0.66, base_r * 0.78, base_r * 0.86, 12)
	_add_mesh(mid_joint, dist, Vector3(0.0, 0.0, -dist_len * 0.5), mat_skin, Vector3(90.0, 0.0, 0.0))

	# Subtle glossy fingernail plate on tip
	var nail := MeshInstance3D.new()
	var nbox := BoxMesh.new()
	nbox.size = Vector3(base_r * 1.15, 0.0028, dist_len * 0.36)
	nail.mesh = nbox
	nail.position = Vector3(0.0, base_r * 0.64, -dist_len * 0.82)
	nail.material_override = mat_nail
	mid_joint.add_child(nail)

func _build_hands() -> void:
	var mat_skin := _make_mat(Color(0.89, 0.72, 0.58), 0.50)
	var mat_skin_warm := _make_mat(Color(0.83, 0.65, 0.51), 0.54)
	var mat_nail := _make_mat(Color(0.96, 0.86, 0.80), 0.20)
	mat_nail.clearcoat_enabled = true
	mat_nail.clearcoat = 0.65
	var mat_cuff := _make_mat(Color(0.96, 0.95, 0.92), 0.78, 0.0, true)
	var mat_leather := _make_mat(Color(0.14, 0.08, 0.05), 0.36, 0.05)
	var mat_gold := _make_mat(Color(0.86, 0.70, 0.30), 0.20, 0.92)
	var mat_dial := StandardMaterial3D.new()
	mat_dial.albedo_texture = ProMeshGen.get_watch_dial_texture()
	mat_dial.roughness = 0.08
	mat_dial.clearcoat_enabled = true
	mat_dial.clearcoat = 1.0

	var forearm_mesh := ProMeshGen.make_tapered_limb(0.26, 0.044, 0.039, 0.029, 20)
	var cuff_mesh := ProMeshGen.make_elliptical_loft([
		{"y": 0.0, "rx": 0.042, "rz": 0.036},
		{"y": 0.03, "rx": 0.046, "rz": 0.040},
		{"y": 0.14, "rx": 0.052, "rz": 0.046},
	], 20)
	var bridge_palm_mesh := ProMeshGen.make_elliptical_loft([
		{"y": 0.000, "rx": 0.030, "rz": 0.017},
		{"y": 0.028, "rx": 0.038, "rz": 0.018},
		{"y": 0.064, "rx": 0.040, "rz": 0.015},
		{"y": 0.082, "rx": 0.034, "rz": 0.011},
	], 20)

	_aim_root = Node3D.new()
	add_child(_aim_root)

	# ==========================================================
	# 1. LEFT BRIDGE HAND (Pro Tripod Bridge resting on felt/rail)
	# ==========================================================
	_bridge_hand = Node3D.new()
	_aim_root.add_child(_bridge_hand)

	# Smooth arched palm bridging left of the cue shaft
	_add_mesh(_bridge_hand, bridge_palm_mesh, Vector3(-0.024, 0.028, 0.052), mat_skin, Vector3(-76.0, -14.0, -16.0))

	# Tapered muscular forearm + Luxury Chronograph Watch + Tailored Shirt Cuff with Gold Cufflink!
	var l_forearm := Node3D.new()
	l_forearm.position = Vector3(-0.044, 0.036, 0.068)
	l_forearm.rotation_degrees = Vector3(13.0, -24.0, 0.0)
	_bridge_hand.add_child(l_forearm)

	_add_mesh(l_forearm, forearm_mesh, Vector3(0.0, 0.0, 0.135), mat_skin, Vector3(-90.0, 0.0, 0.0))
	# Luxury leather strap + gold case + detailed dial face!
	var strap := ProMeshGen.make_elliptical_loft([
		{"y": -0.011, "rx": 0.035, "rz": 0.028},
		{"y": 0.011, "rx": 0.035, "rz": 0.028},
	], 20)
	_add_mesh(l_forearm, strap, Vector3(0.0, 0.0, 0.042), mat_leather, Vector3(90.0, 0.0, 0.0))
	_add_cyl(l_forearm, Vector3(0.0, 0.026, 0.042), 0.019, 0.020, 0.009, mat_gold)
	_add_cyl(l_forearm, Vector3(0.0, 0.031, 0.042), 0.0165, 0.0165, 0.002, mat_dial)
	_add_cyl(l_forearm, Vector3(0.021, 0.026, 0.042), 0.0035, 0.0035, 0.005, mat_gold, Vector3(0, 0, 90))
	# Crisp tailored shirt cuff + gold cufflink
	_add_mesh(l_forearm, cuff_mesh, Vector3(0.0, 0.0, 0.22), mat_cuff, Vector3(90.0, 0.0, 0.0))
	_add_cyl(l_forearm, Vector3(-0.046, -0.004, 0.245), 0.0055, 0.0055, 0.006, mat_gold, Vector3(0, 0, 90))

	# 4 Articulated 2-segment fingers arching gracefully to touch the felt around the cue shaft!
	_add_articulated_finger(_bridge_hand, Vector3(0.012, 0.034, -0.022), Vector3(-24.0, 12.0, 10.0), 0.036, 0.032, 0.0092, 42.0, mat_skin, mat_nail)
	_add_articulated_finger(_bridge_hand, Vector3(-0.014, 0.032, -0.028), Vector3(-22.0, -4.0, -4.0), 0.040, 0.034, 0.0094, 40.0, mat_skin, mat_nail)
	_add_articulated_finger(_bridge_hand, Vector3(-0.037, 0.028, -0.022), Vector3(-20.0, -22.0, -12.0), 0.036, 0.030, 0.0086, 38.0, mat_skin, mat_nail)
	_add_articulated_finger(_bridge_hand, Vector3(-0.056, 0.022, -0.008), Vector3(-18.0, -38.0, -18.0), 0.028, 0.024, 0.0078, 34.0, mat_skin, mat_nail)

	# Curved Thumb tucked neatly up against the left of the cue shaft forming the pro V-cradle!
	_add_articulated_finger(_bridge_hand, Vector3(-0.012, 0.024, 0.008), Vector3(16.0, 20.0, 26.0), 0.028, 0.024, 0.0102, 22.0, mat_skin_warm, mat_nail)

	# ==========================================================
	# 2. RIGHT GRIP HAND (Curled naturally around cue wrap!)
	# ==========================================================
	_grip_hand = Node3D.new()
	_aim_root.add_child(_grip_hand)

	var grip_palm := ProMeshGen.make_elliptical_loft([
		{"y": -0.038, "rx": 0.018, "rz": 0.038},
		{"y": 0.000, "rx": 0.022, "rz": 0.042},
		{"y": 0.034, "rx": 0.017, "rz": 0.036},
	], 18)
	_add_mesh(_grip_hand, grip_palm, Vector3(0.024, -0.004, 0.006), mat_skin, Vector3(0.0, 0.0, 12.0))

	# 4 Articulated curled fingers gripping underside & side of cue butt
	for fi in range(4):
		var fz: float = -0.025 + float(fi) * 0.017
		_add_articulated_finger(_grip_hand, Vector3(0.016, -0.024, fz), Vector3(0.0, 90.0, -12.0), 0.030, 0.024, 0.0086, 72.0, mat_skin, mat_nail)
	# Thumb resting securely across top-left of cue
	_add_articulated_finger(_grip_hand, Vector3(0.016, 0.020, 0.008), Vector3(-10.0, 22.0, -16.0), 0.026, 0.022, 0.010, 32.0, mat_skin_warm, mat_nail)

	var r_forearm := Node3D.new()
	r_forearm.position = Vector3(0.042, -0.016, 0.045)
	r_forearm.rotation_degrees = Vector3(-28.0, 18.0, -14.0)
	_grip_hand.add_child(r_forearm)
	_add_mesh(r_forearm, forearm_mesh, Vector3(0.0, -0.10, 0.08), mat_skin, Vector3(-135.0, 0.0, 0.0))
	_add_mesh(r_forearm, cuff_mesh, Vector3(0.0, -0.20, 0.16), mat_cuff, Vector3(45.0, 0.0, 0.0))

	# ==========================================================
	# 3. BALL-IN-HAND PLACEMENT HAND
	# ==========================================================
	_place_hand = Node3D.new()
	_place_hand.visible = false
	add_child(_place_hand)

	_add_mesh(_place_hand, bridge_palm_mesh, Vector3(0.0, 0.056, 0.042), mat_skin, Vector3(-80.0, 0.0, 0.0))
	for fi in range(4):
		var fx: float = -0.024 + float(fi) * 0.016
		_add_articulated_finger(_place_hand, Vector3(fx, 0.052, -0.020), Vector3(-35.0, 0.0, 0.0), 0.032, 0.026, 0.0085, 36.0, mat_skin, mat_nail)
	_add_articulated_finger(_place_hand, Vector3(-0.032, 0.044, 0.008), Vector3(-32.0, -34.0, 0.0), 0.026, 0.022, 0.0095, 28.0, mat_skin_warm, mat_nail)
	var p_arm := Node3D.new()
	p_arm.position = Vector3(0.01, 0.068, 0.055)
	p_arm.rotation_degrees = Vector3(24.0, 8.0, 0.0)
	_place_hand.add_child(p_arm)
	_add_mesh(p_arm, forearm_mesh, Vector3(0.0, 0.0, 0.135), mat_skin, Vector3(-90.0, 0.0, 0.0))
	_add_mesh(p_arm, cuff_mesh, Vector3(0.0, 0.0, 0.22), mat_cuff, Vector3(90.0, 0.0, 0.0))

	# ==========================================================
	# 4. FIRST-PERSON BRAWL MELEE CUE & HELD 3D POOL BALL
	# ==========================================================
	_brawl_root = Node3D.new()
	_brawl_root.visible = false
	add_child(_brawl_root)

	_brawl_cue_pivot = Node3D.new()
	_brawl_cue_pivot.position = Vector3(0.28, -0.24, -0.42)
	_brawl_root.add_child(_brawl_cue_pivot)

	var mat_ebony := _make_mat(Color(0.07, 0.04, 0.03), 0.14, 0.05)
	mat_ebony.clearcoat_enabled = true
	var mat_maple := StandardMaterial3D.new()
	mat_maple.albedo_texture = ProMeshGen.get_maple_wood_texture()
	mat_maple.roughness = 0.20
	mat_maple.clearcoat_enabled = true
	var mat_tip := _make_mat(Color(0.18, 0.48, 0.78), 0.85)

	var cue_holder := Node3D.new()
	cue_holder.rotation_degrees = Vector3(-52.0, 14.0, 12.0)
	_brawl_cue_pivot.add_child(cue_holder)
	_add_cyl(cue_holder, Vector3(0.0, -0.14, 0.0), 0.014, 0.016, 0.44, mat_ebony)
	_add_cyl(cue_holder, Vector3(0.0, 0.09, 0.0), 0.013, 0.014, 0.025, mat_gold)
	_add_cyl(cue_holder, Vector3(0.0, 0.44, 0.0), 0.0068, 0.012, 0.68, mat_maple)
	_add_cyl(cue_holder, Vector3(0.0, 0.785, 0.0), 0.0064, 0.0068, 0.015, mat_tip)

	# Sculpted right fist + forearm gripping melee cue
	_add_mesh(cue_holder, grip_palm, Vector3(0.016, -0.02, 0.005), mat_skin, Vector3(0, 90, 0))
	for fi in range(4):
		_add_articulated_finger(cue_holder, Vector3(0.014, -0.042 + float(fi) * 0.016, 0.012), Vector3(0, 25, 0), 0.026, 0.022, 0.0085, 78.0, mat_skin, mat_nail)
	_add_mesh(cue_holder, forearm_mesh, Vector3(0.055, -0.16, 0.085), mat_skin, Vector3(32, 0, -18))
	_add_mesh(cue_holder, cuff_mesh, Vector3(0.105, -0.27, 0.155), mat_cuff, Vector3(32, 0, -18))

	# Sculpted left hand + watch (holds picked-up pool ball or raises to block!)
	_brawl_left_hand = Node3D.new()
	_brawl_left_hand.position = Vector3(-0.30, -0.32, -0.40)
	_brawl_root.add_child(_brawl_left_hand)
	_add_mesh(_brawl_left_hand, bridge_palm_mesh, Vector3(0.0, -0.005, 0.04), mat_skin, Vector3(-86.0, 0.0, 0.0))
	for fi in range(4):
		var fx: float = -0.024 + float(fi) * 0.016
		_add_articulated_finger(_brawl_left_hand, Vector3(fx, 0.004, -0.028), Vector3(12.0, 0.0, 0.0), 0.030, 0.024, 0.0085, -32.0, mat_skin, mat_nail)
	_add_mesh(_brawl_left_hand, forearm_mesh, Vector3(-0.055, -0.075, 0.13), mat_skin, Vector3(-72, -16, 0))
	_add_mesh(_brawl_left_hand, strap, Vector3(-0.022, -0.025, 0.055), mat_leather, Vector3(72, -16, 0))
	_add_cyl(_brawl_left_hand, Vector3(-0.022, 0.002, 0.055), 0.018, 0.018, 0.008, mat_gold)
	_add_cyl(_brawl_left_hand, Vector3(-0.022, 0.007, 0.055), 0.0155, 0.0155, 0.002, mat_dial)
	_add_mesh(_brawl_left_hand, cuff_mesh, Vector3(-0.105, -0.145, 0.24), mat_cuff, Vector3(72, -16, 0))

	# Real 3D pool ball cradled in the left hand when picked up to throw!
	_brawl_held_ball = MeshInstance3D.new()
	var bsph := SphereMesh.new()
	bsph.radius = PoolConstants.BALL_RADIUS * 1.15
	bsph.height = PoolConstants.BALL_DIAMETER * 1.15
	bsph.radial_segments = 28
	bsph.rings = 18
	_brawl_held_ball.mesh = bsph
	_brawl_held_ball.position = Vector3(0.008, 0.044, -0.024)
	_brawl_held_ball.visible = false
	_brawl_left_hand.add_child(_brawl_held_ball)

	# ==========================================================
	# 5. FIRST-PERSON CUE CHALKING RIG (Rubbing blue chalk cube on tip!)
	# ==========================================================
	_chalk_root = Node3D.new()
	_chalk_root.visible = false
	add_child(_chalk_root)

	_chalk_cue_pivot = Node3D.new()
	_chalk_cue_pivot.position = Vector3(0.04, -0.14, -0.44)
	_chalk_cue_pivot.rotation_degrees = Vector3(18.0, -10.0, 26.0)
	_chalk_root.add_child(_chalk_cue_pivot)

	var mat_ferrule := _make_mat(Color(0.96, 0.95, 0.90), 0.14, 0.04)
	var mat_chalk_blue := _make_mat(Color(0.14, 0.48, 0.88), 0.88)
	var mat_chalk_paper := _make_mat(Color(0.10, 0.24, 0.56), 0.72)

	# Tapered maple shaft rising toward camera center, ivory ferrule & blue leather tip at y=0
	_add_cyl(_chalk_cue_pivot, Vector3(0.0, -0.22, 0.0), 0.0068, 0.0108, 0.40, mat_maple)
	_add_cyl(_chalk_cue_pivot, Vector3(0.0, -0.012, 0.0), 0.0065, 0.0068, 0.024, mat_ferrule)
	_add_cyl(_chalk_cue_pivot, Vector3(0.0, 0.004, 0.0), 0.0062, 0.0065, 0.010, mat_tip)

	# Right hand supporting shaft lower down
	_add_mesh(_chalk_cue_pivot, grip_palm, Vector3(0.018, -0.16, 0.004), mat_skin, Vector3(0, 90, 0))
	for fi in range(4):
		_add_articulated_finger(_chalk_cue_pivot, Vector3(0.014, -0.18 + float(fi) * 0.015, 0.010), Vector3(0, 22, 0), 0.026, 0.022, 0.0085, 76.0, mat_skin, mat_nail)
	_add_mesh(_chalk_cue_pivot, forearm_mesh, Vector3(0.055, -0.30, 0.075), mat_skin, Vector3(26, 0, -18))

	# Left hand holding classic square blue Master chalk cube over the tip!
	_chalk_hand_pivot = Node3D.new()
	_chalk_hand_pivot.position = Vector3(-0.02, -0.08, -0.42)
	_chalk_root.add_child(_chalk_hand_pivot)

	var cube_outer := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.028, 0.026, 0.028)
	cube_outer.mesh = cbox
	cube_outer.position = Vector3(0.042, 0.012, -0.010)
	cube_outer.material_override = mat_chalk_paper
	_chalk_hand_pivot.add_child(cube_outer)

	var chalk_face := MeshInstance3D.new()
	var cfbox := BoxMesh.new()
	cfbox.size = Vector3(0.025, 0.006, 0.025)
	chalk_face.mesh = cfbox
	chalk_face.position = Vector3(0.042, -0.002, -0.010)
	chalk_face.material_override = mat_chalk_blue
	_chalk_hand_pivot.add_child(chalk_face)

	_add_mesh(_chalk_hand_pivot, bridge_palm_mesh, Vector3(-0.028, 0.016, 0.028), mat_skin, Vector3(-72.0, 24.0, -16.0))
	_add_articulated_finger(_chalk_hand_pivot, Vector3(0.012, 0.022, -0.008), Vector3(-16.0, 48.0, 8.0), 0.028, 0.024, 0.0086, 46.0, mat_skin, mat_nail)
	_add_articulated_finger(_chalk_hand_pivot, Vector3(0.008, 0.012, 0.008), Vector3(-10.0, 56.0, 12.0), 0.028, 0.024, 0.0086, 52.0, mat_skin, mat_nail)
	_add_articulated_finger(_chalk_hand_pivot, Vector3(0.016, 0.006, -0.022), Vector3(12.0, 35.0, 24.0), 0.024, 0.020, 0.0094, 34.0, mat_skin_warm, mat_nail)
	_add_mesh(_chalk_hand_pivot, forearm_mesh, Vector3(-0.10, -0.06, 0.13), mat_skin, Vector3(-68, -28, 0))
	_add_mesh(_chalk_hand_pivot, cuff_mesh, Vector3(-0.16, -0.12, 0.22), mat_cuff, Vector3(68, -28, 0))

	# ==========================================================
	# 6. FIRST-PERSON 3D VAPE POD / MOD RIG (Button [V]!)
	# ==========================================================
	_vape_root = Node3D.new()
	_vape_root.visible = false
	add_child(_vape_root)

	_vape_pivot = Node3D.new()
	_vape_pivot.position = Vector3(0.18, -0.26, -0.34)
	_vape_root.add_child(_vape_pivot)

	var mat_vape_body := _make_mat(Color(0.10, 0.12, 0.16), 0.22, 0.85)
	mat_vape_body.clearcoat_enabled = true
	var mat_vape_chrome := _make_mat(Color(0.76, 0.80, 0.86), 0.14, 0.94)
	var mat_vape_tip := _make_mat(Color(0.05, 0.05, 0.07), 0.30, 0.12)

	_vape_juice_mat = StandardMaterial3D.new()
	_vape_juice_mat.albedo_color = Color(0.20, 0.86, 0.96, 0.72)
	_vape_juice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vape_juice_mat.roughness = 0.08
	_vape_juice_mat.emission_enabled = true
	_vape_juice_mat.emission = Color(0.18, 0.76, 0.95)
	_vape_juice_mat.emission_energy_multiplier = 0.65

	_vape_led_mat = StandardMaterial3D.new()
	_vape_led_mat.albedo_color = Color(0.22, 0.92, 1.0)
	_vape_led_mat.emission_enabled = true
	_vape_led_mat.emission = Color(0.22, 0.92, 1.0)
	_vape_led_mat.emission_energy_multiplier = 2.8

	# Sleek metallic vape mod body
	var v_body := BoxMesh.new()
	v_body.size = Vector3(0.026, 0.095, 0.016)
	_add_mesh(_vape_pivot, v_body, Vector3(0.0, 0.0, 0.0), mat_vape_body)

	# Chrome accent collar
	var v_collar := BoxMesh.new()
	v_collar.size = Vector3(0.028, 0.008, 0.018)
	_add_mesh(_vape_pivot, v_collar, Vector3(0.0, 0.049, 0.0), mat_vape_chrome)

	# Translucent illuminated e-liquid cartridge tank
	var v_tank := BoxMesh.new()
	v_tank.size = Vector3(0.023, 0.026, 0.014)
	_add_mesh(_vape_pivot, v_tank, Vector3(0.0, 0.064, 0.0), _vape_juice_mat)

	# Ergonomic tapered mouthpiece drip-tip
	_add_cyl(_vape_pivot, Vector3(0.0, 0.088, 0.0), 0.0055, 0.0082, 0.024, mat_vape_tip)

	# Glowing OLED / RGB status strip on front facing player
	var v_led := BoxMesh.new()
	v_led.size = Vector3(0.008, 0.028, 0.002)
	_add_mesh(_vape_pivot, v_led, Vector3(0.0, 0.012, 0.0086), _vape_led_mat)

	# Metallic fire button
	_add_cyl(_vape_pivot, Vector3(0.0, 0.034, 0.0088), 0.0036, 0.0036, 0.003, mat_vape_chrome, Vector3(90, 0, 0))

	# Sculpted right hand gripping the vape mod!
	_add_mesh(_vape_pivot, grip_palm, Vector3(0.022, -0.016, 0.006), mat_skin, Vector3(0, 90, 0))
	for fi in range(4):
		_add_articulated_finger(_vape_pivot, Vector3(0.018, -0.036 + float(fi) * 0.015, 0.010), Vector3(0, 28, 0), 0.024, 0.020, 0.0082, 74.0, mat_skin, mat_nail)
	_add_articulated_finger(_vape_pivot, Vector3(0.014, 0.016, 0.014), Vector3(-8.0, 12.0, -18.0), 0.024, 0.020, 0.0094, 24.0, mat_skin_warm, mat_nail)
	_add_mesh(_vape_pivot, forearm_mesh, Vector3(0.065, -0.145, 0.090), mat_skin, Vector3(28, 0, -22))
	_add_mesh(_vape_pivot, cuff_mesh, Vector3(0.115, -0.255, 0.165), mat_cuff, Vector3(28, 0, -22))

func _add_cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 18
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

# --- PUBLIC API ---

func update_aim_hands(cue_ball_pos: Vector2, aim_dir: Vector2, power_01: float, english_xy: Vector2) -> void:
	if _striking:
		return
	visible = true
	_aim_root.visible = true
	_place_hand.visible = false
	_brawl_root.visible = false

	var dir := aim_dir.normalized()
	var right := Vector2(-dir.y, dir.x)
	var r: float = PoolConstants.BALL_RADIUS

	var tip_side_off: Vector2 = right * (english_xy.x * r * 0.55)
	var tip_vert_off: float = english_xy.y * r * 0.52

	_aim_root.position = Vector3(cue_ball_pos.x + tip_side_off.x, 0.0, cue_ball_pos.y + tip_side_off.y)
	_aim_root.rotation.y = atan2(-dir.x, -dir.y)

	var bridge_dist: float = 0.23
	var bridge_world := cue_ball_pos - dir * bridge_dist
	var on_rail: bool = absf(bridge_world.x) > PoolConstants.HALF_L - 0.02 or absf(bridge_world.y) > PoolConstants.HALF_W - 0.02
	var bridge_y: float = PoolConstants.RAIL_HEIGHT if on_rail else 0.002
	_bridge_hand.position = Vector3(0.0, bridge_y, bridge_dist)

	var elev_rad := deg_to_rad(4.2)
	var pullback: float = power_01 * 0.34
	var grip_z: float = _grip_base_z + pullback
	var grip_y: float = r + tip_vert_off + sin(elev_rad) * grip_z
	_grip_hand.position = Vector3(0.0, grip_y, grip_z)
	_grip_hand.rotation.x = elev_rad

func update_ball_in_hand(cue_ball_pos: Vector2, viewer_pos: Vector2) -> void:
	visible = true
	_aim_root.visible = false
	_place_hand.visible = true
	_brawl_root.visible = false
	var from_viewer := cue_ball_pos - viewer_pos
	var yaw: float = atan2(-from_viewer.x, -from_viewer.y) if from_viewer.length() > 0.05 else 0.0
	_place_hand.position = Vector3(cue_ball_pos.x, PoolConstants.BALL_RADIUS * 0.85, cue_ball_pos.y)
	_place_hand.rotation.y = yaw

func update_brawl_view(cam_xform: Transform3D, is_moving: bool, is_blocking: bool, is_sprinting: bool = false) -> void:
	if _striking or _chalk_anim_t > 0.0 or _vape_anim_t > 0.0:
		return
	visible = true
	_aim_root.visible = false
	_place_hand.visible = false
	_chalk_root.visible = false
	_vape_root.visible = false
	_brawl_root.visible = true
	_brawl_blocking = is_blocking
	_brawl_root.global_transform = cam_xform
	if is_moving:
		_brawl_bob += 0.28 if is_sprinting else 0.16

func trigger_chalk_animation() -> void:
	_chalk_anim_t = 0.85

func is_chalking() -> bool:
	return _chalk_anim_t > 0.0

func update_chalk_view(cam_xform: Transform3D) -> void:
	if _chalk_anim_t <= 0.0:
		return
	visible = true
	_aim_root.visible = false
	_place_hand.visible = false
	_brawl_root.visible = false
	_vape_root.visible = false
	_chalk_root.visible = true
	_chalk_root.global_transform = cam_xform

func trigger_vape_animation(led_color: Color = Color(0.22, 0.92, 1.0)) -> void:
	_vape_anim_t = 1.45
	_vape_exhale_emitted = false
	if _vape_led_mat:
		_vape_led_mat.albedo_color = led_color
		_vape_led_mat.emission = led_color
	if _vape_juice_mat:
		_vape_juice_mat.albedo_color = Color(led_color.r, led_color.g, led_color.b, 0.72)
		_vape_juice_mat.emission = led_color

func is_vaping() -> bool:
	return _vape_anim_t > 0.0

func consume_vape_exhale_ready() -> bool:
	# Returns true once right when inhale finishes and player exhales cloud!
	if _vape_anim_t > 0.0 and _vape_anim_t <= 0.65 and not _vape_exhale_emitted:
		_vape_exhale_emitted = true
		return true
	return false

func update_vape_view(cam_xform: Transform3D) -> void:
	if _vape_anim_t <= 0.0:
		return
	visible = true
	_aim_root.visible = false
	_place_hand.visible = false
	_brawl_root.visible = false
	_chalk_root.visible = false
	_vape_root.visible = true
	_vape_root.global_transform = cam_xform

func get_chalk_tip_world_pos() -> Vector3:
	if _chalk_cue_pivot and _chalk_root.visible:
		return _chalk_cue_pivot.global_position
	return global_position

func trigger_brawl_swing() -> void:
	_brawl_swing_t = 0.34

func set_held_brawl_ball(ball_id: int) -> void:
	if _brawl_held_ball == null:
		return
	if ball_id >= 0:
		_brawl_held_ball.visible = true
		_brawl_held_ball.material_override = BallTextureGen.get_ball_material(ball_id)
	else:
		_brawl_held_ball.visible = false

func trigger_brawl_throw() -> void:
	_brawl_throw_t = 0.28

func hide_all() -> void:
	if not _striking and _chalk_anim_t <= 0.0 and _vape_anim_t <= 0.0:
		visible = false
		_brawl_root.visible = false
		_chalk_root.visible = false
		_vape_root.visible = false

func trigger_strike_animation(power_01: float) -> void:
	_striking = true
	_strike_t = 0.0
	_strike_start_z = _grip_base_z + power_01 * 0.34

func _process(delta: float) -> void:
	if _chalk_anim_t > 0.0:
		_chalk_anim_t = maxf(0.0, _chalk_anim_t - delta)
		var p: float = 1.0 - (_chalk_anim_t / 0.85)
		var raise: float = sin(clampf(p * 1.15, 0.0, 1.0) * PI)
		var rub_x: float = sin(p * TAU * 4.5) * 0.018
		var rub_z: float = cos(p * TAU * 4.5) * 0.014
		var twist: float = sin(p * TAU * 4.5) * 0.38
		_chalk_cue_pivot.position = Vector3(0.05, lerpf(-0.28, -0.13, clampf(raise * 1.6, 0.0, 1.0)), -0.44)
		_chalk_cue_pivot.rotation_degrees = Vector3(18.0, -10.0 + sin(p * TAU * 2.0) * 8.0, 26.0)
		_chalk_hand_pivot.position = Vector3(-0.002 + rub_x, lerpf(-0.22, -0.105, clampf(raise * 1.6, 0.0, 1.0)) + absf(rub_x) * 0.25, -0.43 + rub_z)
		_chalk_hand_pivot.rotation = Vector3(0.08, twist, -0.12 + rub_x * 4.0)
		if _chalk_anim_t <= 0.0:
			_chalk_root.visible = false
			if not _striking and not _brawl_root.visible and not _aim_root.visible and not _place_hand.visible and not _vape_root.visible:
				visible = false

	if _vape_anim_t > 0.0:
		_vape_anim_t = maxf(0.0, _vape_anim_t - delta)
		var p: float = 1.0 - (_vape_anim_t / 1.45)
		var raise: float = 0.0
		var inhaling: bool = false
		if p < 0.24:
			# Smooth lift to mouth
			raise = ease(p / 0.24, -2.0)
		elif p < 0.56:
			# Holding at mouth taking a deep drag!
			raise = 1.0
			inhaling = true
		else:
			# Lowering smoothly while exhaling huge cloud
			raise = 1.0 - ease((p - 0.56) / 0.44, 1.8)
		var jitter_x: float = sin(p * 34.0) * 0.002 if inhaling else 0.0
		var pos_down := Vector3(0.22, -0.34, -0.34)
		var pos_up := Vector3(0.03 + jitter_x, -0.105, -0.22)
		_vape_pivot.position = pos_down.lerp(pos_up, raise)
		var rot_down := Vector3(-12.0, -18.0, 14.0)
		var rot_up := Vector3(16.0, -12.0, 22.0)
		_vape_pivot.rotation_degrees = rot_down.lerp(rot_up, raise)
		if _vape_led_mat:
			_vape_led_mat.emission_energy_multiplier = 5.5 if inhaling else 1.4
		if _vape_anim_t <= 0.0:
			_vape_root.visible = false
			if not _striking and not _brawl_root.visible and not _aim_root.visible and not _place_hand.visible and not _chalk_root.visible:
				visible = false

	if _brawl_root.visible:
		_brawl_block_blend = lerpf(_brawl_block_blend, 1.0 if _brawl_blocking else 0.0, clampf(delta * 14.0, 0.0, 1.0))
		var bob_y: float = sin(_brawl_bob) * 0.012
		var bob_x: float = cos(_brawl_bob * 0.5) * 0.008

		var base_pos := Vector3(0.28 + bob_x, -0.24 + bob_y, -0.42)
		var base_rot := Vector3.ZERO
		if _brawl_block_blend > 0.01:
			base_pos = base_pos.lerp(Vector3(0.06, -0.10, -0.40), _brawl_block_blend)
			base_rot = base_rot.lerp(Vector3(0.15, 0.35, 1.18), _brawl_block_blend)

		if _brawl_swing_t > 0.0:
			_brawl_swing_t = maxf(0.0, _brawl_swing_t - delta)
			var p: float = 1.0 - (_brawl_swing_t / 0.34)
			var arc: float = sin(p * PI)
			base_pos += Vector3(-arc * 0.58, arc * 0.08, -arc * 0.18)
			base_rot += Vector3(-arc * 0.35, arc * 1.65, arc * 0.72)

		_brawl_cue_pivot.position = base_pos
		_brawl_cue_pivot.rotation = base_rot

		var lh_pos := Vector3(-0.30 - bob_x, -0.32 + bob_y, -0.40)
		if _brawl_held_ball and _brawl_held_ball.visible:
			lh_pos = Vector3(-0.22 - bob_x, -0.18 + bob_y, -0.44)
			_brawl_held_ball.rotation.y += delta * 1.4
		if _brawl_block_blend > 0.01:
			lh_pos = lh_pos.lerp(Vector3(-0.18, -0.14, -0.42), _brawl_block_blend)
		if _brawl_throw_t > 0.0:
			_brawl_throw_t = maxf(0.0, _brawl_throw_t - delta)
			var tp: float = sin((1.0 - _brawl_throw_t / 0.28) * PI)
			lh_pos += Vector3(tp * 0.16, tp * 0.18, -tp * 0.26)
		_brawl_left_hand.position = lh_pos

	if not _striking:
		return
	_strike_t += delta * 14.0
	var elev_rad := deg_to_rad(4.2)
	if _strike_t < 1.0:
		var z: float = lerpf(_strike_start_z, _grip_base_z - 0.08, _strike_t)
		_grip_hand.position.z = z
		_grip_hand.position.y = PoolConstants.BALL_RADIUS + sin(elev_rad) * z
	elif _strike_t < 2.4:
		pass
	else:
		_striking = false
		visible = false
