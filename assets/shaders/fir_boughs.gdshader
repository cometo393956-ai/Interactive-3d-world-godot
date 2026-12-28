shader_type spatial;
render_mode cull_disabled;
// Snowy fir boughs on cut-out cards that stir a little in the wind.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cutoff = 0.42;
uniform float sway = 0.035;
// For bushes: light the cards like one round shape.
uniform bool round_shape = false;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (round_shape) {
		NORMAL = normalize(vec3(VERTEX.x, 0.55 + VERTEX.y * 0.6, VERTEX.z));
	}
	// Boughs move more the farther they are from the trunk.
	float reach = length(VERTEX.xz);
	float gust = sin(TIME * 0.9 + place.x * 0.21 + place.z * 0.17) + 0.5 * sin(TIME * 2.3 + place.y * 1.7 + place.x);
	VERTEX.y += gust * sway * reach;
	VERTEX.x += gust * sway * 0.5 * reach;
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
	BACKLIGHT = bough.rgb * 0.35;
}
