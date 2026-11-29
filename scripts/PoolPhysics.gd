class_name PoolPhysics
extends RefCounted

## Simulation-Grade American 8-Ball Pool Physics Engine (1920 Hz / 32 substeps)
## Implements:
## - Exact 2-phase sliding->rolling solid-sphere cloth friction (Alciatore / Marlow equations)
## - Full 3D spin: Follow (topspin), Stun, Draw (backspin), Left/Right English, Swerve (masse curve) & Squirt
## - Contact-patch Coulomb ball-to-ball friction: Collision-Induced Throw (CIT), Spin-Induced Throw (SIT),
##   and Gearing English spin transfer between colliding spheres
## - Speed-dependent K-66 rubber cushion hysteresis, running/check English rebound, and pocket jaw rattle
## - Subtle vertical micro-hop physics on ultra-hard break impacts

class BallState:
	var id: int = 0
	var pos: Vector2 = Vector2.ZERO        # XZ table plane (meters)
	var vel: Vector2 = Vector2.ZERO        # XZ velocity (m/s)
	var height: float = 0.0                # Vertical height above slate (0 = on cloth, >0 = hop, <0 = pocket drop)
	var vel_y: float = 0.0                 # Vertical velocity (m/s)
	var spin: Vector3 = Vector3.ZERO       # Angular velocity (rad/s): x/z roll+draw+follow+swerve, y sidespin
	var quat: Quaternion = Quaternion.IDENTITY
	var pocketed: bool = false
	var dropping: bool = false
	var pocket_id: int = -1

	func reset_motion() -> void:
		vel = Vector2.ZERO
		spin = Vector3.ZERO
		vel_y = 0.0

var balls: Array[BallState] = []
var cushion_segments: Array = []
var pocket_centers: Array[Vector2] = []
var pocket_radii: Array[float] = []

# Per-shot telemetry recorded for WPA 8-Ball rules evaluation
var shot_first_contact: int = -1
var shot_pocketed: Array[Dictionary] = []
var shot_rail_after_contact: bool = false
var shot_break_rail_balls: Dictionary = {}
var pending_audio_events: Array[Dictionary] = []

# Chinese Tiger & chaos upgrade modifiers
var pocket_magnet_scale: float = 1.0
var frost_anti_scratch: bool = false
var frost_saved_cue: bool = false
var table_gravity: Vector2 = Vector2.ZERO      # Tilt gravity pulling balls across table!
var vortex_strength: float = 0.0               # Center pile-up vortex pull (>0 = pull to center)
var cushion_bounce_mult: float = 1.0           # Hyper-bounce pinball cushions (>1.0 = bouncy!)
var explosive_level: int = 0                   # Tiger Shockwave explosion on first cue contact
var explosive_triggered: bool = false
var explosive_pos: Vector2 = Vector2.ZERO
var _explosive_done: bool = false

func _init() -> void:
	cushion_segments = PoolConstants.get_cushion_segments()
	pocket_centers = PoolConstants.get_pocket_centers()
	pocket_radii = PoolConstants.get_pocket_radii()
	for i in range(16):
		var b := BallState.new()
		b.id = i
		balls.append(b)

func get_ball(ball_id: int) -> BallState:
	if ball_id >= 0 and ball_id < balls.size():
		return balls[ball_id]
	return null

func reset_shot_telemetry() -> void:
	shot_first_contact = -1
	shot_pocketed.clear()
	shot_rail_after_contact = false
	shot_break_rail_balls.clear()
	pending_audio_events.clear()

