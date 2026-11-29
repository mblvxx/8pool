class_name PoolHUD
extends CanvasLayer

## Complete Russian UI for American 8-Ball Pool:
## Top scoreboard with real mini ball trays, bottom power bar & English spin widget,
## camera & felt theme switchers, WPA decision & rules modals, and start/game-over menus.

signal start_game_requested(game_mode: int, difficulty: int, felt_theme: int)
signal new_rack_requested()
signal return_to_menu_requested()
signal quit_game_requested()
signal camera_cycle_requested()
signal felt_cycle_requested()
signal mute_toggled(muted: bool)
signal spin_changed(spin_xy: Vector2)
signal chalk_requested()
signal decision_chosen(choice: String)
signal power_bar_shoot(power_01: float)
signal lan_lobby_opened(felt_theme: int)
signal lan_lobby_closed()
signal lan_host_requested(player_name: String, port: int, felt_theme: int, lan_submode: int)
signal lan_cancel_host_requested()
signal lan_join_requested(ip: String, port: int, player_name: String)
signal lan_refresh_requested()

var _hud_root: Control
var _p1_panel: PanelContainer
var _p2_panel: PanelContainer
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
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_sub: Label
var _toast_timer: float = 0.0

var _power_bar: ProgressBar
var _power_val_lbl: Label
var _power_gauge_panel: PanelContainer
var _power_gauge_widget: PowerGaugeWidget
var _power_gauge_pct_lbl: Label
var _power_gauge_spd_lbl: Label
var _power_gauge_tier_lbl: Label
var _power_gauge_mult_lbl: Label
var _spin_widget: SpinWidget
var _spin_info_lbl: Label
var _chalk_bar: ProgressBar
var _chalk_btn: Button
var _buff_panel: PanelContainer
var _buff_lbl: Label
var _upgrades_btn: Button
var _cam_btn: Button
var _felt_btn: Button
var _mute_btn: Button
var _hint_lbl: Label
var _crosshair: Control
var _crosshair_dot: ColorRect
var _action_prompt_panel: PanelContainer
var _action_prompt_lbl: Label

# Modals
var _menu_overlay: ColorRect
var _lan_overlay: ColorRect
var _pause_overlay: ColorRect
var _pause_menu_btn: Button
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

var _selected_mode: int = PoolConstants.GameMode.CLASSIC_AI
var _selected_diff: int = PoolConstants.AIDifficulty.MEDIUM
var _selected_felt: int = PoolConstants.FeltTheme.CLASSIC_GREEN
var _muted: bool = false
var _is_lan_mode: bool = false

var _mode_btn_ai: Button
var _mode_btn_2p: Button
var _mode_btn_brawl: Button
var _mode_btn_lan: Button
var _mode_btn_tiger: Button
var _start_btn: Button
var _diff_box: HBoxContainer
var _diff_btns: Array[Button] = []
var _felt_menu_btns: Array[Button] = []

func _ready() -> void:
	layer = 10
	_build_hud()
	_build_start_menu()
	_build_lan_lobby_modal()
	_build_pause_modal()
	_build_rules_modal()
	_build_upgrades_modal()
	_build_decision_modal()
	_build_gameover_modal()
	show_menu(true)

func _process(delta: float) -> void:
	if _hit_flash_alpha > 0.0:
		_hit_flash_alpha = maxf(0.0, _hit_flash_alpha - delta * 2.4)
		_hit_flash.color = Color(0.85, 0.08, 0.06, _hit_flash_alpha * 0.42)
		_hit_flash.visible = _hit_flash_alpha > 0.01
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.45:
			_toast_panel.modulate.a = _toast_timer / 0.45

func _make_panel_style(bg: Color, border: Color = Color(1, 1, 1, 0.14), radius: int = 10, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _style_button(btn: Button, bg: Color = Color(0.14, 0.18, 0.22, 0.92), accent: Color = Color(0.86, 0.70, 0.26)) -> void:
	var normal := _make_panel_style(bg, Color(1, 1, 1, 0.18), 8, 1)
	var hover := _make_panel_style(bg.lightened(0.12), accent, 8, 1)
	var pressed := _make_panel_style(bg.darkened(0.12), accent, 8, 2)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.97))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.86))

