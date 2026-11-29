class_name GameSettings
extends RefCounted

## Persistent Game Settings Manager (Video, Resolution, VSync, FPS, MSAA, FOV, Audio, Mouse & Custom Keybinds)
## Automatically saves & loads from user://settings.cfg across restarts.

const SAVE_PATH: String = "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const FPS_LIMITS: Array[int] = [0, 60, 120, 144, 240]

const BIND_DEFS: Array[Dictionary] = [
	{"id": "phone", "label": "Смартфон (кейсы CS:GO + знакомства)", "default": KEY_M},
	{"id": "vape", "label": "Вейп (затяжка + облако пара)", "default": KEY_V},
	{"id": "chalk", "label": "Натереть кий мелком", "default": KEY_X},
	{"id": "interact", "label": "Встать к столу / Игровой автомат", "default": KEY_E},
	{"id": "pee", "label": "Струя в туалете (WC)", "default": KEY_P},
	{"id": "camera", "label": "Сменить камеру (Ходьба / Орбита)", "default": KEY_C},
	{"id": "upgrades", "label": "Окно улучшений (режим Тигра)", "default": KEY_U},
	{"id": "pet_tiger", "label": "Погладить Тигра", "default": KEY_B},
	{"id": "call_pocket", "label": "Заказать лузу взглядом", "default": KEY_Q},
	{"id": "brawl_hit", "label": "Удар кием (Драка)", "default": KEY_F},
	{"id": "brawl_ball", "label": "Взять / бросить шар (Драка)", "default": KEY_T},
	{"id": "brawl_chalk", "label": "Бросить мелок (Драка)", "default": KEY_G},
]

# Video Settings
var window_mode: int = 0           # 0 = Windowed, 1 = Fullscreen, 2 = Borderless
var resolution_idx: int = 0        # Index into RESOLUTIONS (default 1280x720)
var vsync_enabled: bool = true
var fps_limit_idx: int = 0         # Index into FPS_LIMITS (0 = Unlimited)
var msaa_idx: int = 1              # 0 = Off, 1 = 2x, 2 = 4x
var fov_deg: float = 56.0          # 50..90 deg

# Audio & Controls
var master_volume: float = 0.85    # 0.0..1.0
var mouse_sens: float = 1.0        # 0.3..2.5 multiplier
var invert_y: bool = false

# Custom Keybinds (action_id -> physical Key enum)
var binds: Dictionary = {}

func _init() -> void:
	reset_defaults(false)
	load_settings()

func reset_defaults(do_save: bool = true) -> void:
	window_mode = 0
	resolution_idx = 0
	vsync_enabled = true
	fps_limit_idx = 0
	msaa_idx = 1
	fov_deg = 56.0
	master_volume = 0.85
	mouse_sens = 1.0
	invert_y = false
	binds.clear()
	for bd in BIND_DEFS:
		binds[str(bd["id"])] = int(bd["default"])
	if do_save:
		save_settings()

func get_bind(action_id: String) -> int:
	if binds.has(action_id):
		return int(binds[action_id])
	for bd in BIND_DEFS:
		if str(bd["id"]) == action_id:
			return int(bd["default"])
	return KEY_NONE

func set_bind(action_id: String, keycode: int) -> void:
	binds[action_id] = keycode
	save_settings()

func get_bind_name(action_id: String) -> String:
	var k: int = get_bind(action_id)
	return key_to_short_name(k)

