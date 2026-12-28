extends Node3D
## Evening air for a field: sunbeams, low mist and a film grade. Looks only.
## A level asks for it with "mood":"evening". Godot's volumetric fog does not
## run in a browser, so beams are soft ribbons that turn to face the lens and
## mist is a few standing sheets. Eleven transparent shapes in two draws.
## Leaves with the first cut when frames run long, and never loads on Low.
const Nature=preload("res://game/art/nature.gd")
var beams:MeshInstance3D
var mist:MeshInstance3D
var air:Environment

const BEAM="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 to_sun;
uniform float glow_=.36;
varying vec3 spot;
void vertex(){
	vec3 lens=CAMERA_POSITION_WORLD-VERTEX;
	VERTEX+=normalize(cross(to_sun,lens)+vec3(0.,.0001,0.))*UV.x*UV2.x;
	spot=VERTEX;
}
void fragment(){
	float edge=1.-UV.x*UV.x;
	float s=UV2.y*9.;
	float streak=.62+.24*sin(UV.x*4.3+s)+.14*sin(UV.x*11.+s*2.3+TIME*.11);
	float along=smoothstep(0.,.22,UV.y)*(1.-smoothstep(.45,1.,UV.y));
	vec3 look=spot-CAMERA_POSITION_WORLD;
	float far=length(look);
	// Air glows most when you look toward the sun.
	float toward=.30+.70*pow(max(dot(look/far,to_sun),0.),2.);
	float glow=edge*edge*streak*along*toward*smoothstep(2.5,9.,far)*(.86+.14*sin(TIME*.23+s));
	ALBEDO=vec3(1.,.77,.46)*glow*glow_;
	ALPHA=1.;
}
"""
const MIST="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 to_sun;
varying vec3 spot;
varying vec3 face;
void vertex(){spot=VERTEX;face=NORMAL;}
void fragment(){
	vec3 look=spot-CAMERA_POSITION_WORLD;
	float far=length(look);
	look/=far;
	float across=spot.x+spot.z;
	float bank=texture(grain,vec2(across*.017+TIME*.0026,spot.y*.05+UV2.x)).r;
	bank=.55*bank+.45*texture(grain,vec2(across*.043-TIME*.0041,spot.y*.09+UV2.x*3.)).r;
	float a=smoothstep(.30,.72,bank+.22*(1.-UV.y));
	a*=smoothstep(0.,.10,UV.y)*pow(1.-UV.y,1.4)*smoothstep(0.,.10,UV.x)*smoothstep(0.,.10,1.-UV.x);
	a*=smoothstep(.06,.35,abs(dot(look,face)))*smoothstep(3.,10.,far);
	float glow=pow(max(dot(look,to_sun),0.),4.);
	ALBEDO=mix(vec3(.90,.79,.74),vec3(1.,.84,.62),glow);
	ALPHA=a*.62;
}
"""

func setup(world):
	name="Mood"
	air=world.air
	var sun:Vector3=world.sun.global_basis.z
	var b:Rect2=world.bounds
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		# Out of the trees on the sunny side, spaced like seeds.
		var seat:=Vector2(b.position.x-3.+Nature.spread(i)*b.size.x*.62,b.position.y-5.+Nature.spread(i,.37)*b.size.y*.42)
		var top:=Vector3(seat.x,8.2+Nature.spread(i,.7)*2.6,seat.y)
		var foot:=top-sun*(top.y-.25)/maxf(sun.y,.2)
		var wide:=.7+1.5*Nature.spread(i,.19)
		for c in [[-1,0],[-1,1],[1,1],[-1,0],[1,1],[1,0]]:
			st.set_uv(Vector2(c[0],c[1]))
			st.set_uv2(Vector2(wide,Nature.spread(i,.5)))
			st.add_vertex(top.lerp(foot,c[1]))
	beams=_sheet(st.commit(),BEAM,sun)
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0:=b.position.x-9.
	var x1:=b.end.x+9.
	var n:=b.position.y
	for row in [[Vector2(x0,n-3.2),Vector2(x1,n-3.2),2.1,.13],[Vector2(x0-8.,n-7.),Vector2(x1+8.,n-7.),3.4,.71],[Vector2(b.position.x-3.4,n),Vector2(b.position.x-3.4,b.end.y),2.0,.37],[Vector2(b.end.x+3.4,n),Vector2(b.end.x+3.4,b.end.y),2.0,.89]]:
		var p:Vector2=row[0]
		var q:Vector2=row[1]
		var out:=(q-p).normalized().orthogonal()
		for c in [[0,0],[0,1],[1,1],[0,0],[1,1],[1,0]]:
			var g:=p.lerp(q,c[0])
			st.set_normal(Vector3(out.x,0,out.y))
			st.set_uv(Vector2(c[0],c[1]))
			st.set_uv2(Vector2(row[3],0))
			st.add_vertex(Vector3(g.x,-.1+c[1]*row[2],g.y))
	mist=_sheet(st.commit(),MIST,sun)
	mist.material_override.set_shader_parameter("grain",world.detail())
	mist.sorting_offset=-20
	# Cool shade, warm light, a touch more bite. One small curve per channel.
	var curve:=Gradient.new()
	curve.offsets=PackedFloat32Array([0.,.25,.55,1.])
	curve.colors=PackedColorArray([Color(.012,.016,.045),Color(.235,.238,.262),Color(.565,.548,.530),Color(.985,.975,.930)])
	var tone:=GradientTexture1D.new()
	tone.gradient=curve
	tone.width=256
	air.adjustment_color_correction=tone
	air.adjustment_contrast=1.05
	air.adjustment_saturation=1.10
	air.adjustment_brightness=1.0
	if world.wild:
		# Pale and gentle: lifted shadows, cream whites, quieter colour.
		beams.material_override.set_shader_parameter("glow_",.15)
		curve.colors=PackedColorArray([Color(.022,.026,.036),Color(.245,.250,.250),Color(.590,.582,.556),Color(.985,.972,.935)])
		air.adjustment_contrast=1.06
		air.adjustment_saturation=.98

func _sheet(mesh:ArrayMesh,code:String,sun:Vector3)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=code
	m.set_shader_parameter("to_sun",sun)
	node.material_override=m
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-90,-3,-90),Vector3(180,30,180))
	add_child(node)
	return node

func tier(quality:int,relief:int):
	var on:=quality>0 and relief==0
	beams.visible=on
	mist.visible=on
	air.adjustment_enabled=quality>0 and relief<2