func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# Red damage flash overlay for Brawl mode
	_hit_flash = ColorRect.new()
	_hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hit_flash.color = Color(0.85, 0.08, 0.06, 0.0)
	_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_flash.visible = false
	_hud_root.add_child(_hit_flash)

	# --- TOP BAR (Scoreboard & Ball Trays) ---
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(top_margin)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 14)
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_hbox)

	# Player 1 Card
	_p1_panel = PanelContainer.new()
	_p1_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.86), Color(0.92, 0.76, 0.28, 0.8), 10, 2))
	top_hbox.add_child(_p1_panel)

	var p1_v := VBoxContainer.new()
	p1_v.add_theme_constant_override("separation", 4)
	_p1_panel.add_child(p1_v)

	var p1_hdr := HBoxContainer.new()
	p1_v.add_child(p1_hdr)
	_p1_name_lbl = Label.new()
	_p1_name_lbl.text = "ИГРОК 1"
	_p1_name_lbl.add_theme_font_size_override("font_size", 16)
	_p1_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	p1_hdr.add_child(_p1_name_lbl)

	_p1_group_lbl = Label.new()
	_p1_group_lbl.text = " • Открытый стол"
	_p1_group_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p1_group_lbl.add_theme_font_size_override("font_size", 13)
	_p1_group_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.88))
	p1_hdr.add_child(_p1_group_lbl)

	_p1_score_lbl = Label.new()
	_p1_score_lbl.text = "0"
	_p1_score_lbl.add_theme_font_size_override("font_size", 20)
	_p1_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	p1_hdr.add_child(_p1_score_lbl)

	_p1_tray = BallTrayWidget.new()
	_p1_tray.align_right = false
	p1_v.add_child(_p1_tray)

	# Center Turn / Status Pill
	var center_panel := PanelContainer.new()
	center_panel.custom_minimum_size = Vector2(310, 0)
	center_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.88), Color(1, 1, 1, 0.16), 12, 1))
	top_hbox.add_child(center_panel)

	var center_v := VBoxContainer.new()
	center_v.alignment = BoxContainer.ALIGNMENT_CENTER
	center_v.add_theme_constant_override("separation", 2)
	center_panel.add_child(center_v)

	_status_lbl = Label.new()
	_status_lbl.text = "РАЗБОЙ ПИРАМИДЫ"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	center_v.add_child(_status_lbl)

	_sub_status_lbl = Label.new()
	_sub_status_lbl.text = "Поставьте биток за линией дома"
	_sub_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_status_lbl.add_theme_font_size_override("font_size", 12)
	_sub_status_lbl.add_theme_color_override("font_color", Color(0.82, 0.88, 0.90))
	center_v.add_child(_sub_status_lbl)

	# Player 2 / AI Card
	_p2_panel = PanelContainer.new()
	_p2_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.78), Color(1, 1, 1, 0.14), 10, 1))
	top_hbox.add_child(_p2_panel)

	var p2_v := VBoxContainer.new()
	p2_v.add_theme_constant_override("separation", 4)
	_p2_panel.add_child(p2_v)

	var p2_hdr := HBoxContainer.new()
	p2_v.add_child(p2_hdr)
	_p2_score_lbl = Label.new()
	_p2_score_lbl.text = "0"
	_p2_score_lbl.add_theme_font_size_override("font_size", 20)
	_p2_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	p2_hdr.add_child(_p2_score_lbl)

	_p2_group_lbl = Label.new()
	_p2_group_lbl.text = "Открытый стол • "
	_p2_group_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2_group_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_p2_group_lbl.add_theme_font_size_override("font_size", 13)
	_p2_group_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.88))
	p2_hdr.add_child(_p2_group_lbl)

	_p2_name_lbl = Label.new()
	_p2_name_lbl.text = "ИИ (ЛЮБИТЕЛЬ)"
	_p2_name_lbl.add_theme_font_size_override("font_size", 16)
	_p2_name_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	p2_hdr.add_child(_p2_name_lbl)

	_p2_tray = BallTrayWidget.new()
	_p2_tray.align_right = true
	p2_v.add_child(_p2_tray)

	# --- EVENT TOAST BANNER (Upper-center below scoreboard) ---
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_top = 124
	_toast_panel.offset_left = -290
	_toast_panel.offset_right = 290
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.92), Color(0.95, 0.78, 0.25, 0.9), 12, 2))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_toast_panel)

	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(tv)

	_toast_title = Label.new()
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_title.add_theme_font_size_override("font_size", 17)
	_toast_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	tv.add_child(_toast_title)

	_toast_sub = Label.new()
	_toast_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_sub.add_theme_font_size_override("font_size", 13)
	_toast_sub.add_theme_color_override("font_color", Color(0.90, 0.94, 0.96))
	tv.add_child(_toast_sub)

	# --- BOTTOM CONTROLS BAR ---
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.add_theme_constant_override("margin_left", 16)
	bot_margin.add_theme_constant_override("margin_right", 16)
	bot_margin.add_theme_constant_override("margin_bottom", 12)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(bot_margin)

	var bot_hbox := HBoxContainer.new()
	bot_hbox.add_theme_constant_override("separation", 14)
	bot_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_hbox)

	# Spin (Винт) Panel
	var spin_panel := PanelContainer.new()
	spin_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.88), Color(1, 1, 1, 0.15), 10, 1))
	bot_hbox.add_child(spin_panel)

	var spin_h := HBoxContainer.new()
	spin_h.add_theme_constant_override("separation", 10)
	spin_panel.add_child(spin_h)

	_spin_widget = SpinWidget.new()
	_spin_widget.spin_changed.connect(_on_spin_widget_changed)
	spin_h.add_child(_spin_widget)

	var spin_v := VBoxContainer.new()
	spin_v.alignment = BoxContainer.ALIGNMENT_CENTER
	spin_h.add_child(spin_v)
	var spin_hdr := Label.new()
	spin_hdr.text = "ВИНТ (СПИН)"
	spin_hdr.add_theme_font_size_override("font_size", 12)
	spin_hdr.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	spin_v.add_child(spin_hdr)

	_spin_info_lbl = Label.new()
	_spin_info_lbl.text = "Центр (клапштос)\nПКМ — сброс"
	_spin_info_lbl.add_theme_font_size_override("font_size", 11)
	_spin_info_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.88))
	spin_v.add_child(_spin_info_lbl)

	# Chalk (Мел для кия) Panel
	var chalk_panel := PanelContainer.new()
	chalk_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.88), Color(0.32, 0.68, 1.0, 0.32), 10, 1))
	bot_hbox.add_child(chalk_panel)

	var chalk_v := VBoxContainer.new()
	chalk_v.alignment = BoxContainer.ALIGNMENT_CENTER
	chalk_v.add_theme_constant_override("separation", 5)
	chalk_panel.add_child(chalk_v)

	_chalk_btn = Button.new()
	_chalk_btn.text = "Мел: 100% [X]"
	_chalk_btn.custom_minimum_size = Vector2(126, 28)
	_chalk_btn.add_theme_font_size_override("font_size", 12)
	_style_button(_chalk_btn, Color(0.10, 0.24, 0.42, 0.94), Color(0.45, 0.82, 1.0))
	_chalk_btn.pressed.connect(func(): chalk_requested.emit())
	chalk_v.add_child(_chalk_btn)

	_chalk_bar = ProgressBar.new()
	_chalk_bar.min_value = 0.0
	_chalk_bar.max_value = 100.0
	_chalk_bar.value = 100.0
	_chalk_bar.show_percentage = false
	_chalk_bar.custom_minimum_size = Vector2(126, 10)
	_chalk_bar.add_theme_stylebox_override("background", _make_panel_style(Color(0.10, 0.13, 0.16), Color(1, 1, 1, 0.14), 4, 1))
	_chalk_bar.add_theme_stylebox_override("fill", _make_panel_style(Color(0.22, 0.64, 1.0), Color(0, 0, 0, 0), 4, 0))
	chalk_v.add_child(_chalk_bar)

	# Chinese Tiger / Active Upgrade Pill (below scoreboard)
	_buff_panel = PanelContainer.new()
	_buff_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_buff_panel.offset_top = 86
	_buff_panel.offset_left = -260
	_buff_panel.offset_right = 260
	_buff_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.05, 0.04, 0.90), Color(1.0, 0.72, 0.22, 0.85), 10, 1))
	_buff_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_panel.visible = false
	_hud_root.add_child(_buff_panel)

	_buff_lbl = Label.new()
	_buff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buff_lbl.add_theme_font_size_override("font_size", 13)
	_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_buff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_panel.add_child(_buff_lbl)

	# Power Meter & Controls Hint Panel
	var power_panel := PanelContainer.new()
	power_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	power_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.88), Color(1, 1, 1, 0.15), 10, 1))
	bot_hbox.add_child(power_panel)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 6)
	power_panel.add_child(pv)

	var ph := HBoxContainer.new()
	pv.add_child(ph)
	var plbl := Label.new()
	plbl.text = "СИЛА УДАРА"
	plbl.add_theme_font_size_override("font_size", 12)
	plbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	ph.add_child(plbl)

	_power_val_lbl = Label.new()
	_power_val_lbl.text = "0%"
	_power_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_power_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_power_val_lbl.add_theme_font_size_override("font_size", 13)
	_power_val_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	ph.add_child(_power_val_lbl)

	_power_bar = ProgressBar.new()
	_power_bar.min_value = 0.0
	_power_bar.max_value = 100.0
	_power_bar.value = 0.0
	_power_bar.show_percentage = false
	_power_bar.custom_minimum_size = Vector2(220, 18)
	var pb_bg := _make_panel_style(Color(0.12, 0.14, 0.16), Color(1, 1, 1, 0.15), 6, 1)
	var pb_fill := _make_panel_style(Color(0.22, 0.82, 0.42), Color(0, 0, 0, 0), 6, 0)
	_power_bar.add_theme_stylebox_override("background", pb_bg)
	_power_bar.add_theme_stylebox_override("fill", pb_fill)
	pv.add_child(_power_bar)

	_hint_lbl = Label.new()
	_hint_lbl.text = "WASD: ходить вокруг стола | E / ЛКМ: к удару | Зажать ЛКМ назад (или Пробел): удар | Стрелки: винт | Tab: курсор"
	_hint_lbl.add_theme_font_size_override("font_size", 11)
	_hint_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.85))
	pv.add_child(_hint_lbl)

	# --- CENTER CROSSHAIR & 3D ACTION PROMPT (For First-Person Walk Mode) ---
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.visible = false
	_hud_root.add_child(_crosshair)

	_crosshair_dot = ColorRect.new()
	_crosshair_dot.color = Color(1.0, 0.96, 0.82, 0.88)
	_crosshair_dot.size = Vector2(6, 6)
	_crosshair_dot.position = Vector2(-3, -3)
	_crosshair_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.add_child(_crosshair_dot)

	_action_prompt_panel = PanelContainer.new()
	_action_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_action_prompt_panel.offset_bottom = -114
	_action_prompt_panel.offset_top = -148
	_action_prompt_panel.offset_left = -250
	_action_prompt_panel.offset_right = 250
	_action_prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.84), Color(0.95, 0.80, 0.30, 0.65), 10, 1))
	_action_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_prompt_panel.visible = false
	_hud_root.add_child(_action_prompt_panel)

	_action_prompt_lbl = Label.new()
	_action_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_prompt_lbl.add_theme_font_size_override("font_size", 14)
	_action_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.65))
	_action_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action_prompt_panel.add_child(_action_prompt_lbl)

	# --- RIGHT-SIDE PRO VERTICAL POWER GAUGE (Clear shot strength + m/s + multiplier!) ---
	_power_gauge_panel = PanelContainer.new()
	_power_gauge_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_power_gauge_panel.offset_left = -122
	_power_gauge_panel.offset_right = -16
	_power_gauge_panel.offset_top = -195
	_power_gauge_panel.offset_bottom = 175
	_power_gauge_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.11, 0.90), Color(0.95, 0.80, 0.30, 0.55), 14, 2))
	_power_gauge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_gauge_panel.visible = false
	_hud_root.add_child(_power_gauge_panel)

	var pg_v := VBoxContainer.new()
	pg_v.alignment = BoxContainer.ALIGNMENT_CENTER
	pg_v.add_theme_constant_override("separation", 4)
	pg_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_gauge_panel.add_child(pg_v)

	var pg_hdr := Label.new()
	pg_hdr.text = "СИЛА"
	pg_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pg_hdr.add_theme_font_size_override("font_size", 12)
	pg_hdr.add_theme_color_override("font_color", Color(0.96, 0.84, 0.42))
	pg_v.add_child(pg_hdr)

	_power_gauge_pct_lbl = Label.new()
	_power_gauge_pct_lbl.text = "0%"
	_power_gauge_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_gauge_pct_lbl.add_theme_font_size_override("font_size", 22)
	_power_gauge_pct_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	pg_v.add_child(_power_gauge_pct_lbl)

	var pg_center := CenterContainer.new()
	pg_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg_v.add_child(pg_center)

	_power_gauge_widget = PowerGaugeWidget.new()
	pg_center.add_child(_power_gauge_widget)

	_power_gauge_spd_lbl = Label.new()
	_power_gauge_spd_lbl.text = "0.0 м/с"
	_power_gauge_spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_gauge_spd_lbl.add_theme_font_size_override("font_size", 12)
	_power_gauge_spd_lbl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.96))
	pg_v.add_child(_power_gauge_spd_lbl)

	_power_gauge_tier_lbl = Label.new()
	_power_gauge_tier_lbl.text = "ГОТОВ"
	_power_gauge_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_gauge_tier_lbl.add_theme_font_size_override("font_size", 11)
	_power_gauge_tier_lbl.add_theme_color_override("font_color", Color(0.65, 0.88, 0.72))
	pg_v.add_child(_power_gauge_tier_lbl)

	_power_gauge_mult_lbl = Label.new()
	_power_gauge_mult_lbl.text = ""
	_power_gauge_mult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_gauge_mult_lbl.add_theme_font_size_override("font_size", 12)
	_power_gauge_mult_lbl.add_theme_color_override("font_color", Color(1.0, 0.65, 0.22))
	_power_gauge_mult_lbl.visible = false
	pg_v.add_child(_power_gauge_mult_lbl)

	# Action Buttons Panel (Upgrades, Camera, Felt, Sound, Rules, Menu)
	var act_panel := PanelContainer.new()
	act_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.11, 0.88), Color(1, 1, 1, 0.15), 10, 1))
	bot_hbox.add_child(act_panel)

	var act_h := HBoxContainer.new()
	act_h.add_theme_constant_override("separation", 8)
	act_panel.add_child(act_h)

	_upgrades_btn = Button.new()
	_upgrades_btn.text = "Улучшения [U]"
	_style_button(_upgrades_btn, Color(0.36, 0.18, 0.06, 0.96), Color(1.0, 0.82, 0.25))
	_upgrades_btn.pressed.connect(func(): toggle_upgrades())
	_upgrades_btn.visible = false
	act_h.add_child(_upgrades_btn)

	_cam_btn = Button.new()
	_cam_btn.text = "Режим: Ходьба 3D [C]"
	_style_button(_cam_btn)
	_cam_btn.pressed.connect(func(): camera_cycle_requested.emit())
	act_h.add_child(_cam_btn)

	_felt_btn = Button.new()
	_felt_btn.text = "Сукно"
	_style_button(_felt_btn)
	_felt_btn.pressed.connect(func(): felt_cycle_requested.emit())
	act_h.add_child(_felt_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "Звук: ВКЛ"
	_style_button(_mute_btn)
	_mute_btn.pressed.connect(_on_mute_pressed)
	act_h.add_child(_mute_btn)

	var rules_btn := Button.new()
	rules_btn.text = "Правила [H]"
	_style_button(rules_btn)
	rules_btn.pressed.connect(func(): toggle_rules())
	act_h.add_child(rules_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Пауза [Esc]"
	_style_button(menu_btn, Color(0.24, 0.14, 0.14, 0.92))
	menu_btn.pressed.connect(func(): toggle_pause())
	act_h.add_child(menu_btn)

func _build_start_menu() -> void:
	_menu_overlay = ColorRect.new()
	_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.color = Color(0.03, 0.05, 0.06, 0.78)
	add_child(_menu_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.11, 0.12, 0.96), Color(0.88, 0.72, 0.28, 0.85), 16, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var title := Label.new()
	title.text = "AMERICAN 8-BALL POOL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	v.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Официальные правила WPA • 3D физика вращения и винта • Стол 9 футов"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.76, 0.86, 0.84))
	v.add_child(subtitle)

	var sep1 := HSeparator.new()
	v.add_child(sep1)

	# Game Mode
	var mode_lbl := Label.new()
	mode_lbl.text = "РЕЖИМ ИГРЫ"
	mode_lbl.add_theme_font_size_override("font_size", 13)
	mode_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	v.add_child(mode_lbl)

	var mode_grid := GridContainer.new()
	mode_grid.columns = 2
	mode_grid.add_theme_constant_override("h_separation", 10)
	mode_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(mode_grid)

	_mode_btn_ai = Button.new()
	_mode_btn_ai.text = "Классика vs ИИ"
	_mode_btn_ai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn_ai.custom_minimum_size = Vector2(0, 42)
	_mode_btn_ai.pressed.connect(func(): _select_mode(PoolConstants.GameMode.CLASSIC_AI))
	mode_grid.add_child(_mode_btn_ai)

	_mode_btn_2p = Button.new()
	_mode_btn_2p.text = "2 Игрока (ПК)"
	_mode_btn_2p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn_2p.custom_minimum_size = Vector2(0, 42)
	_mode_btn_2p.pressed.connect(func(): _select_mode(PoolConstants.GameMode.CLASSIC_2P))
	mode_grid.add_child(_mode_btn_2p)

	_mode_btn_brawl = Button.new()
	_mode_btn_brawl.text = "Драка киями vs ИИ!"
	_mode_btn_brawl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn_brawl.custom_minimum_size = Vector2(0, 42)
	_mode_btn_brawl.pressed.connect(func(): _select_mode(PoolConstants.GameMode.BRAWL_AI))
	mode_grid.add_child(_mode_btn_brawl)

	_mode_btn_lan = Button.new()
	_mode_btn_lan.text = "По локальной сети (LAN)"
	_mode_btn_lan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn_lan.custom_minimum_size = Vector2(0, 42)
	_mode_btn_lan.pressed.connect(func(): _select_mode(PoolConstants.GameMode.LAN))
	mode_grid.add_child(_mode_btn_lan)

	_mode_btn_tiger = Button.new()
	_mode_btn_tiger.text = "Китайский бильярд с тигром и улучшениями!"
	_mode_btn_tiger.custom_minimum_size = Vector2(0, 44)
	_mode_btn_tiger.add_theme_font_size_override("font_size", 15)
	_mode_btn_tiger.pressed.connect(func(): _select_mode(PoolConstants.GameMode.CHINESE_TIGER_AI))
	v.add_child(_mode_btn_tiger)

	# AI Difficulty
	var diff_lbl := Label.new()
	diff_lbl.text = "СЛОЖНОСТЬ ИИ"
	diff_lbl.add_theme_font_size_override("font_size", 13)
	diff_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	v.add_child(diff_lbl)

	_diff_box = HBoxContainer.new()
	_diff_box.add_theme_constant_override("separation", 10)
	v.add_child(_diff_box)

	var diff_names := ["Новичок", "Любитель", "Профи"]
	for i in range(3):
		var b := Button.new()
		b.text = diff_names[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		var idx := i
		b.pressed.connect(func(): _select_diff(idx))
		_diff_box.add_child(b)
		_diff_btns.append(b)

	# Felt Color
	var felt_lbl := Label.new()
	felt_lbl.text = "ЦВЕТ СУКНА СТОЛА"
	felt_lbl.add_theme_font_size_override("font_size", 13)
	felt_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	v.add_child(felt_lbl)

	var felt_h := HBoxContainer.new()
	felt_h.add_theme_constant_override("separation", 10)
	v.add_child(felt_h)

	var felt_names := ["Классический зелёный", "Турнирный синий", "Королевский бордо"]
	for i in range(3):
		var fb := Button.new()
		fb.text = felt_names[i]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 38)
		var idx := i
		fb.pressed.connect(func(): _select_felt(idx))
		felt_h.add_child(fb)
		_felt_menu_btns.append(fb)

	var sep2 := HSeparator.new()
	v.add_child(sep2)

	_start_btn = Button.new()
	_start_btn.text = "НАЧАТЬ ПАРТИЮ"
	_start_btn.custom_minimum_size = Vector2(0, 50)
	_start_btn.add_theme_font_size_override("font_size", 19)
	_style_button(_start_btn, Color(0.11, 0.46, 0.25, 0.98), Color(1.0, 0.88, 0.40))
	_start_btn.pressed.connect(func():
		if _selected_mode == PoolConstants.GameMode.LAN:
			show_lan_lobby(true)
			lan_lobby_opened.emit(_selected_felt)
		else:
			show_menu(false)
			start_game_requested.emit(_selected_mode, _selected_diff, _selected_felt)
	)
	v.add_child(_start_btn)

	var bottom_menu_h := HBoxContainer.new()
	bottom_menu_h.add_theme_constant_override("separation", 10)
	v.add_child(bottom_menu_h)

	var rules_menu_btn := Button.new()
	rules_menu_btn.text = "Правила и управление"
	rules_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_menu_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(rules_menu_btn)
	rules_menu_btn.pressed.connect(func(): toggle_rules())
	bottom_menu_h.add_child(rules_menu_btn)

	var quit_menu_btn := Button.new()
	quit_menu_btn.text = "Выйти из игры"
	quit_menu_btn.custom_minimum_size = Vector2(170, 38)
	_style_button(quit_menu_btn, Color(0.36, 0.12, 0.12, 0.95), Color(1.0, 0.48, 0.44))
	quit_menu_btn.pressed.connect(func(): quit_game_requested.emit())
	bottom_menu_h.add_child(quit_menu_btn)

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
	var sel_col := Color(0.14, 0.42, 0.28, 0.96)
	var brawl_sel := Color(0.62, 0.16, 0.14, 0.98)
	var lan_sel := Color(0.12, 0.36, 0.56, 0.98)
	var tiger_sel := Color(0.72, 0.28, 0.06, 0.98)
	var def_col := Color(0.14, 0.18, 0.22, 0.92)
	_style_button(_mode_btn_ai, sel_col if _selected_mode == PoolConstants.GameMode.CLASSIC_AI else def_col)
	_style_button(_mode_btn_2p, sel_col if _selected_mode == PoolConstants.GameMode.CLASSIC_2P else def_col)
	_style_button(_mode_btn_brawl, brawl_sel if _selected_mode == PoolConstants.GameMode.BRAWL_AI else Color(0.28, 0.13, 0.13, 0.92), Color(1.0, 0.55, 0.25))
	_style_button(_mode_btn_lan, lan_sel if _selected_mode == PoolConstants.GameMode.LAN else Color(0.11, 0.20, 0.28, 0.92), Color(0.45, 0.85, 1.0))
	_style_button(_mode_btn_tiger, tiger_sel if _selected_mode == PoolConstants.GameMode.CHINESE_TIGER_AI else Color(0.32, 0.16, 0.06, 0.94), Color(1.0, 0.80, 0.25))
	if _start_btn:
		if _selected_mode == PoolConstants.GameMode.LAN:
			_start_btn.text = "ОТКРЫТЬ ЛОББИ LAN"
			_style_button(_start_btn, Color(0.11, 0.38, 0.58, 0.98), Color(0.55, 0.90, 1.0))
		elif _selected_mode == PoolConstants.GameMode.CHINESE_TIGER_AI:
			_start_btn.text = "НАЧАТЬ КИТАЙСКИЙ БИЛЬЯРД"
			_style_button(_start_btn, Color(0.74, 0.24, 0.08, 0.98), Color(1.0, 0.86, 0.32))
		else:
			_start_btn.text = "НАЧАТЬ ПАРТИЮ"
			_style_button(_start_btn, Color(0.11, 0.46, 0.25, 0.98), Color(1.0, 0.88, 0.40))
	var uses_ai: bool = (
		_selected_mode == PoolConstants.GameMode.CLASSIC_AI
		or _selected_mode == PoolConstants.GameMode.BRAWL_AI
		or _selected_mode == PoolConstants.GameMode.CHINESE_TIGER_AI
	)
	_diff_box.modulate.a = 1.0 if uses_ai else 0.4
	for i in range(_diff_btns.size()):
		_diff_btns[i].disabled = not uses_ai
		_style_button(_diff_btns[i], sel_col if i == _selected_diff else def_col)
	for i in range(_felt_menu_btns.size()):
		_style_button(_felt_menu_btns[i], sel_col if i == _selected_felt else def_col)

