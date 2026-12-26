shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D downs : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 to_sun;
varying vec3 ray;

void vertex() {
	// Keep the distant valley fixed on the horizon as the player travels.
	ray = VERTEX;
	VERTEX += CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 d = normalize(ray);
	// Turn the two ends of the painting back on themselves at the sun
	// and antisolar point. No jump in height or colour on a full rotation.
	float az = atan(d.x, -d.z) + 1.01;
	float u = abs(fract(az / TAU + .5) * 2. - 1.);
	// Offset the returning view so cloud banks and ridges do not mirror.
	float west = max(0., -.532 * d.x + .847 * d.z);
	u += .24 * west * (.6 - u);
	float v = .81 - d.y * 1.54 + west * (.10 - .17 * u);
	vec3 hills = texture(downs, vec2(u, v)).rgb;
	float glare = max(0., dot(d, to_sun));
	hills += vec3(1., .79, .53) * (.095 * pow(glare, 18.) + .26 * pow(glare, 105.));
	ALBEDO = mix(hills, vec3(.38, .64, .81), smoothstep(.40, .82, d.y));
}
