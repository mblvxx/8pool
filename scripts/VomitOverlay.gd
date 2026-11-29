class_name VomitOverlay
extends CanvasLayer

## Fullscreen procedural shader overlay: "fogged / splattered glass" effect.
## Shown on vomit (local AlcoholSystem or via network payload from others).
## Smooth fade in/out, procedural splatter noise, no external assets.

const SHADER_CODE: String = "
shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

// Cheap hash noise
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Blobby splatter field
float splatter(vec2 uv, float t) {
	vec2 p = uv * vec2(6.0, 4.0);
	float v = 0.0;
	v += smoothstep(0.52, 0.62, noise(p * 1.7 + vec2(t * 0.05, 0.0)));
	v += smoothstep(0.60, 0.72, noise(p * 3.1 + vec2(3.7, t * 0.08))) * 0.7;
	v += smoothstep(0.66, 0.78, noise(p * 6.3)) * 0.5;
	// Running drips: vertical streaks
	float drip = smoothstep(0.72, 0.85, noise(vec2(p.x * 9.0, p.y * 0.7 + t * 0.25)));
	v += drip * smoothstep(0.0, 0.9, uv.y < 0.5 ? 1.0 : (0.5 - uv.y) * 2.0) * 0.6;
	// Stronger at edges (like a vomited-on lens)
	float edge = distance(uv, vec2(0.5));
	v *= 0.45 + smoothstep(0.15, 0.55, edge);
	return clamp(v, 0.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float s = splatter(uv, t);

	// Foggy blur approximation: sample screen with jitter
	vec2 jitter = (vec2(noise(uv * 20.0 + t), noise(uv * 20.0 + 5.0 + t)) - 0.5) * 0.008 * s;
	vec3 col = texture(SCREEN_TEXTURE, uv + jitter).rgb;

	// Green-yellow slime tint & fog whitening
	vec3 slime = vec3(0.55, 0.62, 0.20);
	vec3 fog = vec3(0.82, 0.86, 0.78);
	float fog_amt = intensity * (0.35 * s + 0.12 * intensity);
	col = mix(col, fog, fog_amt);
	col = mix(col, slime, intensity * s * 0.55);

	COLOR = vec4(col, 1.0);
}
"

var _rect: ColorRect
var _mat: ShaderMaterial
var _intensity: float = 0.0
var _target_intensity: float = 0.0
var _hold_timer: float = 0.0
var _fade_speed: float = 1.6

func _ready() -> void:
	layer = 90
	add_to_group("vomit_overlay")
	var sh := Shader.new()
	sh.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("intensity", 0.0)
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)

## Trigger the overlay for `duration` seconds (fade in, hold, fade out).
func trigger(duration: float = 8.0) -> void:
	_target_intensity = 1.0
	_hold_timer = maxf(_hold_timer, duration)

func clear_immediately() -> void:
	_target_intensity = 0.0
	_hold_timer = 0.0

func _process(delta: float) -> void:
	if _hold_timer > 0.0:
		_hold_timer -= delta
		if _hold_timer <= 0.0:
			_target_intensity = 0.0
	# Smooth fade
	var speed := _fade_speed if _target_intensity > _intensity else _fade_speed * 0.55
	_intensity = move_toward(_intensity, _target_intensity, speed * delta)
	_mat.set_shader_parameter("intensity", _intensity)
	_rect.visible = _intensity > 0.002
