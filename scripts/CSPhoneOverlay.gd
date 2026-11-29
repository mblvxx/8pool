class_name CSPhoneOverlay
extends Control

## In-Game Smartphone (Arrow Up ↑) with Authentic CS:GO Case Opener Roulette!
## Slides smoothly up from the bottom-right corner with titanium bezel,
## Dynamic Island status bar, 4 iconic CS:GO cases, custom horizontal spinning reel
## with procedural weapon/knife icons, tick audio, StatTrak™ / Float drops, and Inventory.

signal sound_requested(event_type: String, intensity: float)
signal phone_toggled(is_open: bool)
signal rare_drop_unboxed(item_name: String, rarity_label: String, price: float, is_gold: bool)
signal dating_match_found(person_name: String, tagline: String)

# Authentic CS:GO Rarity Tiers
enum Rarity { MIL_SPEC = 0, RESTRICTED = 1, CLASSIFIED = 2, COVERT = 3, GOLD = 4 }

const RARITY_COLORS := {
	Rarity.MIL_SPEC: Color(0.29, 0.41, 1.0),    # #4b69ff Blue
	Rarity.RESTRICTED: Color(0.53, 0.28, 1.0),  # #8847ff Purple
	Rarity.CLASSIFIED: Color(0.83, 0.17, 0.90), # #d32ce6 Pink
	Rarity.COVERT: Color(0.92, 0.29, 0.29),     # #eb4b4b Red
	Rarity.GOLD: Color(1.0, 0.82, 0.18),        # #ffd700 Gold Knife/Gloves
}

const RARITY_NAMES := {
	Rarity.MIL_SPEC: "Армейское",
	Rarity.RESTRICTED: "Запрещённое",
	Rarity.CLASSIFIED: "Засекреченное",
	Rarity.COVERT: "Тайное",
	Rarity.GOLD: "★ Редкий особый предмет",
}

const PHONE_W: float = 342.0
const PHONE_H: float = 548.0

# ==============================================================================
# INNER HORIZONTAL CS:GO ROULETTE REEL WIDGET
# ==============================================================================

class CaseReelControl extends Control:
	signal tick_crossed()
	signal spin_finished(winner: Dictionary)

	const CARD_W: float = 90.0
	const CARD_GAP: float = 6.0
	const CARD_STEP: float = 96.0
	const WIN_INDEX: int = 40
	const TOTAL_CARDS: int = 48
	const SPIN_DUR: float = 4.65

	var items: Array[Dictionary] = []
	var scroll_x: float = 0.0
	var start_x: float = 0.0
	var target_x: float = 0.0
	var spinning: bool = false
	var spin_t: float = 0.0
	var last_tick_idx: int = -1
	var font_bold: Font
	var font_reg: Font

	func _ready() -> void:
		custom_minimum_size = Vector2(304, 108)
		clip_contents = true

	func populate_preview(pool: Array[Dictionary]) -> void:
		items.clear()
		for i in range(12):
			items.append(pool[i % pool.size()])
		scroll_x = 0.0
		spinning = false
		queue_redraw()

	func start_spin(reel_items: Array[Dictionary]) -> void:
		items = reel_items
		start_x = 0.0
		scroll_x = 0.0
		var center_offset: float = size.x * 0.5
		if center_offset < 10.0:
			center_offset = 152.0
		# Slight random offset inside winning card for realistic CS:GO near-miss suspense!
		var jitter: float = randf_range(-CARD_W * 0.36, CARD_W * 0.36)
		target_x = float(WIN_INDEX) * CARD_STEP + CARD_W * 0.5 - center_offset + jitter
		spin_t = 0.0
		spinning = true
		last_tick_idx = -1
		queue_redraw()

	func _process(delta: float) -> void:
		if not spinning:
			return
		spin_t += delta
		var frac: float = clampf(spin_t / SPIN_DUR, 0.0, 1.0)
		# Smooth quartic ease-out (fast initial rush, dramatic slow crawl at the end!)
		var eased: float = 1.0 - pow(1.0 - frac, 4.1)
		scroll_x = lerpf(start_x, target_x, eased)

		var center_world: float = scroll_x + size.x * 0.5
		var cur_idx: int = int(floor(center_world / CARD_STEP))
		if cur_idx != last_tick_idx:
			last_tick_idx = cur_idx
			if frac > 0.01 and frac < 0.995:
				tick_crossed.emit()

		queue_redraw()
		if frac >= 1.0:
			spinning = false
			if WIN_INDEX < items.size():
				spin_finished.emit(items[WIN_INDEX])

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		# Dark recessed reel track
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.08, 1.0), true)

		var pad_y: float = 8.0
		var card_h: float = h - pad_y * 2.0

		for i in range(items.size()):
			var cx: float = float(i) * CARD_STEP - scroll_x
			if cx + CARD_W < -8.0 or cx > w + 8.0:
				continue
			var it: Dictionary = items[i]
			var rar: int = int(it["rarity"])
			var rcol: Color = CSPhoneOverlay.RARITY_COLORS.get(rar, Color.WHITE)
			var rect := Rect2(cx, pad_y, CARD_W, card_h)

			# Card base + soft rarity tint gradient
			draw_rect(rect, Color(0.10, 0.12, 0.17, 1.0), true)
			draw_rect(Rect2(cx, pad_y + card_h * 0.42, CARD_W, card_h * 0.58), Color(rcol.r, rcol.g, rcol.b, 0.22), true)
			if rar == CSPhoneOverlay.Rarity.GOLD:
				draw_rect(rect, Color(1.0, 0.82, 0.16, 0.18), true)

			# Bottom CS:GO rarity bar (6px solid)
			draw_rect(Rect2(cx, pad_y + card_h - 6.0, CARD_W, 6.0), rcol, true)
			# Subtle 1px card outline
			draw_rect(rect, Color(rcol.r, rcol.g, rcol.b, 0.50), false, 1.0)

			# Stylized weapon/knife icon art in top half
			var icon_c := Vector2(cx + CARD_W * 0.5, pad_y + 30.0)
			_draw_weapon_icon(icon_c, str(it.get("kind", "rifle")), it.get("accent", rcol), rar == CSPhoneOverlay.Rarity.GOLD)

			# Weapon & Skin label
			var w_lbl: String = str(it.get("weapon", ""))
			var s_lbl: String = str(it.get("skin", ""))
			if rar == CSPhoneOverlay.Rarity.GOLD:
				w_lbl = "★ РЕДКИЙ"
				s_lbl = "ОСОБЫЙ ПРЕДМЕТ"
			if font_bold:
				draw_string(font_bold, Vector2(cx + 4.0, pad_y + card_h - 22.0), w_lbl, HORIZONTAL_ALIGNMENT_CENTER, CARD_W - 8.0, 9, Color(0.95, 0.97, 1.0))
			if font_reg:
				draw_string(font_reg, Vector2(cx + 4.0, pad_y + card_h - 10.0), s_lbl, HORIZONTAL_ALIGNMENT_CENTER, CARD_W - 8.0, 8, Color(0.75, 0.82, 0.90))

		# Edge vignette shadows inside reel window
		for k in range(10):
			var a: float = (1.0 - float(k) / 10.0) * 0.72
			var strip_w: float = 3.2
			draw_rect(Rect2(float(k) * strip_w, 0, strip_w, h), Color(0.02, 0.03, 0.05, a), true)
			draw_rect(Rect2(w - float(k + 1) * strip_w, 0, strip_w, h), Color(0.02, 0.03, 0.05, a), true)

		# Iconic Golden Center Needle + Top/Bottom Pointers
		var mid_x: float = w * 0.5
		draw_line(Vector2(mid_x, 0), Vector2(mid_x, h), Color(1.0, 0.82, 0.22, 0.35), 5.0)
		draw_line(Vector2(mid_x, 0), Vector2(mid_x, h), Color(1.0, 0.86, 0.26, 0.98), 2.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid_x - 6.0, 0.0),
			Vector2(mid_x + 6.0, 0.0),
			Vector2(mid_x, 7.5),
		]), Color(1.0, 0.84, 0.22))
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid_x - 6.0, h),
			Vector2(mid_x + 6.0, h),
			Vector2(mid_x, h - 7.5),
		]), Color(1.0, 0.84, 0.22))

		# Crisp outer glass border
		draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(1.0, 1.0, 1.0, 0.16), false, 1.0)

	func _draw_weapon_icon(c: Vector2, kind: String, accent: Color, is_gold_mystery: bool) -> void:
		if is_gold_mystery:
			# Iconic CS:GO Gold Star Emblem!
			draw_circle(c, 19.0, Color(1.0, 0.80, 0.14, 0.22))
			draw_arc(c, 17.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.20, 0.90), 1.6, true)
			var pts := PackedVector2Array()
			for k in range(10):
				var ang: float = -PI * 0.5 + float(k) * PI / 5.0
				var rad: float = 12.5 if (k % 2 == 0) else 5.2
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, Color(1.0, 0.86, 0.24))
			return

		var dark := Color(0.18, 0.20, 0.24)
		match kind:
			"awp":
				# Sniper rifle + scope
				draw_rect(Rect2(c.x - 28, c.y - 3, 44, 6), accent, true)
				draw_rect(Rect2(c.x + 14, c.y - 1.5, 18, 3), dark, true)
				draw_rect(Rect2(c.x - 10, c.y - 9, 16, 4), dark, true)
				draw_rect(Rect2(c.x - 28, c.y + 2, 11, 7), accent.darkened(0.2), true)
				draw_rect(Rect2(c.x - 6, c.y + 3, 5, 7), dark, true)
			"pistol":
				# Compact Deagle / USP silhouette
				draw_rect(Rect2(c.x - 15, c.y - 8, 28, 7), accent, true)
				draw_rect(Rect2(c.x - 14, c.y - 1, 10, 12), dark, true)
				draw_rect(Rect2(c.x - 4, c.y - 1, 12, 4), dark, true)
			"knife":
				# Curved Karambit / Butterfly blade
				var blade := PackedVector2Array([
					c + Vector2(-18, 6),
					c + Vector2(-4, -8),
					c + Vector2(20, -10),
					c + Vector2(8, 2),
					c + Vector2(-10, 8),
				])
				draw_colored_polygon(blade, accent)
				draw_circle(c + Vector2(-18, 7), 4.5, dark)
			"gloves":
				# Dual sport glove silhouette
				draw_rect(Rect2(c.x - 16, c.y - 9, 13, 18), accent, true)
				draw_rect(Rect2(c.x + 3, c.y - 9, 13, 18), accent.lightened(0.12), true)
				draw_rect(Rect2(c.x - 16, c.y + 4, 13, 5), dark, true)
				draw_rect(Rect2(c.x + 3, c.y + 4, 13, 5), dark, true)
			_:
				# Assault Rifle (AK-47 / M4)
				draw_rect(Rect2(c.x - 24, c.y - 4, 34, 7), accent, true)
				draw_rect(Rect2(c.x + 10, c.y - 2, 16, 3), dark, true)
				draw_rect(Rect2(c.x - 26, c.y + 1, 11, 7), accent.darkened(0.25), true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-2, 3),
					c + Vector2(5, 3),
					c + Vector2(9, 13),
					c + Vector2(2, 13),
				]), dark)


