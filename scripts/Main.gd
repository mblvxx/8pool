extends Node3D

## Main American 8-Ball Pool 3D Controller
## Features full 3D First-Person Walk-Around mode inside an atmospheric billiards club:
## walk freely around the 9-foot table with WASD + Mouse Look, lean down behind the cue ball
## into a real 3D shot stance, pull back to strike with authentic spin & WPA 8-Ball rules!

const WALK_EYE_Y: float = 0.84          # ~1.62m above floor (floor is at y = -0.78)
const WALK_SPEED: float = 2.15          # m/s comfortable walking speed around the table
const SPRINT_MULT: float = 1.78         # Shift sprint speed multiplier (~3.83 m/s)
const JUMP_VELOCITY: float = 4.95       # Vertical jump impulse (m/s)
const JUMP_GRAVITY: float = 14.8        # Crisp gravity for jump feel
const ROOM_BOUND_X: float = 3.90   # Extended club: bar, pole, vape & pet shops along walls
const ROOM_BOUND_Z: float = 3.05   # Jacuzzi strip at +Z, vape shop corner at -Z
const TABLE_BLOCK_X: float = 1.72       # Outer rail 1.44m + player body clearance
const TABLE_BLOCK_Z: float = 1.08       # Outer rail 0.80m + player body clearance

var _physics: PoolPhysics
var _rules: PoolRules
var _room: PoolRoom3D
var _table: PoolTable3D
var _cue_stick: CueStick3D
var _aim_guide: AimGuide3D
var _fp_hands: FirstPersonHands3D
var _p1_model: PoolPlayer3D
var _p2_model: PoolPlayer3D
var _tiger: ChineseTiger3D
var _sound: SoundGen
var _hud: PoolHUD
var _camera: Camera3D
var _net: PoolNetwork

var _ball_meshes: Array[MeshInstance3D] = []
var _ball_shadows: Array[MeshInstance3D] = []
var _placement_ring: MeshInstance3D
var _placement_ring_mat: StandardMaterial3D

# Match state
var _phase: int = PoolConstants.GamePhase.MENU
var _vs_ai: bool = true
var _brawl_mode: bool = false
var _tiger_mode: bool = false
var _lan_mode: bool = false
var _ai_difficulty: int = PoolConstants.AIDifficulty.MEDIUM
var _felt_theme: int = PoolConstants.FeltTheme.CLASSIC_GREEN
var _camera_mode: int = PoolConstants.CameraMode.WALK_3D

# Cue Chalking state
var _cue_chalk: float = 1.0
var _chalk_dust_timer: float = 0.0

# 3D Vape & Volumetric Vapor Cloud state
var _vape_puffs: Array[Dictionary] = []
var _vape_cloud_burst_left: int = 0
var _vape_cloud_burst_timer: float = 0.0
var _vape_orbit_exhale_timer: float = 0.0
var _remote_vape_exhale_timer: float = 0.0
var _remote_vape_burst_left: int = 0
var _remote_vape_burst_timer: float = 0.0
var _remote_vape_flavor_idx: int = 0
var _vape_cd: float = 0.0
var _vape_puff_count: int = 0
var _vape_flavor_idx: int = 0
var _vape_puff_mesh: SphereMesh
const VAPE_FLAVORS := [
	{"name": "Мята-Лёд", "color": Color(0.24, 0.92, 1.0), "cloud": Color(0.90, 0.97, 1.0)},
	{"name": "Манго-Маракуйя", "color": Color(1.0, 0.68, 0.16), "cloud": Color(1.0, 0.96, 0.90)},
	{"name": "Черника-Арбуз", "color": Color(0.76, 0.34, 1.0), "cloud": Color(0.96, 0.92, 1.0)},
	{"name": "Зелёное Яблоко", "color": Color(0.28, 0.96, 0.48), "cloud": Color(0.92, 1.0, 0.94)},
]

# Chinese Tiger & Permanent Upgrades + Chaos state
var _player_upgrades: Array[Dictionary] = [{}, {}]
var _chi_double_charges: Array[int] = [0, 0]
var _frost_shield_charges: Array[int] = [0, 0]
var _tiger_orbs: Array[Dictionary] = []
var _next_orb_id: int = 1
var _tiger_roar_timer: float = 14.0
var _tiger_pet_cd: float = 0.0
var _net_tiger_sync_accum: float = 0.0
var _shot_had_chi_double: bool = false
var _shot_shooter_idx: int = 0
var _cue_aura_mesh: MeshInstance3D
var _cue_aura_mat: StandardMaterial3D

# Tiger Chaos Events & Table Lift/Tilt state
var _chaos_event_name: String = ""
var _chaos_event_timer: float = 0.0
var _chaos_next_timer: float = 10.5
var _table_tilt_target: Vector2 = Vector2.ZERO
var _table_tilt_cur: Vector2 = Vector2.ZERO
var _table_lift_target: float = 0.0
var _table_lift_cur: float = 0.0
var _table_pinball_timer: float = 0.0
var _table_vortex_timer: float = 0.0
var _table_pop_timer: float = 0.0
var _shockwaves: Array[Dictionary] = []

# LAN sync state
var _net_sim_sync_accum: float = 0.0
var _net_avatar_sync_accum: float = 0.0
var _net_cue_preview_accum: float = 0.0
var _net_audio_batch: Array = []
var _remote_in_stance: bool = false
var _remote_aim_dir: Vector2 = Vector2.RIGHT
var _remote_shot_power: float = 0.0
var _remote_english_xy: Vector2 = Vector2.ZERO
var _remote_blocking: bool = false

# Brawl mode ("Драка киями — без HP!") state
var _player_swing_cd: float = 0.0
var _player_throw_cd: float = 0.0
var _player_blocking: bool = false
var _player_knock_vel: Vector2 = Vector2.ZERO
var _player_dizzy_timer: float = 0.0
var _cam_shake: float = 0.0
var _ai_harass_timer: float = 1.4
var _ai_attack_cd: float = 0.0
var _ai_chasing_player: bool = false
var _ai_stagger_hits: int = 0
var _ai_stagger_decay: float = 0.0
var _is_walking_this_frame: bool = false
var _is_sprinting_this_frame: bool = false
var _held_ball_id: int = -1
var _held_ball_from_table: bool = false
var _chalk_projectiles: Array[Dictionary] = []
var _thrown_balls: Array[Dictionary] = []
var _dust_puffs: Array[Dictionary] = []
var _chalk_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D

# First-person walk + jump state
var _walk_pos: Vector2 = Vector2(-2.12, 0.0)
var _walk_yaw: float = -PI * 0.5        # Facing +X toward the rack at start
var _walk_pitch: float = -0.34          # Looking gently down at the table
var _walk_y_offset: float = 0.0
var _walk_vel_y: float = 0.0
var _walk_bob_t: float = 0.0
var _in_shot_stance: bool = false
var _stance_height: float = 0.28        # Eye height above felt in cue stance
var _stance_dist: float = 0.86          # Distance behind cue ball in cue stance
var _cursor_unlocked_manually: bool = false

# Free 3D Orbit mode state (never top-down!)
var _orbit_yaw: float = -PI * 0.5
var _orbit_pitch: float = 0.52          # ~30 deg comfortable 3D angle
var _orbit_dist: float = 2.45
var _orbit_dragging: bool = false

# Aiming & shot charging state
var _aim_dir: Vector2 = Vector2.RIGHT
var _english_xy: Vector2 = Vector2.ZERO
var _charging_drag: bool = false
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_pull_accum: float = 0.0
var _charging_space: bool = false
var _space_dir: float = 1.0
var _shot_power: float = 0.0
var _hovered_pocket: int = -1
var _can_reposition_cue: bool = false

# AI coroutine pacing
var _ai_timer: float = 0.0
var _ai_pending_shot: Dictionary = {}
var _ai_stage: int = 0

# ==============================================================================
# CLUB MODULES (bar / smoking / shops / pets / scenery / economy / bhop)
# ==============================================================================
var _economy: Economy
var _alcohol: AlcoholSystem
var _smoking: SmokingSystem
var _bhop: BunnyHop
var _mouse_yaw_delta: float = 0.0
var _bar: BarZone3D
var _bartender: Bartender3D
var _pole_dancer: PoleDancer3D
var _jacuzzi: JacuzziZone3D
var _vape_shop: VapeShop3D
var _shop_ui: ShopUI3D
var _pet_shop: PetShop3D
var _vomit_overlay: VomitOverlay
var _pet: ShoulderPet3D
var _vomit_decals: Array[MeshInstance3D] = []
var _parrot_hint_timer: float = 0.0
var _pet_opp_debuff_timer: float = 0.0
var _club_menu: String = ""      # "" | "bar" | "pet"
var _club_menu_idx: int = 0
var _club_menu_items: Array[Dictionary] = []
var _near_vape_shop: bool = false

func _ready() -> void:
	_physics = PoolPhysics.new()
	_rules = PoolRules.new()

	_setup_environment_and_lights()
	_setup_camera()

	_room = PoolRoom3D.new()
	add_child(_room)

	_table = PoolTable3D.new()
	add_child(_table)

	_cue_stick = CueStick3D.new()
	_cue_stick.visible = false
	add_child(_cue_stick)

	_aim_guide = AimGuide3D.new()
	_aim_guide.visible = false
	add_child(_aim_guide)

	_fp_hands = FirstPersonHands3D.new()
	add_child(_fp_hands)

	_p1_model = PoolPlayer3D.new()
	_p1_model.configure_appearance(true)
	_p1_model.world_pos = Vector2(-2.05, 0.25)
	_p1_model.facing_yaw = -PI * 0.5
	add_child(_p1_model)

	_p2_model = PoolPlayer3D.new()
	_p2_model.configure_appearance(false)
	_p2_model.world_pos = Vector2(0.15, -1.72)
	_p2_model.facing_yaw = PI
	add_child(_p2_model)

	_tiger = ChineseTiger3D.new()
	add_child(_tiger)

	_sound = SoundGen.new()
	add_child(_sound)

	_net = PoolNetwork.new()
	add_child(_net)
	_connect_network_signals()

	_build_ball_nodes()
	_build_placement_ring()
	_build_cue_aura()
	_init_brawl_materials()
	_build_club_modules()

	_hud = PoolHUD.new()
	add_child(_hud)
	_connect_hud_signals()

	# Rack balls attractively behind the start menu
	_rules.rack_balls(_physics)
	_sync_ball_visuals()
	_hud.update_camera_label(_camera_mode)
	_hud.update_felt_label(_felt_theme)
	_hud.update_chalk(_cue_chalk)
	_update_character_visibility()
	_update_mouse_capture()

func _build_club_modules() -> void:
	# --- Economy & gameplay systems ---
	_economy = Economy.new()
	add_child(_economy)
	_alcohol = AlcoholSystem.new()
	add_child(_alcohol)
	_smoking = SmokingSystem.new()
	add_child(_smoking)
	_bhop = BunnyHop.new()

	# --- Club scenery zones (positions per docs/CLUB_SCENERY_API.md) ---
	_bar = BarZone3D.new()
	add_child(_bar)
	_bar.setup(Vector3(-3.42, PoolRoom3D.FLOOR_Y, 0.20), 90.0)  # counter along left wall

	_bartender = Bartender3D.new()
	_bartender.position = Vector3(-3.82, PoolRoom3D.FLOOR_Y, 0.20)
	_bartender.rotation.y = PI * 0.5  # faces +X toward the counter
	add_child(_bartender)

	_pole_dancer = PoleDancer3D.new()
	_pole_dancer.setup(Vector3(2.75, PoolRoom3D.FLOOR_Y, 0.15))
	add_child(_pole_dancer)
	_pole_dancer.set_dancing(true)

	_jacuzzi = JacuzziZone3D.new()
	_jacuzzi.setup(Vector3(0.0, PoolRoom3D.FLOOR_Y, 2.18))
	add_child(_jacuzzi)

	_vape_shop = VapeShop3D.new()
	_vape_shop.shop_position = Vector3(3.32, PoolRoom3D.FLOOR_Y, -2.55)  # right-back corner
	_vape_shop.economy = _economy
	add_child(_vape_shop)

	_shop_ui = ShopUI3D.new()
	add_child(_shop_ui)
	_shop_ui.setup(_vape_shop, _economy)

	_pet_shop = PetShop3D.new()
	_pet_shop.position = Vector3(-2.85, PoolRoom3D.FLOOR_Y, 2.62)  # left-front wall
	add_child(_pet_shop)

	_vomit_overlay = VomitOverlay.new()
	add_child(_vomit_overlay)

	# --- Signals ---
	_alcohol.vomit_triggered.connect(_on_local_vomit)
	_smoking.puff_taken.connect(_on_smoke_puff)
	_vape_shop.shop_opened.connect(func(): _update_mouse_capture())
	_vape_shop.shop_closed.connect(func(): _update_mouse_capture())
	_shop_ui.shop_ui_closed.connect(func(): _vape_shop.close_shop())
	if _net != null:
		_net.vomit_effect_received.connect(_on_remote_vomit)
		_net.smoke_effect_received.connect(_on_remote_smoke_puff)

func _club_update(delta: float) -> void:
	_alcohol.update(delta)
	_smoking.update(delta)
	_parrot_hint_timer = maxf(0.0, _parrot_hint_timer - delta)
	_pet_opp_debuff_timer = maxf(0.0, _pet_opp_debuff_timer - delta)
	# Pigeon: passive drunk reduction
	if _pet != null:
		var bon: Dictionary = _pet.get_effect_bonuses()
		if bon.has("drunk_reduction") and _alcohol.drunk_level > 0.0:
			_alcohol.set_drunk_level(_alcohol.drunk_level - float(bon["drunk_reduction"]) * delta)
	# Proximity checks
	var ws3 := Vector3(_walk_pos.x, 0.0, _walk_pos.y)
	_near_vape_shop = ws3.distance_to(Vector3(_vape_shop.shop_position.x, 0.0, _vape_shop.shop_position.z)) < 1.9
	# Close keyboard menus when walking away
	if _club_menu != "":
		var anchor := Vector2.ZERO
		if _club_menu == "bar":
			anchor = Vector2(-3.42, 0.20)
		else:
			anchor = Vector2(_pet_shop.position.x, _pet_shop.position.z)
		if ws3.distance_to(Vector3(anchor.x, 0.0, anchor.y)) > 2.3:
			_club_menu = ""
	# IQOS / vape charging station: hold G near the vape shop
	if _near_vape_shop and Input.is_key_pressed(KEY_G) and not _shop_ui.is_visible():
		_smoking.charge_station(delta)
	# Live HUD status
	var fx: String = ""
	for eff_id in _alcohol.get_active_effects().keys():
		fx += String(eff_id) + " "
	if _smoking.get_steadiness_buff() > 0.15:
		fx += "steel-hand "
	if _smoking.get_dizzy_shake() > 0.2:
		fx += "nicotine-dizzy "
	_hud.update_club_status(_alcohol.drunk_level / 100.0, _economy.get_money(), fx.strip_edges())

func _get_pet_bonus(key: String) -> float:
	if _pet == null:
		return 0.0
	var bon: Dictionary = _pet.get_effect_bonuses()
	return float(bon.get(key, 0.0)) if bon.has(key) else 0.0

func _get_pet_speed_mult() -> float:
	if _pet != null:
		var bon: Dictionary = _pet.get_effect_bonuses()
		if bon.has("move_speed_mult"):
			return float(bon["move_speed_mult"])
	return 1.0

# ---------------------------------------------------------------- interactions

func _club_interact() -> bool:
	if _camera_mode != PoolConstants.CameraMode.WALK_3D or _in_shot_stance:
		return false
	# Vape shop: open / close the shop UI
	if _near_vape_shop:
		if _shop_ui.is_visible():
			_shop_ui.close()
		else:
			_shop_ui.open()
			_vape_shop.open_shop()
		_sound.play_event("ui_click", 0.5)
		return true
	# Bar: open the drinks & snacks menu
	if _bar != null:
		for ip in _bar.get_interact_points():
			if Vector2(ip.x, ip.z).distance_to(_walk_pos) < 1.7:
				_club_menu = "bar"
				_club_menu_idx = 0
				_club_menu_items = _build_bar_menu_items()
				return true
	# Pet shop: open pet menu
	if Vector2(_pet_shop.position.x, _pet_shop.position.z).distance_to(_walk_pos) < 2.0:
		_club_menu = "pet"
		_club_menu_idx = 0
		_club_menu_items = _pet_shop.get_catalog()
		return true
	return false

func _build_bar_menu_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in _alcohol.get_menu().keys():
		var d: Dictionary = _alcohol.get_menu()[id]
		out.append({"kind": "drink", "id": id, "name": String(d["name"]), "price": int(d["price"]), "desc": String(d.get("desc", ""))})
	for id in _alcohol.get_snack_menu().keys():
		var s: Dictionary = _alcohol.get_snack_menu()[id]
		out.append({"kind": "snack", "id": id, "name": String(s["name"]), "price": int(s["price"]), "desc": String(s.get("desc", ""))})
	return out

func _club_menu_confirm() -> void:
	if _club_menu_items.is_empty() or _club_menu_idx >= _club_menu_items.size():
		return
	var it := _club_menu_items[_club_menu_idx]
	if not _economy.spend_money(int(it["price"])):
		_hud.show_toast("НЕ ХВАТАЕТ ДЕНЕГ", "$%d за «%s» — кошелёк пуст" % [int(it["price"]), String(it["name"])], true, 2.6)
		return
	if _club_menu == "bar":
		if String(it["kind"]) == "drink":
			_alcohol.order_drink(String(it["id"]))
			_bartender.start_pour()
			_hud.show_toast("ЗАКАЗ ПРИНЯТ", String(it["name"]) + " — «" + String(it["desc"]) + "»", false, 3.0)
		else:
			_alcohol.order_snack(String(it["id"]))
			_hud.show_toast("ЗАКУСКА", String(it["name"]) + " — трезвеешь быстрее", false, 2.6)
	else:
		_buy_pet(int(it["id"]))
	_club_menu = ""

func _buy_pet(pet_id: int) -> void:
	if _pet != null:
		_pet.queue_free()
		_pet = null
	var pet := ShoulderPet3D.new()
	pet.setup(pet_id)
	add_child(pet)
	var me_m: PoolPlayer3D = _p1_model if _get_local_player_idx() == 0 else _p2_model
	pet.attach_to_player(me_m, 0)
	pet.pet_effect_fired.connect(_on_pet_effect)
	_pet = pet
	var info := pet.get_catalog_info()
	_hud.show_toast("НОВЫЙ ПИТОМЕЦ", String(info["name"]) + " сел на плечо! (E у прилавка — сменить, он же циклит слот)", false, 3.4)

func _on_pet_effect(pet_id: int, effect_data: Dictionary) -> void:
	match String(effect_data.get("type", "")):
		"steal_coins":
			_economy.add_money(int(effect_data.get("amount", 5)))
			_hud.show_toast("ОБЕЗЬЯНА-ВОРОВКА", "+$%d укрались из чужих карманов!" % int(effect_data.get("amount", 5)), false, 2.6)
		"trajectory_hint", "show_hint", "hint":
			_parrot_hint_timer = 3.0
		"opponent_debuff", "crow_debuff":
			_pet_opp_debuff_timer = 10.0
			if _lan_mode:
				pass  # accuracy_debuff у соперника применяется в _execute_shot

func _update_club_menu_prompt() -> void:
	if _club_menu == "":
		return
	if _club_menu_idx >= _club_menu_items.size():
		_club_menu_idx = 0
	var it := _club_menu_items[_club_menu_idx]
	var lines := ""
	for i in range(_club_menu_items.size()):
		var mi := _club_menu_items[i]
		lines += ("▶ " if i == _club_menu_idx else "   ") + String(mi["name"]) + " — $" + str(int(mi["price"])) + "\n"
	var title := "БАР — [E] след.  [Q] пред.  [T] купить" if _club_menu == "bar" else "ЗООМАГАЗИН — [E] след.  [Q] пред.  [T] купить питомца"
	_hud.set_action_prompt(title + "\n" + lines + String(it.get("desc", "")))

# ---------------------------------------------------------------- vomit & smoke

func _on_local_vomit(world_pos: Vector3, net_payload: Dictionary) -> void:
	_vomit_overlay.trigger(2.2)
	_spawn_vomit_decal()
	_cam_shake = maxf(_cam_shake, 0.5)
	_sound.play_event("foul", 0.9)
	if _net != null:
		_net.send_vomit_effect(net_payload)

func _on_remote_vomit(payload: Dictionary) -> void:
	_alcohol.receive_remote_vomit(payload)

func _spawn_vomit_decal() -> void:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = randf_range(0.10, 0.16)
	disc.bottom_radius = randf_range(0.13, 0.20)
	disc.height = 0.008
	disc.radial_segments = 10
	mi.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(randf_range(0.45, 0.62), randf_range(0.52, 0.66), randf_range(0.10, 0.18), 0.92)
	mat.roughness = 0.35
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	# Splatter lands on the table felt (procedural decal)
	mi.position = Vector3(randf_range(-1.0, 1.0), PoolConstants.BALL_RADIUS * 2.0 + 0.004, randf_range(-0.55, 0.55))
	mi.rotation.y = randf() * TAU
	add_child(mi)
	_vomit_decals.append(mi)
	while _vomit_decals.size() > 12:
		var old: MeshInstance3D = _vomit_decals.pop_front()
		if old != null:
			old.queue_free()

func _on_smoke_puff(result: Dictionary) -> void:
	if bool(result.get("single", false)):
		return  # smolder handled below via burst sync
	# Reuse the existing vape cloud burst renderer with the item's config
	if int(result.get("type", 0)) == SmokingSystem.Item.VAPE:
		_vape_flavor_idx = clampi(int(result.get("flavor_idx", 0)), 0, VAPE_FLAVORS.size() - 1)
	else:
		_vape_flavor_idx = 0
	_vape_cloud_burst_left = maxi(6, int(result.get("count", 12)))
	_vape_cloud_burst_timer = float(result.get("interval", 0.036))
	if result.has("net") and not (result["net"] as Dictionary).is_empty():
		_net.send_smoke_puff(int(result["type"]), int(result.get("flavor_idx", 0)))

func _on_remote_smoke_puff(t: int, fl: int) -> void:
	_remote_vape_flavor_idx = clampi(fl, 0, VAPE_FLAVORS.size() - 1)
	_remote_vape_burst_left = 14
	_remote_vape_burst_timer = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _net != null:
			_net.disconnect_lan()
			_net.stop_discovery()

func _setup_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.045, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.27, 0.25)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.10

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Main overhead pool-lamp key light (gives crisp specular reflections on every ball)
	var dir_light := DirectionalLight3D.new()
	dir_light.rotation_degrees = Vector3(-74.0, 22.0, 0.0)
	dir_light.light_color = Color(1.0, 0.96, 0.89)
	dir_light.light_energy = 0.92
	dir_light.shadow_enabled = true
	dir_light.shadow_opacity = 0.45
	dir_light.shadow_blur = 2.0
	add_child(dir_light)

	# 3-shade billiard chandelier overhead warm spots matching PoolRoom3D shades
	for lx in [-0.74, 0.0, 0.74]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(lx, 1.42, 0.0)
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		spot.light_color = Color(1.0, 0.93, 0.78)
		spot.light_energy = 2.75
		spot.spot_range = 4.2
		spot.spot_angle = 54.0
		spot.spot_attenuation = 1.15
		add_child(spot)

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 56.0
	_camera.near = 0.04
	_camera.far = 35.0
	add_child(_camera)
	_camera.look_at_from_position(Vector3(-2.12, WALK_EYE_Y, 0.0), Vector3(0.0, 0.0, 0.0), Vector3.UP)