func apply_cue_strike(direction: Vector2, power_01: float, english_xy: Vector2, chalk_01: float = 1.0, power_mult: float = 1.0, spin_mult: float = 1.0) -> bool:
	## direction: unit Vector2 in XZ plane
	## power_01: normalized shot power in [0.0, 1.0]
	## english_xy: tip contact offset in [-0.72, 0.72] where x>0 = right English, y>0 = topspin/follow
	## chalk_01: cue tip chalk level in [0.0, 1.0]; low chalk + heavy spin can cause a miscue!
	## power_mult / spin_mult: upgrade multipliers (1.0 in classic, up to 3.0+ in Chinese Tiger mode!)
	## Returns true if a miscue occurred.
	reset_shot_telemetry()
	frost_saved_cue = false
	explosive_triggered = false
	_explosive_done = false
	var cue := balls[0]
	if cue.pocketed or cue.dropping:
		return false

	var base_dir := direction.normalized()
	var curved_p: float = pow(clampf(power_01, 0.02, 1.0), 1.32)
	var speed: float = lerpf(PoolConstants.MIN_SHOT_SPEED, PoolConstants.MAX_SHOT_SPEED, curved_p) * maxf(0.5, power_mult)

	# Check realistic miscue (КИКС) when hitting with strong English on a dry unchalked tip!
	var spin_mag: float = english_xy.length()
	var is_miscue: bool = false
	if chalk_01 < 0.22 and spin_mag > 0.28 and power_01 > 0.34:
		var miscue_chance: float = clampf((0.24 - chalk_01) * 2.2 * (spin_mag / 0.72), 0.12, 0.68)
		if randf() < miscue_chance:
			is_miscue = true

	if is_miscue:
		var slip_angle: float = signf(english_xy.x if absf(english_xy.x) > 0.05 else (1.0 if randf() > 0.5 else -1.0)) * randf_range(0.18, 0.34)
		var slip_dir := base_dir.rotated(slip_angle).normalized()
		cue.vel = slip_dir * (speed * 0.36)
		cue.height = 0.0
		cue.vel_y = 0.25
		cue.spin = Vector3(randf_range(-12.0, 12.0), randf_range(-20.0, 20.0), randf_range(-12.0, 12.0))
		pending_audio_events.append({
			"type": "miscue",
			"intensity": 0.95,
			"pos": cue.pos,
		})
		return true

	# Authentic subtle cue-ball squirt (deflection opposite side struck, ~0.85 deg max)
	var squirt_rad: float = -english_xy.x * deg_to_rad(0.95) * clampf(power_01 * 1.1, 0.2, 1.0)
	var dir := base_dir.rotated(squirt_rad).normalized()

	cue.vel = dir * speed
	cue.height = 0.0
	cue.vel_y = 0.0
	var r: float = PoolConstants.BALL_RADIUS

	# Natural rolling spin axis for linear velocity dir: omega_roll = (vz/R, 0, -vx/R)
	var roll_axis_x: float = dir.y
	var roll_axis_z: float = -dir.x
	var natural_omega: float = speed / r

	# Chalk grip bonus + Turbo Spin upgrade multiplier!
	var chalk_grip: float = lerpf(0.72, 1.08, clampf(chalk_01, 0.0, 1.0)) * maxf(0.5, spin_mult)
	var follow_omega: float = natural_omega * (english_xy.y * 2.55 * chalk_grip)
	var side_omega: float = english_xy.x * natural_omega * 1.85 * chalk_grip

	# Authentic Swerve / Masse component due to real 4.5-deg cue elevation!
	var cue_elev_sin: float = sin(deg_to_rad(5.5))
	var swerve_omega: float = -side_omega * cue_elev_sin * 1.35

	cue.spin = Vector3(
		roll_axis_x * follow_omega + dir.x * swerve_omega,
		side_omega,
		roll_axis_z * follow_omega + dir.y * swerve_omega
	)

	pending_audio_events.append({
		"type": "cue",
		"intensity": clampf(power_01 * minf(power_mult, 1.4), 0.14, 1.0),
		"pos": cue.pos,
	})
	return false

func is_any_ball_moving() -> bool:
	for b in balls:
		if b.pocketed:
			continue
		if b.dropping or b.height > 0.0005 or absf(b.vel_y) > 0.01:
			return true
		if b.vel.length_squared() > PoolConstants.STOP_SPEED * PoolConstants.STOP_SPEED:
			return true
		if b.spin.length_squared() > 0.18:
			return true
	return false

func step(delta: float) -> void:
	var dt_total: float = minf(delta, 0.033)
	var sub_dt: float = dt_total / float(PoolConstants.SUBSTEPS)
	for _s in range(PoolConstants.SUBSTEPS):
		_substep(sub_dt)

