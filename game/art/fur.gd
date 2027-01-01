extends RefCounted
## The dogs' bodies and coats, and the sheep's wool.
##
## tools/art/export_animals.py packs Blender's sculptures into assets/dogs.bank:
## a skin, and a coat of tapered hair locks. Each lock is a thin ribbon that
## always turns to face the lens, so fur is smooth solid shape, never dots.
## tess.glb still supplies the bones and every movement.
const BANK:="res://assets/dogs.bank"
var drawn:=false
var sunlight:=Vector3.UP
# Use the same planes of colour on the skin and its ribbons. The lit material
# still receives the field's cast shadows. Ink stays inside the silhouette.
const PIGMENT="""
uniform bool drawn=false;
uniform vec3 sunlight=vec3(0.,1.,0.);
vec3 pigment(vec3 coat,vec3 normal,vec3 view,vec3 sun,float depth){
	float d=dot(normal,sun);
	float plane=smoothstep(.15,.43,d);
	float edge=1.-clamp(dot(normal,view),0.,1.);
	float chalk=smoothstep(.28,.65,coat.g);
	vec3 black=mix(vec3(.107,.114,.145),vec3(.20,.215,.26),plane);
	vec3 white=mix(vec3(.745,.716,.712),vec3(.907,.859,.802),plane);
	vec3 paint=mix(black,white,chalk);
	// Leave liver, tan points and warm skin in their own pigment.
	float neutral=1.-smoothstep(.055,.16,abs(coat.r-coat.b));
	paint=mix(coat,paint,.86*neutral);
	float rim=smoothstep(.83,.97,edge)*smoothstep(.48,.84,d);
	paint=mix(paint,mix(vec3(.33,.345,.38),vec3(1.,.96,.79),chalk),rim);
	float ink=smoothstep(.87,.998,edge)*(1.-smoothstep(5.,25.,depth));
	return mix(paint,vec3(.105,.11,.14),.50*ink);
}
"""
const SKIN="""
shader_type spatial;
render_mode cull_back,diffuse_lambert_wrap;
""" + PIGMENT + """
uniform bool tess=false;
uniform bool happy=false;
varying vec3 turn;
void vertex(){
	turn=COLOR.rgb*2.-1.;
	// The tongue's Finish channel goes from 188 at the root to 221 at the tip.
	if(happy && COLOR.a>.72 && COLOR.a<.88){
		float t=clamp((COLOR.a*255.-188.)/33.,0.,1.);
		VERTEX+=vec3(.006*t*t,.007+.010*t-.027*t*t*t*t,-.027*t+.010*t*t*t*t);
	}
}
// The cornea sits inside a sculpted almond opening. Keep the warm iris
// in shade under the upper lid. Tess has a painted catchlight above the pupil.
vec3 eye_paint(vec3 d,float side,vec3 n,out float shine){
	if(tess){
		vec2 uv=d.xy*1.76;
		float r=length(uv);
		float ring=smoothstep(.50,.62,r)*(1.-smoothstep(.85,1.02,r));
		vec3 brown=mix(vec3(.596,.394,.245),vec3(.204,.121,.083),smoothstep(-.80,.36,uv.y));
		shine=1.-smoothstep(.129,.25,length(uv-vec2(-.26,.32)));
		shine+=.47*(1.-smoothstep(.052,.109,length(uv-vec2(.31,-.34))));
		return mix(vec3(.028,.021,.029),brown,ring);
	}
	vec3 axis=normalize(vec3(.39*side,.065,-.92));
	float angle=1.-clamp(dot(d,axis),-1.,1.);
	float iris=smoothstep(.054,.083,angle)*(1.-smoothstep(.17,.24,angle));
	vec3 umber=mix(vec3(.37,.218,.115),vec3(.112,.065,.044),smoothstep(-.46,.13,d.y));
	vec3 c=mix(vec3(.024,.019,.022),umber,iris);
	shine=smoothstep(.985,.997,dot(n,normalize(vec3(-.25,.36,.91))));
	shine=max(shine,.72*smoothstep(.988,.999,dot(d,normalize(axis+vec3(-.14,.20,0.)))));
	shine+=.13*smoothstep(.98,.995,dot(n,normalize(vec3(.31,-.23,.93))));
	return c;
}
void fragment(){
	vec3 c=pow(COLOR.rgb,vec3(1.10));
	float kind=COLOR.a;
	SPECULAR=0.;ROUGHNESS=.6;
	if(kind>.9){
		ALBEDO=c;
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		EMISSION=vec3(1.,.80,.55)*rim*.05*(.3+c)+c*.05;
		if(drawn){
			ALBEDO=pigment(c,NORMAL,VIEW,mat3(VIEW_MATRIX)*sunlight,length(VERTEX));
			EMISSION=ALBEDO*.105;
		}
	}else if(tess && kind>.72){
		// Red stores the signed position across the curved tongue. Let the
		// centre groove fade before the rounded tip and into the mouth.
		float across=abs(turn.r);
		float t=clamp((kind*255.-188.)/33.,0.,1.);
		float crease=(1.-smoothstep(.025,.16,across))*smoothstep(.24,.56,t)*(1.-smoothstep(.86,1.,t));
		vec3 rose=vec3(.50+.23*smoothstep(.04,.67,t),c.gb);
		ALBEDO=rose*(1.-.33*crease-.17*smoothstep(.62,1.,across));
		EMISSION=ALBEDO*.23;
	}else if(kind>.5){
		float shine;
		ALBEDO=eye_paint(tess?turn:normalize(turn),kind>.6?1.:-1.,NORMAL,shine);
		EMISSION=ALBEDO*.25+vec3(shine*.9);
		ROUGHNESS=.3;
	}else if(tess && kind<.28){
		// Recessed nostrils stay dark even in full sun.
		ALBEDO=c;
	}else{
		// Damp leather.
		ALBEDO=c*.91;
		float top=max(dot(NORMAL,normalize(vec3(-.12,.80,.58))),0.);
		EMISSION=vec3(.80,.86,.95)*(pow(top,4.)*.14+pow(top,23.)*.12);
	}
}
"""
const LOCKS="""
shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
""" + PIGMENT + """
uniform float wide=1.;
uniform vec3 blow=vec3(0.);
varying float near_;
void vertex(){
	// UV.x is which edge of the lock, UV.y how far along it.
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
	float half_=COLOR.a*.008*wide;
	float pixel=2.*length(eye)/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
	// Fade the light and dark between locks once they are finer than a pixel,
	// so a distant coat reads as one soft surface and never sparkles.
	near_=clamp(half_*2.2/pixel,0.,1.);
	half_=max(half_,pixel*(drawn?.66:.42));
	VERTEX+=blow/(1.+2.*length(blow))*UV.y*UV.y*COLOR.a*.25;
	VERTEX+=normalize(cross(TANGENT,eye))*UV.x*half_;
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 c=pow(COLOR.rgb,vec3(1.10));
	float t=UV.y;
	// Fine painted strands inside each lock.
	float strand=.5+.5*sin(UV.x*7.+t*3.+COLOR.a*90.);
	float shade=mix(.76,1.07,pow(t,.8))*mix(.92,1.045,strand);
	// Short hair on the face lies flat, so it keeps one even tone.
	ALBEDO=c*mix(.92,shade,near_*smoothstep(.09,.17,COLOR.a));
	ROUGHNESS=.6;SPECULAR=0.;
	// A cool sheen along the back, and warm light through the outline.
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	float sheen=pow(max(dot(NORMAL,normalize(up+VIEW)),0.),9.);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.5);
	EMISSION=vec3(.62,.72,.90)*sheen*.07*mix(.5,1.5,t*strand)+vec3(1.,.74,.45)*rim*(.012+.10*c)*t+ALBEDO*.05;
	if(drawn){
		vec3 mass=pigment(c,NORMAL,VIEW,mat3(VIEW_MATRIX)*sunlight,length(VERTEX));
		ALBEDO=mass*mix(1.,shade,smoothstep(.52,1.,near_)*.55);
		EMISSION=mass*.145*(1.-.30*smoothstep(.35,.76,mass.g));
	}
}
"""
var coat:MeshInstance3D
var skin_material:ShaderMaterial
var hair:ShaderMaterial
static var file:PackedByteArray
static var index_:Dictionary
static var built:={}
static var code:={}

