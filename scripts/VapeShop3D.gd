class_name VapeShop3D
extends Node3D

## Procedural glass-front vape counter for the billiards lounge.
## The shop owns the catalog and routes all purchases through Economy.

signal shop_opened()
signal shop_closed()
signal purchase_completed(item_id: String, item_data: Dictionary)
signal purchase_failed(item_id: String, reason: String)
signal vape_refilled(vape_id: String, flavor_id: String, tank_level: float)

@export var economy: Economy
@export var shop_position: Vector3 = Vector3(3.1, -0.75, -2.25)

const SHELF_W: float = 2.45
const SHELF_H: float = 1.95
const SHELF_D: float = 0.42
const MAX_TANK: float = 100.0

var selected_vape_id: String = "pod_system"
var _catalog: Dictionary = {}
var _display_root: Node3D
var _buy_zone: Area3D
var _is_open: bool = false

var _mat_frame: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_cyan: StandardMaterial3D
var _mat_magenta: StandardMaterial3D
var _mat_gold: StandardMaterial3D

func _ready() -> void:
	_init_catalog()
	_init_materials()
	_build_shop()
	if economy == null:
		economy = Economy.new()
		economy.name = "Economy"
		add_child(economy)

func _init_catalog() -> void:
	_catalog = {
		# Вейпы. item_data is deliberately self-contained for inventory consumers.
		"vape_disposable": _vape("Одноразовый Cloud Mini", 45, 600, 1.0, 8, "Лёгкий и компактный", 0.25, 8.0),
		"pod_system": _vape("Pod-система Aurora", 110, 1200, 1.5, 18, "Сбалансированный вкус", 0.50, 18.0),
		"vape_mod": _vape("Mod Big Cloud", 220, 2400, 3.5, 65, "Крупное облако", 1.00, 65.0),
		"smart_vape": _vape("Smart Vape Pro", 310, 3000, 2.5, 42, "Экран и контроль затяжки", 0.80, 42.0),
		# Жидкости: 10 flavours, each with a small gameplay effect.
		"liquid_tobacco": _liquid("Табак", 18, "Мягкий табачный", "steady", "+5% к стабильности прицела", 10.0),
		"liquid_mint": _liquid("Мята", 20, "Холодная мята", "clarity", "+10% ясности прицела на 20 с", 10.0),
		"liquid_mango": _liquid("Манго", 22, "Сочное манго", "focus", "+5% концентрации на 25 с", 10.0),
		"liquid_watermelon": _liquid("Арбуз", 19, "Сладкий арбуз", "relax", "-8% отдачи кия на 18 с", 10.0),
		"liquid_lemonade": _liquid("Лимонад", 21, "Цитрусовый лимонад", "refresh", "+8% восстановления энергии", 10.0),
		"liquid_coffee": _liquid("Кофе", 24, "Крепкий эспрессо", "alert", "+12% реакции на 15 с", 10.0),
		"liquid_vanilla": _liquid("Ваниль", 20, "Сливочная ваниль", "calm", "-10% раскачки камеры на 20 с", 10.0),
		"liquid_melon": _liquid("Дыня", 19, "Спелая дыня", "smooth", "+6% плавности движения", 10.0),
		"liquid_energy": _liquid("Энергетик", 28, "Яркий энергетик", "speed", "+15% скорости на 12 с", 10.0),
		"liquid_lavender": _liquid("Лаванда", 23, "Тихая лаванда", "zen", "+10% точности на 20 с", 10.0),
		# SmokingSystem-compatible products.
		"cigarette_pack": _smoking("Пачка сигарет", 30, "cigarette_pack", 20, 80, 0),
		"cigar": _smoking("Сигара", 35, "cigar", 35, 150, 0),
		"iqos_stick": _smoking("Айкос-стик", 14, "iqos_stick", 14, 45, 0),
		"iqos_holder": _smoking("Держатель IQOS", 55, "iqos_holder", 0, 100, 20),
	}

func _vape(title: String, price: int, puffs: int, cloud_size: float, power_w: int, description: String, tank: float, fill_ml: float) -> Dictionary:
	return {
		"id": title.to_lower().replace(" ", "_"), "name": title, "category": "vape", "price": price,
		"description": description, "item_data": {
			"type": "vape", "puffs_total": puffs, "puffs_remaining": puffs,
			"cloud_size": cloud_size, "power_w": power_w, "tank_level": tank,
			"tank_capacity": 100.0, "flavour": "", "fill_ml": fill_ml,
		}
	}

