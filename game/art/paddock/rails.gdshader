shader_type spatial;
render_mode specular_disabled;
uniform bool painted=false;
uniform sampler2D sheet : source_color, repeat_disable, filter_linear_mipmap;
varying vec2 board;
varying float age;
varying float foot;

void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	bool post=length(MODEL_MATRIX[1].xyz)>1.;
	float seed=dot(centre,vec3(1.17,19.2,2.63));
	age=.5+.5*sin(seed);
	if(post){
		// A weathered, sloping cut on the end. Keep the centre line fixed.
		VERTEX.y-=max(0.,VERTEX.y)*(.048+.084*VERTEX.x*sin(seed));
		VERTEX.x*=1.-.06*VERTEX.y;
	}else{
		VERTEX.y+=(1.-abs(VERTEX.z)*2.)*(.32*age-.24);
	}
	board=vec2(.51,.51)+.48*vec2(.86*UV.x+.12*age,UV.y+.12*fract(seed));
	foot=smoothstep(-.08,.65,(MODEL_MATRIX*vec4(VERTEX,1.)).y);
}

void fragment(){
	vec3 oak=texture(sheet,board).rgb;
	float silver=dot(oak,vec3(.37,.49,.14));
	ALBEDO=mix(oak,vec3(silver),.28+age*.39)*mix(vec3(.53,.64,.46),vec3(1.19,1.12,1.),foot);
	if(painted){
		float edge=smoothstep(.73,.95,1.-abs(dot(NORMAL,VIEW)))*(1.-smoothstep(5.,25.,length(VERTEX)));
		vec3 grain=mix(vec3(.31,.18,.145),vec3(.82,.55,.31),smoothstep(.15,.64,silver));
		ALBEDO=mix(mix(ALBEDO,grain,.58),vec3(.17,.13,.14),.8*edge);
	}
	ROUGHNESS=1.;
}
