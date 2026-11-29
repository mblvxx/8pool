class_name PoolHUD
extends CanvasLayer

## Modern AAA Sports-Broadcast HUD & Minimal Glassmorphism UI for American 8-Ball Pool
## Features:
## - Asymmetric AAA Main Menu showcasing the live 3D billiards hall on the right
## - Broadcast Scorebug floating cleanly at top-center (zero edge-to-edge bloat)
## - Compact bottom-left Spin + Chalk telemetry pod & bottom-right utility dock
## - Smoothly animated right-side Pro Vertical Power Gauge (%, m/s, tier, multiplier)
## - Slide-in broadcast toasts, minimalist circular reticle, LAN lobby, Pause & Upgrades [U] modals

signal start_game_requested(game_mode: int, difficulty: int, felt_theme: int)
signal new_rack_requested()
signal return_to_menu_requested()
signal quit_game_requested()
signal camera_cycle_requested()
signal felt_cycle_requested()
signal mute_toggled(muted: bool)
signal spin_changed(spin_xy: Vector2)
signal chalk_requested()
signal vape_requested()
signal arcade_spin_triggered()
signal fullscreen_toggle_requested()
signal settings_changed()
signal ui_sound_requested(event_type: String, intensity: float)
signal phone_state_changed(is_open: bool)
signal decision_chosen(choice: String)
signal power_bar_shoot(power_01: float)
signal lan_lobby_opened(felt_theme: int)
signal lan_lobby_closed()
signal lan_host_requested(player_name: String, port: int, felt_theme: int, lan_submode: int)
signal lan_cancel_host_requested()
signal lan_join_requested(ip: String, port: int, player_name: String)
signal lan_refresh_requested()

# Design Tokens (60-30-10 Minimal Glassmorphism)
const COL_GLASS_BG := Color(0.04, 0.06, 0.09, 0.80)
const COL_GLASS_DEEP := Color(0.03, 0.05, 0.08, 0.92)
const COL_GLASS_BORDER := Color(1.0, 1.0, 1.0, 0.13)
const COL_TEXT_PRI := Color(0.95, 0.97, 0.99)
const COL_TEXT_SEC := Color(0.64, 0.72, 0.80)
const COL_GOLD := Color(0.96, 0.78, 0.28)
const COL_EMERALD := Color(0.15, 0.76, 0.48)
const COL_CYAN := Color(0.28, 0.78, 1.0)
const COL_TIGER := Color(1.0, 0.50, 0.14)
const COL_CRIMSON := Color(0.95, 0.28, 0.26)

# Inner custom minimalist circular reticle
class CrosshairReticle extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(24, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, 8.5, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.42), 2.4, true)
		draw_arc(c, 8.5, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.55), 1.1, true)
		draw_circle(c, 3.0, Color(0.0, 0.0, 0.0, 0.65))
		draw_circle(c, 1.9, Color(1.0, 0.96, 0.84, 0.95))

# Typography hierarchy
var _font_bold: SystemFont
var _font_semi: SystemFont
var _font_reg: SystemFont

# HUD Root & Scorebug
var _hud_root: Control
var _p1_panel: PanelContainer
var _p2_panel: PanelContainer
var _p1_accent_bar: ColorRect
var _p2_accent_bar: ColorRect
var _p1_name_lbl: Label
var _p2_name_lbl: Label
var _p1_group_lbl: Label
var _p2_group_lbl: Label
var _p1_score_lbl: Label
var _p2_score_lbl: Label
var _p1_tray: BallTrayWidget
var _p2_tray: BallTrayWidget
var _hit_flash: ColorRect
var _hit_flash_alpha: float = 0.0

var _status_lbl: Label
var _sub_status_lbl: Label

# Slide-in Toast Notification
var _toast_panel: PanelContainer
var _toast_accent: ColorRect
var _toast_title: Label
var _toast_sub: Label
var _toast_timer: float = 0.0
var _toast_slide: float = 0.0

# Right-Side Vertical Pro Power Gauge
var _power_gauge_panel: PanelContainer
var _power_gauge_widget: PowerGaugeWidget
var _power_gauge_pct_lbl: Label
var _power_gauge_spd_lbl: Label
var _power_gauge_tier_lbl: Label
var _power_gauge_mult_lbl: Label
var _gauge_target_visible: bool = false
var _gauge_alpha: float = 0.0

# Bottom-Left Telemetry (Spin + Chalk)
var _spin_widget: SpinWidget
var _spin_info_lbl: Label
var _chalk_bar: ProgressBar
var _chalk_btn: Button

# Tiger Chaos / Upgrades Ticker Pill
var _buff_panel: PanelContainer
var _buff_accent: ColorRect
var _buff_lbl: Label

# Bottom-Right Dock & Prompt & Reticle
var _upgrades_btn: Button
var _vape_dock_btn: Button
var _phone_dock_btn: Button
var _cam_btn: Button
var _felt_btn: Button
var _mute_btn: Button
var _crosshair: CrosshairReticle
var _action_prompt_panel: PanelContainer
var _action_prompt_lbl: Label

# Modals
var _menu_overlay: Control
var _lan_overlay: ColorRect
var _pause_overlay: ColorRect
var _pause_menu_btn: Button
var _pause_fs_btn: Button
var _menu_fs_btn: Button
var _pause_sub_lbl: Label
var _rules_overlay: ColorRect
var _upgrades_overlay: ColorRect
var _upgrades_p1_title: Label
var _upgrades_p2_title: Label
var _upgrades_p1_list: VBoxContainer
var _upgrades_p2_list: VBoxContainer
var _upgrades_chaos_lbl: Label
var _decision_overlay: ColorRect
var _decision_title: Label
var _decision_desc: Label
var _decision_btn_a: Button
var _decision_btn_b: Button
var _decision_choice_a: String = "respot"
var _decision_choice_b: String = "rebreak"

var _gameover_overlay: ColorRect
var _gameover_title: Label
var _gameover_desc: Label
var _phone_overlay: CSPhoneOverlay

# Arcade Slot Machine Modal ("LUCKY 8 SLOTS")
var _arcade_overlay: ColorRect
var _arcade_bal_lbl: Label
var _arcade_reel_lbls: Array[Label] = []
var _arcade_result_lbl: Label
var _arcade_spin10_btn: Button
var _arcade_spin50_btn: Button
var _arcade_spinning: bool = false
var _arcade_spin_t: float = 0.0
var _arcade_bet: float = 10.0
var _arcade_target_syms: Array[int] = [0, 0, 0]
var _arcade_tick_accum: float = 0.0
const SLOT_SYMBOLS := ["🍒", "🍋", "🔔", "💎", "🎱", "🐯", "7️⃣"]

# Compact Restroom Aim / Relief HUD Pill (Only visible inside WC!)
var _toilet_panel: PanelContainer
var _toilet_bar: ProgressBar
var _toilet_lbl: Label

# AAA Tabbed Settings Modal (Video, Audio/Mouse, Keybinds)
var _settings: GameSettings
var _settings_overlay: ColorRect
var _set_tab_btns: Array[Button] = []
var _set_views: Array[Control] = []
var _set_wmode_btns: Array[Button] = []
var _set_res_btns: Array[Button] = []
var _set_vsync_btns: Array[Button] = []
var _set_fps_btns: Array[Button] = []
var _set_msaa_btns: Array[Button] = []
var _set_fov_slider: HSlider
var _set_fov_val_lbl: Label
var _set_vol_slider: HSlider
var _set_vol_val_lbl: Label
var _set_sens_slider: HSlider
var _set_sens_val_lbl: Label
var _set_inv_btns: Array[Button] = []
var _set_bind_btns: Dictionary = {} # action_id -> Button
var _rebinding_action: String = ""
var _set_bind_hint_lbl: Label

# LAN Lobby UI refs
var _lan_name_edit: LineEdit
var _lan_host_port_edit: LineEdit
var _lan_join_ip_edit: LineEdit
var _lan_join_port_edit: LineEdit
var _lan_controls_box: VBoxContainer
var _lan_waiting_box: VBoxContainer
var _lan_ip_display: LineEdit
var _lan_waiting_port_lbl: Label
var _lan_servers_vbox: VBoxContainer
var _lan_status_lbl: Label
var _lan_host_ips: Array[String] = []
var _lan_submode_btns: Array[Button] = []
var _selected_lan_submode: int = PoolConstants.LanSubMode.CLASSIC

# Menu selection state
var _selected_mode: int = PoolConstants.GameMode.CLASSIC_AI
var _selected_diff: int = PoolConstants.AIDifficulty.MEDIUM
var _selected_felt: int = PoolConstants.FeltTheme.CLASSIC_GREEN
var _muted: bool = false
var _is_lan_mode: bool = false

var _mode_cards: Dictionary = {} # mode_id -> { "btn": Button, "accent": Color }
var _start_btn: Button
var _diff_box: HBoxContainer
var _diff_btns: Array[Button] = []
var _felt_menu_btns: Array[Button] = []

func _ready() -> void:
	layer = 10
	_init_fonts()
	_build_hud()
	_build_phone_overlay()
	_build_arcade_modal()
	_build_start_menu()
	_build_lan_lobby_modal()
	_build_pause_modal()
	_build_settings_modal()
	_build_rules_modal()
	_build_upgrades_modal()
	_build_decision_modal()
	_build_gameover_modal()
	show_menu(true)

func _init_fonts() -> void:
	var fam := PackedStringArray(["Segoe UI", "Bahnschrift", "Calibri", "Arial"])
	_font_bold = SystemFont.new()
	_font_bold.font_names = fam
	_font_bold.font_weight = 700
	_font_bold.oversampling = 2.0

	_font_semi = SystemFont.new()
	_font_semi.font_names = fam
	_font_semi.font_weight = 600
	_font_semi.oversampling = 2.0

	_font_reg = SystemFont.new()
	_font_reg.font_names = fam
	_font_reg.font_weight = 400
	_font_reg.oversampling = 2.0

func _process(delta: float) -> void:
	# Red hit flash decay (Brawl mode)
	if _hit_flash_alpha > 0.0:
		_hit_flash_alpha = maxf(0.0, _hit_flash_alpha - delta * 2.4)
		_hit_flash.color = Color(0.88, 0.08, 0.08, _hit_flash_alpha * 0.40)
		_hit_flash.visible = _hit_flash_alpha > 0.01

	# Broadcast toast smooth slide-in & fade-out
	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast_slide = lerpf(_toast_slide, 1.0, clampf(delta * 14.0, 0.0, 1.0))
		var base_y: float = 122.0 if (_buff_panel and _buff_panel.visible) else 94.0
		var ty: float = base_y - (1.0 - _toast_slide) * 16.0
		_toast_panel.offset_top = ty
		_toast_panel.offset_bottom = ty
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.42:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.42, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = _toast_slide

	# Vertical Pro Power Gauge smooth fade-in / fade-out
	var target_a: float = 1.0 if _gauge_target_visible else 0.0
	if absf(_gauge_alpha - target_a) > 0.005:
		_gauge_alpha = lerpf(_gauge_alpha, target_a, clampf(delta * 14.0, 0.0, 1.0))
		_power_gauge_panel.visible = _gauge_alpha > 0.02
		_power_gauge_panel.modulate.a = _gauge_alpha
	elif not _gauge_target_visible:
		_power_gauge_panel.visible = false

	# Arcade Slot Machine spinning animation
	if _arcade_spinning:
		_arcade_spin_t += delta
		_arcade_tick_accum += delta
		var stop_times := [1.15, 1.65, 2.15]
		if _arcade_tick_accum >= 0.07:
			_arcade_tick_accum = 0.0
			ui_sound_requested.emit("case_tick", 0.65)
			for i in range(3):
				if _arcade_spin_t < stop_times[i]:
					_arcade_reel_lbls[i].text = SLOT_SYMBOLS[randi() % SLOT_SYMBOLS.size()]
				else:
					_arcade_reel_lbls[i].text = SLOT_SYMBOLS[_arcade_target_syms[i]]
		if _arcade_spin_t >= 2.22:
			_finish_arcade_spin()

# ==============================================================================
# MODERN STYLEBOX & TYPOGRAPHY HELPERS
# ==============================================================================

func _make_glass(bg: Color = COL_GLASS_BG, border: Color = COL_GLASS_BORDER, radius: int = 12, border_w: int = 1, pad_x: int = 12, pad_y: int = 8, shadow: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_size = shadow
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		sb.shadow_offset = Vector2(0, 4)
	return sb

func _style_label(lbl: Label, sz: int, col: Color = COL_TEXT_PRI, bold: bool = false, semi: bool = false, shadow: bool = true) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	if bold:
		lbl.add_theme_font_override("font", _font_bold)
	elif semi:
		lbl.add_theme_font_override("font", _font_semi)
	else:
		lbl.add_theme_font_override("font", _font_reg)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 1)

func _style_button(btn: Button, bg: Color = Color(0.08, 0.11, 0.15, 0.88), accent: Color = COL_GOLD, radius: int = 8, pad_x: int = 12, pad_y: int = 7) -> void:
	var normal := _make_glass(bg, Color(1.0, 1.0, 1.0, 0.14), radius, 1, pad_x, pad_y, 4)
	var hover := _make_glass(bg.lightened(0.11), accent, radius, 1, pad_x, pad_y, 6)
	var pressed := _make_glass(bg.darkened(0.12), accent, radius, 2, pad_x, pad_y, 2)
	var disabled := _make_glass(Color(0.06, 0.08, 0.10, 0.50), Color(1, 1, 1, 0.06), radius, 1, pad_x, pad_y, 0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_override("font", _font_semi)
	btn.add_theme_color_override("font_color", COL_TEXT_PRI)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.92))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.50, 0.56))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE

func _style_line_edit(le: LineEdit) -> void:
	var normal := _make_glass(Color(0.04, 0.06, 0.09, 0.94), Color(1.0, 1.0, 1.0, 0.18), 8, 1, 10, 6, 0)
	var focus := _make_glass(Color(0.05, 0.08, 0.12, 0.98), COL_CYAN, 8, 2, 10, 6, 4)
	le.add_theme_stylebox_override("normal", normal)
	le.add_theme_stylebox_override("focus", focus)
	le.add_theme_stylebox_override("read_only", normal)
	le.add_theme_font_override("font", _font_semi)
	le.add_theme_color_override("font_color", COL_TEXT_PRI)
	le.add_theme_color_override("font_placeholder_color", Color(0.48, 0.56, 0.64))

func _make_modal_backdrop(alpha: float = 0.72) -> ColorRect:
	var ov := ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.color = Color(0.02, 0.03, 0.05, alpha)
	return ov

# ==============================================================================
# IN-GAME HUD (BROADCAST SCOREBUG + CORNER TELEMETRY + VERTICAL POWER GAUGE)
# ==============================================================================

