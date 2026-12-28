shader_type spatial;
render_mode cull_disabled;
// Snowy boughs, twigs and bushes on cut-out cards that move in the wind.

#include "wind.gdshaderinc"

global uniform float night_glow;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cutoff = 0.42;
uniform float trunk_sway = 0.12;
uniform float branch_sway = 0.09;
// The mesh's colours say how far each point swings. If not, boughs move more
// the farther they are from the trunk.
uniform bool has_weights = false;
// Leaves that shine at night.
uniform vec3 glow_color : source_color = vec3(0.0);
uniform float glow = 0.0;

varying float tip;

void vertex() {
	float swing = has_weights ? COLOR.r : clamp(length(VERTEX.xz) * 0.4, 0.0, 1.0);
	float rhythm = has_weights ? COLOR.g : VERTEX.y * 0.37;
	tip = has_weights ? COLOR.b : 1.0;
	VERTEX += plant_sway(MODEL_MATRIX, INSTANCE_CUSTOM, VERTEX.y, swing, rhythm, trunk_sway, branch_sway);
}

void fragment() {
	vec4 bough = texture(albedo_map, UV);
	ALPHA = bough.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ALBEDO = bough.rgb * tint;
	// The cards share the crown's own normals, whichever side is seen.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = bough.rgb * tint * 0.35;
	// Brighter towards the tips, with a slow shimmer.
	EMISSION = glow_color * glow * night_glow * mix(bough.g, 0.6, 0.5) * mix(0.25, 1.1, tip * tip) * (0.85 + 0.15 * sin(plant_clock * 0.8 + UV.y * 9.0));
}