func _select_lan_submode(submode: int) -> void:
	_selected_lan_submode = submode
	_refresh_lan_submode_buttons()

func _refresh_lan_submode_buttons() -> void:
	var cols := [
		Color(0.14, 0.42, 0.28, 0.96),
		Color(0.62, 0.16, 0.14, 0.98),
		Color(0.72, 0.28, 0.06, 0.98),
	]
	var def_col := Color(0.14, 0.18, 0.22, 0.92)
	for i in range(_lan_submode_btns.size()):
		_style_button(_lan_submode_btns[i], cols[i] if i == _selected_lan_submode else def_col, Color(1.0, 0.86, 0.35))

func _style_line_edit(le: LineEdit) -> void:
	var normal := _make_panel_style(Color(0.05, 0.08, 0.10, 0.95), Color(1, 1, 1, 0.22), 8, 1)
	var focus := _make_panel_style(Color(0.06, 0.10, 0.13, 0.98), Color(0.45, 0.85, 1.0, 0.9), 8, 2)
	le.add_theme_stylebox_override("normal", normal)
	le.add_theme_stylebox_override("focus", focus)
	le.add_theme_stylebox_override("read_only", normal)
	le.add_theme_color_override("font_color", Color(0.95, 0.97, 0.99))
	le.add_theme_color_override("font_placeholder_color", Color(0.52, 0.60, 0.66))