func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# Red damage flash overlay (Brawl mode)
	_hit_flash = ColorRect.new()
	_hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hit_flash.color = Color(0.88, 0.08, 0.08, 0.0)
	_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_flash.visible = false
	_hud_root.add_child(_hit_flash)

	# ------------------------------------------------------------------
	# 1. TOP-CENTER FLOATING BROADCAST SCOREBUG
	# ------------------------------------------------------------------
	var sb_wrap := CenterContainer.new()
	sb_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sb_wrap.offset_top = 14
	sb_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(sb_wrap)

	var scorebug := HBoxContainer.new()
	scorebug.add_theme_constant_override("separation", 6)
	scorebug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_wrap.add_child(scorebug)

	# --- Player 1 Wing ---
	_p1_panel = PanelContainer.new()
	_p1_panel.custom_minimum_size = Vector2(268, 62)
	_p1_panel.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_BG, COL_GLASS_BORDER, 10, 1, 0, 0, 12))
	scorebug.add_child(_p1_panel)

	var p1_outer := HBoxContainer.new()
	p1_outer.add_theme_constant_override("separation", 0)
	_p1_panel.add_child(p1_outer)

	_p1_accent_bar = ColorRect.new()
	_p1_accent_bar.custom_minimum_size = Vector2(4, 0)
	_p1_accent_bar.color = COL_GOLD
	p1_outer.add_child(_p1_accent_bar)

	var p1_pad := MarginContainer.new()
	p1_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_pad.add_theme_constant_override("margin_left", 10)
	p1_pad.add_theme_constant_override("margin_right", 10)
	p1_pad.add_theme_constant_override("margin_top", 6)
	p1_pad.add_theme_constant_override("margin_bottom", 6)
	p1_outer.add_child(p1_pad)

	var p1_row := HBoxContainer.new()
	p1_row.add_theme_constant_override("separation", 8)
	p1_pad.add_child(p1_row)

	var p1_info := VBoxContainer.new()
	p1_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_info.add_theme_constant_override("separation", 2)
	p1_row.add_child(p1_info)

	var p1_top := HBoxContainer.new()
	p1_top.add_theme_constant_override("separation", 6)
	p1_info.add_child(p1_top)

	_p1_name_lbl = Label.new()
	_p1_name_lbl.text = "ИГРОК 1"
	_style_label(_p1_name_lbl, 13, COL_TEXT_PRI, true)
	p1_top.add_child(_p1_name_lbl)

	_p1_group_lbl = Label.new()
	_p1_group_lbl.text = "ОТКРЫТЫЙ"
	_style_label(_p1_group_lbl, 10, COL_TEXT_SEC, false, true, false)
	p1_top.add_child(_p1_group_lbl)

	_p1_tray = BallTrayWidget.new()
	_p1_tray.align_right = false
	p1_info.add_child(_p1_tray)

	_p1_score_lbl = Label.new()
	_p1_score_lbl.text = "0"
	_p1_score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p1_score_lbl.custom_minimum_size = Vector2(28, 0)
	_p1_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_p1_score_lbl, 26, COL_GOLD, true)
	p1_row.add_child(_p1_score_lbl)

	# --- Center Broadcast Turn Pill ---
	var center_pill := PanelContainer.new()
	center_pill.custom_minimum_size = Vector2(236, 62)
	center_pill.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.88), Color(1, 1, 1, 0.16), 10, 1, 12, 6, 12))
	scorebug.add_child(center_pill)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 2)
	center_pill.add_child(cv)

	_status_lbl = Label.new()
	_status_lbl.text = "РАЗБОЙ ПИРАМИДЫ"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.clip_text = true
	_style_label(_status_lbl, 12, COL_GOLD, true)
	cv.add_child(_status_lbl)

	_sub_status_lbl = Label.new()
	_sub_status_lbl.text = "Поставьте биток за линией дома"
	_sub_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_status_lbl.clip_text = true
	_style_label(_sub_status_lbl, 11, COL_TEXT_SEC, false, false, false)
	cv.add_child(_sub_status_lbl)

	# --- Player 2 Wing ---
	_p2_panel = PanelContainer.new()
	_p2_panel.custom_minimum_size = Vector2(268, 62)
	_p2_panel.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_BG, COL_GLASS_BORDER, 10, 1, 0, 0, 12))
	scorebug.add_child(_p2_panel)

	var p2_outer := HBoxContainer.new()
	p2_outer.add_theme_constant_override("separation", 0)
	_p2_panel.add_child(p2_outer)

	var p2_pad := MarginContainer.new()
	p2_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_pad.add_theme_constant_override("margin_left", 10)
	p2_pad.add_theme_constant_override("margin_right", 10)
	p2_pad.add_theme_constant_override("margin_top", 6)
	p2_pad.add_theme_constant_override("margin_bottom", 6)
	p2_outer.add_child(p2_pad)

	var p2_row := HBoxContainer.new()
	p2_row.add_theme_constant_override("separation", 8)
	p2_pad.add_child(p2_row)

	_p2_score_lbl = Label.new()
	_p2_score_lbl.text = "0"
	_p2_score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_p2_score_lbl.custom_minimum_size = Vector2(28, 0)
	_p2_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_p2_score_lbl, 26, COL_GOLD, true)
	p2_row.add_child(_p2_score_lbl)

	var p2_info := VBoxContainer.new()
	p2_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_info.add_theme_constant_override("separation", 2)
	p2_row.add_child(p2_info)

	var p2_top := HBoxContainer.new()
	p2_top.alignment = BoxContainer.ALIGNMENT_END
	p2_top.add_theme_constant_override("separation", 6)
	p2_info.add_child(p2_top)

	_p2_group_lbl = Label.new()
	_p2_group_lbl.text = "ОТКРЫТЫЙ"
	_style_label(_p2_group_lbl, 10, COL_TEXT_SEC, false, true, false)
	p2_top.add_child(_p2_group_lbl)

	_p2_name_lbl = Label.new()
	_p2_name_lbl.text = "ИИ"
	_style_label(_p2_name_lbl, 13, COL_TEXT_PRI, true)
	p2_top.add_child(_p2_name_lbl)

	_p2_tray = BallTrayWidget.new()
	_p2_tray.align_right = true
	p2_info.add_child(_p2_tray)

	_p2_accent_bar = ColorRect.new()
	_p2_accent_bar.custom_minimum_size = Vector2(4, 0)
	_p2_accent_bar.color = Color(1, 1, 1, 0.08)
	p2_outer.add_child(_p2_accent_bar)

	# ------------------------------------------------------------------
	# 2. TIGER CHAOS / UPGRADES TICKER PILL (Only visible in Tiger Mode)
	# ------------------------------------------------------------------
	_buff_panel = PanelContainer.new()
	_buff_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_buff_panel.offset_top = 84
	_buff_panel.offset_left = -285
	_buff_panel.offset_right = 285
	_buff_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.08, 0.04, 0.03, 0.86), Color(1.0, 0.65, 0.20, 0.45), 8, 1, 0, 0, 8))
	_buff_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_panel.visible = false
	_hud_root.add_child(_buff_panel)

	var buff_h := HBoxContainer.new()
	buff_h.add_theme_constant_override("separation", 0)
	buff_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_panel.add_child(buff_h)

	_buff_accent = ColorRect.new()
	_buff_accent.custom_minimum_size = Vector2(4, 26)
	_buff_accent.color = COL_TIGER
	_buff_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_h.add_child(_buff_accent)

	var buff_m := MarginContainer.new()
	buff_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buff_m.add_theme_constant_override("margin_left", 10)
	buff_m.add_theme_constant_override("margin_right", 10)
	buff_m.add_theme_constant_override("margin_top", 4)
	buff_m.add_theme_constant_override("margin_bottom", 4)
	buff_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_h.add_child(buff_m)

	_buff_lbl = Label.new()
	_buff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_buff_lbl, 12, Color(1.0, 0.86, 0.40), false, true)
	_buff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_m.add_child(_buff_lbl)

	# ------------------------------------------------------------------
	# 3. SLIDE-IN BROADCAST TOAST NOTIFICATION
	# ------------------------------------------------------------------
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 94
	_toast_panel.offset_bottom = 94
	_toast_panel.offset_left = -260
	_toast_panel.offset_right = 260
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_END
	_toast_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.90), Color(1, 1, 1, 0.16), 10, 1, 0, 0, 14))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_toast_panel)

	var toast_h := HBoxContainer.new()
	toast_h.add_theme_constant_override("separation", 0)
	toast_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(toast_h)

	_toast_accent = ColorRect.new()
	_toast_accent.custom_minimum_size = Vector2(4, 0)
	_toast_accent.color = COL_GOLD
	_toast_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_h.add_child(_toast_accent)

	var toast_m := MarginContainer.new()
	toast_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toast_m.add_theme_constant_override("margin_left", 14)
	toast_m.add_theme_constant_override("margin_right", 14)
	toast_m.add_theme_constant_override("margin_top", 8)
	toast_m.add_theme_constant_override("margin_bottom", 8)
	toast_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_h.add_child(toast_m)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_m.add_child(tv)

	_toast_title = Label.new()
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_toast_title, 15, COL_GOLD, true)
	tv.add_child(_toast_title)

	_toast_sub = Label.new()
	_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_toast_sub, 12, Color(0.86, 0.91, 0.95), false, false, false)
	tv.add_child(_toast_sub)

	# ------------------------------------------------------------------
	# 4. MINIMALIST CIRCULAR RETICLE (Center screen in WALK_3D)
	# ------------------------------------------------------------------
	_crosshair = CrosshairReticle.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -12
	_crosshair.offset_right = 12
	_crosshair.offset_top = -12
	_crosshair.offset_bottom = 12
	_crosshair.visible = false
	_hud_root.add_child(_crosshair)

	# ------------------------------------------------------------------
	# 5. RIGHT-SIDE PRO VERTICAL POWER GAUGE (Smoothly fades in/out)
	# ------------------------------------------------------------------
	_power_gauge_panel = PanelContainer.new()
	_power_gauge_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_power_gauge_panel.offset_left = -108
	_power_gauge_panel.offset_right = -18
	_power_gauge_panel.offset_top = -190
	_power_gauge_panel.offset_bottom = 178
	_power_gauge_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.86), Color(1, 1, 1, 0.16), 14, 1, 10, 10, 14))
	_power_gauge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_gauge_panel.visible = false
	_hud_root.add_child(_power_gauge_panel)

	var pg_v := VBoxContainer.new()
	pg_v.alignment = BoxContainer.ALIGNMENT_CENTER
	pg_v.add_theme_constant_override("separation", 3)
	pg_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_gauge_panel.add_child(pg_v)

	var pg_hdr := Label.new()
	pg_hdr.text = "СИЛА"
	pg_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(pg_hdr, 10, COL_TEXT_SEC, false, true, false)
	pg_v.add_child(pg_hdr)

	_power_gauge_pct_lbl = Label.new()
	_power_gauge_pct_lbl.text = "0%"
	_power_gauge_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_power_gauge_pct_lbl, 22, COL_TEXT_PRI, true)
	pg_v.add_child(_power_gauge_pct_lbl)

	var pg_center := CenterContainer.new()
	pg_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg_v.add_child(pg_center)

	_power_gauge_widget = PowerGaugeWidget.new()
	pg_center.add_child(_power_gauge_widget)

	_power_gauge_spd_lbl = Label.new()
	_power_gauge_spd_lbl.text = "0.0 м/с"
	_power_gauge_spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_power_gauge_spd_lbl, 11, Color(0.76, 0.86, 0.94), false, true, false)
	pg_v.add_child(_power_gauge_spd_lbl)

	_power_gauge_tier_lbl = Label.new()
	_power_gauge_tier_lbl.text = "ГОТОВ"
	_power_gauge_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_power_gauge_tier_lbl, 10, COL_EMERALD, true, false, false)
	pg_v.add_child(_power_gauge_tier_lbl)

	_power_gauge_mult_lbl = Label.new()
	_power_gauge_mult_lbl.text = ""
	_power_gauge_mult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_power_gauge_mult_lbl, 11, COL_TIGER, true, false, false)
	_power_gauge_mult_lbl.visible = false
	pg_v.add_child(_power_gauge_mult_lbl)

	# ------------------------------------------------------------------
	# 6. BOTTOM-LEFT COMPACT TELEMETRY POD (Spin Ball + Chalk Meter)
	# ------------------------------------------------------------------
	var bl_panel := PanelContainer.new()
	bl_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_panel.offset_left = 18
	bl_panel.offset_bottom = -16
	bl_panel.offset_top = -108
	bl_panel.offset_right = 266
	bl_panel.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_BG, COL_GLASS_BORDER, 12, 1, 10, 8, 12))
	_hud_root.add_child(bl_panel)

	var bl_h := HBoxContainer.new()
	bl_h.add_theme_constant_override("separation", 10)
	bl_h.alignment = BoxContainer.ALIGNMENT_CENTER
	bl_panel.add_child(bl_h)

	_spin_widget = SpinWidget.new()
	_spin_widget.spin_changed.connect(_on_spin_widget_changed)
	bl_h.add_child(_spin_widget)

	var bl_v := VBoxContainer.new()
	bl_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bl_v.alignment = BoxContainer.ALIGNMENT_CENTER
	bl_v.add_theme_constant_override("separation", 4)
	bl_h.add_child(bl_v)

	var spin_hdr := Label.new()
	spin_hdr.text = "ВИНТ • ПКМ СБРОС"
	_style_label(spin_hdr, 9, COL_TEXT_SEC, false, true, false)
	bl_v.add_child(spin_hdr)

	_spin_info_lbl = Label.new()
	_spin_info_lbl.text = "Центр (клапштос)"
	_style_label(_spin_info_lbl, 12, COL_TEXT_PRI, false, true, false)
	bl_v.add_child(_spin_info_lbl)

	_chalk_bar = ProgressBar.new()
	_chalk_bar.min_value = 0.0
	_chalk_bar.max_value = 100.0
	_chalk_bar.value = 100.0
	_chalk_bar.show_percentage = false
	_chalk_bar.custom_minimum_size = Vector2(0, 6)
	_chalk_bar.add_theme_stylebox_override("background", _make_glass(Color(0.08, 0.11, 0.14), Color(1, 1, 1, 0.08), 3, 1, 0, 0, 0))
	_chalk_bar.add_theme_stylebox_override("fill", _make_glass(COL_CYAN, Color(0, 0, 0, 0), 3, 0, 0, 0, 0))
	bl_v.add_child(_chalk_bar)

	_chalk_btn = Button.new()
	_chalk_btn.text = "МЕЛ 100%  [X]"
	_chalk_btn.custom_minimum_size = Vector2(0, 26)
	_chalk_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_chalk_btn, Color(0.08, 0.18, 0.30, 0.90), COL_CYAN, 6, 8, 3)
	_chalk_btn.pressed.connect(func(): chalk_requested.emit())
	bl_v.add_child(_chalk_btn)

	# ------------------------------------------------------------------
	# 7. BOTTOM-CENTER CONTEXTUAL ACTION PROMPT PILL
	# ------------------------------------------------------------------
	var prompt_wrap := CenterContainer.new()
	prompt_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_wrap.offset_bottom = -68
	prompt_wrap.offset_top = -102
	prompt_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(prompt_wrap)

	_action_prompt_panel = PanelContainer.new()
	_action_prompt_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.78), Color(1, 1, 1, 0.14), 18, 1, 16, 6, 8))
	_action_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_prompt_panel.visible = false
	prompt_wrap.add_child(_action_prompt_panel)

	_action_prompt_lbl = Label.new()
	_action_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_action_prompt_lbl, 12, Color(0.92, 0.94, 0.96), false, true)
	_action_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_prompt_panel.add_child(_action_prompt_lbl)

	# ------------------------------------------------------------------
	# 8. BOTTOM-RIGHT COMPACT UTILITY DOCK
	# ------------------------------------------------------------------
	var br_panel := PanelContainer.new()
	br_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_panel.offset_right = -18
	br_panel.offset_bottom = -16
	br_panel.offset_top = -60
	br_panel.offset_left = -18
	br_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br_panel.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_BG, COL_GLASS_BORDER, 10, 1, 8, 6, 10))
	_hud_root.add_child(br_panel)

	var br_h := HBoxContainer.new()
	br_h.alignment = BoxContainer.ALIGNMENT_END
	br_h.add_theme_constant_override("separation", 6)
	br_panel.add_child(br_h)

	_upgrades_btn = Button.new()
	_upgrades_btn.text = "Улучшения [U]"
	_upgrades_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_upgrades_btn, Color(0.32, 0.15, 0.05, 0.94), COL_TIGER, 7, 10, 5)
	_upgrades_btn.pressed.connect(func(): toggle_upgrades())
	_upgrades_btn.visible = false
	br_h.add_child(_upgrades_btn)

	_vape_dock_btn = Button.new()
	_vape_dock_btn.text = "Вейп [V]"
	_vape_dock_btn.tooltip_text = "Сделать затяжку вейпом"
	_vape_dock_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_vape_dock_btn, Color(0.08, 0.18, 0.26, 0.90), COL_CYAN, 7, 9, 5)
	_vape_dock_btn.pressed.connect(func(): vape_requested.emit())
	br_h.add_child(_vape_dock_btn)

	_phone_dock_btn = Button.new()
	_phone_dock_btn.text = "Телефон [M]"
	_phone_dock_btn.tooltip_text = "Достать смартфон: кейсы CS:GO и сайт знакомств PoolMatch"
	_phone_dock_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_phone_dock_btn, Color(0.28, 0.18, 0.05, 0.92), COL_GOLD, 7, 9, 5)
	_phone_dock_btn.pressed.connect(func(): toggle_phone())
	br_h.add_child(_phone_dock_btn)

	_cam_btn = Button.new()
	_cam_btn.text = "Ходьба 3D [C]"
	_cam_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_cam_btn, Color(0.08, 0.11, 0.15, 0.85), COL_GOLD, 7, 10, 5)
	_cam_btn.pressed.connect(func(): camera_cycle_requested.emit())
	br_h.add_child(_cam_btn)

	_felt_btn = Button.new()
	_felt_btn.text = "Сукно"
	_felt_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_felt_btn, Color(0.08, 0.11, 0.15, 0.85), COL_EMERALD, 7, 10, 5)
	_felt_btn.pressed.connect(func(): felt_cycle_requested.emit())
	br_h.add_child(_felt_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "Звук"
	_mute_btn.add_theme_font_size_override("font_size", 11)
	_style_button(_mute_btn, Color(0.08, 0.11, 0.15, 0.85), COL_CYAN, 7, 10, 5)
	_mute_btn.pressed.connect(_on_mute_pressed)
	br_h.add_child(_mute_btn)

	var rules_btn := Button.new()
	rules_btn.text = "[H]"
	rules_btn.tooltip_text = "Правила и управление [H]"
	rules_btn.add_theme_font_size_override("font_size", 11)
	_style_button(rules_btn, Color(0.08, 0.11, 0.15, 0.85), COL_GOLD, 7, 9, 5)
	rules_btn.pressed.connect(func(): toggle_rules())
	br_h.add_child(rules_btn)

	var fs_dock_btn := Button.new()
	fs_dock_btn.text = "⛶"
	fs_dock_btn.tooltip_text = "На весь экран / В окне [F11]"
	fs_dock_btn.add_theme_font_size_override("font_size", 11)
	_style_button(fs_dock_btn, Color(0.08, 0.11, 0.15, 0.85), COL_CYAN, 7, 8, 5)
	fs_dock_btn.pressed.connect(func(): fullscreen_toggle_requested.emit())
	br_h.add_child(fs_dock_btn)

	var set_dock_btn := Button.new()
	set_dock_btn.text = "⚙"
	set_dock_btn.tooltip_text = "Настройки (Видео, VSync, Бинды)"
	set_dock_btn.add_theme_font_size_override("font_size", 12)
	_style_button(set_dock_btn, Color(0.08, 0.11, 0.15, 0.85), COL_GOLD, 7, 8, 5)
	set_dock_btn.pressed.connect(func(): show_settings(true))
	br_h.add_child(set_dock_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Пауза [Esc]"
	menu_btn.add_theme_font_size_override("font_size", 11)
	_style_button(menu_btn, Color(0.24, 0.09, 0.10, 0.90), COL_CRIMSON, 7, 10, 5)
	menu_btn.pressed.connect(func(): toggle_pause())
	br_h.add_child(menu_btn)

	# ------------------------------------------------------------------
	# 9. COMPACT RESTROOM RELIEF & ACCURACY HUD (Only visible in WC!)
	# ------------------------------------------------------------------
	_toilet_panel = PanelContainer.new()
	_toilet_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toilet_panel.offset_top = 86
	_toilet_panel.offset_left = -168
	_toilet_panel.offset_right = 168
	_toilet_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.04, 0.09, 0.14, 0.88), Color(0.28, 0.84, 1.0, 0.55), 10, 1, 12, 8, 10))
	_toilet_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toilet_panel.visible = false
	_hud_root.add_child(_toilet_panel)

	var tv_wc := VBoxContainer.new()
	tv_wc.add_theme_constant_override("separation", 4)
	tv_wc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toilet_panel.add_child(tv_wc)

	_toilet_lbl = Label.new()
	_toilet_lbl.text = "WC • Облегчение: 0%  •  Меткость: 100%"
	_toilet_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_toilet_lbl, 11, Color(0.95, 0.92, 0.45), true, false, false)
	tv_wc.add_child(_toilet_lbl)

	_toilet_bar = ProgressBar.new()
	_toilet_bar.min_value = 0.0
	_toilet_bar.max_value = 100.0
	_toilet_bar.value = 0.0
	_toilet_bar.show_percentage = false
	_toilet_bar.custom_minimum_size = Vector2(0, 8)
	_toilet_bar.add_theme_stylebox_override("background", _make_glass(Color(0.08, 0.12, 0.16), Color(1, 1, 1, 0.10), 4, 1, 0, 0, 0))
	_toilet_bar.add_theme_stylebox_override("fill", _make_glass(Color(1.0, 0.86, 0.22), Color(0, 0, 0, 0), 4, 0, 0, 0, 0))
	tv_wc.add_child(_toilet_bar)

