class_name PoolAI
extends RefCounted

## Smart American 8-Ball Pool AI opponent (Easy / Medium / Pro)
## Evaluates legal targets, ghost-ball angles, line-of-sight obstructions,
## called pockets (especially for 8-ball), ball-in-hand placement, and break shots.

static func choose_ball_in_hand_position(physics: PoolPhysics, rules: PoolRules, player_idx: int) -> Vector2:
	if rules.is_break_shot or rules.behind_head_string:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var cand := Vector2(PoolConstants.HEAD_STRING_X - 0.14, rng.randf_range(-0.18, 0.18))
		if physics.is_valid_ball_placement(cand, 0, true):
			return cand
		return Vector2(PoolConstants.HEAD_STRING_X - 0.14, 0.0)

	# Full-table ball in hand: find the cleanest straight-in shot on a legal target
	var targets := _get_legal_targets(physics, rules, player_idx)
	var pockets := PoolConstants.get_pocket_centers()
	var r: float = PoolConstants.BALL_RADIUS

	var best_pos := Vector2(-0.35, 0.0)
	var best_score: float = -999.0

	for tid in targets:
		var tb := physics.balls[tid]
		for p_idx in range(pockets.size()):
			var pc: Vector2 = pockets[p_idx]
			var to_p: Vector2 = pc - tb.pos
			var dist_p: float = to_p.length()
			if dist_p < 0.05:
				continue
			var p_dir: Vector2 = to_p / dist_p
			if not _is_path_clear(physics, tb.pos, pc, tid, 0):
				continue

			# Ideal cue ball spot: straight behind the ghost ball (0.30m to 0.55m back)
			var ghost: Vector2 = tb.pos - p_dir * (r * 2.0)
			for back_dist in [0.34, 0.48, 0.24]:
				var cand: Vector2 = ghost - p_dir * back_dist
				if physics.is_valid_ball_placement(cand, 0, false):
					if _is_path_clear(physics, cand, ghost, 0, tid):
						var score: float = 2.5 - dist_p * 0.65 - back_dist * 0.3
						if score > best_score:
							best_score = score
							best_pos = cand

	if best_score > -900.0:
		return best_pos

	# Fallback: any valid open spot
	for x in [-0.4, 0.0, 0.4, -0.7, 0.7]:
		for z in [0.0, -0.25, 0.25]:
			var c := Vector2(x, z)
			if physics.is_valid_ball_placement(c, 0, false):
				return c
	return Vector2(0.0, 0.0)

