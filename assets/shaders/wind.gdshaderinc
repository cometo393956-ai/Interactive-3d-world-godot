// Moves plants: wind, and a shake after something hit or brushed them.
// Wind and Forest (scripts/world) keep these up to date.

// Runs faster while the wind is strong.
global uniform float wind_time;
// 0 is still air, 1 the heaviest snowfall.
global uniform float wind_power;
// Seconds, for the shakes.
global uniform float plant_clock;

const vec2 WIND_WAY = vec2(0.88, 0.47);

// How far a point moves, in the plant's own space.
// kick: INSTANCE_CUSTOM: which way (x, y), how hard (z), when (w).
// swing: 0 at the trunk, 1 at the farthest twig. rhythm: 0 to 1, per branch.
// height: over the ground. trunk: metres its top leans. branch: metres twigs move.
vec3 plant_sway(mat4 model, vec4 kick, float height, float swing, float rhythm, float trunk, float branch) {
	vec2 spot = model[3].xz;
	// Gusts roll over the land, so neighbours lean one after the other.
	float roll = wind_time * 0.8 - dot(spot, WIND_WAY) * 0.09;
	float gust = 0.55 + 0.45 * sin(roll) * sin(roll * 0.37 + spot.x * 0.05);
	float lean = gust + 0.35 * sin(wind_time * 1.7 + spot.x + spot.y);
	float bend = height * height * 0.01;
	float beat = rhythm * 6.283 + spot.x * 1.3 + spot.y;
	vec3 stir = vec3(sin(wind_time * 1.9 + beat), 0.7 * sin(wind_time * 1.3 + beat * 1.7), cos(wind_time * 1.6 + beat));
	vec3 world = vec3(WIND_WAY.x, 0.0, WIND_WAY.y) * (lean * trunk * bend + gust * branch * swing);
	world += stir * branch * swing * 0.6;
	world *= mix(0.25, 1.0, wind_power);
	if (kick.z > 0.0) {
		float age = plant_clock - kick.w;
		float shake = kick.z * exp(-3.2 * age) * sin(12.0 * age);
		world += vec3(kick.x, -0.25, kick.y) * shake * (min(bend, 1.0) * 0.25 + swing);
	}
	return world * mat3(model) / dot(model[1].xyz, model[1].xyz);
}
