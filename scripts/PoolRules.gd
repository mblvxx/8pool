class_name PoolRules
extends RefCounted

## Official WPA American 8-Ball Pool Rules Engine

var current_player: int = 0            # 0 = Player 1, 1 = Player 2 / AI
var player_groups: Array[int] = [PoolConstants.BallGroup.NONE, PoolConstants.BallGroup.NONE]
var player_wins: Array[int] = [0, 0]
var is_break_shot: bool = true
var ball_in_hand: bool = true
var behind_head_string: bool = true
var called_pocket: int = -1            # Mandatory on 8-ball, optional override on normal shots
var manual_pocket_call: bool = false
var pending_decision: String = ""      # "", "8ball_break", "8ball_break_scratch", "illegal_break"
var decision_player: int = 0

var _was_on_eight_before_shot: bool = false

func reset_match() -> void:
	player_wins = [0, 0]
	start_new_rack(0)

func start_new_rack(breaker: int = 0) -> void:
	current_player = breaker
	player_groups = [PoolConstants.BallGroup.NONE, PoolConstants.BallGroup.NONE]
	is_break_shot = true
	ball_in_hand = true
	behind_head_string = true
	called_pocket = -1
	manual_pocket_call = false
	pending_decision = ""
	decision_player = breaker
	_was_on_eight_before_shot = false

func is_table_open() -> bool:
	return player_groups[0] == PoolConstants.BallGroup.NONE

func get_player_group(player_idx: int) -> int:
	return player_groups[player_idx]

func get_remaining_balls_for_group(physics: PoolPhysics, group: int) -> Array[int]:
	var list: Array[int] = []
	if group == PoolConstants.BallGroup.SOLIDS:
		for id in range(1, 8):
			if not physics.balls[id].pocketed and not physics.balls[id].dropping:
				list.append(id)
	elif group == PoolConstants.BallGroup.STRIPES:
		for id in range(9, 16):
			if not physics.balls[id].pocketed and not physics.balls[id].dropping:
				list.append(id)
	return list

func is_player_on_eight(physics: PoolPhysics, player_idx: int) -> bool:
	var grp: int = player_groups[player_idx]
	if grp == PoolConstants.BallGroup.NONE:
		return false
	return get_remaining_balls_for_group(physics, grp).is_empty()

func is_legal_first_target(physics: PoolPhysics, player_idx: int, ball_id: int) -> bool:
	if ball_id <= 0 or ball_id > 15:
		return false
	if is_break_shot:
		return true
	if is_table_open():
		return ball_id != 8  # WPA: hitting 8-ball first on open table is a foul
	if is_player_on_eight(physics, player_idx):
		return ball_id == 8
	return PoolConstants.get_ball_group(ball_id) == player_groups[player_idx]

func prepare_shot(physics: PoolPhysics) -> void:
	_was_on_eight_before_shot = is_player_on_eight(physics, current_player)

## Arrange all 16 balls in an official WPA 8-ball triangle rack
func rack_balls(physics: PoolPhysics) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var solids: Array[int] = [1, 2, 3, 4, 5, 6, 7]
	var stripes: Array[int] = [9, 10, 11, 12, 13, 14, 15]
	solids.shuffle()
	stripes.shuffle()

	# WPA rule: Bottom-left (index 10) and bottom-right (index 14) must be 1 solid & 1 stripe
	var corner_a: int = solids.pop_back()
	var corner_b: int = stripes.pop_back()
	if rng.randi() % 2 == 0:
		var tmp := corner_a
		corner_a = corner_b
		corner_b = tmp

	var pool_rest: Array[int] = []
	pool_rest.append_array(solids)
	pool_rest.append_array(stripes)
	pool_rest.shuffle()

	# Fill 15 triangle slots (row-major: row 0 = 1 ball, ..., row 4 = 5 balls)
	# Index 4 is row 2 col 1 (exact center) -> 8-ball
	# Index 10 is row 4 col 0 (corner A), Index 14 is row 4 col 4 (corner B)
	var slots: Array[int] = []
	slots.resize(15)
	for i in range(15):
		if i == 4:
			slots[i] = 8
		elif i == 10:
			slots[i] = corner_a
		elif i == 14:
			slots[i] = corner_b
		else:
			slots[i] = pool_rest.pop_back()

	var d: float = PoolConstants.BALL_DIAMETER + 0.0005
	var dx: float = d * sqrt(3.0) * 0.5
	var apex_x: float = PoolConstants.FOOT_SPOT_X

	var idx: int = 0
	for row in range(5):
		var count: int = row + 1
		var x: float = apex_x + float(row) * dx
		var start_z: float = -float(count - 1) * d * 0.5
		for col in range(count):
			var ball_id: int = slots[idx]
			idx += 1
			var b := physics.balls[ball_id]
			b.pos = Vector2(x, start_z + float(col) * d)
			b.height = 0.0
			b.pocketed = false
			b.dropping = false
			b.pocket_id = -1
			b.reset_motion()
			# Random slight upright orientation so numbers are nicely visible
			b.quat = Quaternion(Vector3.UP, rng.randf_range(0.0, TAU)) * Quaternion(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))

	# Place cue ball behind the head string
	var cue := physics.balls[0]
	cue.pos = Vector2(PoolConstants.HEAD_STRING_X - 0.14, 0.0)
	cue.height = 0.0
	cue.pocketed = false
	cue.dropping = false
	cue.pocket_id = -1
	cue.reset_motion()
	cue.quat = Quaternion.IDENTITY