# ==============================================================================
# INNER STYLIZED DATING PROFILE AVATAR WIDGET ("POOLMATCH.CLUB")
# ==============================================================================

class DatingAvatarWidget extends Control:
	var bg_col: Color = Color(0.28, 0.12, 0.36)
	var hair_col: Color = Color(0.14, 0.08, 0.05)
	var skin_col: Color = Color(0.95, 0.80, 0.68)
	var outfit_col: Color = Color(0.92, 0.24, 0.48)
	var has_glasses: bool = false
	var long_hair: bool = true
	var badge_text: String = "В сети"

	func _ready() -> void:
		custom_minimum_size = Vector2(296, 134)
		clip_contents = true

	func set_profile(p: Dictionary) -> void:
		bg_col = p.get("bg", Color(0.22, 0.12, 0.36))
		hair_col = p.get("hair", Color(0.15, 0.08, 0.05))
		skin_col = p.get("skin", Color(0.95, 0.80, 0.68))
		outfit_col = p.get("outfit", Color(0.92, 0.24, 0.48))
		has_glasses = bool(p.get("glasses", false))
		long_hair = bool(p.get("long_hair", true))
		badge_text = str(p.get("online", "В сети"))
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5
		# Vibrant club neon portrait backdrop
		draw_rect(Rect2(0, 0, w, h), bg_col, true)
		draw_circle(Vector2(cx - 75.0, 26.0), 66.0, Color(bg_col.lightened(0.32).r, bg_col.lightened(0.32).g, bg_col.lightened(0.32).b, 0.26))
		draw_circle(Vector2(cx + 85.0, h - 18.0), 72.0, Color(outfit_col.r, outfit_col.g, outfit_col.b, 0.22))

		# Back hair volume if long hair
		if long_hair:
			draw_circle(Vector2(cx, 66.0), 40.0, hair_col)
			draw_rect(Rect2(cx - 38.0, 62.0, 76.0, 56.0), hair_col, true)

		# Shoulders / stylized outfit
		draw_circle(Vector2(cx, h + 22.0), 64.0, outfit_col)
		# Neck
		draw_rect(Rect2(cx - 10.0, 82.0, 20.0, 26.0), skin_col.darkened(0.06), true)
		# Face
		draw_circle(Vector2(cx, 58.0), 30.0, skin_col)
		# Top hair / bangs
		draw_arc(Vector2(cx, 52.0), 31.0, PI * 1.05, PI * 1.95, 24, hair_col, 14.0, true)
		if not long_hair:
			draw_circle(Vector2(cx - 12.0, 32.0), 16.0, hair_col)
			draw_circle(Vector2(cx + 10.0, 33.0), 15.0, hair_col)

		# Eyes & warm smile
		for sx in [-1.0, 1.0]:
			draw_circle(Vector2(cx + sx * 11.0, 56.0), 4.0, Color(0.98, 0.98, 0.99))
			draw_circle(Vector2(cx + sx * 11.0, 56.0), 2.3, Color(0.14, 0.16, 0.20))
			if has_glasses:
				draw_rect(Rect2(cx + sx * 11.0 - 8.5, 50.5, 17.0, 11.0), Color(0.10, 0.12, 0.16, 0.80), false, 2.0)
		if has_glasses:
			draw_line(Vector2(cx - 2.5, 55.5), Vector2(cx + 2.5, 55.5), Color(0.10, 0.12, 0.16), 2.0)
		# Rosy cheeks & smile
		draw_circle(Vector2(cx - 16.0, 64.0), 5.0, Color(1.0, 0.45, 0.55, 0.28))
		draw_circle(Vector2(cx + 16.0, 64.0), 5.0, Color(1.0, 0.45, 0.55, 0.28))
		draw_arc(Vector2(cx, 66.0), 9.0, 0.25, PI - 0.25, 14, Color(0.75, 0.22, 0.30), 2.2, true)

		# Subtle "Online" pill badge top-left
		draw_rect(Rect2(10, 10, 74, 20), Color(0.04, 0.06, 0.09, 0.72), true)
		draw_circle(Vector2(20, 20), 4.0, Color(0.24, 0.96, 0.52))
		# Crisp outer border
		draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(1, 1, 1, 0.16), false, 1.0)


# ==============================================================================
# SMARTPHONE UI STATE & DATA
# ==============================================================================

var _phone_frame: PanelContainer
var _is_open: bool = false
var _slide_t: float = 0.0

var _font_bold: SystemFont
var _font_semi: SystemFont
var _font_reg: SystemFont

var _clock_lbl: Label
var _balance_lbl: Label
var _app_title_lbl: Label
var _tab_cases_btn: Button
var _tab_inv_btn: Button
var _tab_net_btn: Button
var _tab_matches_btn: Button
var _cases_view: VBoxContainer
var _inv_view: VBoxContainer
var _net_view: VBoxContainer
var _matches_view: VBoxContainer
var _case_btns: Array[Button] = []

# ClubNet Dating App UI refs
var _dating_avatar: DatingAvatarWidget
var _dating_name_lbl: Label
var _dating_dist_lbl: Label
var _dating_bio_lbl: Label
var _dating_status_lbl: Label
var _matches_list_vbox: VBoxContainer
var _dating_profiles: Array[Dictionary] = []
var _dating_idx: int = 0
var _matches: Array[Dictionary] = []
var _case_desc_lbl: Label
var _reel: CaseReelControl
var _spin_btn: Button

var _drop_card: PanelContainer
var _drop_title_lbl: Label
var _drop_meta_lbl: Label
var _drop_price_lbl: Label
var _drop_sell_btn: Button

var _inv_total_lbl: Label
var _inv_list_vbox: VBoxContainer

