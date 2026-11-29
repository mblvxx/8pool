class_name ChineseTiger3D
extends Node3D

## Procedural Articulated 3D Imperial Chinese Tiger + Chinese Billiards Hall Decor
## Patrols around the 9-foot table, tracks rolling balls, roars & swipes a paw at the rails,
## purrs & grants Tiger Blessing when petted ([V]), and brings glowing red-gold Chinese lanterns!

const FLOOR_Y: float = -0.78
const TIGER_SPEED: float = 1.45
const CLEAR_X: float = 1.92
const CLEAR_Z: float = 1.24

enum TigerState {
	PROWL = 0,
	IDLE = 1,
	ROAR_SWIPE = 2,
	PURR = 3,
}

var world_pos: Vector2 = Vector2(2.05, 1.32)
var facing_yaw: float = 0.0
var state: int = TigerState.IDLE
var network_controlled: bool = false

var _waypoints: Array[Vector2] = []
var _net_target_pos: Vector2 = Vector2(2.05, 1.32)
var _net_target_yaw: float = 0.0
var _anim_t: float = 0.0
var _walk_phase: float = 0.0
var _state_timer: float = 0.0
var _patrol_pause: float = 1.2
var _look_target: Vector3 = Vector3.ZERO

var _tiger_root: Node3D
var _body_pivot: Node3D
var _head_pivot: Node3D
var _jaw_pivot: Node3D
var _tail_pivot: Node3D
var _tail_tip: Node3D
var _leg_fl: Node3D
var _leg_fr: Node3D
var _leg_bl: Node3D
var _leg_br: Node3D
var _decor_root: Node3D
var _lanterns: Array[Node3D] = []

static var _cached_fur_tex: ImageTexture = null

func _ready() -> void:
	_build_tiger()
	_build_chinese_decor()
	_tiger_root.position = Vector3(world_pos.x, FLOOR_Y, world_pos.y)
	_tiger_root.rotation.y = facing_yaw
	visible = false

static func _get_tiger_fur_texture() -> ImageTexture:
	if _cached_fur_tex != null:
		return _cached_fur_tex
	var w: int = 256
	var h: int = 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8888
	var orange := Color(0.92, 0.48, 0.10)
	var deep_orange := Color(0.76, 0.34, 0.06)
	var stripe_col := Color(0.08, 0.06, 0.05)
	for y in range(h):
		var fy: float = float(y) / float(h)
		for x in range(w):
			var fx: float = float(x) / float(w)
			var base: Color = orange.lerp(deep_orange, sin(fy * PI) * 0.4)
			# Bold organic tiger stripes across body length
			var wave: float = sin(fx * TAU * 9.0 + sin(fy * TAU * 2.5) * 1.45)
			var stripe_mask: float = smoothstep(0.56, 0.72, wave)
			# Secondary thinner forks
			var wave2: float = sin(fx * TAU * 18.0 - cos(fy * TAU * 3.0) * 1.1)
			stripe_mask = maxf(stripe_mask, smoothstep(0.80, 0.90, wave2) * 0.85)
			var col: Color = base.lerp(stripe_col, stripe_mask)
			var grain: float = rng.randf_range(-0.04, 0.04)
			img.set_pixel(x, y, Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0), 1.0))
	_cached_fur_tex = ImageTexture.create_from_image(img)
	return _cached_fur_tex

func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.0, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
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