## Evaluates completed shot telemetry against official WPA 8-Ball rules.
## Returns a Dictionary describing outcome:
## { "status": "continue"|"switch"|"foul"|"decision"|"win"|"loss",
##   "winner": int (-1 if ongoing),
##   "message": String,
##   "sub_message": String,
##   "foul": bool }
func evaluate_shot(physics: PoolPhysics, p1_name: String, p2_name: String) -> Dictionary:
	var shooter: int = current_player
	var opponent: int = 1 - shooter
	var shooter_name: String = p1_name if shooter == 0 else p2_name
	var opp_name: String = p1_name if opponent == 0 else p2_name

	var cue_pocketed: bool = false
	var eight_pocketed: bool = false
	var eight_pocket_id: int = -1
	var pocketed_objects: Array[Dictionary] = []

	for ev in physics.shot_pocketed:
		var bid: int = ev["ball_id"]
		var pid: int = ev["pocket_id"]
		if bid == 0:
			cue_pocketed = true
		elif bid == 8:
			eight_pocketed = true
			eight_pocket_id = pid
		else:
			pocketed_objects.append(ev)

	# --- 1. OPENING BREAK SHOT ---
	if is_break_shot:
		var rail_count: int = physics.shot_break_rail_balls.size()
		var legal_break: bool = (pocketed_objects.size() > 0) or (rail_count >= 4) or eight_pocketed

		# 8-ball pocketed on break
		if eight_pocketed:
			is_break_shot = false
			if cue_pocketed:
				pending_decision = "8ball_break_scratch"
				decision_player = opponent
				current_player = opponent
				return {
					"status": "decision",
					"winner": -1,
					"foul": true,
					"message": "8-ка и биток с разбоя!",
					"sub_message": "%s выбирает: выставить 8-ку (биток за линией дома) или перебить." % opp_name,
				}
			else:
				pending_decision = "8ball_break"
				decision_player = shooter
				return {
					"status": "decision",
					"winner": -1,
					"foul": false,
					"message": "8-ка забита с разбоя!",
					"sub_message": "%s выбирает: выставить 8-ку и продолжить, или повторить разбой." % shooter_name,
				}

		# Scratch on break (without 8-ball)
		if cue_pocketed:
			is_break_shot = false
			current_player = opponent
			ball_in_hand = true
			behind_head_string = true
			called_pocket = -1
			manual_pocket_call = false
			return {
				"status": "foul",
				"winner": -1,
				"foul": true,
				"message": "ФОЛ НА РАЗБОЕ: Биток в лузе!",
				"sub_message": "%s получает биток с руки за линией дома. Стол открыт." % opp_name,
			}

		# Illegal break (< 4 object balls to rail and nothing pocketed)
		if not legal_break:
			pending_decision = "illegal_break"
			decision_player = opponent
			current_player = opponent
			return {
				"status": "decision",
				"winner": -1,
				"foul": true,
				"message": "Неправильный разбой!",
				"sub_message": "Менее 4 шаров коснулись борта. %s: принять позицию или перебить?" % opp_name,
			}

		# Legal break! Table ALWAYS remains open after break (WPA rule)
		is_break_shot = false
		ball_in_hand = false
		behind_head_string = false
		called_pocket = -1
		manual_pocket_call = false
		if pocketed_objects.size() > 0:
			return {
				"status": "continue",
				"winner": -1,
				"foul": false,
				"message": "Отличный разбой! Стол открыт",
				"sub_message": "%s продолжает. Первый забитый шар определит группу." % shooter_name,
			}
		else:
			current_player = opponent
			return {
				"status": "switch",
				"winner": -1,
				"foul": false,
				"message": "Разбой выполнен. Стол открыт",
				"sub_message": "Ход переходит к %s." % opp_name,
			}

	# --- 2. REGULAR SHOT ---
	var foul_reason: String = ""
	var first_hit: int = physics.shot_first_contact

	if cue_pocketed:
		foul_reason = "Биток упал в лузу (скрэтч)"
	elif first_hit == -1:
		foul_reason = "Биток не коснулся ни одного шара"
	elif is_table_open() and first_hit == 8:
		foul_reason = "На открытом столе нельзя бить первым в 8-ку"
	elif not is_table_open():
		if _was_on_eight_before_shot:
			if first_hit != 8:
				foul_reason = "Первым ударом нужно было попасть по 8-ке"
		else:
			if PoolConstants.get_ball_group(first_hit) != player_groups[shooter]:
				foul_reason = "Первый удар по чужому шару или 8-ке"

	if foul_reason == "" and pocketed_objects.is_empty() and not eight_pocketed and not physics.shot_rail_after_contact:
		foul_reason = "После касания ни один шар не коснулся борта"

	var is_foul: bool = (foul_reason != "")

	# --- 3. CHECK 8-BALL POCKETED ---
	if eight_pocketed:
		if not _was_on_eight_before_shot:
			player_wins[opponent] += 1
			return {
				"status": "loss",
				"winner": opponent,
				"foul": true,
				"message": "ПОРАЖЕНИЕ: 8-ка забита раньше времени!",
				"sub_message": "Побеждает %s!" % opp_name,
			}
		if is_foul:
			player_wins[opponent] += 1
			return {
				"status": "loss",
				"winner": opponent,
				"foul": true,
				"message": "ПОРАЖЕНИЕ: Фол при ударе по 8-ке (%s)" % foul_reason,
				"sub_message": "Побеждает %s!" % opp_name,
			}
		if called_pocket != -1 and eight_pocket_id != called_pocket:
			player_wins[opponent] += 1
			return {
				"status": "loss",
				"winner": opponent,
				"foul": true,
				"message": "ПОРАЖЕНИЕ: 8-ка упала не в заказанную лузу!",
				"sub_message": "Побеждает %s!" % opp_name,
			}
		# Legal winning 8-ball!
		player_wins[shooter] += 1
		return {
			"status": "win",
			"winner": shooter,
			"foul": false,
			"message": "ПОБЕДА! %s забил 8-ку!" % shooter_name,
			"sub_message": "Чистая партия по правилам WPA 8-Ball.",
		}

	# --- 4. STANDARD FOUL (NO 8-BALL) ---
	if is_foul:
		current_player = opponent
		ball_in_hand = true
		behind_head_string = false
		called_pocket = -1
		manual_pocket_call = false
		return {
			"status": "foul",
			"winner": -1,
			"foul": true,
			"message": "ФОЛ: %s" % foul_reason,
			"sub_message": "%s получает биток с руки в любом месте стола!" % opp_name,
		}

	# --- 5. LEGAL SHOT: CHECK GROUP ASSIGNMENT & CONTINUATION ---
	ball_in_hand = false
	behind_head_string = false

	if is_table_open():
		if pocketed_objects.size() > 0:
			# Determine group by first legally pocketed object ball
			var chosen_ball: int = pocketed_objects[0]["ball_id"]
			# If player manually called a pocket, require at least one ball in that pocket
			var valid_open_pot: bool = true
			if manual_pocket_call and called_pocket != -1:
				valid_open_pot = false
				for ev in pocketed_objects:
					if ev["pocket_id"] == called_pocket:
						chosen_ball = ev["ball_id"]
						valid_open_pot = true
						break

			called_pocket = -1
			manual_pocket_call = false
			if valid_open_pot:
				var assigned_grp: int = PoolConstants.get_ball_group(chosen_ball)
				var opp_grp: int = PoolConstants.BallGroup.STRIPES if assigned_grp == PoolConstants.BallGroup.SOLIDS else PoolConstants.BallGroup.SOLIDS
				player_groups[shooter] = assigned_grp
				player_groups[opponent] = opp_grp
				var grp_name: String = "Сплошные (1–7)" if assigned_grp == PoolConstants.BallGroup.SOLIDS else "Полосатые (9–15)"
				return {
					"status": "continue",
					"winner": -1,
					"foul": false,
					"message": "%s играет: %s" % [shooter_name, grp_name],
					"sub_message": "Отличный удар! %s продолжает серию." % shooter_name,
				}
			else:
				current_player = opponent
				return {
					"status": "switch",
					"winner": -1,
					"foul": false,
					"message": "Шар упал не в заказанную лузу",
					"sub_message": "Стол остаётся открытым. Ход %s." % opp_name,
				}
		else:
			called_pocket = -1
			manual_pocket_call = false
			current_player = opponent
			return {
				"status": "switch",
				"winner": -1,
				"foul": false,
				"message": "Стол открыт — переход хода",
				"sub_message": "Ходит %s." % opp_name,
			}

	# Groups already assigned
	var my_grp: int = player_groups[shooter]
	var potted_own: bool = false
	for ev in pocketed_objects:
		var bid: int = ev["ball_id"]
		if PoolConstants.get_ball_group(bid) == my_grp:
			if manual_pocket_call and called_pocket != -1:
				if ev["pocket_id"] == called_pocket:
					potted_own = true
					break
			else:
				potted_own = true
				break

	called_pocket = -1
	manual_pocket_call = false
	if potted_own:
		var now_on_eight: bool = is_player_on_eight(physics, shooter)
		if now_on_eight:
			return {
				"status": "continue",
				"winner": -1,
				"foul": false,
				"message": "Все шары группы забиты! Удар по 8-ке!",
				"sub_message": "%s: выберите лузу для 8-ки (клик по лузе)." % shooter_name,
			}
		return {
			"status": "continue",
			"winner": -1,
			"foul": false,
			"message": "Точно в лузу!",
			"sub_message": "%s продолжает серию." % shooter_name,
		}
	else:
		current_player = opponent
		return {
			"status": "switch",
			"winner": -1,
			"foul": false,
			"message": "Переход хода",
			"sub_message": "Ходит %s." % opp_name,
		}