func _build_lan_lobby_modal() -> void:
	_lan_overlay = ColorRect.new()
	_lan_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lan_overlay.color = Color(0.02, 0.04, 0.06, 0.84)
	_lan_overlay.visible = false
	add_child(_lan_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lan_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.10, 0.13, 0.98), Color(0.45, 0.82, 1.0, 0.85), 16, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := Label.new()
	title.text = "ИГРА ПО ЛОКАЛЬНОЙ СЕТИ (LAN)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Играйте с другом по Wi-Fi, локальной сети или на одном ПК (127.0.0.1)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.75, 0.85, 0.90))
	v.add_child(sub)

	v.add_child(HSeparator.new())

	# Player name row
	var name_h := HBoxContainer.new()
	name_h.add_theme_constant_override("separation", 10)
	v.add_child(name_h)

	var name_lbl := Label.new()
	name_lbl.text = "ВАШЕ ИМЯ:"
	name_lbl.custom_minimum_size = Vector2(110, 0)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	name_h.add_child(name_lbl)

	var default_user: String = OS.get_environment("USERNAME").strip_edges()
	if default_user.is_empty():
		default_user = "Игрок"
	_lan_name_edit = LineEdit.new()
	_lan_name_edit.text = default_user.left(18)
	_lan_name_edit.max_length = 18
	_lan_name_edit.placeholder_text = "Введите имя игрока"
	_lan_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_name_edit.custom_minimum_size = Vector2(0, 36)
	_style_line_edit(_lan_name_edit)
	name_h.add_child(_lan_name_edit)

	# --- HOST WAITING PANEL ---
	_lan_waiting_box = VBoxContainer.new()
	_lan_waiting_box.add_theme_constant_override("separation", 10)
	_lan_waiting_box.visible = false
	v.add_child(_lan_waiting_box)

	var wait_panel := PanelContainer.new()
	wait_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.16, 0.18, 0.95), Color(0.32, 0.88, 0.62, 0.8), 12, 2))
	_lan_waiting_box.add_child(wait_panel)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 8)
	wait_panel.add_child(wv)

	var wt := Label.new()
	wt.text = "СЕРВЕР ЗАПУЩЕН — ОЖИДАНИЕ СОПЕРНИКА..."
	wt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wt.add_theme_font_size_override("font_size", 16)
	wt.add_theme_color_override("font_color", Color(0.45, 0.98, 0.68))
	wv.add_child(wt)

	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 8)
	wv.add_child(ip_row)

	var ip_lbl := Label.new()
	ip_lbl.text = "Ваш IP в сети:"
	ip_lbl.add_theme_font_size_override("font_size", 13)
	ip_row.add_child(ip_lbl)

	_lan_ip_display = LineEdit.new()
	_lan_ip_display.editable = false
	_lan_ip_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_ip_display.custom_minimum_size = Vector2(0, 34)
	_style_line_edit(_lan_ip_display)
	ip_row.add_child(_lan_ip_display)

	var copy_btn := Button.new()
	copy_btn.text = "Копировать IP"
	copy_btn.custom_minimum_size = Vector2(125, 34)
	_style_button(copy_btn, Color(0.14, 0.34, 0.44, 0.96))
	copy_btn.pressed.connect(func():
		var first_ip: String = _lan_host_ips[0] if not _lan_host_ips.is_empty() else "127.0.0.1"
		DisplayServer.clipboard_set(first_ip)
		set_lan_status("IP скопирован в буфер обмена: " + first_ip, false)
	)
	ip_row.add_child(copy_btn)

	_lan_waiting_port_lbl = Label.new()
	_lan_waiting_port_lbl.text = "Порт: 45454"
	_lan_waiting_port_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lan_waiting_port_lbl.add_theme_font_size_override("font_size", 13)
	_lan_waiting_port_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 0.96))
	wv.add_child(_lan_waiting_port_lbl)

	var wait_hint := Label.new()
	wait_hint.text = "Второй игрок в этой же Wi-Fi / LAN сети увидит ваш стол автоматически в списке, либо может подключиться по этому IP и порту."
	wait_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	wait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_hint.add_theme_font_size_override("font_size", 12)
	wait_hint.add_theme_color_override("font_color", Color(0.72, 0.84, 0.86))
	wv.add_child(wait_hint)

	var cancel_host_btn := Button.new()
	cancel_host_btn.text = "Отменить ожидание"
	cancel_host_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(cancel_host_btn, Color(0.36, 0.14, 0.14, 0.95), Color(1.0, 0.50, 0.45))
	cancel_host_btn.pressed.connect(func():
		lan_cancel_host_requested.emit()
	)
	_lan_waiting_box.add_child(cancel_host_btn)

	# --- MAIN LOBBY CONTROLS (Host + Discover + Direct Join) ---
	_lan_controls_box = VBoxContainer.new()
	_lan_controls_box.add_theme_constant_override("separation", 12)
	v.add_child(_lan_controls_box)

	# 1. Host Game Box (with LAN Game Mode Selector!)
	var host_panel := PanelContainer.new()
	host_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.14, 0.92), Color(1, 1, 1, 0.14), 10, 1))
	_lan_controls_box.add_child(host_panel)

	var host_v := VBoxContainer.new()
	host_v.add_theme_constant_override("separation", 8)
	host_panel.add_child(host_v)

	var lan_mode_lbl := Label.new()
	lan_mode_lbl.text = "РЕЖИМ ИГРЫ ПРИ СОЗДАНИИ СЕРВЕРА (ХОСТ):"
	lan_mode_lbl.add_theme_font_size_override("font_size", 12)
	lan_mode_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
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
	host_h.add_theme_constant_override("separation", 10)
	host_v.add_child(host_h)

	var hp_lbl := Label.new()
	hp_lbl.text = "Порт:"
	hp_lbl.add_theme_font_size_override("font_size", 13)
	host_h.add_child(hp_lbl)

	_lan_host_port_edit = LineEdit.new()
	_lan_host_port_edit.text = str(PoolConstants.LAN_DEFAULT_PORT)
	_lan_host_port_edit.custom_minimum_size = Vector2(86, 38)
	_style_line_edit(_lan_host_port_edit)
	host_h.add_child(_lan_host_port_edit)

	var host_btn := Button.new()
	host_btn.text = "Создать игру (Хост)"
	host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_btn.custom_minimum_size = Vector2(0, 40)
	host_btn.add_theme_font_size_override("font_size", 15)
	_style_button(host_btn, Color(0.11, 0.46, 0.25, 0.98), Color(1.0, 0.88, 0.40))
	host_btn.pressed.connect(func():
		var p: int = int(_lan_host_port_edit.text.to_int())
		if p < 1024 or p > 65535:
			p = PoolConstants.LAN_DEFAULT_PORT
		lan_host_requested.emit(_lan_name_edit.text, p, _selected_felt, _selected_lan_submode)
	)
	host_h.add_child(host_btn)

	# 2. Auto-Discovered LAN Servers Box
	var disc_hdr := HBoxContainer.new()
	_lan_controls_box.add_child(disc_hdr)

	var disc_lbl := Label.new()
	disc_lbl.text = "НАЙДЕННЫЕ ИГРЫ В ЛОКАЛЬНОЙ СЕТИ"
	disc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disc_lbl.add_theme_font_size_override("font_size", 13)
	disc_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	disc_hdr.add_child(disc_lbl)

	var refresh_btn := Button.new()
	refresh_btn.text = "Обновить"
	refresh_btn.custom_minimum_size = Vector2(96, 28)
	_style_button(refresh_btn)
	refresh_btn.pressed.connect(func(): lan_refresh_requested.emit())
	disc_hdr.add_child(refresh_btn)

	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.07, 0.09, 0.95), Color(1, 1, 1, 0.12), 10, 1))
	_lan_controls_box.add_child(list_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 118)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)

	_lan_servers_vbox = VBoxContainer.new()
	_lan_servers_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_servers_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_lan_servers_vbox)

	# 3. Direct IP Connect Row
	var direct_lbl := Label.new()
	direct_lbl.text = "ПРЯМОЕ ПОДКЛЮЧЕНИЕ ПО IP"
	direct_lbl.add_theme_font_size_override("font_size", 13)
	direct_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.40))
	_lan_controls_box.add_child(direct_lbl)

	var join_h := HBoxContainer.new()
	join_h.add_theme_constant_override("separation", 8)
	_lan_controls_box.add_child(join_h)

	_lan_join_ip_edit = LineEdit.new()
	_lan_join_ip_edit.text = "127.0.0.1"
	_lan_join_ip_edit.placeholder_text = "IP (напр. 192.168.1.10)"
	_lan_join_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_join_ip_edit.custom_minimum_size = Vector2(0, 38)
	_style_line_edit(_lan_join_ip_edit)
	join_h.add_child(_lan_join_ip_edit)

	_lan_join_port_edit = LineEdit.new()
	_lan_join_port_edit.text = str(PoolConstants.LAN_DEFAULT_PORT)
	_lan_join_port_edit.custom_minimum_size = Vector2(82, 38)
	_style_line_edit(_lan_join_port_edit)
	join_h.add_child(_lan_join_port_edit)

	var join_btn := Button.new()
	join_btn.text = "Подключиться"
	join_btn.custom_minimum_size = Vector2(150, 38)
	_style_button(join_btn, Color(0.11, 0.38, 0.58, 0.98), Color(0.55, 0.90, 1.0))
	join_btn.pressed.connect(func():
		var p: int = int(_lan_join_port_edit.text.to_int())
		if p < 1024 or p > 65535:
			p = PoolConstants.LAN_DEFAULT_PORT
		set_lan_status("Подключение к %s:%d..." % [_lan_join_ip_edit.text.strip_edges(), p], false)
		lan_join_requested.emit(_lan_join_ip_edit.text, p, _lan_name_edit.text)
	)
	join_h.add_child(join_btn)

	# Status Label
	_lan_status_lbl = Label.new()
	_lan_status_lbl.text = ""
	_lan_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lan_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lan_status_lbl.add_theme_font_size_override("font_size", 13)
	_lan_status_lbl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.94))
	v.add_child(_lan_status_lbl)

	var back_btn := Button.new()
	back_btn.text = "Назад в главное меню"
	back_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(back_btn)
	back_btn.pressed.connect(func():
		show_lan_lobby(false)
		lan_lobby_closed.emit()
	)
	v.add_child(back_btn)

	update_lan_servers([])