var _balance: float = 250.0
var _selected_case_idx: int = 0
var _inventory: Array[Dictionary] = []
var _last_drop_uid: int = -1
var _next_item_uid: int = 1
var _cases: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_fonts()
	_init_case_catalog()
	_init_dating_profiles()
	_build_phone()
	visible = false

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

func _init_case_catalog() -> void:
	_cases = [
		{
			"name": "Bravo",
			"full_name": "Операция «Браво»",
			"price": 2.50,
			"weights": [58.0, 24.0, 11.5, 4.8, 1.7],
			"items": [
				{"weapon": "USP-S", "skin": "Dark Water", "rarity": Rarity.MIL_SPEC, "kind": "pistol", "base": 1.15, "accent": Color(0.28, 0.45, 0.85)},
				{"weapon": "Glock-18", "skin": "Blue Fissure", "rarity": Rarity.MIL_SPEC, "kind": "pistol", "base": 0.90, "accent": Color(0.32, 0.56, 0.95)},
				{"weapon": "Galil AR", "skin": "Shattered", "rarity": Rarity.MIL_SPEC, "kind": "rifle", "base": 1.40, "accent": Color(0.38, 0.52, 0.86)},
				{"weapon": "M4A1-S", "skin": "Bright Water", "rarity": Rarity.RESTRICTED, "kind": "rifle", "base": 6.80, "accent": Color(0.42, 0.34, 0.96)},
				{"weapon": "MAC-10", "skin": "Graven", "rarity": Rarity.RESTRICTED, "kind": "pistol", "base": 5.40, "accent": Color(0.62, 0.38, 0.95)},
				{"weapon": "AWP", "skin": "Graphite", "rarity": Rarity.CLASSIFIED, "kind": "awp", "base": 38.00, "accent": Color(0.75, 0.24, 0.86)},
				{"weapon": "P2000", "skin": "Ocean Foam", "rarity": Rarity.CLASSIFIED, "kind": "pistol", "base": 29.50, "accent": Color(0.25, 0.72, 0.98)},
				{"weapon": "AK-47", "skin": "Fire Serpent", "rarity": Rarity.COVERT, "kind": "rifle", "base": 245.00, "accent": Color(0.28, 0.86, 0.42)},
				{"weapon": "Desert Eagle", "skin": "Golden Koi", "rarity": Rarity.COVERT, "kind": "pistol", "base": 92.00, "accent": Color(0.98, 0.76, 0.18)},
				{"weapon": "★ Karambit", "skin": "Case Hardened", "rarity": Rarity.GOLD, "kind": "knife", "base": 890.00, "accent": Color(0.25, 0.72, 1.0)},
				{"weapon": "★ Bayonet", "skin": "Slaughter", "rarity": Rarity.GOLD, "kind": "knife", "base": 620.00, "accent": Color(0.95, 0.24, 0.28)},
			],
		},
		{
			"name": "Kilowatt",
			"full_name": "Кейс «Киловатт»",
			"price": 5.00,
			"weights": [52.0, 26.0, 13.5, 6.0, 2.5],
			"items": [
				{"weapon": "MP7", "skin": "Just Smile", "rarity": Rarity.MIL_SPEC, "kind": "pistol", "base": 1.60, "accent": Color(0.32, 0.54, 0.96)},
				{"weapon": "SSG 08", "skin": "Dezastre", "rarity": Rarity.MIL_SPEC, "kind": "awp", "base": 2.10, "accent": Color(0.35, 0.48, 0.92)},
				{"weapon": "M4A4", "skin": "Etch Lord", "rarity": Rarity.RESTRICTED, "kind": "rifle", "base": 9.50, "accent": Color(0.62, 0.34, 0.96)},
				{"weapon": "Glock-18", "skin": "Block-18", "rarity": Rarity.RESTRICTED, "kind": "pistol", "base": 8.20, "accent": Color(0.54, 0.36, 0.95)},
				{"weapon": "USP-S", "skin": "Jawbreaker", "rarity": Rarity.CLASSIFIED, "kind": "pistol", "base": 36.00, "accent": Color(0.95, 0.78, 0.20)},
				{"weapon": "M4A1-S", "skin": "Black Lotus", "rarity": Rarity.CLASSIFIED, "kind": "rifle", "base": 44.00, "accent": Color(0.84, 0.25, 0.92)},
				{"weapon": "AK-47", "skin": "Inheritance", "rarity": Rarity.COVERT, "kind": "rifle", "base": 185.00, "accent": Color(0.92, 0.94, 0.98)},
				{"weapon": "AWP", "skin": "Chrome Cannon", "rarity": Rarity.COVERT, "kind": "awp", "base": 162.00, "accent": Color(0.96, 0.42, 0.76)},
				{"weapon": "★ Butterfly", "skin": "Fade", "rarity": Rarity.GOLD, "kind": "knife", "base": 1480.00, "accent": Color(1.0, 0.56, 0.22)},
				{"weapon": "★ Kukri Knife", "skin": "Crimson Web", "rarity": Rarity.GOLD, "kind": "knife", "base": 740.00, "accent": Color(0.92, 0.16, 0.20)},
			],
		},
		{
			"name": "Cobble",
			"full_name": "Сувенир «Кобблстоун»",
			"price": 15.00,
			"weights": [46.0, 27.0, 15.5, 8.0, 3.5],
			"items": [
				{"weapon": "MP9", "skin": "Dark Age", "rarity": Rarity.MIL_SPEC, "kind": "pistol", "base": 4.80, "accent": Color(0.36, 0.52, 0.88)},
				{"weapon": "USP-S", "skin": "Royal Blue", "rarity": Rarity.MIL_SPEC, "kind": "pistol", "base": 5.50, "accent": Color(0.24, 0.46, 0.98)},
				{"weapon": "CZ75-Auto", "skin": "Chalice", "rarity": Rarity.RESTRICTED, "kind": "pistol", "base": 24.00, "accent": Color(0.90, 0.76, 0.28)},
				{"weapon": "Desert Eagle", "skin": "Hand Cannon", "rarity": Rarity.RESTRICTED, "kind": "pistol", "base": 32.00, "accent": Color(0.68, 0.58, 0.44)},
				{"weapon": "M4A1-S", "skin": "Knight", "rarity": Rarity.CLASSIFIED, "kind": "rifle", "base": 168.00, "accent": Color(0.95, 0.78, 0.22)},
				{"weapon": "AK-47", "skin": "Wild Lotus", "rarity": Rarity.CLASSIFIED, "kind": "rifle", "base": 215.00, "accent": Color(0.26, 0.82, 0.44)},
				{"weapon": "AWP", "skin": "Dragon Lore", "rarity": Rarity.COVERT, "kind": "awp", "base": 1850.00, "accent": Color(0.98, 0.74, 0.16)},
				{"weapon": "M4A4", "skin": "Howl", "rarity": Rarity.COVERT, "kind": "rifle", "base": 1240.00, "accent": Color(0.96, 0.28, 0.18)},
				{"weapon": "★ M9 Bayonet", "skin": "Lore", "rarity": Rarity.GOLD, "kind": "knife", "base": 1620.00, "accent": Color(1.0, 0.80, 0.20)},
				{"weapon": "★ Sport Gloves", "skin": "Pandora's Box", "rarity": Rarity.GOLD, "kind": "gloves", "base": 2150.00, "accent": Color(0.62, 0.26, 0.98)},
			],
		},
		{
			"name": "VIP Ножи",
			"full_name": "Элитный «Ножевой VIP»",
			"price": 50.00,
			"weights": [0.0, 18.0, 32.0, 32.0, 18.0],
			"items": [
				{"weapon": "AK-47", "skin": "Redline", "rarity": Rarity.RESTRICTED, "kind": "rifle", "base": 22.00, "accent": Color(0.90, 0.24, 0.26)},
				{"weapon": "AWP", "skin": "Asiimov", "rarity": Rarity.CLASSIFIED, "kind": "awp", "base": 86.00, "accent": Color(0.98, 0.56, 0.16)},
				{"weapon": "Desert Eagle", "skin": "Printstream", "rarity": Rarity.CLASSIFIED, "kind": "pistol", "base": 64.00, "accent": Color(0.94, 0.96, 0.99)},
				{"weapon": "AK-47", "skin": "Gold Arabesque", "rarity": Rarity.COVERT, "kind": "rifle", "base": 520.00, "accent": Color(1.0, 0.82, 0.24)},
				{"weapon": "AWP", "skin": "Gungnir", "rarity": Rarity.COVERT, "kind": "awp", "base": 780.00, "accent": Color(0.28, 0.82, 1.0)},
				{"weapon": "★ Karambit", "skin": "Doppler Ruby", "rarity": Rarity.GOLD, "kind": "knife", "base": 2650.00, "accent": Color(0.98, 0.16, 0.28)},
				{"weapon": "★ Butterfly", "skin": "Gamma Emerald", "rarity": Rarity.GOLD, "kind": "knife", "base": 3200.00, "accent": Color(0.14, 0.95, 0.48)},
				{"weapon": "★ Sport Gloves", "skin": "Vice", "rarity": Rarity.GOLD, "kind": "gloves", "base": 1980.00, "accent": Color(0.96, 0.34, 0.80)},
			],
		},
	]