func _build_ball_nodes() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = PoolConstants.BALL_RADIUS
	sphere.height = PoolConstants.BALL_DIAMETER
	sphere.radial_segments = 48
	sphere.rings = 32

	var shadow_plane := PlaneMesh.new()
	var s_sz: float = PoolConstants.BALL_DIAMETER * 1.48
	shadow_plane.size = Vector2(s_sz, s_sz)

	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_texture = ProMeshGen.get_soft_shadow_texture()
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	for i in range(16):
		var mi := MeshInstance3D.new()
		mi.mesh = sphere
		mi.material_override = BallTextureGen.get_ball_material(i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		_ball_meshes.append(mi)

		var sh := MeshInstance3D.new()
		sh.mesh = shadow_plane
		sh.material_override = shadow_mat
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sh)
		_ball_shadows.append(sh)

func _build_placement_ring() -> void:
	_placement_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = PoolConstants.BALL_RADIUS * 1.15
	torus.outer_radius = PoolConstants.BALL_RADIUS * 1.42
	torus.rings = 28
	torus.ring_segments = 8
	_placement_ring.mesh = torus
	_placement_ring.scale = Vector3(1.0, 0.25, 1.0)
	_placement_ring_mat = StandardMaterial3D.new()
	_placement_ring_mat.albedo_color = Color(0.30, 0.95, 0.55, 0.85)
	_placement_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_placement_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_placement_ring.material_override = _placement_ring_mat
	_placement_ring.visible = false
	add_child(_placement_ring)

func _build_cue_aura() -> void:
	_cue_aura_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = PoolConstants.BALL_RADIUS * 1.05
	torus.outer_radius = PoolConstants.BALL_RADIUS * 1.48
	torus.rings = 28
	torus.ring_segments = 8
	_cue_aura_mesh.mesh = torus
	_cue_aura_mesh.scale = Vector3(1.0, 0.25, 1.0)
	_cue_aura_mat = StandardMaterial3D.new()
	_cue_aura_mat.albedo_color = Color(1.0, 0.45, 0.12, 0.85)
	_cue_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cue_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cue_aura_mesh.material_override = _cue_aura_mat
	_cue_aura_mesh.visible = false
	add_child(_cue_aura_mesh)

func _connect_hud_signals() -> void:
	_hud.start_game_requested.connect(_on_start_game)
	_hud.new_rack_requested.connect(_on_new_rack)
	_hud.return_to_menu_requested.connect(_on_return_to_menu)
	_hud.quit_game_requested.connect(_on_quit_game)
	_hud.camera_cycle_requested.connect(_cycle_camera)
	_hud.felt_cycle_requested.connect(_cycle_felt)
	_hud.mute_toggled.connect(func(m: bool): _sound.muted = m)
	_hud.spin_changed.connect(func(v: Vector2): _english_xy = v)
	_hud.chalk_requested.connect(_trigger_chalk_cue)
	_hud.vape_requested.connect(_trigger_vape)
	_hud.ui_sound_requested.connect(func(ev: String, intensity: float): _sound.play_event(ev, intensity))
	_hud.phone_state_changed.connect(func(_open: bool): _update_mouse_capture())
	_hud.decision_chosen.connect(_on_decision_chosen)
	_hud.lan_lobby_opened.connect(_on_lan_lobby_opened)
	_hud.lan_lobby_closed.connect(_on_lan_lobby_closed)
	_hud.lan_host_requested.connect(_on_lan_host_requested)
	_hud.lan_cancel_host_requested.connect(_on_lan_cancel_host_requested)
	_hud.lan_join_requested.connect(_on_lan_join_requested)
	_hud.lan_refresh_requested.connect(func(): _net.start_discovery())

func _connect_network_signals() -> void:
	_net.lan_host_started.connect(_on_lan_host_started)
	_net.lan_servers_updated.connect(_on_lan_servers_updated)
	_net.lan_connected.connect(_on_lan_connected)
	_net.lan_disconnected.connect(_on_lan_disconnected)
	_net.lan_error.connect(_on_lan_error)
	_net.rack_synced.connect(_on_net_rack_synced)
	_net.balls_snapshot_received.connect(_on_net_balls_snapshot)
	_net.cue_preview_received.connect(_on_net_cue_preview)
	_net.place_cue_requested.connect(_on_net_place_cue)
	_net.pocket_called_received.connect(_on_net_pocket_called)
	_net.shot_requested.connect(_on_net_shot_requested)
	_net.shot_started_received.connect(_on_net_shot_started)
	_net.turn_outcome_received.connect(_on_net_turn_outcome)
	_net.decision_requested.connect(_on_net_decision_requested)
	_net.new_rack_requested_net.connect(_on_net_new_rack_requested)
	_net.felt_theme_synced.connect(_on_net_felt_theme_synced)
	_net.remote_avatar_received.connect(_on_net_remote_avatar)
	_net.brawl_action_received.connect(_on_net_brawl_action)
	_net.tiger_sync_received.connect(_on_net_tiger_sync)
	_net.pet_tiger_requested.connect(_on_net_pet_tiger_requested)
	_net.chalk_effect_received.connect(_on_net_chalk_effect)
	_net.vape_effect_received.connect(_on_net_vape_effect)

func _is_lan_host() -> bool:
	return _lan_mode and _net.is_host

func _is_lan_client() -> bool:
	return _lan_mode and not _net.is_host

func _get_local_player_idx() -> int:
	if _lan_mode:
		return _net.local_player_idx
	if not _vs_ai:
		return _rules.current_player
	return 0

func _is_local_turn() -> bool:
	if _lan_mode:
		return _rules.current_player == _net.local_player_idx
	return not _is_current_turn_ai()

func _get_p1_name() -> String:
	if _lan_mode:
		return _net.host_name.to_upper()
	return "ИГРОК 1"

func _get_p2_name() -> String:
	if _lan_mode:
		return _net.client_name.to_upper()
	if not _vs_ai:
		return "ИГРОК 2"
	if _brawl_mode:
		return "БЕРСЕРК ИИ"
	if _tiger_mode:
		return "МАСТЕР ЦИ (ИИ)"
	match _ai_difficulty:
		PoolConstants.AIDifficulty.EASY: return "ИИ (НОВИЧОК)"
		PoolConstants.AIDifficulty.MEDIUM: return "ИИ (ЛЮБИТЕЛЬ)"
		_: return "ИИ (ПРОФИ)"

func _is_current_turn_ai() -> bool:
	return (not _lan_mode) and _vs_ai and _rules.current_player == 1

func _update_mouse_capture() -> void:
	var should_capture: bool = (
		_phase != PoolConstants.GamePhase.MENU
		and _phase != PoolConstants.GamePhase.GAME_OVER
		and _phase != PoolConstants.GamePhase.DECISION
		and not _hud.is_any_modal_open()
		and _camera_mode == PoolConstants.CameraMode.WALK_3D
		and not _cursor_unlocked_manually
		and not (_shop_ui != null and _shop_ui.is_visible())
	)
	if should_capture:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var show_crosshair: bool = should_capture and not _in_shot_stance
	_hud.set_crosshair_visible(show_crosshair)

func _on_start_game(game_mode: int, difficulty: int, felt_theme: int) -> void:
	_net.disconnect_lan()
	_net.stop_discovery()
	_lan_mode = false
	_hud.set_lan_mode(false)
	_p1_model.network_controlled = false
	_p2_model.network_controlled = false
	_vs_ai = (game_mode != PoolConstants.GameMode.CLASSIC_2P)
	_brawl_mode = (game_mode == PoolConstants.GameMode.BRAWL_AI)
	_tiger_mode = (game_mode == PoolConstants.GameMode.CHINESE_TIGER_AI)
	_ai_difficulty = difficulty
	_felt_theme = felt_theme
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)
	_cursor_unlocked_manually = false
	_player_upgrades = [{}, {}]
	_rules.reset_match()
	_start_rack(0)

func _on_new_rack() -> void:
	if _is_lan_client():
		_net.send_new_rack_request()
		_hud.show_toast("ЗАПРОС НОВОЙ ПАРТИИ", "Ожидаем старт новой пирамиды от хоста...", false, 2.6)
		return
	var next_breaker: int = (_rules.player_wins[0] + _rules.player_wins[1]) % 2
	_cursor_unlocked_manually = false
	_start_rack(next_breaker)

func _on_quit_game() -> void:
	_net.disconnect_lan()
	_net.stop_discovery()
	get_tree().quit()

func _on_return_to_menu() -> void:
	if _lan_mode or _net.is_active:
		_net.disconnect_lan()
	_net.stop_discovery()
	_lan_mode = false
	_brawl_mode = false
	_tiger_mode = false
	_hud.set_lan_mode(false)
	_hud.set_phone_open(false)
	_hud.set_power_gauge_visible(false)
	_hud.update_upgrades_summary(_get_p1_name(), _get_p2_name(), {}, {}, 0, false)
	_tiger.visible = false
	_clear_tiger_orbs()
	_clear_shockwaves()
	_reset_table_chaos_state()
	_player_upgrades = [{}, {}]
	_cue_aura_mesh.visible = false
	_remote_in_stance = false
	_remote_blocking = false
	_p1_model.network_controlled = false
	_p2_model.network_controlled = false
	_p1_model.world_y_offset = 0.0
	_p2_model.world_y_offset = 0.0
	_walk_y_offset = 0.0
	_walk_vel_y = 0.0
	_phase = PoolConstants.GamePhase.MENU
	_in_shot_stance = false
	_charging_drag = false
	_charging_space = false
	_shot_power = 0.0
	_cue_stick.visible = false
	_aim_guide.visible = false
	_fp_hands.hide_all()
	_placement_ring.visible = false
	_table.set_kitchen_highlight(false)
	_table.set_pocket_indicators(-1, false)
	_hud.set_action_prompt("")
	_clear_brawl_projectiles()
	_release_held_ball_back_to_table()
	_p1_model.brawl_armed = false
	_p2_model.brawl_armed = false
	_p1_model.reset_brawl_state()
	_p2_model.reset_brawl_state()
	_hud.show_menu(true)
	_p1_model.teleport_to(Vector2(-2.05, 0.25), Vector2.ZERO)
	_p2_model.teleport_to(Vector2(0.15, -1.72), Vector2.ZERO)
	_update_character_visibility()
	_update_mouse_capture()

func _start_rack(breaker: int) -> void:
	_rules.start_new_rack(breaker)
	_rules.rack_balls(_physics)
	_english_xy = Vector2.ZERO
	_hud.reset_spin_widget()
	_cue_chalk = 1.0
	_hud.update_chalk(_cue_chalk)
	_shot_power = 0.0
	_hud.update_power(0.0)
	_aim_dir = Vector2.RIGHT
	_in_shot_stance = false
	_remote_in_stance = false
	_walk_y_offset = 0.0
	_walk_vel_y = 0.0
	# Stand at the head of the table looking straight down the felt toward the triangle rack
	_walk_pos = Vector2(-2.12, 0.0)
	_walk_yaw = -PI * 0.5
	_walk_pitch = -0.34
	_p1_model.teleport_to(Vector2(-2.05, 0.0), Vector2.ZERO)
	_p2_model.teleport_to(Vector2(0.0, -1.75), Vector2.ZERO)
	_p1_model.world_y_offset = 0.0
	_p2_model.world_y_offset = 0.0
	_p1_model.reset_brawl_state()
	_p2_model.reset_brawl_state()
	_p1_model.brawl_armed = _brawl_mode
	_p2_model.brawl_armed = _brawl_mode
	_player_swing_cd = 0.0
	_player_throw_cd = 0.0
	_player_blocking = false
	_player_knock_vel = Vector2.ZERO
	_player_dizzy_timer = 0.0
	_cam_shake = 0.0
	_ai_harass_timer = 1.4
	_ai_attack_cd = 0.0
	_ai_chasing_player = false
	_ai_stagger_hits = 0
	_ai_stagger_decay = 0.0
	_held_ball_id = -1
	_held_ball_from_table = false
	_fp_hands.set_held_brawl_ball(-1)
	_clear_brawl_projectiles()
	_fp_hands.hide_all()
	_setup_tiger_mode_for_rack()
	_sync_ball_visuals()
	_enter_turn_phase()
	var bname := _get_p1_name() if breaker == 0 else _get_p2_name()
	if _is_lan_host():
		var toast_sub := "%s: ходите вокруг стола (WASD) и поставьте биток (ЛКМ)." % bname
		_net.send_rack_sync(_build_full_snapshot("НОВАЯ ПАРТИЯ — РАЗБОЙ!", toast_sub))
	if _brawl_mode:
		_hud.show_toast("БАРНЫЙ ХАОС — БЕЗ HP!", "[F] удар кием • [T] схватить/кинуть шар! • [G] мелок • [ПКМ] блок/отражение!", false, 4.5)
	elif _tiger_mode:
		_hud.show_toast("КИТАЙСКИЙ БИЛЬЯРД С ТИГРОМ!", "Собирайте Сферы Ци на столе и гладьте Тигра [V] для улучшений!", false, 4.5)
	else:
		_hud.show_toast("НОВАЯ ПАРТИЯ — РАЗБОЙ!", "%s: ходите вокруг стола (WASD) и поставьте биток (ЛКМ)." % bname, false, 3.6)

func _enter_turn_phase() -> void:
	_charging_drag = false
	_charging_space = false
	_shot_power = 0.0
	if _ensure_table_playable_invariant():
		return
	_hud.update_power(0.0, _get_player_power_mult(_rules.current_player))
	_hud.update_scoreboard(_get_p1_name(), _get_p2_name(), _rules, _physics)

	# Ensure cue ball is back on table if it was scratched
	var cue := _physics.balls[0]
	if cue.pocketed or cue.dropping:
		cue.pocketed = false
		cue.dropping = false
		cue.height = 0.0
		cue.reset_motion()
		var def_pos := Vector2(PoolConstants.HEAD_STRING_X - 0.14, 0.0)
		if not _physics.is_valid_ball_placement(def_pos, 0, _rules.behind_head_string):
			def_pos = _physics.find_respot_position(0)
		cue.pos = def_pos

	if _is_current_turn_ai():
		_phase = PoolConstants.GamePhase.AI_THINKING
		_in_shot_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_placement_ring.visible = false
		_table.set_kitchen_highlight(false)
		_table.set_pocket_indicators(-1, false)
		_ai_stage = 1
		_ai_timer = 0.45
		_hud.update_status("ХОД СОПЕРНИКА", "%s осматривает стол и подходит к битку..." % _get_p2_name())
		_hud.set_action_prompt("WASD — свободно ходите вокруг стола и наблюдайте за соперником")
		_update_character_visibility()
		_update_mouse_capture()
		return

	if _lan_mode and not _is_local_turn():
		_phase = PoolConstants.GamePhase.WAITING_OPPONENT
		_in_shot_stance = false
		_remote_in_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_placement_ring.visible = false
		_table.set_kitchen_highlight(_rules.ball_in_hand and _rules.behind_head_string)
		_table.set_pocket_indicators(_rules.called_pocket, _rules.called_pocket != -1)
		var opp_name := _get_p1_name() if _rules.current_player == 0 else _get_p2_name()
		if _rules.ball_in_hand:
			_hud.update_status("ХОД СОПЕРНИКА", "%s ставит биток на стол..." % opp_name)
		else:
			_hud.update_status("ХОД СОПЕРНИКА", "%s целится и готовится к удару..." % opp_name)
		_hud.set_action_prompt("WASD — свободно ходите вокруг стола и наблюдайте за соперником")
		_update_character_visibility()
		_update_mouse_capture()
		return

	# Human player turn: send opponent character politely to a watching spot away from cue ball (offline only)
	if not _lan_mode:
		var opp_model := _p2_model if _rules.current_player == 0 else _p1_model
		var watch_z: float = -1.75 if _physics.balls[0].pos.y >= 0.0 else 1.75
		var watch_x: float = clampf(-_physics.balls[0].pos.x * 0.5, -1.2, 1.2)
		opp_model.walk_to(Vector2(watch_x, watch_z))

	# Human player turn
	if _rules.ball_in_hand:
		_phase = PoolConstants.GamePhase.PLACE_CUE_BALL
		_in_shot_stance = false
		_can_reposition_cue = true
		_cue_stick.visible = false
		_aim_guide.visible = false
		_placement_ring.visible = true
		_table.set_kitchen_highlight(_rules.behind_head_string)
		_table.set_pocket_indicators(-1, false)
		if _rules.is_break_shot:
			_hud.update_status("РАЗБОЙ ПИРАМИДЫ", "Наведите взгляд на зону дома и нажмите ЛКМ")
			_hud.set_action_prompt("WASD: ходить | Наведите прицел на сукно за линией дома → [ЛКМ] поставить биток")
		elif _rules.behind_head_string:
			_hud.update_status("БИТОК С РУКИ (ЗА ЛИНИЕЙ)", "Поставьте биток за линией дома (ЛКМ)")
			_hud.set_action_prompt("Наведите взгляд на зону дома → [ЛКМ] поставить биток")
		else:
			_hud.update_status("БИТОК С РУКИ", "Обойдите стол и поставьте биток в любое место (ЛКМ)")
			_hud.set_action_prompt("WASD: обойти стол | Наведите на сукно → [ЛКМ] поставить биток")
		_update_character_visibility()
		_update_mouse_capture()
	else:
		_can_reposition_cue = false
		_enter_aiming_phase(false)

func _enter_aiming_phase(start_in_stance: bool) -> void:
	_phase = PoolConstants.GamePhase.AIMING
	_placement_ring.visible = false
	_table.set_kitchen_highlight(false)

	if _camera_mode == PoolConstants.CameraMode.WALK_3D:
		_in_shot_stance = start_in_stance
		if start_in_stance:
			_enter_shot_stance()
		else:
			_cue_stick.visible = false
			_aim_guide.visible = false
			_fp_hands.hide_all()
			_point_aim_at_nearest_legal_ball()
	else:
		_in_shot_stance = false
		_cue_stick.visible = true
		_aim_guide.visible = true
		_fp_hands.hide_all()
		_point_aim_at_nearest_legal_ball()

	_update_character_visibility()
	_refresh_aim_status_and_pockets()
	_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
	_update_mouse_capture()

func _enter_shot_stance() -> void:
	_release_held_ball_back_to_table()
	_in_shot_stance = true
	_walk_y_offset = 0.0
	_walk_vel_y = 0.0
	_cue_stick.visible = true
	_aim_guide.visible = true
	_stance_height = 0.28
	_stance_dist = 0.86

	# Aim naturally from where the player was standing toward the cue ball!
	var cue := _physics.balls[0]
	var from_walk: Vector2 = cue.pos - _walk_pos
	if from_walk.length() > 0.12:
		_aim_dir = from_walk.normalized()
	else:
		_point_aim_at_nearest_legal_ball()

	_refresh_aim_status_and_pockets()
	_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
	_update_mouse_capture()

func _exit_shot_stance() -> void:
	if not _in_shot_stance:
		return
	_in_shot_stance = false
	_charging_drag = false
	_charging_space = false
	_shot_power = 0.0
	_hud.update_power(0.0)
	_cue_stick.visible = false
	_aim_guide.visible = false
	_fp_hands.hide_all()

	# Place standing position smoothly behind the cue ball (pushed safely outside the table)
	var cue := _physics.balls[0]
	var stand_cand := cue.pos - _aim_dir * 0.95
	_walk_pos = _resolve_walk_collision(stand_cand, _walk_pos)
	# Face the cue ball seamlessly so there is zero camera snap!
	var to_cue := cue.pos - _walk_pos
	if to_cue.length() > 0.05:
		_walk_yaw = atan2(-to_cue.x, -to_cue.y)
		_walk_pitch = -0.36

	_refresh_aim_status_and_pockets()
	_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
	_update_mouse_capture()

func _point_aim_at_nearest_legal_ball() -> void:
	var cue := _physics.balls[0]
	if _rules.is_break_shot:
		_aim_dir = (Vector2(PoolConstants.FOOT_SPOT_X, 0.0) - cue.pos).normalized()
		return
	var best_d: float = 999.0
	var best_dir: Vector2 = _aim_dir
	for id in range(1, 16):
		var b := _physics.balls[id]
		if b.pocketed or b.dropping:
			continue
		if _rules.is_legal_first_target(_physics, _rules.current_player, id):
			var d: float = cue.pos.distance_to(b.pos)
			if d < best_d:
				best_d = d
				best_dir = (b.pos - cue.pos).normalized()
	_aim_dir = best_dir

func _refresh_aim_status_and_pockets() -> void:
	var pname := _get_p1_name() if _rules.current_player == 0 else _get_p2_name()
	var on_eight := _rules.is_player_on_eight(_physics, _rules.current_player)

	if _camera_mode == PoolConstants.CameraMode.WALK_3D:
		if _in_shot_stance:
			if on_eight and _rules.called_pocket == -1:
				_hud.set_action_prompt("УДАР ПО 8-КЕ: выберите лузу клавишами [1–6] • [ПКМ / E] встать")
			elif _brawl_mode:
				_hud.set_action_prompt("Стойка: [ЛКМ назад / Пробел] удар • [F] отбиться кием! • [ПКМ / E] встать")
			else:
				_hud.set_action_prompt("Стойка: [Зажать ЛКМ назад / Пробел] удар • [Shift] микро-прицел • [ПКМ / E] встать")
		else:
			var rep_txt: String = " • [R] переставить биток" if _can_reposition_cue else ""
			if _brawl_mode:
				if _held_ball_id != -1:
					_hud.set_action_prompt("В РУКЕ ШАР #%d! [T / ЛКМ] ШВЫРНУТЬ! • [F] кий • [ПКМ] блок • [X] мел" % _held_ball_id)
				else:
					_hud.set_action_prompt("ХАОС: [F] кий • [T] шар • [G] мелок • [ПКМ] блок • [X] мел • [E] к битку" + rep_txt)
			elif _tiger_mode:
				_hud.set_action_prompt("КИТАЙСКИЙ С ТИГРОМ: [V] погладить тигра • [X] мел • [Shift] спринт • [Пробел] прыжок • [E] к битку" + rep_txt)
			elif on_eight and _rules.called_pocket == -1:
				_hud.set_action_prompt("WASD + Shift/Пробел • [1–6 / Q] луза для 8-ки • [X] мел • [E / ЛКМ] к удару")
			else:
				_hud.set_action_prompt("WASD + [Shift] спринт + [Пробел] прыжок • [X] натереть кий • [E / ЛКМ] к удару" + rep_txt)
	else:
		_hud.set_action_prompt("")

	if _rules.is_break_shot:
		_hud.update_status("РАЗБОЙ — " + pname, "Подойдите к битку и нажмите E / ЛКМ для удара")
		_table.set_pocket_indicators(-1, false)
	elif on_eight:
		if _rules.called_pocket == -1:
			_hud.update_status("УДАР ПО 8-КЕ — " + pname, "Закажите лузу клавишами 1–6 (или Q глядя на лузу)!")
		else:
			var pnames := PoolConstants.get_pocket_names_ru()
			_hud.update_status("8-КА → " + pnames[_rules.called_pocket].to_upper(), "Цельтесь и бейте! Клавиши 1–6 меняют лузу.")
		_table.set_pocket_indicators(_rules.called_pocket, true, _hovered_pocket)
	else:
		if _rules.is_table_open():
			_hud.update_status("ОТКРЫТЫЙ СТОЛ — " + pname, "Забейте сплошной (1–7) или полосатый (9–15)")
		else:
			var grp_txt := "Сплошные (1–7)" if _rules.player_groups[_rules.current_player] == PoolConstants.BallGroup.SOLIDS else "Полосатые (9–15)"
			_hud.update_status(pname + " • " + grp_txt, "Осмотрите стол и выполните удар")
		_table.set_pocket_indicators(_rules.called_pocket, _rules.called_pocket != -1, _hovered_pocket)

