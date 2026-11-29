class_name PoolConstants
extends RefCounted

## Official WPA 9-foot American 8-Ball Pool table & ball specifications (meters)

# Playing surface between cushion noses: 100 in x 50 in (exact 2:1 ratio)
const TABLE_LENGTH: float = 2.54
const TABLE_WIDTH: float = 1.27
const HALF_L: float = TABLE_LENGTH * 0.5   # 1.27
const HALF_W: float = TABLE_WIDTH * 0.5    # 0.635

# Ball specifications: 2.25 in diameter (57.15 mm)
const BALL_DIAMETER: float = 0.05715
const BALL_RADIUS: float = BALL_DIAMETER * 0.5  # 0.028575

# Key table spots & lines (Head rail = -HALF_L, Foot rail = +HALF_L)
const HEAD_STRING_X: float = -HALF_L * 0.5  # -0.635 (1/4 from head rail, 2nd diamond)
const FOOT_SPOT_X: float = HALF_L * 0.5     # +0.635 (3/4 from head rail, 2nd diamond)
const HEAD_SPOT_X: float = -HALF_L * 0.5
const CENTER_SPOT_X: float = 0.0

# Pocket geometry (WPA ~4.75 in corner mouth, ~5.25 in side mouth)
const CORNER_MOUTH_HALF: float = 0.062  # Opening cut along cushion nose at corners
const SIDE_MOUTH_HALF: float = 0.067    # Opening cut along cushion nose at sides
const CORNER_POCKET_RADIUS: float = 0.058
const SIDE_POCKET_RADIUS: float = 0.056

# Cushion & wood frame visual dimensions
const CUSHION_HEIGHT: float = 0.037
const CUSHION_WIDTH: float = 0.052
const RAIL_WIDTH: float = 0.115
const RAIL_HEIGHT: float = 0.044

# Physics constants (Simonis 860 tournament cloth + Aramith phenolic + K-66 cushions)
const SUBSTEPS: int = 32                 # 1920 Hz effective simulation rate!
const BALL_RESTITUTION: float = 0.945    # Cast phenolic resin ball-to-ball restitution
const BALL_FRICTION: float = 0.062       # Ball-to-ball Coulomb friction (CIT + SIT + gearing)
const CUSHION_RESTITUTION: float = 0.82  # Base K-66 rubber cushion restitution
const CUSHION_FRICTION: float = 0.145    # Felt-wrapped cushion grip for running/check English
const SLIDING_FRICTION: float = 1.96     # mu_s * g (mu_s = 0.20)
const ROLLING_FRICTION: float = 0.175    # mu_r * g (Simonis 860 fast worsted cloth)
const SPIN_FRICTION_DECAY: float = 11.5  # rad/s^2 Coulomb vertical-axis spin friction
const STOP_SPEED: float = 0.006          # m/s velocity cutoff
const MAX_SHOT_SPEED: float = 5.65       # m/s pro break speed
const MIN_SHOT_SPEED: float = 0.14       # m/s delicate touch shot

# Enums
enum BallGroup {
	NONE = 0,
	SOLIDS = 1,
	STRIPES = 2,
}

enum GamePhase {
	MENU = 0,
	PLACE_CUE_BALL = 1,
	AIMING = 2,
	SIMULATING = 3,
	DECISION = 4,
	AI_THINKING = 5,
	GAME_OVER = 6,
	WAITING_OPPONENT = 7,
}

enum CameraMode {
	WALK_3D = 0,
	ORBIT_3D = 1,
}

enum GameMode {
	CLASSIC_AI = 0,
	CLASSIC_2P = 1,
	BRAWL_AI = 2,
	LAN = 3,
	CHINESE_TIGER_AI = 4,
}

enum LanSubMode {
	CLASSIC = 0,
	BRAWL = 1,
	CHINESE_TIGER = 2,
}

enum TigerBuff {
	NONE = 0,
	DRAGON_FIRE = 1,
	JADE_SIGHT = 2,
	POCKET_MAGNET = 3,
	CHI_DOUBLE = 4,
	FROST_STOP = 5,
	EXPLOSIVE_IMPACT = 6,
	TURBO_SPIN = 7,
	CHAOS_MULTIPLIER = 8,
}

const TIGER_BUFF_COUNT: int = 8

const LAN_DEFAULT_PORT: int = 45454
const LAN_DISCOVERY_PORT: int = 45455

static func get_lan_submode_name_ru(submode: int) -> String:
	match submode:
		LanSubMode.BRAWL: return "Драка киями (PvP)"
		LanSubMode.CHINESE_TIGER: return "Китайский бильярд с тигром"
		_: return "Классика 8-Ball (WPA)"

