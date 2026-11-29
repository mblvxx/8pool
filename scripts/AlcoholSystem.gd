class_name AlcoholSystem
extends Node

## Bar drinks & snacks gameplay system: menu, drunk-level state machine with
## timed effects, camera shake / gameplay modifier data for Main, vomit events
## with a network payload hook for PoolNetwork.

signal drink_ordered(drink_id: String, price: int)
signal snack_ordered(snack_id: String, price: int)
signal drunk_changed(drunk_level: float)
signal vomit_triggered(world_pos: Vector3, net_payload: Dictionary)
signal effect_started(effect_id: String, duration: float)
signal effect_ended(effect_id: String)

const DRUNK_VOMIT_THRESHOLD: float = 85.0
const DRUNK_DECAY_PER_SEC: float = 0.35        # Sobering per second
const SNACK_SOBER_BONUS: float = 6.0           # Base sobering per snack
const VOMIT_NET_SCREEN_SECONDS: float = 8.0    # How long remote screens get dirtied

# Gameplay modifiers read by Main (multipliers, 1.0 = neutral)
var aim_accuracy_mult: float = 1.0     # Whiskey: down, Beer: slightly down
var confidence_mult: float = 1.0       # Whiskey: up (wider aim assist tolerance)
var control_mult: float = 1.0          # Tequila: down (english sensitivity)
var shot_speed_mult: float = 1.0       # Tequila: up
var move_speed_mult: float = 1.0       # Drunk stagger slow
var camera_shake_amp: float = 0.0      # Data for Main's camera (absinthe/drunk)

var drunk_level: float = 0.0           # 0..100
var _active_effects: Dictionary = {}   # effect_id -> {"time_left": float, ...}
var _last_vomit_drunk: float = 0.0     # Refractory tracking

## Drink menu (>= 8). effect: Dictionary of modifier deltas applied per drink.
const DRINKS: Dictionary = {
	"beer": {
		"name": "Пиво", "price": 150, "strength": 5,
		"drunk": 8.0, "color": Color(0.95, 0.72, 0.18),
		"desc": "Освежает, но рука дрожит",
		"effect": {"aim_accuracy_mult": -0.06, "confidence_mult": 0.05},
		"duration": 25.0,
	},
	"wine": {
		"name": "Вино", "price": 300, "strength": 12,
		"drunk": 10.0, "color": Color(0.55, 0.08, 0.10),
		"desc": "Плавный ход: чуть медленнее, чуть спокойнее",
		"effect": {"move_speed_mult": -0.10, "confidence_mult": 0.08},
		"duration": 30.0,
	},
	"whiskey": {
		"name": "Виски", "price": 450, "strength": 40,
		"drunk": 18.0, "color": Color(0.72, 0.42, 0.08),
		"desc": "+уверенность, -точность. Классика",
		"effect": {"confidence_mult": 0.35, "aim_accuracy_mult": -0.25},
		"duration": 40.0,
	},
	"vodka": {
		"name": "Водка", "price": 350, "strength": 40,
		"drunk": 22.0, "color": Color(0.92, 0.94, 0.96),
		"desc": "Чистый удар: мощнее, но контроль плавает",
		"effect": {"shot_speed_mult": 0.15, "control_mult": -0.20},
		"duration": 35.0,
	},
	"tequila": {
		"name": "Текила", "price": 500, "strength": 38,
		"drunk": 20.0, "color": Color(0.92, 0.55, 0.10),
		"desc": "-контроль, +скорость. Огонь!",
		"effect": {"control_mult": -0.30, "shot_speed_mult": 0.25, "move_speed_mult": 0.10},
		"duration": 35.0,
	},
	"margarita": {
		"name": "Коктейль «Маргарита»", "price": 550, "strength": 20,
		"drunk": 15.0, "color": Color(0.65, 0.85, 0.35),
		"desc": "Прицел слегка плывёт, но глаза светятся",
		"effect": {"aim_accuracy_mult": -0.15, "confidence_mult": 0.20},
		"duration": 30.0,
	},
	"absinthe": {
		"name": "Абсент", "price": 700, "strength": 70,
		"drunk": 30.0, "color": Color(0.30, 0.80, 0.45),
		"desc": "«Галлюцинации»: шейк камеры. Не переусердствуй",
		"effect": {"hallucination": 1.0, "aim_accuracy_mult": -0.35, "move_speed_mult": -0.15},
		"duration": 45.0,
	},
	"rum": {
		"name": "Ром", "price": 400, "strength": 35,
		"drunk": 16.0, "color": Color(0.48, 0.26, 0.08),
		"desc": "Морской дух: крепкий удар в лузу... или мимо",
		"effect": {"shot_speed_mult": 0.10, "aim_accuracy_mult": -0.12, "confidence_mult": 0.10},
		"duration": 35.0,
	},
}

