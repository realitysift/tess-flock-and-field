extends RefCounted
## Shell fur and coat colours for the working dogs. The authored mesh, rig and
## painted markings stay as they are. Rest positions are copied into the UVs
## once, so each strand stays rooted to the skin while the body moves.
const COATS={
	"tess":{"dark":Color("2b262e"),"warm":Color("2b262e"),"light":Color("fff6e8"),"merle":0.0},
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
uniform float crook=1.;
varying vec3 rest;
varying vec3 paint;
float h3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
// Coordinates that run with the coat: back along the body, then down the
// chest and legs. x and y cross the strand, z follows it.
vec3 flow(vec3 r){
	float a=1.5708*max(smoothstep(-.10,-.27,r.z)*(1.-smoothstep(-.36,-.42,r.z)),1.-smoothstep(.20,.34,r.y));
	float c=cos(a),s=sin(a);
	return vec3(r.x,r.y*c-r.z*s,r.z*c+r.y*s);
}
float dab(vec3 r,vec3 at,vec3 size_){vec3 d=(vec3(abs(r.x),r.y,-r.z)-at)/size_;return exp(-dot(d,d));}
// Soft shade in the hollows of the face, so the fur keeps the skull's planes:
// under the cheekbone, the inner corner of the eye, the stop and the lips.
float form(vec3 r){
	if(r.z>-.34) return 1.;
	float f=1.;
	f-=.34*dab(r,vec3(.064,.534,.452),vec3(.026,.016,.040));
	f-=.42*dab(r,vec3(.033,.586,.474),vec3(.011,.015,.012));
	f-=.16*dab(r,vec3(0.,.592,.480),vec3(.024,.012,.014));
	f-=.26*dab(r,vec3(.040,.504,.525),vec3(.016,.007,.050));
	f-=.22*smoothstep(.512,.488,r.y)*smoothstep(-.36,-.42,r.z);
	f+=.20*dab(r,vec3(.047,.619,.456),vec3(.018,.009,.018));
	f+=.12*dab(r,vec3(.078,.570,.425),vec3(.020,.010,.030));
	return f;
}
vec3 coat(vec3 c,vec3 r){
	float lum=dot(c,vec3(.3,.59,.11));
	float white=smoothstep(.10,.34,lum);
	// The flank crook and stripe belong to Tess alone.
	white*=1.-(1.-crook)*smoothstep(.325,.35,r.y)*smoothstep(.0,.03,r.z)*(1.-smoothstep(.17,.20,r.z));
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
	return mix(made,c,max(face*(1.-white),smoothstep(.12,.22,hue)*step(r.z,-.36)));
}
"""
const BASE="shader_type spatial;\nrender_mode cull_disabled,specular_disabled;\n"+SHARED+"""
void vertex(){rest=vec3(UV,UV2.x);paint=COLOR.rgb;}
// Paint the eye by direction from its centre, so it is round at any size:
// pupil, amber iris that catches light low down, dark rim, wet highlight.
vec4 eye_paint(vec3 r,vec3 n){
	vec3 d=(vec3(abs(r.x),r.y,r.z)-vec3(.044,.583,-.454))/vec3(.0185,.0165,.0185);
	float size_=length(d);
	if(size_<.90 || size_>1.13) return vec4(0.);
	d/=size_;
	float a=acos(clamp(dot(d,normalize(vec3(.30,.03,-.95))),-1.,1.));
	vec3 iris=mix(vec3(.085,.030,.010),vec3(.40,.165,.045),smoothstep(.35,-.55,d.y));
	iris*=.82+.18*sin(atan(d.y,d.x)*23.);
	vec3 c=mix(vec3(.008,.006,.006),iris,smoothstep(.50,.58,a));
	c=mix(c,vec3(.010,.007,.007),smoothstep(.86,1.0,a));
	float wet=smoothstep(.955,.975,dot(n,normalize(vec3(-.30,.50,.81))));
	wet+=.35*smoothstep(.965,.985,dot(n,normalize(vec3(.42,-.12,.90))));
	return vec4(mix(c,vec3(1.),clamp(wet,0.,1.)*step(a,1.05)),1.);
}
void fragment(){
	float grain=n3(flow(rest)*vec3(190.,190.,20.));
	ALBEDO=coat(paint,rest)*form(rest)*mix(.70,1.,grain);
	ROUGHNESS=.95;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=vec3(1.,.72,.40)*rim*.10;
	if(rest.z<-.44){
		vec4 eye=eye_paint(rest,NORMAL);
		if(eye.a>.5){ALBEDO=eye.rgb;EMISSION=eye.rgb*.34;}
		else if(rest.z<-.545 && rest.y>.522 && dot(paint,vec3(.33))<.05){
			// Damp leather: soft light along the top of the nose.
			ALBEDO=vec3(.036,.030,.033);
			float top=max(dot(NORMAL,normalize(vec3(-.12,.80,.58))),0.);
			EMISSION=vec3(.80,.84,.92)*(pow(top,5.)*.10+pow(top,26.)*.20);
		}
	}
}
"""
const SHELL="shader_type spatial;\nrender_mode cull_disabled,specular_disabled;\n"+SHARED+"""
uniform float shell=0.;
uniform float reach=.046;
uniform vec3 blow=vec3(0.);
varying float tall;
varying flat float strand;
void vertex(){
	rest=vec3(UV,UV2.x);paint=COLOR.rgb;
	// A hair thinner than a pixel turns into loose dots. From further back
	// draw fewer, thicker locks, about two pixels wide. One size per dog, so
	// the coat never swims.
	vec3 seat=(VIEW_MATRIX*vec4(NODE_POSITION_WORLD,1.)).xyz;
	float pixel=2.*max(-seat.z,.3)/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	strand=430./exp2(clamp(round(log2(430.*pixel*2.)),0.,3.));
	vec3 r=rest;
	// Short on the face, feet and lower leg. Long at ruff, breeches and tail.
	float body=smoothstep(.17,.33,r.y);
	// Ears are short-haired too. Long hair there tore the thin tips apart.
	float head=max(smoothstep(-.33,-.40,r.z),smoothstep(.585,.615,r.y)*step(r.z,-.30));
	float ruff=smoothstep(-.10,-.20,r.z)*(1.-head)*(1.-smoothstep(.50,.60,r.y)*.35);
	float tail=smoothstep(.27,.36,r.z);
	tall=mix(.10,1.,max(body,tail));
	tall=mix(tall,1.35,ruff*body);
	tall=mix(tall,1.75,tail);
	// Collie feathering: behind the forelegs, down the breeches and along the
	// belly. It hangs from the back edge only, so the leg still reads as fine.
	vec3 n=normalize(NORMAL);
	float trail=smoothstep(.15,.75,n.z);
	float fore=trail*step(r.z,-.05)*smoothstep(.07,.15,r.y)*(1.-smoothstep(.30,.38,r.y));
	float breech=trail*smoothstep(.19,.25,r.z)*smoothstep(.15,.23,r.y)*(1.-tail);
	float fringe=smoothstep(.35,.85,-n.y)*smoothstep(.17,.21,r.y)*(1.-smoothstep(.33,.37,r.y))*step(abs(r.z),.22);
	float feather=max(max(fore,breech),fringe*.8);
	tall=max(tall,mix(tall,1.75,feather));
	tall*=mix(1.,.16,head);
	float t=shell*shell*.45+shell*.55;
	vec3 lie=vec3(0.,-1.15,1.25)*mix(1.,.35,head);
	lie=mix(lie,vec3(0.,-1.9,.25),ruff);
	lie=mix(lie,vec3(0.,-1.5,1.05),feather)+blow*3.;
	VERTEX+=normalize(NORMAL*mix(1.,.62,shell)+lie*shell)*reach*tall*t;
}
void fragment(){
	if(tall<.13) discard;
	// No hair on the eyes or nose.
	if(rest.z<-.44){
		vec3 eye=(vec3(abs(rest.x),rest.y,rest.z)-vec3(.044,.583,-.457))/vec3(.0205,.0185,.0235);
		vec3 nose=(rest-vec3(0.,.5475,-.586))/vec3(.031,.025,.027);
		if(dot(eye,eye)<1. || dot(nose,nose)<1.) discard;
	}
	// Finer across the coat than along it, so tufts read as combed hair.
	vec3 f=flow(rest);
	vec3 p=f*vec3(strand,strand,24.);
	vec3 cell=floor(p);
	float id=h3(cell);
	float clump=n3(f*vec3(58.,58.,7.));
	float length_=mix(.62,1.,id)*mix(.42,1.15,clump);
	vec2 q=fract(p.xy)-.5;
	float thick=sqrt(max(1.-shell/length_,0.))*.66;
	if(shell>length_ || dot(q,q)>thick*thick) discard;
	vec3 c=coat(paint,rest);
	ALBEDO=c*form(rest)*mix(.74,1.08,shell)*mix(.95,1.04,id)*mix(.87,1.06,clump);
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
		out.surface_set_material(i,mesh.surface_get_material(i))
	cache[key]=out
	return out

func dress(actor:Node3D,id:String,quality:int,relief:=0):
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
	var count:int=int([0,9,14][quality]*[1.0,.6,.4][relief])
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
	m.set_shader_parameter("crook",1.0 if tones==COATS.tess else 0.0)

const WOOL="""
shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform float shell=0.;
uniform vec3 tint:source_color=vec3(1.);
varying vec3 rest;
varying float wool;
float h3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){
	rest=vec3(UV,UV2.x);
	// Body only. Face, ears and legs keep their short hair.
	wool=smoothstep(.10,.30,dot(COLOR.rgb,vec3(.33)))*smoothstep(.27,.36,rest.y)*smoothstep(-.47,-.40,rest.z);
	float curl=n3(rest*15.);
	VERTEX+=NORMAL*wool*shell*mix(.030,.092,curl);
}
void fragment(){
	if(wool<.45) discard;
	float curl=n3(rest*15.);
	float lock=n3(rest*vec3(62.,62.,62.));
	if(lock<shell*.60+.10) discard;
	ALBEDO=tint*mix(.60,1.10,shell)*mix(.82,1.06,curl);
	ROUGHNESS=1.;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	EMISSION=tint*vec3(1.,.78,.50)*rim*.20*shell;
}
"""
# Loose curls over the nearest thing to a budget: small flocks get more.
static var fleece:={}
static func woolly(flock:Array,quality:int,relief:=0):
	var layers:=0 if quality==0 or flock.is_empty() else clampi(int([0,64,110][quality]*[1.0,.5,0.0][relief]/flock.size()),0,5)
	for actor in flock:
		for part in actor.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var own=part.get_surface_override_material(i)
				if own==null: continue
				own.next_pass=stack(own.albedo_color,layers) if layers>0 else null
			if layers>0 and not part.has_meta("rooted"):
				var kept:=[]
				for i in part.mesh.get_surface_count(): kept.append(part.get_surface_override_material(i))
				part.mesh=rooted(part.mesh)
				for i in kept.size(): part.set_surface_override_material(i,kept[i])
				part.set_meta("rooted",true)

static func stack(tint_:Color,layers:int)->ShaderMaterial:
	var key:=tint_.to_html()+str(layers)
	if fleece.has(key): return fleece[key]
	if not code.has("wool"):
		var s:=Shader.new()
		s.code=WOOL
		code["wool"]=s
	var first:ShaderMaterial
	var last:ShaderMaterial
	for i in layers:
		var m:=ShaderMaterial.new()
		m.shader=code["wool"]
		m.set_shader_parameter("shell",(i+1.0)/layers)
		m.set_shader_parameter("tint",tint_)
		if last: last.next_pass=m
		else: first=m
		last=m
	fleece[key]=first
	return first

func wind(v:Vector3):
	for s in shells: s.set_shader_parameter("blow",v)
