shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
// Light that turns in a round gate.

uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
uniform vec3 inner : source_color = vec3(0.7, 0.9, 1.0);
uniform vec3 outer : source_color = vec3(0.1, 0.3, 0.9);
/// 0 asleep, 1 wide awake.
uniform float power = 1.0;
uniform float speed = 1.0;

void fragment() {
	vec2 at = UV - 0.5;
	float out_ = length(at) * 2.0;
	float turn = atan(at.y, at.x) / TAU;
	float swirl = texture(puffs, vec2(turn * 2.0 + out_ * 0.9 - TIME * 0.05 * speed, out_ * 0.5 - TIME * 0.08 * speed)).r;
	float fine = texture(puffs, vec2(turn * 5.0 - out_ * 1.6 + TIME * 0.09 * speed, out_ * 1.1 + TIME * 0.05 * speed)).r;
	float shape = smoothstep(1.0, 0.86, out_);
	float light = smoothstep(0.25, 0.85, swirl * 0.65 + fine * 0.45 + (1.0 - out_) * 0.15);
	ALBEDO = mix(outer, inner, light * light) * mix(0.25, 2.2, light * power);
	ALPHA = shape * mix(0.35, 0.96, power) * mix(0.7, 1.0, light);
}