func _physics_process(delta: float) -> void:
	if _phase == PoolConstants.GamePhase.SIMULATING:
		if _is_lan_client():
			return
		_physics.step(delta)
		if _tiger_mode:
			_check_tiger_orb_pickups()
			if _physics.frost_saved_cue:
				_physics.frost_saved_cue = false
				_spawn_shockwave(_physics.balls[0].pos, Color(0.55, 0.92, 1.0), 0.36)
				_hud.show_toast("ЛЕДЯНОЙ ЩИТ СПАС БИТОК!", "Биток отскочил от лузы без фола!", false, 2.5)
			if _physics.explosive_triggered:
				_physics.explosive_triggered = false
				_cam_shake = maxf(_cam_shake, 0.62)
				_spawn_shockwave(_physics.explosive_pos, Color(1.0, 0.35, 0.25), 0.72)
				_spawn_chalk_puff(Vector3(_physics.explosive_pos.x, 0.08, _physics.explosive_pos.y))
		_drain_audio_events()
		_sync_ball_visuals()
		if _is_lan_host():
			_net_sim_sync_accum += delta
			if _net_sim_sync_accum >= 0.033:
				_net_sim_sync_accum = 0.0
				_net.send_balls_snapshot(_physics.serialize_balls(), _net_audio_batch)
				_net_audio_batch = []
		if not _physics.is_any_ball_moving() and _table_tilt_cur.length() < 0.02 and _table_vortex_timer <= 0.0:
			if _is_lan_host():
				_net.send_balls_snapshot(_physics.serialize_balls(), _net_audio_batch)
				_net_audio_batch = []
			_on_shot_settled()
	elif _tiger_mode and not _is_lan_client() and _phase != PoolConstants.GamePhase.MENU and _phase != PoolConstants.GamePhase.GAME_OVER:
		# Chaos Table Tilt / Vortex / Pop moves balls live even outside regular shots!
		var chaos_moving: bool = (
			_physics.table_gravity.length_squared() > 0.001
			or _physics.vortex_strength > 0.001
			or _physics.is_any_ball_moving()
		)
		if chaos_moving and _phase != PoolConstants.GamePhase.PLACE_CUE_BALL:
			_physics.step(delta)
			_check_tiger_orb_pickups()
			_drain_audio_events()
			_handle_tiger_chaos_pockets()
			if _phase == PoolConstants.GamePhase.GAME_OVER:
				return
			_sync_ball_visuals()
			if _is_lan_host():
				_net_sim_sync_accum += delta
				if _net_sim_sync_accum >= 0.033:
					_net_sim_sync_accum = 0.0
					_net.send_balls_snapshot(_physics.serialize_balls(), _net_audio_batch)
					_net_audio_batch = []

func _process(delta: float) -> void:
	_update_mouse_capture()
	if _alcohol != null and _smoking != null:
		_club_update(delta)
	_is_walking_this_frame = false
	_is_sprinting_this_frame = false

	if _player_swing_cd > 0.0:
		_player_swing_cd = maxf(0.0, _player_swing_cd - delta)
	if _player_throw_cd > 0.0:
		_player_throw_cd = maxf(0.0, _player_throw_cd - delta)
	if _tiger_pet_cd > 0.0:
		_tiger_pet_cd = maxf(0.0, _tiger_pet_cd - delta)
	if _ai_attack_cd > 0.0:
		_ai_attack_cd = maxf(0.0, _ai_attack_cd - delta)
	if _ai_stagger_decay > 0.0:
		_ai_stagger_decay = maxf(0.0, _ai_stagger_decay - delta)
		if _ai_stagger_decay <= 0.0:
			_ai_stagger_hits = 0
	if _player_dizzy_timer > 0.0:
		_player_dizzy_timer = maxf(0.0, _player_dizzy_timer - delta)
	if _cam_shake > 0.0:
		_cam_shake = maxf(0.0, _cam_shake - delta * 2.8)

	# Player knockback slide from cue whacks
	if _player_knock_vel.length_squared() > 0.001:
		_walk_pos = _resolve_walk_collision(_walk_pos + _player_knock_vel * delta, _walk_pos)
		_player_knock_vel = _player_knock_vel.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))

	if _phase != PoolConstants.GamePhase.MENU and not _hud.is_any_modal_open():
		if _camera_mode == PoolConstants.CameraMode.WALK_3D:
			_process_walk_movement(delta)
		else:
			_process_orbit_keys(delta)
	_mouse_yaw_delta = 0.0

	_update_camera(delta)

	# Update dust puffs, vape smoke clouds & 3D shockwaves
	_update_dust_puffs(delta)
	_update_vape_puffs(delta)
	_update_shockwaves(delta)
	_update_table_tilt_visuals(delta)

	if _vape_cd > 0.0:
		_vape_cd = maxf(0.0, _vape_cd - delta)
	if _vape_orbit_exhale_timer > 0.0:
		_vape_orbit_exhale_timer -= delta
		if _vape_orbit_exhale_timer <= 0.0:
			_start_vape_exhale()
	if _vape_cloud_burst_left > 0:
		_vape_cloud_burst_timer -= delta
		if _vape_cloud_burst_timer <= 0.0:
			_vape_cloud_burst_timer = 0.036
			_vape_cloud_burst_left -= 1
			_spawn_vape_smoke_puff(false, _vape_flavor_idx)
	if _remote_vape_exhale_timer > 0.0:
		_remote_vape_exhale_timer -= delta
		if _remote_vape_exhale_timer <= 0.0:
			_sound.play_event("vape_exhale", 0.78)
			_remote_vape_burst_left = 18
			_remote_vape_burst_timer = 0.0
	if _remote_vape_burst_left > 0:
		_remote_vape_burst_timer -= delta
		if _remote_vape_burst_timer <= 0.0:
			_remote_vape_burst_timer = 0.038
			_remote_vape_burst_left -= 1
			_spawn_vape_smoke_puff(true, _remote_vape_flavor_idx)

	if _phase == PoolConstants.GamePhase.MENU:
		_hud.set_power_gauge_visible(false)
		_p1_model.set_idle_watching(Vector3(0.0, 0.0, 0.0))
		_p2_model.set_idle_watching(Vector3(0.0, 0.0, 0.0))
		return

	# Show Pro Vertical Power Gauge whenever aiming, charging, or watching opponent aim!
	var show_gauge: bool = (
		(_phase == PoolConstants.GamePhase.AIMING and (_in_shot_stance or _camera_mode == PoolConstants.CameraMode.ORBIT_3D or _charging_drag or _charging_space))
		or (_phase == PoolConstants.GamePhase.WAITING_OPPONENT and _remote_in_stance)
		or (_phase == PoolConstants.GamePhase.AI_THINKING and _ai_stage == 3)
	)
	_hud.set_power_gauge_visible(show_gauge and not _hud.is_phone_open())

	# First-person 3D vape pod view & volumetric exhale trigger
	if _fp_hands.is_vaping() and _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
		_fp_hands.update_vape_view(_camera.global_transform)
		if _fp_hands.consume_vape_exhale_ready():
			_start_vape_exhale()

	# First-person cue chalking view & blue powder puffs
	if _fp_hands.is_chalking() and _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
		_fp_hands.update_chalk_view(_camera.global_transform)
		_chalk_dust_timer -= delta
		if _chalk_dust_timer <= 0.0:
			_chalk_dust_timer = 0.14
			_spawn_chalk_puff(_fp_hands.get_chalk_tip_world_pos())

	if _lan_mode and _net.is_in_match:
		_net_avatar_sync_accum += delta
		if _net_avatar_sync_accum >= 0.05:
			_net_avatar_sync_accum = 0.0
			var is_local_aiming: bool = (_phase == PoolConstants.GamePhase.AIMING) and (_in_shot_stance or _camera_mode == PoolConstants.CameraMode.ORBIT_3D)
			_net.send_avatar_pose(_walk_pos, _walk_yaw, _is_walking_this_frame, is_local_aiming, _aim_dir, _shot_power, _english_xy, _walk_y_offset, _is_sprinting_this_frame, _player_blocking)

	if _brawl_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
		_update_brawl_projectiles(delta)
		if not _lan_mode:
			_update_ai_brawl_harassment(delta)
		# Show carried melee cue & hands whenever standing in WALK_3D (except during ball placement, chalking or vaping)
		if _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance and _phase != PoolConstants.GamePhase.PLACE_CUE_BALL and not _fp_hands.is_chalking() and not _fp_hands.is_vaping():
			_fp_hands.update_brawl_view(_camera.global_transform, _is_walking_this_frame, _player_blocking, _is_sprinting_this_frame)
		else:
			_player_blocking = false

	if _tiger_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
		_update_tiger_mode(delta)

	# Keep watching characters looking at the cue ball / action on the table
	var cue_3d := Vector3(_physics.balls[0].pos.x, PoolConstants.BALL_RADIUS, _physics.balls[0].pos.y)
	if _phase == PoolConstants.GamePhase.SIMULATING:
		_p1_model.set_idle_watching(cue_3d)
		if not _brawl_mode or not _ai_chasing_player:
			_p2_model.set_idle_watching(cue_3d)
	elif _phase != PoolConstants.GamePhase.AI_THINKING and _phase != PoolConstants.GamePhase.WAITING_OPPONENT:
		var idle_m := _p2_model if _rules.current_player == 0 else _p1_model
		if not (_brawl_mode and idle_m == _p2_model and _ai_chasing_player):
			idle_m.set_idle_watching(cue_3d)

	if _phase == PoolConstants.GamePhase.PLACE_CUE_BALL:
		if _camera_mode == PoolConstants.CameraMode.WALK_3D:
			_update_gaze_ball_placement()
		if _lan_mode and _net.is_in_match:
			_net_cue_preview_accum += delta
			if _net_cue_preview_accum >= 0.06:
				_net_cue_preview_accum = 0.0
				_net.send_cue_preview(_physics.balls[0].pos)

	if _phase == PoolConstants.GamePhase.WAITING_OPPONENT:
		if _remote_in_stance and not _rules.ball_in_hand:
			_cue_stick.visible = true
			_cue_stick.update_pose(_physics.balls[0].pos, _remote_aim_dir, _remote_shot_power, _remote_english_xy)
			_hud.update_power(_remote_shot_power, _get_player_power_mult(_rules.current_player))
		else:
			_cue_stick.visible = false
		return

	if _phase == PoolConstants.GamePhase.AI_THINKING:
		_step_ai(delta)
		return

	if _phase == PoolConstants.GamePhase.AIMING:
		_process_spin_keys(delta)

		# Spacebar power charge oscillation
		if _charging_space:
			_shot_power += _space_dir * delta * 1.05
			if _shot_power >= 1.0:
				_shot_power = 1.0
				_space_dir = -1.0
			elif _shot_power <= 0.05:
				_shot_power = 0.05
				_space_dir = 1.0
			_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))

		# Hover pocket detection via center gaze when walking in 3D
		if _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
			var gaze_pt := _raycast_table_plane(_get_aim_screen_pos())
			_hovered_pocket = _find_pocket_at_point(gaze_pt)
			if _rules.is_player_on_eight(_physics, _rules.current_player):
				_table.set_pocket_indicators(_rules.called_pocket, true, _hovered_pocket)
			# Parrot trajectory hint: flash the aim guide for 3 s while walking
			if _parrot_hint_timer > 0.0:
				_aim_guide.visible = true
				_update_aiming_visuals()
			elif _aim_guide.visible:
				_aim_guide.visible = false

		if _in_shot_stance or _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
			_update_aiming_visuals()

func _process_walk_movement(delta: float) -> void:
	# Walk freely around the table whenever NOT locked into cue stance!
	if _in_shot_stance:
		# Pressing W/S while in stance smoothly stands you up if not charging a shot
		if not _charging_drag and not _charging_space:
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S):
				_exit_shot_stance()
				return
			# A/D gently micro-orbits cue stance around the cue ball!
			var rot_in: float = 0.0
			if Input.is_key_pressed(KEY_A):
				rot_in -= 1.0
			if Input.is_key_pressed(KEY_D):
				rot_in += 1.0
			if absf(rot_in) > 0.0:
				var spd: float = 0.16 if Input.is_key_pressed(KEY_SHIFT) else 0.65
				_aim_dir = _aim_dir.rotated(rot_in * spd * delta).normalized()
		return

	# Vertical Jump physics (Spacebar!)
	if _walk_y_offset > 0.0 or _walk_vel_y != 0.0:
		_walk_vel_y -= JUMP_GRAVITY * delta
		_walk_y_offset += _walk_vel_y * delta
		if _walk_y_offset <= 0.0:
			_walk_y_offset = 0.0
			_walk_vel_y = 0.0
			_sound.play_event("land", 0.72)

	var fwd_in: float = 0.0
	var side_in: float = 0.0
	_bhop.set_jump_held(Input.is_key_pressed(KEY_SPACE) and _walk_y_offset <= 0.01)
	if Input.is_key_pressed(KEY_W):
		fwd_in += 1.0
	if Input.is_key_pressed(KEY_S):
		fwd_in -= 1.0
	if Input.is_key_pressed(KEY_D):
		side_in += 1.0
	if Input.is_key_pressed(KEY_A):
		side_in -= 1.0

	if absf(fwd_in) > 0.0 or absf(side_in) > 0.0:
		_is_walking_this_frame = true
		_is_sprinting_this_frame = Input.is_key_pressed(KEY_SHIFT)
		# Camera forward in XZ plane from _walk_yaw (yaw=0 looks along -Z)
		var fwd := Vector2(-sin(_walk_yaw), -cos(_walk_yaw))
		var right := Vector2(cos(_walk_yaw), -sin(_walk_yaw))
		var move_dir := (fwd * fwd_in + right * side_in).normalized()
		# BunnyHop (CS:GO air-strafe) + club modifiers (alcohol / pet penguin)
		var spd_mult: float = _alcohol.move_speed_mult * _get_pet_speed_mult()
		var base_walk: float = WALK_SPEED * spd_mult
		var bhop_res := _bhop.process_movement(delta, Vector2(side_in, fwd_in), _mouse_yaw_delta, _walk_y_offset <= 0.01, base_walk, SPRINT_MULT)
		if bhop_res["jumped"] and _walk_y_offset <= 0.01:
			_walk_vel_y = JUMP_VELOCITY
			_sound.play_event("jump", 0.78)
		var bvel: Vector2 = bhop_res["velocity"]
		var move_vel: Vector2 = move_dir * base_walk
		if bvel.length() > 0.05:
			move_vel = right * bvel.x + fwd * bvel.y  # wish-space (side, fwd) -> world XZ
		var desired := _walk_pos + move_vel * delta
		_walk_pos = _resolve_walk_collision(desired, _walk_pos)
		if _walk_y_offset <= 0.01:
			_walk_bob_t += delta * (13.5 if _is_sprinting_this_frame else 8.2)

func _resolve_walk_collision(desired: Vector2, prev: Vector2) -> Vector2:
	# 1. Clamp inside room walls (leaving room for corner furniture)
	var p := Vector2(
		clampf(desired.x, -ROOM_BOUND_X, ROOM_BOUND_X),
		clampf(desired.y, -ROOM_BOUND_Z, ROOM_BOUND_Z)
	)
	# 2. Smooth sliding around the 9-foot table exclusion box
	if absf(p.x) < TABLE_BLOCK_X and absf(p.y) < TABLE_BLOCK_Z:
		# Try sliding along X only or Z only first
		var slide_x := Vector2(p.x, prev.y)
		var slide_z := Vector2(prev.x, p.y)
		var ok_x: bool = not (absf(slide_x.x) < TABLE_BLOCK_X and absf(slide_x.y) < TABLE_BLOCK_Z)
		var ok_z: bool = not (absf(slide_z.x) < TABLE_BLOCK_X and absf(slide_z.y) < TABLE_BLOCK_Z)
		if ok_x and not ok_z:
			return slide_x
		elif ok_z and not ok_x:
			return slide_z
		# Push out along shallowest penetration axis
		var pen_x: float = TABLE_BLOCK_X - absf(p.x)
		var pen_z: float = TABLE_BLOCK_Z - absf(p.y)
		if pen_x < pen_z:
			p.x = TABLE_BLOCK_X * (1.0 if p.x >= 0.0 else -1.0)
		else:
			p.y = TABLE_BLOCK_Z * (1.0 if p.y >= 0.0 else -1.0)
	return p

func _process_orbit_keys(delta: float) -> void:
	var rot: float = 0.0
	if Input.is_key_pressed(KEY_A):
		rot -= 1.0
	if Input.is_key_pressed(KEY_D):
		rot += 1.0
	var tilt: float = 0.0
	if Input.is_key_pressed(KEY_W):
		tilt += 1.0
	if Input.is_key_pressed(KEY_S):
		tilt -= 1.0
	_orbit_yaw += rot * 1.35 * delta
	_orbit_pitch = clampf(_orbit_pitch + tilt * 0.9 * delta, 0.24, 1.05)

func _process_spin_keys(delta: float) -> void:
	if _hud.is_any_modal_open():
		return
	var s_in := Vector2.ZERO
	# Arrow keys are completely decoupled from spin (Arrow Up [↑] is exclusively the CS:GO Smartphone!).
	# Use I / J / K / L or drag the bottom-left SpinWidget to adjust spin!
	if Input.is_key_pressed(KEY_I):
		s_in.y += 1.0
	if Input.is_key_pressed(KEY_K):
		s_in.y -= 1.0
	if Input.is_key_pressed(KEY_L):
		s_in.x += 1.0
	if Input.is_key_pressed(KEY_J):
		s_in.x -= 1.0
	if s_in.length_squared() > 0.0:
		var nv := _english_xy + s_in.normalized() * delta * 1.15
		if nv.length() > SpinWidget.MAX_SPIN_R:
			nv = nv.normalized() * SpinWidget.MAX_SPIN_R
		_english_xy = nv
		_hud.set_spin_value(_english_xy)

func _update_gaze_ball_placement() -> void:
	var hit := _raycast_table_plane(_get_aim_screen_pos())
	if hit.x < 900.0:
		var clamped := _physics.clamp_placement_to_table(hit, _rules.behind_head_string)
		_physics.balls[0].pos = clamped
		_sync_ball_visuals()
		var ok := _physics.is_valid_ball_placement(clamped, 0, _rules.behind_head_string)
		_placement_ring.position = Vector3(clamped.x, 0.004, clamped.y)
		_placement_ring_mat.albedo_color = Color(0.28, 0.96, 0.54, 0.85) if ok else Color(1.0, 0.28, 0.25, 0.9)
		_fp_hands.update_ball_in_hand(clamped, _walk_pos)

func _step_ai(delta: float) -> void:
	# If AI is stunned or KO'd in Brawl mode, pause its turn!
	if _brawl_mode and _p2_model.is_stunned_or_ko():
		_cue_stick.visible = false
		_aim_guide.visible = false
		return

	# In Brawl mode, if player rushes close during AI's turn, AI aggressively counter-attacks!
	if _brawl_mode and _ai_attack_cd <= 0.0:
		var dist_p := _p2_model.world_pos.distance_to(_walk_pos)
		if dist_p < 2.05:
			_cue_stick.visible = false
			_aim_guide.visible = false
			if dist_p < 1.85:
				_perform_ai_melee_attack()
			else:
				_p2_model.trigger_cue_swing(_walk_pos)
				_throw_billiard_ball(false)
			_ai_stage = 1
			_ai_timer = 0.45
			return

	if _ai_stage == 1:
		_ai_timer -= delta
		if _ai_timer <= 0.0:
			if _rules.ball_in_hand:
				var pos := PoolAI.choose_ball_in_hand_position(_physics, _rules, _rules.current_player)
				_physics.balls[0].pos = pos
				_sync_ball_visuals()
			_ai_pending_shot = PoolAI.compute_shot(_physics, _rules, _rules.current_player, _ai_difficulty)
			_aim_dir = _ai_pending_shot["dir"]
			_english_xy = _ai_pending_shot["english"]
			var cp: int = _ai_pending_shot["called_pocket"]
			if _rules.is_player_on_eight(_physics, _rules.current_player) and cp != -1:
				_rules.called_pocket = cp
				_table.set_pocket_indicators(cp, true)
				var pnames := PoolConstants.get_pocket_names_ru()
				_hud.show_toast("ИИ ЗАКАЗЫВАЕТ 8-КУ", pnames[cp], false, 2.4)
			# Walk AI character smoothly around the pool table to the shot spot!
			var cue_pos := _physics.balls[0].pos
			var stand_pos := cue_pos - _aim_dir * 0.94
			_p2_model.walk_to(stand_pos)
			_ai_stage = 2
			_hud.update_status("ХОД СОПЕРНИКА", "%s обходит стол к позиции удара..." % _get_p2_name())
	elif _ai_stage == 2:
		# Wait for AI human character to finish walking around the table
		if not _p2_model.is_walking():
			_cue_stick.visible = true
			_aim_guide.visible = true
			_ai_stage = 3
			_ai_timer = 1.15
			_hud.update_status("ХОД СОПЕРНИКА", "%s наклоняется к кию и целится..." % _get_p2_name())
	elif _ai_stage == 3:
		_ai_timer -= delta
		var target_p: float = _ai_pending_shot["power"]
		var frac: float = clampf(1.0 - _ai_timer / 1.15, 0.0, 1.0)
		# Realistic feathering practice stroke followed by smooth pullback
		var anim_power: float = sin(frac * PI * 3.0) * 0.14 if frac < 0.45 else target_p * ease((frac - 0.45) / 0.55, -1.5)
		_shot_power = maxf(0.0, anim_power)
		_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
		_p2_model.set_aiming_pose(_physics.balls[0].pos, _aim_dir, _shot_power)
		_update_aiming_visuals()
		if _ai_timer <= 0.0:
			_ai_stage = 0
			_p2_model.trigger_strike()
			_execute_shot(_aim_dir, target_p, _english_xy)

