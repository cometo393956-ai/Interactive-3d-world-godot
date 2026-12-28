shader_type spatial;
// Swamp ground: mud with black pools between the lumps, green at the rims.
render_mode blend_mix, depth_draw_always;

uniform sampler2D mud : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mud_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D drifts : repeat_enable, filter_linear_mipmap;
uniform vec3 water : source_color = vec3(0.025, 0.04, 0.022);
uniform vec3 scum : source_color = vec3(0.22, 0.3, 0.07);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = at.xz;
	float low = texture(drifts, place * 0.021).r * 0.7 + texture(drifts, place * 0.07 + 0.4).r * 0.3;
	float pool = smoothstep(0.47, 0.43, low);
	float rim = smoothstep(0.40, 0.45, low) * smoothstep(0.52, 0.46, low);
	float shore = length(UV - 0.5) * 2.0;
	float ragged = (texture(drifts, place * 0.045 + 0.2).r - 0.5) * 0.5;
	vec3 ground = texture(mud, place * 0.28).rgb * vec3(0.75, 0.72, 0.6);
	ALBEDO = mix(mix(ground, water, pool), scum, rim * 0.6);
	vec2 wave = vec2(sin(place.x * 1.3 + TIME * 0.6), cos(place.y * 1.1 + TIME * 0.5)) * 0.02;
	NORMAL_MAP = mix(texture(mud_normal, place * 0.28).xyz, vec3(0.5 + wave, 1.0), pool);
	ROUGHNESS = mix(0.75, 0.05, pool);
	SPECULAR = mix(0.35, 0.7, pool);
	ALPHA = smoothstep(1.0, 0.8, shore + ragged);
}