func _build_tiger() -> void:
	_tiger_root = Node3D.new()
	add_child(_tiger_root)

	var mat_fur := StandardMaterial3D.new()
	mat_fur.albedo_texture = _get_tiger_fur_texture()
	mat_fur.roughness = 0.76
	mat_fur.uv1_scale = Vector3(2.0, 1.6, 1.0)

	var mat_cream := _make_mat(Color(0.96, 0.91, 0.80), 0.78)
	var mat_black := _make_mat(Color(0.08, 0.07, 0.07), 0.52)
	var mat_nose := _make_mat(Color(0.62, 0.26, 0.24), 0.35)
	var mat_eye := _make_mat(Color(1.0, 0.78, 0.14), 0.12, 0.0, Color(1.0, 0.68, 0.10), 1.35)
	var mat_gold := _make_mat(Color(0.95, 0.76, 0.24), 0.22, 0.92)
	var mat_red := _make_mat(Color(0.76, 0.09, 0.10), 0.45)

	_body_pivot = Node3D.new()
	_body_pivot.position = Vector3(0.0, 0.62, 0.0)
	_tiger_root.add_child(_body_pivot)

	# Muscular sculpted feline torso oriented along -Z (forward)
	var torso_mesh := ProMeshGen.make_elliptical_loft([
		{"y": -0.58, "rx": 0.12, "rz": 0.11},  # Rump
		{"y": -0.36, "rx": 0.21, "rz": 0.22},  # Haunches
		{"y": -0.05, "rx": 0.19, "rz": 0.20},  # Waist
		{"y":  0.28, "rx": 0.24, "rz": 0.26},  # Broad chest / shoulders
		{"y":  0.52, "rx": 0.19, "rz": 0.20},  # Neck base
		{"y":  0.64, "rx": 0.12, "rz": 0.12},
	], 24)
	_add_mesh(_body_pivot, torso_mesh, Vector3.ZERO, mat_fur, Vector3(-90.0, 0.0, 0.0))

	# Cream underside chest & belly
	var belly_mesh := ProMeshGen.make_elliptical_loft([
		{"y": -0.40, "rx": 0.12, "rz": 0.08},
		{"y":  0.00, "rx": 0.15, "rz": 0.11},
		{"y":  0.34, "rx": 0.17, "rz": 0.12},
	], 18)
	_add_mesh(_body_pivot, belly_mesh, Vector3(0.0, -0.15, -0.02), mat_cream, Vector3(-90.0, 0.0, 0.0))

	# Imperial Red & Gold silk collar around the tiger's neck with golden bell!
	var collar := TorusMesh.new()
	collar.inner_radius = 0.175
	collar.outer_radius = 0.215
	collar.rings = 24
	collar.ring_segments = 10
	_add_mesh(_body_pivot, collar, Vector3(0.0, 0.06, -0.46), mat_red, Vector3(72.0, 0.0, 0.0))
	var bell := SphereMesh.new()
	bell.radius = 0.048
	bell.height = 0.096
	_add_mesh(_body_pivot, bell, Vector3(0.0, -0.12, -0.52), mat_gold)

	# 4 Articulated Muscular Legs + White-Tipped Paws
	var upper_leg := ProMeshGen.make_tapered_limb(0.34, 0.088, 0.074, 0.056, 16)
	var lower_leg := ProMeshGen.make_tapered_limb(0.28, 0.054, 0.048, 0.046, 16)
	var paw_sph := SphereMesh.new()
	paw_sph.radius = 0.064
	paw_sph.height = 0.075

	var leg_specs := [
		{"name": "fl", "pos": Vector3(-0.17, -0.06, -0.32)},
		{"name": "fr", "pos": Vector3(0.17, -0.06, -0.32)},
		{"name": "bl", "pos": Vector3(-0.16, -0.04, 0.34)},
		{"name": "br", "pos": Vector3(0.16, -0.04, 0.34)},
	]
	for spec in leg_specs:
		var leg := Node3D.new()
		leg.position = spec["pos"]
		_body_pivot.add_child(leg)
		_add_mesh(leg, upper_leg, Vector3(0.0, -0.16, 0.0), mat_fur)
		_add_mesh(leg, lower_leg, Vector3(0.0, -0.42, -0.02), mat_fur)
		var paw := _add_mesh(leg, paw_sph, Vector3(0.0, -0.54, -0.055), mat_cream)
		paw.scale = Vector3(1.0, 0.72, 1.32)
		match spec["name"]:
			"fl": _leg_fl = leg
			"fr": _leg_fr = leg
			"bl": _leg_bl = leg
			"br": _leg_br = leg

	# Sculpted Fierce Imperial Tiger Head
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.14, -0.56)
	_body_pivot.add_child(_head_pivot)

	var cranium := SphereMesh.new()
	cranium.radius = 0.205
	cranium.height = 0.36
	var head_m := _add_mesh(_head_pivot, cranium, Vector3(0.0, 0.04, -0.08), mat_fur)
	head_m.scale = Vector3(1.08, 0.96, 1.06)

	# Fluffy cream cheek ruffs!
	for side in [-1.0, 1.0]:
		var ruff := SphereMesh.new()
		ruff.radius = 0.115
		ruff.height = 0.18
		var rm := _add_mesh(_head_pivot, ruff, Vector3(side * 0.165, -0.03, -0.07), mat_cream)
		rm.scale = Vector3(0.95, 0.85, 0.80)

	# Upper muzzle & nose bridge
	var snout := SphereMesh.new()
	snout.radius = 0.105
	snout.height = 0.16
	var sm := _add_mesh(_head_pivot, snout, Vector3(0.0, -0.01, -0.24), mat_cream)
	sm.scale = Vector3(1.12, 0.82, 1.15)
	var nose := SphereMesh.new()
	nose.radius = 0.044
	nose.height = 0.056
	_add_mesh(_head_pivot, nose, Vector3(0.0, 0.015, -0.34), mat_nose)

	# Hinged Lower Jaw (opens wide when roaring!)
	_jaw_pivot = Node3D.new()
	_jaw_pivot.position = Vector3(0.0, -0.065, -0.14)
	_head_pivot.add_child(_jaw_pivot)
	var jaw_box := SphereMesh.new()
	jaw_box.radius = 0.082
	jaw_box.height = 0.11
	var jm := _add_mesh(_jaw_pivot, jaw_box, Vector3(0.0, -0.02, -0.10), mat_cream)
	jm.scale = Vector3(1.0, 0.65, 1.25)
	# Fangs!
	var fang := CylinderMesh.new()
	fang.top_radius = 0.010; fang.bottom_radius = 0.002; fang.height = 0.045
	_add_mesh(_head_pivot, fang, Vector3(-0.042, -0.062, -0.28), mat_cream)
	_add_mesh(_head_pivot, fang, Vector3(0.042, -0.062, -0.28), mat_cream)

	# Glowing Amber Eyes + Slit Pupils + Rounded Ears
	var eye_sph := SphereMesh.new()
	eye_sph.radius = 0.028; eye_sph.height = 0.056
	var pupil_sph := SphereMesh.new()
	pupil_sph.radius = 0.015; pupil_sph.height = 0.036
	var ear_sph := SphereMesh.new()
	ear_sph.radius = 0.068; ear_sph.height = 0.11
	for side in [-1.0, 1.0]:
		_add_mesh(_head_pivot, eye_sph, Vector3(side * 0.095, 0.085, -0.225), mat_eye)
		var pup := _add_mesh(_head_pivot, pupil_sph, Vector3(side * 0.098, 0.085, -0.246), mat_black)
		pup.scale = Vector3(0.45, 1.1, 0.6)
		var ear := _add_mesh(_head_pivot, ear_sph, Vector3(side * 0.145, 0.195, -0.04), mat_black)
		ear.scale = Vector3(0.95, 0.95, 0.45)
		var ear_in := _add_mesh(_head_pivot, ear_sph, Vector3(side * 0.145, 0.190, -0.058), mat_cream)
		ear_in.scale = Vector3(0.62, 0.62, 0.30)

	# Whiskers
	var whisk := BoxMesh.new()
	whisk.size = Vector3(0.16, 0.004, 0.004)
	for side in [-1.0, 1.0]:
		for wi in range(3):
			var wmi := _add_mesh(_head_pivot, whisk, Vector3(side * 0.14, -0.025 + float(wi - 1) * 0.018, -0.27), mat_cream)
			wmi.rotation_degrees = Vector3(0.0, side * -18.0, side * float(wi - 1) * 9.0)

	# Articulated Swishing Striped Tail
	_tail_pivot = Node3D.new()
	_tail_pivot.position = Vector3(0.0, 0.06, 0.56)
	_body_pivot.add_child(_tail_pivot)
	var tail_seg1 := ProMeshGen.make_tapered_limb(0.42, 0.042, 0.036, 0.030, 12)
	_add_mesh(_tail_pivot, tail_seg1, Vector3(0.0, -0.05, 0.20), mat_fur, Vector3(76.0, 0.0, 0.0))

	_tail_tip = Node3D.new()
	_tail_tip.position = Vector3(0.0, -0.10, 0.40)
	_tail_pivot.add_child(_tail_tip)
	var tail_seg2 := ProMeshGen.make_tapered_limb(0.36, 0.030, 0.026, 0.024, 12)
	_add_mesh(_tail_tip, tail_seg2, Vector3(0.0, 0.04, 0.16), mat_black, Vector3(112.0, 0.0, 0.0))

