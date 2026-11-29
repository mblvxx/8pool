class_name SmokingSystem
extends Node

signal puff_taken(exhale_config: Dictionary)
signal item_finished(type: int)
signal nicotine_overdose(intensity: float)
signal charge_empty(type: int)

enum Item { VAPE, CIGARETTE, CIGAR, IQOS }

## VAPE is deliberately configured to match Main.gd's 18-puff exhale burst.
const CONFIGS: Dictionary = {
	Item.VAPE: {"name":"Вейп", "puffs":999, "length":0.11, "smoke_per_puff":18, "smoke_interval":0.036, "smoke_life":2.2, "smoke_alpha":0.50, "smoke_color":Color(0.72,0.82,0.92), "smoke_rise":0.30, "smoke_grow":2.5, "nicotine":0.35, "overdose_per_puff":0.05, "cooldown":1.65, "exhale_delay":0.65, "has_fire":false, "has_ash":false, "battery_drain":0.04, "relaxation":0.30},
	Item.CIGARETTE: {"name":"Сигарета", "puffs":12, "length":0.084, "filter_ratio":0.30, "smoke_per_puff":14, "smoke_interval":0.044, "smoke_life":1.9, "smoke_alpha":0.44, "smoke_color":Color(0.86,0.86,0.86), "smoke_rise":0.42, "smoke_grow":2.2, "smolder_smoke_rate":0.55, "ash_drop_chance":0.45, "nicotine":0.55, "overdose_per_puff":0.09, "cooldown":2.10, "exhale_delay":0.60, "has_fire":true, "has_ash":true, "relaxation":0.20},
	Item.CIGAR: {"name":"Сигара", "puffs":30, "length":0.155, "filter_ratio":0.0, "smoke_per_puff":26, "smoke_interval":0.048, "smoke_life":3.6, "smoke_alpha":0.52, "smoke_color":Color(0.62,0.52,0.44), "smoke_rise":0.20, "smoke_grow":3.2, "smolder_smoke_rate":0.35, "ash_drop_chance":0.25, "nicotine":0.80, "overdose_per_puff":0.055, "cooldown":3.20, "exhale_delay":0.85, "has_fire":true, "has_ash":true, "needs_cut":true, "relaxation":0.70},
	Item.IQOS: {"name":"IQOS (Heets)", "puffs":14, "length":0.064, "filter_ratio":0.28, "smoke_per_puff":15, "smoke_interval":0.040, "smoke_life":1.5, "smoke_alpha":0.34, "smoke_color":Color(0.88,0.90,0.95), "smoke_rise":0.55, "smoke_grow":2.8, "nicotine":0.45, "overdose_per_puff":0.06, "cooldown":1.80, "exhale_delay":0.55, "has_fire":false, "has_ash":false, "battery_drain":0.075, "vibrate_wiggle":true, "charge_time":3.5, "relaxation":0.25},
}

const VAPE_FLAVORS: Array[Dictionary] = [
	{"name":"Арбуз", "color":Color(0.95,0.30,0.38), "cloud":Color(0.94,0.55,0.62)},
	{"name":"Манго", "color":Color(1.00,0.72,0.16), "cloud":Color(0.98,0.84,0.52)},
	{"name":"Мята", "color":Color(0.28,0.90,0.60), "cloud":Color(0.55,0.92,0.74)},
	{"name":"Ягоды", "color":Color(0.62,0.28,0.85), "cloud":Color(0.72,0.50,0.88)},
]

var active_item: int = Item.VAPE
var active_data: Dictionary = {}
var _puffs_taken := 0
var _cooldown := 0.0
var _exhale_pending := 0.0
var _burst_left := 0
var _burst_timer := 0.0
var _smolder_accum := 0.0
var _lit := false
var _cut_done := false
var _nicotine_level := 0.0
var _relax_level := 0.0
var _dizzy_level := 0.0
var _charge := 1.0
var _charging := false
var _flavor_idx := 0

func _ready() -> void:
	reset_item(Item.VAPE)

func use_item(type: int, item_data: Dictionary = {}) -> void:
	reset_item(clampi(type, 0, 3))
	if item_data.has("flavor_idx"):
		_flavor_idx = clampi(int(item_data["flavor_idx"]), 0, VAPE_FLAVORS.size() - 1)
	if item_data.has("charge"):
		_charge = clampf(float(item_data["charge"]), 0.0, 1.0)
	if item_data.has("cut_done"):
		_cut_done = bool(item_data["cut_done"])

func reset_item(type: int) -> void:
	active_item = type
	active_data = CONFIGS[type]
	_puffs_taken = 0
	_lit = not bool(active_data.get("has_fire", false))
	_cut_done = not bool(active_data.get("needs_cut", false))
	_burst_left = 0
	_exhale_pending = 0.0
	_cooldown = 0.0

func needs_cut() -> bool:
	return not _cut_done

func apply_cut() -> bool:
	if not bool(active_data.get("needs_cut", false)) or _cut_done:
		return false
	_cut_done = true
	return true

func light() -> void:
	if bool(active_data.get("has_fire", false)):
		_lit = true