func _build_pause_modal() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.04, 0.05, 0.78)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.11, 0.13, 0.98), Color(0.90, 0.74, 0.28, 0.90), 16, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	v.add_child(title)

	_pause_sub_lbl = Label.new()
	_pause_sub_lbl.text = "American 8-Ball Pool"
	_pause_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_sub_lbl.add_theme_font_size_override("font_size", 13)
	_pause_sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.88))
	v.add_child(_pause_sub_lbl)

	v.add_child(HSeparator.new())

	var resume_btn := Button.new()
	resume_btn.text = "Продолжить игру"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	resume_btn.add_theme_font_size_override("font_size", 16)
	_style_button(resume_btn, Color(0.11, 0.45, 0.25, 0.98), Color(1.0, 0.88, 0.40))
	resume_btn.pressed.connect(func(): _pause_overlay.visible = false)
	v.add_child(resume_btn)

	var rules_btn := Button.new()
	rules_btn.text = "Правила и управление"
	rules_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(rules_btn)
	rules_btn.pressed.connect(func(): toggle_rules())
	v.add_child(rules_btn)

	_pause_menu_btn = Button.new()
	_pause_menu_btn.text = "В главное меню"
	_pause_menu_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(_pause_menu_btn, Color(0.18, 0.22, 0.28, 0.95))
	_pause_menu_btn.pressed.connect(func():
		_pause_overlay.visible = false
		return_to_menu_requested.emit()
	)
	v.add_child(_pause_menu_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Выйти из игры"
	quit_btn.custom_minimum_size = Vector2(0, 42)
	_style_button(quit_btn, Color(0.38, 0.12, 0.12, 0.96), Color(1.0, 0.48, 0.44))
	quit_btn.pressed.connect(func(): quit_game_requested.emit())
	v.add_child(quit_btn)

func _build_rules_modal() -> void:
	_rules_overlay = ColorRect.new()
	_rules_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_overlay.color = Color(0.02, 0.04, 0.05, 0.82)
	_rules_overlay.visible = false
	add_child(_rules_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rules_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 520)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.10, 0.12, 0.98), Color(0.88, 0.72, 0.28, 0.9), 14, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПРАВИЛА АМЕРИКАНСКОГО БИЛЬЯРДА (WPA 8-BALL)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	v.add_child(title)

	var rt := RichTextLabel.new()
	rt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rt.bbcode_enabled = true
	rt.text = """[b][color=#f4d35e]1. Цель и шары[/color][/b]
На столе 16 шаров: белый биток, [b]Сплошные (1–7)[/b], [b]Полосатые (9–15)[/b] и чёрная [b]8-ка[/b].
Нужно забить все 7 шаров своей группы, а затем чисто забить 8-ку в [b]заказанную лузу[/b].

[b][color=#f4d35e]2. Разбой пирамиды[/color][/b]
• Биток устанавливается за линией дома (левая четверть стола).
• Для правильного разбоя необходимо забить прицельный шар либо довести до бортов минимум [b]4 прицельных шара[/b].
• После разбоя [b]стол всегда остаётся открытым[/b] — группы на разбое не закрепляются!
• Если с разбоя забита 8-ка — это не фол: можно выставить 8-ку на заднюю отметку или перебить.
• Если биток упал в лузу на разбое, соперник получает [b]биток с руки за линией дома[/b].

[b][color=#f4d35e]3. Открытый стол и выбор групп[/color][/b]
Пока стол открыт, можно бить первым по любому шару (кроме 8-ки — удар первым в 8-ку является фолом!). Первый чисто забитый шар закрепляет группу (сплошные или полосатые).

[b][color=#f4d35e]4. Фолы (Биток с руки)[/color][/b]
• Биток упал в лузу (скрэтч) или не коснулся ни одного шара.
• Первое касание по чужому шару или по 8-ке раньше времени.
• После касания ни один шар не забит и ни один шар не коснулся борта.
При фоле ход переходит сопернику, и он ставит биток [b]в любое место стола[/b].

[b][color=#f4d35e]5. Удар по 8-ке (Победа / Поражение)[/color][/b]
• Перед ударом по 8-ке обязательно [b]кликните по лузе[/b] (или нажмите клавиши 1–6), чтобы заказать её.
• Забитие 8-ки раньше времени, в незаказанную лузу или с фолом (например, вместе с битком) = [b]мгновенное поражение[/b].

[b][color=#f4d35e]6. Управление (3D от первого лица)[/color][/b]
• [b]W / A / S / D[/b] + [b]Мышь[/b] — ходить вокруг стола. [b]Shift[/b] — [b]Спринт[/b]! [b]Пробел[/b] (при ходьбе) — [b]Прыжок[/b]!
• [b]X[/b] (или кнопка «Мел») — [b]натереть кий мелком[/b]! Без мела при сильном винте возможен кикс (соскальзывание наклейки).
• [b]E[/b] или [b]ЛКМ[/b] — наклониться к битку в стойку для удара (по направлению вашего взгляда!).
• В стойке: [b]Мышь влево/вправо[/b] — точный прицел ([b]Shift[/b] — микро-прицел), [b]Мышь вверх/вниз[/b] или [b]Колёсико[/b] — высота обзора.
• [b]Зажать ЛКМ и потянуть мышь назад → отпустить[/b] (или [b]Пробел[/b] в стойке) — удар. [b]ПКМ[/b] — отмена удара / встать.
• [b]Стрелки[/b] (или виджет винта) — накат / оттяжка / боковой винт ([b]Backspace[/b] — сброс).
• [b]1–6[/b] (или [b]Q[/b] глядя на лузу) — заказ лузы для 8-ки. [b]Tab[/b] — курсор. [b]C[/b] — камера (Ходьба 3D / Орбита 3D).

[b][color=#ff7b54]7. Режим «Драка киями» (Барный хаос — ИИ и LAN PvP!)[/color][/b]
• [b]F[/b] (или [b]ЛКМ[/b] глядя на соперника) — удар кием! Оглушает соперника, сбивает прицел и сметает шары на столе. 2 быстрых удара валят с ног!
• [b]T[/b] — схватить бильярдный шар со стола в руку; повторно [b]T[/b] (или [b]ЛКМ[/b]) — [b]швырнуть шар[/b] прямо в соперника (нокдаун!) или в пирамиду!
• [b]G[/b] — бросить синий мелок.
• [b]ПКМ[/b] (удерживать при ходьбе) — блок и парирование кием! Отбивает удары и [b]отражает летящие шары обратно[/b]!

[b][color=#ffb833]8. Режим «Китайский бильярд с тигром и улучшениями»[/color][/b]
• Вокруг стола бродит [b]Императорский Тигр[/b] среди светящихся китайских фонарей! Он периодически рычит и может ударить лапой по борту.
• Подойдите к тигру и нажмите [b]V[/b], чтобы [b]погладить тигра[/b] — он замурчит и даст вам случайное мощное улучшение!
• На сукне появляются золотые [b]Сферы Ци[/b] — пробейте по ним битком или шаром, чтобы получить одно из 5 улучшений:
  — [b]Огонь Дракона[/b] (+35% к силе удара), [b]Нефритовый прицел[/b] (удлинённая линия прицела), [b]Магнит луз[/b] (лузы притягивают шары), [b]Двойной ход Ци[/b] (промах без фола сохраняет ход), [b]Ледяной щит битка[/b] (спасает биток от падения в лузу!).

[b][color=#5ecbff]9. Игра по локальной сети (LAN) и выход[/color][/b]
• В главном меню выберите [b]«По локальной сети (LAN)»[/b] → [b]«Открыть лобби LAN»[/b].
• Хост выбирает режим ([b]Классика 8-Ball[/b], [b]Драка киями PvP[/b] или [b]Китайский с тигром[/b]) и запускает сервер.
• Второй игрок в той же Wi-Fi/LAN сети находит стол в списке или вводит IP хоста (порт [b]45454[/b]).
• Нажмите [b]Esc[/b], чтобы открыть меню паузы, вернуться в главное меню или выйти из игры."""
	v.add_child(rt)

	var close_btn := Button.new()
	close_btn.text = "Понятно — закрыть"
	close_btn.custom_minimum_size = Vector2(0, 40)
	_style_button(close_btn, Color(0.11, 0.42, 0.24, 0.96))
	close_btn.pressed.connect(func(): _rules_overlay.visible = false)
	v.add_child(close_btn)