func _build_chinese_decor() -> void:
	_decor_root = Node3D.new()
	add_child(_decor_root)

	var mat_silk_red := _make_mat(Color(0.86, 0.10, 0.08), 0.55, 0.0, Color(1.0, 0.22, 0.06), 1.65)
	var mat_gold := _make_mat(Color(0.95, 0.76, 0.22), 0.22, 0.90, Color(0.95, 0.72, 0.18), 0.25)
	var mat_tassel := _make_mat(Color(0.92, 0.14, 0.10), 0.7)
	var mat_cord := _make_mat(Color(0.10, 0.06, 0.04), 0.8)

	# 6 Glowing Imperial Red & Gold Chinese Silk Paper Lanterns suspended around the table!
	var lantern_positions: Array[Vector3] = [
		Vector3(-2.35, 1.55, -1.75),
		Vector3(0.0, 1.62, -1.95),
		Vector3(2.35, 1.55, -1.75),
		Vector3(-2.35, 1.55, 1.75),
		Vector3(0.0, 1.62, 1.95),
		Vector3(2.35, 1.55, 1.75),
	]
	var lantern_body := ProMeshGen.make_elliptical_loft([
		{"y": -0.18, "rx": 0.07, "rz": 0.07},
		{"y": -0.11, "rx": 0.17, "rz": 0.17},
		{"y":  0.00, "rx": 0.21, "rz": 0.21},
		{"y":  0.11, "rx": 0.17, "rz": 0.17},
		{"y":  0.18, "rx": 0.07, "rz": 0.07},
	], 20)
	var cap_cyl := CylinderMesh.new()
	cap_cyl.top_radius = 0.085; cap_cyl.bottom_radius = 0.085; cap_cyl.height = 0.036
	var cord_cyl := CylinderMesh.new()
	cord_cyl.top_radius = 0.006; cord_cyl.bottom_radius = 0.006; cord_cyl.height = 0.95
	var tassel_cyl := CylinderMesh.new()
	tassel_cyl.top_radius = 0.012; tassel_cyl.bottom_radius = 0.028; tassel_cyl.height = 0.20

	for lpos in lantern_positions:
		var pivot := Node3D.new()
		pivot.position = lpos
		_decor_root.add_child(pivot)
		_add_mesh(pivot, cord_cyl, Vector3(0.0, 0.62, 0.0), mat_cord)
		_add_mesh(pivot, lantern_body, Vector3.ZERO, mat_silk_red)
		_add_mesh(pivot, cap_cyl, Vector3(0.0, 0.185, 0.0), mat_gold)
		_add_mesh(pivot, cap_cyl, Vector3(0.0, -0.185, 0.0), mat_gold)
		_add_mesh(pivot, tassel_cyl, Vector3(0.0, -0.31, 0.0), mat_tassel)

		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.42, 0.18)
		light.light_energy = 1.15
		light.omni_range = 3.8
		light.position = Vector3(0.0, -0.05, 0.0)
		pivot.add_child(light)
		_lanterns.append(pivot)

