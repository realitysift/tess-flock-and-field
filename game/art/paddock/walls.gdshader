shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform bool painted=false;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
varying float shelter;
void vertex(){
	// The eaves screen the top of the plaster. Damp stone darkens near the ground.
	float foot=smoothstep(0.,1.12,VERTEX.y);
	float eaves=1.-smoothstep(0.,.83,abs(VERTEX.y-3.66));
	shelter=mix(.54,1.,foot)*(1.-.34*eaves*step(2.9,UV2.x));
}
void fragment(){
	float kind=UV2.x;
	vec2 axis=kind<.5 ? vec2(.52,.58) : vec2(.39,.55);
	vec2 cell=kind<.5 ? vec2(0.) : kind<1.5 ? vec2(0.,.5) : vec2(.5);
	vec2 uv=UV*axis;
	vec3 surface=textureGrad(sheet,cell+.008+.484*fract(uv),.484*dFdx(uv),.484*dFdy(uv)).rgb;
	float grit=dot(surface,vec3(.32,.5,.18));
	if(kind>2.5) surface=vec3(.84+grit*.22);
	else if(kind>1.5) surface*=1.20;
	else surface=mix(surface,vec3(grit),kind<.5?.52:.26)*1.26;
	ALBEDO=surface*COLOR.rgb*mix(vec3(.90,.95,1.),vec3(1.),shelter)*shelter;
	if(painted){
		// Shape the light under each overhang. Distance softens the ink.
		float outline=smoothstep(.78,.97,1.-abs(dot(NORMAL,VIEW)));
		float edge=outline*(1.-smoothstep(8.,25.,length(VERTEX)));
		ALBEDO=mix(ALBEDO*mix(vec3(.79,.76,.9),vec3(1.05,1.,.95),shelter),vec3(.21,.14,.17),edge*.7);
	}
	EMISSION=ALBEDO*.11;
	ROUGHNESS=1.;
}