# ==============================================================================
# STYLE HELPERS
# ==============================================================================

func _make_box(bg: Color, border: Color, radius: int = 10, bw: int = 1, px: int = 10, py: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb

func _style_lbl(lbl: Label, sz: int, col: Color, bold: bool = false, semi: bool = false) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	if bold:
		lbl.add_theme_font_override("font", _font_bold)
	elif semi:
		lbl.add_theme_font_override("font", _font_semi)
	else:
		lbl.add_theme_font_override("font", _font_reg)

func _style_btn(btn: Button, bg: Color, accent: Color, radius: int = 8, px: int = 8, py: int = 5) -> void:
	var n := _make_box(bg, Color(1, 1, 1, 0.14), radius, 1, px, py)
	var h := _make_box(bg.lightened(0.12), accent, radius, 1, px, py)
	var p := _make_box(bg.darkened(0.12), accent, radius, 2, px, py)
	var d := _make_box(Color(0.08, 0.10, 0.13, 0.60), Color(1, 1, 1, 0.06), radius, 1, px, py)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_font_override("font", _font_semi)
	btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.50, 0.56))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE

# ==============================================================================
# BUILD SMARTPHONE HARDWARE & CS:GO CASES APP
# ==============================================================================

func _build_phone() -> void:
	_phone_frame = PanelContainer.new()
	_phone_frame.custom_minimum_size = Vector2(PHONE_W, PHONE_H)
	_phone_frame.size = Vector2(PHONE_W, PHONE_H)
	_phone_frame.mouse_filter = Control.MOUSE_FILTER_STOP

	# Titanium smartphone outer chassis
	var chassis := _make_box(Color(0.05, 0.06, 0.08, 0.98), Color(0.48, 0.54, 0.62, 0.65), 34, 3, 10, 10)
	chassis.shadow_size = 24
	chassis.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	chassis.shadow_offset = Vector2(0, 8)
	_phone_frame.add_theme_stylebox_override("panel", chassis)
	add_child(_phone_frame)

	# Inner OLED Screen container
	var screen := PanelContainer.new()
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.08, 0.12, 1.0), Color(1, 1, 1, 0.08), 24, 1, 10, 8))
	_phone_frame.add_child(screen)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 7)
	screen.add_child(root_v)

	# 1. Phone Status Bar + Dynamic Island
	var status_h := HBoxContainer.new()
	status_h.add_theme_constant_override("separation", 6)
	root_v.add_child(status_h)

	_clock_lbl = Label.new()
	_clock_lbl.text = "22:40"
	_clock_lbl.custom_minimum_size = Vector2(56, 0)
	_style_lbl(_clock_lbl, 11, Color(0.92, 0.95, 0.98), true)
	status_h.add_child(_clock_lbl)

	var island_c := CenterContainer.new()
	island_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_h.add_child(island_c)

	var island := PanelContainer.new()
	island.custom_minimum_size = Vector2(88, 18)
	island.add_theme_stylebox_override("panel", _make_box(Color(0.01, 0.01, 0.02, 1.0), Color(1, 1, 1, 0.08), 9, 1, 6, 2))
	island_c.add_child(island)

	var sig_lbl := Label.new()
	sig_lbl.text = "5G  98%"
	sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sig_lbl.custom_minimum_size = Vector2(56, 0)
	_style_lbl(sig_lbl, 10, Color(0.45, 0.92, 0.62), true)
	status_h.add_child(sig_lbl)

	# 2. CS:GO App Header (Logo + Balance + Top-up + Close)
	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.11, 0.17, 1.0), Color(1.0, 0.78, 0.22, 0.30), 10, 1, 8, 6))
	root_v.add_child(hdr)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 6)
	hdr.add_child(hdr_h)

	var app_v := VBoxContainer.new()
	app_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app_v.add_theme_constant_override("separation", 0)
	hdr_h.add_child(app_v)

	_app_title_lbl = Label.new()
	_app_title_lbl.text = "CLUB OS • КЕЙСЫ"
	_style_lbl(_app_title_lbl, 12, Color(1.0, 0.80, 0.24), true)
	app_v.add_child(_app_title_lbl)

	_balance_lbl = Label.new()
	_balance_lbl.text = "$250.00"
	_style_lbl(_balance_lbl, 15, Color(0.32, 0.94, 0.56), true)
	app_v.add_child(_balance_lbl)

	var topup_btn := Button.new()
	topup_btn.text = "+$100"
	topup_btn.custom_minimum_size = Vector2(54, 28)
	topup_btn.add_theme_font_size_override("font_size", 11)
	_style_btn(topup_btn, Color(0.10, 0.34, 0.20, 0.95), Color(0.32, 0.94, 0.56), 7, 6, 3)
	topup_btn.pressed.connect(func():
		add_balance(100.0)
		sound_requested.emit("phone_pop", 0.7)
	)
	hdr_h.add_child(topup_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(close_btn, Color(0.24, 0.10, 0.12, 0.95), Color(0.95, 0.30, 0.30), 7, 4, 2)
	close_btn.pressed.connect(func(): set_phone_open(false))
	hdr_h.add_child(close_btn)

	# 3. Navigation Tabs (Кейсы / Инвентарь / Интернет / Мэтчи)
	var tabs_h := HBoxContainer.new()
	tabs_h.add_theme_constant_override("separation", 4)
	root_v.add_child(tabs_h)

	_tab_cases_btn = Button.new()
	_tab_cases_btn.text = "Кейсы"
	_tab_cases_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_cases_btn.custom_minimum_size = Vector2(0, 28)
	_tab_cases_btn.add_theme_font_size_override("font_size", 10)
	_tab_cases_btn.pressed.connect(func(): _switch_tab(0))
	tabs_h.add_child(_tab_cases_btn)

	_tab_inv_btn = Button.new()
	_tab_inv_btn.text = "Инв (0)"
	_tab_inv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_inv_btn.custom_minimum_size = Vector2(0, 28)
	_tab_inv_btn.add_theme_font_size_override("font_size", 10)
	_tab_inv_btn.pressed.connect(func(): _switch_tab(1))
	tabs_h.add_child(_tab_inv_btn)

	_tab_net_btn = Button.new()
	_tab_net_btn.text = "Сайт ♥"
	_tab_net_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_net_btn.custom_minimum_size = Vector2(0, 28)
	_tab_net_btn.add_theme_font_size_override("font_size", 10)
	_tab_net_btn.pressed.connect(func(): _switch_tab(2))
	tabs_h.add_child(_tab_net_btn)

	_tab_matches_btn = Button.new()
	_tab_matches_btn.text = "Мэтчи (0)"
	_tab_matches_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_matches_btn.custom_minimum_size = Vector2(0, 28)
	_tab_matches_btn.add_theme_font_size_override("font_size", 10)
	_tab_matches_btn.pressed.connect(func(): _switch_tab(3))
	tabs_h.add_child(_tab_matches_btn)

	# ==============================================================
	# TAB 0: CASES & ROULETTE VIEW
	# ==============================================================
	_cases_view = VBoxContainer.new()
	_cases_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cases_view.add_theme_constant_override("separation", 7)
	root_v.add_child(_cases_view)

	# Case selector 2x2 grid
	var cgrid := GridContainer.new()
	cgrid.columns = 2
	cgrid.add_theme_constant_override("h_separation", 6)
	cgrid.add_theme_constant_override("v_separation", 6)
	_cases_view.add_child(cgrid)

	_case_btns.clear()
	for i in range(_cases.size()):
		var cinfo: Dictionary = _cases[i]
		var cb := Button.new()
		cb.text = "%s  ($%.2f)" % [str(cinfo["name"]), float(cinfo["price"])]
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 32)
		cb.add_theme_font_size_override("font_size", 11)
		var idx := i
		cb.pressed.connect(func(): _select_case(idx))
		cgrid.add_child(cb)
		_case_btns.append(cb)

	_case_desc_lbl = Label.new()
	_case_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_case_desc_lbl, 11, Color(0.70, 0.78, 0.86), false, true)
	_cases_view.add_child(_case_desc_lbl)

	# Authentic CS:GO Spinning Roulette Reel!
	_reel = CaseReelControl.new()
	_reel.font_bold = _font_bold
	_reel.font_reg = _font_reg
	_reel.tick_crossed.connect(func(): sound_requested.emit("case_tick", 0.85))
	_reel.spin_finished.connect(_on_spin_finished)
	_cases_view.add_child(_reel)

	# Big Primary Spin Button
	_spin_btn = Button.new()
	_spin_btn.text = "КРУТИТЬ КЕЙС ($2.50)"
	_spin_btn.custom_minimum_size = Vector2(0, 38)
	_spin_btn.add_theme_font_size_override("font_size", 13)
	_style_btn(_spin_btn, Color(0.76, 0.44, 0.06, 0.96), Color(1.0, 0.84, 0.24), 9, 10, 6)
	_spin_btn.add_theme_font_override("font", _font_bold)
	_spin_btn.pressed.connect(_on_spin_pressed)
	_cases_view.add_child(_spin_btn)

	# Drop Result Showcase Card
	_drop_card = PanelContainer.new()
	_drop_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drop_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.10, 0.15, 0.95), Color(1, 1, 1, 0.12), 10, 1, 10, 8))
	_cases_view.add_child(_drop_card)

	var dv := VBoxContainer.new()
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_theme_constant_override("separation", 4)
	_drop_card.add_child(dv)

	_drop_title_lbl = Label.new()
	_drop_title_lbl.text = "Выберите кейс и крутите!"
	_drop_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_lbl(_drop_title_lbl, 13, Color(0.95, 0.97, 1.0), true)
	dv.add_child(_drop_title_lbl)

	_drop_meta_lbl = Label.new()
	_drop_meta_lbl.text = "Выбивайте ножи ★, Dragon Lore и StatTrak™!\nЗа забитые шары в бильярде дают +$15."
	_drop_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_lbl(_drop_meta_lbl, 10, Color(0.66, 0.74, 0.82))
	dv.add_child(_drop_meta_lbl)

	var drop_bot := HBoxContainer.new()
	drop_bot.alignment = BoxContainer.ALIGNMENT_CENTER
	drop_bot.add_theme_constant_override("separation", 8)
	dv.add_child(drop_bot)

	_drop_price_lbl = Label.new()
	_drop_price_lbl.text = ""
	_style_lbl(_drop_price_lbl, 14, Color(0.32, 0.94, 0.56), true)
	drop_bot.add_child(_drop_price_lbl)

	_drop_sell_btn = Button.new()
	_drop_sell_btn.text = "Продать"
	_drop_sell_btn.custom_minimum_size = Vector2(96, 26)
	_drop_sell_btn.add_theme_font_size_override("font_size", 11)
	_style_btn(_drop_sell_btn, Color(0.12, 0.36, 0.22, 0.95), Color(0.32, 0.94, 0.56), 6, 8, 3)
	_drop_sell_btn.visible = false
	_drop_sell_btn.pressed.connect(_on_sell_last_drop)
	drop_bot.add_child(_drop_sell_btn)

	# ==============================================================
	# TAB 1: INVENTORY VIEW
	# ==============================================================
	_inv_view = VBoxContainer.new()
	_inv_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inv_view.add_theme_constant_override("separation", 6)
	_inv_view.visible = false
	root_v.add_child(_inv_view)

	var inv_top := HBoxContainer.new()
	inv_top.add_theme_constant_override("separation", 6)
	_inv_view.add_child(inv_top)

	_inv_total_lbl = Label.new()
	_inv_total_lbl.text = "Стоимость: $0.00"
	_inv_total_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_lbl(_inv_total_lbl, 12, Color(0.32, 0.94, 0.56), true)
	inv_top.add_child(_inv_total_lbl)

	var sell_all_btn := Button.new()
	sell_all_btn.text = "Продать всё"
	sell_all_btn.custom_minimum_size = Vector2(92, 26)
	sell_all_btn.add_theme_font_size_override("font_size", 11)
	_style_btn(sell_all_btn, Color(0.36, 0.14, 0.12, 0.95), Color(1.0, 0.78, 0.22), 6, 8, 2)
	sell_all_btn.pressed.connect(_on_sell_all_inventory)
	inv_top.add_child(sell_all_btn)

	var inv_scroll := ScrollContainer.new()
	inv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_inv_view.add_child(inv_scroll)

	_inv_list_vbox = VBoxContainer.new()
	_inv_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_list_vbox.add_theme_constant_override("separation", 5)
	inv_scroll.add_child(_inv_list_vbox)

	# ==============================================================
	# TAB 2: CLUBNET INTERNET BROWSER -> "POOLMATCH.CLUB" DATING SITE
	# ==============================================================
	_net_view = VBoxContainer.new()
	_net_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_net_view.add_theme_constant_override("separation", 6)
	_net_view.visible = false
	root_v.add_child(_net_view)

	# Browser URL Bar
	var url_bar := PanelContainer.new()
	url_bar.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.06, 0.10, 1.0), Color(0.95, 0.30, 0.58, 0.45), 14, 1, 10, 4))
	_net_view.add_child(url_bar)

	var url_lbl := Label.new()
	url_lbl.text = "🔒  https://poolmatch.club  •  Знакомства"
	url_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(url_lbl, 10, Color(0.96, 0.62, 0.80), false, true)
	url_bar.add_child(url_lbl)

	# Dating Profile Card
	var pcard := PanelContainer.new()
	pcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pcard.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.10, 0.16, 0.98), Color(0.96, 0.32, 0.58, 0.40), 12, 1, 8, 8))
	_net_view.add_child(pcard)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	pcard.add_child(pv)

	_dating_avatar = DatingAvatarWidget.new()
	pv.add_child(_dating_avatar)

	_dating_name_lbl = Label.new()
	_dating_name_lbl.text = "Алина, 22"
	_style_lbl(_dating_name_lbl, 15, Color(0.98, 0.96, 1.0), true)
	pv.add_child(_dating_name_lbl)

	_dating_dist_lbl = Label.new()
	_dating_dist_lbl.text = "В этом бильярдном клубе • 12 м"
	_style_lbl(_dating_dist_lbl, 10, Color(0.45, 0.92, 0.68), false, true)
	pv.add_child(_dating_dist_lbl)

	_dating_bio_lbl = Label.new()
	_dating_bio_lbl.text = ""
	_dating_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dating_bio_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_lbl(_dating_bio_lbl, 11, Color(0.84, 0.88, 0.94))
	pv.add_child(_dating_bio_lbl)

	_dating_status_lbl = Label.new()
	_dating_status_lbl.text = "Свайпай анкеты и лови мэтчи!"
	_dating_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dating_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_lbl(_dating_status_lbl, 11, Color(1.0, 0.78, 0.34), true)
	_net_view.add_child(_dating_status_lbl)

	# Swipe Action Buttons (Dislike / Superlike / Like)
	var swipe_h := HBoxContainer.new()
	swipe_h.add_theme_constant_override("separation", 6)
	_net_view.add_child(swipe_h)

	var pass_btn := Button.new()
	pass_btn.text = "✕ Мимо"
	pass_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_btn.custom_minimum_size = Vector2(0, 36)
	pass_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(pass_btn, Color(0.28, 0.10, 0.14, 0.96), Color(0.96, 0.30, 0.34), 9)
	pass_btn.pressed.connect(func(): _on_dating_swipe(false, false))
	swipe_h.add_child(pass_btn)

	var super_btn := Button.new()
	super_btn.text = "★ $10"
	super_btn.custom_minimum_size = Vector2(72, 36)
	super_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(super_btn, Color(0.14, 0.28, 0.56, 0.98), Color(0.32, 0.84, 1.0), 9)
	super_btn.pressed.connect(func(): _on_dating_swipe(true, true))
	swipe_h.add_child(super_btn)

	var like_btn := Button.new()
	like_btn.text = "♥ Лайк"
	like_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	like_btn.custom_minimum_size = Vector2(0, 36)
	like_btn.add_theme_font_size_override("font_size", 12)
	_style_btn(like_btn, Color(0.62, 0.14, 0.36, 0.98), Color(1.0, 0.42, 0.70), 9)
	like_btn.pressed.connect(func(): _on_dating_swipe(true, false))
	swipe_h.add_child(like_btn)

	# ==============================================================
	# TAB 3: MATCHES & QUICK CHAT VIEW
	# ==============================================================
	_matches_view = VBoxContainer.new()
	_matches_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_matches_view.add_theme_constant_override("separation", 6)
	_matches_view.visible = false
	root_v.add_child(_matches_view)

	var m_hdr := Label.new()
	m_hdr.text = "Твои мэтчи в PoolMatch (нажми, чтобы написать):"
	m_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(m_hdr, 10, Color(0.96, 0.62, 0.80), false, true)
	_matches_view.add_child(m_hdr)

	var m_scroll := ScrollContainer.new()
	m_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_matches_view.add_child(m_scroll)

	_matches_list_vbox = VBoxContainer.new()
	_matches_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_matches_list_vbox.add_theme_constant_override("separation", 6)
	m_scroll.add_child(_matches_list_vbox)

	# Bottom Home Gesture Indicator Bar + Hint
	var home_c := CenterContainer.new()
	root_v.add_child(home_c)

	var home_bar := ColorRect.new()
	home_bar.custom_minimum_size = Vector2(108, 4)
	home_bar.color = Color(1.0, 1.0, 1.0, 0.28)
	home_c.add_child(home_bar)

	var foot_hint := Label.new()
	foot_hint.text = "[M] Убрать телефон"
	foot_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(foot_hint, 9, Color(0.55, 0.62, 0.70))
	root_v.add_child(foot_hint)

	_switch_tab(0)
	_select_case(0)
	_refresh_dating_card()
	_refresh_balance_ui()