static func get_tiger_buff_info(buff: int) -> Dictionary:
	match buff:
		TigerBuff.DRAGON_FIRE:
			return {"name": "Огонь Дракона", "desc": "+30% к силе удара за уровень (стакается!)", "color": Color(1.0, 0.42, 0.12)}
		TigerBuff.JADE_SIGHT:
			return {"name": "Нефритовый прицел", "desc": "Удлинённая лазерная линия прицела за уровень!", "color": Color(0.22, 0.96, 0.62)}
		TigerBuff.POCKET_MAGNET:
			return {"name": "Магнит луз", "desc": "+45% к магнитному притяжению луз за уровень!", "color": Color(0.98, 0.78, 0.18)}
		TigerBuff.CHI_DOUBLE:
			return {"name": "Двойной ход Ци", "desc": "+1 заряд сохранения хода при промахе без фола!", "color": Color(0.42, 0.80, 1.0)}
		TigerBuff.FROST_STOP:
			return {"name": "Ледяной щит битка", "desc": "+1 заряд спасения битка от падения в лузу!", "color": Color(0.65, 0.92, 1.0)}
		TigerBuff.EXPLOSIVE_IMPACT:
			return {"name": "Ударная волна Тигра", "desc": "Взрывная волна при ударе разбрасывает соседние шары!", "color": Color(1.0, 0.25, 0.48)}
		TigerBuff.TURBO_SPIN:
			return {"name": "Бешеный винт Ци", "desc": "+35% к накату, оттяжке и боковому винту за уровень!", "color": Color(0.76, 0.46, 1.0)}
		TigerBuff.CHAOS_MULTIPLIER:
			return {"name": "Множитель Безумия", "desc": "+25% к скорости ударов и упругости всех отскоков!", "color": Color(1.0, 0.88, 0.18)}
		_:
			return {"name": "Нет", "desc": "", "color": Color(0.75, 0.82, 0.86)}

enum AIDifficulty {
	EASY = 0,
	MEDIUM = 1,
	PRO = 2,
}

enum FeltTheme {
	CLASSIC_GREEN = 0,
	TOURNAMENT_BLUE = 1,
	ROYAL_BURGUNDY = 2,
}

# Pocket indices:
# 0: Top-Left (Head-Left), 1: Top-Mid, 2: Top-Right (Foot-Left)
# 3: Bottom-Left (Head-Right), 4: Bottom-Mid, 5: Bottom-Right (Foot-Right)
static func get_pocket_centers() -> Array[Vector2]:
	var c_off: float = 0.022
	var s_off: float = 0.042
	return [
		Vector2(-HALF_L - c_off, -HALF_W - c_off),  # 0: Head-Top Corner
		Vector2(0.0, -HALF_W - s_off),              # 1: Top Side
		Vector2(HALF_L + c_off, -HALF_W - c_off),   # 2: Foot-Top Corner
		Vector2(-HALF_L - c_off, HALF_W + c_off),   # 3: Head-Bottom Corner
		Vector2(0.0, HALF_W + s_off),               # 4: Bottom Side
		Vector2(HALF_L + c_off, HALF_W + c_off),    # 5: Foot-Bottom Corner
	]

static func get_pocket_radii() -> Array[float]:
	return [
		CORNER_POCKET_RADIUS,
		SIDE_POCKET_RADIUS,
		CORNER_POCKET_RADIUS,
		CORNER_POCKET_RADIUS,
		SIDE_POCKET_RADIUS,
		CORNER_POCKET_RADIUS,
	]

static func get_pocket_names_ru() -> Array[String]:
	return [
		"Левая верхняя луза",
		"Средняя верхняя луза",
		"Правая верхняя луза",
		"Левая нижняя луза",
		"Средняя нижняя луза",
		"Правая нижняя луза",
	]

