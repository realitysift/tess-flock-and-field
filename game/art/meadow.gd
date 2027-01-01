extends MultiMeshInstance3D
## Dense swaying grass around the dog. One batch wraps with her in the vertex
## shader, so the number of blades never depends on the size of the field.
const TILE:=21.0
const COUNT=[0,8200,13000]
var ground:ShaderMaterial
var paddock_focus:=false
const CODE="""
shader_type spatial;
render_mode cull_disabled,specular_disabled;
#include "res://game/art/gust.gdshaderinc"
uniform vec3 focus;
uniform vec3 dog;
uniform vec4 area;
uniform vec4 mask_area;
uniform vec3 root_tint:source_color;
uniform vec3 tip_tint:source_color;
uniform float tile=26.;
uniform sampler2D pasture_mask : filter_linear, repeat_disable;
uniform bool offham=false;
uniform bool paddock=false;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform vec4 relief_area;
varying float sun_patch;
varying float up;
varying float shade;
varying float flower;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	vec2 seat=MODEL_MATRIX[3].xz;
	vec2 at=seat+tile*floor((focus.xz-seat)/tile+.5);
	float away=distance(at,focus.xz);
	float patch_=noise(at*.21);
	float fleck=hash(floor(at*3.));
	float inside=step(area.x,at.x)*step(area.y,at.y)*step(at.x,area.z)*step(at.y,area.w);
	float grow=(1.-smoothstep(tile*.34,tile*.49,away))*mix(.62,1.12,patch_)*inside;
	sun_patch=.5;
	if(offham){
		vec2 uv=(at-mask_area.xy)/mask_area.zw;
		vec2 mask=textureLod(pasture_mask,uv,0.).rg;
		sun_patch=mask.r;
		float fade=1.-smoothstep(tile*.20,tile*.49,away+.85*(patch_-.5));
		if(paddock) fade=1.-smoothstep(3.35,10.25,away+1.08*(patch_-.5));
		grow=inside*fade*mix(.58,1.12,patch_)*(1.-smoothstep(.16,.84,mask.g+.52*(fleck-.5)));
	}
	up=UV.y;
	shade=noise(at*.55)*.6+fleck*.4;
	flower=UV.x;
	// Few flowers, gathered in drifts.
	if(flower>.5) grow*=step(.66,noise(at*.16+9.))*step(.55,hash(at));
	VERTEX*=grow;
	float gust=field_gust(at,TIME);
	vec2 bend=WIND_DIR*(.01+.103*gust)+vec2(sin(TIME*2.7+at.x*1.9),cos(TIME*2.2+at.y*1.7))*.018;
	vec2 press=at-dog.xz;
	float near=1.-smoothstep(.12,.85,length(press));
	bend+=normalize(press+vec2(.001))*near*.24;
	VERTEX.xz+=bend*up*up*grow;
	VERTEX.y-=near*.11*up;
	VERTEX.y+=textureLod(relief,(at-relief_area.xy+.5)/relief_area.zw,0.).r*inside;
	VERTEX.xz+=at-seat;
	NORMAL=normalize(vec3(bend.x*.8,1.,bend.y*.8));
}
void fragment(){
	vec3 c=mix(root_tint,tip_tint,up*mix(.65,1.12,shade));
	if(offham) c*=mix(vec3(.75,.85,1.04),vec3(1.13,1.03,.86),sun_patch);
	if(paddock){
		// Match the green hollows and straw-coloured high spots on the ground.
		vec3 turf=mix(vec3(.23,.37,.21),vec3(.60,.66,.31),sun_patch);
		c=mix(turf*.81,c,up*.62+.37);
	}
	if(flower>.5 && up>.8) c=offham && shade<.55 ? vec3(1.,.61,.045) : COLOR.rgb;
	ALBEDO=c;
	ROUGHNESS=1.;
	// Low sun shows through the tips.
	EMISSION=(flower>.5?vec3(.05):vec3(.20,.16,.02))*up*up*shade;
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}
"""