# ==============================================================================
# ANIMATION & PUBLIC API
# ==============================================================================

func _process(delta: float) -> void:
	# Update live smartphone clock
	if _is_open and _clock_lbl:
		var dt := Time.get_time_dict_from_system()
		_clock_lbl.text = "%02d:%02d" % [int(dt["hour"]), int(dt["minute"])]

	var target: float = 1.0 if _is_open else 0.0
	if absf(_slide_t - target) > 0.002:
		_slide_t = lerpf(_slide_t, target, clampf(delta * 14.0, 0.0, 1.0))
	else:
		_slide_t = target

	visible = _is_open or _slide_t > 0.01
	if visible and _phone_frame != null:
		var vp: Vector2 = get_viewport_rect().size
		if vp.x < 100.0 or vp.y < 100.0:
			vp = Vector2(1280.0, 720.0)
		size = vp
		var eased: float = _slide_t * _slide_t * (3.0 - 2.0 * _slide_t)
		var ph: float = minf(PHONE_H, vp.y - 96.0)
		var px: float = lerpf(vp.x + 28.0, vp.x - PHONE_W - 18.0, eased)
		var py: float = maxf(16.0, (vp.y - ph) * 0.5 - 12.0)
		_phone_frame.position = Vector2(px, py)
		_phone_frame.size = Vector2(PHONE_W, ph)