# ==============================================================================
# PUBLIC API
# ==============================================================================

func reset_to_start() -> void:
	world_pos = Vector2(2.05, 1.32)
	facing_yaw = PI * 0.75
	state = TigerState.IDLE
	_waypoints.clear()
	_state_timer = 0.0
	_patrol_pause = 1.0
	_tiger_root.position = Vector3(world_pos.x, FLOOR_Y, world_pos.y)
	_tiger_root.rotation.y = facing_yaw

func set_look_target(target_3d: Vector3) -> void:
	_look_target = target_3d

func trigger_roar_swipe(face_point: Vector2 = Vector2.ZERO) -> void:
	state = TigerState.ROAR_SWIPE
	_state_timer = 1.15
	_waypoints.clear()
	var d := face_point - world_pos
	if d.length() > 0.05:
		facing_yaw = atan2(-d.x, -d.y)

func trigger_purr(face_point: Vector2) -> void:
	state = TigerState.PURR
	_state_timer = 1.25
	_waypoints.clear()
	var d := face_point - world_pos
	if d.length() > 0.05:
		facing_yaw = atan2(-d.x, -d.y)

func serialize_state() -> Dictionary:
	return {
		"x": world_pos.x,
		"z": world_pos.y,
		"yaw": facing_yaw,
		"st": state,
	}

