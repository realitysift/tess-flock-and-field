extends MeshInstance3D
## A lens for the portrait shots only. Use scene depth to keep the moving
## dog sharp, including ears, whiskers and the spaces between the legs.
func _init():
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	mesh=quad
	cast_shadow=SHADOW_CASTING_SETTING_OFF
	extra_cull_margin=20.0
	var paint:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus;
void vertex() {
	POSITION=vec4(VERTEX.xy,1.0,1.0);
}
float paper(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment() {
	vec2 uv=SCREEN_UV;
	float z=mix(CLIP_SPACE_FAR,1.,textureLod(depth,uv,0.).r);
	vec4 view=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
	float distance_m=-view.z/view.w;
	float far_wash=smoothstep(focus+.42,focus+2.4,distance_m);
	float wash=max(far_wash,1.-smoothstep(.18,.62,distance_m/focus));
	// Broken, slightly horizontal strokes within the distant colours.
	vec2 p=uv*VIEWPORT_SIZE;
	float grain=paper(floor(p));
	float dab=paper(floor(p/vec2(7.,3.)+grain*.48));
	vec2 at=uv+vec2(dab-.5,grain-.5)*vec2(3.,1.6)/VIEWPORT_SIZE;
	float level=clamp(log2(VIEWPORT_SIZE.y*.006),1.5,3.4);
	vec2 r=vec2(1.3,.72)*exp2(level)/VIEWPORT_SIZE;
	vec3 c=textureLod(scene,at,level).rgb*.40;
	c+=textureLod(scene,at+r,level).rgb*.15;
	c+=textureLod(scene,at-r,level).rgb*.15;
	c+=textureLod(scene,at+vec2(r.x,-r.y),level).rgb*.15;
	c+=textureLod(scene,at+vec2(-r.x,r.y),level).rgb*.15;
	vec3 glow=mix(vec3(.30,.38,.22),vec3(1.,.82,.59),smoothstep(.15,.98,uv.y));
	c=mix(c,glow,.14*far_wash);
	c+=(grain-.5)*.022+(dab-.5)*.014;
	ALBEDO=c;
	ALPHA=wash;
}
"""
	paint.shader=shader
	paint.render_priority=120
	material_override=paint

func focus_at(metres:float):
	material_override.set_shader_parameter("focus",metres)
