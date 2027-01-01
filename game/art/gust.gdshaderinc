// One travelling front, sampled in world metres at the root of each plant.
// A 16 m crest crosses the pasture in four seconds. The second wave bends
// its leading edge without making neighbouring leaves flutter independently.
const vec2 WIND_DIR = vec2(.92388, .38268);
float field_gust(vec2 root, float seconds) {
	float along = dot(root, WIND_DIR) - seconds * 4.;
	float across = dot(root, vec2(-WIND_DIR.y, WIND_DIR.x));
	float crest = sin(along * .392699 + .72 * sin(across * .49 + along * .19635));
	return smoothstep(-.65, .98, crest);
}
