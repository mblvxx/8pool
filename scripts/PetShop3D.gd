class_name PetShop3D
extends Node3D
## Procedural shop zone with shelves, cages, mini-pets and an aquarium.

const SHOP_PRICE_PER_PET := {"Monkey":250, "Dog":180, "Penguin":320, "Parrot":400, "Crow":280, "Sparrow":90, "Pigeon":120}

func get_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in ShoulderPet3D.PET_NAMES.size():
		var pet_name: String = ShoulderPet3D.PET_NAMES[id]
		result.append({"id":id, "name":pet_name, "price":SHOP_PRICE_PER_PET[pet_name]})
	return result

func interact_prompt() -> String:
	return "PET SHOP — press E to browse pets (%d available)" % get_catalog().size()

func _mat(c: Color, alpha := 1.0, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.metallic = metal
	if alpha < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _box(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = p
	parent.add_child(mi)

func _ready() -> void:
	var wood := _mat(Color(0.36, 0.23, 0.13))
	var metal := _mat(Color(0.62, 0.65, 0.68), 1.0, 0.7)
	var glass := _mat(Color(0.65, 0.83, 0.9), 0.22, 0.35)
	_box(self, Vector3(0, 0.42, 0), Vector3(3.2, 0.84, 0.75), wood)
	_box(self, Vector3(0, 0.87, 0), Vector3(3.3, 0.06, 0.8), _mat(Color(0.5, 0.32, 0.18)))
	_box(self, Vector3(0, 2.1, -0.65), Vector3(2.4, 0.58, 0.1), _mat(Color(0.12, 0.1, 0.08)))
	var label := Label3D.new()
	label.text = "PET SHOP"
	label.font_size = 180
	label.pixel_size = 0.004
	label.modulate = Color(1.0, 0.83, 0.25)
	label.position = Vector3(0, 2.1, -0.58)
	add_child(label)
	for shelf in 2:
		var sy := 1.05 + shelf * 0.75
		_box(self, Vector3(-1.55, sy, -0.48), Vector3(2.35, 0.05, 0.48), wood)
		for cage_index in 4:
			var cage := Node3D.new()
			cage.position = Vector3(-2.35 + cage_index * 0.53, sy + 0.24, -0.5)
			add_child(cage)
			_box(cage, Vector3.ZERO, Vector3(0.38, 0.4, 0.34), glass)
			for bar in 5: _box(cage, Vector3(-0.16 + bar * 0.08, 0, 0.18), Vector3(0.009, 0.38, 0.009), metal)
			for y in [-0.19, 0.19]: _box(cage, Vector3(0, y, 0.18), Vector3(0.39, 0.018, 0.018), metal)
			var pet := ShoulderPet3D.new()
			pet.setup((shelf * 4 + cage_index) % 7)
			pet.scale = Vector3.ONE * 0.55
			cage.add_child(pet)
	# Aquarium to the right, glass tank and decorative fish.
	var tank := Node3D.new()
	tank.position = Vector3(1.85, 0.68, -0.25)
	add_child(tank)
	_box(tank, Vector3.ZERO, Vector3(0.9, 0.72, 0.46), glass)
	_box(tank, Vector3(0, -0.1, 0), Vector3(0.84, 0.48, 0.4), _mat(Color(0.13, 0.43, 0.65), 0.45))
	_box(tank, Vector3(0, -0.35, 0), Vector3(0.92, 0.05, 0.48), wood)
	for i in 3:
		var fish := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.035
		fm.height = 0.07
		fish.mesh = fm
		fish.material_override = _mat(Color(0.95, 0.5 + i * 0.08, 0.15))
		fish.scale = Vector3(1, 0.8, 0.5)
		fish.position = Vector3(-0.2 + i * 0.18, -0.05 + i * 0.08, 0)
		tank.add_child(fish)