# ==============================================================================
# MODERN ASYMMETRIC AAA MAIN MENU (Live 3D Hall Shines on the Right!)
# ==============================================================================

func _build_start_menu() -> void:
	_menu_overlay = Control.new()
	_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_overlay)

	# Cinematic left-to-right gradient scrim so the 3D billiards hall gleams on the right!
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.04, 0.06, 0.95))
	grad.set_color(1, Color(0.02, 0.04, 0.06, 0.12))
	grad.add_point(0.42, Color(0.02, 0.04, 0.06, 0.86))
	grad.add_point(0.68, Color(0.02, 0.04, 0.06, 0.34))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 512
	grad_tex.height = 4
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)

	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = grad_tex
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_menu_overlay.add_child(bg_tex)

	# Left-docked sleek glass command rail
	var left_margin := MarginContainer.new()
	left_margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_margin.offset_right = 472
	left_margin.add_theme_constant_override("margin_left", 36)
	left_margin.add_theme_constant_override("margin_right", 20)
	left_margin.add_theme_constant_override("margin_top", 28)
	left_margin.add_theme_constant_override("margin_bottom", 26)
	_menu_overlay.add_child(left_margin)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	left_margin.add_child(v)

	# Hero Branding Header
	var k_tag := Label.new()
	k_tag.text = "WPA TOURNAMENT EDITION  •  9-FOOT 3D"
	_style_label(k_tag, 10, COL_GOLD, false, true, false)
	v.add_child(k_tag)

	var title := Label.new()
	title.text = "AMERICAN 8-BALL"
	_style_label(title, 36, COL_TEXT_PRI, true)
	v.add_child(title)

	var gold_line := ColorRect.new()
	gold_line.custom_minimum_size = Vector2(0, 2)
	gold_line.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65)
	v.add_child(gold_line)

	var mode_hdr := Label.new()
	mode_hdr.text = "РЕЖИМ ИГРЫ"
	_style_label(mode_hdr, 10, COL_TEXT_SEC, false, true, false)
	v.add_child(mode_hdr)

	# 5 Clean AAA Mode Selector Cards
	var modes_def := [
		{"id": PoolConstants.GameMode.CLASSIC_AI, "title": "Классика vs ИИ", "desc": "Официальные правила WPA против умного ИИ", "accent": COL_EMERALD},
		{"id": PoolConstants.GameMode.CLASSIC_2P, "title": "2 Игрока на одном ПК", "desc": "Поочерёдная дуэль за одним экраном", "accent": COL_GOLD},
		{"id": PoolConstants.GameMode.BRAWL_AI, "title": "Драка киями (Барный хаос)", "desc": "Бейте кием [F], бросайте шары [T], парируйте [ПКМ]!", "accent": COL_CRIMSON},
		{"id": PoolConstants.GameMode.CHINESE_TIGER_AI, "title": "Китайский бильярд с тигром", "desc": "Тигр, постоянные улучшения [U], наклон стола и экшен!", "accent": COL_TIGER},
		{"id": PoolConstants.GameMode.LAN, "title": "Игра по локальной сети (LAN)", "desc": "Классика, Драка PvP или Тигр с другом по Wi-Fi / LAN", "accent": COL_CYAN},
	]
	_mode_cards.clear()
	for md in modes_def:
		var m_id: int = int(md["id"])
		var acc: Color = md["accent"]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 44)
		btn.text = "  %s\n  %s" % [str(md["title"]), str(md["desc"])]
		btn.add_theme_font_size_override("font_size", 12)
		var cap_id := m_id
		btn.pressed.connect(func(): _select_mode(cap_id))
		v.add_child(btn)
		_mode_cards[m_id] = {"btn": btn, "accent": acc}

	# AI Difficulty Compact Row
	var diff_hdr := Label.new()
	diff_hdr.text = "СЛОЖНОСТЬ ИИ"
	_style_label(diff_hdr, 10, COL_TEXT_SEC, false, true, false)
	v.add_child(diff_hdr)

	_diff_box = HBoxContainer.new()
	_diff_box.add_theme_constant_override("separation", 8)
	v.add_child(_diff_box)

	var diff_names := ["Новичок", "Любитель", "Профи"]
	_diff_btns.clear()
	for i in range(3):
		var b := Button.new()
		b.text = diff_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 12)
		var idx := i
		b.pressed.connect(func(): _select_diff(idx))
		_diff_box.add_child(b)
		_diff_btns.append(b)

	# Felt Theme Compact Row
	var felt_hdr := Label.new()
	felt_hdr.text = "СУКНО СТОЛА"
	_style_label(felt_hdr, 10, COL_TEXT_SEC, false, true, false)
	v.add_child(felt_hdr)

	var felt_h := HBoxContainer.new()
	felt_h.add_theme_constant_override("separation", 8)
	v.add_child(felt_h)

	var felt_names := ["Зелёное", "Синее", "Бордо"]
	_felt_menu_btns.clear()
	for i in range(3):
		var fb := Button.new()
		fb.text = felt_names[i]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 34)
		fb.add_theme_font_size_override("font_size", 12)
		var idx := i
		fb.pressed.connect(func(): _select_felt(idx))
		felt_h.add_child(fb)
		_felt_menu_btns.append(fb)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	v.add_child(spacer)

	# Primary CTA Button
	_start_btn = Button.new()
	_start_btn.text = "НАЧАТЬ ПАРТИЮ"
	_start_btn.custom_minimum_size = Vector2(0, 48)
	_start_btn.add_theme_font_size_override("font_size", 16)
	_start_btn.pressed.connect(func():
		if _selected_mode == PoolConstants.GameMode.LAN:
			show_lan_lobby(true)
			lan_lobby_opened.emit(_selected_felt)
		else:
			show_menu(false)
			start_game_requested.emit(_selected_mode, _selected_diff, _selected_felt)
	)
	v.add_child(_start_btn)

	# Secondary Footer Row (Rules & Quit)
	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 8)
	v.add_child(foot_h)

	var rules_menu_btn := Button.new()
	rules_menu_btn.text = "Правила [H]"
	rules_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_menu_btn.custom_minimum_size = Vector2(0, 36)
	rules_menu_btn.add_theme_font_size_override("font_size", 12)
	_style_button(rules_menu_btn, Color(0.07, 0.10, 0.14, 0.85), COL_GOLD)
	rules_menu_btn.pressed.connect(func(): toggle_rules())
	foot_h.add_child(rules_menu_btn)

	var set_menu_btn := Button.new()
	set_menu_btn.text = "⚙ Настройки"
	set_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_menu_btn.custom_minimum_size = Vector2(0, 36)
	set_menu_btn.add_theme_font_size_override("font_size", 12)
	_style_button(set_menu_btn, Color(0.08, 0.16, 0.24, 0.90), COL_CYAN)
	set_menu_btn.pressed.connect(func(): show_settings(true))
	foot_h.add_child(set_menu_btn)

	_menu_fs_btn = Button.new()
	_menu_fs_btn.text = "⛶"
	_menu_fs_btn.tooltip_text = "На весь экран / В окне [F11]"
	_menu_fs_btn.custom_minimum_size = Vector2(40, 36)
	_menu_fs_btn.add_theme_font_size_override("font_size", 13)
	_style_button(_menu_fs_btn, Color(0.08, 0.14, 0.20, 0.90), COL_CYAN, 8, 6, 4)
	_menu_fs_btn.pressed.connect(func(): fullscreen_toggle_requested.emit())
	foot_h.add_child(_menu_fs_btn)

	var quit_menu_btn := Button.new()
	quit_menu_btn.text = "Выйти"
	quit_menu_btn.custom_minimum_size = Vector2(82, 36)
	quit_menu_btn.add_theme_font_size_override("font_size", 12)
	_style_button(quit_menu_btn, Color(0.26, 0.09, 0.10, 0.90), COL_CRIMSON)
	quit_menu_btn.pressed.connect(func(): quit_game_requested.emit())
	foot_h.add_child(quit_menu_btn)

	# Subtle bottom-right live 3D watermark caption on Main Menu
	var wm := Label.new()
	wm.text = "WASD + Shift спринт • Пробел прыжок • X мел • V вейп • M смартфон (кейсы + знакомства)"
	wm.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wm.offset_right = -24
	wm.offset_bottom = -18
	wm.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_style_label(wm, 11, Color(0.80, 0.86, 0.92, 0.70), false, true)
	_menu_overlay.add_child(wm)

	_refresh_menu_highlights()