func _substep(dt: float) -> void:
	var r: float = PoolConstants.BALL_RADIUS
	var min_dist: float = r * 2.0
	var min_dist_sq: float = min_dist * min_dist

	# 1. Integrate motion, exact 2-phase sliding/rolling friction, swerve, spin decay & micro-hops
	for b in balls:
		if b.pocketed:
			continue
		if b.dropping:
			_step_dropping_ball(b, dt)
			continue

		b.pos += b.vel * dt

		# Table Tilt gravity & Center Pile-Up Vortex (Chinese Tiger Chaos!)
		if table_gravity.length_squared() > 0.0001:
			b.vel += table_gravity * dt
		if vortex_strength > 0.001:
			var to_c: Vector2 = -b.pos
			var dist_c: float = to_c.length()
			if dist_c > 0.04:
				var radial: Vector2 = to_c / dist_c
				var tang := Vector2(-radial.y, radial.x)
				b.vel += (radial * vortex_strength + tang * (vortex_strength * 0.42)) * dt

		# Subtle 3D vertical micro-hop gravity & slate bounce
		if b.height > 0.0 or b.vel_y > 0.0:
			b.vel_y -= 9.81 * dt
			b.height += b.vel_y * dt
			if b.height <= 0.0:
				b.height = 0.0
				if b.vel_y < -0.18:
					b.vel_y = -b.vel_y * 0.36
				else:
					b.vel_y = 0.0

		# Cloth contact only when resting on felt (height == 0)
		if b.height <= 0.0002:
			# Contact-patch slip velocity: u = v + omega x (0, -R, 0) = (vx + wz*R, vz - wx*R)
			var slip := Vector2(b.vel.x + b.spin.z * r, b.vel.y - b.spin.x * r)
			var slip_len: float = slip.length()

			if slip_len > 0.008:
				# Analytical time to reach pure rolling: t_roll = 2 * |u| / (7 * mu_s * g)
				var a_s: float = PoolConstants.SLIDING_FRICTION
				var t_roll: float = (2.0 * slip_len) / (7.0 * a_s)
				var dt_slide: float = minf(dt, t_roll)
				var slip_dir: Vector2 = slip / slip_len
				var dv: Vector2 = -slip_dir * (a_s * dt_slide)

				b.vel += dv
				var spin_scale: float = 2.5 / r
				b.spin.x += -dv.y * spin_scale
				b.spin.z += dv.x * spin_scale

				# If transitioned to pure rolling inside this substep, apply rolling friction for remaining time
				var dt_rem: float = dt - dt_slide
				if dt_rem > 0.0:
					_apply_pure_rolling_step(b, dt_rem, r)
			else:
				_apply_pure_rolling_step(b, dt, r)

			# Coulomb vertical-axis spin friction (smoothly decelerates English without artificial exponential tail)
			var sy: float = b.spin.y
			var d_sy: float = PoolConstants.SPIN_FRICTION_DECAY * dt
			if absf(sy) <= d_sy:
				b.spin.y = 0.0
			else:
				b.spin.y -= signf(sy) * d_sy

		# Integrate 3D sphere visual quaternion from full angular velocity vector
		var omega_len: float = b.spin.length()
		if omega_len > 0.001:
			var dq := Quaternion(b.spin / omega_len, omega_len * dt)
			b.quat = (dq * b.quat).normalized()

	# 2. Pocket shelf lip & drop detection (with Frost Shield & Pocket Magnet support!)
	for b in balls:
		if b.pocketed or b.dropping:
			continue
		for p_idx in range(pocket_centers.size()):
			var pc: Vector2 = pocket_centers[p_idx]
			var pr: float = pocket_radii[p_idx]
			var d: float = b.pos.distance_to(pc)
			# Frost Shield: bounce cue ball safely away from pocket lip once!
			if b.id == 0 and frost_anti_scratch and d < pr * 1.08:
				var save_dir: Vector2 = (Vector2.ZERO - b.pos).normalized()
				b.pos = pc + (b.pos - pc).normalized() * (pr * 1.18)
				b.vel = save_dir * maxf(b.vel.length() * 0.65, 0.55)
				frost_anti_scratch = false
				frost_saved_cue = true
				pending_audio_events.append({"type": "powerup", "intensity": 0.9, "pos": pc})
				break
			var drop_mult: float = 1.08 if (b.id != 0 and pocket_magnet_scale > 1.01) else 0.94
			if d < pr * drop_mult:
				b.dropping = true
				b.pocket_id = p_idx
				b.vel *= 0.42
				b.vel_y = -0.32
				shot_pocketed.append({"ball_id": b.id, "pocket_id": p_idx})
				pending_audio_events.append({
					"type": "pocket",
					"intensity": clampf(b.vel.length() * 0.5 + 0.45, 0.35, 1.0),
					"pos": pc,
				})
				break
			elif b.id != 0 and pocket_magnet_scale > 1.01 and d < pr * 2.45:
				var to_p_mag: Vector2 = (pc - b.pos) / maxf(d, 0.001)
				b.vel += to_p_mag * (2.6 * pocket_magnet_scale * dt)
			elif d < pr * 1.12 and b.vel.length() < 0.35:
				# Gentle slate shelf chamfer pull near the lip for slow hanging balls
				var to_p: Vector2 = (pc - b.pos) / maxf(d, 0.001)
				b.vel += to_p * (0.65 * dt)

	# 3. Ball-to-ball collisions with 3-pass rack wave solver + real CIT / SIT / Gearing Spin Transfer!
	for _iter in range(3):
		for i in range(balls.size()):
			var a := balls[i]
			if a.pocketed or a.dropping:
				continue
			for j in range(i + 1, balls.size()):
				var b := balls[j]
				if b.pocketed or b.dropping:
					continue
				var delta_p: Vector2 = b.pos - a.pos
				var dist_sq: float = delta_p.length_squared()
				if dist_sq < min_dist_sq and dist_sq > 1e-11:
					var dist: float = sqrt(dist_sq)
					var n: Vector2 = delta_p / dist
					var overlap: float = min_dist - dist
					a.pos -= n * (overlap * 0.501)
					b.pos += n * (overlap * 0.501)

					if a.id == 0 and shot_first_contact == -1:
						shot_first_contact = b.id
					elif b.id == 0 and shot_first_contact == -1:
						shot_first_contact = a.id

					# Tiger Shockwave Explosion on first cue-ball contact!
					if explosive_level > 0 and not _explosive_done and (a.id == 0 or b.id == 0):
						_explosive_done = true
						explosive_triggered = true
						explosive_pos = (a.pos + b.pos) * 0.5
						var blast_r: float = 0.42 + float(explosive_level) * 0.14
						var blast_force: float = 1.65 + float(explosive_level) * 0.85
						for other in balls:
							if other.pocketed or other.dropping or other.id == 0:
								continue
							var dv_b: Vector2 = other.pos - explosive_pos
							var dd: float = dv_b.length()
							if dd < blast_r and dd > 0.005:
								var falloff: float = 1.0 - (dd / blast_r)
								other.vel += (dv_b / dd) * blast_force * falloff
								other.vel_y = maxf(other.vel_y, 0.45 * falloff)
						pending_audio_events.append({"type": "ko", "intensity": 0.9, "pos": explosive_pos})

					var rel_vel: Vector2 = a.vel - b.vel
					var vel_along_n: float = rel_vel.dot(n)
					if vel_along_n > 0.0:
						# Normal elastic impulse (equal masses m=1)
						var j_n: float = 0.5 * (1.0 + PoolConstants.BALL_RESTITUTION) * vel_along_n
						a.vel -= n * j_n
						b.vel += n * j_n

						# Unified 3D Contact-Patch Friction (CIT + SIT + Gearing English + Roll Transfer!)
						var t := Vector2(-n.y, n.x)
						# Contact point on A is +R*n, on B is -R*n
						# Horizontal tangential velocity of contact patch on A: v_A.t - R * omega_A.y
						# Horizontal tangential velocity of contact patch on B: v_B.t + R * omega_B.y
						var v_slip_horiz: float = rel_vel.dot(t) - r * (a.spin.y + b.spin.y)
						# Vertical contact slip from topspin/backspin along collision axis n:
						# (omega x n_3d).y = omega.z * n.x - omega.x * n.y
						var v_slip_vert: float = r * ((a.spin.z * n.x - a.spin.x * n.y) + (b.spin.z * n.x - b.spin.x * n.y))
						var slip_total: float = sqrt(v_slip_horiz * v_slip_horiz + v_slip_vert * v_slip_vert)

						if slip_total > 0.002:
							# Stick-slip threshold for two solid spheres: effective mass factor = 1 / 7
							var j_t_stick: float = slip_total / 7.0
							var j_t_max: float = PoolConstants.BALL_FRICTION * j_n
							var j_t: float = minf(j_t_stick, j_t_max)

							var j_h: float = j_t * (v_slip_horiz / slip_total)
							var j_v: float = j_t * (v_slip_vert / slip_total)

							# Apply linear throw (CIT & SIT!)
							a.vel -= t * j_h
							b.vel += t * j_h

							# Apply Gearing English sidespin transfer to BOTH balls!
							var spin_fac: float = 2.5 / r
							a.spin.y += j_h * spin_fac
							b.spin.y += j_h * spin_fac

							# Apply subtle vertical roll transfer between colliding balls
							var d_roll_x: float = j_v * spin_fac * n.y * 0.45
							var d_roll_z: float = -j_v * spin_fac * n.x * 0.45
							a.spin.x += d_roll_x
							a.spin.z += d_roll_z
							b.spin.x += d_roll_x
							b.spin.z += d_roll_z

						# Tiny realistic micro-hop on explosive break impacts (> 3.9 m/s)
						if vel_along_n > 3.9:
							var hop_v: float = clampf((vel_along_n - 3.9) * 0.09, 0.0, 0.22)
							b.vel_y = maxf(b.vel_y, hop_v)

						if vel_along_n > 0.055:
							pending_audio_events.append({
								"type": "ball",
								"intensity": clampf(vel_along_n / 3.6, 0.07, 1.0),
								"pos": (a.pos + b.pos) * 0.5,
							})

	# 4. Speed-dependent K-66 Cushion & Pocket Jaw Collisions
	for b in balls:
		if b.pocketed or b.dropping:
			continue
		for seg in cushion_segments:
			var a_pt: Vector2 = seg[0]
			var b_pt: Vector2 = seg[1]
			var closest: Vector2 = _closest_point_on_segment(b.pos, a_pt, b_pt)
			var diff: Vector2 = b.pos - closest
			var dist_sq: float = diff.length_squared()
			if dist_sq < r * r and dist_sq > 1e-11:
				var dist: float = sqrt(dist_sq)
				var n: Vector2 = diff / dist
				b.pos = closest + n * (r + 0.00008)

				var vn: float = b.vel.dot(n)
				if vn < 0.0:
					var hit_speed: float = absf(vn)
					var t := Vector2(-n.y, n.x)
					var vt: float = b.vel.dot(t)

					# Real vulcanized rubber hysteresis + optional Hyper-Bounce Pinball Rails!
					var e_cush: float = clampf(0.845 - 0.022 * hit_speed, 0.72, 0.85) * cushion_bounce_mult
					# Cushion nose sits above ball center (h = 1.27R), so topspin slightly aids & backspin slightly checks rebound!
					var roll_into_rail: float = (b.spin.z * n.x - b.spin.x * n.y) * r
					var new_vn: float = hit_speed * e_cush + clampf(roll_into_rail * 0.035, -0.14, 0.14)
					new_vn = clampf(maxf(new_vn, hit_speed * 0.55), 0.0, 14.5)

					# Authentic Cushion Tangential Friction & Running/Check English!
					# Contact slip on cushion wall: v_cush_t = vt + omega_y * R
					var v_slip_cush: float = vt + b.spin.y * r
					var j_n_cush: float = hit_speed + new_vn
					var j_t_cush: float = clampf(v_slip_cush * 0.28, -PoolConstants.CUSHION_FRICTION * j_n_cush, PoolConstants.CUSHION_FRICTION * j_n_cush)

					var new_vt: float = vt - j_t_cush
					b.spin.y -= j_t_cush * (1.85 / r)
					b.spin.y *= 0.86

					b.vel = n * new_vn + t * new_vt
					# Cushion nose imparts slight forward roll matching rebound
					b.spin.x = lerpf(b.spin.x, b.vel.y / r, 0.38)
					b.spin.z = lerpf(b.spin.z, -b.vel.x / r, 0.38)

					if shot_first_contact != -1:
						shot_rail_after_contact = true
					if b.id != 0:
						shot_break_rail_balls[b.id] = true

					if hit_speed > 0.065:
						pending_audio_events.append({
							"type": "cushion",
							"intensity": clampf(hit_speed / 3.4, 0.09, 1.0),
							"pos": closest,
						})

		# Safety bounds so balls entering pocket throats never escape frame
		var max_x: float = PoolConstants.HALF_L + 0.09
		var max_z: float = PoolConstants.HALF_W + 0.09
		if absf(b.pos.x) > max_x or absf(b.pos.y) > max_z:
			var best_p: int = _nearest_pocket(b.pos)
			b.dropping = true
			b.pocket_id = best_p
			b.vel *= 0.3
			b.vel_y = -0.45
			shot_pocketed.append({"ball_id": b.id, "pocket_id": best_p})