func apply_network_state(d: Dictionary) -> void:
	network_controlled = true
	_net_target_pos = Vector2(float(d.get("x", world_pos.x)), float(d.get("z", world_pos.y)))
	_net_target_yaw = float(d.get("yaw", facing_yaw))
	var new_st: int = int(d.get("st", TigerState.IDLE))
	if new_st != state:
		state = new_st
		if state == TigerState.ROAR_SWIPE:
			_state_timer = 1.0
		elif state == TigerState.PURR:
			_state_timer = 1.1

func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta

	# Gentle swaying of Chinese silk lanterns!
	for i in range(_lanterns.size()):
		var lan := _lanterns[i]
		lan.rotation.z = sin(_anim_t * 1.15 + float(i) * 1.3) * 0.045
		lan.rotation.x = cos(_anim_t * 0.85 + float(i) * 0.9) * 0.03

	if network_controlled:
		var nw: float = clampf(delta * 10.0, 0.0, 1.0)
		var dist_n: float = world_pos.distance_to(_net_target_pos)
		world_pos = world_pos.lerp(_net_target_pos, nw)
		facing_yaw = lerp_angle(facing_yaw, _net_target_yaw, nw)
		if dist_n > 0.04:
			_walk_phase += delta * 7.5
		if _state_timer > 0.0:
			_state_timer = maxf(0.0, _state_timer - delta)
	else:
		_update_patrol_ai(delta)

	_tiger_root.position = Vector3(world_pos.x, FLOOR_Y, world_pos.y)
	_tiger_root.rotation.y = facing_yaw

	# Animate feline skeleton!
	var is_moving: bool = (state == TigerState.PROWL) or (network_controlled and world_pos.distance_to(_net_target_pos) > 0.04)
	var rear_blend: float = 0.0
	var jaw_open: float = 0.0
	var purr_bob: float = 0.0

	if state == TigerState.ROAR_SWIPE:
		var p: float = 1.0 - clampf(_state_timer / 1.15, 0.0, 1.0)
		rear_blend = sin(p * PI)
		jaw_open = sin(p * PI) * 0.65
	elif state == TigerState.PURR:
		purr_bob = sin(_anim_t * 10.0) * 0.04

	_body_pivot.position.y = 0.62 + rear_blend * 0.24 + (absf(sin(_walk_phase)) * 0.035 if is_moving else sin(_anim_t * 2.2) * 0.012) + purr_bob
	_body_pivot.rotation.x = rear_blend * 0.58

	# Quadruped feline walk or paw swipe!
	if state == TigerState.ROAR_SWIPE:
		var p: float = 1.0 - clampf(_state_timer / 1.15, 0.0, 1.0)
		var swipe: float = sin(p * TAU * 1.5) * 0.95
		_leg_fr.rotation = Vector3(-1.05 + swipe * 0.45, 0.0, -0.25 + swipe * 0.35)
		_leg_fl.rotation = Vector3(-0.75, 0.0, 0.15)
		_leg_bl.rotation = Vector3(0.22, 0.0, 0.0)
		_leg_br.rotation = Vector3(0.22, 0.0, 0.0)
	elif is_moving:
		var s: float = sin(_walk_phase) * 0.48
		_leg_fl.rotation = Vector3(s, 0.0, 0.0)
		_leg_br.rotation = Vector3(s * 0.9, 0.0, 0.0)
		_leg_fr.rotation = Vector3(-s, 0.0, 0.0)
		_leg_bl.rotation = Vector3(-s * 0.9, 0.0, 0.0)
	else:
		_leg_fl.rotation = _leg_fl.rotation.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		_leg_fr.rotation = _leg_fr.rotation.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		_leg_bl.rotation = _leg_bl.rotation.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		_leg_br.rotation = _leg_br.rotation.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))

	# Head tracks table / balls gently + opens jaw on roar!
	_jaw_pivot.rotation.x = lerpf(_jaw_pivot.rotation.x, -jaw_open, clampf(delta * 14.0, 0.0, 1.0))
	var head_yaw_target: float = sin(_anim_t * 0.9) * 0.16
	if state == TigerState.PURR:
		head_yaw_target = sin(_anim_t * 5.0) * 0.25
		_head_pivot.rotation.z = sin(_anim_t * 5.0) * 0.18
	else:
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, head_yaw_target, clampf(delta * 6.0, 0.0, 1.0))
	_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, -rear_blend * 0.22, clampf(delta * 8.0, 0.0, 1.0))

	# Expressive swishing tail!
	var tail_spd: float = 4.6 if state == TigerState.ROAR_SWIPE else (3.4 if state == TigerState.PURR else 2.2)
	_tail_pivot.rotation.y = sin(_anim_t * tail_spd) * 0.42
	_tail_tip.rotation.y = sin(_anim_t * tail_spd - 0.9) * 0.55