func _select_mode(mode: int) -> void:
	_selected_mode = mode
	_refresh_menu_highlights()

func _select_diff(diff: int) -> void:
	_selected_diff = diff
	_refresh_menu_highlights()

func _select_felt(felt: int) -> void:
	_selected_felt = felt
	_refresh_menu_highlights()

func _refresh_menu_highlights() -> void:
	for m_id in _mode_cards.keys():
		var info: Dictionary = _mode_cards[m_id]
		var btn: Button = info["btn"]
		var acc: Color = info["accent"]
		var is_sel: bool = (int(m_id) == _selected_mode)
		var bg := Color(acc.r * 0.24, acc.g * 0.24, acc.b * 0.24, 0.92) if is_sel else Color(0.06, 0.09, 0.13, 0.78)
		var sb_norm := _make_glass(bg, acc if is_sel else Color(1, 1, 1, 0.11), 9, 2 if is_sel else 1, 12, 6, 6 if is_sel else 2)
		var sb_hov := _make_glass(bg.lightened(0.08), acc, 9, 2 if is_sel else 1, 12, 6, 8)
		btn.add_theme_stylebox_override("normal", sb_norm)
		btn.add_theme_stylebox_override("hover", sb_hov)
		btn.add_theme_stylebox_override("pressed", sb_hov)
		btn.add_theme_stylebox_override("focus", sb_hov)
		btn.add_theme_font_override("font", _font_semi if is_sel else _font_reg)
		btn.add_theme_color_override("font_color", COL_TEXT_PRI if is_sel else Color(0.76, 0.82, 0.88))
		btn.focus_mode = Control.FOCUS_NONE

	if _start_btn:
		if _selected_mode == PoolConstants.GameMode.LAN:
			_start_btn.text = "ОТКРЫТЬ ЛОББИ LAN"
			_style_button(_start_btn, Color(0.09, 0.36, 0.56, 0.96), COL_CYAN, 10, 14, 10)
		elif _selected_mode == PoolConstants.GameMode.CHINESE_TIGER_AI:
			_start_btn.text = "ЗАПУСТИТЬ РЕЖИМ С ТИГРОМ"
			_style_button(_start_btn, Color(0.68, 0.24, 0.06, 0.96), COL_GOLD, 10, 14, 10)
		elif _selected_mode == PoolConstants.GameMode.BRAWL_AI:
			_start_btn.text = "НАЧАТЬ ДРАКУ КИЯМИ!"
			_style_button(_start_btn, Color(0.58, 0.14, 0.14, 0.96), COL_GOLD, 10, 14, 10)
		else:
			_start_btn.text = "НАЧАТЬ ПАРТИЮ"
			_style_button(_start_btn, Color(0.10, 0.44, 0.26, 0.96), COL_GOLD, 10, 14, 10)
		_start_btn.add_theme_font_override("font", _font_bold)

	var uses_ai: bool = (
		_selected_mode == PoolConstants.GameMode.CLASSIC_AI
		or _selected_mode == PoolConstants.GameMode.BRAWL_AI
		or _selected_mode == PoolConstants.GameMode.CHINESE_TIGER_AI
	)
	_diff_box.modulate.a = 1.0 if uses_ai else 0.35
	for i in range(_diff_btns.size()):
		_diff_btns[i].disabled = not uses_ai
		var sel := (i == _selected_diff)
		_style_button(_diff_btns[i], Color(0.12, 0.36, 0.25, 0.94) if sel else Color(0.07, 0.10, 0.14, 0.82), COL_EMERALD if sel else COL_GOLD, 7)

	var felt_accents := [Color(0.14, 0.54, 0.30), Color(0.14, 0.44, 0.68), Color(0.54, 0.14, 0.18)]
	for i in range(_felt_menu_btns.size()):
		var sel := (i == _selected_felt)
		var fa: Color = felt_accents[i]
		_style_button(_felt_menu_btns[i], Color(fa.r, fa.g, fa.b, 0.94) if sel else Color(0.07, 0.10, 0.14, 0.82), fa.lightened(0.3), 7)

func _select_lan_submode(submode: int) -> void:
	_selected_lan_submode = submode
	_refresh_lan_submode_buttons()

func _refresh_lan_submode_buttons() -> void:
	var cols := [Color(0.10, 0.40, 0.26, 0.95), Color(0.58, 0.15, 0.14, 0.95), Color(0.68, 0.26, 0.06, 0.95)]
	var def_col := Color(0.07, 0.10, 0.14, 0.86)
	for i in range(_lan_submode_btns.size()):
		_style_button(_lan_submode_btns[i], cols[i] if i == _selected_lan_submode else def_col, COL_GOLD, 7)

# ==============================================================================
# LAN LOBBY MODAL
# ==============================================================================

func _build_lan_lobby_modal() -> void:
	_lan_overlay = _make_modal_backdrop(0.78)
	_lan_overlay.visible = false
	add_child(_lan_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lan_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.55), 14, 1, 22, 18, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := Label.new()
	title.text = "ИГРА ПО ЛОКАЛЬНОЙ СЕТИ (LAN)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 22, COL_CYAN, true)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Wi-Fi • Локальная сеть • Прямой IP (127.0.0.1 для теста на одном ПК)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(sub, 12, COL_TEXT_SEC, false, false, false)
	v.add_child(sub)

	# Player name
	var name_h := HBoxContainer.new()
	name_h.add_theme_constant_override("separation", 10)
	v.add_child(name_h)

	var name_lbl := Label.new()
	name_lbl.text = "ВАШЕ ИМЯ"
	name_lbl.custom_minimum_size = Vector2(96, 0)
	_style_label(name_lbl, 11, COL_GOLD, false, true, false)
	name_h.add_child(name_lbl)

	var default_user: String = OS.get_environment("USERNAME").strip_edges()
	if default_user.is_empty():
		default_user = "Игрок"
	_lan_name_edit = LineEdit.new()
	_lan_name_edit.text = default_user.left(18)
	_lan_name_edit.max_length = 18
	_lan_name_edit.placeholder_text = "Имя игрока"
	_lan_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_name_edit.custom_minimum_size = Vector2(0, 36)
	_style_line_edit(_lan_name_edit)
	name_h.add_child(_lan_name_edit)

	# Host Waiting Box
	_lan_waiting_box = VBoxContainer.new()
	_lan_waiting_box.add_theme_constant_override("separation", 10)
	_lan_waiting_box.visible = false
	v.add_child(_lan_waiting_box)

	var wait_panel := PanelContainer.new()
	wait_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.05, 0.12, 0.12, 0.94), Color(COL_EMERALD.r, COL_EMERALD.g, COL_EMERALD.b, 0.65), 12, 1, 16, 14, 10))
	_lan_waiting_box.add_child(wait_panel)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 8)
	wait_panel.add_child(wv)

	var wt := Label.new()
	wt.text = "СЕРВЕР ОТКРЫТ — ОЖИДАНИЕ СОПЕРНИКА..."
	wt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(wt, 15, COL_EMERALD, true)
	wv.add_child(wt)

	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 8)
	wv.add_child(ip_row)

	var ip_lbl := Label.new()
	ip_lbl.text = "IP в сети:"
	_style_label(ip_lbl, 12, COL_TEXT_SEC, false, true, false)
	ip_row.add_child(ip_lbl)

	_lan_ip_display = LineEdit.new()
	_lan_ip_display.editable = false
	_lan_ip_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_ip_display.custom_minimum_size = Vector2(0, 34)
	_style_line_edit(_lan_ip_display)
	ip_row.add_child(_lan_ip_display)

	var copy_btn := Button.new()
	copy_btn.text = "Копировать IP"
	copy_btn.custom_minimum_size = Vector2(124, 34)
	_style_button(copy_btn, Color(0.09, 0.28, 0.42, 0.95), COL_CYAN)
	copy_btn.pressed.connect(func():
		var first_ip: String = _lan_host_ips[0] if not _lan_host_ips.is_empty() else "127.0.0.1"
		DisplayServer.clipboard_set(first_ip)
		set_lan_status("IP скопирован: " + first_ip, false)
	)
	ip_row.add_child(copy_btn)

	_lan_waiting_port_lbl = Label.new()
	_lan_waiting_port_lbl.text = "Порт: 45454"
	_lan_waiting_port_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_lan_waiting_port_lbl, 12, COL_TEXT_PRI, false, true, false)
	wv.add_child(_lan_waiting_port_lbl)

	var cancel_host_btn := Button.new()
	cancel_host_btn.text = "Отменить ожидание"
	cancel_host_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(cancel_host_btn, Color(0.30, 0.10, 0.11, 0.94), COL_CRIMSON)
	cancel_host_btn.pressed.connect(func(): lan_cancel_host_requested.emit())
	_lan_waiting_box.add_child(cancel_host_btn)

	# Main Lobby Controls
	_lan_controls_box = VBoxContainer.new()
	_lan_controls_box.add_theme_constant_override("separation", 12)
	v.add_child(_lan_controls_box)

	var host_panel := PanelContainer.new()
	host_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.06, 0.09, 0.13, 0.90), COL_GLASS_BORDER, 10, 1, 12, 10, 4))
	_lan_controls_box.add_child(host_panel)

	var host_v := VBoxContainer.new()
	host_v.add_theme_constant_override("separation", 8)
	host_panel.add_child(host_v)

	var lan_mode_lbl := Label.new()
	lan_mode_lbl.text = "СОЗДАТЬ СЕРВЕР • ВЫБЕРИТЕ РЕЖИМ"
	_style_label(lan_mode_lbl, 10, COL_GOLD, false, true, false)
	host_v.add_child(lan_mode_lbl)

	var lan_mode_h := HBoxContainer.new()
	lan_mode_h.add_theme_constant_override("separation", 8)
	host_v.add_child(lan_mode_h)

	var lan_mode_names := ["Классика 8-Ball", "Драка киями (PvP)", "Китайский с тигром"]
	_lan_submode_btns.clear()
	for i in range(3):
		var mb := Button.new()
		mb.text = lan_mode_names[i]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 34)
		mb.add_theme_font_size_override("font_size", 12)
		var sub_idx := i
		mb.pressed.connect(func(): _select_lan_submode(sub_idx))
		lan_mode_h.add_child(mb)
		_lan_submode_btns.append(mb)
	_refresh_lan_submode_buttons()

	var host_h := HBoxContainer.new()
	host_h.add_theme_constant_override("separation", 8)
	host_v.add_child(host_h)

	var hp_lbl := Label.new()
	hp_lbl.text = "Порт:"
	_style_label(hp_lbl, 12, COL_TEXT_SEC, false, true, false)
	host_h.add_child(hp_lbl)

	_lan_host_port_edit = LineEdit.new()
	_lan_host_port_edit.text = str(PoolConstants.LAN_DEFAULT_PORT)
	_lan_host_port_edit.custom_minimum_size = Vector2(82, 36)
	_style_line_edit(_lan_host_port_edit)
	host_h.add_child(_lan_host_port_edit)

	var host_btn := Button.new()
	host_btn.text = "Создать игру (Хост)"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size = Vector2(0, 38)
	host_btn.add_theme_font_size_override("font_size", 14)
	_style_button(host_btn, Color(0.10, 0.44, 0.25, 0.96), COL_GOLD)
	host_btn.pressed.connect(func():
		var p: int = int(_lan_host_port_edit.text.to_int())
		if p < 1024 or p > 65535:
			p = PoolConstants.LAN_DEFAULT_PORT
		lan_host_requested.emit(_lan_name_edit.text, p, _selected_felt, _selected_lan_submode)
	)
	host_h.add_child(host_btn)

	# Discovered LAN servers
	var disc_hdr := HBoxContainer.new()
	_lan_controls_box.add_child(disc_hdr)

	var disc_lbl := Label.new()
	disc_lbl.text = "НАЙДЕННЫЕ ИГРЫ В ЛОКАЛЬНОЙ СЕТИ"
	disc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(disc_lbl, 10, COL_GOLD, false, true, false)
	disc_hdr.add_child(disc_lbl)

	var refresh_btn := Button.new()
	refresh_btn.text = "Обновить"
	refresh_btn.custom_minimum_size = Vector2(92, 26)
	refresh_btn.add_theme_font_size_override("font_size", 11)
	_style_button(refresh_btn, Color(0.08, 0.11, 0.15, 0.88), COL_CYAN, 6, 8, 3)
	refresh_btn.pressed.connect(func(): lan_refresh_requested.emit())
	disc_hdr.add_child(refresh_btn)

	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.92), COL_GLASS_BORDER, 10, 1, 8, 8, 0))
	_lan_controls_box.add_child(list_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 114)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)

	_lan_servers_vbox = VBoxContainer.new()
	_lan_servers_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_servers_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_lan_servers_vbox)

	# Direct IP Join
	var direct_lbl := Label.new()
	direct_lbl.text = "ПРЯМОЕ ПОДКЛЮЧЕНИЕ ПО IP"
	_style_label(direct_lbl, 10, COL_GOLD, false, true, false)
	_lan_controls_box.add_child(direct_lbl)

	var join_h := HBoxContainer.new()
	join_h.add_theme_constant_override("separation", 8)
	_lan_controls_box.add_child(join_h)

	_lan_join_ip_edit = LineEdit.new()
	_lan_join_ip_edit.text = "127.0.0.1"
	_lan_join_ip_edit.placeholder_text = "IP хоста (напр. 192.168.1.10)"
	_lan_join_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_join_ip_edit.custom_minimum_size = Vector2(0, 36)
	_style_line_edit(_lan_join_ip_edit)
	join_h.add_child(_lan_join_ip_edit)

	_lan_join_port_edit = LineEdit.new()
	_lan_join_port_edit.text = str(PoolConstants.LAN_DEFAULT_PORT)
	_lan_join_port_edit.custom_minimum_size = Vector2(80, 36)
	_style_line_edit(_lan_join_port_edit)
	join_h.add_child(_lan_join_port_edit)

	var join_btn := Button.new()
	join_btn.text = "Подключиться"
	join_btn.custom_minimum_size = Vector2(142, 36)
	_style_button(join_btn, Color(0.09, 0.34, 0.54, 0.96), COL_CYAN)
	join_btn.pressed.connect(func():
		var p: int = int(_lan_join_port_edit.text.to_int())
		if p < 1024 or p > 65535:
			p = PoolConstants.LAN_DEFAULT_PORT
		set_lan_status("Подключение к %s:%d..." % [_lan_join_ip_edit.text.strip_edges(), p], false)
		lan_join_requested.emit(_lan_join_ip_edit.text, p, _lan_name_edit.text)
	)
	join_h.add_child(join_btn)

	_lan_status_lbl = Label.new()
	_lan_status_lbl.text = ""
	_lan_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lan_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_lan_status_lbl, 12, COL_EMERALD, false, true, false)
	v.add_child(_lan_status_lbl)

	var back_btn := Button.new()
	back_btn.text = "Назад в главное меню"
	back_btn.custom_minimum_size = Vector2(0, 36)
	_style_button(back_btn)
	back_btn.pressed.connect(func():
		show_lan_lobby(false)
		lan_lobby_closed.emit()
	)
	v.add_child(back_btn)

	update_lan_servers([])