## Resolve WPA Break Decision ("respot" / "rebreak" / "accept")
func resolve_decision(choice: String, physics: PoolPhysics) -> String:
	var kind: String = pending_decision
	pending_decision = ""
	called_pocket = -1
	manual_pocket_call = false

	if kind == "8ball_break":
		if choice == "rebreak":
			start_new_rack(decision_player)
			rack_balls(physics)
			return "Повторный разбой! Поставьте биток за линией дома."
		else:
			# Respot 8-ball on foot spot and continue
			_respot_ball(physics, 8)
			current_player = decision_player
			ball_in_hand = false
			behind_head_string = false
			return "8-ка выставлена на заднюю отметку. Стол открыт!"

	elif kind == "8ball_break_scratch":
		if choice == "rebreak":
			start_new_rack(decision_player)
			rack_balls(physics)
			return "Повторный разбой! Поставьте биток за линией дома."
		else:
			_respot_ball(physics, 8)
			current_player = decision_player
			ball_in_hand = true
			behind_head_string = true
			return "8-ка выставлена. Поставьте биток за линией дома!"

	elif kind == "illegal_break":
		if choice == "rebreak":
			start_new_rack(decision_player)
			rack_balls(physics)
			return "Пирамида собрана заново. Разбивает новый игрок!"
		else:
			is_break_shot = false
			current_player = decision_player
			ball_in_hand = false
			behind_head_string = false
			return "Позиция принята. Стол открыт!"

	return ""