static func tuft(compact:=false,paddock:=false)->ArrayMesh:
	var v:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var col:=PackedColorArray()
	for i in 6:
		var a:=i*2.39996
		var d:=Vector3(cos(a),0,sin(a))
		var side:=d.cross(Vector3.UP)*(.011+.002*(i%3))
		var foot:=d*(.03+.021*i)
		var tall:float=.15+.028*((i*5)%4)
		var knee:=foot+d*.02+Vector3.UP*tall*.55
		var tip:=foot+d*(.055+.012*(i%3))+Vector3.UP*tall
		if paddock:
			# Short straight shoots between longer curving blades. Keep
			# six blades per tuft and spend the flower quads on the bends.
			side*=.93
			foot-=Vector3.UP*.008
			tall*=.91 if i%3 else 1.43
			knee=foot+d*.016+Vector3.UP*tall*.61
			tip=foot+d*(.065+.009*i)+Vector3.UP*tall
		# Offham retains all six swaying blades. Match the projected area of
		# the bent blade with a broader base and one tapered face.
		if compact and (not paddock or i%3!=0):
			var width:=side if paddock else side*1.35
			for p in [foot-width,foot+width,tip]:
				indices.append(v.size())
				v.append(p)
				uv.append(Vector2(0,p.y/tall))
				col.append(Color.WHITE)
			continue
		# Three triangles share five animated corners, including the bent knee.
		var base:=v.size()
		for j in [0,1,2,0,2,3,3,2,4]: indices.append(base+j)
		for p in [[foot-side,0.],[foot+side,0.],[knee+side*.8,.55],[knee-side*.8,.55],[tip,1.]]:
			v.append(p[0])
			uv.append(Vector2(0,p[1]))
			col.append(Color.WHITE)
	# One little flower on a stalk. The shader hides most of them.
	var head:=Vector3(.05,.23,.02)
	if compact and not paddock:
		# Two facets cover the same tiny flower head, most of which are
		# collapsed by the patch mask even when the grass is fully grown.
		var a:=Vector3(.034,.009,0)
		var b:=Vector3(0,.006,.034)
		var base:=v.size()
		for j in [0,1,2,2,3,0]: indices.append(base+j)
		for p in [head+a,head+b,head-a,head-b]:
			v.append(p)
			uv.append(Vector2(1,1))
			col.append(Color("fff3d6"))
	elif not paddock:
		for k in 5:
			var a:=k*TAU/5
			var b:=a+TAU/5*.86
			for p in [head,head+Vector3(cos(a),.12,sin(a))*.034,head+Vector3(cos(b),.12,sin(b))*.034]:
				indices.append(v.size())
				v.append(p)
				uv.append(Vector2(1,1))
				col.append(Color("fff3d6"))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_COLOR]=col
	var n:=PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL]=n
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func plant(world,quality:int):
	name="Meadow"
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng:=RandomNumberGenerator.new()
	rng.seed=5
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	paddock_focus=world.painted or world.orchard
	mm.mesh=tuft(world.offham or paddock_focus,paddock_focus)
	mm.instance_count=COUNT[2]
	for i in mm.instance_count:
		var turn:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*rng.randf_range(.75,1.25))
		if world.orchard: turn=turn.scaled(Vector3(1.05,1.33,1.05))
		mm.set_instance_transform(i,Transform3D(turn,Vector3(rng.randf_range(-TILE,TILE)*.5,0,rng.randf_range(-TILE,TILE)*.5)))
	mm.custom_aabb=AABB(Vector3(-300,-1,-300),Vector3(600,6,600))
	multimesh=mm
	var s:=Shader.new()
	s.code=CODE.replace("VERTEX*=grow;","VERTEX=(MODEL_MATRIX*vec4(VERTEX*grow,0.)).xyz;").replace("NORMAL=normalize(vec3(bend.x*.8,1.,bend.y*.8));","VERTEX=(VIEW_MATRIX*vec4(VERTEX+vec3(seat.x,0.,seat.y),1.)).xyz;")
	s.code=s.code.replace("render_mode cull_disabled","render_mode skip_vertex_transform,cull_disabled")
	ground=ShaderMaterial.new()
	ground.shader=s
	ground.set_shader_parameter("tile",TILE)
	if world.orchard:
		ground.set_shader_parameter("offham",true)
		var mask:Rect2=world.bounds
		ground.set_shader_parameter("mask_area",Vector4(mask.position.x,mask.position.y,mask.size.x,mask.size.y))
		ground.set_shader_parameter("pasture_mask",ImageTexture.create_from_image(preload("res://game/art/paddock/orchard.gd").grass_mask(world)))
	elif world.offham or paddock_focus:
		ground.set_shader_parameter("offham",true)
		var mask:Rect2=world.village.area
		ground.set_shader_parameter("mask_area",Vector4(mask.position.x,mask.position.y,mask.size.x,mask.size.y))
		ground.set_shader_parameter("pasture_mask",ImageTexture.create_from_image(world.village.stain))
	var b:Rect2=world.bounds
	ground.set_shader_parameter("area",Vector4(b.position.x,b.position.y,b.end.x,b.end.y))
	ground.set_shader_parameter("root_tint",Color("3f7422").lerp(world.meadow,.10))
	ground.set_shader_parameter("tip_tint",Color("98bf3c").lerp(world.meadow,.18))
	if world.orchard:
		ground.set_shader_parameter("paddock",true)
		ground.set_shader_parameter("root_tint",Color("426634"))
		ground.set_shader_parameter("tip_tint",Color("b8c665"))
	elif world.painted:
		ground.set_shader_parameter("paddock",true)
		ground.set_shader_parameter("root_tint",Color("39694d") if world.mere else Color("2f5f2c") if world.winter else Color("466934"))
		ground.set_shader_parameter("tip_tint",Color("acc968") if world.mere else Color("8fb851") if world.winter else Color("cebf60"))
	ground.set_shader_parameter("relief",world.relief.texture())
	ground.set_shader_parameter("relief_area",Vector4(world.relief.origin.x,world.relief.origin.y,world.relief.size.x,world.relief.size.y))
	material_override=ground
	tier(quality)

func tier(quality:int,relief:=0):
	visible=quality>0
	# The old sparse tufts stay for Low graphics only.
	var sparse=get_parent().game.world.get_node_or_null("tuft") if get_parent() else null
	if sparse and quality>0: sparse.multimesh.visible_instance_count=0
	multimesh.visible_instance_count=int(COUNT[quality]*[1.0,.55,.3][relief])

func follow(eye:Vector3,dog:Vector3):
	if not visible: return
	ground.set_shader_parameter("focus",dog.lerp(eye,.57) if paddock_focus else eye)
	ground.set_shader_parameter("dog",dog)
