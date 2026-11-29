class_name ProMeshGen
extends RefCounted

## Procedural High-Craft Sculpted Mesh & PBR Texture Generator
## Generates smooth lathed solids of revolution, elliptical anatomical lofts
## (limbs, torsos, shoes, fingers, turned wood legs), and crisp procedural
## fabric, leather, maple wood, and soft radial shadow textures.

static var _cache: Dictionary = {}

## Builds a smooth surface of revolution around the Y axis from profile points [Vector2(radius, y), ...]
static func make_lathe(profile: Array[Vector2], segments: int = 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := profile.size()
	if rows < 2:
		return ArrayMesh.new()

	for r in range(rows - 1):
		var p0: Vector2 = profile[r]
		var p1: Vector2 = profile[r + 1]
		var v0: float = float(r) / float(rows - 1)
		var v1: float = float(r + 1) / float(rows - 1)
		for s in range(segments):
			var u0: float = float(s) / float(segments)
			var u1: float = float(s + 1) / float(segments)
			var a0: float = u0 * TAU
			var a1: float = u1 * TAU
			var c0: float = cos(a0); var s0: float = sin(a0)
			var c1: float = cos(a1); var s1: float = sin(a1)

			var v_bl := Vector3(p0.x * c0, p0.y, p0.x * s0)
			var v_br := Vector3(p0.x * c1, p0.y, p0.x * s1)
			var v_tr := Vector3(p1.x * c1, p1.y, p1.x * s1)
			var v_tl := Vector3(p1.x * c0, p1.y, p1.x * s0)

			st.set_smooth_group(0)
			if p0.x > 0.0002:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(v_bl)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(v_tr)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(v_br)
			if p1.x > 0.0002:
				st.set_uv(Vector2(u0, v0)); st.add_vertex(v_bl)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(v_tl)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(v_tr)

	st.generate_normals()
	return st.commit()

## Builds a smooth anatomical elliptical loft along Y from rings:
## Each ring is a Dictionary: {"y": float, "rx": float, "rz": float, "ox": float, "oz": float}
static func make_elliptical_loft(rings: Array[Dictionary], segments: int = 24, cap_bottom: bool = true, cap_top: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := rings.size()
	if rows < 2:
		return ArrayMesh.new()

	for r in range(rows - 1):
		var r0: Dictionary = rings[r]
		var r1: Dictionary = rings[r + 1]
		var y0: float = r0["y"]; var rx0: float = r0["rx"]; var rz0: float = r0["rz"]
		var ox0: float = r0.get("ox", 0.0); var oz0: float = r0.get("oz", 0.0)
		var y1: float = r1["y"]; var rx1: float = r1["rx"]; var rz1: float = r1["rz"]
		var ox1: float = r1.get("ox", 0.0); var oz1: float = r1.get("oz", 0.0)
		var v0: float = float(r) / float(rows - 1)
		var v1: float = float(r + 1) / float(rows - 1)

		for s in range(segments):
			var u0: float = float(s) / float(segments)
			var u1: float = float(s + 1) / float(segments)
			var a0: float = u0 * TAU
			var a1: float = u1 * TAU
			var c0: float = cos(a0); var s0: float = sin(a0)
			var c1: float = cos(a1); var s1: float = sin(a1)

			var v_bl := Vector3(ox0 + rx0 * c0, y0, oz0 + rz0 * s0)
			var v_br := Vector3(ox0 + rx0 * c1, y0, oz0 + rz0 * s1)
			var v_tr := Vector3(ox1 + rx1 * c1, y1, oz1 + rz1 * s1)
			var v_tl := Vector3(ox1 + rx1 * c0, y1, oz1 + rz1 * s0)

			st.set_smooth_group(0)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(v_bl)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(v_tr)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(v_br)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(v_bl)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(v_tl)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(v_tr)

	if cap_bottom:
		var rb: Dictionary = rings[0]
		var cb := Vector3(rb.get("ox", 0.0), rb["y"], rb.get("oz", 0.0))
		for s in range(segments):
			var a0: float = float(s) / float(segments) * TAU
			var a1: float = float(s + 1) / float(segments) * TAU
			var p0 := Vector3(cb.x + rb["rx"] * cos(a0), cb.y, cb.z + rb["rz"] * sin(a0))
			var p1 := Vector3(cb.x + rb["rx"] * cos(a1), cb.y, cb.z + rb["rz"] * sin(a1))
			st.set_smooth_group(1)
			st.add_vertex(cb); st.add_vertex(p0); st.add_vertex(p1)

	if cap_top:
		var rt: Dictionary = rings[rows - 1]
		var ct := Vector3(rt.get("ox", 0.0), rt["y"], rt.get("oz", 0.0))
		for s in range(segments):
			var a0: float = float(s) / float(segments) * TAU
			var a1: float = float(s + 1) / float(segments) * TAU
			var p0 := Vector3(ct.x + rt["rx"] * cos(a0), ct.y, ct.z + rt["rz"] * sin(a0))
			var p1 := Vector3(ct.x + rt["rx"] * cos(a1), ct.y, ct.z + rt["rz"] * sin(a1))
			st.set_smooth_group(2)
			st.add_vertex(ct); st.add_vertex(p1); st.add_vertex(p0)

	st.generate_normals()
	return st.commit()

## Smooth tapered anatomical limb (rounded hemisphere caps + subtle muscle contour)
static func make_tapered_limb(length: float, r_top: float, r_mid: float, r_bot: float, segments: int = 18) -> ArrayMesh:
	var prof: Array[Vector2] = [
		Vector2(0.0005, -length * 0.5 - r_bot * 0.65),
		Vector2(r_bot * 0.72, -length * 0.5 - r_bot * 0.35),
		Vector2(r_bot, -length * 0.5),
		Vector2(lerpf(r_bot, r_mid, 0.55), -length * 0.18),
		Vector2(r_mid, length * 0.08),
		Vector2(lerpf(r_mid, r_top, 0.6), length * 0.34),
		Vector2(r_top, length * 0.5),
		Vector2(r_top * 0.72, length * 0.5 + r_top * 0.35),
		Vector2(0.0005, length * 0.5 + r_top * 0.65),
	]
	return make_lathe(prof, segments)

## Soft Gaussian radial contact shadow texture for pool balls (replaces harsh dark disc!)
static func get_soft_shadow_texture() -> ImageTexture:
	if _cache.has("soft_shadow"):
		return _cache["soft_shadow"]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var r2: float = dx * dx + dy * dy
			var alpha: float = clampf(exp(-r2 * 3.4) * 0.56 - 0.02, 0.0, 0.56)
			if r2 >= 0.96:
				alpha = 0.0
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, alpha))
	var tex := ImageTexture.create_from_image(img)
	_cache["soft_shadow"] = tex
	return tex