## Snacks (>= 6). Lower drunk level and give small buffs.
const SNACKS: Dictionary = {
	"chips": {
		"name": "Чипсы", "price": 100, "sober": 6.0, "color": Color(0.92, 0.78, 0.35),
		"desc": "-опьянение, лёгкий бафф силы",
		"effect": {"shot_speed_mult": 0.05}, "duration": 20.0,
	},
	"olives": {
		"name": "Оливки", "price": 150, "sober": 8.0, "color": Color(0.30, 0.42, 0.18),
		"desc": "-опьянение, чуть точнее",
		"effect": {"aim_accuracy_mult": 0.05}, "duration": 20.0,
	},
	"cheese_plate": {
		"name": "Сырная тарелка", "price": 350, "sober": 12.0, "color": Color(0.95, 0.88, 0.62),
		"desc": "хорошо снижает опьянение",
		"effect": {"confidence_mult": 0.05}, "duration": 25.0,
	},
	"wings": {
		"name": "Крылышки", "price": 300, "sober": 10.0, "color": Color(0.72, 0.30, 0.10),
		"desc": "-опьянение, +скорость движения",
		"effect": {"move_speed_mult": 0.08}, "duration": 25.0,
	},
	"shrimp": {
		"name": "Креветки", "price": 400, "sober": 12.0, "color": Color(0.90, 0.58, 0.45),
		"desc": "-опьянение, чуть больше контроля",
		"effect": {"control_mult": 0.05}, "duration": 25.0,
	},
	"nuts": {
		"name": "Орешки", "price": 120, "sober": 5.0, "color": Color(0.55, 0.38, 0.20),
		"desc": "-опьянение, крепче стойка (+сила)",
		"effect": {"shot_speed_mult": 0.04}, "duration": 18.0,
	},
}

func get_drunk_level() -> float:
	return drunk_level

func get_menu() -> Dictionary:
	return DRINKS

func get_snack_menu() -> Dictionary:
	return SNACKS

func get_active_effects() -> Dictionary:
	return _active_effects.duplicate()

func order_drink(drink_id: String) -> bool:
	if not DRINKS.has(drink_id):
		return false
	var d: Dictionary = DRINKS[drink_id]
	var amount: float = float(d["drunk"])
	drunk_level = clampf(drunk_level + amount, 0.0, 100.0)
	_apply_effect(d["effect"], float(d["duration"]), drink_id)
	drink_ordered.emit(drink_id, int(d["price"]))
	drunk_changed.emit(drunk_level)
	_check_vomit(Vector3.ZERO)
	return true

func order_snack(snack_id: String) -> bool:
	if not SNACKS.has(snack_id):
		return false
	var s: Dictionary = SNACKS[snack_id]
	drunk_level = clampf(drunk_level - float(s["sober"]), 0.0, 100.0)
	_apply_effect(s["effect"], float(s["duration"]), "snack_" + snack_id)
	snack_ordered.emit(snack_id, int(s["price"]))
	drunk_changed.emit(drunk_level)
	return true

## Directly set the drunk state — used by network sync (remote player's vomit
## / drinks don't affect local physics, but local player sync does).
func set_drunk_level(value: float) -> void:
	drunk_level = clampf(value, 0.0, 100.0)
	drunk_changed.emit(drunk_level)