func toggle_phone() -> void:
	set_phone_open(not _is_open)

func set_phone_open(open: bool) -> void:
	if _is_open == open:
		return
	_is_open = open
	if open:
		var vp: Vector2 = get_viewport_rect().size
		if vp.x < 100.0 or vp.y < 100.0:
			vp = Vector2(1280.0, 720.0)
		size = vp
		if _phone_frame != null and _slide_t <= 0.01:
			var ph: float = minf(PHONE_H, vp.y - 96.0)
			_phone_frame.position = Vector2(vp.x + 28.0, maxf(16.0, (vp.y - ph) * 0.5 - 12.0))
			_phone_frame.size = Vector2(PHONE_W, ph)
		visible = true
	sound_requested.emit("phone_pop", 0.8)
	phone_toggled.emit(_is_open)

func is_phone_open() -> bool:
	return _is_open

func add_balance(amount: float) -> void:
	_balance = maxf(0.0, _balance + amount)
	_refresh_balance_ui()

func get_balance() -> float:
	return _balance

func spend_balance(amount: float) -> bool:
	if _balance < amount:
		return false
	_balance = maxf(0.0, _balance - amount)
	_refresh_balance_ui()
	return true

# ==============================================================================
# CASE ROULETTE & INVENTORY LOGIC
# ==============================================================================

func _switch_tab(idx: int) -> void:
	_cases_view.visible = (idx == 0)
	_inv_view.visible = (idx == 1)
	_net_view.visible = (idx == 2)
	_matches_view.visible = (idx == 3)
	_style_btn(_tab_cases_btn, Color(0.24, 0.30, 0.46, 0.98) if idx == 0 else Color(0.09, 0.11, 0.16, 0.90), Color(1.0, 0.82, 0.24), 7, 4, 4)
	_style_btn(_tab_inv_btn, Color(0.16, 0.34, 0.28, 0.98) if idx == 1 else Color(0.09, 0.11, 0.16, 0.90), Color(0.32, 0.94, 0.56), 7, 4, 4)
	_style_btn(_tab_net_btn, Color(0.46, 0.14, 0.32, 0.98) if idx == 2 else Color(0.09, 0.11, 0.16, 0.90), Color(1.0, 0.42, 0.70), 7, 4, 4)
	_style_btn(_tab_matches_btn, Color(0.42, 0.16, 0.28, 0.98) if idx == 3 else Color(0.09, 0.11, 0.16, 0.90), Color(1.0, 0.42, 0.70), 7, 4, 4)
	if _app_title_lbl:
		match idx:
			0: _app_title_lbl.text = "CLUB OS • CS:GO КЕЙСЫ"
			1: _app_title_lbl.text = "CLUB OS • ИНВЕНТАРЬ"
			2: _app_title_lbl.text = "CLUBNET • POOLMATCH"
			_: _app_title_lbl.text = "POOLMATCH • МЭТЧИ"
	if idx == 1:
		_rebuild_inventory_list()
	elif idx == 3:
		_rebuild_matches_list()
	if idx == 1:
		_rebuild_inventory_list()

func _select_case(idx: int) -> void:
	if _reel.spinning:
		return
	_selected_case_idx = clampi(idx, 0, _cases.size() - 1)
	var cinfo: Dictionary = _cases[_selected_case_idx]
	for i in range(_case_btns.size()):
		var sel: bool = (i == _selected_case_idx)
		_style_btn(_case_btns[i], Color(0.24, 0.34, 0.52, 0.98) if sel else Color(0.09, 0.12, 0.17, 0.92), Color(1.0, 0.82, 0.24), 7, 6, 4)
	_case_desc_lbl.text = str(cinfo["full_name"])
	_spin_btn.text = "КРУТИТЬ КЕЙС ($%.2f)" % float(cinfo["price"])
	var pool: Array[Dictionary] = []
	for it in cinfo["items"]:
		pool.append(it)
	_reel.populate_preview(pool)

func _pick_weighted_item(cinfo: Dictionary) -> Dictionary:
	var weights: Array = cinfo["weights"]
	var total_w: float = 0.0
	for w in weights:
		total_w += float(w)
	var roll: float = randf() * total_w
	var chosen_rarity: int = Rarity.MIL_SPEC
	var accum: float = 0.0
	for r in range(weights.size()):
		accum += float(weights[r])
		if roll <= accum:
			chosen_rarity = r
			break

	var candidates: Array[Dictionary] = []
	for it in cinfo["items"]:
		if int(it["rarity"]) == chosen_rarity:
			candidates.append(it)
	if candidates.is_empty():
		candidates.append(cinfo["items"][0])
	return candidates[randi() % candidates.size()].duplicate()

func _roll_instance_meta(base_item: Dictionary) -> Dictionary:
	var it := base_item.duplicate()
	var flt: float = randf_range(0.002, 0.82)
	var wear_ru: String = "После полевых"
	var wear_mult: float = 1.0
	if flt < 0.07:
		wear_ru = "Прямо с завода"
		wear_mult = 1.65
	elif flt < 0.15:
		wear_ru = "Немного понош."
		wear_mult = 1.28
	elif flt < 0.38:
		wear_ru = "После полевых"
		wear_mult = 1.0
	elif flt < 0.45:
		wear_ru = "Поношенное"
		wear_mult = 0.82
	else:
		wear_ru = "Закалённое"
		wear_mult = 0.72

	var is_st: bool = (randf() < 0.15)
	if is_st:
		wear_mult *= 1.85

	it["uid"] = _next_item_uid
	_next_item_uid += 1
	it["float_val"] = flt
	it["wear"] = wear_ru
	it["stattrak"] = is_st
	it["price"] = snappedf(float(it["base"]) * wear_mult * randf_range(0.92, 1.12), 0.01)
	return it