## Fine woven suit/vest cloth texture for realistic billiards player attire
static func get_fabric_texture(base_col: Color) -> ImageTexture:
	var key := "fab_" + base_col.to_html()
	if _cache.has(key):
		return _cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			# Herringbone / diagonal twill weave pattern
			var diag: float = sin(float(x + y) * 1.15) * 0.035 + sin(float(x - y) * 0.55) * 0.02
			var thread: float = ((x + y) % 2) * 0.02 - 0.01
			var f: float = clampf(1.0 + diag + thread, 0.78, 1.18)
			img.set_pixel(x, y, Color(base_col.r * f, base_col.g * f, base_col.b * f, 1.0))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

## Warm maple wood texture for high-craft pro pool cues
static func get_maple_wood_texture() -> ImageTexture:
	if _cache.has("maple"):
		return _cache["maple"]
	var w: int = 128
	var h: int = 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c_light := Color(0.90, 0.78, 0.57)
	var c_dark := Color(0.76, 0.61, 0.39)
	for y in range(h):
		for x in range(w):
			var ring: float = sin(float(x) * 0.35 + sin(float(y) * 0.045) * 2.4) * 0.5 + 0.5
			var streak: float = sin(float(x) * 1.45) * 0.08
			img.set_pixel(x, y, c_light.lerp(c_dark, clampf(ring * 0.55 + streak, 0.0, 1.0)))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache["maple"] = tex
	return tex

## Subtle watch dial texture for the player's first-person chronograph wristwatch
static func get_watch_dial_texture() -> ImageTexture:
	if _cache.has("watch_dial"):
		return _cache["watch_dial"]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(32.0, 32.0)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d := p.distance_to(c)
			var col := Color(0.08, 0.11, 0.14)
			if d > 28.0:
				col = Color(0.84, 0.70, 0.32)
			elif d > 22.0 and d < 26.5:
				var ang := atan2(p.y - c.y, p.x - c.x)
				var tick := absf(sin(ang * 6.0))
				if tick < 0.14:
					col = Color(0.92, 0.84, 0.55)
			elif d < 3.0:
				col = Color(0.90, 0.78, 0.40)
			img.set_pixel(x, y, col)
	# Hour & minute hands (10:10 classic luxury watch pose)
	for t in range(18):
		var ft := float(t)
		img.set_pixel(int(32.0 - ft * 0.72), int(32.0 - ft * 0.48), Color(0.95, 0.90, 0.70))
		img.set_pixel(int(32.0 + ft * 0.85), int(32.0 - ft * 0.52), Color(0.95, 0.90, 0.70))
	var tex := ImageTexture.create_from_image(img)
	_cache["watch_dial"] = tex
	return tex

## Sculpted classical turned baluster pool table leg
static func make_turned_table_leg() -> ArrayMesh:
	var prof: Array[Vector2] = [
		Vector2(0.001, -0.28),
		Vector2(0.068, -0.278),
		Vector2(0.064, -0.22),
		Vector2(0.052, -0.17),
		Vector2(0.066, -0.12),
		Vector2(0.054, -0.05),
		Vector2(0.078, 0.04),
		Vector2(0.086, 0.12),
		Vector2(0.064, 0.18),
		Vector2(0.088, 0.22),
		Vector2(0.092, 0.28),
		Vector2(0.001, 0.28),
	]
	return make_lathe(prof, 28)