func _input(event: InputEvent) -> void:
	# Intercept Arrow Up [↑] BEFORE Godot GUI focus navigation (ui_up) can eat it!
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_UP:
			if _phase != PoolConstants.GamePhase.MENU and not _hud.is_lan_lobby_open() and not _hud.is_pause_open() and not _hud.is_rules_open() and not _hud.is_upgrades_open():
				if _charging_drag or _charging_space:
					_cancel_charge()
				_hud.toggle_phone()
				_update_mouse_capture()
				get_viewport().set_input_as_handled()
				return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			# Vape Shop UI captures keys while open (ESC / E closes it)
			if _shop_ui != null and _shop_ui.is_visible():
				if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_E:
					_shop_ui.close()
					_vape_shop.close_shop()
					_update_mouse_capture()
				return
			if ke.keycode == KEY_H and not _hud.is_lan_lobby_open():
				_hud.toggle_rules()
				_update_mouse_capture()
				return
			if ke.keycode == KEY_U and _tiger_mode and not _hud.is_lan_lobby_open() and _phase != PoolConstants.GamePhase.MENU:
				_refresh_upgrades_hud()
				_hud.toggle_upgrades()
				_update_mouse_capture()
				return
			if _hud.is_any_modal_open():
				if ke.keycode == KEY_ESCAPE:
					if _hud.is_phone_open():
						_hud.set_phone_open(false)
					elif _hud.is_rules_open():
						_hud.toggle_rules()
					elif _hud.is_upgrades_open():
						_hud.toggle_upgrades()
					elif _hud.is_lan_lobby_open():
						_hud.show_lan_lobby(false)
						_on_lan_lobby_closed()
					elif _hud.is_pause_open():
						_hud.show_pause(false)
					_update_mouse_capture()
				return
			# --- Club keyboard menus (bar / pet shop): E next, Q prev, T buy ---
			if _club_menu != "" and _camera_mode == PoolConstants.CameraMode.WALK_3D:
				if ke.keycode == KEY_E:
					_club_menu_idx = (_club_menu_idx + 1) % maxi(1, _club_menu_items.size())
					_update_club_menu_prompt()
				elif ke.keycode == KEY_Q:
					_club_menu_idx = (_club_menu_idx - 1 + _club_menu_items.size()) % maxi(1, _club_menu_items.size())
					_update_club_menu_prompt()
				elif ke.keycode == KEY_T:
					_club_menu_confirm()
				elif ke.keycode == KEY_ESCAPE or ke.keycode == KEY_G:
					_club_menu = ""
					_hud.set_action_prompt("")
				return
			if ke.keycode == KEY_TAB or ke.keycode == KEY_ALT:
				if _camera_mode == PoolConstants.CameraMode.WALK_3D:
					_cursor_unlocked_manually = not _cursor_unlocked_manually
					_update_mouse_capture()
				return
			if ke.keycode == KEY_ESCAPE:
				if _charging_drag or _charging_space:
					_cancel_charge()
				elif _in_shot_stance:
					_exit_shot_stance()
				else:
					_hud.show_pause(true)
					_update_mouse_capture()
				return
			if ke.keycode == KEY_C:
				_cycle_camera()
				return
			if ke.keycode == KEY_BACKSPACE and _phase == PoolConstants.GamePhase.AIMING:
				_english_xy = Vector2.ZERO
				_hud.reset_spin_widget()
				return
			if ke.keycode == KEY_R and _phase == PoolConstants.GamePhase.AIMING and _can_reposition_cue:
				_in_shot_stance = false
				_cancel_charge()
				_rules.ball_in_hand = true
				_enter_turn_phase()
				return
			if ke.keycode == KEY_F and _brawl_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
				if _in_shot_stance:
					_exit_shot_stance()
				_trigger_player_brawl_swing()
				return
			if ke.keycode == KEY_G and _brawl_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
				if _in_shot_stance:
					_exit_shot_stance()
				_throw_chalk_cube(true)
				return
			if ke.keycode == KEY_T and _brawl_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
				if _in_shot_stance:
					_exit_shot_stance()
				_handle_player_ball_grab_or_throw()
				return
			# T (non-brawl): smoking puff through SmokingSystem
			if ke.keycode == KEY_T and not _brawl_mode and _phase != PoolConstants.GamePhase.MENU and _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
				var puff := _smoking.take_puff()
				if not puff.is_empty():
					if bool(puff.get("finished", false)):
						_hud.show_toast(String(puff["item_name"]) + " ЗАКОНЧИЛСЯ", "Купи новый в VAPE SHOP [E]", false, 3.0)
				else:
					_hud.set_action_prompt("Затяжка на кулдауне...")
				return
			if ke.keycode == KEY_X and _phase != PoolConstants.GamePhase.MENU and _phase != PoolConstants.GamePhase.GAME_OVER:
				if not _charging_drag and not _charging_space:
					_trigger_chalk_cue()
				return
			if ke.keycode == KEY_V and _phase != PoolConstants.GamePhase.MENU and _phase != PoolConstants.GamePhase.GAME_OVER:
				if not _charging_drag and not _charging_space:
					_trigger_vape()
					# In Tiger mode, blowing sweet vapor right next to the Tiger also makes him purr!
					if _tiger_mode and _walk_pos.distance_to(_tiger.world_pos) <= 2.65:
						_try_pet_tiger()
				return
			if ke.keycode == KEY_B and _tiger_mode and _phase != PoolConstants.GamePhase.GAME_OVER:
				_try_pet_tiger()
				return
			# E: club interaction (bar / vape shop / pet shop) takes priority over cue stance
			if ke.keycode == KEY_E and _phase != PoolConstants.GamePhase.MENU and _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
				if _club_interact():
					_update_club_menu_prompt()
					return
			if ke.keycode == KEY_E and _phase == PoolConstants.GamePhase.AIMING and _camera_mode == PoolConstants.CameraMode.WALK_3D:
				if _in_shot_stance:
					_exit_shot_stance()
				else:
					_enter_shot_stance()
				return
			# Keys 1..6 call pockets directly!
			if _phase == PoolConstants.GamePhase.AIMING and ke.keycode >= KEY_1 and ke.keycode <= KEY_6:
				_call_pocket(int(ke.keycode - KEY_1))
				return
			# Key Q calls whichever pocket you're looking at in 3D!
			if ke.keycode == KEY_Q and _phase == PoolConstants.GamePhase.AIMING and not _rules.is_break_shot:
				var gaze_pt := _raycast_table_plane(_get_aim_screen_pos())
				var p_idx := _find_pocket_at_point(gaze_pt)
				if p_idx != -1:
					_call_pocket(p_idx)
				return
			if ke.keycode == KEY_SPACE:
				# Spacebar while standing/walking in 3D = JUMP!
				if _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance and _phase != PoolConstants.GamePhase.MENU and _phase != PoolConstants.GamePhase.GAME_OVER:
					if _walk_y_offset <= 0.01:
						_walk_vel_y = JUMP_VELOCITY
						_sound.play_event("jump", 0.78)
					return
				# Spacebar while inside Shot Stance or Orbit 3D = charge shot!
				if _phase == PoolConstants.GamePhase.AIMING:
					if _check_eight_ball_pocket_required():
						return
					_charging_space = true
					_space_dir = 1.0
					_shot_power = 0.05
				return
		elif not ke.pressed:
			if ke.keycode == KEY_SPACE and _charging_space and _phase == PoolConstants.GamePhase.AIMING:
				_charging_space = false
				if _shot_power > 0.04:
					_execute_shot(_aim_dir, _shot_power, _english_xy)
				else:
					_cancel_charge()
				return

	if _hud.is_any_modal_open() or _phase == PoolConstants.GamePhase.MENU:
		return

	# If cursor was manually unlocked in Walk mode, clicking the 3D scene recaptures it!
	if _camera_mode == PoolConstants.CameraMode.WALK_3D and _cursor_unlocked_manually:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_cursor_unlocked_manually = false
				_update_mouse_capture()
		return

	# Mouse wheel adjusts height in Shot Stance or zoom in Orbit 3D
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				if _in_shot_stance:
					_stance_height = clampf(_stance_height - 0.05, 0.16, 0.68)
				elif _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
					_orbit_dist = clampf(_orbit_dist - 0.16, 1.55, 3.65)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if _in_shot_stance:
					_stance_height = clampf(_stance_height + 0.05, 0.16, 0.68)
				elif _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
					_orbit_dist = clampf(_orbit_dist + 0.16, 1.55, 3.65)

	if _camera_mode == PoolConstants.CameraMode.WALK_3D:
		_handle_walk_3d_input(event)
	else:
		_handle_orbit_3d_input(event)

func _handle_walk_3d_input(event: InputEvent) -> void:
	# 1. Free-look walking around the billiards hall (in ANY phase when not in shot stance!)
	if not _in_shot_stance:
		if event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			_mouse_yaw_delta = mm.relative.x * 0.002
			_walk_yaw -= mm.relative.x * 0.0026
			_walk_pitch = clampf(_walk_pitch - mm.relative.y * 0.0024, -1.22, 0.65)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_RIGHT and _brawl_mode:
				_player_blocking = mb.pressed
				return
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				if _phase == PoolConstants.GamePhase.PLACE_CUE_BALL:
					var hit := _raycast_table_plane(_get_aim_screen_pos())
					if hit.x < 900.0:
						var clamped := _physics.clamp_placement_to_table(hit, _rules.behind_head_string)
						if _physics.is_valid_ball_placement(clamped, 0, _rules.behind_head_string):
							_physics.balls[0].pos = clamped
							_rules.ball_in_hand = false
							_sync_ball_visuals()
							if _lan_mode:
								_net.send_place_cue(clamped)
							# Smoothly lean straight into break/shot stance after placing!
							_enter_aiming_phase(true)
				elif _brawl_mode and _held_ball_id != -1:
					_throw_billiard_ball(true)
				elif _brawl_mode and (_phase == PoolConstants.GamePhase.AI_THINKING or _phase == PoolConstants.GamePhase.SIMULATING or _is_looking_at_ai(2.4)):
					_trigger_player_brawl_swing()
				elif _phase == PoolConstants.GamePhase.AIMING:
					# If looking right at a pocket on the 8-ball, call it; otherwise lean into shot stance!
					var gaze := _raycast_table_plane(_get_aim_screen_pos())
					var p_idx := _find_pocket_at_point(gaze)
					if p_idx != -1 and _rules.is_player_on_eight(_physics, _rules.current_player) and _rules.called_pocket == -1:
						_call_pocket(p_idx)
					else:
						_enter_shot_stance()
		return

	# 2. Inside 3D Shot Stance (looking right down the cue stick!)
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _charging_drag:
			# Pull mouse backward (downward) to draw the cue stick back; push forward to reduce power
			_drag_pull_accum = clampf(_drag_pull_accum + mm.relative.y, 0.0, 240.0)
			_shot_power = clampf(_drag_pull_accum / 220.0, 0.0, 1.0)
			_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
			return
		var sens: float = 0.00075 if Input.is_key_pressed(KEY_SHIFT) else 0.0028
		_aim_dir = _aim_dir.rotated(mm.relative.x * sens).normalized()
		# Subtle vertical mouse adjusts stance eye elevation (low cue-line to higher table overview)
		_stance_height = clampf(_stance_height + mm.relative.y * 0.0008, 0.16, 0.68)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if _charging_drag or _charging_space:
				_cancel_charge()
			else:
				_exit_shot_stance()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _check_eight_ball_pocket_required():
					return
				_charging_drag = true
				_drag_pull_accum = 0.0
				_shot_power = 0.0
				_hud.update_power(0.0)
			else:
				if _charging_drag:
					_charging_drag = false
					if _shot_power > 0.035:
						_execute_shot(_aim_dir, _shot_power, _english_xy)
					else:
						_cancel_charge()

func _handle_orbit_3d_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and (_charging_drag or _charging_space):
				_cancel_charge()
				return
			_orbit_dragging = mb.pressed
			return

	if event is InputEventMouseMotion and _orbit_dragging:
		var mm := event as InputEventMouseMotion
		_orbit_yaw -= mm.relative.x * 0.0055
		_orbit_pitch = clampf(_orbit_pitch + mm.relative.y * 0.0045, 0.22, 1.08)
		return

	if _phase == PoolConstants.GamePhase.PLACE_CUE_BALL:
		if event is InputEventMouseMotion:
			var hit := _raycast_table_plane(event.position)
			if hit.x < 900.0:
				var clamped := _physics.clamp_placement_to_table(hit, _rules.behind_head_string)
				_physics.balls[0].pos = clamped
				_sync_ball_visuals()
				var ok := _physics.is_valid_ball_placement(clamped, 0, _rules.behind_head_string)
				_placement_ring.position = Vector3(clamped.x, 0.004, clamped.y)
				_placement_ring_mat.albedo_color = Color(0.28, 0.96, 0.54, 0.85) if ok else Color(1.0, 0.28, 0.25, 0.9)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				var hit := _raycast_table_plane(mb.position)
				if hit.x < 900.0:
					var clamped := _physics.clamp_placement_to_table(hit, _rules.behind_head_string)
					if _physics.is_valid_ball_placement(clamped, 0, _rules.behind_head_string):
						_physics.balls[0].pos = clamped
						_rules.ball_in_hand = false
						_sync_ball_visuals()
						if _lan_mode:
							_net.send_place_cue(clamped)
						_enter_aiming_phase(false)
		return

	if _phase != PoolConstants.GamePhase.AIMING:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _charging_drag:
			var cue_pos := _physics.balls[0].pos
			var s0 := _camera.unproject_position(Vector3(cue_pos.x, PoolConstants.BALL_RADIUS, cue_pos.y))
			var s1 := _camera.unproject_position(Vector3(cue_pos.x + _aim_dir.x * 0.4, PoolConstants.BALL_RADIUS, cue_pos.y + _aim_dir.y * 0.4))
			var aim_screen := (s1 - s0)
			var pull_px: float = 0.0
			if aim_screen.length() > 4.0:
				pull_px = (mm.position - _drag_start_screen).dot(-aim_screen.normalized())
			else:
				pull_px = mm.position.y - _drag_start_screen.y
			_shot_power = clampf(pull_px / 220.0, 0.0, 1.0)
			_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
			return

		var hit_table := _raycast_table_plane(mm.position)
		_hovered_pocket = _find_pocket_at_point(hit_table)
		if _rules.is_player_on_eight(_physics, _rules.current_player):
			_table.set_pocket_indicators(_rules.called_pocket, true, _hovered_pocket)

		if Input.is_key_pressed(KEY_SHIFT):
			_aim_dir = _aim_dir.rotated(mm.relative.x * 0.0009).normalized()
		elif hit_table.x < 900.0:
			var diff: Vector2 = hit_table - _physics.balls[0].pos
			if diff.length() > 0.015:
				_aim_dir = diff.normalized()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_table := _raycast_table_plane(mb.position)
				var p_click := _find_pocket_at_point(hit_table)
				if p_click != -1 and not _rules.is_break_shot:
					_call_pocket(p_click)
					return
				if _check_eight_ball_pocket_required():
					return
				_charging_drag = true
				_drag_start_screen = mb.position
				_shot_power = 0.0
				_hud.update_power(0.0)
			else:
				if _charging_drag:
					_charging_drag = false
					if _shot_power > 0.035:
						_execute_shot(_aim_dir, _shot_power, _english_xy)
					else:
						_cancel_charge()

func _check_eight_ball_pocket_required() -> bool:
	if _rules.is_player_on_eight(_physics, _rules.current_player) and _rules.called_pocket == -1:
		_hud.show_toast("ЗАКАЖИТЕ ЛУЗУ ДЛЯ 8-КИ!", "Нажмите клавиши 1–6 (или Q, глядя на лузу).", true, 2.8)
		_sound.play_event("foul", 0.5)
		return true
	return false

func _call_pocket(pocket_idx: int) -> void:
	_rules.called_pocket = pocket_idx
	_rules.manual_pocket_call = not _rules.is_player_on_eight(_physics, _rules.current_player)
	var pnames := PoolConstants.get_pocket_names_ru()
	_hud.show_toast("ЗАКАЗАНА ЛУЗА #" + str(pocket_idx + 1), pnames[pocket_idx], false, 1.8)
	_refresh_aim_status_and_pockets()
	if _lan_mode:
		_net.send_call_pocket(pocket_idx, _rules.manual_pocket_call)

func _cancel_charge() -> void:
	_charging_drag = false
	_charging_space = false
	_drag_pull_accum = 0.0
	_shot_power = 0.0
	_hud.update_power(0.0)

func _execute_shot(dir: Vector2, power_01: float, english: Vector2, net_chalk_01: float = -1.0) -> void:
	_phase = PoolConstants.GamePhase.SIMULATING
	_can_reposition_cue = false
	_charging_drag = false
	_charging_space = false
	_drag_pull_accum = 0.0
	_aim_guide.visible = false
	_hud.update_power(0.0)
	_hud.update_status("УДАР ВЫПОЛНЕН", "Ждём остановки шаров...")

	# Stand smoothly back up in Walk mode so you can walk around and watch the balls roll!
	if _camera_mode == PoolConstants.CameraMode.WALK_3D and _in_shot_stance:
		_in_shot_stance = false
		var cue := _physics.balls[0]
		_walk_pos = _resolve_walk_collision(cue.pos - dir * 0.95, _walk_pos)
		var to_center := Vector2.ZERO - _walk_pos
		if to_center.length() > 0.05:
			_walk_yaw = atan2(-to_center.x, -to_center.y)
			_walk_pitch = -0.32
		_hud.set_action_prompt("WASD — можете свободно ходить вокруг стола, пока катятся шары")
		_update_mouse_capture()

	# In LAN client mode, delegate authoritative physics execution to the Host!
	if _is_lan_client():
		var sent_chalk: float = _cue_chalk
		_consume_local_chalk(english)
		_cue_stick.trigger_strike_animation(power_01)
		if _camera_mode == PoolConstants.CameraMode.WALK_3D:
			_fp_hands.trigger_strike_animation(power_01)
		else:
			_p2_model.trigger_strike()
		_net.send_shot_request(dir, power_01, english, sent_chalk)
		return

	var shooter: int = _rules.current_player
	_shot_shooter_idx = shooter
	var chalk_used: float = 1.0
	if _is_current_turn_ai():
		chalk_used = 1.0
	elif net_chalk_01 >= 0.0:
		chalk_used = net_chalk_01
	else:
		chalk_used = _cue_chalk
		_consume_local_chalk(english)

	# Apply permanent stackable Chinese Tiger upgrades for the shooter!
	var power_mult: float = _get_player_power_mult(shooter)
	var spin_mult: float = _get_player_spin_mult(shooter)
	# --- Club modifiers: alcohol aim/power/control, smoking steadiness, pet crow debuff ---
	if not _is_current_turn_ai():
		var steadiness: float = clampf(_smoking.get_steadiness_buff() + _get_pet_bonus("steadiness_bonus"), 0.0, 1.0)
		var acc: float = _alcohol.aim_accuracy_mult + steadiness * 0.18
		var wobble: float = clampf(0.040 * (1.0 / acc - 1.0), -0.10, 0.10) * (0.4 + 0.6 * power_01)
		dir = dir.rotated(randf_range(-wobble, wobble)).normalized()
		power_01 = clampf(power_01 * _alcohol.shot_speed_mult, 0.02, 1.0)
		english = english * clampf(_alcohol.control_mult, 0.25, 1.6)
		if _alcohol.confidence_mult > 1.0:
			wobble *= 1.0 / _alcohol.confidence_mult
	elif shooter != _get_local_player_idx() and _pet_opp_debuff_timer > 0.0:
		# Crow debuff: opponent's shots wobble
		dir = dir.rotated(randf_range(-0.035, 0.035)).normalized()
	_physics.pocket_magnet_scale = _get_player_magnet_scale(shooter)
	_physics.explosive_level = _get_upgrade_level(shooter, PoolConstants.TigerBuff.EXPLOSIVE_IMPACT) if _tiger_mode else 0
	var use_frost: bool = _tiger_mode and _frost_shield_charges[shooter] > 0
	_physics.frost_anti_scratch = use_frost
	_shot_had_chi_double = _tiger_mode and _chi_double_charges[shooter] > 0

	_rules.prepare_shot(_physics)
	_cue_stick.trigger_strike_animation(power_01)
	if not _is_current_turn_ai():
		if _lan_mode and _rules.current_player == 1:
			_p2_model.trigger_strike()
		elif _camera_mode == PoolConstants.CameraMode.WALK_3D:
			_fp_hands.trigger_strike_animation(power_01)
		else:
			var shooter_m := _p1_model if _rules.current_player == 0 else _p2_model
			shooter_m.trigger_strike()
	_net_sim_sync_accum = 0.0
	_net_audio_batch.clear()
	var miscued: bool = _physics.apply_cue_strike(dir, power_01, english, chalk_used, power_mult, spin_mult)
	if miscued:
		_hud.show_toast("КИКС! НАКЛЕЙКА СОСКОЛЬЗНУЛА!", "Кий сухой — натрите его мелком клавишей [X]!", true, 2.8)
	elif _tiger_mode and power_01 > 0.68 and power_mult > 1.55:
		_cam_shake = maxf(_cam_shake, clampf((power_mult - 1.2) * 0.35, 0.25, 0.65))
		_spawn_shockwave(_physics.balls[0].pos, Color(1.0, 0.55, 0.14), 0.42)
	_drain_audio_events()
	if _is_lan_host():
		_net.send_shot_started(_rules.current_player, dir, power_01, english)
		_net.send_balls_snapshot(_physics.serialize_balls(), _net_audio_batch)
		_net_audio_batch = []

func _on_shot_settled() -> void:
	_english_xy = Vector2.ZERO
	_hud.reset_spin_widget()
	_table.set_pocket_indicators(-1, false)
	_physics.pocket_magnet_scale = 1.0
	_physics.explosive_level = 0
	if _tiger_mode and not _physics.frost_anti_scratch and _frost_shield_charges[_shot_shooter_idx] > 0:
		# Frost shield was actually triggered and consumed during this shot!
		if _physics.frost_saved_cue or _get_upgrade_level(_shot_shooter_idx, PoolConstants.TigerBuff.FROST_STOP) > 0:
			pass
	if _tiger_mode and _frost_shield_charges[_shot_shooter_idx] > 0 and not _physics.frost_anti_scratch:
		_frost_shield_charges[_shot_shooter_idx] = maxi(0, _frost_shield_charges[_shot_shooter_idx] - 1)
	_physics.frost_anti_scratch = false

	var outcome := _rules.evaluate_shot(_physics, _get_p1_name(), _get_p2_name())
	if _tiger_mode and _shot_had_chi_double and outcome["status"] == "switch" and not outcome["foul"]:
		_chi_double_charges[_shot_shooter_idx] = maxi(0, _chi_double_charges[_shot_shooter_idx] - 1)
		_rules.current_player = _shot_shooter_idx
		outcome["status"] = "continue"
		outcome["message"] = "ДВОЙНОЙ ХОД ЦИ!"
		outcome["sub_message"] = "Сила Ци сохранила ход после промаха! (Осталось зарядов: %d)" % _chi_double_charges[_shot_shooter_idx]
	_shot_had_chi_double = false

	if _tiger_mode and not _is_lan_client():
		# Potting any ball in Tiger mode spawns a bonus Chi Orb for non-stop action!
		if _physics.shot_pocketed.size() > 0 and _tiger_orbs.size() < 4:
			_spawn_tiger_orb()
		elif _tiger_orbs.size() < 2:
			_spawn_tiger_orb()

	_hud.update_scoreboard(_get_p1_name(), _get_p2_name(), _rules, _physics)
	if _tiger_mode:
		_refresh_upgrades_hud()

	var status: String = outcome["status"]
	# Award CS:GO Case Phone cash for potting balls / winning racks!
	if _physics.shot_pocketed.size() > 0 and _shot_shooter_idx == _get_local_player_idx():
		var earned: float = float(_physics.shot_pocketed.size()) * 15.0
		_hud.add_phone_balance(earned)
	if status == "win" and int(outcome["winner"]) == _get_local_player_idx():
		_hud.add_phone_balance(150.0)
		if _economy != null:
			_economy.add_money(100)

	if _is_lan_host():
		_net.send_turn_outcome(
			_build_full_snapshot(),
			str(outcome["message"]),
			str(outcome["sub_message"]),
			bool(outcome["foul"]),
			status,
			int(outcome["winner"])
		)

	if status == "win" or status == "loss":
		_phase = PoolConstants.GamePhase.GAME_OVER
		_in_shot_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_hud.set_action_prompt("")
		_sound.play_event("win" if status == "win" else "foul", 1.0)
		if outcome["winner"] == 0:
			_p1_model.trigger_celebrate()
		elif outcome["winner"] == 1:
			_p2_model.trigger_celebrate()
		_hud.show_gameover(outcome["message"], outcome["sub_message"])
		_update_character_visibility()
		_update_mouse_capture()
		return

	if status == "decision":
		_phase = PoolConstants.GamePhase.DECISION
		_in_shot_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_hud.set_action_prompt("")
		if outcome["foul"]:
			_sound.play_event("foul", 0.85)
		if _vs_ai and _rules.decision_player == 1:
			var choice := PoolAI.choose_decision(_rules.pending_decision)
			var msg := _rules.resolve_decision(choice, _physics)
			_sync_ball_visuals()
			_hud.show_toast("РЕШЕНИЕ ИИ", msg, false, 3.0)
			_enter_turn_phase()
		elif _lan_mode and _rules.decision_player != _net.local_player_idx:
			var dec_name := _get_p1_name() if _rules.decision_player == 0 else _get_p2_name()
			_hud.update_status("РЕШЕНИЕ СОПЕРНИКА", "%s выбирает действие по правилам WPA..." % dec_name)
			_hud.show_toast(outcome["message"], outcome["sub_message"], outcome["foul"], 3.4)
			_update_mouse_capture()
		else:
			_hud.show_decision(_rules.pending_decision, outcome["sub_message"])
			_update_mouse_capture()
		return

	if outcome["foul"]:
		_sound.play_event("foul", 0.85)
	_hud.show_toast(outcome["message"], outcome["sub_message"], outcome["foul"], 3.4)
	_enter_turn_phase()

