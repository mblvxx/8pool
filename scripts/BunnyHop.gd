class_name BunnyHop
extends RefCounted

## CS:GO-style bunny hop movement, fully decoupled from Main.gd.
## Main.gd keeps its own custom walk physics (no CharacterBody3D) and calls
## process_movement() every frame, feeding input + floor state.

const CAP_MULT: float = 3.5            # hard cap: max horizontal speed = 3.5x walk
const GROUND_ACCEL: float = 12.0       # ground acceleration factor (per second)
const FRICTION: float = 8.5            # ground friction decay per second
const AIR_ACCEL_DEFAULT: float = 22.0  # air-strafe acceleration (m/s^2 toward wish dir)
const AIR_SPEED_CAP: float = 0.85      # Quake-style projection cap (m/s)

var enabled: bool = true
var auto_bhop: bool = true             # jump instantly on landing while jump held

var bhop_speed: float = 0.0            # accumulated horizontal speed (m/s)
var bhop_dir: Vector2 = Vector2.ZERO   # current horizontal direction (unit vector)
var air_accel: float = AIR_ACCEL_DEFAULT
var max_ground_speed: float = 0.0      # refreshed each frame: base_walk_speed * sprint_mult

var _jump_held: bool = false
var _was_on_floor: bool = true


## Pure per-frame movement update. Returns:
##   velocity: Vector2   — horizontal velocity to apply (before collision resolve)
##   jumped: bool        — true this frame (auto-bhop triggered a jump on landing)
##   speed_mult: float   — current speed / base_walk_speed (for FOV/HUD/bob)
func process_movement(delta: float, input_dir: Vector2, mouse_yaw_delta: float,
		is_on_floor: bool, base_walk_speed: float, sprint_mult: float) -> Dictionary:
	max_ground_speed = base_walk_speed * sprint_mult

	if not enabled:
		return _fallback(input_dir, is_on_floor, base_walk_speed, sprint_mult)

	var wish := _wish_direction(input_dir, mouse_yaw_delta)
	var jumped := false

	if is_on_floor:
		if auto_bhop and _jump_held and not _was_on_floor:
			pass  # jump already processed by Main.gd when leaving ground
		if auto_bhop and _jump_held:
			# Auto-bhop: jump the very frame we touch ground, keep full speed,
			# skip friction this frame (that is the whole bhop trick).
			jumped = true
			bhop_speed = clampf(bhop_speed, 0.0, base_walk_speed * CAP_MULT)
		else:
			bhop_speed = _apply_friction(bhop_speed, delta)
			if wish.length_squared() > 0.001:
				bhop_speed = _accelerate(bhop_speed, wish, max_ground_speed, GROUND_ACCEL, delta)
				bhop_speed = minf(bhop_speed, max_ground_speed)
	else:
		# Air-strafe: Quake/CS:GO acceleration model.
		if wish.length_squared() > 0.001:
			_air_accelerate(wish, delta)

	# Takeoff: preserve the exact ground speed into the air (no jump speed loss).
	if not is_on_floor and _was_on_floor:
		if bhop_speed < 0.01 and input_dir.length_squared() > 0.001:
			bhop_speed = max_ground_speed * input_dir.length()
			bhop_dir = wish.normalized()

	bhop_speed = clampf(bhop_speed, 0.0, base_walk_speed * CAP_MULT)
	if bhop_speed > 0.01 and bhop_dir.length_squared() > 0.001:
		bhop_dir = bhop_dir.normalized()
	elif wish.length_squared() > 0.001:
		bhop_dir = wish.normalized()
		bhop_speed = maxf(bhop_speed, 0.0)

	_was_on_floor = is_on_floor
	var speed_mult: float = bhop_speed / base_walk_speed if base_walk_speed > 0.0 else 1.0
	return {
		"velocity": bhop_dir * bhop_speed,
		"jumped": jumped,
		"speed_mult": speed_mult,
	}


func set_jump_held(held: bool) -> void:
	_jump_held = held


func reset() -> void:
	bhop_speed = 0.0
	bhop_dir = Vector2.ZERO
	_was_on_floor = true


# --- Math --------------------------------------------------------------------

## Build wish direction: camera-relative input plus a lateral component from
## smooth mouse rotation, which is what makes air-strafing gain speed.
func _wish_direction(input_dir: Vector2, mouse_yaw_delta: float) -> Vector2:
	var wish := input_dir
	var turn: float = clampf(mouse_yaw_delta * 12.0, -1.0, 1.0)
	if absf(turn) > 0.001 and absf(input_dir.y) > 0.01:
		# Turning the view while holding W/A/D: rotate wish dir opposite the
		# turn so the Quake projection term stays positive and adds speed.
		wish = wish.rotated(-turn * 0.55)
	if wish.length() > 1.0:
		wish = wish.normalized()
	return wish


func _apply_friction(speed: float, delta: float) -> float:
	# Exponential-style decay, only applied on the ground (never mid-air).
	return maxf(0.0, speed * (1.0 - clampf(FRICTION * delta, 0.0, 1.0)))


## Quake "Accelerate": add speed toward wish dir only up to the projection cap.
func _accelerate(speed: float, wish: Vector2, max_speed: float, accel: float, delta: float) -> float:
	var wishspd := wish.normalized() * max_speed * wish.length()
	var current_proj: float = bhop_dir.dot(wishspd.normalized()) * speed if wishspd.length_squared() > 0.001 else 0.0
	var add: float = wishspd.length() - current_proj
	if add <= 0.0:
		return speed
	var accel_speed: float = minf(accel * max_speed * delta, add)
	return speed + accel_speed


## Air acceleration (CS:GO): velocity gains a component along wish_dir, but the
## projection of velocity onto wish_dir is capped at AIR_SPEED_CAP. Moving the
## mouse smoothly while strafing keeps theta near 90°, so the cap never blocks
## acceleration and speed grows each frame — that is the air-strafe exploit.
func _air_accelerate(wish: Vector2, delta: float) -> void:
	var wish_n := wish.normalized()
	var vel := bhop_dir * bhop_speed
	var current_proj: float = vel.dot(wish_n)
	var add: float = AIR_SPEED_CAP - current_proj
	if add <= 0.0:
		return
	var accel_speed: float = minf(air_accel * delta, add)
	var new_vel := vel + wish_n * accel_speed
	bhop_speed = new_vel.length()
	if bhop_speed > 0.001:
		bhop_dir = new_vel / bhop_speed


## Fallback with bhop disabled: plain direct velocity from input, no accumulation.
func _fallback(input_dir: Vector2, is_on_floor: bool, walk: float, sprint: float) -> Dictionary:
	var spd: float = walk * sprint
	var vel := input_dir * spd
	bhop_speed = vel.length()
	bhop_dir = input_dir.normalized() if input_dir.length() > 0.01 else Vector2.ZERO
	_was_on_floor = is_on_floor
	return {
		"velocity": vel,
		"jumped": false,
		"speed_mult": sprint if input_dir.length() > 0.01 else 1.0,
	}