func _build_upgrades_modal() -> void:
	_upgrades_overlay = ColorRect.new()
	_upgrades_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrades_overlay.color = Color(0.02, 0.04, 0.06, 0.82)
	_upgrades_overlay.visible = false
	add_child(_upgrades_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_upgrades_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 480)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.08, 0.11, 0.98), Color(1.0, 0.78, 0.24, 0.92), 16, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "ПОСТОЯННЫЕ УЛУЧШЕНИЯ ИГРОКОВ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	v.add_child(title)

	_upgrades_chaos_lbl = Label.new()
	_upgrades_chaos_lbl.text = "Все улучшения складываются и остаются навсегда на всю игру! Собирайте Сферы Ци и гладьте Тигра [V]."
	_upgrades_chaos_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrades_chaos_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_upgrades_chaos_lbl.add_theme_font_size_override("font_size", 12)
	_upgrades_chaos_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.94))
	v.add_child(_upgrades_chaos_lbl)

	v.add_child(HSeparator.new())

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	v.add_child(cols)

	# Player 1 column
	var p1_card := PanelContainer.new()
	p1_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.95), Color(1.0, 0.80, 0.28, 0.45), 10, 1))
	cols.add_child(p1_card)

	var p1_v := VBoxContainer.new()
	p1_v.add_theme_constant_override("separation", 6)
	p1_card.add_child(p1_v)

	_upgrades_p1_title = Label.new()
	_upgrades_p1_title.text = "ИГРОК 1"
	_upgrades_p1_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrades_p1_title.add_theme_font_size_override("font_size", 16)
	_upgrades_p1_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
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
	p2_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.95), Color(0.42, 0.80, 1.0, 0.45), 10, 1))
	cols.add_child(p2_card)

	var p2_v := VBoxContainer.new()
	p2_v.add_theme_constant_override("separation", 6)
	p2_card.add_child(p2_v)

	_upgrades_p2_title = Label.new()
	_upgrades_p2_title.text = "ИГРОК 2"
	_upgrades_p2_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrades_p2_title.add_theme_font_size_override("font_size", 16)
	_upgrades_p2_title.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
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
	close_upg.custom_minimum_size = Vector2(0, 40)
	_style_button(close_upg, Color(0.11, 0.44, 0.25, 0.96), Color(1.0, 0.88, 0.40))
	close_upg.pressed.connect(func(): _upgrades_overlay.visible = false)
	v.add_child(close_upg)

