shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://game/art/gust.gdshaderinc"
uniform sampler2D sprays : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 lens;
uniform vec3 seat;
uniform bool parting;
uniform bool orchard_crown=false;
uniform bool spring=false;
uniform float rust = 0.;
varying vec3 crown_normal;

void vertex() {
	// The root stored per card lets a whole stem bend away together.
	vec2 root = UV2;
	float stretch = COLOR.a;
	VERTEX.xz += WIND_DIR * stretch * (.008 + .083 * field_gust(root, TIME));
	if (parting && VERTEX.y < 2.85) {
		vec2 sight = seat.xz - lens.xz;
		float along = dot(root - lens.xz, sight) / max(dot(sight, sight), .01);
		float t = clamp(along, 0., 1.);
		float side = distance(root, lens.xz + sight * t);
		float hide = (1. - smoothstep(.82, 1.65, side)) * (1. - smoothstep(1.32, 2.32, mix(lens.y, seat.y, t)));
		// Keep the flowers on the far side of the dog, as the hedge core does.
		hide *= 1. - smoothstep(.90, 1.02, along);
		// Fold the painted shoots with their clump, including side views.
		hide = max(hide, 1. - smoothstep(1.35, 2.75, distance(root, lens.xz)));
        if (orchard_crown) {
            // The little trees need a visible crown in side views and
            // during a gather. Only the sprays actually in the lens
            // line retreat; nearby overhead blossom stays visible.
            float height = mix(lens.y, seat.y, t);
            hide = (1. - smoothstep(.35, .92, side)) *
                (1. - smoothstep(.35, 1.1, abs(height - 1.36))) *
                smoothstep(-.05, .14, along) * (1. - smoothstep(.86, 1.02, along));
            hide = max(hide, 1. - smoothstep(.65, 1.32, distance(root, lens.xz)));
        }
		VERTEX.y = mix(VERTEX.y, -.15, hide);
	}
	crown_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
}

void fragment() {
	vec4 paint = texture(sprays, UV);
	// Winter keeps the leaf shapes and turns the pigment brown.
	paint.rgb = mix(paint.rgb, dot(paint.rgb, vec3(.35, .5, .15)) * vec3(1.02, .74, .55), rust);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = .45;
	// Both faces take their light from the crown, even on reversed cards.
	NORMAL = normalize(crown_normal);
	ALBEDO = paint.rgb * COLOR.rgb;
	if(spring){
		// Cream and cool petals stay pink in warm light; green shoots
		// retain a separate tint rather than taking the orange sun twice.
		if(UV.y<.43 && UV.x<.5) ALBEDO=mix(ALBEDO,vec3(.91,.78,.89)*max(.79,paint.r),.60);
		else ALBEDO*=vec3(.85,1.15,1.02);
	}
	vec3 scattered = UV.y < .43 ? vec3(.52, .45, .47) : vec3(.32, .23, .25);
	// Let light through the new green shoots without bleaching the crown.
	if (UV.y < .43 && UV.x > .5) scattered = vec3(.31, .37, .25);
	EMISSION = ALBEDO * mix(scattered, vec3(.10, .08, .09), rust);
	if(spring && UV.y<.43 && UV.x<.5) EMISSION+=ALBEDO*vec3(.18,.23,.30);
	ROUGHNESS = 1.;
}