func _on_decision_chosen(choice: String) -> void:
	if _is_lan_client():
		_net.send_decision_request(choice)
		_hud.update_status("ОЖИДАНИЕ ХОСТА", "Применяем выбранное решение...")
		return
	var msg := _rules.resolve_decision(choice, _physics)
	_sync_ball_visuals()
	_hud.show_toast("ПРАВИЛА WPA", msg, false, 3.0)
	if _is_lan_host():
		_net.send_rack_sync(_build_full_snapshot("ПРАВИЛА WPA", msg))
	_enter_turn_phase()

func _update_aiming_visuals() -> void:
	var cue := _physics.balls[0]
	_cue_stick.update_pose(cue.pos, _aim_dir, _shot_power, _english_xy)

	if not _is_current_turn_ai():
		if _camera_mode == PoolConstants.CameraMode.WALK_3D and _in_shot_stance:
			_fp_hands.update_aim_hands(cue.pos, _aim_dir, _shot_power, _english_xy)
		elif _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
			_fp_hands.hide_all()
			var active_m := _p1_model if _rules.current_player == 0 else _p2_model
			active_m.set_aiming_pose(cue.pos, _aim_dir, _shot_power)

	var preview := _physics.compute_aim_preview(cue.pos, _aim_dir, _english_xy)
	var hit_id: int = preview["hit_ball_id"]
	var is_legal: bool = true
	var hit_pos := Vector2.ZERO
	if hit_id != -1:
		is_legal = _rules.is_legal_first_target(_physics, _rules.current_player, hit_id)
		hit_pos = _physics.balls[hit_id].pos
	var jade_lvl: int = _get_upgrade_level(_rules.current_player, PoolConstants.TigerBuff.JADE_SIGHT) if _tiger_mode else 0
	_aim_guide.update_guide(cue.pos, _aim_dir, preview, is_legal, hit_pos, jade_lvl)

func _update_character_visibility() -> void:
	if _phase == PoolConstants.GamePhase.MENU or _phase == PoolConstants.GamePhase.GAME_OVER or _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
		_p1_model.visible = true
		_p2_model.visible = true
		return
	# In First-Person WALK_3D mode: hide the local human controlling the camera, show opponent/AI!
	if _lan_mode:
		_p1_model.visible = (_net.local_player_idx == 1)
		_p2_model.visible = (_net.local_player_idx == 0)
	elif _vs_ai:
		_p1_model.visible = false
		_p2_model.visible = true
	else:
		_p1_model.visible = (_rules.current_player == 1)
		_p2_model.visible = (_rules.current_player == 0)

func _sync_ball_visuals() -> void:
	var r: float = PoolConstants.BALL_RADIUS
	var tbl_xform: Transform3D = _table.transform
	for i in range(16):
		var b := _physics.balls[i]
		var mi := _ball_meshes[i]
		var sh := _ball_shadows[i]
		if b.pocketed:
			mi.visible = false
			sh.visible = false
			continue
		mi.visible = true
		mi.position = tbl_xform * Vector3(b.pos.x, r + b.height, b.pos.y)
		mi.quaternion = b.quat

		if b.dropping:
			sh.visible = false
		else:
			sh.visible = true
			var hop_scale: float = 1.0 + clampf(b.height * 5.0, 0.0, 0.45)
			sh.scale = Vector3(hop_scale, 1.0, hop_scale)
			sh.position = tbl_xform * Vector3(b.pos.x + 0.004, 0.0014, b.pos.y + 0.004)
			sh.rotation = _table.rotation

func _drain_audio_events() -> void:
	for ev in _physics.pending_audio_events:
		var ev_type: String = str(ev["type"])
		var ev_int: float = float(ev["intensity"])
		_sound.play_event(ev_type, ev_int)
		if _is_lan_host():
			# Keep loudest event per sound type in each 33ms snapshot batch (stays well under UDP MTU)
			var merged: bool = false
			for existing in _net_audio_batch:
				if existing["t"] == ev_type:
					existing["i"] = maxf(float(existing["i"]), ev_int)
					merged = true
					break
			if not merged:
				_net_audio_batch.append({"t": ev_type, "i": ev_int})
	_physics.pending_audio_events.clear()

func _get_aim_screen_pos() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5

func _raycast_table_plane(screen_pos: Vector2) -> Vector2:
	var ray_orig := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	if absf(ray_dir.y) < 0.0001:
		return Vector2(999.0, 999.0)
	var plane_y: float = PoolConstants.BALL_RADIUS
	var t: float = (plane_y - ray_orig.y) / ray_dir.y
	if t < 0.0:
		return Vector2(999.0, 999.0)
	var p := ray_orig + ray_dir * t
	return Vector2(p.x, p.z)

func _find_pocket_at_point(pt: Vector2) -> int:
	if pt.x > 900.0:
		return -1
	var centers := PoolConstants.get_pocket_centers()
	for i in range(centers.size()):
		if pt.distance_to(centers[i]) < 0.14:
			return i
	return -1

func _cycle_camera() -> void:
	_camera_mode = (_camera_mode + 1) % 2
	_cursor_unlocked_manually = false
	if _camera_mode == PoolConstants.CameraMode.ORBIT_3D:
		_in_shot_stance = false
		_fp_hands.hide_all()
		if _phase == PoolConstants.GamePhase.AIMING:
			_cue_stick.visible = true
			_aim_guide.visible = true
	else:
		if _phase == PoolConstants.GamePhase.AIMING and not _in_shot_stance:
			_cue_stick.visible = false
			_aim_guide.visible = false
			_fp_hands.hide_all()
	_update_character_visibility()
	_hud.update_camera_label(_camera_mode)
	_refresh_aim_status_and_pockets()
	_hud.update_power(_shot_power, _get_player_power_mult(_rules.current_player))
	_update_mouse_capture()

func _cycle_felt() -> void:
	_felt_theme = (_felt_theme + 1) % 3
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)
	if _lan_mode and _net.is_in_match:
		_net.send_felt_theme(_felt_theme)

func _update_camera(delta: float) -> void:
	var target_pos: Vector3
	var target_quat: Quaternion
	var target_fov: float = 56.0
	var smooth_speed: float = 10.0

	if _phase == PoolConstants.GamePhase.MENU:
		# Eye-level cinematic walk-around orbit inside the 3D billiards hall on menu!
		var t: float = Time.get_ticks_msec() * 0.00024
		target_pos = Vector3(sin(t) * 2.35, 0.88, cos(t) * 1.95)
		var look_xform := Transform3D(Basis(), target_pos).looking_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)
		target_quat = look_xform.basis.get_rotation_quaternion()
		target_fov = 52.0
		smooth_speed = 4.0
	elif _camera_mode == PoolConstants.CameraMode.WALK_3D:
		if _in_shot_stance:
			# Real 3D cue stance right behind the cue ball looking down the shaft!
			var cue_p := _physics.balls[0].pos
			var d := _aim_dir.normalized()
			var dist := _stance_dist + _shot_power * 0.08
			var cam_xz := cue_p - d * dist
			# Keep camera comfortably inside the room walls
			cam_xz.x = clampf(cam_xz.x, -ROOM_BOUND_X, ROOM_BOUND_X)
			cam_xz.y = clampf(cam_xz.y, -ROOM_BOUND_Z, ROOM_BOUND_Z)
			target_pos = Vector3(cam_xz.x, _stance_height, cam_xz.y)
			var look_pt := Vector3(cue_p.x + d.x * 0.72, PoolConstants.BALL_RADIUS, cue_p.y + d.y * 0.72)
			var look_xform := Transform3D(Basis(), target_pos).looking_at(look_pt, Vector3.UP)
			target_quat = look_xform.basis.get_rotation_quaternion()
			target_fov = 48.0
			smooth_speed = 11.0
		else:
			# Standing first-person walk / sprint / jump around the table!
			var walk_bob_y: float = 0.0
			if _is_walking_this_frame and _walk_y_offset <= 0.01:
				walk_bob_y = sin(_walk_bob_t) * (0.032 if _is_sprinting_this_frame else 0.014)
			target_pos = Vector3(_walk_pos.x, WALK_EYE_Y + _walk_y_offset + walk_bob_y, _walk_pos.y)
			var basis_yaw := Basis(Vector3.UP, _walk_yaw)
			var basis_pitch := Basis(Vector3.RIGHT, _walk_pitch)
			target_quat = (basis_yaw * basis_pitch).get_rotation_quaternion()
			target_fov = 65.5 if (_is_walking_this_frame and _is_sprinting_this_frame) else 60.0
			smooth_speed = 18.0
	else:
		# Free 3D Orbit around the table (always angled 3D, never flat top-down!)
		var horiz: float = _orbit_dist * cos(_orbit_pitch)
		var vert: float = _orbit_dist * sin(_orbit_pitch)
		target_pos = Vector3(sin(_orbit_yaw) * horiz, vert, cos(_orbit_yaw) * horiz)
		var look_xform := Transform3D(Basis(), target_pos).looking_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)
		target_quat = look_xform.basis.get_rotation_quaternion()
		target_fov = 48.0
		smooth_speed = 9.0

	var w: float = clampf(delta * smooth_speed, 0.0, 1.0)
	_camera.position = _camera.position.lerp(target_pos, w)
	var drunk_shake: float = 0.0
	if _alcohol != null:
		drunk_shake = _alcohol.camera_shake_amp + _smoking.get_dizzy_shake() * 0.035
	if _cam_shake > 0.01 or drunk_shake > 0.001:
		var sh: float = _cam_shake * 0.055 + drunk_shake
		_camera.position += Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
	_camera.quaternion = _camera.quaternion.slerp(target_quat, w)
	if _player_dizzy_timer > 0.01:
		var t_diz := Time.get_ticks_msec() * 0.012
		var roll_amp: float = clampf(_player_dizzy_timer, 0.0, 1.0) * 0.14
		_camera.rotation.z += sin(t_diz) * roll_amp
	_camera.fov = lerpf(_camera.fov, target_fov, w)

# ==============================================================================
# BRAWL MODE ("БАРНЫЙ ХАОС: ДРАКА КИЯМИ И ШАРАМИ — БЕЗ HP!")
# ==============================================================================

func _init_brawl_materials() -> void:
	_chalk_mat = StandardMaterial3D.new()
	_chalk_mat.albedo_color = Color(0.18, 0.52, 0.88)
	_chalk_mat.roughness = 0.85

	_dust_mat = StandardMaterial3D.new()
	_dust_mat.albedo_color = Color(0.42, 0.78, 1.0, 0.72)
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _clear_brawl_projectiles() -> void:
	for pr in _chalk_projectiles:
		if is_instance_valid(pr["node"]):
			(pr["node"] as Node).queue_free()
	_chalk_projectiles.clear()
	for tb in _thrown_balls:
		if tb["from_table"]:
			_return_thrown_table_ball(int(tb["ball_id"]), Vector2(0.0, 0.0), false)
		if is_instance_valid(tb["node"]):
			(tb["node"] as Node).queue_free()
	_thrown_balls.clear()
	for dp in _dust_puffs:
		if is_instance_valid(dp["node"]):
			(dp["node"] as Node).queue_free()
	_dust_puffs.clear()

func _release_held_ball_back_to_table() -> void:
	if _held_ball_id != -1:
		if _held_ball_from_table:
			_return_thrown_table_ball(_held_ball_id, Vector2.ZERO, false)
		_held_ball_id = -1
		_held_ball_from_table = false
		_fp_hands.set_held_brawl_ball(-1)

func _return_thrown_table_ball(ball_id: int, landing_xz: Vector2, try_landing: bool) -> void:
	if ball_id < 0 or ball_id >= _physics.balls.size():
		return
	var b := _physics.balls[ball_id]
	b.pocketed = false
	b.dropping = false
	b.height = 0.0
	b.reset_motion()
	if try_landing and _physics.is_valid_ball_placement(landing_xz, ball_id, false):
		b.pos = landing_xz
	else:
		b.pos = _physics.find_respot_position(ball_id)
	_sync_ball_visuals()

func _get_opponent_model() -> PoolPlayer3D:
	if _lan_mode:
		return _p2_model if _net.is_host else _p1_model
	return _p2_model

func _is_looking_at_ai(max_dist: float) -> bool:
	var opp := _get_opponent_model()
	var to_ai: Vector2 = opp.world_pos - _walk_pos
	var d: float = to_ai.length()
	if d > max_dist or d < 0.01:
		return false
	var cam_fwd := -_camera.global_transform.basis.z
	var fwd_2d := Vector2(cam_fwd.x, cam_fwd.z).normalized()
	return fwd_2d.dot(to_ai / d) > 0.55

func _handle_player_ball_grab_or_throw() -> void:
	if _held_ball_id != -1:
		_throw_billiard_ball(true)
		return
	if _player_throw_cd > 0.0:
		return

	# Try to grab the closest active ball under player's gaze on the table!
	var gaze_pt := _raycast_table_plane(_get_aim_screen_pos())
	var best_id: int = -1
	var best_d: float = 0.42
	if gaze_pt.x < 900.0 and gaze_pt.distance_to(_walk_pos) < 2.25:
		for b in _physics.balls:
			if b.pocketed or b.dropping:
				continue
			var d := b.pos.distance_to(gaze_pt)
			if d < best_d:
				best_d = d
				best_id = b.id

	# Fallback: nearest active ball within arm's reach of the player
	if best_id == -1:
		var reach_d: float = 1.65
		for b in _physics.balls:
			if b.pocketed or b.dropping:
				continue
			var d := b.pos.distance_to(_walk_pos)
			if d < reach_d:
				reach_d = d
				best_id = b.id

	if best_id != -1 and not _lan_mode:
		# Lift that REAL ball straight off the table into the player's left hand!
		var b := _physics.balls[best_id]
		b.pocketed = true
		b.dropping = false
		b.reset_motion()
		_sync_ball_visuals()
		_held_ball_id = best_id
		_held_ball_from_table = true
		_fp_hands.set_held_brawl_ball(best_id)
		_sound.play_event("cue", 0.45)
		_hud.show_toast("СХВАТИЛИ ШАР #%d СО СТОЛА!" % best_id, "Нажмите [T] или [ЛКМ], чтобы швырнуть!", false, 1.8)
	else:
		# Grab a spare numbered pool ball from pocket so you can throw from anywhere in the room!
		var spare_id: int = randi_range(1, 15)
		_held_ball_id = spare_id
		_held_ball_from_table = false
		_fp_hands.set_held_brawl_ball(spare_id)
		_sound.play_event("cue", 0.4)
		_hud.show_toast("ВЗЯЛИ ШАР #%d В РУКУ!" % spare_id, "Нажмите [T] или [ЛКМ], чтобы швырнуть в соперника!", false, 1.6)
	_refresh_aim_status_and_pockets()

func _throw_billiard_ball(from_player: bool) -> void:
	if not _brawl_mode or _phase == PoolConstants.GamePhase.GAME_OVER:
		return

	var ball_id: int = 8
	var from_table: bool = false
	if from_player:
		if _held_ball_id == -1:
			return
		ball_id = _held_ball_id
		from_table = _held_ball_from_table
		_held_ball_id = -1
		_held_ball_from_table = false
		_fp_hands.set_held_brawl_ball(-1)
		_player_throw_cd = 0.45
		_fp_hands.trigger_brawl_throw()
		_refresh_aim_status_and_pockets()
	else:
		ball_id = randi_range(1, 15)
		from_table = false

	_sound.play_event("whoosh", 0.95)

	var ball_node := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = PoolConstants.BALL_RADIUS * 1.12
	sph.height = PoolConstants.BALL_DIAMETER * 1.12
	sph.radial_segments = 24
	sph.rings = 16
	ball_node.mesh = sph
	ball_node.material_override = BallTextureGen.get_ball_material(ball_id)
	ball_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(ball_node)

	var start_pos: Vector3
	var launch_vel: Vector3
	if from_player:
		var fwd := -_camera.global_transform.basis.z.normalized()
		start_pos = _camera.global_position + fwd * 0.40 + Vector3(0.0, -0.05, 0.0)
		launch_vel = fwd * 12.6 + Vector3(0.0, 1.65, 0.0)
	else:
		start_pos = Vector3(_p2_model.world_pos.x, 0.68, _p2_model.world_pos.y)
		var target_p := Vector3(_walk_pos.x, WALK_EYE_Y - 0.06, _walk_pos.y)
		var diff := target_p - start_pos
		var horiz_d := Vector2(diff.x, diff.z).length()
		var flight_t: float = clampf(horiz_d / 9.2, 0.22, 0.72)
		launch_vel = Vector3(diff.x / flight_t, (diff.y + 0.5 * 9.8 * flight_t * flight_t) / flight_t, diff.z / flight_t)

	ball_node.position = start_pos
	_thrown_balls.append({
		"node": ball_node,
		"vel": launch_vel,
		"ball_id": ball_id,
		"from_table": from_table,
		"from_player": from_player,
		"life": 3.2,
		"bounces": 0,
		"hit_target": false,
	})
	if from_player and _lan_mode:
		_net.send_brawl_action("ball_throw", start_pos, launch_vel, ball_id)

func _trigger_player_brawl_swing() -> void:
	if not _brawl_mode or _player_swing_cd > 0.0 or _phase == PoolConstants.GamePhase.GAME_OVER:
		return
	_player_swing_cd = 0.42
	_player_blocking = false
	_fp_hands.trigger_brawl_swing()
	_sound.play_event("whoosh", 0.92)

	var cam_fwd := -_camera.global_transform.basis.z
	var fwd_2d := Vector2(cam_fwd.x, cam_fwd.z)
	if fwd_2d.length() < 0.01:
		fwd_2d = Vector2(-sin(_walk_yaw), -cos(_walk_yaw))
	else:
		fwd_2d = fwd_2d.normalized()

	var opp_m := _get_opponent_model()
	if _lan_mode:
		_net.send_brawl_action("swing", Vector3(_walk_pos.x, 0.5, _walk_pos.y), Vector3(fwd_2d.x, 0.0, fwd_2d.y), -1)

	# 1. Check hit against opponent human model (AI or LAN PvP!)
	var to_ai: Vector2 = opp_m.world_pos - _walk_pos
	var dist_ai: float = to_ai.length()
	if dist_ai < 2.28 and (dist_ai < 0.45 or fwd_2d.dot(to_ai / dist_ai) > 0.35):
		var kdir: Vector2 = to_ai.normalized() if dist_ai > 0.05 else fwd_2d
		if _lan_mode:
			_sound.play_event("bonk", 0.95)
			_cam_shake = 0.45
			_spawn_chalk_puff(Vector3(opp_m.world_pos.x, 0.58, opp_m.world_pos.y))
			opp_m.apply_hit(kdir, 1.15)
			_net.send_brawl_action("melee_hit", Vector3(opp_m.world_pos.x, 0.58, opp_m.world_pos.y), Vector3(kdir.x, 0.0, kdir.y), -1)
			_hud.show_toast("ХРЯСЬ КИЕМ ПО СОПЕРНИКУ!", "Отличный удар в LAN-драке!", false, 1.8)
			return
		_sound.play_event("bonk", 1.0)
		_cam_shake = 0.55
		_spawn_chalk_puff(Vector3(opp_m.world_pos.x, 0.58, opp_m.world_pos.y))
		_ai_chasing_player = false
		_ai_stagger_hits += 1
		_ai_stagger_decay = 4.2

		if _ai_stagger_hits >= 2:
			_ai_stagger_hits = 0
			_sound.play_event("ko", 0.85)
			opp_m.trigger_knockdown(kdir, 3.2)
			_ai_harass_timer = 3.6
			_hud.show_toast("НОКДАУН! СВАЛИЛИ БЕРСЕРКА С НОГ!", "У вас есть 3 секунды, чтобы спокойно ударить по шарам!", false, 2.5)
		else:
			opp_m.apply_hit(kdir, 1.35)
			_ai_harass_timer = 1.8
			if _phase == PoolConstants.GamePhase.AI_THINKING:
				_hud.show_toast("БАМ! СБИЛИ ПРИЦЕЛ ИИ!", "Ещё один удар кием или шаром — и он на полу!", false, 2.0)
			else:
				_hud.show_toast("ХРЯСЬ КИЕМ!", "Отбросили берсерка! Добейте вторым ударом!", false, 1.7)

		if _phase == PoolConstants.GamePhase.AI_THINKING:
			_cue_stick.visible = false
			_aim_guide.visible = false
			_ai_stage = 1
			_ai_timer = 1.5
		return

	# 2. Check mischievous ball sweep on the pool table (offline only to keep LAN physics authoritative)
	if _lan_mode:
		return
	var gaze_pt := _raycast_table_plane(_get_aim_screen_pos())
	if gaze_pt.x < 900.0 and gaze_pt.distance_to(_walk_pos) < 1.95:
		var swept_any: bool = false
		for b in _physics.balls:
			if b.pocketed or b.dropping:
				continue
			if b.pos.distance_to(gaze_pt) < 0.25:
				b.vel += (fwd_2d + Vector2(-fwd_2d.y, fwd_2d.x) * 0.45).normalized() * randf_range(1.6, 2.7)
				swept_any = true
		if swept_any:
			_sound.play_event("ball", 0.9)
			_hud.show_toast("САБОТАЖ НА СТОЛЕ!", "Вы разметали шары кием!", false, 1.8)
			if _phase == PoolConstants.GamePhase.AIMING or _phase == PoolConstants.GamePhase.AI_THINKING:
				_cue_stick.visible = false
				_aim_guide.visible = false
				_phase = PoolConstants.GamePhase.SIMULATING

func _throw_chalk_cube(from_player: bool) -> void:
	if not _brawl_mode or _phase == PoolConstants.GamePhase.GAME_OVER:
		return
	if from_player:
		if _player_throw_cd > 0.0:
			return
		_player_throw_cd = 0.55
		_fp_hands.trigger_brawl_throw()
	_sound.play_event("whoosh", 0.55)

	var cube := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.032, 0.032, 0.032)
	cube.mesh = bm
	cube.material_override = _chalk_mat
	add_child(cube)

	var start_pos: Vector3
	var launch_vel: Vector3
	if from_player:
		var fwd := -_camera.global_transform.basis.z.normalized()
		start_pos = _camera.global_position + fwd * 0.35 + Vector3(0.0, -0.06, 0.0)
		launch_vel = fwd * 10.2 + Vector3(0.0, 1.4, 0.0)
	else:
		start_pos = Vector3(_p2_model.world_pos.x, 0.62, _p2_model.world_pos.y)
		var target_p := Vector3(_walk_pos.x, WALK_EYE_Y - 0.08, _walk_pos.y)
		var diff := target_p - start_pos
		var horiz_d := Vector2(diff.x, diff.z).length()
		var flight_t: float = clampf(horiz_d / 8.2, 0.22, 0.78)
		launch_vel = Vector3(diff.x / flight_t, (diff.y + 0.5 * 9.8 * flight_t * flight_t) / flight_t, diff.z / flight_t)

	cube.position = start_pos
	_chalk_projectiles.append({
		"node": cube,
		"vel": launch_vel,
		"from_player": from_player,
		"life": 2.4,
	})
	if from_player and _lan_mode:
		_net.send_brawl_action("chalk_throw", start_pos, launch_vel, -1)

func _spawn_chalk_puff(pos: Vector3) -> void:
	for _i in range(4):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(0.035, 0.065)
		sm.height = sm.radius * 2.0
		puff.mesh = sm
		puff.material_override = _dust_mat
		puff.position = pos + Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.06), randf_range(-0.06, 0.06))
		add_child(puff)
		_dust_puffs.append({
			"node": puff,
			"vel": Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.9), randf_range(-0.6, 0.6)),
			"life": 0.45,
		})