func _apply_pure_rolling_step(b: BallState, dt: float, r: float) -> void:
	var speed: float = b.vel.length()
	if speed > PoolConstants.STOP_SPEED:
		var new_speed: float = maxf(0.0, speed - PoolConstants.ROLLING_FRICTION * dt)
		b.vel = b.vel * (new_speed / speed)
		b.spin.x = b.vel.y / r
		b.spin.z = -b.vel.x / r
	else:
		b.vel = Vector2.ZERO
		b.spin.x = 0.0
		b.spin.z = 0.0

func _step_dropping_ball(b: BallState, dt: float) -> void:
	var pc: Vector2 = pocket_centers[b.pocket_id]
	var to_center: Vector2 = pc - b.pos
	b.vel = b.vel.lerp(to_center * 8.2, clampf(dt * 12.5, 0.0, 1.0))
	b.pos += b.vel * dt
	var max_off: float = pocket_radii[b.pocket_id] * 0.46
	var off: Vector2 = b.pos - pc
	if off.length() > max_off:
		b.pos = pc + off.normalized() * max_off
		b.vel *= 0.38

	b.vel_y -= 9.81 * dt
	b.height += b.vel_y * dt

	var omega_len: float = b.spin.length()
	if omega_len > 0.01:
		var dq := Quaternion(b.spin / omega_len, omega_len * dt)
		b.quat = (dq * b.quat).normalized()

	if b.height < -PoolConstants.BALL_DIAMETER * 1.48:
		b.dropping = false
		b.pocketed = true
		b.reset_motion()