func _apply_effect(effect: Dictionary, duration: float, source_id: String) -> void:
	for key in effect.keys():
		var eff_id := String(key)
		if not _active_effects.has(eff_id):
			_active_effects[eff_id] = {"time_left": duration, "value": effect[key], "source": source_id}
			effect_started.emit(eff_id, duration)
		else:
			# Stack value & refresh timer (whiskey confidence stacking is fun!)
			var e: Dictionary = _active_effects[eff_id]
			e["time_left"] = maxf(float(e["time_left"]), duration)
			e["value"] = float(e["value"]) + float(effect[key])
			e["source"] = source_id
	_recompute_modifiers()

func _recompute_modifiers() -> void:
	aim_accuracy_mult = 1.0
	confidence_mult = 1.0
	control_mult = 1.0
	shot_speed_mult = 1.0
	move_speed_mult = 1.0
	camera_shake_amp = 0.0
	for eff_id in _active_effects.keys():
		var v: float = float(_active_effects[eff_id]["value"])
		match eff_id:
			"aim_accuracy_mult": aim_accuracy_mult += v
			"confidence_mult": confidence_mult += v
			"control_mult": control_mult += v
			"shot_speed_mult": shot_speed_mult += v
			"move_speed_mult": move_speed_mult += v
			"hallucination":
				# Absinthe: gentle breathing camera shake, stronger when drunk
				camera_shake_amp = maxf(camera_shake_amp, 0.012 + (drunk_level / 100.0) * 0.02)
	# Drunk stagger slowdown + shake scale with drunk level
	var drunk_k: float = drunk_level / 100.0
	move_speed_mult *= lerpf(1.0, 0.55, clampf(drunk_k * 1.2 - 0.2, 0.0, 1.0))
	camera_shake_amp = maxf(camera_shake_amp, maxf(0.0, drunk_k - 0.35) * 0.05)

func update(delta: float) -> void:
	# Sobering over time
	if drunk_level > 0.0:
		drunk_level = maxf(0.0, drunk_level - DRUNK_DECAY_PER_SEC * delta)
		drunk_changed.emit(drunk_level)

	# Effect timers
	var expired: Array[String] = []
	for eff_id in _active_effects.keys():
		var e: Dictionary = _active_effects[eff_id]
		e["time_left"] = float(e["time_left"]) - delta
		if float(e["time_left"]) <= 0.0:
			expired.append(eff_id)
	for eff_id in expired:
		_active_effects.erase(eff_id)
		effect_ended.emit(eff_id)
	if expired.size() > 0:
		_recompute_modifiers()
	else:
		# Shake amplitude breathes with drunk level decay
		_recompute_modifiers()

func _check_vomit(world_pos: Vector3) -> void:
	if drunk_level >= DRUNK_VOMIT_THRESHOLD and _last_vomit_drunk < DRUNK_VOMIT_THRESHOLD:
		var net_payload: Dictionary = {
			"type": "vomit",
			"world_pos": [world_pos.x, world_pos.y, world_pos.z],
			"screen_dirty_seconds": VOMIT_NET_SCREEN_SECONDS,
			"drunk_level": drunk_level,
		}
		vomit_triggered.emit(world_pos, net_payload)
		# Hook for PoolNetwork (integration agent): e.g.
		#   PoolNetwork.send_vomit(net_payload)
		# Remote clients call VomitOverlay.trigger(seconds) on receive.
	_after_vomit_refractory()

func _after_vomit_refractory() -> void:
	# Vomiting relieves drunk level a bit and sets refractory via tracking
	_last_vomit_drunk = drunk_level
	drunk_level = clampf(drunk_level - 30.0, 0.0, 100.0)
	drunk_changed.emit(drunk_level)

## Called by PoolNetwork hook when a REMOTE player vomits: dirties our screen.
func receive_remote_vomit(payload: Dictionary) -> void:
	if payload.get("type", "") != "vomit":
		return
	var pos_arr: Array = payload.get("world_pos", [0.0, 0.0, 0.0])
	var wp := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	var seconds: float = float(payload.get("screen_dirty_seconds", VOMIT_NET_SCREEN_SECONDS))
	var overlay := _find_overlay()
	if overlay:
		overlay.trigger(seconds)
	vomit_triggered.emit(wp, payload)

func _find_overlay() -> VomitOverlay:
	var node := get_tree().get_first_node_in_group("vomit_overlay")
	return node as VomitOverlay