static func shader(key:String,text:String)->Shader:
	if not code.has(key):
		var s:=Shader.new()
		s.code=text
		code[key]=s
	return code[key]

# Everything is unpacked with whole-array engine calls, so a dog is ready in
# a moment even on an old phone. Nothing here loops over the vertices.
static func grid(raw:PackedByteArray,at:Array,count:int,format:int,size:int,into:int)->PackedByteArray:
	var n:=count*size
	var im:=Image.create_from_data(1024,count/1024,false,format,raw.slice(at[0],at[0]+n))
	at[0]+=n
	im.convert(into)
	return im.get_data()

static func whole(raw:PackedByteArray,at:Array,count:int)->PackedInt32Array:
	at[0]+=count*4
	return raw.slice(at[0]-count*4,at[0]).to_int32_array()

static func unpack(id:String)->Dictionary:
	if built.has(id): return built[id]
	if file.is_empty():
		file=FileAccess.get_file_as_bytes(BANK)
		index_=JSON.parse_string(file.slice(4,4+file.decode_u32(0)).get_string_from_utf8())
	var entry:Dictionary=index_.dogs[0]
	for d in index_.dogs:
		if d.id==id: entry=d
	var base:int=4+file.decode_u32(0)+int(entry.at)
	var raw:=file.slice(base,base+int(entry.packed)).decompress(int(entry.size),FileAccess.COMPRESSION_DEFLATE)
	var at:=[0]
	var n:=int(entry.skin)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=grid(raw,at,n,Image.FORMAT_RGBH,6,Image.FORMAT_RGBF).to_vector3_array()
	a[Mesh.ARRAY_NORMAL]=grid(raw,at,n,Image.FORMAT_RGBH,6,Image.FORMAT_RGBF).to_vector3_array()
	a[Mesh.ARRAY_COLOR]=grid(raw,at,n,Image.FORMAT_RGBA8,4,Image.FORMAT_RGBAF).to_color_array()
	a[Mesh.ARRAY_BONES]=whole(raw,at,n*4)
	a[Mesh.ARRAY_WEIGHTS]=grid(raw,at,n,Image.FORMAT_RGBA8,4,Image.FORMAT_RGBAF).to_float32_array()
	a[Mesh.ARRAY_INDEX]=whole(raw,at,int(entry.index))
	var skin:=ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var k:=int(entry.locks)
	var line:=[]
	for i in 3: line.append(grid(raw,at,k,Image.FORMAT_RGBH,6,Image.FORMAT_RGBF).to_vector3_array())
	var out:={"skin":skin,"line":line,"count":k,"coats":{}}
	out.normal=grid(raw,at,k,Image.FORMAT_RGBH,6,Image.FORMAT_RGBF).to_vector3_array()
	out.tangent=grid(raw,at,k,Image.FORMAT_RGBAH,8,Image.FORMAT_RGBAF).to_float32_array()
	out.color=grid(raw,at,k,Image.FORMAT_RGBA8,4,Image.FORMAT_RGBAF).to_color_array()
	out.bones=whole(raw,at,k*4)
	out.weights=grid(raw,at,k,Image.FORMAT_RGBA8,4,Image.FORMAT_RGBAF).to_float32_array()
	built[id]=out
	return out

