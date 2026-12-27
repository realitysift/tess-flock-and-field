shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// winter.webp goes all the way round: south at both ends, north in the
// middle, from 9 degrees below the horizon to 51 above.
uniform sampler2D downs : source_color, filter_linear, repeat_enable;
uniform vec3 to_sun;
varying vec3 ray;

void vertex() {
	ray = VERTEX;
	VERTEX += CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 d = normalize(ray);
	float v = clamp((51. - degrees(asin(d.y))) / 60., .002, .998);
	// One level only, or the join at the back shows as a line.
	vec3 sky = textureLod(downs, vec2(atan(d.x, -d.z) / TAU + .5, v), 0.).rgb;
	sky = mix(sky, vec3(.50, .655, .86), smoothstep(.62, .77, d.y));
	float glare = max(0., dot(d, to_sun));
	ALBEDO = sky + vec3(1., .72, .42) * (.10 * pow(glare, 14.) + .22 * pow(glare, 90.));
}