# ==============================================================================
# PAUSE, RULES, UPGRADES, DECISION, AND GAMEOVER MODALS
# ==============================================================================

func _build_pause_modal() -> void:
	_pause_overlay = _make_modal_backdrop(0.74)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50), 14, 1, 24, 20, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 26, COL_GOLD, true)
	v.add_child(title)

	_pause_sub_lbl = Label.new()
	_pause_sub_lbl.text = "American 8-Ball Pool"
	_pause_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_pause_sub_lbl, 12, COL_TEXT_SEC, false, false, false)
	v.add_child(_pause_sub_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1, 1, 1, 0.12)
	v.add_child(sep)

	var resume_btn := Button.new()
	resume_btn.text = "Продолжить игру"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	resume_btn.add_theme_font_size_override("font_size", 15)
	_style_button(resume_btn, Color(0.10, 0.44, 0.25, 0.96), COL_GOLD)
	resume_btn.pressed.connect(func(): _pause_overlay.visible = false)
	v.add_child(resume_btn)

	var rules_btn := Button.new()
	rules_btn.text = "Правила и управление [H]"
	rules_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(rules_btn)
	rules_btn.pressed.connect(func(): toggle_rules())
	v.add_child(rules_btn)

	var set_pause_btn := Button.new()
	set_pause_btn.text = "⚙ Настройки (Видео, VSync, Бинды)"
	set_pause_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(set_pause_btn, Color(0.08, 0.18, 0.28, 0.94), COL_CYAN)
	set_pause_btn.pressed.connect(func(): show_settings(true))
	v.add_child(set_pause_btn)

	_pause_fs_btn = Button.new()
	_pause_fs_btn.text = "На весь экран [F11]"
	_pause_fs_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(_pause_fs_btn)
	_pause_fs_btn.pressed.connect(func(): fullscreen_toggle_requested.emit())
	v.add_child(_pause_fs_btn)

	_pause_menu_btn = Button.new()
	_pause_menu_btn.text = "В главное меню"
	_pause_menu_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(_pause_menu_btn)
	_pause_menu_btn.pressed.connect(func():
		_pause_overlay.visible = false
		return_to_menu_requested.emit()
	)
	v.add_child(_pause_menu_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Выйти из игры"
	quit_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(quit_btn, Color(0.30, 0.10, 0.11, 0.95), COL_CRIMSON)
	quit_btn.pressed.connect(func(): quit_game_requested.emit())
	v.add_child(quit_btn)

func _build_rules_modal() -> void:
	_rules_overlay = _make_modal_backdrop(0.80)
	_rules_overlay.visible = false
	add_child(_rules_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(700, 520)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50), 14, 1, 22, 18, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПРАВИЛА И УПРАВЛЕНИЕ (WPA 8-BALL)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 20, COL_GOLD, true)
	v.add_child(title)

	var rt := RichTextLabel.new()
	rt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rt.bbcode_enabled = true
	rt.add_theme_font_override("normal_font", _font_reg)
	rt.add_theme_font_override("bold_font", _font_bold)
	rt.add_theme_font_size_override("normal_font_size", 13)
	rt.add_theme_font_size_override("bold_font_size", 13)
	rt.text = """[b][color=#f4d35e]1. Цель и правила WPA 8-Ball[/color][/b]
Забейте все 7 шаров своей группы ([b]Сплошные 1–7[/b] или [b]Полосатые 9–15[/b]), а затем чисто забейте чёрную [b]8-ку[/b] в [b]заказанную лузу[/b] (клавиши [b]1–6[/b] или [b]Q[/b]). После разбоя стол всегда открыт.

[b][color=#f4d35e]2. Управление (3D от первого лица)[/color][/b]
• [b]W / A / S / D[/b] + [b]Мышь[/b] — ходьба вокруг стола. [b]Shift[/b] — [b]Спринт[/b]! [b]Пробел[/b] — [b]Прыжок[/b]!
• [b]X[/b] (или кнопка «МЕЛ») — [b]натереть кий мелком[/b]! На сухом кие при сильном винте возможен кикс.
• [b]V[/b] — [b]затянуться вейпом[/b] (видят даже друзья по LAN, 4 вкуса и объёмный дым)!
• [b]M[/b] — [b]достать смартфон[/b]: кейсы CS:GO (ножи ★, инвентарь) + [b]интернет PoolMatch[/b] (сайт знакомств, свайпы, мэтчи и чат)!
• [b]Игровой автомат «Lucky 8»[/b] (у задней стены) — подойдите и нажмите [b]E[/b], чтобы крутить слоты!
• [b]Туалетная комната (WC)[/b] — заходите в открытую дверь справа, зажмите [b]ЛКМ[/b] или [b]P[/b] и управляйте струёй мышкой прямо в мишень!
• [b]E[/b] или [b]ЛКМ[/b] — встать в стойку удара. В стойке: [b]Shift[/b] — микро-прицел, [b]Зажать ЛКМ назад / Пробел[/b] — удар, [b]ПКМ[/b] — встать.
• [b]I / J / K / L[/b] (или шар винта слева внизу) — накат / оттяжка / боковой винт. [b]C[/b] — камера. [b]Tab[/b] — курсор. [b]Esc[/b] — пауза и выход.

[b][color=#ff7b54]3. Режим «Драка киями» (ИИ и LAN PvP)[/color][/b]
• [b]F[/b] — удар кием, [b]T[/b] — взять/бросить шар, [b]G[/b] — бросить мелок, [b]ПКМ[/b] — блок и отражение летящих шаров!

[b][color=#ffb833]4. Режим «Китайский бильярд с тигром и улучшениями»[/color][/b]
• Собирайте [b]Сферы Ци[/b] на столе и гладьте [b]Тигра [V][/b] — все 8 видов улучшений [b]постоянные и стакаются[/b] всю игру!
• Нажмите [b]U[/b], чтобы открыть окно всех ваших улучшений и множителей.
• Периодически происходят хаос-события: наклон и подъём стола, воронка в кучу, подброс стола, огненный пинбол, удар лапой тигра и звездопад сфер!

[b][color=#5ecbff]5. Локальная сеть (LAN)[/color][/b]
• Хост выбирает режим ([b]Классика[/b], [b]Драка PvP[/b] или [b]Тигр[/b]) и открывает сервер. Друг в той же сети видит стол автоматически или подключается по IP (порт [b]45454[/b])."""
	v.add_child(rt)

	var close_btn := Button.new()
	close_btn.text = "Закрыть [H / Esc]"
	close_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(close_btn, Color(0.10, 0.42, 0.25, 0.96), COL_GOLD)
	close_btn.pressed.connect(func(): _rules_overlay.visible = false)
	v.add_child(close_btn)

func _build_upgrades_modal() -> void:
	_upgrades_overlay = _make_modal_backdrop(0.80)
	_upgrades_overlay.visible = false
	add_child(_upgrades_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrades_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 480)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_TIGER.r, COL_TIGER.g, COL_TIGER.b, 0.65), 14, 1, 22, 18, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПОСТОЯННЫЕ УЛУЧШЕНИЯ ИГРОКОВ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 20, COL_GOLD, true)
	v.add_child(title)

	_upgrades_chaos_lbl = Label.new()
	_upgrades_chaos_lbl.text = "Улучшения сохраняются и складываются всю игру! Собирайте Сферы Ци и гладьте Тигра [V]."
	_upgrades_chaos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrades_chaos_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_upgrades_chaos_lbl, 12, COL_TEXT_SEC, false, false, false)
	v.add_child(_upgrades_chaos_lbl)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)

	# Player 1 column
	var p1_card := PanelContainer.new()
	p1_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_card.add_theme_stylebox_override("panel", _make_glass(Color(0.04, 0.06, 0.09, 0.92), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35), 10, 1, 10, 10, 0))
	cols.add_child(p1_card)

	var p1_v := VBoxContainer.new()
	p1_v.add_theme_constant_override("separation", 6)
	p1_card.add_child(p1_v)

	_upgrades_p1_title = Label.new()
	_upgrades_p1_title.text = "ИГРОК 1"
	_upgrades_p1_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_upgrades_p1_title, 15, COL_GOLD, true)
	p1_v.add_child(_upgrades_p1_title)

	var p1_scroll := ScrollContainer.new()
	p1_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p1_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p1_v.add_child(p1_scroll)

	_upgrades_p1_list = VBoxContainer.new()
	_upgrades_p1_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrades_p1_list.add_theme_constant_override("separation", 6)
	p1_scroll.add_child(_upgrades_p1_list)

	# Player 2 column
	var p2_card := PanelContainer.new()
	p2_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_card.add_theme_stylebox_override("panel", _make_glass(Color(0.04, 0.06, 0.09, 0.92), Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.35), 10, 1, 10, 10, 0))
	cols.add_child(p2_card)

	var p2_v := VBoxContainer.new()
	p2_v.add_theme_constant_override("separation", 6)
	p2_card.add_child(p2_v)

	_upgrades_p2_title = Label.new()
	_upgrades_p2_title.text = "ИГРОК 2"
	_upgrades_p2_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_upgrades_p2_title, 15, COL_CYAN, true)
	p2_v.add_child(_upgrades_p2_title)

	var p2_scroll := ScrollContainer.new()
	p2_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p2_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p2_v.add_child(p2_scroll)

	_upgrades_p2_list = VBoxContainer.new()
	_upgrades_p2_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrades_p2_list.add_theme_constant_override("separation", 6)
	p2_scroll.add_child(_upgrades_p2_list)

	var close_upg := Button.new()
	close_upg.text = "Закрыть [U / Esc]"
	close_upg.custom_minimum_size = Vector2(0, 38)
	_style_button(close_upg, Color(0.10, 0.42, 0.25, 0.96), COL_GOLD)
	close_upg.pressed.connect(func(): _upgrades_overlay.visible = false)
	v.add_child(close_upg)

func _build_decision_modal() -> void:
	_decision_overlay = _make_modal_backdrop(0.72)
	_decision_overlay.visible = false
	add_child(_decision_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_decision_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 0)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65), 14, 1, 22, 18, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_decision_title = Label.new()
	_decision_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_decision_title, 20, COL_GOLD, true)
	v.add_child(_decision_title)

	_decision_desc = Label.new()
	_decision_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_decision_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_decision_desc, 13, COL_TEXT_PRI, false, false, false)
	v.add_child(_decision_desc)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)

	_decision_btn_a = Button.new()
	_decision_btn_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_decision_btn_a.custom_minimum_size = Vector2(0, 42)
	_style_button(_decision_btn_a, Color(0.10, 0.42, 0.25, 0.96), COL_GOLD)
	_decision_btn_a.pressed.connect(func():
		_decision_overlay.visible = false
		decision_chosen.emit(_decision_choice_a)
	)
	h.add_child(_decision_btn_a)

	_decision_btn_b = Button.new()
	_decision_btn_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_decision_btn_b.custom_minimum_size = Vector2(0, 42)
	_style_button(_decision_btn_b, Color(0.12, 0.22, 0.34, 0.96), COL_CYAN)
	_decision_btn_b.pressed.connect(func():
		_decision_overlay.visible = false
		decision_chosen.emit(_decision_choice_b)
	)
	h.add_child(_decision_btn_b)

func _build_gameover_modal() -> void:
	_gameover_overlay = _make_modal_backdrop(0.76)
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72), 14, 1, 24, 20, 24))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_gameover_title = Label.new()
	_gameover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_gameover_title, 24, COL_GOLD, true)
	v.add_child(_gameover_title)

	_gameover_desc = Label.new()
	_gameover_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_gameover_desc, 14, COL_TEXT_PRI, false, false, false)
	v.add_child(_gameover_desc)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)

	var again_btn := Button.new()
	again_btn.text = "Новая партия"
	again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(again_btn, Color(0.10, 0.44, 0.25, 0.96), COL_GOLD)
	again_btn.pressed.connect(func():
		_gameover_overlay.visible = false
		new_rack_requested.emit()
	)
	h.add_child(again_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Главное меню"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(menu_btn)
	menu_btn.pressed.connect(func():
		_gameover_overlay.visible = false
		return_to_menu_requested.emit()
	)
	h.add_child(menu_btn)

	var quit_go_btn := Button.new()
	quit_go_btn.text = "Выйти из игры"
	quit_go_btn.custom_minimum_size = Vector2(0, 36)
	_style_button(quit_go_btn, Color(0.30, 0.10, 0.11, 0.94), COL_CRIMSON)
	quit_go_btn.pressed.connect(func(): quit_game_requested.emit())
	v.add_child(quit_go_btn)

# ==============================================================================
# PUBLIC API (100% compatible with Main.gd)
# ==============================================================================

func show_menu(visible_flag: bool) -> void:
	_menu_overlay.visible = visible_flag
	if visible_flag:
		_pause_overlay.visible = false
		_upgrades_overlay.visible = false
		_decision_overlay.visible = false
		_gameover_overlay.visible = false
		_lan_overlay.visible = false
		_gauge_target_visible = false
		_gauge_alpha = 0.0
		_power_gauge_panel.visible = false
	_hud_root.visible = not visible_flag

func show_lan_lobby(visible_flag: bool) -> void:
	_lan_overlay.visible = visible_flag
	if visible_flag:
		_menu_overlay.visible = false
		_hud_root.visible = false
		set_lan_hosting_state(false)
		set_lan_status("", false)
	else:
		_menu_overlay.visible = true

func hide_all_overlays_for_match() -> void:
	_menu_overlay.visible = false
	_lan_overlay.visible = false
	_pause_overlay.visible = false
	_rules_overlay.visible = false
	_upgrades_overlay.visible = false
	_decision_overlay.visible = false
	_gameover_overlay.visible = false
	_hud_root.visible = true

func set_lan_hosting_state(hosting: bool, port: int = PoolConstants.LAN_DEFAULT_PORT, local_ips: Array[String] = []) -> void:
	_lan_waiting_box.visible = hosting
	_lan_controls_box.visible = not hosting
	_lan_name_edit.editable = not hosting
	if hosting:
		_lan_host_ips = local_ips
		_lan_ip_display.text = ", ".join(local_ips) if not local_ips.is_empty() else "127.0.0.1"
		var m_txt := PoolConstants.get_lan_submode_name_ru(_selected_lan_submode)
		_lan_waiting_port_lbl.text = "Порт: %d  •  Режим: %s" % [port, m_txt]

func set_lan_status(text: String, is_error: bool = false) -> void:
	if _lan_status_lbl:
		_lan_status_lbl.text = text
		_lan_status_lbl.add_theme_color_override("font_color", COL_CRIMSON.lightened(0.2) if is_error else COL_EMERALD.lightened(0.2))

func update_lan_servers(servers: Array[Dictionary]) -> void:
	if not _lan_servers_vbox:
		return
	for ch in _lan_servers_vbox.get_children():
		ch.queue_free()

	if servers.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Поиск игр в локальной сети... (или введите IP вручную ниже)"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		empty_lbl.custom_minimum_size = Vector2(0, 72)
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_label(empty_lbl, 12, COL_TEXT_SEC, false, false, false)
		_lan_servers_vbox.add_child(empty_lbl)
		return

	for srv in servers:
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.07, 0.11, 0.15, 0.94), Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.35), 8, 1, 10, 7, 0))
		_lan_servers_vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)

		var h_name: String = str(srv.get("host_name", "Хост"))
		var ip_str: String = str(srv.get("ip", "127.0.0.1"))
		var port_num: int = int(srv.get("port", PoolConstants.LAN_DEFAULT_PORT))
		var felt_num: int = int(srv.get("felt_theme", 0))
		var mode_num: int = int(srv.get("lan_submode", 0))
		var felt_cols := PoolConstants.get_felt_colors(felt_num)
		var mode_str := PoolConstants.get_lan_submode_name_ru(mode_num)

		var title_l := Label.new()
		title_l.text = "%s  (%s:%d)" % [h_name, ip_str, port_num]
		_style_label(title_l, 13, COL_TEXT_PRI, true, false, false)
		info_v.add_child(title_l)

		var sub_l := Label.new()
		sub_l.text = "%s • Сукно: %s" % [mode_str, str(felt_cols["name"])]
		_style_label(sub_l, 11, COL_TEXT_SEC, false, false, false)
		info_v.add_child(sub_l)

		var join_row_btn := Button.new()
		join_row_btn.text = "Войти"
		join_row_btn.custom_minimum_size = Vector2(88, 34)
		_style_button(join_row_btn, Color(0.10, 0.44, 0.25, 0.96), COL_GOLD)
		var cap_ip := ip_str
		var cap_port := port_num
		join_row_btn.pressed.connect(func():
			set_lan_status("Подключение к %s:%d..." % [cap_ip, cap_port], false)
			lan_join_requested.emit(cap_ip, cap_port, _lan_name_edit.text)
		)
		row.add_child(join_row_btn)