# The first n locks of a dog. They are stored shuffled, so any number of them
# covers the whole body evenly.
static func locks(dog:Dictionary,n:int)->ArrayMesh:
	if dog.coats.has(n): return dog.coats[n]
	var points:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var tangent:=PackedFloat32Array()
	var color:=PackedColorArray()
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var uv:=PackedVector2Array()
	for part in [[0,Vector2(-.8,0)],[0,Vector2(.8,0)],[1,Vector2(-1,.5)],[1,Vector2(1,.5)],[2,Vector2(0,1)]]:
		points.append_array(dog.line[part[0]].slice(0,n))
		normal.append_array(dog.normal.slice(0,n))
		tangent.append_array(dog.tangent.slice(0,n*4))
		color.append_array(dog.color.slice(0,n))
		bones.append_array(dog.bones.slice(0,n*4))
		weights.append_array(dog.weights.slice(0,n*4))
		var spot:=PackedVector2Array()
		spot.resize(n)
		spot.fill(part[1])
		uv.append_array(spot)
	var index:=PackedInt32Array()
	index.resize(n*9)
	var w:=0
	for i in n:
		index[w]=i;index[w+1]=i+n;index[w+2]=i+3*n
		index[w+3]=i;index[w+4]=i+3*n;index[w+5]=i+2*n
		index[w+6]=i+2*n;index[w+7]=i+3*n;index[w+8]=i+4*n
		w+=9
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normal
	a[Mesh.ARRAY_TANGENT]=tangent
	a[Mesh.ARRAY_COLOR]=color
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=index
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	dog.coats[n]=mesh
	return mesh