## Returns cushion collision line segments [Vector2(a), Vector2(b)] including angled pocket jaws.
static func get_cushion_segments() -> Array:
	var segs: Array = []
	var hl: float = HALF_L
	var hw: float = HALF_W
	var cm: float = CORNER_MOUTH_HALF * 1.38  # Cutback along straight rail from corner
	var sm: float = SIDE_MOUTH_HALF * 1.05    # Cutback along straight rail from side center
	var jd: float = 0.055                     # Jaw throat depth into pocket
	var jw: float = 0.028                     # Jaw flare angle offset

	# 1) Top-left straight rail (between pocket 0 and pocket 1)
	var tl_a := Vector2(-hl + cm, -hw)
	var tl_b := Vector2(-sm, -hw)
	segs.append([tl_a, tl_b])
	# 2) Top-right straight rail (between pocket 1 and pocket 2)
	var tr_a := Vector2(sm, -hw)
	var tr_b := Vector2(hl - cm, -hw)
	segs.append([tr_a, tr_b])
	# 3) Bottom-left straight rail (between pocket 3 and pocket 4)
	var bl_a := Vector2(-hl + cm, hw)
	var bl_b := Vector2(-sm, hw)
	segs.append([bl_a, bl_b])
	# 4) Bottom-right straight rail (between pocket 4 and pocket 5)
	var br_a := Vector2(sm, hw)
	var br_b := Vector2(hl - cm, hw)
	segs.append([br_a, br_b])
	# 5) Head (left) short rail (between pocket 0 and pocket 3)
	var l_a := Vector2(-hl, -hw + cm)
	var l_b := Vector2(-hl, hw - cm)
	segs.append([l_a, l_b])
	# 6) Foot (right) short rail (between pocket 2 and pocket 5)
	var r_a := Vector2(hl, -hw + cm)
	var r_b := Vector2(hl, hw - cm)
	segs.append([r_a, r_b])

	# Angled pocket jaw facings (prevent balls from escaping outside table behind cushions)
	# Pocket 0 (Top-Left corner)
	segs.append([tl_a, tl_a + Vector2(-jd * 0.72, -jd * 0.72)])
	segs.append([l_a, l_a + Vector2(-jd * 0.72, -jd * 0.72)])
	# Pocket 2 (Top-Right corner)
	segs.append([tr_b, tr_b + Vector2(jd * 0.72, -jd * 0.72)])
	segs.append([r_a, r_a + Vector2(jd * 0.72, -jd * 0.72)])
	# Pocket 3 (Bottom-Left corner)
	segs.append([bl_a, bl_a + Vector2(-jd * 0.72, jd * 0.72)])
	segs.append([l_b, l_b + Vector2(-jd * 0.72, jd * 0.72)])
	# Pocket 5 (Bottom-Right corner)
	segs.append([br_b, br_b + Vector2(jd * 0.72, jd * 0.72)])
	segs.append([r_b, r_b + Vector2(jd * 0.72, jd * 0.72)])
	# Pocket 1 (Top-Middle side pocket)
	segs.append([tl_b, tl_b + Vector2(jw * 0.38, -jd)])
	segs.append([tr_a, tr_a + Vector2(-jw * 0.38, -jd)])
	# Pocket 4 (Bottom-Middle side pocket)
	segs.append([bl_b, bl_b + Vector2(jw * 0.38, jd)])
	segs.append([br_a, br_a + Vector2(-jw * 0.38, jd)])

	return segs

## Authentic Aramith tournament ball colors (index 0..15)
static func get_ball_color(ball_id: int) -> Color:
	match ball_id:
		0: return Color(0.965, 0.953, 0.910)   # Ivory Cue Ball
		1, 9: return Color(0.965, 0.765, 0.075) # Golden Yellow
		2, 10: return Color(0.085, 0.255, 0.745) # Royal Blue
		3, 11: return Color(0.845, 0.125, 0.115) # Tournament Red
		4, 12: return Color(0.355, 0.125, 0.565) # Deep Purple
		5, 13: return Color(0.945, 0.375, 0.055) # Vibrant Orange
		6, 14: return Color(0.075, 0.455, 0.195) # Forest Green
		7, 15: return Color(0.495, 0.095, 0.125) # Burgundy / Maroon
		8: return Color(0.075, 0.078, 0.088)     # Glossy Jet Black
		_: return Color.WHITE

static func get_ball_group(ball_id: int) -> int:
	if ball_id >= 1 and ball_id <= 7:
		return BallGroup.SOLIDS
	elif ball_id >= 9 and ball_id <= 15:
		return BallGroup.STRIPES
	return BallGroup.NONE

static func is_stripe(ball_id: int) -> bool:
	return ball_id >= 9 and ball_id <= 15

static func get_felt_colors(theme: int) -> Dictionary:
	match theme:
		FeltTheme.TOURNAMENT_BLUE:
			return {
				"name": "Турнирный синий",
				"cloth": Color(0.09, 0.35, 0.56),
				"cloth_dark": Color(0.06, 0.26, 0.44),
				"cushion": Color(0.07, 0.30, 0.49),
			}
		FeltTheme.ROYAL_BURGUNDY:
			return {
				"name": "Королевский бордо",
				"cloth": Color(0.42, 0.09, 0.13),
				"cloth_dark": Color(0.32, 0.06, 0.09),
				"cushion": Color(0.36, 0.07, 0.11),
			}
		_:
			return {
				"name": "Классический зелёный",
				"cloth": Color(0.065, 0.40, 0.22),
				"cloth_dark": Color(0.045, 0.30, 0.16),
				"cushion": Color(0.052, 0.34, 0.185),
			}