func _on_spin_pressed() -> void:
	if _reel.spinning:
		return
	var cinfo: Dictionary = _cases[_selected_case_idx]
	var cost: float = float(cinfo["price"])
	if _balance < cost:
		_drop_title_lbl.text = "Недостаточно средств!"
		_drop_meta_lbl.text = "Нажмите [+$100] сверху или продайте скины в инвентаре!"
		_drop_price_lbl.text = ""
		_drop_sell_btn.visible = false
		sound_requested.emit("foul", 0.5)
		return

	_balance -= cost
	_refresh_balance_ui()
	_spin_btn.disabled = true
	_spin_btn.text = "ОТКРЫВАЕМ КЕЙС..."
	_drop_sell_btn.visible = false
	_drop_title_lbl.text = "Крутится барабан..."
	_drop_meta_lbl.text = "Удачи! Может выпасть ★ Золотой нож!"
	_drop_price_lbl.text = ""
	_drop_card.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.10, 0.15, 0.95), Color(1.0, 0.82, 0.24, 0.45), 10, 1, 10, 8))

	var reel_items: Array[Dictionary] = []
	for _i in range(CaseReelControl.TOTAL_CARDS):
		reel_items.append(_pick_weighted_item(cinfo))

	sound_requested.emit("case_open", 0.9)
	_reel.start_spin(reel_items)

func _on_spin_finished(raw_winner: Dictionary) -> void:
	var cinfo: Dictionary = _cases[_selected_case_idx]
	_spin_btn.disabled = false
	_spin_btn.text = "КРУТИТЬ КЕЙС ($%.2f)" % float(cinfo["price"])

	var drop := _roll_instance_meta(raw_winner)
	_inventory.insert(0, drop)
	_last_drop_uid = int(drop["uid"])
	_refresh_balance_ui()

	var rar: int = int(drop["rarity"])
	var rcol: Color = RARITY_COLORS.get(rar, Color.WHITE)
	var st_prefix: String = "StatTrak™ " if bool(drop["stattrak"]) else ""
	var full_title: String = "%s%s | %s" % [st_prefix, str(drop["weapon"]), str(drop["skin"])]
	var price: float = float(drop["price"])

	_drop_title_lbl.text = full_title
	_drop_title_lbl.add_theme_color_override("font_color", rcol.lightened(0.20))
	_drop_meta_lbl.text = "%s • %s (Float %.4f)" % [str(RARITY_NAMES[rar]), str(drop["wear"]), float(drop["float_val"])]
	_drop_price_lbl.text = "$%.2f" % price
	_drop_sell_btn.text = "Продать ($%.2f)" % price
	_drop_sell_btn.visible = true
	_drop_card.add_theme_stylebox_override("panel", _make_box(Color(rcol.r * 0.16, rcol.g * 0.16, rcol.b * 0.16, 0.96), rcol, 10, 2, 10, 8))

	if rar >= Rarity.COVERT:
		sound_requested.emit("case_gold", 1.0)
		rare_drop_unboxed.emit(full_title, str(RARITY_NAMES[rar]), price, rar == Rarity.GOLD)
	else:
		sound_requested.emit("case_drop", 0.85)

func _on_sell_last_drop() -> void:
	if _last_drop_uid == -1:
		return
	for i in range(_inventory.size()):
		if int(_inventory[i]["uid"]) == _last_drop_uid:
			var price: float = float(_inventory[i]["price"])
			_inventory.remove_at(i)
			_last_drop_uid = -1
			add_balance(price)
			_drop_sell_btn.visible = false
			_drop_meta_lbl.text = "Продано за $%.2f!" % price
			sound_requested.emit("phone_pop", 0.8)
			return

func _on_sell_all_inventory() -> void:
	if _inventory.is_empty():
		return
	var total: float = 0.0
	for it in _inventory:
		total += float(it["price"])
	_inventory.clear()
	_last_drop_uid = -1
	_drop_sell_btn.visible = false
	add_balance(total)
	_rebuild_inventory_list()
	sound_requested.emit("case_drop", 0.8)

func _refresh_balance_ui() -> void:
	if _balance_lbl:
		_balance_lbl.text = "$%.2f" % _balance
	if _tab_inv_btn:
		_tab_inv_btn.text = "Инв (%d)" % _inventory.size()
	if _tab_matches_btn:
		_tab_matches_btn.text = "Мэтчи (%d)" % _matches.size()

func _rebuild_inventory_list() -> void:
	if _inv_list_vbox == null:
		return
	for ch in _inv_list_vbox.get_children():
		ch.queue_free()

	var total_val: float = 0.0
	for it in _inventory:
		total_val += float(it["price"])
	_inv_total_lbl.text = "Инвентарь: $%.2f" % total_val

	if _inventory.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Инвентарь пуст.\nОткройте кейсы во вкладке «КЕЙСЫ»!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_style_lbl(empty_lbl, 11, Color(0.58, 0.65, 0.72))
		_inv_list_vbox.add_child(empty_lbl)
		return

	# Sort display copy by price descending so best knives stay on top!
	var sorted := _inventory.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["price"]) > float(b["price"]))

	for it in sorted:
		var rar: int = int(it["rarity"])
		var rcol: Color = RARITY_COLORS.get(rar, Color.WHITE)
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.11, 0.16, 0.96), Color(rcol.r, rcol.g, rcol.b, 0.55), 8, 1, 8, 5))
		_inv_list_vbox.add_child(row_card)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 6)
		row_card.add_child(rh)

		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(4, 32)
		bar.color = rcol
		rh.add_child(bar)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 1)
		rh.add_child(tv)

		var st_p: String = "ST™ " if bool(it["stattrak"]) else ""
		var nm := Label.new()
		nm.text = "%s%s | %s" % [st_p, str(it["weapon"]), str(it["skin"])]
		nm.clip_text = true
		_style_lbl(nm, 11, rcol.lightened(0.25), true)
		tv.add_child(nm)

		var sub := Label.new()
		sub.text = "%s • $%.2f" % [str(it["wear"]), float(it["price"])]
		_style_lbl(sub, 10, Color(0.72, 0.80, 0.86))
		tv.add_child(sub)

		var sbtn := Button.new()
		sbtn.text = "Продать"
		sbtn.custom_minimum_size = Vector2(64, 24)
		sbtn.add_theme_font_size_override("font_size", 10)
		_style_btn(sbtn, Color(0.12, 0.34, 0.22, 0.95), Color(0.32, 0.94, 0.56), 6, 6, 2)
		var uid: int = int(it["uid"])
		sbtn.pressed.connect(func(): _sell_item_by_uid(uid))
		rh.add_child(sbtn)

func _sell_item_by_uid(uid: int) -> void:
	for i in range(_inventory.size()):
		if int(_inventory[i]["uid"]) == uid:
			var p: float = float(_inventory[i]["price"])
			_inventory.remove_at(i)
			if _last_drop_uid == uid:
				_last_drop_uid = -1
				_drop_sell_btn.visible = false
			add_balance(p)
			_rebuild_inventory_list()
			sound_requested.emit("phone_pop", 0.7)
			return

# ==============================================================================
# CLUBNET INTERNET -> POOLMATCH DATING APP (SWIPES, MATCHES & QUICK CHAT!)
# ==============================================================================