func _update_brawl_projectiles(delta: float) -> void:
	# --- 1. Flying Blue Chalk Cubes ---
	for i in range(_chalk_projectiles.size() - 1, -1, -1):
		var pr := _chalk_projectiles[i]
		var node: MeshInstance3D = pr["node"]
		var vel: Vector3 = pr["vel"]
		vel.y -= 9.8 * delta
		pr["vel"] = vel
		pr["life"] = float(pr["life"]) - delta
		node.position += vel * delta
		node.rotation += Vector3(9.0, 11.0, 7.0) * delta

		var remove_it: bool = float(pr["life"]) <= 0.0
		var p3: Vector3 = node.position

		if not remove_it and pr["from_player"]:
			var opp_m := _get_opponent_model()
			var ai_center := Vector3(opp_m.world_pos.x, 0.45, opp_m.world_pos.y)
			if Vector2(p3.x - ai_center.x, p3.z - ai_center.z).length() < 0.38 and p3.y > -0.65 and p3.y < 1.05:
				_sound.play_event("bonk", 0.72)
				_spawn_chalk_puff(p3)
				opp_m.apply_hit(Vector2(vel.x, vel.z), 1.25)
				_ai_chasing_player = false
				if _phase == PoolConstants.GamePhase.AI_THINKING:
					_cue_stick.visible = false
					_aim_guide.visible = false
					_ai_stage = 1
					_ai_timer = 1.3
					_hud.show_toast("МЕЛОК В ЛОБ!", "Прицел берсерка сорван издалека!", false, 2.0)
				remove_it = true
		elif not remove_it and not pr["from_player"]:
			if p3.distance_to(_camera.global_position) < 0.44:
				_spawn_chalk_puff(p3)
				if _player_blocking:
					_sound.play_event("parry", 0.72)
					_hud.show_toast("ОТБИЛИ МЕЛОК!", "Чёткий блок кием!", false, 1.4)
				else:
					_jolt_player(Vector2(vel.x, vel.z), 0.55, 0.45, "МЕЛОК ПРИЛЕТЕЛ В ЛИЦО!")
				remove_it = true

		if not remove_it and absf(p3.y - PoolConstants.BALL_RADIUS) < 0.055:
			for b in _physics.balls:
				if b.pocketed or b.dropping:
					continue
				if Vector2(p3.x, p3.z).distance_to(b.pos) < PoolConstants.BALL_RADIUS + 0.035:
					b.vel += Vector2(vel.x, vel.z).normalized() * 1.15
					_sound.play_event("ball", 0.5)
					_spawn_chalk_puff(p3)
					remove_it = true
					break

		if not remove_it:
			var over_table: bool = absf(p3.x) < 1.45 and absf(p3.z) < 0.82
			if (over_table and p3.y <= 0.015) or p3.y <= -0.76 or absf(p3.x) > 4.05 or absf(p3.z) > 3.25:
				_spawn_chalk_puff(p3)
				remove_it = true

		if remove_it:
			node.queue_free()
			_chalk_projectiles.remove_at(i)

	# --- 2. Flying REAL 3D Billiard Balls! ---
	for i in range(_thrown_balls.size() - 1, -1, -1):
		var tb := _thrown_balls[i]
		var bnode: MeshInstance3D = tb["node"]
		var vel: Vector3 = tb["vel"]
		vel.y -= 9.8 * delta
		tb["vel"] = vel
		tb["life"] = float(tb["life"]) - delta
		bnode.position += vel * delta
		bnode.rotation += Vector3(14.0, 9.0, 12.0) * delta

		var p3: Vector3 = bnode.position
		var remove_it: bool = float(tb["life"]) <= 0.0

		# Hit opponent (AI or LAN!) -> HEAVY KNOCKDOWN ON THE FLOOR!
		if not remove_it and tb["from_player"] and not tb["hit_target"]:
			var opp_m := _get_opponent_model()
			var ai_center := Vector3(opp_m.world_pos.x, 0.45, opp_m.world_pos.y)
			if Vector2(p3.x - ai_center.x, p3.z - ai_center.z).length() < 0.42 and p3.y > -0.65 and p3.y < 1.08:
				tb["hit_target"] = true
				_sound.play_event("bonk", 1.0)
				_sound.play_event("ko", 0.8)
				_cam_shake = 0.70
				_spawn_chalk_puff(p3)
				opp_m.trigger_knockdown(Vector2(vel.x, vel.z), 3.4)
				_ai_chasing_player = false
				_ai_harass_timer = 3.8
				if _phase == PoolConstants.GamePhase.AI_THINKING:
					_cue_stick.visible = false
					_aim_guide.visible = false
					_ai_stage = 1
					_ai_timer = 3.4
				_hud.show_toast("ПРЯМОЕ ПОПАДАНИЕ ШАРОМ #%d!" % int(tb["ball_id"]), "Соперник сбит с ног!", false, 2.4)
				# Bounce ball realistically off opponent
				vel = Vector3(-vel.x * 0.35, absf(vel.y) * 0.4 + 1.2, -vel.z * 0.35)
				tb["vel"] = vel
				tb["life"] = minf(float(tb["life"]), 1.2)

		# Opponent's thrown ball hitting Player -> BLOCK TO REFLECT IT BACK LIKE BASEBALL!
		elif not remove_it and not tb["from_player"] and not tb["hit_target"]:
			if p3.distance_to(_camera.global_position) < 0.50:
				if _player_blocking:
					# EPIC CUE PARRY REFLECTION STRAIGHT BACK AT THE OPPONENT!
					var opp_m := _get_opponent_model()
					_sound.play_event("parry", 1.0)
					_sound.play_event("ball", 0.95)
					_cam_shake = 0.45
					_fp_hands.trigger_brawl_swing()
					tb["from_player"] = true
					var to_ai3 := (Vector3(opp_m.world_pos.x, 0.52, opp_m.world_pos.y) - p3).normalized()
					tb["vel"] = to_ai3 * 13.5 + Vector3(0.0, 1.4, 0.0)
					tb["life"] = 2.4
					if _lan_mode:
						_net.send_brawl_action("ball_throw", p3, tb["vel"], int(tb["ball_id"]))
					_hud.show_toast("ОТБИЛИ ШАР КИЕМ ОБРАТНО!", "Безумное парирование!", false, 2.0)
				else:
					tb["hit_target"] = true
					_jolt_player(Vector2(vel.x, vel.z), 1.15, 1.35, "АЙ! В ВАС ПРИЛЕТЕЛ ШАР #%d!" % int(tb["ball_id"]))
					vel = Vector3(-vel.x * 0.3, 1.0, -vel.z * 0.3)
					tb["vel"] = vel
					tb["life"] = minf(float(tb["life"]), 1.0)

		# Smash into real balls on the pool table (offline only to preserve LAN authority)
		if not _lan_mode and not remove_it and absf(p3.y - PoolConstants.BALL_RADIUS) < 0.075:
			for b in _physics.balls:
				if b.pocketed or b.dropping:
					continue
				if Vector2(p3.x, p3.z).distance_to(b.pos) < PoolConstants.BALL_DIAMETER * 1.15:
					var hdir := Vector2(vel.x, vel.z)
					if hdir.length() > 0.1:
						b.vel += hdir.normalized() * clampf(hdir.length() * 0.38, 1.2, 3.8)
					_sound.play_event("ball", 0.95)
					vel.x *= -0.35
					vel.z *= -0.35
					vel.y = maxf(absf(vel.y) * 0.45, 0.9)
					tb["vel"] = vel
					if _phase == PoolConstants.GamePhase.AIMING:
						_cue_stick.visible = false
						_aim_guide.visible = false
						_phase = PoolConstants.GamePhase.SIMULATING
					break

		# Bounce off table surface, floor, and walls!
		if not remove_it:
			var over_table: bool = absf(p3.x) < 1.32 and absf(p3.z) < 0.68
			if over_table and p3.y <= PoolConstants.BALL_RADIUS and vel.y < 0.0:
				bnode.position.y = PoolConstants.BALL_RADIUS
				vel.y = -vel.y * 0.48
				vel.x *= 0.72
				vel.z *= 0.72
				tb["vel"] = vel
				tb["bounces"] = int(tb["bounces"]) + 1
				_sound.play_event("cushion", 0.65)
				# If this was a real table ball and slowed down on the felt, drop it back into live physics!
				if tb["from_table"] and int(tb["bounces"]) >= 2:
					_return_thrown_table_ball(int(tb["ball_id"]), Vector2(p3.x, p3.z), true)
					tb["from_table"] = false
					remove_it = true
			elif not over_table and p3.y <= -0.78 + PoolConstants.BALL_RADIUS and vel.y < 0.0:
				bnode.position.y = -0.78 + PoolConstants.BALL_RADIUS
				vel.y = -vel.y * 0.52
				vel.x *= 0.76
				vel.z *= 0.76
				tb["vel"] = vel
				tb["bounces"] = int(tb["bounces"]) + 1
				_sound.play_event("ball", 0.55)
			if absf(p3.x) > 3.98:
				bnode.position.x = clampf(p3.x, -3.98, 3.98)
				vel.x = -vel.x * 0.65
				tb["vel"] = vel
				_sound.play_event("cushion", 0.55)
			if absf(p3.z) > 3.18:
				bnode.position.z = clampf(p3.z, -3.18, 3.18)
				vel.z = -vel.z * 0.65
				tb["vel"] = vel
				_sound.play_event("cushion", 0.55)

		if remove_it:
			if tb["from_table"]:
				_return_thrown_table_ball(int(tb["ball_id"]), Vector2(p3.x, p3.z), true)
			bnode.queue_free()
			_thrown_balls.remove_at(i)

func _update_dust_puffs(delta: float) -> void:
	for j in range(_dust_puffs.size() - 1, -1, -1):
		var dp := _dust_puffs[j]
		var pn: MeshInstance3D = dp["node"]
		dp["life"] = float(dp["life"]) - delta
		pn.position += (dp["vel"] as Vector3) * delta
		pn.scale += Vector3.ONE * delta * 2.2
		if float(dp["life"]) <= 0.0:
			pn.queue_free()
			_dust_puffs.remove_at(j)

func _update_ai_brawl_harassment(delta: float) -> void:
	if _p2_model.is_stunned_or_ko() or _phase == PoolConstants.GamePhase.AI_THINKING or _phase == PoolConstants.GamePhase.GAME_OVER:
		_ai_chasing_player = false
		return

	_ai_harass_timer -= delta
	if _ai_chasing_player:
		var dist := _p2_model.world_pos.distance_to(_walk_pos)
		if dist < 1.85 and _ai_attack_cd <= 0.0:
			_perform_ai_melee_attack()
			# Relentless berserker! Keep pressuring quickly unless parried!
			if not _p2_model.is_stunned_or_ko():
				_ai_harass_timer = randf_range(0.95, 1.75)
			_ai_chasing_player = false
		elif not _p2_model.is_walking():
			_p2_model.walk_to(_walk_pos)
		return

	if _ai_harass_timer <= 0.0:
		var dist := _p2_model.world_pos.distance_to(_walk_pos)
		var roll: float = randf()
		if dist < 2.5 or roll < 0.52:
			# Aggressive sprint straight at the player to whack them!
			_ai_chasing_player = true
			_p2_model.walk_to(_walk_pos)
			_hud.show_toast("БЕРСЕРК ИИ НЕСЁТСЯ С КИЕМ!", "[ПКМ] блок/парирование или [T] кинуть в него шар!", true, 1.8)
		elif roll < 0.84:
			# Hurl a real numbered billiard ball straight at the player's head!
			_p2_model.trigger_cue_swing(_walk_pos)
			_throw_billiard_ball(false)
			_ai_harass_timer = randf_range(1.2, 2.1)
			_hud.show_toast("В ВАС ЛЕТИТ ШАР!", "Зажмите [ПКМ], чтобы отбить его кием обратно!", true, 1.6)
		elif roll < 0.93:
			# Mischievous cue sweep on table balls if close to table!
			_p2_model.trigger_cue_swing(Vector2.ZERO)
			var nudged: bool = false
			for b in _physics.balls:
				if b.pocketed or b.dropping:
					continue
				if b.pos.distance_to(_p2_model.world_pos) < 1.85:
					b.vel += Vector2(randf_range(-1.8, 1.8), randf_range(-1.8, 1.8))
					nudged = true
					break
			if nudged:
				_sound.play_event("ball", 0.8)
				_hud.show_toast("ИИ СБИЛ ШАРЫ НА СТОЛЕ!", "Он жульничает — огрейте его кием [F]!", true, 1.9)
			else:
				_throw_billiard_ball(false)
			_ai_harass_timer = randf_range(1.3, 2.2)
		else:
			# Fast blue chalk throw!
			_p2_model.trigger_cue_swing(_walk_pos)
			_throw_chalk_cube(false)
			_ai_harass_timer = randf_range(1.1, 1.9)

func _perform_ai_melee_attack() -> void:
	_ai_attack_cd = 1.05
	_p2_model.trigger_cue_swing(_walk_pos)
	_sound.play_event("whoosh", 0.9)

	var dist := _p2_model.world_pos.distance_to(_walk_pos)
	if dist > 2.15:
		return

	if _player_blocking and not _in_shot_stance:
		# Successful parry! Stagger AI strongly!
		_sound.play_event("parry", 1.0)
		_cam_shake = 0.35
		_p2_model.apply_hit(_p2_model.world_pos - _walk_pos, 1.85)
		_ai_stagger_hits = 1
		_ai_stagger_decay = 4.2
		_hud.show_toast("ПАРИРОВАНИЕ КИЕМ!", "Берсерк оглушён! Ударьте [F] или швырните шар [T]!", false, 2.1)
	else:
		var push_dir := (_walk_pos - _p2_model.world_pos).normalized()
		_jolt_player(push_dir, 0.90, 0.85, "БАМ! БЕРСЕРК ОГРЕЛ ВАС КИЕМ!")

func _jolt_player(push_dir: Vector2, shake_amp: float, dizzy_dur: float, title: String) -> void:
	_sound.play_event("bonk", 1.0)
	_hud.trigger_hit_flash()
	_cam_shake = maxf(_cam_shake, shake_amp)
	_player_dizzy_timer = maxf(_player_dizzy_timer, dizzy_dur)
	_player_knock_vel = push_dir.normalized() * 3.4

	if _in_shot_stance:
		_aim_dir = _aim_dir.rotated(randf_range(-0.65, 0.65)).normalized()
		_exit_shot_stance()

	_hud.show_toast(title, "Отбивайтесь кием [F], блоком [ПКМ] или кидайте шары [T]!", true, 2.0)

# ==============================================================================
# LAN MULTIPLAYER (HOST-AUTHORITATIVE WPA 8-BALL OVER ENET)
# ==============================================================================

func _build_full_snapshot(toast_title: String = "", toast_sub: String = "") -> Dictionary:
	return {
		"balls": _physics.serialize_balls(),
		"rules": _rules.serialize_state(),
		"felt_theme": _felt_theme,
		"toast_title": toast_title,
		"toast_sub": toast_sub,
	}

func _on_lan_lobby_opened(felt_theme: int) -> void:
	_felt_theme = felt_theme
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)
	_net.start_discovery()
	_update_mouse_capture()

func _on_lan_lobby_closed() -> void:
	_net.disconnect_lan()
	_net.stop_discovery()
	_lan_mode = false
	_hud.set_lan_mode(false)
	_update_mouse_capture()

func _on_lan_host_requested(player_name: String, port: int, felt_theme: int, lan_submode: int) -> void:
	_felt_theme = felt_theme
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)
	_net.start_host(player_name, felt_theme, port, lan_submode)

func _on_lan_cancel_host_requested() -> void:
	_net.disconnect_lan()
	_hud.set_lan_hosting_state(false)
	_hud.set_lan_status("Ожидание соперника отменено.", false)
	_net.start_discovery()

func _on_lan_join_requested(ip: String, port: int, player_name: String) -> void:
	_net.join_server(ip, port, player_name)

func _on_lan_host_started(port: int, local_ips: Array[String]) -> void:
	_hud.set_lan_hosting_state(true, port, local_ips)
	_hud.set_lan_status("Сервер открыт на порту %d. Ждём второго игрока..." % port, false)

func _on_lan_servers_updated(servers: Array[Dictionary]) -> void:
	_hud.update_lan_servers(servers)

func _on_lan_error(message: String) -> void:
	_hud.set_lan_hosting_state(false)
	_hud.set_lan_status(message, true)
	if _hud.is_lan_lobby_open():
		_net.start_discovery()

func _on_lan_connected(is_host_flag: bool, _h_name: String, _c_name: String, felt_theme: int, lan_submode: int) -> void:
	_lan_mode = true
	_vs_ai = false
	_brawl_mode = (lan_submode == PoolConstants.LanSubMode.BRAWL)
	_tiger_mode = (lan_submode == PoolConstants.LanSubMode.CHINESE_TIGER)
	_felt_theme = felt_theme
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)
	_hud.set_lan_mode(true)
	_hud.hide_all_overlays_for_match()
	_cursor_unlocked_manually = false
	_remote_in_stance = false
	_remote_blocking = false
	_cue_chalk = 1.0
	_hud.update_chalk(_cue_chalk)

	_p1_model.brawl_armed = _brawl_mode
	_p2_model.brawl_armed = _brawl_mode
	_p1_model.reset_brawl_state()
	_p2_model.reset_brawl_state()
	_p1_model.network_controlled = not is_host_flag
	_p2_model.network_controlled = is_host_flag
	_player_upgrades = [{}, {}]

	_rules.reset_match()
	if is_host_flag:
		_start_rack(0)
	else:
		# Spawn guest nicely on the side of the table watching the break
		_walk_pos = Vector2(0.0, -1.78)
		_walk_yaw = PI
		_walk_pitch = -0.34
		_walk_y_offset = 0.0
		_walk_vel_y = 0.0
		_p1_model.teleport_to(Vector2(-2.05, 0.0), Vector2.ZERO)
		_p2_model.teleport_to(Vector2(0.0, -1.78), Vector2.ZERO)
		_setup_tiger_mode_for_rack()
		_phase = PoolConstants.GamePhase.WAITING_OPPONENT
		_hud.update_status("ПОДКЛЮЧЕНО К LAN", "Синхронизация стола с хостом...")
		_update_character_visibility()
		_update_mouse_capture()

func _on_lan_disconnected(reason: String) -> void:
	_on_return_to_menu()
	_hud.show_lan_lobby(true)
	_net.start_discovery()
	_hud.set_lan_status(reason, true)

func _on_net_rack_synced(snapshot: Dictionary) -> void:
	if not _is_lan_client():
		return
	_hud.close_decision_modal()
	_hud.close_gameover_modal()
	var balls_data: Dictionary = snapshot.get("balls", {})
	var rules_data: Dictionary = snapshot.get("rules", {})
	_physics.apply_serialized_balls(balls_data, true)
	_rules.apply_state(rules_data)
	var synced_felt: int = int(snapshot.get("felt_theme", _felt_theme))
	if synced_felt != _felt_theme:
		_felt_theme = synced_felt
		_table.set_felt_theme(_felt_theme)
		_hud.update_felt_label(_felt_theme)
	_english_xy = Vector2.ZERO
	_hud.reset_spin_widget()
	_shot_power = 0.0
	_hud.update_power(0.0)
	_in_shot_stance = false
	_remote_in_stance = false
	_sync_ball_visuals()
	_enter_turn_phase()
	var tt: String = str(snapshot.get("toast_title", ""))
	var ts: String = str(snapshot.get("toast_sub", ""))
	if tt != "":
		_hud.show_toast(tt, ts, false, 3.6)

func _on_net_balls_snapshot(balls_data: Dictionary, audio_events: Array) -> void:
	if not _is_lan_client():
		return
	_physics.apply_serialized_balls(balls_data, false)
	_sync_ball_visuals()
	for ev in audio_events:
		if ev is Dictionary:
			_sound.play_event(str(ev.get("t", "ball")), float(ev.get("i", 0.5)))

func _on_net_cue_preview(pos: Vector2) -> void:
	if not _lan_mode or _phase != PoolConstants.GamePhase.WAITING_OPPONENT:
		return
	var clamped := _physics.clamp_placement_to_table(pos, _rules.behind_head_string)
	_physics.balls[0].pos = clamped
	_physics.balls[0].pocketed = false
	_physics.balls[0].dropping = false
	_physics.balls[0].height = 0.0
	_sync_ball_visuals()

func _on_net_place_cue(pos: Vector2) -> void:
	if not _lan_mode or _phase != PoolConstants.GamePhase.WAITING_OPPONENT:
		return
	var clamped := _physics.clamp_placement_to_table(pos, _rules.behind_head_string)
	if _is_lan_host() and not _physics.is_valid_ball_placement(clamped, 0, _rules.behind_head_string):
		clamped = _physics.find_respot_position(0)
	_physics.balls[0].pos = clamped
	_physics.balls[0].pocketed = false
	_physics.balls[0].dropping = false
	_physics.balls[0].height = 0.0
	_rules.ball_in_hand = false
	_table.set_kitchen_highlight(false)
	_sync_ball_visuals()
	var opp_name := _get_p1_name() if _rules.current_player == 0 else _get_p2_name()
	_hud.update_status("ХОД СОПЕРНИКА", "%s целится и готовится к удару..." % opp_name)

func _on_net_pocket_called(pocket_idx: int, manual: bool) -> void:
	if not _lan_mode or pocket_idx < 0 or pocket_idx >= 6:
		return
	_rules.called_pocket = pocket_idx
	_rules.manual_pocket_call = manual
	_table.set_pocket_indicators(pocket_idx, true)
	var pnames := PoolConstants.get_pocket_names_ru()
	var opp_name := _get_p1_name() if _rules.current_player == 0 else _get_p2_name()
	_hud.show_toast("%s ЗАКАЗАЛ ЛУЗУ #%d" % [opp_name, pocket_idx + 1], pnames[pocket_idx], false, 2.2)

func _on_net_shot_requested(dir: Vector2, power_01: float, english: Vector2, chalk_01: float) -> void:
	if not _is_lan_host():
		return
	if _rules.current_player != 1 or _phase != PoolConstants.GamePhase.WAITING_OPPONENT:
		return
	var safe_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var safe_power := clampf(power_01, 0.03, 1.0)
	var safe_eng := english
	if safe_eng.length() > SpinWidget.MAX_SPIN_R:
		safe_eng = safe_eng.normalized() * SpinWidget.MAX_SPIN_R
	_cue_stick.visible = true
	_cue_stick.update_pose(_physics.balls[0].pos, safe_dir, safe_power, safe_eng)
	_execute_shot(safe_dir, safe_power, safe_eng, clampf(chalk_01, 0.0, 1.0))

func _on_net_shot_started(shooter_idx: int, dir: Vector2, power_01: float, english: Vector2) -> void:
	if not _is_lan_client():
		return
	_phase = PoolConstants.GamePhase.SIMULATING
	_remote_in_stance = false
	_aim_guide.visible = false
	_hud.update_power(0.0)
	_hud.update_status("УДАР ВЫПОЛНЕН", "Ждём остановки шаров...")
	if shooter_idx == 0:
		_p1_model.trigger_strike()
		_cue_stick.visible = true
		_cue_stick.update_pose(_physics.balls[0].pos, dir, power_01, english)
		_cue_stick.trigger_strike_animation(power_01)

func _on_net_turn_outcome(snapshot: Dictionary, toast_title: String, toast_sub: String, is_foul: bool, outcome_status: String, winner: int) -> void:
	if not _is_lan_client():
		return
	_physics.apply_serialized_balls(snapshot.get("balls", {}), true)
	_rules.apply_state(snapshot.get("rules", {}))
	_sync_ball_visuals()
	_english_xy = Vector2.ZERO
	_hud.reset_spin_widget()
	_table.set_pocket_indicators(-1, false)
	_hud.update_scoreboard(_get_p1_name(), _get_p2_name(), _rules, _physics)

	if outcome_status == "win" or outcome_status == "loss":
		_phase = PoolConstants.GamePhase.GAME_OVER
		_in_shot_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_hud.set_action_prompt("")
		_sound.play_event("win" if winner == _net.local_player_idx else "foul", 1.0)
		if _economy != null and winner == _net.local_player_idx:
			_economy.add_money(100)
		if winner == 0:
			_p1_model.trigger_celebrate()
		elif winner == 1:
			_p2_model.trigger_celebrate()
		_hud.show_gameover(toast_title, toast_sub)
		_update_character_visibility()
		_update_mouse_capture()
		return

	if outcome_status == "decision":
		_phase = PoolConstants.GamePhase.DECISION
		_in_shot_stance = false
		_cue_stick.visible = false
		_aim_guide.visible = false
		_fp_hands.hide_all()
		_hud.set_action_prompt("")
		if is_foul:
			_sound.play_event("foul", 0.85)
		if _rules.decision_player == _net.local_player_idx:
			_hud.show_decision(_rules.pending_decision, toast_sub)
		else:
			var dec_name := _get_p1_name() if _rules.decision_player == 0 else _get_p2_name()
			_hud.update_status("РЕШЕНИЕ СОПЕРНИКА", "%s выбирает действие по правилам WPA..." % dec_name)
			_hud.show_toast(toast_title, toast_sub, is_foul, 3.4)
		_update_mouse_capture()
		return

	if is_foul:
		_sound.play_event("foul", 0.85)
	_hud.show_toast(toast_title, toast_sub, is_foul, 3.4)
	_enter_turn_phase()

