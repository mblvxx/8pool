class_name ShoulderPet3D
extends Node3D
## Procedural shoulder/head pets. Main should poll get_effect_bonuses() and handle pet_effect_fired.

signal pet_effect_fired(pet_id: int, effect_data: Dictionary)
signal pet_moved_slot(new_slot: int)

enum Pet { MONKEY, DOG, PENGUIN, PARROT, CROW, SPARROW, PIGEON }
enum Slot { LEFT_SHOULDER, RIGHT_SHOULDER, HEAD }
const PET_NAMES := ["Monkey", "Dog", "Penguin", "Parrot", "Crow", "Sparrow", "Pigeon"]
const STEAL_INTERVAL := 45.0
const STEAL_AMOUNT := 5
const PARROT_HINT_INTERVAL := 120.0
const PARROT_HINT_DURATION := 3.0
const CROW_DEBUFF_CHANCE := 0.05
const CROW_DEBUFF_AMOUNT := 0.15
const CROW_DEBUFF_DURATION := 10.0
const PIGEON_DRUNK_REDUCTION := 0.25

var pet_id: int = Pet.MONKEY
var slot: int = Slot.LEFT_SHOULDER
var _player: PoolPlayer3D
var _time := 0.0
var _steal_timer := 0.0
var _hint_timer := 0.0
var _hint_active := 0.0
var _rng := RandomNumberGenerator.new()
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _beak: Node3D

func setup(id: int) -> void:
	pet_id = clampi(id, 0, Pet.PIGEON)
	_rng.randomize()
	_build_model()

func attach_to_player(player: PoolPlayer3D, target_slot: int) -> void:
	_player = player
	slot = clampi(target_slot, Slot.LEFT_SHOULDER, Slot.HEAD)
	if player == null:
		return
	var anchor: Node3D
	match slot:
		Slot.LEFT_SHOULDER: anchor = player._shoulder_l
		Slot.RIGHT_SHOULDER: anchor = player._shoulder_r
		_: anchor = player._head
	if get_parent() != null:
		get_parent().remove_child(self)
	anchor.add_child(self)
	position = Vector3(0, 0.05 if slot != Slot.HEAD else 0.14, 0)
	pet_moved_slot.emit(slot)

func swap_slot() -> void:
	if _player != null:
		attach_to_player(_player, (slot + 1) % 3)

func detach() -> void:
	_player = null
	if get_parent() != null:
		get_parent().remove_child(self)

func get_effect_bonuses() -> Dictionary:
	match pet_id:
		Pet.DOG: return {"steadiness_bonus": 0.12}
		Pet.SPARROW: return {"steadiness_bonus": 0.05}
		Pet.PENGUIN: return {"move_speed_mult": 1.10}
		Pet.PARROT: return {"show_trajectory_hint": _hint_active > 0.0}
		Pet.MONKEY: return {"coin_steal_ready": _steal_timer <= 0.0}
		Pet.CROW: return {"opponent_debuff_chance": CROW_DEBUFF_CHANCE}
		Pet.PIGEON: return {"drunk_reduction": PIGEON_DRUNK_REDUCTION}
	return {}

func get_catalog_info() -> Dictionary:
	return {"id": pet_id, "name": PET_NAMES[pet_id]}