func play_count(count:int,quality:int,relief:int)->int:
	var n:=int(float(count)*[.20,.50,1.0][quality]*[1.0,.6,.4][relief])
	return int(n*.78) if drawn else n

# Build these small meshes once for the selected dog when entering a field.
# The frame that has already missed its deadline only has to swap a mesh.
func prepare_play(id:String,quality:int):
	if quality==0: return
	var dog:=unpack(id)
	for step in 3: locks(dog,play_count(dog.count,quality,step))

# The four dogs share the same AnimationPlayer clips. A temporary pose after
# mixing gives just Tess a relaxed pant in portraits, including after a win.
class Pant extends SkeletonModifier3D:
	func _process_modification():
		var rig:=get_skeleton()
		var jaw:=rig.find_bone("jaw")
		if rig.get_bone_pose_rotation(jaw).x>-.206:
			rig.set_bone_pose_rotation(jaw,Quaternion(Vector3.RIGHT,-.415))

var pant:Pant

func dress(actor:Node3D,id:String,quality:int,relief:=0,close:=false):
	var body:MeshInstance3D
	for part in actor.find_children("*","MeshInstance3D",true,false):
		if part.name!="Coat": body=part;break
	var dog:=unpack(id)
	if body.mesh!=dog.skin: body.mesh=dog.skin
	if skin_material==null:
		skin_material=ShaderMaterial.new()
		skin_material.shader=shader("skin",SKIN)
	var happy:=id=="tess" and close
	if happy and not is_instance_valid(pant):
		pant=Pant.new()
		body.get_node(body.skeleton).add_child(pant)
	if is_instance_valid(pant): pant.active=happy
	skin_material.set_shader_parameter("tess",id=="tess")
	skin_material.set_shader_parameter("happy",happy)
	skin_material.set_shader_parameter("drawn",drawn)
	skin_material.set_shader_parameter("sunlight",sunlight)
	if body.material_override!=skin_material: body.material_override=skin_material
	if coat==null:
		coat=MeshInstance3D.new()
		coat.name="Coat"
		body.add_sibling(coat)
		coat.transform=body.transform
		coat.skin=body.skin
		coat.skeleton=body.skeleton
		coat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hair=ShaderMaterial.new()
		hair.shader=shader("locks",LOCKS)
		coat.material_override=hair
	# The menus and win screens get every lock. Out in the field she is a few
	# metres off, so fewer and broader locks look the same and cost less.
	var n:int=dog.count if close and quality>0 else play_count(dog.count,quality,relief)
	hair.set_shader_parameter("drawn",drawn)
	hair.set_shader_parameter("sunlight",sunlight)
	coat.mesh=locks(dog,n)
	hair.set_shader_parameter("wide",clampf(sqrt(float(dog.count)/n),1.0,1.9))

static var cache:={}
# The extra wool UVs change attributes, not indices. Preserve imported
# LOD streams on the Chalk sample so distant sheep needn't draw the
# full 3070-triangle original for each wool and shadow pass.
static func rooted(mesh:Mesh,preserve_lods:=false)->ArrayMesh:
	var key:=str(mesh.get_rid().get_id())+":"+str(preserve_lods)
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
		var lods:Dictionary={}
		if preserve_lods:
			var source:Dictionary=RenderingServer.mesh_get_surface(mesh.get_rid(),i)
			var stride:int=source.index_data.size()/maxi(1,source.index_count)
			for lod in source.get("lods",[]):
				var raw:PackedByteArray=lod.index_data
				var indices:=PackedInt32Array()
				if stride==2:
					indices.resize(raw.size()/2)
					for n in indices.size(): indices[n]=raw.decode_u16(n*2)
				elif stride==4:
					indices=raw.to_int32_array()
				if not indices.is_empty(): lods[lod.edge_length]=indices
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods,flags)
		out.surface_set_material(i,mesh.surface_get_material(i))
	cache[key]=out
	return out

