class_name BallTextureGen
extends RefCounted

## Generates crisp, anti-aliased Aramith-style 3D sphere textures for all 16 pool balls
## plus subtle procedural worsted felt texture for the table cloth.

const TEX_W: int = 1024
const TEX_H: int = 512
const IVORY := Color(0.972, 0.958, 0.916)
const INK := Color(0.05, 0.05, 0.06)
const MEASLES_RED := Color(0.80, 0.10, 0.10)

static var _ball_materials: Dictionary = {}
static var _ball_icons: Dictionary = {}

static func get_ball_material(ball_id: int) -> StandardMaterial3D:
	if _ball_materials.has(ball_id):
		return _ball_materials[ball_id]

	var tex := _create_ball_texture(ball_id)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.055
	mat.metallic = 0.03
	mat.metallic_specular = 0.72
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.clearcoat_roughness = 0.035
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ball_materials[ball_id] = mat
	return mat

static func _create_ball_texture(ball_id: int) -> ImageTexture:
	var img := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	var base_color := PoolConstants.get_ball_color(ball_id)
	var is_stripe := PoolConstants.is_stripe(ball_id)

	if ball_id == 0:
		# Pro-Cup measles cue ball: 6 red dots at ±X, ±Y, ±Z in 3D sphere space
		var cw: int = 256
		var ch: int = 128
		var cimg := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
		cimg.fill(IVORY)
		var dot_dirs: Array[Vector3] = [
			Vector3(1, 0, 0), Vector3(-1, 0, 0),
			Vector3(0, 1, 0), Vector3(0, -1, 0),
			Vector3(0, 0, 1), Vector3(0, 0, -1),
		]
		var dot_cos_inner: float = cos(0.115)
		var dot_cos_outer: float = cos(0.138)
		for y in range(ch):
			var theta: float = (float(y) + 0.5) / float(ch) * PI
			var sin_t: float = sin(theta)
			var cos_t: float = cos(theta)
			for x in range(cw):
				var phi: float = (float(x) + 0.5) / float(cw) * TAU
				var n := Vector3(sin_t * cos(phi), cos_t, sin_t * sin(phi))
				for d in dot_dirs:
					var dp: float = n.dot(d)
					if dp > dot_cos_outer:
						var t: float = clampf((dp - dot_cos_outer) / (dot_cos_inner - dot_cos_outer), 0.0, 1.0)
						cimg.set_pixel(x, y, IVORY.lerp(MEASLES_RED, t))
						break
		cimg.generate_mipmaps()
		return ImageTexture.create_from_image(cimg)

	# Numbered balls 1..15: fast native fill + localized ultra-sharp 1024x512 medallion rendering
	var c1 := Vector2(TEX_W * 0.25, TEX_H * 0.5)
	var c2 := Vector2(TEX_W * 0.75, TEX_H * 0.5)
	var med_r: float = 68.0
	var stripe_half_h: int = 110

	if is_stripe:
		img.fill(IVORY)
		var y0: int = int(TEX_H * 0.5) - stripe_half_h
		var h_band: int = stripe_half_h * 2
		img.fill_rect(Rect2i(0, y0, TEX_W, h_band), base_color)
		# Subtle anti-aliased phenolic seam border
		var edge_col := base_color.lerp(IVORY, 0.5)
		img.fill_rect(Rect2i(0, y0 - 1, TEX_W, 1), edge_col)
		img.fill_rect(Rect2i(0, y0 + h_band, TEX_W, 1), edge_col)
	else:
		img.fill(base_color)

	# Precompute glyph segments for the number string (scaled 2x for 1024x512)
	var num_str := str(ball_id)
	var glyphs := _build_number_primitives(num_str)
	var box_r: int = int(med_r) + 4

	for center in [c1, c2]:
		var cx: int = int(center.x)
		var cy: int = int(center.y)
		for y in range(cy - box_r, cy + box_r + 1):
			for x in range(cx - box_r, cx + box_r + 1):
				var local := Vector2(float(x) - center.x, float(y) - center.y)
				var d_med: float = local.length()
				if d_med <= med_r + 2.0:
					var col := base_color
					var m_alpha: float = clampf((med_r + 1.0 - d_med) / 2.0, 0.0, 1.0)
					var rim_col := IVORY
					if ball_id != 8 and d_med > med_r - 3.6:
						rim_col = IVORY.lerp(Color(0.84, 0.81, 0.74), 0.35)
					col = col.lerp(rim_col, m_alpha)

					if d_med < med_r - 3.0:
						var sdf: float = _eval_primitives_sdf(local * 0.5, glyphs)
						if sdf < 0.9:
							var ink_alpha: float = clampf((0.45 - sdf) / 0.9, 0.0, 1.0)
							col = col.lerp(INK, ink_alpha)
					img.set_pixel(x, y, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Build list of capsule / arc SDF primitives for crisp bold pool numbers
static func _build_number_primitives(num_str: String) -> Array:
	var prims: Array = []
	var count := num_str.length()
	var scale: float = 16.5 if count == 1 else 13.5
	var spacing: float = 0.0 if count == 1 else 16.0
	var start_x: float = -spacing * 0.5 * float(count - 1)
	var stroke: float = 3.2 if count == 1 else 2.65
	var y_off: float = -1.5 if (num_str == "6" or num_str == "9") else 0.0

	for i in range(count):
		var ch := num_str[i]
		var cx: float = start_x + float(i) * spacing
		if count == 2 and ch == "1":
			cx += 1.5
		_add_digit_prims(prims, ch, Vector2(cx, y_off), scale, stroke)

	# Classic Aramith underline beneath 6 and 9
	if num_str == "6" or num_str == "9":
		prims.append({
			"type": "seg",
			"a": Vector2(-8.5, 20.5),
			"b": Vector2(8.5, 20.5),
			"r": 2.0,
		})

	return prims

static func _add_digit_prims(prims: Array, ch: String, c: Vector2, s: float, r: float) -> void:
	# Normalized coordinates: x in [-0.55, 0.55], y in [-1.0, 1.0] (y down)
	match ch:
		"0":
			prims.append({"type": "oval", "c": c, "rx": 0.48 * s, "ry": 0.88 * s, "r": r})
		"1":
			prims.append({"type": "seg", "a": c + Vector2(0.05, -0.88) * s, "b": c + Vector2(0.05, 0.88) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(-0.34, -0.52) * s, "b": c + Vector2(0.05, -0.88) * s, "r": r * 0.92})
			prims.append({"type": "seg", "a": c + Vector2(-0.36, 0.88) * s, "b": c + Vector2(0.42, 0.88) * s, "r": r * 0.9})
		"2":
			prims.append({"type": "arc", "c": c + Vector2(0.0, -0.44) * s, "rad": 0.44 * s, "a0": -PI, "a1": 0.35, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(0.41, -0.28) * s, "b": c + Vector2(-0.46, 0.88) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(-0.46, 0.88) * s, "b": c + Vector2(0.48, 0.88) * s, "r": r})
		"3":
			prims.append({"type": "arc", "c": c + Vector2(-0.02, -0.45) * s, "rad": 0.43 * s, "a0": -PI * 0.85, "a1": PI * 0.5, "r": r})
			prims.append({"type": "arc", "c": c + Vector2(-0.02, 0.43) * s, "rad": 0.45 * s, "a0": -PI * 0.5, "a1": PI * 0.88, "r": r})
		"4":
			prims.append({"type": "seg", "a": c + Vector2(0.24, -0.88) * s, "b": c + Vector2(0.24, 0.88) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(0.24, -0.88) * s, "b": c + Vector2(-0.48, 0.25) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(-0.48, 0.25) * s, "b": c + Vector2(0.50, 0.25) * s, "r": r})
		"5":
			prims.append({"type": "seg", "a": c + Vector2(0.42, -0.88) * s, "b": c + Vector2(-0.38, -0.88) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(-0.38, -0.88) * s, "b": c + Vector2(-0.42, -0.10) * s, "r": r})
			prims.append({"type": "arc", "c": c + Vector2(0.0, 0.36) * s, "rad": 0.50 * s, "a0": -PI * 0.72, "a1": PI * 0.82, "r": r})
		"6":
			prims.append({"type": "arc", "c": c + Vector2(0.02, 0.38) * s, "rad": 0.48 * s, "a0": 0.0, "a1": TAU, "r": r})
			prims.append({"type": "arc", "c": c + Vector2(0.18, -0.05) * s, "rad": 0.72 * s, "a0": -PI * 0.95, "a1": -PI * 0.32, "r": r})
		"7":
			prims.append({"type": "seg", "a": c + Vector2(-0.46, -0.88) * s, "b": c + Vector2(0.46, -0.88) * s, "r": r})
			prims.append({"type": "seg", "a": c + Vector2(0.46, -0.88) * s, "b": c + Vector2(-0.16, 0.88) * s, "r": r})
		"8":
			prims.append({"type": "arc", "c": c + Vector2(0.0, -0.46) * s, "rad": 0.41 * s, "a0": 0.0, "a1": TAU, "r": r})
			prims.append({"type": "arc", "c": c + Vector2(0.0, 0.42) * s, "rad": 0.46 * s, "a0": 0.0, "a1": TAU, "r": r})
		"9":
			prims.append({"type": "arc", "c": c + Vector2(-0.02, -0.38) * s, "rad": 0.48 * s, "a0": 0.0, "a1": TAU, "r": r})
			prims.append({"type": "arc", "c": c + Vector2(-0.18, 0.05) * s, "rad": 0.72 * s, "a0": PI * 0.05, "a1": PI * 0.68, "r": r})

static func _eval_primitives_sdf(p: Vector2, prims: Array) -> float:
	var best: float = 999.0
	for pr in prims:
		var d: float = 999.0
		var t: String = pr["type"]
		if t == "seg":
			d = _sd_segment(p, pr["a"], pr["b"]) - pr["r"]
		elif t == "arc":
			d = _sd_arc(p, pr["c"], pr["rad"], pr["a0"], pr["a1"]) - pr["r"]
		elif t == "oval":
			var q: Vector2 = p - pr["c"]
			var rx: float = pr["rx"]
			var ry: float = pr["ry"]
			var k: float = Vector2(q.x / rx, q.y / ry).length()
			d = absf(k - 1.0) * minf(rx, ry) - pr["r"]
		if d < best:
			best = d
	return best

static func _sd_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa: Vector2 = p - a
	var ba: Vector2 = b - a
	var denom: float = ba.dot(ba)
	if denom < 0.0001:
		return pa.length()
	var h: float = clampf(pa.dot(ba) / denom, 0.0, 1.0)
	return (pa - ba * h).length()

static func _sd_arc(p: Vector2, c: Vector2, rad: float, a0: float, a1: float) -> float:
	var q: Vector2 = p - c
	if a1 - a0 >= TAU - 0.01:
		return absf(q.length() - rad)
	var ang: float = atan2(q.y, q.x)
	# Normalize angle relative to [a0, a1]
	var mid: float = (a0 + a1) * 0.5
	var half: float = (a1 - a0) * 0.5
	var diff: float = wrapf(ang - mid, -PI, PI)
	if absf(diff) <= half:
		return absf(q.length() - rad)
	var e0 := c + Vector2(cos(a0), sin(a0)) * rad
	var e1 := c + Vector2(cos(a1), sin(a1)) * rad
	return minf(p.distance_to(e0), p.distance_to(e1))

## Procedural fine worsted Simonis-style pool cloth texture
static func create_felt_texture(base_col: Color, dark_col: Color) -> ImageTexture:
	var size: int = 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8008135
	for y in range(size):
		for x in range(size):
			var weave: float = (sin(float(x) * 1.57) * 0.5 + 0.5) * 0.03 + (sin(float(y) * 1.57) * 0.5 + 0.5) * 0.03
			var grain: float = rng.randf_range(-0.025, 0.025)
			var f: float = clampf(0.18 + weave + grain, 0.0, 1.0)
			var c: Color = base_col.lerp(dark_col, f)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Procedural rich mahogany wood grain texture for rails
static func create_wood_texture() -> ImageTexture:
	var w: int = 256
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var wood_a := Color(0.24, 0.10, 0.045)
	var wood_b := Color(0.13, 0.05, 0.022)
	for y in range(h):
		for x in range(w):
			var v: float = sin(float(y) * 0.28 + sin(float(x) * 0.06) * 2.2) * 0.5 + 0.5
			var fine: float = sin(float(y) * 1.4 + float(x) * 0.03) * 0.12
			var c := wood_a.lerp(wood_b, clampf(v * 0.72 + fine + 0.1, 0.0, 1.0))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