func _liquid(title: String, price: int, flavour: String, effect_id: String, effect_text: String, fill_ml: float) -> Dictionary:
	return {
		"id": "liquid_" + title.to_lower(), "name": "Жидкость: " + title, "category": "liquid", "price": price,
		"description": flavour + " • " + effect_text, "item_data": {
			"type": "vape_liquid", "flavour": flavour, "flavor": flavour,
			"effect_id": effect_id, "effect": effect_text, "fill_ml": fill_ml,
		}
	}

func _smoking(title: String, price: int, smoking_type: String, puffs: int, length: int, charges: int) -> Dictionary:
	return {
		"id": smoking_type, "name": title, "category": "smoking", "price": price,
		"description": "%d затяжек • %d мм" % [puffs, length], "item_data": {
			"type": smoking_type, "puffs_total": puffs, "puffs_remaining": puffs,
			"length": length, "charges": charges, "holder_charges": charges,
		}
	}

func _init_materials() -> void:
	_mat_frame = _material(Color(0.035, 0.055, 0.075), 0.75, 0.25)
	_mat_dark = _material(Color(0.018, 0.025, 0.035), 0.88, 0.05)
	_mat_cyan = _material(Color(0.08, 0.55, 0.78), 0.34, 0.15, Color(0.05, 0.45, 1.0))
	_mat_magenta = _material(Color(0.70, 0.10, 0.42), 0.38, 0.1, Color(1.0, 0.04, 0.33))
	_mat_gold = _material(Color(0.95, 0.55, 0.12), 0.4, 0.18, Color(1.0, 0.30, 0.03))
	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.16, 0.52, 0.68, 0.18)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.metallic = 0.2
	_mat_glass.roughness = 0.08
	_mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