func _respot_ball(physics: PoolPhysics, ball_id: int) -> void:
	var b := physics.balls[ball_id]
	b.pos = physics.find_respot_position(ball_id)
	b.height = 0.0
	b.pocketed = false
	b.dropping = false
	b.pocket_id = -1
	b.reset_motion()

func serialize_state() -> Dictionary:
	return {
		"current_player": current_player,
		"player_groups": [player_groups[0], player_groups[1]],
		"player_wins": [player_wins[0], player_wins[1]],
		"is_break_shot": is_break_shot,
		"ball_in_hand": ball_in_hand,
		"behind_head_string": behind_head_string,
		"called_pocket": called_pocket,
		"manual_pocket_call": manual_pocket_call,
		"pending_decision": pending_decision,
		"decision_player": decision_player,
	}

func apply_state(d: Dictionary) -> void:
	current_player = int(d.get("current_player", 0))
	var grps: Array = d.get("player_groups", [0, 0])
	if grps.size() >= 2:
		player_groups = [int(grps[0]), int(grps[1])]
	var wins: Array = d.get("player_wins", [0, 0])
	if wins.size() >= 2:
		player_wins = [int(wins[0]), int(wins[1])]
	is_break_shot = bool(d.get("is_break_shot", false))
	ball_in_hand = bool(d.get("ball_in_hand", false))
	behind_head_string = bool(d.get("behind_head_string", false))
	called_pocket = int(d.get("called_pocket", -1))
	manual_pocket_call = bool(d.get("manual_pocket_call", false))
	pending_decision = str(d.get("pending_decision", ""))
	decision_player = int(d.get("decision_player", 0))