const WOOL="""
shader_type spatial;
render_mode cull_back,specular_disabled,diffuse_lambert_wrap;
uniform bool painted=false;
uniform float shell=0.;
uniform vec3 tint:source_color=vec3(1.);
varying vec3 rest;
varying float wool;
varying float broad_curl;
float h3(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){
	rest=vec3(UV,UV2.x);
	// Follow the painted wool down the brisket and over the poll.
	// Keep the ear rims, dark cheeks and lower legs clear of curls.
	wool=smoothstep(.28,.54,COLOR.g)*smoothstep(.235,.32,rest.y)*smoothstep(-.56,-.47,rest.z);
	broad_curl=n3(rest*(painted?10.5:15.));
	float lift=painted?mix(.010,.042,smoothstep(.19,.81,broad_curl)):mix(.010,.047,broad_curl);
	VERTEX+=NORMAL*wool*shell*lift;
}
void fragment(){
	if(wool<.45) discard;
	// Distant sheep already have the curl sampled for the shell. Blend into
	// that value before the fine detail fades out, so there is no hard switch.
	float depth=length(VERTEX);
	float curl=broad_curl;
	if(depth<12.){
		curl=mix(n3(rest*(painted?10.5:15.)),broad_curl,smoothstep(8.,12.,depth));
	}
	ROUGHNESS=1.;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	if(!painted){
		float lock=n3(rest*vec3(85.,88.,78.));
		if(lock<max(0.,shell-.24)*.76) discard;
		ALBEDO=tint*vec3(1.,.96,.88)*mix(.68,.94,shell)*mix(.86,1.03,curl);
		EMISSION=tint*vec3(1.,.71,.36)*(.048+rim*.10*shell);
	}else{
		float top=dot(NORMAL,mat3(VIEW_MATRIX)*vec3(0.,1.,0.));
		float close=1.-smoothstep(4.,12.,depth);
		float lock=.5;
		if(depth<12.) lock=n3(rest*vec3(32.,37.,32.)+curl);
		float tuft=smoothstep(.24,.74,curl+.28*close*(lock-.5));
		float lift=smoothstep(-.69,.51,top+.22*(tuft-.5));
		vec3 fleece=mix(vec3(.785,.716,.607),vec3(.967,.919,.805),lift);
		float shade=mix(.907,1.042,tuft)*(1.+close*.17*(lock-.5));
		float edge=smoothstep(.42,.98,rim)*close;
		ALBEDO=mix(fleece*(.49+.58*tint)*shade,vec3(.31,.28,.21),edge*.44);
		EMISSION=ALBEDO*vec3(.125,.122,.115);
	}
}
"""
# Loose curls over the nearest thing to a budget: small flocks get more.
static var fleece:={}
static func woolly(flock:Array,quality:int,relief:=0,painted:=false,preserve_lods:=false):
	var layers:=0 if quality==0 or flock.is_empty() else clampi(int([0,64,110][quality]*[1.0,.5,0.0][relief]/flock.size()),0,5)
	if painted: layers=mini(1,layers)
	for actor in flock:
		for part in actor.find_children("*","MeshInstance3D",true,false):
			for i in part.mesh.get_surface_count():
				var own=part.get_surface_override_material(i)
				if own==null: continue
				var surface=stack(own.albedo_color,layers,painted) if layers>0 else null
				if own.next_pass!=surface: own.next_pass=surface
			if layers>0 and not part.has_meta("rooted"):
				var kept:=[]
				for i in part.mesh.get_surface_count(): kept.append(part.get_surface_override_material(i))
				part.mesh=rooted(part.mesh,preserve_lods)
				for i in kept.size(): part.set_surface_override_material(i,kept[i])
				part.set_meta("rooted",true)

static func stack(tint_:Color,layers:int,painted:=false)->ShaderMaterial:
	var key:=tint_.to_html()+str(layers)+str(painted)
	if fleece.has(key): return fleece[key]
	var first:ShaderMaterial
	var last:ShaderMaterial
	for i in layers:
		var m:=ShaderMaterial.new()
		m.shader=shader("wool",WOOL)
		m.set_shader_parameter("painted",painted)
		m.set_shader_parameter("shell",(i+1.0)/layers)
		m.set_shader_parameter("tint",tint_)
		if last: last.next_pass=m
		else: first=m
		last=m
	fleece[key]=first
	return first

func wind(v:Vector3):
	if hair: hair.set_shader_parameter("blow",v)
