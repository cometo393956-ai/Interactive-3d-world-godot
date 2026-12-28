shader_type canvas_item;
// Letters cut from glowing blue crystal: flat facets, a bright upper edge
// and a glint that wanders across. Dark parts of the text (its outline)
// become the glow around it.

uniform vec3 deep : source_color = vec3(0.05, 0.28, 0.75);
uniform vec3 pale : source_color = vec3(0.62, 0.93, 1.0);
uniform vec3 halo : source_color = vec3(0.12, 0.5, 1.0);
uniform float facet = 17.0;
uniform float shine = 1.0;

varying vec2 place;

vec2 scatter(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float cover = texture(TEXTURE, UV).a * COLOR.a;
	if (COLOR.r < 0.5) {
		COLOR = vec4(halo, cover);
	} else {
		vec2 at = place / facet;
		vec2 cell = floor(at);
		float best = 9.0;
		float second = 9.0;
		vec2 owner = vec2(0.0);
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec2 other = cell + vec2(float(x), float(y));
				float gap = distance(at, other + scatter(other));
				if (gap < best) {
					second = best;
					best = gap;
					owner = other;
				} else if (gap < second) {
					second = gap;
				}
			}
		}
		vec2 dice = scatter(owner + 7.0);
		float tone = dice.x * 0.75 + 0.2 * dot(at - owner, normalize(dice - 0.45));
		float edge = 1.0 - smoothstep(0.0, 0.10, second - best);
		float glint = pow(max(0.0, sin(place.x * 0.006 - TIME * 0.9 + dice.y * 1.5)), 24.0);
		vec3 color = mix(deep, pale, clamp(tone, 0.0, 1.0)) + edge * pale * 0.55 + glint * shine * vec3(0.9, 1.0, 1.0);
		COLOR = vec4(color * 1.15, cover);
	}
}