func set_lan_mode(enabled: bool) -> void:
	_is_lan_mode = enabled

func show_pause(visible_flag: bool) -> void:
	_pause_overlay.visible = visible_flag
	if visible_flag:
		_pause_sub_lbl.text = "Игра по локальной сети (LAN)" if _is_lan_mode else "American 8-Ball Pool"
		_pause_menu_btn.text = "Отключиться и в меню" if _is_lan_mode else "В главное меню"

func toggle_pause() -> void:
	show_pause(not _pause_overlay.visible)

func is_pause_open() -> bool:
	return _pause_overlay != null and _pause_overlay.visible

func is_rules_open() -> bool:
	return _rules_overlay != null and _rules_overlay.visible

func toggle_rules() -> void:
	_rules_overlay.visible = not _rules_overlay.visible

func toggle_upgrades() -> void:
	if _upgrades_overlay:
		_upgrades_overlay.visible = not _upgrades_overlay.visible

func is_upgrades_open() -> bool:
	return _upgrades_overlay != null and _upgrades_overlay.visible

func is_lan_lobby_open() -> bool:
	return _lan_overlay != null and _lan_overlay.visible

func close_decision_modal() -> void:
	if _decision_overlay:
		_decision_overlay.visible = false

func close_gameover_modal() -> void:
	if _gameover_overlay:
		_gameover_overlay.visible = false

func _build_phone_overlay() -> void:
	_phone_overlay = CSPhoneOverlay.new()
	_phone_overlay.sound_requested.connect(func(ev: String, intensity: float): ui_sound_requested.emit(ev, intensity))
	_phone_overlay.phone_toggled.connect(func(open: bool): phone_state_changed.emit(open))
	_phone_overlay.rare_drop_unboxed.connect(func(item_name: String, rarity_label: String, price: float, is_gold: bool):
		var hdr: String = "★ ВЫПАЛ ЗОЛОТОЙ ДРОП В CS:GO!" if is_gold else "ТАЙНЫЙ СКИН В CS:GO!"
		show_toast(hdr, "%s (%s) — $%.2f!" % [item_name, rarity_label, price], false, 4.2)
	)
	_phone_overlay.dating_match_found.connect(func(person_name: String, tagline: String):
		show_toast("💘 ЭТО МЭТЧ НА POOLMATCH!", "%s (%s) • +$25 бонус! Открой «Мэтчи» в телефоне." % [person_name, tagline], false, 3.6)
	)
	add_child(_phone_overlay)

func _build_arcade_modal() -> void:
	_arcade_overlay = _make_modal_backdrop(0.76)
	_arcade_overlay.visible = false
	add_child(_arcade_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arcade_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _make_glass(Color(0.06, 0.03, 0.11, 0.96), Color(1.0, 0.30, 0.72, 0.75), 16, 2, 24, 20, 24))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "🎰  LUCKY 8 SLOTS  🎰"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(hdr, 24, COL_GOLD, true)
	v.add_child(hdr)

	_arcade_bal_lbl = Label.new()
	_arcade_bal_lbl.text = "Баланс: $250.00"
	_arcade_bal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_arcade_bal_lbl, 15, Color(0.32, 0.95, 0.56), true)
	v.add_child(_arcade_bal_lbl)

	var reels_h := HBoxContainer.new()
	reels_h.alignment = BoxContainer.ALIGNMENT_CENTER
	reels_h.add_theme_constant_override("separation", 12)
	v.add_child(reels_h)

	_arcade_reel_lbls.clear()
	for i in range(3):
		var rp := PanelContainer.new()
		rp.custom_minimum_size = Vector2(104, 104)
		rp.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.04, 0.07, 0.98), COL_GOLD, 12, 2, 8, 8, 8))
		reels_h.add_child(rp)

		var rl := Label.new()
		rl.text = ["7️⃣", "🎱", "7️⃣"][i]
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_label(rl, 44, COL_TEXT_PRI, true)
		rp.add_child(rl)
		_arcade_reel_lbls.append(rl)

	_arcade_result_lbl = Label.new()
	_arcade_result_lbl.text = "7️⃣7️⃣7️⃣ = ×50  •  🎱🎱🎱 = ×25  •  🐯🐯🐯 = ×15  •  Пара = ×2"
	_arcade_result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arcade_result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(_arcade_result_lbl, 12, Color(0.86, 0.90, 0.96), false, true)
	v.add_child(_arcade_result_lbl)

	var btns_h := HBoxContainer.new()
	btns_h.add_theme_constant_override("separation", 10)
	v.add_child(btns_h)

	_arcade_spin10_btn = Button.new()
	_arcade_spin10_btn.text = "КРУТИТЬ ($10)"
	_arcade_spin10_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arcade_spin10_btn.custom_minimum_size = Vector2(0, 44)
	_arcade_spin10_btn.add_theme_font_size_override("font_size", 14)
	_style_button(_arcade_spin10_btn, Color(0.10, 0.44, 0.26, 0.96), COL_GOLD, 9)
	_arcade_spin10_btn.pressed.connect(func(): _start_arcade_spin(10.0))
	btns_h.add_child(_arcade_spin10_btn)

	_arcade_spin50_btn = Button.new()
	_arcade_spin50_btn.text = "VIP СПИН ($50)"
	_arcade_spin50_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arcade_spin50_btn.custom_minimum_size = Vector2(0, 44)
	_arcade_spin50_btn.add_theme_font_size_override("font_size", 14)
	_style_button(_arcade_spin50_btn, Color(0.68, 0.16, 0.46, 0.96), COL_GOLD, 9)
	_arcade_spin50_btn.pressed.connect(func(): _start_arcade_spin(50.0))
	btns_h.add_child(_arcade_spin50_btn)

	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 8)
	v.add_child(foot_h)

	var free_btn := Button.new()
	free_btn.text = "+$100 Бесплатно"
	free_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	free_btn.custom_minimum_size = Vector2(0, 34)
	_style_button(free_btn, Color(0.10, 0.28, 0.20, 0.95), COL_EMERALD, 7)
	free_btn.pressed.connect(func():
		add_phone_balance(100.0)
		_refresh_arcade_balance()
		ui_sound_requested.emit("phone_pop", 0.7)
	)
	foot_h.add_child(free_btn)

	var close_arc := Button.new()
	close_arc.text = "Отойти [Esc]"
	close_arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_arc.custom_minimum_size = Vector2(0, 34)
	_style_button(close_arc, Color(0.24, 0.10, 0.14, 0.95), COL_CRIMSON, 7)
	close_arc.pressed.connect(func(): show_arcade(false))
	foot_h.add_child(close_arc)

func show_arcade(open: bool) -> void:
	if _arcade_overlay:
		_arcade_overlay.visible = open
		if open:
			set_phone_open(false)
			_refresh_arcade_balance()
		phone_state_changed.emit(open)

func is_arcade_open() -> bool:
	return _arcade_overlay != null and _arcade_overlay.visible

func _refresh_arcade_balance() -> void:
	if _arcade_bal_lbl and _phone_overlay:
		_arcade_bal_lbl.text = "Баланс: $%.2f" % _phone_overlay.get_balance()

func _start_arcade_spin(bet: float) -> void:
	if _arcade_spinning or _phone_overlay == null:
		return
	if not _phone_overlay.spend_balance(bet):
		_arcade_result_lbl.text = "Не хватает денег! Нажми [+$100 Бесплатно]!"
		ui_sound_requested.emit("foul", 0.6)
		return
	_refresh_arcade_balance()
	_arcade_bet = bet
	_arcade_spinning = true
	_arcade_spin_t = 0.0
	_arcade_tick_accum = 0.0
	_arcade_spin10_btn.disabled = true
	_arcade_spin50_btn.disabled = true
	_arcade_result_lbl.text = "Барабаны крутятся... 🎰"

	# Generous fun slot odds!
	var roll: float = randf()
	if roll < 0.04:
		_arcade_target_syms = [6, 6, 6] # 777 JACKPOT x50!
	elif roll < 0.10:
		_arcade_target_syms = [4, 4, 4] # 888 x25!
	elif roll < 0.18:
		_arcade_target_syms = [5, 5, 5] # Tiger x15!
	elif roll < 0.28:
		var sym: int = randi() % 4
		_arcade_target_syms = [sym, sym, sym] # Triple x8!
	elif roll < 0.62:
		var sym: int = randi() % SLOT_SYMBOLS.size()
		var other: int = (sym + 1 + randi() % (SLOT_SYMBOLS.size() - 1)) % SLOT_SYMBOLS.size()
		_arcade_target_syms = [sym, sym, other]
		_arcade_target_syms.shuffle()
	else:
		var a: int = randi() % SLOT_SYMBOLS.size()
		var b: int = (a + 1) % SLOT_SYMBOLS.size()
		var c: int = (a + 2) % SLOT_SYMBOLS.size()
		_arcade_target_syms = [a, b, c]

	ui_sound_requested.emit("slot_pull", 0.95)
	arcade_spin_triggered.emit()

func _finish_arcade_spin() -> void:
	_arcade_spinning = false
	_arcade_spin10_btn.disabled = false
	_arcade_spin50_btn.disabled = false
	for i in range(3):
		_arcade_reel_lbls[i].text = SLOT_SYMBOLS[_arcade_target_syms[i]]

	var a: int = _arcade_target_syms[0]
	var b: int = _arcade_target_syms[1]
	var c: int = _arcade_target_syms[2]
	var mult: float = 0.0
	var msg: String = "Мимо! Попробуй ещё раз!"
	if a == b and b == c:
		if a == 6:
			mult = 50.0; msg = "🔥🔥 ДЖЕКПОТ 7-7-7!! +$%.2f! 🔥🔥"
		elif a == 4:
			mult = 25.0; msg = "🎱 МЕГА-ВЫИГРЫШ 8-8-8!! +$%.2f!"
		elif a == 5:
			mult = 15.0; msg = "🐯 ТИГРОВЫЙ КУШ!! +$%.2f!"
		else:
			mult = 8.0; msg = "✨ ТРИ В РЯД!! +$%.2f!"
	elif a == b or b == c or a == c:
		mult = 2.0; msg = "Пара совпала! +$%.2f!"

	if mult > 0.0:
		var win_amt: float = _arcade_bet * mult
		add_phone_balance(win_amt)
		_refresh_arcade_balance()
		_arcade_result_lbl.text = msg % win_amt
		_arcade_result_lbl.add_theme_color_override("font_color", COL_GOLD)
		ui_sound_requested.emit("slot_win", 1.0)
		if mult >= 15.0:
			show_toast("🎰 ДЖЕКПОТ В ИГРОВОМ АВТОМАТЕ!", "Выигрыш +$%.2f зачислен на баланс!" % win_amt, false, 3.8)
	else:
		_arcade_result_lbl.text = msg
		_arcade_result_lbl.add_theme_color_override("font_color", COL_TEXT_SEC)
		ui_sound_requested.emit("foul", 0.45)

func update_fullscreen_label(is_fs: bool) -> void:
	if _menu_fs_btn:
		_menu_fs_btn.tooltip_text = "Переключить в окно [F11]" if is_fs else "На весь экран [F11]"
	if _pause_fs_btn:
		_pause_fs_btn.text = "Переключить в окно [F11]" if is_fs else "На весь экран [F11]"
	if _settings != null:
		_refresh_settings_ui()

# ==============================================================================
# AAA TABBED SETTINGS MODAL (VIDEO, RESOLUTION, VSYNC, AUDIO, MOUSE & KEYBINDS)
# ==============================================================================

func bind_settings(s: GameSettings) -> void:
	_settings = s
	_refresh_settings_ui()
	refresh_bind_labels()