func charge_station(delta: float) -> void:
	_charging = true
	_charge = minf(1.0, _charge + delta / float(active_data.get("charge_time", 3.5)))

func stop_charging() -> void:
	_charging = false

## Returns a cloud config compatible with Main's vape puff renderer; net payload included.
func take_puff() -> Dictionary:
	var cfg: Dictionary = active_data
	if _cooldown > 0.0 or not _cut_done:
		return {}
	if bool(cfg.get("has_fire", false)) and not _lit:
		light()
	if cfg.has("battery_drain"):
		if _charge <= 0.0:
			charge_empty.emit(active_item)
			return {}
		_charge = maxf(0.0, _charge - float(cfg["battery_drain"]))
	_puffs_taken += 1
	_cooldown = float(cfg["cooldown"])
	_exhale_pending = float(cfg["exhale_delay"])
	var done := _puffs_taken >= int(cfg["puffs"])
	if done and bool(cfg.get("has_ash", false)):
		_lit = false
	_nicotine_level = minf(1.6, _nicotine_level + float(cfg["nicotine"]) * 0.5)
	_relax_level = minf(1.0, _relax_level + float(cfg["relaxation"]) * 0.35)
	if _nicotine_level > 1.0:
		_dizzy_level = minf(1.0, _dizzy_level + float(cfg["overdose_per_puff"]))
		if _dizzy_level > 0.25:
			nicotine_overdose.emit(_dizzy_level)
	var net := {"t":active_item, "fl":_flavor_idx, "n":_puffs_taken, "cnt":int(cfg["smoke_per_puff"]), "col":cfg["smoke_color"], "a":float(cfg["smoke_alpha"]), "lf":float(cfg["smoke_life"]), "ri":float(cfg["smoke_rise"]), "gr":float(cfg["smoke_grow"])}
	var result := {"count":int(cfg["smoke_per_puff"]), "interval":float(cfg["smoke_interval"]), "color":Color(cfg["smoke_color"]), "alpha":float(cfg["smoke_alpha"]), "life":float(cfg["smoke_life"]), "rise":float(cfg["smoke_rise"]), "grow":float(cfg["smoke_grow"]), "flavor_idx":_flavor_idx, "type":active_item, "puff_index":_puffs_taken, "finished":done, "item_name":String(cfg["name"]), "net":net}
	puff_taken.emit(result)
	if done:
		item_finished.emit(active_item)
	return result

func update(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _exhale_pending > 0.0:
		_exhale_pending -= delta
		if _exhale_pending <= 0.0:
			_burst_left = int(active_data["smoke_per_puff"])
			_burst_timer = 0.0
	if _burst_left > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_burst_timer = float(active_data["smoke_interval"])
			_burst_left -= 1
			_emit_smoke(false)
	if _lit and _exhale_pending <= 0.0 and _burst_left <= 0:
		_smolder_accum += delta * float(active_data.get("smolder_smoke_rate", 0.0))
		if _smolder_accum >= 1.0:
			_smolder_accum -= 1.0
			_emit_smoke(true)
	if _charging and active_item == Item.IQOS:
		_charge = minf(1.0, _charge + delta / float(active_data.get("charge_time", 3.5)))
	_nicotine_level = maxf(0.0, _nicotine_level - delta * 0.08)
	_relax_level = maxf(0.0, _relax_level - delta * 0.06)
	_dizzy_level = maxf(0.0, _dizzy_level - delta * 0.05)

func get_steadiness_buff() -> float:
	return clampf(_relax_level * 0.6 + _nicotine_level * 0.3, 0.0, 1.0)

func get_dizzy_shake() -> float:
	return _dizzy_level

func get_visual_length_ratio() -> float:
	if active_item == Item.CIGARETTE:
		return lerpf(1.0, float(active_data["filter_ratio"]), float(_puffs_taken) / float(active_data["puffs"]))
	if active_item == Item.CIGAR:
		return lerpf(1.0, 0.12, float(_puffs_taken) / float(active_data["puffs"]))
	return 1.0

func get_puffs_taken() -> int: return _puffs_taken
func get_charge() -> float: return _charge
func is_lit() -> bool: return _lit
func roll_ash() -> bool: return _lit and bool(active_data.get("has_ash", false)) and randf() < float(active_data.get("ash_drop_chance", 0.0))
func get_vibrate() -> float: return 1.0 if bool(active_data.get("vibrate_wiggle", false)) and (_exhale_pending > 0.0 or _burst_left > 0) else 0.0

func _emit_smoke(smolder: bool) -> void:
	var cfg: Dictionary = active_data
	puff_taken.emit({"count":0, "single":true, "smolder":smolder, "color":cfg["smoke_color"], "alpha":float(cfg["smoke_alpha"]) * (0.55 if smolder else 1.0), "life":float(cfg["smoke_life"]) * (1.35 if smolder else 1.0), "rise":float(cfg["smoke_rise"]), "grow":float(cfg["smoke_grow"]), "flavor_idx":_flavor_idx, "type":active_item, "net":{}})
