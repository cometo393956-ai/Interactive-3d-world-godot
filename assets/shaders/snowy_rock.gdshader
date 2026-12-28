shader_type spatial;
// A scanned rock with snow lying on whatever faces up.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone_tint : source_color = vec3(0.8, 0.84, 0.92);
uniform vec3 snow_color : source_color = vec3(0.83, 0.87, 0.94);
uniform float snow_from = 0.3;
uniform float snow_edge = 0.18;

varying float up;

void vertex() {
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec3 stone = texture(albedo_map, UV).rgb * stone_tint;
	vec3 arm = texture(arm_map, UV).rgb;
	vec3 bump = texture(normal_map, UV).xyz;
	// Snow settles in the bright, open parts first and leaves the cracks dark.
	float edge = up + (bump.y - 0.5) * 0.5 + (stone.g - 0.3) * 0.25;
	float snow = smoothstep(snow_from, snow_from + snow_edge, edge);
	ALBEDO = mix(stone, snow_color, snow);
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = mix(1.0, 0.25, snow);
	AO = arm.r;
	ROUGHNESS = mix(arm.g, 0.75, snow);
	SPECULAR = 0.35;
}