func _build_settings_modal() -> void:
	_settings_overlay = _make_modal_backdrop(0.82)
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 520)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.55), 14, 1, 22, 18, 24))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "НАСТРОЙКИ ИГРЫ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 22, COL_CYAN, true)
	v.add_child(title)

	# 3 Tab Buttons: Video / Audio & Mouse / Keybinds
	var tabs_h := HBoxContainer.new()
	tabs_h.add_theme_constant_override("separation", 8)
	v.add_child(tabs_h)

	var tab_names := ["Видео и Экран", "Звук и Мышь", "Управление (Бинды)"]
	_set_tab_btns.clear()
	for ti in range(3):
		var tb := Button.new()
		tb.text = tab_names[ti]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 34)
		tb.add_theme_font_size_override("font_size", 12)
		var cap_t := ti
		tb.pressed.connect(func(): _switch_settings_tab(cap_t))
		tabs_h.add_child(tb)
		_set_tab_btns.append(tb)

	_set_views.clear()

	# --- TAB 0: VIDEO ---
	var vid_v := VBoxContainer.new()
	vid_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vid_v.add_theme_constant_override("separation", 10)
	v.add_child(vid_v)
	_set_views.append(vid_v)

	# Window Mode Row
	var wm_row := _make_setting_row(vid_v, "Режим экрана")
	_set_wmode_btns.clear()
	var wm_labels := ["В окне", "Весь экран", "Без рамок"]
	for i in range(3):
		var b := Button.new()
		b.text = wm_labels[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var idx := i
		b.pressed.connect(func():
			if _settings:
				_settings.window_mode = idx
				_apply_and_save_settings()
		)
		wm_row.add_child(b)
		_set_wmode_btns.append(b)

	# Resolution Row
	var res_row := _make_setting_row(vid_v, "Разрешение")
	_set_res_btns.clear()
	for i in range(GameSettings.RESOLUTIONS.size()):
		var r: Vector2i = GameSettings.RESOLUTIONS[i]
		var b := Button.new()
		b.text = "%d×%d" % [r.x, r.y]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 10)
		var idx := i
		b.pressed.connect(func():
			if _settings:
				_settings.resolution_idx = idx
				_apply_and_save_settings()
		)
		res_row.add_child(b)
		_set_res_btns.append(b)

	# VSync Row
	var vs_row := _make_setting_row(vid_v, "Вертикальная синхр. (VSync)")
	_set_vsync_btns.clear()
	for i in range(2):
		var b := Button.new()
		b.text = "Вкл" if i == 1 else "Выкл"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var flag: bool = (i == 1)
		b.pressed.connect(func():
			if _settings:
				_settings.vsync_enabled = flag
				_apply_and_save_settings()
		)
		vs_row.add_child(b)
		_set_vsync_btns.append(b)

	# FPS Limit Row
	var fps_row := _make_setting_row(vid_v, "Лимит FPS")
	_set_fps_btns.clear()
	for i in range(GameSettings.FPS_LIMITS.size()):
		var fl: int = GameSettings.FPS_LIMITS[i]
		var b := Button.new()
		b.text = "Без лимита" if fl == 0 else str(fl)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var idx := i
		b.pressed.connect(func():
			if _settings:
				_settings.fps_limit_idx = idx
				_apply_and_save_settings()
		)
		fps_row.add_child(b)
		_set_fps_btns.append(b)

	# MSAA 3D Row
	var msaa_row := _make_setting_row(vid_v, "Сглаживание 3D (MSAA)")
	_set_msaa_btns.clear()
	var msaa_names := ["Выкл", "2×", "4×"]
	for i in range(3):
		var b := Button.new()
		b.text = msaa_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var idx := i
		b.pressed.connect(func():
			if _settings:
				_settings.msaa_idx = idx
				_apply_and_save_settings()
		)
		msaa_row.add_child(b)
		_set_msaa_btns.append(b)

	# FOV Slider Row
	var fov_row := _make_setting_row(vid_v, "Поле зрения (FOV)")
	_set_fov_slider = HSlider.new()
	_set_fov_slider.min_value = 48.0
	_set_fov_slider.max_value = 92.0
	_set_fov_slider.step = 1.0
	_set_fov_slider.value = 56.0
	_set_fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_fov_slider.focus_mode = Control.FOCUS_NONE
	_set_fov_slider.value_changed.connect(func(val: float):
		if _settings:
			_settings.fov_deg = val
			_set_fov_val_lbl.text = "%d°" % int(round(val))
			_settings.save_settings()
			settings_changed.emit()
	)
	fov_row.add_child(_set_fov_slider)
	_set_fov_val_lbl = Label.new()
	_set_fov_val_lbl.text = "56°"
	_set_fov_val_lbl.custom_minimum_size = Vector2(46, 0)
	_set_fov_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(_set_fov_val_lbl, 13, COL_GOLD, true, false, false)
	fov_row.add_child(_set_fov_val_lbl)

	# --- TAB 1: AUDIO & MOUSE ---
	var aud_v := VBoxContainer.new()
	aud_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aud_v.add_theme_constant_override("separation", 14)
	aud_v.visible = false
	v.add_child(aud_v)
	_set_views.append(aud_v)

	# Master Volume
	var vol_row := _make_setting_row(aud_v, "Общая громкость")
	_set_vol_slider = HSlider.new()
	_set_vol_slider.min_value = 0.0
	_set_vol_slider.max_value = 100.0
	_set_vol_slider.step = 1.0
	_set_vol_slider.value = 85.0
	_set_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_vol_slider.focus_mode = Control.FOCUS_NONE
	_set_vol_slider.value_changed.connect(func(val: float):
		if _settings:
			_settings.master_volume = val / 100.0
			_set_vol_val_lbl.text = "%d%%" % int(round(val))
			_apply_and_save_settings()
	)
	vol_row.add_child(_set_vol_slider)
	_set_vol_val_lbl = Label.new()
	_set_vol_val_lbl.text = "85%"
	_set_vol_val_lbl.custom_minimum_size = Vector2(52, 0)
	_set_vol_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(_set_vol_val_lbl, 13, COL_EMERALD, true, false, false)
	vol_row.add_child(_set_vol_val_lbl)

	# Mouse Sensitivity
	var sens_row := _make_setting_row(aud_v, "Чувствительность мыши")
	_set_sens_slider = HSlider.new()
	_set_sens_slider.min_value = 0.30
	_set_sens_slider.max_value = 2.50
	_set_sens_slider.step = 0.05
	_set_sens_slider.value = 1.0
	_set_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_sens_slider.focus_mode = Control.FOCUS_NONE
	_set_sens_slider.value_changed.connect(func(val: float):
		if _settings:
			_settings.mouse_sens = val
			_set_sens_val_lbl.text = "%.2f×" % val
			_settings.save_settings()
			settings_changed.emit()
	)
	sens_row.add_child(_set_sens_slider)
	_set_sens_val_lbl = Label.new()
	_set_sens_val_lbl.text = "1.00×"
	_set_sens_val_lbl.custom_minimum_size = Vector2(52, 0)
	_set_sens_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(_set_sens_val_lbl, 13, COL_CYAN, true, false, false)
	sens_row.add_child(_set_sens_val_lbl)

	# Invert Mouse Y
	var inv_row := _make_setting_row(aud_v, "Инверсия мыши по Y")
	_set_inv_btns.clear()
	for i in range(2):
		var b := Button.new()
		b.text = "Вкл" if i == 1 else "Выкл"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var flag: bool = (i == 1)
		b.pressed.connect(func():
			if _settings:
				_settings.invert_y = flag
				_apply_and_save_settings()
		)
		inv_row.add_child(b)
		_set_inv_btns.append(b)

	# --- TAB 2: CUSTOM KEYBINDS ---
	var bind_v := VBoxContainer.new()
	bind_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bind_v.add_theme_constant_override("separation", 6)
	bind_v.visible = false
	v.add_child(bind_v)
	_set_views.append(bind_v)

	_set_bind_hint_lbl = Label.new()
	_set_bind_hint_lbl.text = "Нажмите на клавишу справа, чтобы переназначить бинд (работает на RU и EN раскладке)"
	_set_bind_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_set_bind_hint_lbl, 11, COL_TEXT_SEC, false, true, false)
	bind_v.add_child(_set_bind_hint_lbl)

	var b_scroll := ScrollContainer.new()
	b_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bind_v.add_child(b_scroll)

	var b_list := VBoxContainer.new()
	b_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_list.add_theme_constant_override("separation", 5)
	b_scroll.add_child(b_list)

	_set_bind_btns.clear()
	for bd in GameSettings.BIND_DEFS:
		var aid: String = str(bd["id"])
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_glass(Color(0.06, 0.09, 0.13, 0.92), Color(1, 1, 1, 0.08), 8, 1, 10, 5, 0))
		b_list.add_child(row_p)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row_p.add_child(rh)

		var lbl := Label.new()
		lbl.text = str(bd["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_label(lbl, 12, COL_TEXT_PRI, false, true, false)
		rh.add_child(lbl)

		var kb := Button.new()
		kb.text = "[%s]" % GameSettings.key_to_short_name(int(bd["default"]))
		kb.custom_minimum_size = Vector2(126, 28)
		kb.add_theme_font_size_override("font_size", 11)
		_style_button(kb, Color(0.10, 0.16, 0.24, 0.95), COL_GOLD, 6, 8, 3)
		var cap_aid := aid
		kb.pressed.connect(func(): _begin_rebind(cap_aid))
		rh.add_child(kb)
		_set_bind_btns[aid] = kb

	# Modal Footer (Reset Defaults / Close)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.text = "Сбросить по умолчанию"
	reset_btn.custom_minimum_size = Vector2(200, 38)
	_style_button(reset_btn, Color(0.28, 0.11, 0.12, 0.94), COL_CRIMSON)
	reset_btn.pressed.connect(func():
		if _settings:
			_rebinding_action = ""
			_settings.reset_defaults(true)
			_apply_and_save_settings()
			refresh_bind_labels()
			show_toast("НАСТРОЙКИ СБРОШЕНЫ", "Возвращены стандартные параметры и бинды.", false, 2.0)
	)
	foot.add_child(reset_btn)

	var done_btn := Button.new()
	done_btn.text = "Готово [Esc]"
	done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(done_btn, Color(0.10, 0.44, 0.26, 0.96), COL_GOLD)
	done_btn.pressed.connect(func(): show_settings(false))
	foot.add_child(done_btn)

	_switch_settings_tab(0)

func _make_setting_row(parent: VBoxContainer, label_txt: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(210, 0)
	_style_label(lbl, 12, COL_TEXT_PRI, false, true, false)
	row.add_child(lbl)

	var ctrl_h := HBoxContainer.new()
	ctrl_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_h.add_theme_constant_override("separation", 6)
	row.add_child(ctrl_h)
	return ctrl_h

func _switch_settings_tab(idx: int) -> void:
	_rebinding_action = ""
	for i in range(_set_views.size()):
		_set_views[i].visible = (i == idx)
	for i in range(_set_tab_btns.size()):
		var sel: bool = (i == idx)
		_style_button(_set_tab_btns[i], Color(0.12, 0.28, 0.44, 0.98) if sel else Color(0.07, 0.10, 0.14, 0.85), COL_CYAN if sel else COL_GOLD, 8)
	_refresh_settings_ui()

func show_settings(open: bool) -> void:
	if _settings_overlay == null:
		return
	_rebinding_action = ""
	_settings_overlay.visible = open
	if open:
		set_phone_open(false)
		show_arcade(false)
		_refresh_settings_ui()
	phone_state_changed.emit(open)

func is_settings_open() -> bool:
	return _settings_overlay != null and _settings_overlay.visible

func is_listening_for_bind() -> bool:
	return is_settings_open() and _rebinding_action != ""

func _begin_rebind(action_id: String) -> void:
	_rebinding_action = action_id
	if _set_bind_hint_lbl:
		_set_bind_hint_lbl.text = "Нажмите любую клавишу на клавиатуре... (Esc — отмена)"
		_set_bind_hint_lbl.add_theme_color_override("font_color", COL_GOLD)
	_refresh_settings_ui()

func cancel_rebind() -> void:
	_rebinding_action = ""
	if _set_bind_hint_lbl:
		_set_bind_hint_lbl.text = "Нажмите на клавишу справа, чтобы переназначить бинд (работает на RU и EN раскладке)"
		_set_bind_hint_lbl.add_theme_color_override("font_color", COL_TEXT_SEC)
	_refresh_settings_ui()

func assign_rebind_key(keycode: int) -> void:
	if _rebinding_action == "" or _settings == null:
		return
	_settings.set_bind(_rebinding_action, keycode)
	_rebinding_action = ""
	if _set_bind_hint_lbl:
		_set_bind_hint_lbl.text = "Бинд сохранён! Нажмите на другую клавишу, чтобы изменить ещё."
		_set_bind_hint_lbl.add_theme_color_override("font_color", COL_EMERALD)
	ui_sound_requested.emit("phone_pop", 0.85)
	_refresh_settings_ui()
	refresh_bind_labels()
	settings_changed.emit()

func _apply_and_save_settings() -> void:
	if _settings == null:
		return
	_settings.save_settings()
	_settings.apply_video_and_audio(get_viewport())
	_refresh_settings_ui()
	settings_changed.emit()

func _refresh_settings_ui() -> void:
	if _settings == null:
		return
	var sel_bg := Color(0.10, 0.42, 0.28, 0.96)
	var def_bg := Color(0.07, 0.10, 0.14, 0.86)
	for i in range(_set_wmode_btns.size()):
		_style_button(_set_wmode_btns[i], sel_bg if i == _settings.window_mode else def_bg, COL_EMERALD if i == _settings.window_mode else COL_GOLD, 6)
	for i in range(_set_res_btns.size()):
		var active: bool = (i == _settings.resolution_idx)
		_set_res_btns[i].disabled = (_settings.window_mode != 0)
		_style_button(_set_res_btns[i], sel_bg if active else def_bg, COL_EMERALD if active else COL_GOLD, 6, 4, 4)
	for i in range(_set_vsync_btns.size()):
		var active: bool = ((i == 1) == _settings.vsync_enabled)
		_style_button(_set_vsync_btns[i], sel_bg if active else def_bg, COL_EMERALD if active else COL_GOLD, 6)
	for i in range(_set_fps_btns.size()):
		var active: bool = (i == _settings.fps_limit_idx)
		_style_button(_set_fps_btns[i], sel_bg if active else def_bg, COL_EMERALD if active else COL_GOLD, 6, 4, 4)
	for i in range(_set_msaa_btns.size()):
		var active: bool = (i == _settings.msaa_idx)
		_style_button(_set_msaa_btns[i], sel_bg if active else def_bg, COL_EMERALD if active else COL_GOLD, 6)
	for i in range(_set_inv_btns.size()):
		var active: bool = ((i == 1) == _settings.invert_y)
		_style_button(_set_inv_btns[i], sel_bg if active else def_bg, COL_EMERALD if active else COL_GOLD, 6)

	if _set_fov_slider:
		_set_fov_slider.set_value_no_signal(_settings.fov_deg)
		_set_fov_val_lbl.text = "%d°" % int(round(_settings.fov_deg))
	if _set_vol_slider:
		_set_vol_slider.set_value_no_signal(_settings.master_volume * 100.0)
		_set_vol_val_lbl.text = "%d%%" % int(round(_settings.master_volume * 100.0))
	if _set_sens_slider:
		_set_sens_slider.set_value_no_signal(_settings.mouse_sens)
		_set_sens_val_lbl.text = "%.2f×" % _settings.mouse_sens

	for aid in _set_bind_btns.keys():
		var btn: Button = _set_bind_btns[aid]
		if str(aid) == _rebinding_action:
			btn.text = "Нажмите..."
			_style_button(btn, Color(0.56, 0.34, 0.06, 0.98), COL_GOLD, 6, 8, 3)
		else:
			btn.text = "[%s]" % _settings.get_bind_name(str(aid))
			_style_button(btn, Color(0.10, 0.16, 0.24, 0.95), COL_CYAN, 6, 8, 3)

func refresh_bind_labels() -> void:
	if _settings == null:
		return
	if _vape_dock_btn:
		_vape_dock_btn.text = "Вейп [%s]" % _settings.get_bind_name("vape")
	if _phone_dock_btn:
		_phone_dock_btn.text = "Телефон [%s]" % _settings.get_bind_name("phone")

func update_toilet_hud(show_wc: bool, relief_pct: float, acc_pct: int) -> void:
	if _toilet_panel == null:
		return
	_toilet_panel.visible = show_wc
	if show_wc:
		_toilet_bar.value = clampf(relief_pct, 0.0, 100.0)
		_toilet_lbl.text = "WC • Облегчение: %d%%  •  Меткость в мишень: %d%%" % [int(round(relief_pct)), acc_pct]

func toggle_phone() -> void:
	if _phone_overlay:
		if is_arcade_open():
			show_arcade(false)
		_phone_overlay.toggle_phone()

func set_phone_open(open: bool) -> void:
	if _phone_overlay:
		_phone_overlay.set_phone_open(open)

func is_phone_open() -> bool:
	return _phone_overlay != null and _phone_overlay.is_phone_open()

func add_phone_balance(amount: float) -> void:
	if _phone_overlay:
		_phone_overlay.add_balance(amount)
	_refresh_arcade_balance()

func is_any_modal_open() -> bool:
	return _menu_overlay.visible or _lan_overlay.visible or _pause_overlay.visible or _rules_overlay.visible or _upgrades_overlay.visible or _decision_overlay.visible or _gameover_overlay.visible or is_phone_open() or is_arcade_open() or is_settings_open()

func show_toast(title: String, subtitle: String, is_foul: bool = false, duration: float = 3.0) -> void:
	_toast_title.text = title
	_toast_sub.text = subtitle
	var acc := COL_CRIMSON if is_foul else COL_GOLD
	_toast_accent.color = acc
	_toast_title.add_theme_color_override("font_color", COL_CRIMSON.lightened(0.28) if is_foul else COL_GOLD)
	_toast_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.92), Color(acc.r, acc.g, acc.b, 0.45), 10, 1, 0, 0, 14))
	_toast_slide = 0.0
	_toast_panel.modulate.a = 0.0
	_toast_panel.visible = true
	_toast_timer = duration