func _build_decision_modal() -> void:
	_decision_overlay = ColorRect.new()
	_decision_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_decision_overlay.color = Color(0.02, 0.04, 0.05, 0.72)
	_decision_overlay.visible = false
	add_child(_decision_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_decision_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.11, 0.13, 0.97), Color(0.95, 0.78, 0.25, 0.9), 14, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_decision_title = Label.new()
	_decision_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_decision_title.add_theme_font_size_override("font_size", 22)
	_decision_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	v.add_child(_decision_title)

	_decision_desc = Label.new()
	_decision_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_decision_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_decision_desc.add_theme_font_size_override("font_size", 14)
	v.add_child(_decision_desc)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)

	_decision_btn_a = Button.new()
	_decision_btn_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_decision_btn_a.custom_minimum_size = Vector2(0, 44)
	_style_button(_decision_btn_a, Color(0.12, 0.42, 0.25, 0.96))
	_decision_btn_a.pressed.connect(func():
		_decision_overlay.visible = false
		decision_chosen.emit(_decision_choice_a)
	)
	h.add_child(_decision_btn_a)

	_decision_btn_b = Button.new()
	_decision_btn_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_decision_btn_b.custom_minimum_size = Vector2(0, 44)
	_style_button(_decision_btn_b, Color(0.18, 0.24, 0.34, 0.96))
	_decision_btn_b.pressed.connect(func():
		_decision_overlay.visible = false
		decision_chosen.emit(_decision_choice_b)
	)
	h.add_child(_decision_btn_b)

func _build_gameover_modal() -> void:
	_gameover_overlay = ColorRect.new()
	_gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.color = Color(0.02, 0.04, 0.05, 0.76)
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.11, 0.13, 0.97), Color(0.95, 0.80, 0.30, 0.95), 16, 2))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	_gameover_title = Label.new()
	_gameover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover_title.add_theme_font_size_override("font_size", 26)
	_gameover_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	v.add_child(_gameover_title)

	_gameover_desc = Label.new()
	_gameover_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_gameover_desc.add_theme_font_size_override("font_size", 15)
	v.add_child(_gameover_desc)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)

	var again_btn := Button.new()
	again_btn.text = "Новая партия"
	again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again_btn.custom_minimum_size = Vector2(0, 44)
	_style_button(again_btn, Color(0.11, 0.45, 0.25, 0.98))
	again_btn.pressed.connect(func():
		_gameover_overlay.visible = false
		new_rack_requested.emit()
	)
	h.add_child(again_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Главное меню"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 44)
	_style_button(menu_btn)
	menu_btn.pressed.connect(func():
		_gameover_overlay.visible = false
		return_to_menu_requested.emit()
	)
	h.add_child(menu_btn)

	var quit_go_btn := Button.new()
	quit_go_btn.text = "Выйти из игры"
	quit_go_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(quit_go_btn, Color(0.36, 0.12, 0.12, 0.95), Color(1.0, 0.48, 0.44))
	quit_go_btn.pressed.connect(func(): quit_game_requested.emit())
	v.add_child(quit_go_btn)

# --- PUBLIC API ---

func show_menu(visible_flag: bool) -> void:
	_menu_overlay.visible = visible_flag
	if visible_flag:
		_pause_overlay.visible = false
		_upgrades_overlay.visible = false
		_decision_overlay.visible = false
		_gameover_overlay.visible = false
		_lan_overlay.visible = false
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
		_lan_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44) if is_error else Color(0.75, 0.94, 0.85))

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
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", Color(0.62, 0.72, 0.78))
		_lan_servers_vbox.add_child(empty_lbl)
		return

	for srv in servers:
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.14, 0.18, 0.95), Color(0.42, 0.78, 0.96, 0.45), 8, 1))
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
		title_l.add_theme_font_size_override("font_size", 14)
		title_l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
		info_v.add_child(title_l)

		var sub_l := Label.new()
		sub_l.text = "%s • Сукно: %s" % [mode_str, str(felt_cols["name"])]
		sub_l.add_theme_font_size_override("font_size", 11)
		sub_l.add_theme_color_override("font_color", Color(0.70, 0.82, 0.88))
		info_v.add_child(sub_l)

		var join_row_btn := Button.new()
		join_row_btn.text = "Войти"
		join_row_btn.custom_minimum_size = Vector2(96, 36)
		_style_button(join_row_btn, Color(0.11, 0.46, 0.25, 0.98), Color(1.0, 0.88, 0.40))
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

func is_any_modal_open() -> bool:
	return _menu_overlay.visible or _lan_overlay.visible or _pause_overlay.visible or _rules_overlay.visible or _upgrades_overlay.visible or _decision_overlay.visible or _gameover_overlay.visible

func toggle_rules() -> void:
	_rules_overlay.visible = not _rules_overlay.visible

func show_toast(title: String, subtitle: String, is_foul: bool = false, duration: float = 3.2) -> void:
	_toast_title.text = title
	_toast_sub.text = subtitle
	var border_col := Color(0.95, 0.28, 0.24, 0.95) if is_foul else Color(0.95, 0.78, 0.25, 0.90)
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.10, 0.94), border_col, 12, 2))
	_toast_title.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44) if is_foul else Color(1.0, 0.90, 0.45))
	_toast_panel.modulate.a = 1.0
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

	var g0 := rules.player_groups[0]
	var g1 := rules.player_groups[1]
	_p1_group_lbl.text = " • " + _group_name_ru(g0)
	_p2_group_lbl.text = _group_name_ru(g1) + " • "

	# Remaining balls tray (shows 8-ball when group cleared!)
	_p1_tray.set_balls(_get_tray_balls(physics, rules, 0))
	_p2_tray.set_balls(_get_tray_balls(physics, rules, 1))

	# Highlight active player border
	var active_sb := _make_panel_style(Color(0.08, 0.13, 0.14, 0.92), Color(0.96, 0.78, 0.26, 0.95), 10, 2)
	var idle_sb := _make_panel_style(Color(0.06, 0.09, 0.11, 0.76), Color(1, 1, 1, 0.14), 10, 1)
	_p1_panel.add_theme_stylebox_override("panel", active_sb if rules.current_player == 0 else idle_sb)
	_p2_panel.add_theme_stylebox_override("panel", active_sb if rules.current_player == 1 else idle_sb)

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