func _init_dating_profiles() -> void:
	_dating_profiles = [
		{
			"name": "Алина, 22", "dist": "В этом бильярдном клубе • 14 м",
			"bio": "Люблю американский пул, манговый вейп и тех, кто не фолит на 8-ке 🎱",
			"chance": 0.62, "bg": Color(0.30, 0.11, 0.34), "hair": Color(0.18, 0.09, 0.06),
			"skin": Color(0.96, 0.81, 0.70), "outfit": Color(0.92, 0.24, 0.52), "glasses": false, "long_hair": true,
			"replies": ["Ого, давай партию на желание! 🎱", "Если у тебя правда есть нож — я иду к столу 🔥", "Я уже за барной стойкой, подходи!"],
		},
		{
			"name": "Катя, 24", "dist": "Рядом с клубом • 180 м",
			"bio": "Faceit 9 lvl, ищу напарника в CS2 и покрутить кейсы после катки. Ножи приветствуются 🔪",
			"chance": 0.55, "bg": Color(0.11, 0.22, 0.38), "hair": Color(0.86, 0.70, 0.34),
			"skin": Color(0.97, 0.84, 0.74), "outfit": Color(0.18, 0.64, 0.92), "glasses": true, "long_hair": true,
			"replies": ["Кидай пати, сейчас развалим мираж!", "Карамбит Допплер?! Всё, мы женимся 💍", "Только не ставь весь баланс в автомат 😄"],
		},
		{
			"name": "Вика, 21", "dist": "У барной стойки • 8 м",
			"bio": "Ненавижу, когда тигр переворачивает стол, когда я почти забила 8-ку 🐯✨",
			"chance": 0.68, "bg": Color(0.34, 0.16, 0.10), "hair": Color(0.76, 0.24, 0.14),
			"skin": Color(0.96, 0.82, 0.72), "outfit": Color(0.95, 0.54, 0.18), "glasses": false, "long_hair": true,
			"replies": ["Ахах, погладь тигра и приходи играть!", "Дай попробовать твой вейп с мятой 😎", "Ставлю $50 что обыграю тебя в 8-Ball!"],
		},
		{
			"name": "Диана, 25", "dist": "Центр города • 420 м",
			"bio": "Обожаю стильные клубы, слоты Lucky 8 и парней с ровным ударом с оттяжкой 💎",
			"chance": 0.52, "bg": Color(0.14, 0.26, 0.24), "hair": Color(0.10, 0.08, 0.12),
			"skin": Color(0.90, 0.73, 0.60), "outfit": Color(0.18, 0.80, 0.56), "glasses": false, "long_hair": true,
			"replies": ["Если выбьешь 7-7-7 в автомате — свидание за твой счёт!", "Обожаю уверенных игроков 💫", "Показывай свой лучший винт!"],
		},
		{
			"name": "Соня, 20", "dist": "Через дорогу • 95 м",
			"bio": "Ищу того, кто научит натирать кий мелком и не делать кикс на первом же ударе 💙",
			"chance": 0.72, "bg": Color(0.24, 0.12, 0.42), "hair": Color(0.88, 0.34, 0.68),
			"skin": Color(0.98, 0.85, 0.77), "outfit": Color(0.68, 0.28, 0.96), "glasses": true, "long_hair": false,
			"replies": ["Ура, мэтч!! Научишь меня делать клапштос? 🥰", "Сначала кейсы, потом бильярд!", "Я принесу удачу на джекпот ✨"],
		},
		{
			"name": "Лера, 23", "dist": "VIP-зал • 25 м",
			"bio": "Профи в драке киями. Если сумеешь парировать мой удар — пойду с тобой на кофе ☕⚡",
			"chance": 0.58, "bg": Color(0.34, 0.08, 0.14), "hair": Color(0.24, 0.14, 0.08),
			"skin": Color(0.93, 0.77, 0.65), "outfit": Color(0.88, 0.18, 0.26), "glasses": false, "long_hair": true,
			"replies": ["Ха! Посмотрим, успеешь ли зажать ПКМ 💥", "Окей, ты дерзкий — мне нравится!", "Забей три подряд и кофе твой ☕"],
		},
		{
			"name": "Милана, 26", "dist": "Напротив • 210 м",
			"bio": "Коллекционирую Dragon Lore и победы в 8-Ball. Пиши, если ты не бот 🤖",
			"chance": 0.50, "bg": Color(0.18, 0.20, 0.34), "hair": Color(0.92, 0.82, 0.56),
			"skin": Color(0.95, 0.81, 0.70), "outfit": Color(0.96, 0.78, 0.24), "glasses": true, "long_hair": true,
			"replies": ["Наконец-то нормальный соперник! 🏆", "Покажи инвентарь CS:GO, оценю!", "Встречаемся у 9-футового стола!"],
		},
		{
			"name": "Даша, 22", "dist": "У игрового автомата • 6 м",
			"bio": "Спустила $200 в Lucky 8, но верю в следующий спин! Кто составит компанию? 🎰",
			"chance": 0.75, "bg": Color(0.28, 0.12, 0.26), "hair": Color(0.32, 0.18, 0.10),
			"skin": Color(0.96, 0.82, 0.72), "outfit": Color(0.96, 0.36, 0.66), "glasses": false, "long_hair": false,
			"replies": ["Пошли крутить автомат вместе!! 🎰", "Ого, ты прямо рядом стоишь 😄", "Если выпадет джекпот — делим пополам!"],
		},
	]
	_dating_profiles.shuffle()
	_dating_idx = 0

func _refresh_dating_card() -> void:
	if _dating_profiles.is_empty() or _dating_avatar == null:
		return
	var p: Dictionary = _dating_profiles[_dating_idx % _dating_profiles.size()]
	_dating_avatar.set_profile(p)
	_dating_name_lbl.text = str(p["name"])
	_dating_dist_lbl.text = str(p["dist"])
	_dating_bio_lbl.text = str(p["bio"])

func _on_dating_swipe(is_like: bool, is_super: bool) -> void:
	if _dating_profiles.is_empty():
		return
	var p: Dictionary = _dating_profiles[_dating_idx % _dating_profiles.size()]
	if is_super:
		if not spend_balance(10.0):
			_dating_status_lbl.text = "Нужно $10 для Супер-лайка! Нажми [+$100]."
			sound_requested.emit("foul", 0.5)
			return
	if is_like:
		var matched: bool = is_super or (randf() < float(p.get("chance", 0.6)))
		if matched:
			# Avoid duplicate matches with same person
			var already: bool = false
			for m in _matches:
				if str(m["name"]) == str(p["name"]):
					already = true
					break
			if not already:
				var entry := p.duplicate()
				entry["last_msg"] = "Взаимный лайк! Напиши ей в «Мэтчи» 💬"
				_matches.insert(0, entry)
			add_balance(25.0)
			_dating_status_lbl.text = "💘 ЭТО МЭТЧ с %s! (+$25 бонус!)" % str(p["name"])
			_dating_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.75))
			sound_requested.emit("match_chime", 0.95)
			dating_match_found.emit(str(p["name"]), str(p["dist"]))
		else:
			_dating_status_lbl.text = "Лайк отправлен %s... пока без ответа." % str(p["name"])
			_dating_status_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
			sound_requested.emit("phone_pop", 0.7)
	else:
		_dating_status_lbl.text = "Пропущено. Листаем дальше..."
		_dating_status_lbl.add_theme_color_override("font_color", Color(0.60, 0.68, 0.76))
		sound_requested.emit("phone_pop", 0.55)

	_dating_idx = (_dating_idx + 1) % _dating_profiles.size()
	_refresh_dating_card()
	_refresh_balance_ui()

func _rebuild_matches_list() -> void:
	if _matches_list_vbox == null:
		return
	for ch in _matches_list_vbox.get_children():
		ch.queue_free()

	if _matches.is_empty():
		var el := Label.new()
		el.text = "Пока нет мэтчей.\nОткрой «Сайт ♥» и поставь лайк!"
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		el.autowrap_mode = TextServer.AUTOWRAP_WORD
		_style_lbl(el, 11, Color(0.62, 0.68, 0.76))
		_matches_list_vbox.add_child(el)
		return

	for i in range(_matches.size()):
		var m: Dictionary = _matches[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.09, 0.16, 0.96), Color(1.0, 0.36, 0.64, 0.55), 9, 1, 8, 6))
		_matches_list_vbox.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var top_h := HBoxContainer.new()
		cv.add_child(top_h)

		var nm := Label.new()
		nm.text = "♥ " + str(m["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_lbl(nm, 12, Color(1.0, 0.58, 0.78), true)
		top_h.add_child(nm)

		var chat_btn := Button.new()
		chat_btn.text = "Написать 💬"
		chat_btn.custom_minimum_size = Vector2(82, 24)
		chat_btn.add_theme_font_size_override("font_size", 10)
		_style_btn(chat_btn, Color(0.56, 0.14, 0.36, 0.96), Color(1.0, 0.50, 0.76), 6, 6, 2)
		var m_idx := i
		chat_btn.pressed.connect(func():
			var replies: Array = _matches[m_idx].get("replies", ["Пошли играть в бильярд!"])
			_matches[m_idx]["last_msg"] = "Она: «%s»" % str(replies[randi() % replies.size()])
			sound_requested.emit("match_chime", 0.75)
			_rebuild_matches_list()
		)
		top_h.add_child(chat_btn)

		var msg := Label.new()
		msg.text = str(m.get("last_msg", ""))
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD
		_style_lbl(msg, 10, Color(0.84, 0.88, 0.94))
		cv.add_child(msg)
