extends RefCounted
## Shell fur and coat colours for the working dogs. The authored mesh, rig and
## painted markings stay as they are. Rest positions are copied into the UVs
## once, so each strand stays rooted to the skin while the body moves.
const COATS={
	"tess":{"dark":Color("17141a"),"warm":Color("17141a"),"light":Color("fff6e8"),"merle":0.0},
	"moss":{"dark":Color("6f7f92"),"warm":Color("2a2c35"),"light":Color("fbf6ec"),"merle":1.0},
	"bracken":{"dark":Color("8a3f1d"),"warm":Color("a8552a"),"light":Color("fff3df"),"merle":0.0},
	"fern":{"dark":Color("1d1712"),"warm":Color("b5682f"),"light":Color("fff4e2"),"merle":0.0,"tan":1.0}
}
const SHARED="""
uniform vec3 dark:source_color;
uniform vec3 warm:source_color;
uniform vec3 pale:source_color;
uniform float merle=0.;
uniform float tan_points=0.;
varying vec3 rest;
varying vec3 paint;
float h3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
vec3 coat(vec3 c,vec3 r){
	float lum=dot(c,vec3(.3,.59,.11));
	float white=smoothstep(.10,.34,lum);
	vec3 ground=dark;
	float patches=smoothstep(.50,.58,n3(r*17.+4.));
	ground=mix(ground,warm,patches*merle);
	// Tan points: brow and cheek, and the band above each white sock.
	float points=smoothstep(.10,.15,r.y)*(1.-smoothstep(.22,.30,r.y))+smoothstep(-.36,-.42,r.z)*smoothstep(.50,.45,r.y);
	ground=mix(ground,warm,clamp(points,0.,1.)*tan_points);
	// Keep eyes, nose and tongue exactly as painted.
	float face=smoothstep(-.455,-.475,r.z);
	float hue=max(max(c.r,c.g),c.b)-min(min(c.r,c.g),c.b);
	vec3 made=mix(ground,pale*mix(.82,1.,lum),white);
	return mix(made,c,max(face*(1.-white),smoothstep(.16,.30,hue)*step(r.z,-.36)));
}
"""
const BASE="shader_type spatial;\nrender_mode cull_disabled,specular_disabled;\n"+SHARED+"""
void vertex(){rest=vec3(UV,UV2.x);paint=COLOR.rgb;}
void fragment(){
	float grain=n3(rest*vec3(150.,150.,46.));
	ALBEDO=coat(paint,rest)*mix(.62,1.02,grain);
	ROUGHNESS=.95;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=vec3(1.,.72,.40)*rim*.10;
}
"""
const SHELL="shader_type spatial;\nrender_mode cull_disabled,specular_disabled;\n"+SHARED+"""
uniform float shell=0.;
uniform float reach=.034;
uniform vec3 blow=vec3(0.);
varying float tall;
void vertex(){
	rest=vec3(UV,UV2.x);paint=COLOR.rgb;
	vec3 r=rest;
	// Short on the face, feet and lower leg. Long at ruff, breeches and tail.
	float body=smoothstep(.17,.33,r.y);
	float head=smoothstep(-.33,-.40,r.z);
	float ruff=smoothstep(-.10,-.20,r.z)*(1.-head)*(1.-smoothstep(.50,.60,r.y)*.35);
	float tail=smoothstep(.27,.36,r.z);
	tall=mix(.10,1.,max(body,tail));
	tall=mix(tall,1.35,ruff*body);
	tall=mix(tall,1.75,tail);
	tall*=mix(1.,.16,head);
	float t=shell*shell*.45+shell*.55;
	vec3 lie=vec3(0.,-.62,.95)*mix(1.,.35,head)+blow;
	VERTEX+=normalize(NORMAL+lie*shell*.85)*reach*tall*t;
}
void fragment(){
	if(tall<.13) discard;
	// Finer across the coat than along it, so tufts read as combed hair.
	vec3 p=rest*vec3(235.,235.,120.);
	vec3 cell=floor(p);
	float id=h3(cell);
	float clump=n3(rest*vec3(42.,42.,20.));
	float length_=mix(.30,1.,id)*mix(.55,1.12,clump);
	vec3 q=fract(p)-.5;
	float thick=(1.-shell/length_)*.62;
	if(shell>length_ || dot(q,q)>thick*thick+.03) discard;
	vec3 c=coat(paint,rest);
	ALBEDO=c*mix(.50,1.22,shell)*mix(.80,1.16,id);
	ROUGHNESS=1.;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.2);
	EMISSION=vec3(1.,.70,.38)*rim*mix(.03,.24,shell)*(.35+dot(c,vec3(.33)));
}
"""
var parts:Array[MeshInstance3D]=[]
var shells:Array[ShaderMaterial]=[]
var base:ShaderMaterial
static var cache:={}
static var code:={}

static func shader(key:String)->Shader:
	if not code.has(key):
		var s:=Shader.new()
		s.code=BASE if key=="base" else SHELL
		code[key]=s
	return code[key]

static func rooted(mesh:Mesh)->ArrayMesh:
	var key:=mesh.get_rid().get_id()
	if cache.has(key): return cache[key]
	var out:=ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(i)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var uv:=PackedVector2Array()
		var uv2:=PackedVector2Array()
		uv.resize(points.size())
		uv2.resize(points.size())
		for k in points.size():
			uv[k]=Vector2(points[k].x,points[k].y)
			uv2[k]=Vector2(points[k].z,0)
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=uv2
		var flags:=0
		if a[Mesh.ARRAY_BONES]!=null and a[Mesh.ARRAY_BONES].size()==points.size()*8: flags=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},flags)
	cache[key]=out
	return out

func dress(actor:Node3D,id:String,quality:int):
	var tones:Dictionary=COATS.get(id,COATS.tess)
	if parts.is_empty():
		for part in actor.find_children("*","MeshInstance3D",true,false):
			part.mesh=rooted(part.mesh)
			parts.append(part)
	shells.clear()
	base=ShaderMaterial.new()
	base.shader=shader("base")
	tint(base,tones)
	var last:=base
	var count:int=[0,7,12][quality]
	for i in count:
		var layer:=ShaderMaterial.new()
		layer.shader=shader("shell")
		tint(layer,tones)
		layer.set_shader_parameter("shell",(i+1.0)/count)
		last.next_pass=layer
		shells.append(layer)
		last=layer
	for part in parts: part.material_override=base

func tint(m:ShaderMaterial,tones:Dictionary):
	m.set_shader_parameter("dark",tones.dark)
	m.set_shader_parameter("warm",tones.warm)
	m.set_shader_parameter("pale",tones.light)
	m.set_shader_parameter("merle",tones.merle)
	m.set_shader_parameter("tan_points",tones.get("tan",0.0))

func wind(v:Vector3):
	for s in shells: s.set_shader_parameter("blow",v)