func _on_net_decision_requested(choice: String) -> void:
	if not _is_lan_host():
		return
	if _phase != PoolConstants.GamePhase.DECISION or _rules.decision_player != 1:
		return
	var msg := _rules.resolve_decision(choice, _physics)
	_sync_ball_visuals()
	_hud.show_toast("РЕШЕНИЕ СОПЕРНИКА", msg, false, 3.0)
	_net.send_rack_sync(_build_full_snapshot("ПРАВИЛА WPA", msg))
	_enter_turn_phase()

func _on_net_new_rack_requested() -> void:
	if not _is_lan_host():
		return
	if _phase == PoolConstants.GamePhase.GAME_OVER:
		_hud.close_gameover_modal()
		_on_new_rack()

func _on_net_felt_theme_synced(felt_theme: int) -> void:
	_felt_theme = felt_theme
	_table.set_felt_theme(_felt_theme)
	_hud.update_felt_label(_felt_theme)

func _on_net_remote_avatar(pos: Vector2, yaw: float, walking: bool, in_stance: bool, aim_dir: Vector2, power: float, english: Vector2, jump_y: float, sprinting: bool, blocking: bool) -> void:
	if not _lan_mode or not _net.is_in_match:
		return
	var remote_model := _p2_model if _net.is_host else _p1_model
	var show_stance: bool = in_stance and (_phase == PoolConstants.GamePhase.WAITING_OPPONENT)
	_remote_in_stance = show_stance
	_remote_blocking = blocking
	if aim_dir.length_squared() > 0.0001:
		_remote_aim_dir = aim_dir.normalized()
	_remote_shot_power = clampf(power, 0.0, 1.0)
	_remote_english_xy = english
	remote_model.apply_network_pose(pos, yaw, walking, show_stance, _physics.balls[0].pos, _remote_aim_dir, _remote_shot_power, jump_y, sprinting)

func _on_net_brawl_action(kind: String, origin: Vector3, dir: Vector3, extra_id: int) -> void:
	if not _lan_mode or not _brawl_mode or _phase == PoolConstants.GamePhase.GAME_OVER:
		return
	var opp_m := _get_opponent_model()
	if kind == "swing":
		opp_m.trigger_cue_swing(Vector2(origin.x + dir.x, origin.z + dir.z))
		_sound.play_event("whoosh", 0.85)
	elif kind == "melee_hit":
		if _player_blocking and not _in_shot_stance:
			_sound.play_event("parry", 1.0)
			_cam_shake = 0.35
			opp_m.apply_hit(opp_m.world_pos - _walk_pos, 1.65)
			_net.send_brawl_action("parry_back", Vector3(_walk_pos.x, 0.5, _walk_pos.y), Vector3(opp_m.world_pos.x - _walk_pos.x, 0.0, opp_m.world_pos.y - _walk_pos.y), -1)
			_hud.show_toast("ПАРИРОВАНИЕ КИЕМ!", "Вы отбили удар соперника!", false, 1.9)
		else:
			_jolt_player(Vector2(dir.x, dir.z), 0.90, 0.95, "БАМ! СОПЕРНИК ОГРЕЛ ВАС КИЕМ!")
	elif kind == "parry_back":
		_sound.play_event("parry", 1.0)
		_jolt_player(Vector2(dir.x, dir.z), 0.55, 0.65, "ВАШ УДАР ПАРИРОВАН КИЕМ!")
	elif kind == "chalk_throw":
		opp_m.trigger_cue_swing(_walk_pos)
		_sound.play_event("whoosh", 0.55)
		var cube := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.032, 0.032, 0.032)
		cube.mesh = bm
		cube.material_override = _chalk_mat
		cube.position = origin
		add_child(cube)
		_chalk_projectiles.append({"node": cube, "vel": dir, "from_player": false, "life": 2.4})
	elif kind == "ball_throw":
		opp_m.trigger_cue_swing(_walk_pos)
		_sound.play_event("whoosh", 0.9)
		var ball_id: int = clampi(extra_id, 1, 15)
		var ball_node := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = PoolConstants.BALL_RADIUS * 1.12
		sph.height = PoolConstants.BALL_DIAMETER * 1.12
		sph.radial_segments = 24
		sph.rings = 16
		ball_node.mesh = sph
		ball_node.material_override = BallTextureGen.get_ball_material(ball_id)
		ball_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ball_node.position = origin
		add_child(ball_node)
		_thrown_balls.append({
			"node": ball_node,
			"vel": dir,
			"ball_id": ball_id,
			"from_table": false,
			"from_player": false,
			"life": 3.2,
			"bounces": 0,
			"hit_target": false,
		})

func _on_net_tiger_sync(tiger_state: Dictionary, orbs: Array, player_upgrades: Array, chaos_state: Dictionary) -> void:
	if not _is_lan_client() or not _tiger_mode:
		return
	_tiger.apply_network_state(tiger_state)
	if player_upgrades.size() >= 2:
		var old_my: Dictionary = _player_upgrades[1].duplicate()
		_player_upgrades = [_normalize_upgrade_dict(player_upgrades[0]), _normalize_upgrade_dict(player_upgrades[1])]
		for k in _player_upgrades[1].keys():
			var new_lvl: int = int(_player_upgrades[1][k])
			var old_lvl: int = int(old_my.get(k, 0))
			if new_lvl > old_lvl:
				var info := PoolConstants.get_tiger_buff_info(int(k))
				_sound.play_event("powerup", 0.90)
				_hud.show_toast("УЛУЧШЕНИЕ УР.%d: %s!" % [new_lvl, str(info["name"]).to_upper()], str(info["desc"]), false, 2.8)
	var new_chaos_name: String = str(chaos_state.get("name", ""))
	if new_chaos_name != "" and new_chaos_name != _chaos_event_name:
		_cam_shake = maxf(_cam_shake, 0.48)
		_sound.play_event("roar", 0.85)
		_hud.show_toast("ХАОС ТИГРА!", new_chaos_name, false, 3.0)
	_chaos_event_name = new_chaos_name
	_table_tilt_target = Vector2(float(chaos_state.get("tx", 0.0)), float(chaos_state.get("tz", 0.0)))
	_table_lift_target = float(chaos_state.get("ly", 0.0))
	_apply_network_tiger_orbs(orbs)
	_refresh_upgrades_hud()

func _on_net_pet_tiger_requested() -> void:
	if not _is_lan_host() or not _tiger_mode:
		return
	_grant_tiger_pet_blessing(1)

func _on_net_chalk_effect() -> void:
	var opp_m := _get_opponent_model()
	_sound.play_event("chalk", 0.65)
	_spawn_chalk_puff(Vector3(opp_m.world_pos.x, 0.55, opp_m.world_pos.y))

func _on_net_vape_effect(flavor_idx: int) -> void:
	var idx: int = clampi(flavor_idx, 0, VAPE_FLAVORS.size() - 1)
	var flv: Dictionary = VAPE_FLAVORS[idx]
	var opp_m := _get_opponent_model()
	opp_m.trigger_vape(flv["color"])
	_sound.play_event("vape_inhale", 0.65)
	_remote_vape_flavor_idx = idx
	_remote_vape_exhale_timer = 0.72
	var opp_name := _get_p2_name() if _get_local_player_idx() == 0 else _get_p1_name()
	_hud.show_toast("%s ЗАТЯНУЛСЯ ВЕЙПОМ!" % opp_name, "Вкус: %s" % str(flv["name"]), false, 1.8)

# ==============================================================================
# CUE CHALKING ("НАТИРАНИЕ КИЯ МЕЛКОМ")
# ==============================================================================

func _trigger_chalk_cue() -> void:
	if _fp_hands.is_chalking():
		return
	_cue_chalk = 1.0
	_hud.update_chalk(_cue_chalk)
	_sound.play_event("chalk", 0.92)
	if _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
		_fp_hands.trigger_chalk_animation()
		_chalk_dust_timer = 0.08
	else:
		var cue_p := _physics.balls[0].pos
		_spawn_chalk_puff(Vector3(cue_p.x, PoolConstants.BALL_RADIUS + 0.06, cue_p.y))
	if _lan_mode and _net.is_in_match:
		_net.send_chalk_effect()
	_hud.show_toast("КИЙ НАТЁРТ МЕЛКОМ!", "Сцепление 100% — максимальный винт без риска кикса!", false, 2.0)

func _consume_local_chalk(english: Vector2) -> void:
	var cost: float = 0.20 + english.length() * 0.24
	_cue_chalk = maxf(0.0, _cue_chalk - cost)
	_hud.update_chalk(_cue_chalk)
	if _cue_chalk < 0.25:
		_hud.show_toast("МЕЛ ПОЧТИ СТЁРСЯ!", "Нажмите [X], чтобы натереть кий мелком перед ударом с винтом.", true, 2.4)

# ==============================================================================
# 3D VAPE POD & VOLUMETRIC VAPOR CLOUDS (Button [V])
# ==============================================================================

func _trigger_vape() -> void:
	if _vape_cd > 0.0 or _fp_hands.is_vaping() or _fp_hands.is_chalking():
		return
	_vape_cd = 1.65
	_vape_puff_count += 1
	if _vape_puff_count > 1 and _vape_puff_count % 3 == 1:
		_vape_flavor_idx = (_vape_flavor_idx + 1) % VAPE_FLAVORS.size()
	var flv: Dictionary = VAPE_FLAVORS[_vape_flavor_idx]
	var led_col: Color = flv["color"]
	_sound.play_event("vape_inhale", 0.90)
	var me_m := _p1_model if _get_local_player_idx() == 0 else _p2_model
	me_m.trigger_vape(led_col)
	if _lan_mode and _net.is_in_match:
		_net.send_vape_effect(_vape_flavor_idx)
	if _camera_mode == PoolConstants.CameraMode.WALK_3D and not _in_shot_stance:
		_fp_hands.trigger_vape_animation(led_col)
	else:
		_vape_orbit_exhale_timer = 0.65
	_hud.show_toast("ЗАТЯЖКА ВЕЙПОМ #%d" % _vape_puff_count, "Вкус: %s  •  Нажми [↑], чтобы покрутить кейсы CS:GO!" % str(flv["name"]), false, 1.9)

func _start_vape_exhale() -> void:
	_sound.play_event("vape_exhale", 0.95)
	_vape_cloud_burst_left = 18
	_vape_cloud_burst_timer = 0.0

func _spawn_vape_smoke_puff(from_opponent: bool = false, flavor_idx: int = -1) -> void:
	if _vape_puff_mesh == null:
		_vape_puff_mesh = SphereMesh.new()
		_vape_puff_mesh.radius = 0.055
		_vape_puff_mesh.height = 0.11
		_vape_puff_mesh.radial_segments = 14
		_vape_puff_mesh.rings = 10

	var use_idx: int = _vape_flavor_idx if flavor_idx < 0 else clampi(flavor_idx, 0, VAPE_FLAVORS.size() - 1)
	var flv: Dictionary = VAPE_FLAVORS[use_idx]
	var ccol: Color = flv["cloud"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(ccol.r, ccol.g, ccol.b, randf_range(0.42, 0.60))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var puff := MeshInstance3D.new()
	puff.mesh = _vape_puff_mesh
	puff.material_override = mat
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var fwd: Vector3
	var right: Vector3
	var start_pos: Vector3
	if from_opponent:
		var opp_m := _get_opponent_model()
		fwd = opp_m.get_look_forward_3d()
		right = opp_m.global_transform.basis.x.normalized()
		start_pos = opp_m.get_mouth_world_pos() + right * randf_range(-0.03, 0.03)
	elif _camera_mode == PoolConstants.CameraMode.WALK_3D:
		fwd = -_camera.global_transform.basis.z.normalized()
		right = _camera.global_transform.basis.x.normalized()
		var up := _camera.global_transform.basis.y.normalized()
		start_pos = _camera.global_position + fwd * 0.24 - up * 0.07 + right * randf_range(-0.04, 0.04)
	else:
		var me_m := _p1_model if _get_local_player_idx() == 0 else _p2_model
		fwd = me_m.get_look_forward_3d()
		right = me_m.global_transform.basis.x.normalized()
		start_pos = me_m.get_mouth_world_pos() + right * randf_range(-0.03, 0.03)

	puff.position = start_pos
	var init_s: float = randf_range(0.75, 1.25)
	puff.scale = Vector3.ONE * init_s
	add_child(puff)

	var vel := fwd * randf_range(1.15, 2.05) + right * randf_range(-0.32, 0.32) + Vector3(0.0, randf_range(0.10, 0.34), 0.0)
	var max_life: float = randf_range(1.75, 2.65)
	_vape_puffs.append({
		"node": puff,
		"mat": mat,
		"vel": vel,
		"life": max_life,
		"max_life": max_life,
		"base_alpha": mat.albedo_color.a,
		"grow": randf_range(1.9, 3.1),
		"curl": randf_range(-0.45, 0.45),
	})

func _update_vape_puffs(delta: float) -> void:
	for i in range(_vape_puffs.size() - 1, -1, -1):
		var vp: Dictionary = _vape_puffs[i]
		var n: MeshInstance3D = vp["node"]
		var mat: StandardMaterial3D = vp["mat"]
		var life: float = float(vp["life"]) - delta
		vp["life"] = life
		if life <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_vape_puffs.remove_at(i)
			continue
		var vel: Vector3 = vp["vel"]
		vel.x *= exp(-delta * 1.45)
		vel.z *= exp(-delta * 1.45)
		vel.y = lerpf(vel.y, 0.24, clampf(delta * 1.6, 0.0, 1.0))
		vel.x += sin(life * 2.8) * float(vp["curl"]) * delta
		vp["vel"] = vel
		n.position += vel * delta
		n.scale += Vector3.ONE * float(vp["grow"]) * delta
		var frac: float = clampf(life / float(vp["max_life"]), 0.0, 1.0)
		var col := mat.albedo_color
		col.a = float(vp["base_alpha"]) * pow(frac, 1.25)
		mat.albedo_color = col

# ==============================================================================
# CHINESE BILLIARDS WITH TIGER, PERMANENT UPGRADES & CHAOS ACTION!
# ==============================================================================

func _normalize_upgrade_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for k in (raw as Dictionary).keys():
			out[int(k)] = int((raw as Dictionary)[k])
	return out

func _get_upgrade_level(player_idx: int, buff_id: int) -> int:
	if player_idx < 0 or player_idx >= _player_upgrades.size():
		return 0
	return int(_player_upgrades[player_idx].get(buff_id, 0))

func _add_permanent_upgrade(player_idx: int, buff_id: int) -> int:
	if player_idx < 0 or player_idx >= _player_upgrades.size():
		return 0
	var cur: int = int(_player_upgrades[player_idx].get(buff_id, 0)) + 1
	_player_upgrades[player_idx][buff_id] = cur
	if buff_id == PoolConstants.TigerBuff.CHI_DOUBLE:
		_chi_double_charges[player_idx] += 1
	elif buff_id == PoolConstants.TigerBuff.FROST_STOP:
		_frost_shield_charges[player_idx] += 1
	_refresh_upgrades_hud()
	return cur

func _get_player_power_mult(player_idx: int) -> float:
	if not _tiger_mode:
		return 1.0
	var d_lvl: int = _get_upgrade_level(player_idx, PoolConstants.TigerBuff.DRAGON_FIRE)
	var c_lvl: int = _get_upgrade_level(player_idx, PoolConstants.TigerBuff.CHAOS_MULTIPLIER)
	return 1.45 + float(d_lvl) * 0.30 + float(c_lvl) * 0.25

func _get_player_spin_mult(player_idx: int) -> float:
	if not _tiger_mode:
		return 1.0
	return 1.15 + float(_get_upgrade_level(player_idx, PoolConstants.TigerBuff.TURBO_SPIN)) * 0.35

func _get_player_magnet_scale(player_idx: int) -> float:
	if not _tiger_mode:
		return 1.0
	var m_lvl: int = _get_upgrade_level(player_idx, PoolConstants.TigerBuff.POCKET_MAGNET)
	return 1.0 + float(m_lvl) * 0.45

func _refresh_upgrades_hud() -> void:
	_hud.update_upgrades_summary(
		_get_p1_name(),
		_get_p2_name(),
		_player_upgrades[0],
		_player_upgrades[1],
		_get_local_player_idx(),
		_tiger_mode,
		_chaos_event_name
	)

func _reset_table_chaos_state() -> void:
	_chaos_event_name = ""
	_chaos_event_timer = 0.0
	_chaos_next_timer = 10.5
	_table_tilt_target = Vector2.ZERO
	_table_tilt_cur = Vector2.ZERO
	_table_lift_target = 0.0
	_table_lift_cur = 0.0
	_table_pinball_timer = 0.0
	_table_vortex_timer = 0.0
	_table_pop_timer = 0.0
	_physics.table_gravity = Vector2.ZERO
	_physics.vortex_strength = 0.0
	_physics.cushion_bounce_mult = 1.0
	_physics.explosive_level = 0
	if _table:
		_table.position = Vector3.ZERO
		_table.rotation = Vector3.ZERO

func _handle_tiger_chaos_pockets() -> void:
	if _physics.shot_pocketed.is_empty():
		return
	var events := _physics.shot_pocketed.duplicate()
	_physics.shot_pocketed.clear()

	var cur: int = _rules.current_player
	var opp: int = 1 - cur
	var cur_name: String = _get_p1_name() if cur == 0 else _get_p2_name()
	var any_object_pocketed: bool = false
	var any_respot: bool = false
	var pocketed_ids: Array[int] = []
	var eight_dropped: bool = false

	for ev in events:
		var bid: int = int(ev["ball_id"])
		if bid == 0:
			# Cue ball knocked in by Tiger tilt -> immediately respot cleanly so player never soft-locks!
			var cue := _physics.balls[0]
			cue.pocketed = false
			cue.dropping = false
			cue.pocket_id = -1
			cue.height = 0.0
			cue.reset_motion()
			cue.pos = _physics.find_respot_position(0)
			any_respot = true
			if _in_shot_stance:
				_exit_shot_stance()
			_cancel_charge()
			_spawn_shockwave(cue.pos, Color(0.55, 0.92, 1.0), 0.36)
			_hud.show_toast("ТИГР УРОНИЛ БИТОК!", "Биток возвращён на стол без фола!", false, 2.3)
		elif bid == 8:
			eight_dropped = true
		else:
			any_object_pocketed = true
			pocketed_ids.append(bid)
			# Assign open table group cleanly when Tiger pockets an object ball!
			if _rules.is_table_open() and not _rules.is_break_shot:
				var grp: int = PoolConstants.get_ball_group(bid)
				if grp != PoolConstants.BallGroup.NONE:
					_rules.player_groups[cur] = grp
					_rules.player_groups[opp] = PoolConstants.BallGroup.STRIPES if grp == PoolConstants.BallGroup.SOLIDS else PoolConstants.BallGroup.SOLIDS
			if cur == _get_local_player_idx():
				_hud.add_phone_balance(15.0)
			if _tiger_orbs.size() < 4:
				_spawn_tiger_orb()

	if any_object_pocketed:
		var nums_arr: PackedStringArray = PackedStringArray()
		for pid_val in pocketed_ids:
			nums_arr.append("#" + str(pid_val))
		_hud.show_toast("ТИГР ЗАБИЛ ШАРЫ: %s!" % ", ".join(nums_arr), "Шары засчитаны в счёт партии!", false, 2.4)

	if eight_dropped:
		var cur_on_eight: bool = _rules.is_player_on_eight(_physics, cur)
		var opp_on_eight: bool = _rules.is_player_on_eight(_physics, opp)
		var any_obj_left: bool = false
		for id in range(1, 16):
			if id == 8:
				continue
			if not _physics.balls[id].pocketed and not _physics.balls[id].dropping:
				any_obj_left = true
				break

		if cur_on_eight or not any_obj_left:
			_finish_rack_from_tiger_chaos(cur, "ТИГР ЗАБИЛ 8-КУ! ПОБЕДА — %s!" % cur_name, "Хаос Императорского Тигра принёс победу в партии!")
			return
		elif opp_on_eight:
			var opp_name: String = _get_p1_name() if opp == 0 else _get_p2_name()
			_finish_rack_from_tiger_chaos(opp, "ТИГР ЗАБИЛ 8-КУ! ПОБЕДА — %s!" % opp_name, "У %s не оставалось своих шаров — партия завершена!" % opp_name)
			return
		else:
			# Early 8-ball drop from Tiger tilt -> respot 8-ball immediately so the game can ALWAYS finish!
			var b8 := _physics.balls[8]
			b8.pocketed = false
			b8.dropping = false
			b8.pocket_id = -1
			b8.height = 0.0
			b8.reset_motion()
			b8.pos = _physics.find_respot_position(8)
			any_respot = true
			_spawn_shockwave(b8.pos, Color(1.0, 0.80, 0.22), 0.42)
			_hud.show_toast("ТИГР УРОНИЛ 8-КУ РАНО!", "Чёрная 8-ка возвращена на стол — игра продолжается!", false, 2.6)

	if any_object_pocketed or any_respot:
		_sync_ball_visuals()
		_hud.update_scoreboard(_get_p1_name(), _get_p2_name(), _rules, _physics)
		if _phase == PoolConstants.GamePhase.AIMING:
			_refresh_aim_status_and_pockets()
		if _is_lan_host():
			_net.send_rack_sync(_build_full_snapshot())

func _finish_rack_from_tiger_chaos(winner_idx: int, title: String, sub: String) -> void:
	_rules.player_wins[winner_idx] += 1
	if _economy != null and winner_idx == _get_local_player_idx():
		_economy.add_money(100)
	_reset_table_chaos_state()
	_sync_ball_visuals()
	_hud.update_scoreboard(_get_p1_name(), _get_p2_name(), _rules, _physics)
	_refresh_upgrades_hud()

	_phase = PoolConstants.GamePhase.GAME_OVER
	_in_shot_stance = false
	_cancel_charge()
	_cue_stick.visible = false
	_aim_guide.visible = false
	_fp_hands.hide_all()
	_hud.set_action_prompt("")
	_sound.play_event("win", 1.0)
	if winner_idx == 0:
		_p1_model.trigger_celebrate()
	else:
		_p2_model.trigger_celebrate()
	if winner_idx == _get_local_player_idx():
		_hud.add_phone_balance(150.0)
	if _is_lan_host():
		_net.send_turn_outcome(_build_full_snapshot(), title, sub, false, "win", winner_idx)
	_hud.show_gameover(title, sub)
	_update_character_visibility()
	_update_mouse_capture()

func _ensure_table_playable_invariant() -> bool:
	# Safety net: guarantees cue ball & 8-ball can NEVER disappear and soft-lock a match!
	if _phase == PoolConstants.GamePhase.MENU or _phase == PoolConstants.GamePhase.GAME_OVER or _is_lan_client():
		return false

	# Ensure cue ball exists if not ball-in-hand
	var cue := _physics.balls[0]
	if (cue.pocketed or cue.dropping) and not _rules.ball_in_hand:
		cue.pocketed = false
		cue.dropping = false
		cue.pocket_id = -1
		cue.height = 0.0
		cue.reset_motion()
		cue.pos = _physics.find_respot_position(0)
		_sync_ball_visuals()

	# Ensure 8-ball either finishes the rack cleanly or is respotted!
	var b8 := _physics.balls[8]
	if b8.pocketed or b8.dropping:
		var cur: int = _rules.current_player
		var opp: int = 1 - cur
		var any_obj_left: bool = false
		for id in range(1, 16):
			if id == 8:
				continue
			if not _physics.balls[id].pocketed and not _physics.balls[id].dropping:
				any_obj_left = true
				break
		if _rules.is_player_on_eight(_physics, cur) or not any_obj_left:
			var cur_name: String = _get_p1_name() if cur == 0 else _get_p2_name()
			_finish_rack_from_tiger_chaos(cur, "8-КА ЗАБИТА! ПОБЕДА — %s!" % cur_name, "Партия завершена!")
			return true
		elif _rules.is_player_on_eight(_physics, opp):
			var opp_name: String = _get_p1_name() if opp == 0 else _get_p2_name()
			_finish_rack_from_tiger_chaos(opp, "8-КА ЗАБИТА! ПОБЕДА — %s!" % opp_name, "Партия завершена!")
			return true
		else:
			b8.pocketed = false
			b8.dropping = false
			b8.pocket_id = -1
			b8.height = 0.0
			b8.reset_motion()
			b8.pos = _physics.find_respot_position(8)
			_sync_ball_visuals()
			_hud.show_toast("8-КА ВОЗВРАЩЕНА НА СТОЛ", "Можно продолжать партию!", false, 2.0)
	return false

func _setup_tiger_mode_for_rack() -> void:
	_clear_tiger_orbs()
	_clear_shockwaves()
	_reset_table_chaos_state()
	_shot_had_chi_double = false
	_physics.pocket_magnet_scale = 1.0
	_physics.frost_anti_scratch = false
	# Refresh per-rack charges from permanent upgrades!
	_chi_double_charges = [
		_get_upgrade_level(0, PoolConstants.TigerBuff.CHI_DOUBLE),
		_get_upgrade_level(1, PoolConstants.TigerBuff.CHI_DOUBLE),
	]
	_frost_shield_charges = [
		_get_upgrade_level(0, PoolConstants.TigerBuff.FROST_STOP),
		_get_upgrade_level(1, PoolConstants.TigerBuff.FROST_STOP),
	]
	if not _tiger_mode:
		_tiger.visible = false
		_cue_aura_mesh.visible = false
		_refresh_upgrades_hud()
		return
	_tiger.visible = true
	_tiger.network_controlled = _is_lan_client()
	_tiger.reset_to_start()
	_tiger_roar_timer = 12.0
	_chaos_next_timer = 9.5
	_tiger_pet_cd = 0.0
	_refresh_upgrades_hud()
	if not _is_lan_client():
		_spawn_tiger_orb()
		_spawn_tiger_orb()
		_spawn_tiger_orb()

func _clear_tiger_orbs() -> void:
	for orb in _tiger_orbs:
		if is_instance_valid(orb["node"]):
			(orb["node"] as Node).queue_free()
	_tiger_orbs.clear()

func _clear_shockwaves() -> void:
	for sw in _shockwaves:
		if is_instance_valid(sw["node"]):
			(sw["node"] as Node).queue_free()
	_shockwaves.clear()

func _spawn_shockwave(pos_2d: Vector2, col: Color, max_radius: float = 0.55) -> void:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.78
	tor.outer_radius = 1.0
	tor.rings = 32
	tor.ring_segments = 8
	mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.92)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.position = _table.transform * Vector3(pos_2d.x, 0.018, pos_2d.y)
	mi.rotation = _table.rotation
	mi.scale = Vector3(0.05, 0.16, 0.05)
	add_child(mi)
	_shockwaves.append({
		"node": mi,
		"mat": mat,
		"life": 0.52,
		"max_life": 0.52,
		"max_r": max_radius,
	})

