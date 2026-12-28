shader_type spatial;
render_mode cull_disabled;
// The giant flytrap: veined green skin with snow on top, and a wet red
// inside that glows a little at night. Its bones move it, not this shader.
// Vertex colour: skin colour, and how wet it is.

global uniform float night_glow;

uniform vec3 snow_color : source_color = vec3(0.83, 0.87, 0.94);
uniform vec3 inner_glow : source_color = vec3(0.85, 0.06, 0.28);
uniform float glow = 0.13;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
// 0 alive, 1 dead and brown.
instance uniform float wilt : hint_range(0.0, 1.0) = 0.0;
// Brightens for a moment when a shot lands.
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;

varying float up;
varying vec3 rest;

void vertex() {
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	rest = VERTEX;
}

void fragment() {
	float wet = COLOR.a;
	float rough = texture(grain, UV * vec2(2.0, 3.0)).r;
	// Veins run out from the middle of a jaw or leaf to its edge.
	float vein = abs(fract((UV.y * 9.0) - abs(UV.x - 0.5) * 5.0) - 0.5) * 2.0;
	vein = smoothstep(0.75, 1.0, vein);
	vec3 skin = COLOR.rgb * mix(0.62, 1.35, rough);
	skin = mix(skin, skin * vec3(1.5, 1.3, 1.1), vein * (1.0 - wet) * 0.5);
	skin = mix(skin, skin * vec3(0.5, 0.3, 0.45), vein * wet * 0.6);
	skin = mix(skin, vec3(0.085, 0.055, 0.03) * mix(0.6, 1.4, rough), wilt * 0.85);
	float snow = smoothstep(0.62, 0.85, up + (rough - 0.5) * 0.7) * (1.0 - wet);
	ALBEDO = mix(skin, snow_color, snow * (FRONT_FACING ? 1.0 : 0.0));
	ROUGHNESS = mix(mix(0.62, 0.22, wet * (1.0 - wilt)), 0.8, snow);
	SPECULAR = mix(0.4, 0.6, wet);
	BACKLIGHT = COLOR.rgb * (1.0 - wet) * 0.35 * (1.0 - wilt);
	EMISSION = inner_glow * wet * glow * night_glow * (1.0 - wilt) * (0.6 + 0.4 * vein) + vec3(1.0, 0.75, 0.5) * flash * 0.5;
}