func _material(color: Color, roughness: float, metallic: float, emission: Color = Color(0, 0, 0)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission.a > 0.0 or emission.r > 0.0 or emission.g > 0.0 or emission.b > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 2.4
	return mat

func _build_shop() -> void:
	position = shop_position
	_display_root = Node3D.new()
	_display_root.name = "ProceduralDisplay"
	add_child(_display_root)

	_add_box("BackWall", Vector3(0, SHELF_H * 0.5, 0.0), Vector3(SHELF_W, SHELF_H, 0.12), _mat_dark)
	_add_box("LeftPost", Vector3(-SHELF_W * 0.5, SHELF_H * 0.5, 0.0), Vector3(0.08, SHELF_H + 0.12, SHELF_D), _mat_frame)
	_add_box("RightPost", Vector3(SHELF_W * 0.5, SHELF_H * 0.5, 0.0), Vector3(0.08, SHELF_H + 0.12, SHELF_D), _mat_frame)
	_add_box("TopHeader", Vector3(0, SHELF_H + 0.08, 0.0), Vector3(SHELF_W + 0.16, 0.16, SHELF_D), _mat_frame)
	for y in [0.38, 0.90, 1.42]:
		_add_box("GlassShelf", Vector3(0, y, 0.04), Vector3(SHELF_W - 0.10, 0.025, SHELF_D), _mat_glass)
		_add_neon_bar(Vector3(0, y - 0.04, 0.22), Color(0.12, 0.72, 1.0))

	var sign := Label3D.new()
	sign.name = "VapeShopSign"
	sign.text = "VAPE SHOP"
	sign.font_size = 64
	sign.modulate = Color(0.58, 0.92, 1.0)
	sign.outline_size = 8
	sign.outline_modulate = Color(0.05, 0.30, 0.55)
	sign.pixel_size = 0.0035
	sign.position = Vector3(0, SHELF_H + 0.36, 0.02)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_display_root.add_child(sign)

	# Product silhouettes: no external assets, just primitive meshes.
	_add_display_products()
	_add_buy_zone()

	var glow := OmniLight3D.new()
	glow.name = "NeonGlow"
	glow.light_color = Color(0.08, 0.58, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 3.2
	glow.position = Vector3(0, 1.0, 0.25)
	add_child(glow)

func _add_display_products() -> void:
	var rows := [0.62, 1.14, 1.66]
	var colors := [_mat_cyan, _mat_magenta, _mat_gold]
	var i := 0
	for item_id in ["vape_disposable", "pod_system", "vape_mod", "smart_vape", "liquid_mint", "liquid_mango", "liquid_energy", "cigarette_pack", "cigar"]:
		var x := -0.87 + float(i % 3) * 0.43
		var y: float = rows[i % 3]
		var mesh: MeshInstance3D
		if str(_catalog[item_id]["category"]) == "liquid":
			mesh = _add_cylinder("Product_" + item_id, Vector3(x, y + 0.06, -0.12), 0.065, 0.22, colors[i % colors.size()])
		else:
			mesh = _add_box("Product_" + item_id, Vector3(x, y + 0.08, -0.12), Vector3(0.16, 0.28, 0.10), colors[i % colors.size()])
		mesh.set_meta("item_id", item_id)
		i += 1

func _add_buy_zone() -> void:
	_buy_zone = Area3D.new()
	_buy_zone.name = "PurchaseZone"
	_buy_zone.position = Vector3(0, 0.55, 0.52)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SHELF_W, 1.8, 0.85)
	shape.shape = box
	_buy_zone.add_child(shape)
	add_child(_buy_zone)
	var zone_marker := _add_box("PurchaseMat", Vector3(0, 0.012, 0.58), Vector3(1.65, 0.018, 0.55), _mat_cyan)
	zone_marker.material_override = _mat_cyan

func _add_box(node_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	_display_root.add_child(mi)
	return mi

func _add_cylinder(node_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	_display_root.add_child(mi)
	return mi

func _add_neon_bar(pos: Vector3, color: Color) -> void:
	var mat := _material(color, 0.25, 0.0, color)
	_add_box("NeonBar", pos, Vector3(SHELF_W - 0.20, 0.025, 0.025), mat)

# ------------------------------------------------------------------ catalog API

func get_catalog() -> Dictionary:
	return _catalog.duplicate(true)

func get_item(item_id: String) -> Dictionary:
	return _catalog.get(item_id, {}).duplicate(true)

func buy(item_id: String) -> bool:
	if not _catalog.has(item_id):
		purchase_failed.emit(item_id, "Товар не найден")
		return false
	var item: Dictionary = _catalog[item_id]
	var price := int(item["price"])
	if economy == null:
		purchase_failed.emit(item_id, "Экономика не подключена")
		return false
	if not economy.spend_money(price):
		economy.purchase_failed.emit(item_id, "Недостаточно денег")
		purchase_failed.emit(item_id, "Недостаточно денег")
		return false
	var data: Dictionary = item["item_data"].duplicate(true)
	economy.add_item(item_id, data, 1, int(data.get("charges", 0)))
	purchase_completed.emit(item_id, item.duplicate(true))
	return true

func refill_vape(flavor_id: String) -> bool:
	if economy == null or not _catalog.has(flavor_id):
		return false
	var flavor: Dictionary = _catalog[flavor_id]
	if str(flavor["category"]) != "liquid" or not economy.has_item(flavor_id):
		return false
	var vape_id := _find_owned_vape()
	if vape_id.is_empty():
		return false
	if not economy.remove_item(flavor_id, 1):
		return false
	var entry: Dictionary = economy.get_item(vape_id)
	var vape_data: Dictionary = entry.get("data", {})
	vape_data["tank_level"] = MAX_TANK
	vape_data["flavour"] = str(flavor["item_data"].get("flavour", ""))
	vape_data["flavor"] = vape_data["flavour"]
	vape_data["puffs_remaining"] = int(vape_data.get("puffs_total", 0))
	entry["data"] = vape_data
	entry["charges"] = int(vape_data.get("puffs_remaining", 0))
	economy.inventory[vape_id] = entry
	vape_refilled.emit(vape_id, str(vape_data["flavour"]), MAX_TANK)
	return true

func set_selected_vape(vape_id: String) -> bool:
	if economy != null and economy.has_item(vape_id) and str(_catalog.get(vape_id, {}).get("category", "")) == "vape":
		selected_vape_id = vape_id
		return true
	return false

func _find_owned_vape() -> String:
	if economy != null and economy.has_item(selected_vape_id):
		return selected_vape_id
	if economy != null:
		for item_id in _catalog.keys():
			if str(_catalog[item_id]["category"]) == "vape" and economy.has_item(item_id):
				selected_vape_id = str(item_id)
				return selected_vape_id
	return ""

func interact_prompt() -> String:
	return "E — Открыть VAPE SHOP"

func open_shop() -> void:
	_is_open = true
	shop_opened.emit()

func close_shop() -> void:
	_is_open = false
	shop_closed.emit()

func is_shop_open() -> bool:
	return _is_open