func _update_shockwaves(delta: float) -> void:
	for i in range(_shockwaves.size() - 1, -1, -1):
		var sw := _shockwaves[i]
		sw["life"] = float(sw["life"]) - delta
		var n: MeshInstance3D = sw["node"]
		var mat: StandardMaterial3D = sw["mat"]
		if float(sw["life"]) <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_shockwaves.remove_at(i)
			continue
		var frac: float = 1.0 - float(sw["life"]) / float(sw["max_life"])
		var r: float = lerpf(0.05, float(sw["max_r"]), ease(frac, -2.0))
		n.scale = Vector3(r, 0.14, r)
		mat.albedo_color.a = (1.0 - frac) * 0.90

func _update_table_tilt_visuals(delta: float) -> void:
	var speed: float = 5.5 if _table_tilt_target.length_squared() > 0.0001 or _table_lift_target > 0.001 else 8.5
	var w: float = clampf(delta * speed, 0.0, 1.0)
	var prev_tilt := _table_tilt_cur
	var prev_lift := _table_lift_cur
	_table_tilt_cur = _table_tilt_cur.lerp(_table_tilt_target, w)
	_table_lift_cur = lerpf(_table_lift_cur, _table_lift_target, w)
	if _table:
		_table.position = Vector3(0.0, _table_lift_cur, 0.0)
		_table.rotation = Vector3(_table_tilt_cur.x, 0.0, _table_tilt_cur.y)
	if prev_tilt.distance_to(_table_tilt_cur) > 0.0002 or absf(prev_lift - _table_lift_cur) > 0.0002:
		_sync_ball_visuals()

func _spawn_tiger_orb() -> void:
	if not _tiger_mode or _tiger_orbs.size() >= 5:
		return
	var pos := Vector2.ZERO
	var found: bool = false
	for _attempt in range(28):
		var cand := Vector2(
			randf_range(-PoolConstants.HALF_L + 0.22, PoolConstants.HALF_L - 0.22),
			randf_range(-PoolConstants.HALF_W + 0.16, PoolConstants.HALF_W - 0.16)
		)
		var ok: bool = true
		for b in _physics.balls:
			if not b.pocketed and b.pos.distance_to(cand) < 0.14:
				ok = false
				break
		for o in _tiger_orbs:
			if (o["pos"] as Vector2).distance_to(cand) < 0.28:
				ok = false
				break
		if ok:
			pos = cand
			found = true
			break
	if not found:
		pos = Vector2(randf_range(-0.55, 0.55), randf_range(-0.28, 0.28))
	var buff: int = randi_range(1, PoolConstants.TIGER_BUFF_COUNT)
	var oid: int = _next_orb_id
	_next_orb_id += 1
	var node := _create_orb_visual(pos, buff)
	_tiger_orbs.append({"id": oid, "pos": pos, "buff": buff, "node": node})

func _create_orb_visual(pos: Vector2, buff: int) -> Node3D:
	var info := PoolConstants.get_tiger_buff_info(buff)
	var col: Color = info["color"]
	var root_n := Node3D.new()
	root_n.position = _table.transform * Vector3(pos.x, 0.065, pos.y)
	add_child(root_n)

	var core := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.028
	sph.height = 0.056
	core.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.5
	mat.roughness = 0.15
	core.material_override = mat
	root_n.add_child(core)

	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.038
	tor.outer_radius = 0.048
	tor.rings = 24
	tor.ring_segments = 8
	ring.mesh = tor
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.90, 0.40, 0.88)
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.6
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.rotation_degrees = Vector3(32.0, 0.0, 0.0)
	root_n.add_child(ring)

	return root_n

func _update_tiger_mode(delta: float) -> void:
	var t_now: float = Time.get_ticks_msec() * 0.001
	var cue_p := _physics.balls[0].pos
	_tiger.set_look_target(_table.transform * Vector3(cue_p.x, PoolConstants.BALL_RADIUS, cue_p.y))

	# Float and spin glowing Chi Orbs anchored to the tilted table!
	for i in range(_tiger_orbs.size()):
		var orb := _tiger_orbs[i]
		var n: Node3D = orb["node"]
		if is_instance_valid(n):
			var p: Vector2 = orb["pos"]
			n.position = _table.transform * Vector3(p.x, 0.064 + sin(t_now * 3.8 + float(i) * 1.7) * 0.015, p.y)
			n.rotation.y += delta * 2.8

	# Glowing aura ring around cue ball whenever current player has permanent upgrades!
	var cur_mult: float = _get_player_power_mult(_rules.current_player)
	if not _physics.balls[0].pocketed and cur_mult > 1.46:
		var glow_col := Color(1.0, 0.48, 0.12) if cur_mult > 2.0 else Color(0.28, 0.96, 0.64)
		_cue_aura_mat.albedo_color = Color(glow_col.r, glow_col.g, glow_col.b, 0.60 + sin(t_now * 6.5) * 0.28)
		_cue_aura_mesh.position = _table.transform * Vector3(cue_p.x, 0.006, cue_p.y)
		_cue_aura_mesh.rotation = _table.rotation
		_cue_aura_mesh.visible = true
	else:
		_cue_aura_mesh.visible = false

	# Authoritative Chaos Events & Tiger AI on Host / Offline
	if not _is_lan_client():
		# Active chaos event countdowns
		if _chaos_event_timer > 0.0:
			_chaos_event_timer -= delta
			if _table_pop_timer > 0.0:
				_table_pop_timer -= delta
				if _table_pop_timer <= 0.0:
					_table_lift_target = 0.0
			if _table_vortex_timer > 0.0:
				_table_vortex_timer -= delta
				if _table_vortex_timer <= 0.0:
					_physics.vortex_strength = 0.0
					_table_lift_target = 0.0
					# Burst pop at end of center pile-up vortex!
					_spawn_shockwave(Vector2.ZERO, Color(1.0, 0.65, 0.18), 0.95)
					_sound.play_event("ko", 0.85)
					_cam_shake = maxf(_cam_shake, 0.42)
					for b in _physics.balls:
						if not b.pocketed and not b.dropping:
							var out_d := b.pos.normalized() if b.pos.length() > 0.02 else Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
							b.vel += out_d * randf_range(0.35, 0.85)
			if _chaos_event_timer <= 0.0:
				if _table_tilt_target.length_squared() > 0.0001:
					_sound.play_event("bonk", 0.85)
					_cam_shake = maxf(_cam_shake, 0.40)
				_table_tilt_target = Vector2.ZERO
				_table_lift_target = 0.0
				_physics.table_gravity = Vector2.ZERO
				_physics.vortex_strength = 0.0
				if _table_pinball_timer <= 0.0:
					_chaos_event_name = ""
					_refresh_upgrades_hud()

		if _table_pinball_timer > 0.0:
			_table_pinball_timer -= delta
			var chaos_lvl_max: int = maxi(_get_upgrade_level(0, PoolConstants.TigerBuff.CHAOS_MULTIPLIER), _get_upgrade_level(1, PoolConstants.TigerBuff.CHAOS_MULTIPLIER))
			_physics.cushion_bounce_mult = 1.28 + float(chaos_lvl_max) * 0.05
			if _table_pinball_timer <= 0.0:
				_physics.cushion_bounce_mult = 1.0 + float(chaos_lvl_max) * 0.04
				if _chaos_event_timer <= 0.0:
					_chaos_event_name = ""
					_refresh_upgrades_hud()
		else:
			var chaos_lvl_max: int = maxi(_get_upgrade_level(0, PoolConstants.TigerBuff.CHAOS_MULTIPLIER), _get_upgrade_level(1, PoolConstants.TigerBuff.CHAOS_MULTIPLIER))
			_physics.cushion_bounce_mult = 1.0 + float(chaos_lvl_max) * 0.04

		# Trigger WILD Chinese Tiger Chaos Events every ~10-15 seconds (after break shot)!
		var can_chaos: bool = (
			not _rules.is_break_shot
			and _phase != PoolConstants.GamePhase.PLACE_CUE_BALL
			and _phase != PoolConstants.GamePhase.DECISION
			and _phase != PoolConstants.GamePhase.GAME_OVER
			and _chaos_event_timer <= 0.0
		)
		if can_chaos:
			_chaos_next_timer -= delta
			if _chaos_next_timer <= 0.0:
				_trigger_tiger_chaos_event()

		if _is_lan_host():
			_net_tiger_sync_accum += delta
			if _net_tiger_sync_accum >= 0.08:
				_net_tiger_sync_accum = 0.0
				var chaos_payload := {
					"name": _chaos_event_name,
					"tx": _table_tilt_target.x,
					"tz": _table_tilt_target.y,
					"ly": _table_lift_target,
				}
				_net.send_tiger_sync(_tiger.serialize_state(), _serialize_tiger_orbs(), _player_upgrades, chaos_payload)

func _trigger_tiger_chaos_event() -> void:
	var chaos_lvl_max: int = maxi(_get_upgrade_level(0, PoolConstants.TigerBuff.CHAOS_MULTIPLIER), _get_upgrade_level(1, PoolConstants.TigerBuff.CHAOS_MULTIPLIER))
	_chaos_next_timer = maxf(7.5, randf_range(11.0, 15.5) - float(chaos_lvl_max) * 0.8)

	var event_roll: int = randi() % 6
	match event_roll:
		0:
			# 1. TABLE LIFT & TILT! All balls roll into a chaotic pile on one side/corner!
			var tilt_dir := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			if tilt_dir.length() < 0.25:
				tilt_dir = Vector2(1.0, 0.5)
			tilt_dir = tilt_dir.normalized()
			var max_ang: float = 0.175  # ~10 degrees visible 3D table tilt!
			_table_tilt_target = Vector2(tilt_dir.y * max_ang, -tilt_dir.x * max_ang)
			_table_lift_target = 0.18
			_physics.table_gravity = Vector2(tilt_dir.x * 3.1, tilt_dir.y * 3.1)
			_chaos_event_timer = 4.2
			_chaos_event_name = "НАКЛОН СТОЛА! ШАРЫ СКАТЫВАЮТСЯ В КУЧУ!"
			_tiger.trigger_roar_swipe(Vector2.ZERO)
			_sound.play_event("roar", 1.0)
			_cam_shake = 0.55
			_spawn_shockwave(Vector2.ZERO, Color(1.0, 0.45, 0.12), 1.15)
			_hud.show_toast("СТОЛ ПРИПОДНЯЛСЯ И НАКЛОНИЛСЯ!", "Все шары скатываются в одну кучу! Держитесь!", false, 3.6)
		1:
			# 2. DRAGON CENTER PILE-UP VORTEX! Swirls ALL balls into a giant center cluster!
			_table_lift_target = 0.20
			_table_vortex_timer = 3.2
			_chaos_event_timer = 3.4
			_physics.vortex_strength = 4.5
			_chaos_event_name = "ВОРОНКА ДРАКОНА! ВСЕ ШАРЫ В КУЧУ!"
			_tiger.trigger_roar_swipe(Vector2.ZERO)
			_sound.play_event("roar", 0.95)
			_sound.play_event("powerup", 0.85)
			_cam_shake = 0.48
			_spawn_shockwave(Vector2.ZERO, Color(1.0, 0.78, 0.16), 1.25)
			_hud.show_toast("ВОРОНКА ДРАКОНА!", "Стол взлетел — все шары скручиваются в кучу в центре!", false, 3.4)
		2:
			# 3. TABLE BOUNCE POP! Table jumps up & launches every ball into the air!
			_table_lift_target = 0.25
			_table_pop_timer = 0.36
			_chaos_event_timer = 2.0
			_chaos_event_name = "ПОДБРОС СТОЛА! ШАРЫ В ВОЗДУХЕ!"
			_tiger.trigger_roar_swipe(Vector2.ZERO)
			_sound.play_event("ko", 0.95)
			_cam_shake = 0.65
			_spawn_shockwave(Vector2.ZERO, Color(1.0, 0.30, 0.42), 1.3)
			for b in _physics.balls:
				if not b.pocketed and not b.dropping:
					b.vel_y = randf_range(1.65, 2.55)
					b.vel += Vector2(randf_range(-0.65, 0.65), randf_range(-0.65, 0.65))
			_hud.show_toast("БАТУТ-ПОДБРОС СТОЛА!", "Тигр подкинул стол — все 16 шаров подпрыгнули в воздух!", false, 3.0)
		3:
			# 4. HYPER-BOUNCE PINBALL CUSHIONS!
			_table_pinball_timer = 14.0
			_chaos_event_timer = 1.5
			_chaos_event_name = "ОГНЕННЫЙ ПИНБОЛ! СУПЕР-ОТБРОС ОТ БОРТОВ ×1.35!"
			_sound.play_event("powerup", 0.95)
			_cam_shake = 0.35
			_spawn_shockwave(Vector2.ZERO, Color(1.0, 0.25, 0.15), 1.2)
			_hud.show_toast("ОГНЕННЫЕ БОРТА-БАТУТЫ!", "14 секунд безумного пинбола: шары ускоряются от каждого борта!", false, 3.4)
		4:
			# 5. TIGER POUNCE SLAM + BONUS ORBS!
			_chaos_event_timer = 2.2
			_chaos_event_name = "УДАР ЛАПОЙ ТИГРА! ШАРЫ В РАЗЛЁТ!"
			_tiger.trigger_roar_swipe(Vector2.ZERO)
			_sound.play_event("roar", 1.0)
			_sound.play_event("bonk", 0.95)
			_cam_shake = 0.58
			var slam_pt := Vector2(clampf(_tiger.world_pos.x, -PoolConstants.HALF_L, PoolConstants.HALF_L), clampf(_tiger.world_pos.y, -PoolConstants.HALF_W, PoolConstants.HALF_W))
			_spawn_shockwave(slam_pt, Color(1.0, 0.52, 0.10), 0.95)
			for b in _physics.balls:
				if not b.pocketed and not b.dropping:
					var d_slam: float = b.pos.distance_to(slam_pt)
					if d_slam < 1.4:
						var push := (b.pos - slam_pt).normalized() if d_slam > 0.02 else Vector2.RIGHT
						b.vel += push * (1.85 * (1.0 - d_slam / 1.4))
						b.vel_y = maxf(b.vel_y, 0.65)
			_spawn_tiger_orb()
			_spawn_tiger_orb()
			_hud.show_toast("ИМПЕРАТОРСКИЙ ТИГР ВМАЗАЛ ЛАПОЙ!", "Шары разлетелись, на столе появились Сферы Ци!", false, 3.2)
		_:
			# 6. ORB RAIN! Rain 3-4 permanent upgrade orbs onto the table!
			_chaos_event_timer = 2.4
			_chaos_event_name = "ЗВЕЗДОПАД СФЕР ЦИ! СОБИРАЙТЕ УЛУЧШЕНИЯ!"
			_sound.play_event("powerup", 1.0)
			for _k in range(3):
				_spawn_tiger_orb()
			_spawn_shockwave(Vector2.ZERO, Color(0.28, 0.96, 0.68), 1.1)
			_hud.show_toast("МЕТЕОРИТНЫЙ ДОЖДЬ СФЕР ЦИ!", "На стол упали сферы постоянных улучшений! Пробейте по ним!", false, 3.2)

	_refresh_upgrades_hud()
	if _is_lan_host():
		_net_audio_batch.append({"t": "roar", "i": 0.95})

func _check_tiger_orb_pickups() -> void:
	for i in range(_tiger_orbs.size() - 1, -1, -1):
		var orb := _tiger_orbs[i]
		var opos: Vector2 = orb["pos"]
		var hit_any: bool = false
		for b in _physics.balls:
			if b.pocketed or b.dropping:
				continue
			if b.vel.length_squared() > 0.01 and b.pos.distance_to(opos) < 0.082:
				hit_any = true
				break
		if hit_any:
			var buff: int = int(orb["buff"])
			var shooter: int = _rules.current_player
			var new_lvl: int = _add_permanent_upgrade(shooter, buff)
			var info := PoolConstants.get_tiger_buff_info(buff)
			_sound.play_event("powerup", 0.95)
			if _is_lan_host():
				_net_audio_batch.append({"t": "powerup", "i": 0.95})
			_spawn_shockwave(opos, info["color"], 0.42)
			_spawn_chalk_puff(_table.transform * Vector3(opos.x, 0.06, opos.y))
			var sname := _get_p1_name() if shooter == 0 else _get_p2_name()
			_hud.show_toast("ПОСТОЯННОЕ УЛУЧШЕНИЕ УР.%d: %s (%s)!" % [new_lvl, str(info["name"]).to_upper(), sname], str(info["desc"]) + " [U — список]", false, 3.2)
			if is_instance_valid(orb["node"]):
				(orb["node"] as Node).queue_free()
			_tiger_orbs.remove_at(i)

func _try_pet_tiger() -> void:
	if not _tiger_mode or _tiger_pet_cd > 0.0:
		return
	var dist: float = _walk_pos.distance_to(_tiger.world_pos)
	if dist > 2.65:
		_hud.show_toast("ТИГР СЛИШКОМ ДАЛЕКО!", "Подойдите ближе к Императорскому Тигру и нажмите [V].", false, 1.8)
		return
	_tiger_pet_cd = 6.0
	if _is_lan_client():
		_net.send_pet_tiger_request()
		_sound.play_event("purr", 0.85)
		return
	_grant_tiger_pet_blessing(_get_local_player_idx())

func _grant_tiger_pet_blessing(player_idx: int) -> void:
	var buff: int = randi_range(1, PoolConstants.TIGER_BUFF_COUNT)
	var new_lvl: int = _add_permanent_upgrade(player_idx, buff)
	_tiger.trigger_purr(_walk_pos if player_idx == _get_local_player_idx() else _get_opponent_model().world_pos)
	_sound.play_event("purr", 0.95)
	_sound.play_event("powerup", 0.82)
	_spawn_chalk_puff(Vector3(_tiger.world_pos.x, 0.25, _tiger.world_pos.y))
	var info := PoolConstants.get_tiger_buff_info(buff)
	var pname := _get_p1_name() if player_idx == 0 else _get_p2_name()
	_hud.show_toast("ТИГР МУРЧИТ! +%s (УР.%d) ДЛЯ %s!" % [str(info["name"]).to_upper(), new_lvl, pname], str(info["desc"]) + " [U — все улучшения]", false, 3.4)
	if _is_lan_host():
		var chaos_payload := {
			"name": _chaos_event_name,
			"tx": _table_tilt_target.x,
			"tz": _table_tilt_target.y,
			"ly": _table_lift_target,
		}
		_net.send_tiger_sync(_tiger.serialize_state(), _serialize_tiger_orbs(), _player_upgrades, chaos_payload)

func _serialize_tiger_orbs() -> Array:
	var out: Array = []
	for o in _tiger_orbs:
		var p: Vector2 = o["pos"]
		out.append({"id": int(o["id"]), "x": p.x, "z": p.y, "b": int(o["buff"])})
	return out

func _apply_network_tiger_orbs(orbs_data: Array) -> void:
	var incoming_ids: Dictionary = {}
	for od in orbs_data:
		if od is Dictionary:
			incoming_ids[int(od.get("id", -1))] = od

	# Remove disappeared orbs
	for i in range(_tiger_orbs.size() - 1, -1, -1):
		var oid: int = int(_tiger_orbs[i]["id"])
		if not incoming_ids.has(oid):
			if is_instance_valid(_tiger_orbs[i]["node"]):
				(_tiger_orbs[i]["node"] as Node).queue_free()
			_tiger_orbs.remove_at(i)

	# Add newly spawned orbs
	var existing_ids: Dictionary = {}
	for o in _tiger_orbs:
		existing_ids[int(o["id"])] = true
	for oid in incoming_ids.keys():
		if not existing_ids.has(oid):
			var od: Dictionary = incoming_ids[oid]
			var pos := Vector2(float(od.get("x", 0.0)), float(od.get("z", 0.0)))
			var buff: int = int(od.get("b", 1))
			var node := _create_orb_visual(pos, buff)
			_tiger_orbs.append({"id": oid, "pos": pos, "buff": buff, "node": node})
