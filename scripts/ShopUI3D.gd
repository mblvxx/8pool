class_name ShopUI3D
extends CanvasLayer

## Glassmorphism shop menu in the PoolHUD style. Shows catalog, prices,
## and player balance; wires directly into VapeShop3D + Economy.

signal item_purchased(item_id: String)
signal shop_ui_closed()
signal refill_requested(flavor_id: String)

const COL_GLASS_BG := Color(0.04, 0.06, 0.09, 0.80)
const COL_GLASS_DEEP := Color(0.03, 0.05, 0.08, 0.92)
const COL_GLASS_BORDER := Color(1.0, 1.0, 1.0, 0.13)
const COL_TEXT_PRI := Color(0.95, 0.97, 0.99)
const COL_TEXT_SEC := Color(0.64, 0.72, 0.80)
const COL_GOLD := Color(0.96, 0.78, 0.28)
const COL_CYAN := Color(0.28, 0.78, 1.0)
const COL_EMERALD := Color(0.15, 0.76, 0.48)
const COL_CRIMSON := Color(0.95, 0.28, 0.26)
const COL_MAGENTA := Color(1.0, 0.10, 0.45)

var _font_bold: SystemFont
var _font_semi: SystemFont
var _font_reg: SystemFont

var _vape_shop: VapeShop3D
var _economy: Economy

var _overlay: ColorRect
var _balance_lbl: Label
var _items_vbox: VBoxContainer
var _status_lbl: Label

func _ready() -> void:
	layer = 20
	_init_fonts()
	_build_ui()
	visible = false

func setup(vape_shop: VapeShop3D, economy: Economy) -> void:
	_vape_shop = vape_shop
	_economy = economy
	if _economy:
		_economy.money_changed.connect(_on_money_changed)
	refresh_items()

func _init_fonts() -> void:
	var fam := PackedStringArray(["Segoe UI", "Bahnschrift", "Calibri", "Arial"])
	_font_bold = SystemFont.new(); _font_bold.font_names = fam; _font_bold.font_weight = 700; _font_bold.oversampling = 2.0
	_font_semi = SystemFont.new(); _font_semi.font_names = fam; _font_semi.font_weight = 600; _font_semi.oversampling = 2.0
	_font_reg = SystemFont.new(); _font_reg.font_names = fam; _font_reg.font_weight = 400; _font_reg.oversampling = 2.0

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

func _style_label(lbl: Label, sz: int, col: Color = COL_TEXT_PRI, bold: bool = false, semi: bool = false) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_override("font", _font_bold if bold else (_font_semi if semi else _font_reg))

func _style_button(btn: Button, bg: Color = Color(0.08, 0.11, 0.15, 0.88), accent: Color = COL_GOLD, radius: int = 8, pad_x: int = 12, pad_y: int = 7) -> void:
	btn.add_theme_stylebox_override("normal", _make_glass(bg, Color(1, 1, 1, 0.14), radius, 1, pad_x, pad_y, 4))
	btn.add_theme_stylebox_override("hover", _make_glass(bg.lightened(0.11), accent, radius, 1, pad_x, pad_y, 6))
	btn.add_theme_stylebox_override("pressed", _make_glass(bg.darkened(0.12), accent, radius, 2, pad_x, pad_y, 2))
	btn.add_theme_stylebox_override("disabled", _make_glass(Color(0.06, 0.08, 0.10, 0.50), Color(1, 1, 1, 0.06), radius, 1, pad_x, pad_y, 0))
	btn.add_theme_font_override("font", _font_semi)
	btn.add_theme_color_override("font_color", COL_TEXT_PRI)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE

func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.02, 0.03, 0.05, 0.72)
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _make_glass(COL_GLASS_DEEP, Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.55), 14, 1, 22, 18, 22))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = "VAPE SHOP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(title, 24, COL_CYAN, true)
	v.add_child(title)

	var sub := Label.new()
	sub.text = "Вейпы • Жидкости • Табачное — с эффектами для игры"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(sub, 12, COL_TEXT_SEC, false, false)
	v.add_child(sub)

	_balance_lbl = Label.new()
	_balance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_balance_lbl, 18, COL_GOLD, true)
	v.add_child(_balance_lbl)

	var scroll_panel := PanelContainer.new()
	scroll_panel.add_theme_stylebox_override("panel", _make_glass(Color(0.03, 0.05, 0.08, 0.92), COL_GLASS_BORDER, 10, 1, 8, 8, 0))
	v.add_child(scroll_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_panel.add_child(scroll)

	_items_vbox = VBoxContainer.new()
	_items_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_items_vbox)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_status_lbl, 12, COL_TEXT_SEC, false, false)
	v.add_child(_status_lbl)

	var close_btn := Button.new()
	close_btn.text = "Закрыть [Esc]"
	close_btn.custom_minimum_size = Vector2(0, 38)
	close_btn.add_theme_font_size_override("font_size", 14)
	_style_button(close_btn, Color(0.24, 0.09, 0.10, 0.90), COL_CRIMSON)
	close_btn.pressed.connect(close)
	v.add_child(close_btn)

func refresh_items() -> void:
	if _vape_shop == null:
		return
	for c in _items_vbox.get_children():
		c.queue_free()
	var catalog: Dictionary = _vape_shop.get_catalog()
	var cat_colors := {"vape": COL_CYAN, "liquid": COL_MAGENTA, "smoking": COL_GOLD}
	for cat in ["vape", "liquid", "smoking"]:
		var hdr := Label.new()
		hdr.text = {"vape": "ВЕЙПЫ", "liquid": "ЖИДКОСТИ", "smoking": "СИГАРЕТЫ / СИГАРЫ / АЙКОС"}[cat]
		_style_label(hdr, 12, cat_colors[cat], false, true)
		_items_vbox.add_child(hdr)
		for item_id in catalog.keys():
			var item: Dictionary = catalog[item_id]
			if str(item["category"]) != cat:
				continue
			_items_vbox.add_child(_make_item_row(item_id, item, cat_colors[cat]))
	_update_balance()

func _make_item_row(item_id: String, item: Dictionary, accent: Color) -> PanelContainer:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _make_glass(Color(0.06, 0.09, 0.13, 0.90), Color(accent.r, accent.g, accent.b, 0.25), 9, 1, 10, 6, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	h.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = str(item["name"])
	_style_label(name_lbl, 13, COL_TEXT_PRI, false, true)
	info.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = str(item["description"])
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_label(desc_lbl, 11, COL_TEXT_SEC, false, false)
	info.add_child(desc_lbl)

	var price_lbl := Label.new()
	price_lbl.text = "$%d" % int(item["price"])
	price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(price_lbl, 15, COL_GOLD, true)
	price_lbl.custom_minimum_size = Vector2(62, 0)
	h.add_child(price_lbl)

	var buy_btn := Button.new()
	buy_btn.text = "Купить"
	buy_btn.custom_minimum_size = Vector2(86, 30)
	buy_btn.add_theme_font_size_override("font_size", 12)
	_style_button(buy_btn, Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.24, 0.92), accent, 7)
	buy_btn.pressed.connect(func(): _on_buy(item_id))
	h.add_child(buy_btn)
	return row

func _on_buy(item_id: String) -> void:
	if _vape_shop == null:
		return
	if _vape_shop.buy(item_id):
		var item: Dictionary = _vape_shop.get_item(item_id)
		if str(item["category"]) == "liquid":
			_status_lbl.text = "Куплено: %s (можно залить в вейп)" % str(item["name"])
		else:
			_status_lbl.text = "Куплено: %s" % str(item["name"])
		item_purchased.emit(item_id)
	else:
		_status_lbl.text = "Недостаточно денег для %s" % item_id

func _on_money_changed(amount: int, _delta: int) -> void:
	_update_balance(amount)

func _update_balance(forced: int = -1) -> void:
	var amount: int = forced if forced >= 0 else (_economy.get_money() if _economy else 0)
	_balance_lbl.text = "Баланс: $%d" % amount

func open() -> void:
	refresh_items()
	visible = true

func close() -> void:
	visible = false
	shop_ui_closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
