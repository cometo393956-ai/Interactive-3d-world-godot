shader_type spatial;
// A window with something violet burning behind old, dirty glass.

uniform vec3 glow : source_color = vec3(0.5, 0.2, 1.0);
uniform float energy = 2.4;

void fragment() {
	// Every window wavers in its own time.
	vec3 place = NODE_POSITION_WORLD + (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float own = floor(place.x * 0.4) + floor(place.y * 0.4) * 3.0 + floor(place.z * 0.4) * 7.0;
	float waver = 0.85 + 0.1 * sin(TIME * 2.1 + own) + 0.05 * sin(TIME * 7.3 + own * 2.0);
	// Brightest low down, dirty towards the edges.
	float middle = 1.0 - smoothstep(0.1, 0.75, length((UV - vec2(0.5, 0.35)) * vec2(1.1, 0.9)));
	float dirt = 0.8 + 0.2 * sin(place.x * 31.0 + sin(place.y * 17.0) * 2.0) * sin(place.y * 23.0);
	ALBEDO = glow * 0.15;
	EMISSION = mix(glow, vec3(0.85, 0.65, 1.0), middle * 0.35) * energy * waver * dirt * (0.35 + middle);
	ROUGHNESS = 0.3;
}