func _mat(c: Color, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = roughness
	return m

func _sphere(parent: Node3D, p: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = 2.0 * r
	m.mesh = mesh
	m.material_override = mat
	m.position = p
	parent.add_child(m)
	return m

func _box(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.material_override = mat
	m.position = p
	parent.add_child(m)
	return m

func _limb(parent: Node3D, p: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = p
	var m := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.012
	mesh.height = 0.07
	m.mesh = mesh
	m.material_override = mat
	m.position.y = -0.02
	pivot.add_child(m)
	parent.add_child(pivot)
	return pivot

func _build_model() -> void:
	for child in get_children(): child.queue_free()
	_body = Node3D.new()
	_head = Node3D.new()
	_tail = Node3D.new()
	add_child(_body)
	_body.add_child(_head)
	_body.add_child(_tail)
	var black := _mat(Color(0.04, 0.04, 0.05), 0.55, 0.25)
	var brown := _mat(Color(0.43, 0.29, 0.18))
	var cream := _mat(Color(0.92, 0.84, 0.7))
	var white := _mat(Color(0.95, 0.94, 0.91))
	var red := _mat(Color(0.88, 0.12, 0.1))
	var green := _mat(Color(0.12, 0.7, 0.2))
	var blue := _mat(Color(0.12, 0.32, 0.9))
	var eye := _mat(Color(0.02, 0.02, 0.02))
	var beak := _mat(Color(0.96, 0.58, 0.08))
	var body_mat: Material = brown
	match pet_id:
		Pet.MONKEY:
			body_mat = brown
			_sphere(_body, Vector3.ZERO, 0.055, brown)
			_sphere(_head, Vector3(0, 0.01, 0.025), 0.04, brown)
			_sphere(_head, Vector3(0, -0.005, 0.057), 0.023, cream)
			for s in [-1.0, 1.0]: _sphere(_head, Vector3(s * 0.016, 0.018, 0.055), 0.005, eye)
			for i in 5: _sphere(_tail, Vector3(0, -0.008 * i, -0.018 * i), 0.014 - i * 0.0015, brown)
		Pet.DOG:
			body_mat = cream
			_sphere(_body, Vector3.ZERO, 0.06, cream)
			_sphere(_head, Vector3(0, 0.015, 0.03), 0.04, cream)
			_sphere(_head, Vector3(0, 0, 0.065), 0.018, brown)
			for s in [-1.0, 1.0]:
				_box(_head, Vector3(s * 0.035, 0.028, 0), Vector3(0.015, 0.035, 0.022), brown)
				_sphere(_head, Vector3(s * 0.015, 0.03, 0.061), 0.005, eye)
			for i in 4: _sphere(_tail, Vector3(0, 0.0, -0.018 * i), 0.012, cream)
		Pet.PENGUIN:
			body_mat = black
			_sphere(_body, Vector3.ZERO, 0.067, black)
			_sphere(_body, Vector3(0, -0.01, 0.035), 0.048, white)
			_sphere(_head, Vector3(0, 0.01, 0.028), 0.04, black)
			_box(_head, Vector3(0, -0.005, 0.061), Vector3(0.014, 0.014, 0.03), beak)
			_wing_l = _limb(_body, Vector3(-0.06, 0, 0), black)
			_wing_r = _limb(_body, Vector3(0.06, 0, 0), black)
		Pet.PARROT:
			body_mat = red
			_sphere(_body, Vector3.ZERO, 0.055, red)
			_sphere(_head, Vector3(0, 0.01, 0.03), 0.038, red)
			_box(_head, Vector3(0, -0.008, 0.06), Vector3(0.016, 0.02, 0.03), beak)
			_wing_l = _limb(_body, Vector3(-0.05, 0, 0), green)
			_wing_r = _limb(_body, Vector3(0.05, 0, 0), blue)
			for i in 3: _sphere(_tail, Vector3(0, 0, -0.025 * i), 0.012, green)
		Pet.CROW:
			body_mat = black
			_sphere(_body, Vector3.ZERO, 0.055, black)
			_sphere(_head, Vector3(0, 0.015, 0.03), 0.038, black)
			_box(_head, Vector3(0, 0, 0.06), Vector3(0.012, 0.01, 0.04), cream)
			_wing_l = _limb(_body, Vector3(-0.05, 0, 0), black)
			_wing_r = _limb(_body, Vector3(0.05, 0, 0), black)
		Pet.SPARROW:
			body_mat = brown
			_sphere(_body, Vector3.ZERO, 0.035, brown)
			_sphere(_body, Vector3(0, -0.006, 0.018), 0.024, cream)
			_sphere(_head, Vector3(0, 0.008, 0.02), 0.027, brown)
			_box(_head, Vector3(0, -0.003, 0.048), Vector3(0.009, 0.009, 0.018), beak)
			_wing_l = _limb(_body, Vector3(-0.03, 0, 0), brown)
			_wing_r = _limb(_body, Vector3(0.03, 0, 0), brown)
		Pet.PIGEON:
			body_mat = _mat(Color(0.55, 0.57, 0.6))
			_sphere(_body, Vector3.ZERO, 0.055, body_mat)
			_sphere(_body, Vector3(0, -0.008, 0.03), 0.03, _mat(Color(0.25, 0.55, 0.42), 0.3))
			_sphere(_head, Vector3(0, 0.01, 0.03), 0.03, body_mat)
			_box(_head, Vector3(0, 0, 0.055), Vector3(0.01, 0.01, 0.025), beak)
			_wing_l = _limb(_body, Vector3(-0.05, 0, 0), body_mat)
			_wing_r = _limb(_body, Vector3(0.05, 0, 0), body_mat)
	if pet_id != Pet.MONKEY and pet_id != Pet.DOG and pet_id != Pet.PIGEON:
		for s in [-1.0, 1.0]: _sphere(_head, Vector3(s * 0.014, 0.015, 0.05), 0.005, eye)
	_beak = null

func _process(delta: float) -> void:
	if _body == null: return
	_time += delta
	var t := _time
	match pet_id:
		Pet.MONKEY:
			_body.rotation.z = sin(t * 3.0) * 0.12
			_body.position.y = sin(t * 6.0) * 0.01
			_tail.rotation.y = sin(t * 2.0) * 0.6
		Pet.DOG:
			_tail.rotation.y = sin(t * 14.0) * 0.55
			_body.rotation.x = sin(t * 7.0) * 0.04
		Pet.PENGUIN:
			_body.rotation.z = sin(t * 1.5) * 0.18
		Pet.PARROT:
			var hop := fmod(t, 8.0)
			_body.position = Vector3(sin(hop * TAU) * 0.05, (sin((hop - 6.0) * PI) * 0.12 if hop > 6.0 and hop < 7.0 else 0.0), 0)
			if _wing_l: _wing_l.rotation.z = sin(t * 18.0) * 0.6
			if _wing_r: _wing_r.rotation.z = -sin(t * 18.0) * 0.6
		Pet.CROW:
			_head.rotation.z = sin(t * 0.6) * 0.3
		Pet.SPARROW:
			_body.position.y = (abs(sin(t * 10.0)) * 0.02 if fmod(t, 2.2) < 0.4 else 0.0)
			_head.rotation.y = sin(t * 7.0) * 0.4
		Pet.PIGEON:
			var puff := 1.0 + 0.12 * maxf(0.0, sin(t * 0.8))
			_body.scale = Vector3(puff, puff, puff)
			_head.position.y = sin(t * 1.6) * 0.012
	_tick_effects(delta)

func _tick_effects(delta: float) -> void:
	_hint_active = maxf(0.0, _hint_active - delta)
	match pet_id:
		Pet.MONKEY:
			_steal_timer -= delta
			if _steal_timer <= 0:
				_steal_timer = STEAL_INTERVAL * _rng.randf_range(0.85, 1.2)
				pet_effect_fired.emit(pet_id, {"type":"steal_coins", "amount":STEAL_AMOUNT, "target":"opponents"})
		Pet.PARROT:
			_hint_timer -= delta
			if _hint_timer <= 0:
				_hint_timer = PARROT_HINT_INTERVAL
				_hint_active = PARROT_HINT_DURATION
				pet_effect_fired.emit(pet_id, {"type":"trajectory_hint", "duration":PARROT_HINT_DURATION})
		Pet.CROW:
			if _rng.randf() < CROW_DEBUFF_CHANCE * delta:
				pet_effect_fired.emit(pet_id, {"type":"accuracy_debuff", "amount":CROW_DEBUFF_AMOUNT, "duration":CROW_DEBUFF_DURATION, "target":"opponent"})
		Pet.PIGEON:
			if fmod(_time, 1.0) < delta:
				pet_effect_fired.emit(pet_id, {"type":"drunk_reduction", "amount":PIGEON_DRUNK_REDUCTION})