func _update_patrol_ai(delta: float) -> void:
	if state == TigerState.ROAR_SWIPE or state == TigerState.PURR:
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = TigerState.IDLE
			_patrol_pause = 0.8
		return

	if state == TigerState.PROWL:
		if _waypoints.is_empty():
			state = TigerState.IDLE
			_patrol_pause = randf_range(1.6, 3.2)
			return
		var wp := _waypoints[0]
		var diff := wp - world_pos
		var dist := diff.length()
		var step_d: float = TIGER_SPEED * delta
		if dist <= step_d + 0.03:
			world_pos = wp
			_waypoints.pop_front()
			if _waypoints.is_empty():
				state = TigerState.IDLE
				_patrol_pause = randf_range(1.6, 3.4)
		else:
			var move_dir := diff / dist
			world_pos += move_dir * step_d
			facing_yaw = lerp_angle(facing_yaw, atan2(-move_dir.x, -move_dir.y), clampf(delta * 7.5, 0.0, 1.0))
			_walk_phase += delta * 7.2
	else:
		# Idle watching the table!
		var to_tbl := Vector2(_look_target.x, _look_target.z) - world_pos
		if to_tbl.length() > 0.1:
			facing_yaw = lerp_angle(facing_yaw, atan2(-to_tbl.x, -to_tbl.y), clampf(delta * 3.8, 0.0, 1.0))
		_patrol_pause -= delta
		if _patrol_pause <= 0.0:
			_pick_next_patrol_spot()

func _pick_next_patrol_spot() -> void:
	var spots: Array[Vector2] = [
		Vector2(-2.15, -1.45),
		Vector2(0.0, -1.58),
		Vector2(2.15, -1.45),
		Vector2(2.25, 0.0),
		Vector2(2.15, 1.45),
		Vector2(0.0, 1.58),
		Vector2(-2.15, 1.45),
		Vector2(-2.25, 0.0),
	]
	var goal: Vector2 = spots[randi() % spots.size()]
	_waypoints = _build_perimeter_path(world_pos, goal)
	if not _waypoints.is_empty():
		state = TigerState.PROWL

func _segment_hits_table(a: Vector2, b: Vector2) -> bool:
	for i in range(1, 12):
		var pt := a.lerp(b, float(i) / 12.0)
		if absf(pt.x) < CLEAR_X - 0.05 and absf(pt.y) < CLEAR_Z - 0.05:
			return true
	return false

func _build_perimeter_path(start: Vector2, goal: Vector2) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	if start.distance_to(goal) < 0.15:
		return pts
	if not _segment_hits_table(start, goal):
		pts.append(goal)
		return pts
	var cx: float = CLEAR_X + 0.26
	var cz: float = CLEAR_Z + 0.26
	var corners: Array[Vector2] = [
		Vector2(-cx, -cz), Vector2(cx, -cz), Vector2(cx, cz), Vector2(-cx, cz),
	]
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
