shader_type spatial;
// Pumpkin skin with a little snow on top. Shots cut holes out of it, and
// also out of the pulp inside when "pulp" is on.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 tiling = vec2(1.0);
uniform vec3 snow_color : source_color = vec3(0.83, 0.87, 0.94);
uniform vec3 rim_color : source_color = vec3(0.95, 0.56, 0.14);
uniform float snow_from = 0.8;
uniform bool pulp = false;
// Middle of each hole in the model's own space, and its size.
uniform vec4 holes[4];
uniform int hole_count = 0;

varying vec3 place;
varying float up;

void vertex() {
	place = VERTEX;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	// 1 at the rim of the closest hole.
	float torn = 9.0;
	for (int i = 0; i < hole_count; i++) {
		vec3 gap = place - holes[i].xyz;
		float ragged = 1.0 + 0.10 * sin(place.x * 170.0 + float(i) * 2.0) * sin(place.y * 150.0) + 0.05 * sin(place.y * 390.0 + place.x * 310.0);
		torn = min(torn, length(gap) / (holes[i].w * ragged));
	}
	if (torn < 1.0) {
		discard;
	}
	vec2 at = UV * tiling;
	vec3 skin = texture(albedo_map, at).rgb;
	float snow = pulp ? 0.0 : smoothstep(snow_from, snow_from + 0.1, up + (skin.g - 0.25) * 0.4);
	// Pale, wet pulp shows round a hole.
	float edge = 1.0 - smoothstep(1.22, 1.32, torn);
	ALBEDO = mix(mix(skin, snow_color, snow), rim_color * (0.7 + 1.2 * skin.g), edge);
	NORMAL_MAP = texture(normal_map, at).xyz;
	NORMAL_MAP_DEPTH = 0.45;
	ROUGHNESS = mix(pulp ? 0.45 : 0.5, 0.8, snow);
	SPECULAR = 0.45;
	BACKLIGHT = pulp ? vec3(0.1, 0.04, 0.0) : vec3(0.0);
}
