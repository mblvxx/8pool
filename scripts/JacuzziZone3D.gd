class_name JacuzziZone3D
extends Node3D

## Procedural jacuzzi lounge with three parameterized characters.
## No external assets: water, bubbles, steam and all silhouettes are generated here.

const FLOOR_Y: float = -0.78
const TUB_RADIUS: float = 1.05
var _anim_time: float = 0.0
var _water_mat: StandardMaterial3D
var _water: MeshInstance3D
var _bubbles: Array[MeshInstance3D] = []
var _girls: Array[Node3D] = []
var _girl_heads: Array[Node3D] = []
var _girl_arms: Array[Node3D] = []
var _water_light: OmniLight3D

var skin_colors: Array[Color] = [Color(0.91, 0.68, 0.52), Color(0.30, 0.14, 0.075), Color(0.79, 0.54, 0.38)]
var hair_colors: Array[Color] = [Color(0.06, 0.035, 0.02), Color(0.025, 0.012, 0.008), Color(0.78, 0.52, 0.16)]

func setup(pos: Vector3) -> void:
	position = pos

func _ready() -> void:
	_build_tub()
	_build_water()
	_build_effects()
	_build_girls()

func _mat(col: Color, rough: float = 0.55, metal: float = 0.0, alpha: float = 1.0, glow: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.4
	return m

func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

func _sphere(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 10
	return _add_mesh(parent, sm, pos, mat)

func _cyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 28
	return _add_mesh(parent, cm, pos, mat)

func _build_tub() -> void:
	var shell := _mat(Color(0.07, 0.19, 0.23), 0.28, 0.25)
	var rim := _mat(Color(0.14, 0.62, 0.68), 0.18, 0.5, 1.0, true)
	var base := _cyl(self, Vector3(0.0, 0.20, 0.0), TUB_RADIUS, 0.38, shell)
	base.scale.y = 0.72
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = 0.88
	rmesh.outer_radius = 1.06
	rmesh.rings = 32
	_add_mesh(self, rmesh, Vector3(0.0, 0.48, 0.0), rim)
	var inner := _cyl(self, Vector3(0.0, 0.43, 0.0), 0.88, 0.10, _mat(Color(0.03, 0.09, 0.12), 0.38))
	inner.scale.y = 0.72
	# Four decorative hydro jets.
	for i in range(4):
		var a := float(i) * TAU / 4.0
		_cyl(self, Vector3(cos(a) * 0.78, 0.48, sin(a) * 0.78), 0.055, 0.018, rim)

func _build_water() -> void:
	_water_mat = _mat(Color(0.04, 0.56, 0.72), 0.12, 0.08, 0.68, true)
	var sm := SphereMesh.new()
	sm.radius = 0.87
	sm.height = 0.16
	sm.radial_segments = 32
	sm.rings = 12
	_water = _add_mesh(self, sm, Vector3(0.0, 0.53, 0.0), _water_mat)
	_water.scale = Vector3(1.0, 0.34, 1.0)
	_water_light = OmniLight3D.new()
	_water_light.position = Vector3(0.0, 0.35, 0.0)
	_water_light.light_color = Color(0.05, 0.76, 1.0)
	_water_light.light_energy = 1.45
	_water_light.omni_range = 2.8
	add_child(_water_light)

func _build_effects() -> void:
	var bubble_mat := _mat(Color(0.55, 0.95, 1.0), 0.08, 0.0, 0.65, true)
	for i in range(16):
		var a := float(i) * 2.399
		var r := 0.15 + fmod(float(i) * 0.19, 0.68)
		var b := _sphere(self, Vector3(cos(a) * r, 0.57 + fmod(float(i) * 0.073, 0.18), sin(a) * r), 0.018 + fmod(float(i), 3.0) * 0.008, bubble_mat)
		_bubbles.append(b)
	# Foam clusters around the rim, plus soft steam wisps in the same visual language as vape.
	var foam := _mat(Color(0.92, 0.98, 1.0), 0.2, 0.0, 0.76, true)
	for i in range(12):
		var a := float(i) * TAU / 12.0
		_sphere(self, Vector3(cos(a) * 0.86, 0.59, sin(a) * 0.86), 0.07 + fmod(float(i), 2.0) * 0.025, foam)
	var steam_mat := _mat(Color(0.58, 0.88, 0.94), 0.8, 0.0, 0.12, true)
	for i in range(7):
		var s := _sphere(self, Vector3(-0.5 + float(i) * 0.16, 0.78 + fmod(float(i) * 0.13, 0.35), 0.18 * sin(float(i))), 0.12 + float(i % 3) * 0.035, steam_mat)
		s.scale = Vector3(1.0, 1.35, 0.8)

func _build_girls() -> void:
	var positions: Array[Vector3] = [Vector3(-0.48, 0.50, -0.05), Vector3(0.0, 0.50, 0.37), Vector3(0.48, 0.50, -0.05)]
	for i in range(3):
		var girl := _make_girl(i)
		girl.position = positions[i]
		girl.rotation.y = -0.55 if i == 0 else (0.0 if i == 1 else 0.55)
		add_child(girl)
		_girls.append(girl)

func _make_girl(index: int) -> Node3D:
	var root := Node3D.new()
	var skin := _mat(skin_colors[index], 0.5)
	var hair := _mat(hair_colors[index], 0.34, 0.05)
	var bikini := _mat([Color(0.85, 0.15, 0.38), Color(0.22, 0.08, 0.55), Color(0.06, 0.52, 0.38)][index], 0.35, 0.1, 1.0, true)
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(torso)
	_add_mesh(torso, ProMeshGen.make_elliptical_loft([{"y": 0.0, "rx": 0.12, "rz": 0.075}, {"y": 0.22, "rx": 0.115, "rz": 0.07}], 18), Vector3.ZERO, bikini)
	var head := Node3D.new()
	head.position = Vector3(0.0, 0.28, 0.0)
	torso.add_child(head)
	_sphere(head, Vector3(0.0, 0.12, 0.0), 0.095, skin)
	if index == 1:
		# Dense afro silhouette from overlapping procedural curls.
		for c in range(13):
			var a := float(c) * TAU / 13.0
			_sphere(head, Vector3(cos(a) * 0.095, 0.16 + sin(a) * 0.055, sin(a) * 0.075), 0.055, hair)
	else:
		_sphere(head, Vector3(0.0, 0.19, 0.02), 0.115, hair)
		if index == 2:
			_sphere(head, Vector3(-0.075, 0.07, 0.01), 0.045, hair)
			_sphere(head, Vector3(0.075, 0.07, 0.01), 0.045, hair)
	# Seated legs, knees above the water, and articulated arms.
	for side in [-1.0, 1.0]:
		var thigh := Node3D.new()
		thigh.position = Vector3(side * 0.075, 0.02, 0.03)
		root.add_child(thigh)
		_add_mesh(thigh, ProMeshGen.make_tapered_limb(0.30, 0.045, 0.04, 0.03, 12), Vector3(side * 0.13, -0.02, 0.10), skin)
		thigh.rotation.x = -0.9
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.13, 0.40, 0.0)
		torso.add_child(arm)
		_add_mesh(arm, ProMeshGen.make_tapered_limb(0.22, 0.03, 0.026, 0.019, 12), Vector3(0.0, -0.11, 0.0), skin)
		var hand := _sphere(arm, Vector3(0.0, -0.25, 0.0), 0.028, skin)
		if side < 0.0: _girl_arms.append(arm)
		else: _girl_arms.append(arm)
	_girl_heads.append(head)
	return root

func _process(delta: float) -> void:
	update(delta)

func update(delta: float) -> void:
	_anim_time += delta
	var talk := sin(_anim_time * 1.25)
	for i in range(_girls.size()):
		var g: Node3D = _girls[i]
		g.position.y = 0.50 + sin(_anim_time * (1.7 + float(i) * 0.18) + float(i)) * 0.014
		g.rotation.y = ([-0.55, 0.0, 0.55][i] as float) + 0.13 * sin(_anim_time * 0.9 + float(i))
		_girl_heads[i].rotation = Vector3(0.06 * sin(_anim_time * 2.0 + i), talk * (0.20 if i != 1 else -0.25), 0.0)
	# Alternate giggles and splashes: hands lift briefly while small bubbles jump.
	for i in range(_girl_arms.size()):
		var arm: Node3D = _girl_arms[i]
		var person := i / 2
		var hand_wave := sin(_anim_time * 2.2 + float(person) * 1.7)
		arm.rotation = Vector3(-0.18 + 0.30 * maxf(hand_wave, 0.0), 0.0, (0.25 if i % 2 == 0 else -0.25) * hand_wave)
	for i in range(_bubbles.size()):
		var b: MeshInstance3D = _bubbles[i]
		var p := b.position
		p.y = 0.54 + fmod(0.08 + float(i) * 0.037 + _anim_time * (0.035 + float(i % 3) * 0.012), 0.20)
		b.position = p
	_water.scale.y = 0.34 + sin(_anim_time * 2.4) * 0.018
	_water_light.light_energy = 1.35 + sin(_anim_time * 1.6) * 0.35