## Computes AI shot parameters: {"dir": Vector2, "power": float, "english": Vector2, "called_pocket": int}
static func compute_shot(physics: PoolPhysics, rules: PoolRules, player_idx: int, difficulty: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cue := physics.balls[0]

	# Break shot: aim slightly off-center into the apex ball at full power
	if rules.is_break_shot:
		var apex_target := Vector2(PoolConstants.FOOT_SPOT_X, rng.randf_range(-0.008, 0.008))
		var dir: Vector2 = (apex_target - cue.pos).normalized()
		return {
			"dir": dir,
			"power": rng.randf_range(0.92, 1.0),
			"english": Vector2(0.0, 0.15),
			"called_pocket": -1,
		}

	var targets := _get_legal_targets(physics, rules, player_idx)
	var pockets := PoolConstants.get_pocket_centers()
	var r: float = PoolConstants.BALL_RADIUS

	var best_shot: Dictionary = {}
	var best_score: float = -9999.0

	for tid in targets:
		var tb := physics.balls[tid]
		for p_idx in range(pockets.size()):
			var pc: Vector2 = pockets[p_idx]
			# Aim slightly inside pocket mouth for cleaner entries
			var aim_pocket: Vector2 = pc.lerp(Vector2(clampf(pc.x, -PoolConstants.HALF_L, PoolConstants.HALF_L), clampf(pc.y, -PoolConstants.HALF_W, PoolConstants.HALF_W)), 0.12)
			var to_p: Vector2 = aim_pocket - tb.pos
			var dist_tp: float = to_p.length()
			if dist_tp < 0.03:
				continue
			var p_dir: Vector2 = to_p / dist_tp

			# Ghost ball position
			var ghost: Vector2 = tb.pos - p_dir * (r * 2.0)
			var to_ghost: Vector2 = ghost - cue.pos
			var dist_cg: float = to_ghost.length()
			if dist_cg < 0.02:
				continue
			var shot_dir: Vector2 = to_ghost / dist_cg

			# Cut angle check (dot product between cue direction and target-to-pocket direction)
			var cut_cos: float = shot_dir.dot(p_dir)
			if cut_cos < 0.22:
				continue  # Impossible back-cut or >77° cut

			# Verify clear path cue -> ghost and target -> pocket
			if not _is_path_clear(physics, cue.pos, ghost, 0, tid):
				continue
			if not _is_path_clear(physics, tb.pos, pc, tid, 0):
				continue

			# Score shot quality
			var score: float = cut_cos * 3.4 - dist_tp * 0.85 - dist_cg * 0.45
			# Slight preference for corner pockets on thinner cuts
			if p_idx == 1 or p_idx == 4:
				if cut_cos < 0.65:
					score -= 0.45

			# Check scratch risk (if cue deflection line points straight into a pocket)
			var deflect: Vector2 = shot_dir - p_dir * cut_cos
			if deflect.length() > 0.08:
				var def_dir := deflect.normalized()
				for sp in pockets:
					var to_sp := sp - ghost
					if to_sp.length() > 0.05 and def_dir.dot(to_sp.normalized()) > 0.985:
						score -= 1.2

			if score > best_score:
				best_score = score
				var power: float = clampf(0.30 + (dist_cg + dist_tp) * 0.24 + (1.0 - cut_cos) * 0.22, 0.28, 0.86)
				best_shot = {
					"dir": shot_dir,
					"power": power,
					"english": Vector2.ZERO,
					"called_pocket": p_idx,
				}

	# If a good direct pot exists, apply difficulty-scaled accuracy and slight spin
	if not best_shot.is_empty():
		var spread_deg: float = 2.6
		var english := Vector2.ZERO
		match difficulty:
			PoolConstants.AIDifficulty.EASY:
				spread_deg = 3.2
			PoolConstants.AIDifficulty.MEDIUM:
				spread_deg = 1.25
				english = Vector2(0.0, rng.randf_range(-0.15, 0.25))
			PoolConstants.AIDifficulty.PRO:
				spread_deg = 0.28
				english = Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.22, 0.30))

		var jitter: float = deg_to_rad(rng.randf_range(-spread_deg, spread_deg))
		best_shot["dir"] = (best_shot["dir"] as Vector2).rotated(jitter).normalized()
		best_shot["english"] = english
		return best_shot

	# Fallback: No direct pot -> aim cleanly at any unobstructed legal target ball (or rail kick)
	var best_safe_dir := Vector2.RIGHT
	var best_safe_dist: float = 999.0
	var found_direct: bool = false
	for tid in targets:
		var tb := physics.balls[tid]
		var d: float = cue.pos.distance_to(tb.pos)
		if _is_path_clear(physics, cue.pos, tb.pos, 0, tid) and d < best_safe_dist:
			best_safe_dist = d
			best_safe_dir = (tb.pos - cue.pos).normalized()
			found_direct = true

	if not found_direct and not targets.is_empty():
		# Simple one-rail kick attempt toward first legal target
		var tb := physics.balls[targets[0]]
		var mirror_top := Vector2(tb.pos.x, -PoolConstants.TABLE_WIDTH - tb.pos.y)
		var mirror_bot := Vector2(tb.pos.x, PoolConstants.TABLE_WIDTH - tb.pos.y)
		var cand_top: Vector2 = (mirror_top - cue.pos).normalized()
		var cand_bot: Vector2 = (mirror_bot - cue.pos).normalized()
		best_safe_dir = cand_top if absf(tb.pos.y) < 0.0 else cand_bot

	return {
		"dir": best_safe_dir,
		"power": 0.56,
		"english": Vector2.ZERO,
		"called_pocket": 0 if rules.is_player_on_eight(physics, player_idx) else -1,
	}

static func choose_decision(kind: String) -> String:
	if kind == "8ball_break":
		return "respot"
	elif kind == "8ball_break_scratch":
		return "respot"
	elif kind == "illegal_break":
		return "rebreak"
	return "respot"

static func _get_legal_targets(physics: PoolPhysics, rules: PoolRules, player_idx: int) -> Array[int]:
	var list: Array[int] = []
	for id in range(1, 16):
		var b := physics.balls[id]
		if b.pocketed or b.dropping:
			continue
		if rules.is_legal_first_target(physics, player_idx, id):
			list.append(id)
	return list

static func _is_path_clear(physics: PoolPhysics, from_pt: Vector2, to_pt: Vector2, ignore_a: int, ignore_b: int) -> bool:
	var ab: Vector2 = to_pt - from_pt
	var len_sq: float = ab.length_squared()
	if len_sq < 1e-6:
		return true
	var clearance: float = PoolConstants.BALL_DIAMETER * 0.98
	var clearance_sq: float = clearance * clearance
	for b in physics.balls:
		if b.id == ignore_a or b.id == ignore_b or b.pocketed or b.dropping:
			continue
		var t: float = clampf((b.pos - from_pt).dot(ab) / len_sq, 0.0, 1.0)
		var proj: Vector2 = from_pt + ab * t
		if proj.distance_squared_to(b.pos) < clearance_sq:
			return false
	return true