func _closest_point_on_segment(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab: Vector2 = b - a
	var denom: float = ab.length_squared()
	if denom < 1e-11:
		return a
	var t: float = clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return a + ab * t

func _nearest_pocket(p: Vector2) -> int:
	var best_idx: int = 0
	var best_d: float = 999.0
	for i in range(pocket_centers.size()):
		var d: float = p.distance_squared_to(pocket_centers[i])
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx

func is_valid_ball_placement(pos: Vector2, ignore_ball_id: int = 0, behind_head_string: bool = false) -> bool:
	var r: float = PoolConstants.BALL_RADIUS
	var margin: float = r + 0.004
	if pos.x < -PoolConstants.HALF_L + margin or pos.x > PoolConstants.HALF_L - margin:
		return false
	if pos.y < -PoolConstants.HALF_W + margin or pos.y > PoolConstants.HALF_W - margin:
		return false
	if behind_head_string and pos.x > PoolConstants.HEAD_STRING_X - 0.002:
		return false
	for i in range(pocket_centers.size()):
		if pos.distance_to(pocket_centers[i]) < pocket_radii[i] + r * 0.6:
			return false
	var min_sep: float = r * 2.0 + 0.002
	for b in balls:
		if b.id == ignore_ball_id or b.pocketed or b.dropping:
			continue
		if pos.distance_to(b.pos) < min_sep:
			return false
	return true

func clamp_placement_to_table(pos: Vector2, behind_head_string: bool) -> Vector2:
	var margin: float = PoolConstants.BALL_RADIUS + 0.006
	var max_x: float = (PoolConstants.HEAD_STRING_X - 0.003) if behind_head_string else (PoolConstants.HALF_L - margin)
	return Vector2(clampf(pos.x, -PoolConstants.HALF_L + margin, max_x), clampf(pos.y, -PoolConstants.HALF_W + margin, PoolConstants.HALF_W - margin))

func find_respot_position(ignore_ball_id: int = -1) -> Vector2:
	var start_x: float = PoolConstants.FOOT_SPOT_X
	var step_x: float = 0.008
	var x: float = start_x
	while x <= PoolConstants.HALF_L - PoolConstants.BALL_RADIUS - 0.01:
		var cand := Vector2(x, 0.0)
		if is_valid_ball_placement(cand, ignore_ball_id, false):
			return cand
		x += step_x
	x = start_x - step_x
	while x >= -PoolConstants.HALF_L + PoolConstants.BALL_RADIUS + 0.01:
		var cand := Vector2(x, 0.0)
		if is_valid_ball_placement(cand, ignore_ball_id, false):
			return cand
		x -= step_x
	return Vector2(0.0, 0.0)

## Exact analytical sphere-cast for aim preview + spin-aware cue-ball exit curve!
func compute_aim_preview(origin: Vector2, dir: Vector2, english_xy: Vector2 = Vector2.ZERO) -> Dictionary:
	var d := dir.normalized()
	var r: float = PoolConstants.BALL_RADIUS
	var hit_r: float = r * 2.0
	var best_t: float = 10.0
	var hit_type: String = "none"
	var hit_ball_id: int = -1
	var hit_normal: Vector2 = Vector2.ZERO

	for b in balls:
		if b.id == 0 or b.pocketed or b.dropping:
			continue
		var oc: Vector2 = origin - b.pos
		var b_coef: float = oc.dot(d)
		var c_coef: float = oc.length_squared() - hit_r * hit_r
		var disc: float = b_coef * b_coef - c_coef
		if disc >= 0.0:
			var t: float = -b_coef - sqrt(disc)
			if t > 0.0005 and t < best_t:
				best_t = t
				hit_type = "ball"
				hit_ball_id = b.id

	for seg in cushion_segments:
		var t_seg: float = _raycast_capsule(origin, d, seg[0], seg[1], r)
		if t_seg > 0.0005 and t_seg < best_t:
			best_t = t_seg
			hit_type = "cushion"
			hit_ball_id = -1
			var hit_pt: Vector2 = origin + d * t_seg
			var cp: Vector2 = _closest_point_on_segment(hit_pt, seg[0], seg[1])
			hit_normal = (hit_pt - cp).normalized()

	for p_idx in range(pocket_centers.size()):
		var pc: Vector2 = pocket_centers[p_idx]
		var pr: float = pocket_radii[p_idx] * 0.9
		var oc: Vector2 = origin - pc
		var b_coef: float = oc.dot(d)
		var c_coef: float = oc.length_squared() - pr * pr
		var disc: float = b_coef * b_coef - c_coef
		if disc >= 0.0:
			var t: float = -b_coef - sqrt(disc)
			if t > 0.0005 and t < best_t:
				best_t = t
				hit_type = "pocket"
				hit_ball_id = -1

	var ghost_pos: Vector2 = origin + d * best_t
	var result := {
		"hit_type": hit_type,
		"ghost_pos": ghost_pos,
		"hit_ball_id": hit_ball_id,
		"target_dir": Vector2.ZERO,
		"cue_deflect_dir": Vector2.ZERO,
		"cue_spin_curve_end": Vector2.ZERO,
		"predicted_pocket": -1,
	}

	if hit_type == "ball" and hit_ball_id != -1:
		var tb := balls[hit_ball_id]
		var target_dir: Vector2 = (tb.pos - ghost_pos).normalized()
		result["target_dir"] = target_dir
		var deflect: Vector2 = d - target_dir * d.dot(target_dir)
		var tang_dir := deflect.normalized() if deflect.length() > 0.04 else Vector2.ZERO
		result["cue_deflect_dir"] = tang_dir
		# Spin-adjusted exit direction preview (Follow curves forward, Draw curves backward!)
		var spin_exit: Vector2 = deflect * 0.24 + d * (english_xy.y * 0.30)
		if spin_exit.length() > 0.02:
			result["cue_spin_curve_end"] = ghost_pos + spin_exit
		result["predicted_pocket"] = _predict_pocket_along_ray(tb.pos, target_dir, hit_ball_id)
	elif hit_type == "cushion":
		var refl: Vector2 = d - 2.0 * d.dot(hit_normal) * hit_normal
		# Reflect English effect visually on cushion rebound preview!
		var t_wall := Vector2(-hit_normal.y, hit_normal.x)
		var eng_adj: Vector2 = (refl - t_wall * (english_xy.x * 0.24)).normalized()
		result["cue_deflect_dir"] = eng_adj

	return result

func _predict_pocket_along_ray(start: Vector2, dir: Vector2, ignore_id: int) -> int:
	var best_t: float = 10.0
	var best_p: int = -1
	var r: float = PoolConstants.BALL_RADIUS
	var max_t: float = 10.0
	for b in balls:
		if b.id == 0 or b.id == ignore_id or b.pocketed or b.dropping:
			continue
		var oc: Vector2 = start - b.pos
		var b_coef: float = oc.dot(dir)
		var c_coef: float = oc.length_squared() - (r * 2.0) * (r * 2.0)
		var disc: float = b_coef * b_coef - c_coef
		if disc >= 0.0:
			var t: float = -b_coef - sqrt(disc)
			if t > 0.001 and t < max_t:
				max_t = t

	for i in range(pocket_centers.size()):
		var pc: Vector2 = pocket_centers[i]
		var pr: float = pocket_radii[i] * 1.15
		var oc: Vector2 = start - pc
		var b_coef: float = oc.dot(dir)
		var c_coef: float = oc.length_squared() - pr * pr
		var disc: float = b_coef * b_coef - c_coef
		if disc >= 0.0:
			var t: float = -b_coef - sqrt(disc)
			if t > 0.001 and t < max_t and t < best_t:
				best_t = t
				best_p = i
	return best_p

func _raycast_capsule(origin: Vector2, dir: Vector2, a: Vector2, b: Vector2, radius: float) -> float:
	var best_t: float = 999.0
	var ab: Vector2 = b - a
	var seg_len: float = ab.length()
	if seg_len > 1e-6:
		var seg_dir: Vector2 = ab / seg_len
		var n := Vector2(-seg_dir.y, seg_dir.x)
		for s in [-1.0, 1.0]:
			var off_n: Vector2 = n * s
			var denom: float = dir.dot(off_n)
			if absf(denom) > 1e-6:
				var p0: Vector2 = a + off_n * radius
				var t: float = (p0 - origin).dot(off_n) / denom
				if t > 0.0005 and t < best_t:
					var hit_pt: Vector2 = origin + dir * t
					var proj: float = (hit_pt - a).dot(seg_dir)
					if proj >= 0.0 and proj <= seg_len:
						best_t = t

	for ep in [a, b]:
		var oc: Vector2 = origin - ep
		var b_coef: float = oc.dot(dir)
		var c_coef: float = oc.length_squared() - radius * radius
		var disc: float = b_coef * b_coef - c_coef
		if disc >= 0.0:
			var t: float = -b_coef - sqrt(disc)
			if t > 0.0005 and t < best_t:
				best_t = t

	return best_t if best_t < 998.0 else -1.0

## Compact binary ball state serialization for LAN multiplayer (< 520 bytes, well below UDP MTU)
func serialize_balls() -> Dictionary:
	var count: int = balls.size()
	var floats := PackedFloat32Array()
	floats.resize(count * 7)
	var flags := PackedByteArray()
	flags.resize(count * 2)
	for i in range(count):
		var b := balls[i]
		var fi: int = i * 7
		floats[fi] = b.pos.x
		floats[fi + 1] = b.pos.y
		floats[fi + 2] = b.height
		floats[fi + 3] = b.quat.x
		floats[fi + 4] = b.quat.y
		floats[fi + 5] = b.quat.z
		floats[fi + 6] = b.quat.w
		var bitmask: int = (1 if b.pocketed else 0) | (2 if b.dropping else 0)
		flags[i * 2] = bitmask
		flags[i * 2 + 1] = clampi(b.pocket_id + 1, 0, 255)
	return {"f": floats, "b": flags}

func apply_serialized_balls(data: Dictionary, snap: bool = true) -> void:
	var floats: PackedFloat32Array = data.get("f", PackedFloat32Array())
	var flags: PackedByteArray = data.get("b", PackedByteArray())
	var count: int = mini(balls.size(), mini(floats.size() / 7, flags.size() / 2))
	for i in range(count):
		var b := balls[i]
		var fi: int = i * 7
		var target_pos := Vector2(floats[fi], floats[fi + 1])
		var target_h: float = floats[fi + 2]
		var target_q := Quaternion(floats[fi + 3], floats[fi + 4], floats[fi + 5], floats[fi + 6]).normalized()
		var bitmask: int = flags[i * 2]
		var pock: bool = (bitmask & 1) != 0
		var drop: bool = (bitmask & 2) != 0
		var pid: int = int(flags[i * 2 + 1]) - 1
		if snap or pock != b.pocketed or b.pos.distance_to(target_pos) > 0.35:
			b.pos = target_pos
			b.height = target_h
			b.quat = target_q
		else:
			b.pos = b.pos.lerp(target_pos, 0.55)
			b.height = lerpf(b.height, target_h, 0.55)
			b.quat = b.quat.slerp(target_q, 0.55).normalized()
		b.pocketed = pock
		b.dropping = drop
		b.pocket_id = pid
		if snap:
			b.reset_motion()