func _group_name_ru(grp: int) -> String:
	match grp:
		PoolConstants.BallGroup.SOLIDS: return "Сплошные (1–7)"
		PoolConstants.BallGroup.STRIPES: return "Полосатые (9–15)"
		_: return "Открытый стол"

func update_status(main_txt: String, sub_txt: String) -> void:
	_status_lbl.text = main_txt
	_sub_status_lbl.text = sub_txt

func set_power_gauge_visible(show_flag: bool) -> void:
	if _power_gauge_panel:
		_power_gauge_panel.visible = show_flag

func update_power(power_01: float, power_mult: float = 1.0) -> void:
	var p: float = clampf(power_01, 0.0, 1.0)
	var pct: int = int(round(p * 100.0))
	var speed_mps: float = 0.0
	if p > 0.01:
		var curved_p: float = pow(clampf(p, 0.02, 1.0), 1.32)
		speed_mps = lerpf(PoolConstants.MIN_SHOT_SPEED, PoolConstants.MAX_SHOT_SPEED, curved_p) * maxf(0.5, power_mult)

	_power_bar.value = float(pct)
	if power_mult > 1.02:
		_power_val_lbl.text = "%d%%  (%.1f м/с • ×%.2f)" % [pct, speed_mps, power_mult]
	else:
		_power_val_lbl.text = "%d%%  (%.1f м/с)" % [pct, speed_mps]

	# Shift fill bar color green -> gold -> crimson as power rises
	var col := Color(0.22, 0.82, 0.42).lerp(Color(0.98, 0.78, 0.18), clampf(p * 1.6, 0.0, 1.0))
	if p > 0.65:
		col = col.lerp(Color(0.95, 0.25, 0.18), (p - 0.65) / 0.35)
	_power_bar.add_theme_stylebox_override("fill", _make_panel_style(col, Color(0, 0, 0, 0), 6, 0))

	if _power_gauge_widget:
		_power_gauge_widget.power_01 = p
		_power_gauge_widget.power_mult = power_mult
	if _power_gauge_pct_lbl:
		_power_gauge_pct_lbl.text = "%d%%" % pct
		_power_gauge_pct_lbl.add_theme_color_override("font_color", col.lightened(0.28) if p > 0.02 else Color(0.88, 0.92, 0.95))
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
		_power_gauge_tier_lbl.add_theme_color_override("font_color", col.lightened(0.25) if p > 0.02 else Color(0.65, 0.84, 0.74))
	if _power_gauge_mult_lbl:
		_power_gauge_mult_lbl.visible = power_mult > 1.02
		if power_mult > 1.02:
			_power_gauge_mult_lbl.text = "МОЩЬ ×%.2f" % power_mult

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
				_buff_lbl.text = "ХАОС ТИГРА: " + chaos_text
				_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.25))
				_buff_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.04, 0.04, 0.94), Color(1.0, 0.35, 0.18, 0.95), 10, 2))
			else:
				var my_u: Dictionary = p1_upg if local_idx == 0 else p2_upg
				var tot: int = 0
				for k in my_u.keys():
					tot += int(my_u[k])
				if tot == 0:
					_buff_lbl.text = "КИТАЙСКИЙ ТИГР • Соберите Сферы Ци на столе или погладьте тигра [V]! • [U] улучшения"
					_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
				else:
					var pm: float = 1.45 + float(int(my_u.get(PoolConstants.TigerBuff.DRAGON_FIRE, 0))) * 0.30 + float(int(my_u.get(PoolConstants.TigerBuff.CHAOS_MULTIPLIER, 0))) * 0.25
					_buff_lbl.text = "ВАШИ УЛУЧШЕНИЯ: %d ур. (Сила ×%.2f) • Нажмите [U] для подробностей • [V] погладить тигра" % [tot, pm]
					_buff_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
				_buff_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.05, 0.04, 0.90), Color(1.0, 0.72, 0.22, 0.85), 10, 1))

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
	summary.text = "Сила: ×%.2f  •  Винт: ×%.2f  •  Магнит: ×%.2f" % [total_mult, 1.0 + float(spin_lvl) * 0.35, 1.0 + float(mag_lvl) * 0.45]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 11)
	summary.add_theme_color_override("font_color", Color(0.82, 0.92, 0.95))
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
		row_p.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.14, 0.95), col, 8, 1))
		container.add_child(row_p)

		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 2)
		row_p.add_child(rv)

		var rh := HBoxContainer.new()
		rv.add_child(rh)

		var nl := Label.new()
		nl.text = str(info["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 13)
		nl.add_theme_color_override("font_color", col.lightened(0.22))
		rh.add_child(nl)

		var ll := Label.new()
		ll.text = "Ур. %d" % lvl
		ll.add_theme_font_size_override("font_size", 13)
		ll.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		rh.add_child(ll)

		var dl := Label.new()
		dl.text = str(info["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.88))
		rv.add_child(dl)

	if not any_upg:
		var empty_l := Label.new()
		empty_l.text = "Пока нет улучшений.\nСобирайте Сферы Ци на столе или гладьте Тигра [V]!"
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		empty_l.custom_minimum_size = Vector2(0, 90)
		empty_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", Color(0.58, 0.68, 0.74))
		container.add_child(empty_l)

func update_camera_label(cam_mode: int) -> void:
	match cam_mode:
		PoolConstants.CameraMode.WALK_3D:
			_cam_btn.text = "Режим: Ходьба 3D [C]"
			_hint_lbl.text = "WASD: ходить | Shift: спринт | Пробел: прыжок | X: мел | E/ЛКМ: к удару | Esc: пауза"
		PoolConstants.CameraMode.ORBIT_3D:
			_cam_btn.text = "Режим: Орбита 3D [C]"
			_hint_lbl.text = "ПКМ + мышь (или WASD): камера | ЛКМ назад / Пробел: удар | X: мел | Колёсико: зум | Esc: пауза"

func update_chalk(chalk_01: float) -> void:
	var pct: int = int(round(clampf(chalk_01, 0.0, 1.0) * 100.0))
	if _chalk_bar:
		_chalk_bar.value = float(pct)
		var fill_col := Color(0.20, 0.66, 1.0)
		if chalk_01 < 0.25:
			fill_col = Color(0.96, 0.28, 0.22)
		elif chalk_01 < 0.55:
			fill_col = Color(0.96, 0.72, 0.22)
		_chalk_bar.add_theme_stylebox_override("fill", _make_panel_style(fill_col, Color(0, 0, 0, 0), 4, 0))
	if _chalk_btn:
		_chalk_btn.text = "Мел: %d%% [X]" % pct
		if chalk_01 < 0.25:
			_style_button(_chalk_btn, Color(0.45, 0.14, 0.12, 0.96), Color(1.0, 0.45, 0.35))
		else:
			_style_button(_chalk_btn, Color(0.10, 0.24, 0.42, 0.94), Color(0.45, 0.82, 1.0))

func update_tiger_buff(buff_id: int, visible_flag: bool) -> void:
	if not _buff_panel or not _buff_lbl:
		return
	_buff_panel.visible = visible_flag
	if not visible_flag:
		return
	if buff_id == PoolConstants.TigerBuff.NONE:
		_buff_lbl.text = "КИТАЙСКИЙ БИЛЬЯРД С ТИГРОМ • Соберите Сферу Ци на столе или погладьте тигра [V]!"
		_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
		_buff_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.05, 0.04, 0.90), Color(1.0, 0.72, 0.22, 0.85), 10, 1))
	else:
		var info := PoolConstants.get_tiger_buff_info(buff_id)
		var col: Color = info["color"]
		_buff_lbl.text = "УЛУЧШЕНИЕ: %s — %s" % [str(info["name"]).to_upper(), str(info["desc"])]
		_buff_lbl.add_theme_color_override("font_color", col.lightened(0.2))
		_buff_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.10, 0.94), col, 10, 2))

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
	_felt_btn.text = "Сукно: " + (cols["name"] as String).split(" ")[-1]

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
		_spin_info_lbl.text = "Центр (клапштос)\nПКМ — сброс"
	else:
		_spin_info_lbl.text = " + ".join(parts) + "\nПКМ — сброс"
	spin_changed.emit(val)

func _on_mute_pressed() -> void:
	_muted = not _muted
	_mute_btn.text = "Звук: ВЫКЛ" if _muted else "Звук: ВКЛ"
	mute_toggled.emit(_muted)
