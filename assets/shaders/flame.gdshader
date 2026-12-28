shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// A small hearth fire drawn on crossed cards.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hot : source_color = vec3(1.0, 0.75, 0.3);
uniform vec3 cool : source_color = vec3(1.0, 0.25, 0.03);
uniform float strength = 2.5;

void fragment() {
	float height = 1.0 - UV.y;
	float a = texture(noise, vec2(UV.x * 0.8, UV.y * 0.6 + TIME * 0.7)).r;
	float b = texture(noise, vec2(UV.x * 1.7 + 0.4, UV.y * 1.1 + TIME * 1.2)).r;
	float body = 1.0 - abs(UV.x - 0.5) * 2.0;
	float flame = smoothstep(0.0, 0.5, body * (1.25 - height) - height * 0.55 + (a + b - 1.0) * 0.9);
	flame *= smoothstep(0.0, 0.08, height);
	ALBEDO = mix(cool, hot, flame) * flame * strength;
}
