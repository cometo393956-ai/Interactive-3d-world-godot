shader_type spatial;
// Bark that bends with its tree, with snow on whatever faces up. Haunted
// bark also writhes and glows from its cracks.

#include "wind.gdshaderinc"

global uniform float night_glow;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bark_tint : source_color = vec3(0.8);
uniform vec3 snow_color : source_color = vec3(0.83, 0.87, 0.94);
uniform float snow_from = 0.45;
uniform float snow_edge = 0.2;
uniform float bump = 1.4;
uniform float trunk_sway = 0.12;
uniform float branch_sway = 0.09;
uniform bool has_weights = false;
uniform float writhe = 0.0;
uniform vec3 crack_glow : source_color = vec3(0.0);
uniform float glow = 0.0;
// Bark darker than this is a crack.
uniform float crack_level = 0.027;

varying float up;
varying float beat;

void vertex() {
	float swing = has_weights ? COLOR.r : 0.0;
	float rhythm = has_weights ? COLOR.g : 0.0;
	vec3 move = plant_sway(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX.y, swing, rhythm, trunk_sway, branch_sway);
	beat = plant_clock * 0.55 + MODEL_MATRIX[3].x + VERTEX.y * 0.9;
	if (writhe > 0.0) {
		// Slow and uneven, like something turning in its sleep.
		float slow = plant_clock * 0.42 + rhythm * 6.283 + MODEL_MATRIX[3].z;
		float turn = sin(slow) + 0.6 * sin(slow * 2.3 + 1.0);
		move += vec3(sin(slow * 0.7 + 2.0), 0.55 * turn, cos(slow * 0.9)) * writhe * swing * (0.6 + 0.4 * abs(turn));
	}
	VERTEX += move;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 bark = texture(albedo_map, UV).rgb;
	vec3 arm = texture(arm_map, UV).rgb;
	vec3 grain = texture(normal_map, UV).xyz;
	float edge = up + (grain.y - 0.5) * 0.5 + (bark.g - 0.3) * 0.25;
	float snow = smoothstep(snow_from, snow_from + snow_edge, edge);
	ALBEDO = mix(bark * bark_tint, snow_color, snow);
	NORMAL_MAP = grain;
	NORMAL_MAP_DEPTH = mix(bump, 0.25, snow);
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(arm.g, 0.75, snow);
	SPECULAR = 0.35;
	if (glow > 0.0) {
		float crack = smoothstep(crack_level, crack_level * 0.6, bark.g) * (1.0 - snow);
		float pulse = 0.7 + 0.3 * sin(beat);
		EMISSION = crack_glow * (crack + 0.03 * (1.0 - snow)) * glow * pulse * mix(0.25, 1.0, night_glow);
	}
}