static func key_to_short_name(k: int) -> String:
	if k == KEY_NONE:
		return "—"
	match k:
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_SPACE: return "Space"
		KEY_TAB: return "Tab"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_BACKSPACE: return "Bksp"
		KEY_ENTER, KEY_KP_ENTER: return "Enter"
		_:
			var s: String = OS.get_keycode_string(k)
			return s if not s.is_empty() else str(k)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "window_mode", window_mode)
	cfg.set_value("video", "resolution_idx", resolution_idx)
	cfg.set_value("video", "vsync_enabled", vsync_enabled)
	cfg.set_value("video", "fps_limit_idx", fps_limit_idx)
	cfg.set_value("video", "msaa_idx", msaa_idx)
	cfg.set_value("video", "fov_deg", fov_deg)

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("controls", "mouse_sens", mouse_sens)
	cfg.set_value("controls", "invert_y", invert_y)

	for action_id in binds.keys():
		cfg.set_value("binds", str(action_id), int(binds[action_id]))

	cfg.save(SAVE_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	window_mode = clampi(int(cfg.get_value("video", "window_mode", window_mode)), 0, 2)
	resolution_idx = clampi(int(cfg.get_value("video", "resolution_idx", resolution_idx)), 0, RESOLUTIONS.size() - 1)
	vsync_enabled = bool(cfg.get_value("video", "vsync_enabled", vsync_enabled))
	fps_limit_idx = clampi(int(cfg.get_value("video", "fps_limit_idx", fps_limit_idx)), 0, FPS_LIMITS.size() - 1)
	msaa_idx = clampi(int(cfg.get_value("video", "msaa_idx", msaa_idx)), 0, 2)
	fov_deg = clampf(float(cfg.get_value("video", "fov_deg", fov_deg)), 48.0, 95.0)

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	mouse_sens = clampf(float(cfg.get_value("controls", "mouse_sens", mouse_sens)), 0.25, 2.5)
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))

	for bd in BIND_DEFS:
		var aid: String = str(bd["id"])
		var def_k: int = int(bd["default"])
		binds[aid] = int(cfg.get_value("binds", aid, def_k))

func apply_video_and_audio(viewport: Viewport) -> void:
	# Headless safety: never invoke window resize calls in headless tests
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var res: Vector2i = RESOLUTIONS[clampi(resolution_idx, 0, RESOLUTIONS.size() - 1)]

	if not is_headless:
		var win: Window = viewport.get_window() if viewport != null else null
		if win != null:
			# Apply virtual content resolution immediately (works in Godot Editor embedded viewport, Windowed, AND Fullscreen!)
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			win.content_scale_size = res

			match window_mode:
				0:
					win.borderless = false
					win.mode = Window.MODE_WINDOWED
					win.size = res
					var scr: int = DisplayServer.window_get_current_screen()
					var scr_pos: Vector2i = DisplayServer.screen_get_position(scr)
					var scr_sz: Vector2i = DisplayServer.screen_get_size(scr)
					var target_pos := scr_pos + (scr_sz - res) / 2
					target_pos.y = maxi(scr_pos.y + 24, target_pos.y)
					win.position = target_pos
				1:
					win.borderless = false
					win.mode = Window.MODE_FULLSCREEN
				2:
					win.mode = Window.MODE_WINDOWED
					win.borderless = true
					var scr2: int = DisplayServer.window_get_current_screen()
					win.position = DisplayServer.screen_get_position(scr2)
					win.size = DisplayServer.screen_get_size(scr2)

		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)

	var max_fps: int = FPS_LIMITS[clampi(fps_limit_idx, 0, FPS_LIMITS.size() - 1)]
	Engine.max_fps = max_fps

	if viewport != null:
		# Also adjust 3D render scaling cleanly based on selected resolution relative to native screen!
		if not is_headless and window_mode != 0:
			var scr_sz2: Vector2i = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
			if scr_sz2.y > 0:
				viewport.scaling_3d_scale = clampf(float(res.y) / float(scr_sz2.y), 0.5, 1.5)
		else:
			viewport.scaling_3d_scale = 1.0
		match msaa_idx:
			0: viewport.msaa_3d = Viewport.MSAA_DISABLED
			1: viewport.msaa_3d = Viewport.MSAA_2X
			_: viewport.msaa_3d = Viewport.MSAA_4X

	# Master audio bus volume
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		if master_volume <= 0.01:
			AudioServer.set_bus_mute(bus_idx, true)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume))