func show_decision(kind: String, desc: String) -> void:
	_decision_desc.text = desc
	if kind == "8ball_break":
		_decision_title.text = "8-КА ЗАБИТА С РАЗБОЯ!"
		_decision_btn_a.text = "Выставить 8-ку и продолжить"
		_decision_btn_b.text = "Повторить разбой"
		_decision_choice_a = "respot"
		_decision_choice_b = "rebreak"
	elif kind == "8ball_break_scratch":
		_decision_title.text = "8-КА И БИТОК С РАЗБОЯ!"
		_decision_btn_a.text = "Выставить 8-ку (биток с руки)"
		_decision_btn_b.text = "Перебить пирамиду"
		_decision_choice_a = "respot"
		_decision_choice_b = "rebreak"
	else:
		_decision_title.text = "НЕПРАВИЛЬНЫЙ РАЗБОЙ"
		_decision_btn_a.text = "Принять позицию"
		_decision_btn_b.text = "Перебить пирамиду"
		_decision_choice_a = "accept"
		_decision_choice_b = "rebreak"
	_decision_overlay.visible = true

func show_gameover(title: String, desc: String) -> void:
	_gameover_title.text = title
	_gameover_desc.text = desc
	_gameover_overlay.visible = true

func update_scoreboard(p1_name: String, p2_name: String, rules: PoolRules, physics: PoolPhysics) -> void:
	_p1_name_lbl.text = p1_name
	_p2_name_lbl.text = p2_name
	_p1_score_lbl.text = str(rules.player_wins[0])
	_p2_score_lbl.text = str(rules.player_wins[1])

	_p1_group_lbl.text = _group_name_short(rules.player_groups[0])
	_p2_group_lbl.text = _group_name_short(rules.player_groups[1])

	_p1_tray.set_balls(_get_tray_balls(physics, rules, 0))
	_p2_tray.set_balls(_get_tray_balls(physics, rules, 1))

	var p1_active: bool = (rules.current_player == 0)
	_p1_accent_bar.color = COL_GOLD if p1_active else Color(1, 1, 1, 0.08)
	_p2_accent_bar.color = COL_GOLD if not p1_active else Color(1, 1, 1, 0.08)
	_p1_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.05, 0.08, 0.11, 0.90) if p1_active else COL_GLASS_BG, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50) if p1_active else COL_GLASS_BORDER, 10, 1, 0, 0, 12))
	_p2_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.05, 0.08, 0.11, 0.90) if not p1_active else COL_GLASS_BG, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50) if not p1_active else COL_GLASS_BORDER, 10, 1, 0, 0, 12))

func _get_tray_balls(physics: PoolPhysics, rules: PoolRules, player_idx: int) -> Array[int]:
	var grp := rules.player_groups[player_idx]
	if grp == PoolConstants.BallGroup.NONE:
		return []
	var rem := rules.get_remaining_balls_for_group(physics, grp)
	if rem.is_empty():
		if not physics.balls[8].pocketed:
			return [8]
		return []
	return rem

func _group_name_short(grp: int) -> String:
	match grp:
		PoolConstants.BallGroup.SOLIDS: return "• СПЛОШНЫЕ"
		PoolConstants.BallGroup.STRIPES: return "• ПОЛОСАТЫЕ"
		_: return "• ОТКРЫТЫЙ"

func update_status(main_txt: String, sub_txt: String) -> void:
	_status_lbl.text = main_txt
	_sub_status_lbl.text = sub_txt

func set_power_gauge_visible(show_flag: bool) -> void:
	_gauge_target_visible = show_flag
	if show_flag and not _power_gauge_panel.visible:
		_power_gauge_panel.visible = true

func update_power(power_01: float, power_mult: float = 1.0) -> void:
	var p: float = clampf(power_01, 0.0, 1.0)
	var pct: int = int(round(p * 100.0))
	var speed_mps: float = 0.0
	if p > 0.01:
		var curved_p: float = pow(clampf(p, 0.02, 1.0), 1.32)
		speed_mps = lerpf(PoolConstants.MIN_SHOT_SPEED, PoolConstants.MAX_SHOT_SPEED, curved_p) * maxf(0.5, power_mult)

	var col := Color(0.16, 0.86, 0.54).lerp(Color(0.98, 0.82, 0.22), clampf(p * 1.6, 0.0, 1.0))
	if p > 0.65:
		col = col.lerp(COL_CRIMSON, (p - 0.65) / 0.35)

	if _power_gauge_widget:
		_power_gauge_widget.power_01 = p
		_power_gauge_widget.power_mult = power_mult
	if _power_gauge_pct_lbl:
		_power_gauge_pct_lbl.text = "%d%%" % pct
		_power_gauge_pct_lbl.add_theme_color_override("font_color", col.lightened(0.22) if p > 0.02 else COL_TEXT_PRI)
	if _power_gauge_spd_lbl:
		_power_gauge_spd_lbl.text = "%.1f м/с" % speed_mps
	if _power_gauge_tier_lbl:
		var tier_txt: String = "ГОТОВ"
		if p > 0.01:
			if p < 0.25:
				tier_txt = "МЯГКИЙ"
			elif p < 0.52:
				tier_txt = "СРЕДНИЙ"
			elif p < 0.78:
				tier_txt = "СИЛЬНЫЙ"
			elif power_mult > 1.35:
				tier_txt = "МЕГА-УДАР!"
			else:
				tier_txt = "РАЗБОЙ!"
		_power_gauge_tier_lbl.text = tier_txt
		_power_gauge_tier_lbl.add_theme_color_override("font_color", col.lightened(0.22) if p > 0.02 else COL_EMERALD)
	if _power_gauge_mult_lbl:
		_power_gauge_mult_lbl.visible = power_mult > 1.02
		if power_mult > 1.02:
			_power_gauge_mult_lbl.text = "МОЩЬ ×%.2f" % power_mult

func update_camera_label(cam_mode: int) -> void:
	match cam_mode:
		PoolConstants.CameraMode.WALK_3D:
			_cam_btn.text = "Ходьба [C]"
		PoolConstants.CameraMode.ORBIT_3D:
			_cam_btn.text = "Орбита [C]"

func update_chalk(chalk_01: float) -> void:
	var pct: int = int(round(clampf(chalk_01, 0.0, 1.0) * 100.0))
	if _chalk_bar:
		_chalk_bar.value = float(pct)
		var fill_col := COL_CYAN
		if chalk_01 < 0.25:
			fill_col = COL_CRIMSON
		elif chalk_01 < 0.55:
			fill_col = COL_GOLD
		_chalk_bar.add_theme_stylebox_override("fill", _make_glass(fill_col, Color(0, 0, 0, 0), 3, 0, 0, 0, 0))
	if _chalk_btn:
		_chalk_btn.text = "МЕЛ %d%%  [X]" % pct
		if chalk_01 < 0.25:
			_style_button(_chalk_btn, Color(0.38, 0.11, 0.11, 0.94), COL_CRIMSON, 6, 8, 3)
		else:
			_style_button(_chalk_btn, Color(0.08, 0.18, 0.30, 0.90), COL_CYAN, 6, 8, 3)

func update_upgrades_summary(p1_name: String, p2_name: String, p1_upg: Dictionary, p2_upg: Dictionary, local_idx: int, tiger_mode: bool, chaos_text: String = "") -> void:
	if _upgrades_btn:
		_upgrades_btn.visible = tiger_mode
		if tiger_mode:
			var my_upg: Dictionary = p1_upg if local_idx == 0 else p2_upg
			var total_lvls: int = 0
			for k in my_upg.keys():
				total_lvls += int(my_upg[k])
			_upgrades_btn.text = "Улучшения (%d) [U]" % total_lvls

	if _buff_panel and _buff_lbl:
		_buff_panel.visible = tiger_mode
		if tiger_mode:
			if chaos_text != "":
				_buff_accent.color = COL_CRIMSON
				_buff_lbl.text = "ХАОС: " + chaos_text
				_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35))
				_buff_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.20, 0.04, 0.04, 0.92), Color(COL_CRIMSON.r, COL_CRIMSON.g, COL_CRIMSON.b, 0.65), 8, 1, 0, 0, 10))
			else:
				var my_u: Dictionary = p1_upg if local_idx == 0 else p2_upg
				var tot: int = 0
				for k in my_u.keys():
					tot += int(my_u[k])
				_buff_accent.color = COL_TIGER
				if tot == 0:
					_buff_lbl.text = "ТИГР • Сферы Ци на столе • [V] погладить тигра • [U] улучшения"
					_buff_lbl.add_theme_color_override("font_color", COL_GOLD)
				else:
					var pm: float = 1.45 + float(int(my_u.get(PoolConstants.TigerBuff.DRAGON_FIRE, 0))) * 0.30 + float(int(my_u.get(PoolConstants.TigerBuff.CHAOS_MULTIPLIER, 0))) * 0.25
					_buff_lbl.text = "УЛУЧШЕНИЯ: %d ур.  •  СИЛА ×%.2f  •  [U] подробнее  •  [V] погладить тигра" % [tot, pm]
					_buff_lbl.add_theme_color_override("font_color", COL_EMERALD.lightened(0.25))
				_buff_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.08, 0.05, 0.04, 0.86), Color(COL_TIGER.r, COL_TIGER.g, COL_TIGER.b, 0.45), 8, 1, 0, 0, 8))

	if not _upgrades_p1_list or not _upgrades_p2_list:
		return
	_upgrades_p1_title.text = p1_name
	_upgrades_p2_title.text = p2_name
	_fill_upgrade_list(_upgrades_p1_list, p1_upg)
	_fill_upgrade_list(_upgrades_p2_list, p2_upg)

func _fill_upgrade_list(container: VBoxContainer, upg: Dictionary) -> void:
	for ch in container.get_children():
		ch.queue_free()

	var dragon_lvl: int = int(upg.get(PoolConstants.TigerBuff.DRAGON_FIRE, 0))
	var chaos_lvl: int = int(upg.get(PoolConstants.TigerBuff.CHAOS_MULTIPLIER, 0))
	var spin_lvl: int = int(upg.get(PoolConstants.TigerBuff.TURBO_SPIN, 0))
	var mag_lvl: int = int(upg.get(PoolConstants.TigerBuff.POCKET_MAGNET, 0))
	var total_mult: float = 1.45 + float(dragon_lvl) * 0.30 + float(chaos_lvl) * 0.25

	var summary := Label.new()
	summary.text = "Сила ×%.2f  •  Винт ×%.2f  •  Магнит ×%.2f" % [total_mult, 1.15 + float(spin_lvl) * 0.35, 1.0 + float(mag_lvl) * 0.45]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(summary, 11, COL_TEXT_SEC, false, true, false)
	container.add_child(summary)

	var any_upg: bool = false
	for buff_id in range(1, PoolConstants.TIGER_BUFF_COUNT + 1):
		var lvl: int = int(upg.get(buff_id, 0))
		if lvl <= 0:
			continue
		any_upg = true
		var info := PoolConstants.get_tiger_buff_info(buff_id)
		var col: Color = info["color"]
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _make_glass(Color(0.06, 0.09, 0.12, 0.94), Color(col.r, col.g, col.b, 0.55), 8, 1, 10, 6, 0))
		container.add_child(row_p)

		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 2)
		row_p.add_child(rv)

		var rh := HBoxContainer.new()
		rv.add_child(rh)

		var nl := Label.new()
		nl.text = str(info["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_label(nl, 13, col.lightened(0.22), true, false, false)
		rh.add_child(nl)

		var ll := Label.new()
		ll.text = "УР. %d" % lvl
		_style_label(ll, 12, COL_GOLD, true, false, false)
		rh.add_child(ll)

		var dl := Label.new()
		dl.text = str(info["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_style_label(dl, 11, COL_TEXT_SEC, false, false, false)
		rv.add_child(dl)

	if not any_upg:
		var empty_l := Label.new()
		empty_l.text = "Пока нет улучшений.\nСобирайте Сферы Ци или гладьте Тигра [V]!"
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		empty_l.custom_minimum_size = Vector2(0, 96)
		empty_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_label(empty_l, 12, COL_TEXT_SEC, false, false, false)
		container.add_child(empty_l)

func set_crosshair_visible(show_dot: bool) -> void:
	if _crosshair:
		_crosshair.visible = show_dot

func set_action_prompt(text: String) -> void:
	if _action_prompt_panel and _action_prompt_lbl:
		if text == "":
			_action_prompt_panel.visible = false
		else:
			_action_prompt_lbl.text = text
			_action_prompt_panel.visible = true

func trigger_hit_flash() -> void:
	_hit_flash_alpha = 1.0
	_hit_flash.visible = true

func set_spin_value(val: Vector2) -> void:
	if _spin_widget:
		_spin_widget.spin_xy = val
		_spin_widget.queue_redraw()
		_on_spin_widget_changed(val)

func update_felt_label(theme: int) -> void:
	var cols := PoolConstants.get_felt_colors(theme)
	_felt_btn.text = (cols["name"] as String).split(" ")[-1].capitalize()

func reset_spin_widget() -> void:
	if _spin_widget:
		_spin_widget.reset_spin()

func _on_spin_widget_changed(val: Vector2) -> void:
	var parts: Array[String] = []
	if val.y > 0.12:
		parts.append("Накат")
	elif val.y < -0.12:
		parts.append("Оттяжка")
	if val.x > 0.12:
		parts.append("Правый")
	elif val.x < -0.12:
		parts.append("Левый")
	if parts.is_empty():
		_spin_info_lbl.text = "Центр (клапштос)"
	else:
		_spin_info_lbl.text = " + ".join(parts)
	spin_changed.emit(val)

func _on_mute_pressed() -> void:
	_muted = not _muted
	_mute_btn.text = "Без звука" if _muted else "Звук"
	mute_toggled.emit(_muted)
