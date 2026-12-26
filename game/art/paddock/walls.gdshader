shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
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
	ALBEDO=surface*COLOR.rgb;
	EMISSION=ALBEDO*.11;
	ROUGHNESS=1.;
}
