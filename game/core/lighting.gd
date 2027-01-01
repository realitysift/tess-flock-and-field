extends "res://game/art/world.gd"
# One small, tileable, mipmapped noise field for banks of cloud and
# leaf clusters. Generate once without consuming the level RNG.
static var flecks:ImageTexture
var air:Environment
var dome:ShaderMaterial
var leaf_base:ShaderMaterial
var leaf_loose:Material
var bramble_core:ShaderMaterial
var valley_spawn:Vector2
var estate_gate_x:float
const MarshArt=preload("res://game/art/paddock/marsh.gd")
const EstateArt=preload("res://game/art/paddock/estate.gd")
const ChalkArt=preload("res://game/art/paddock/chalk.gd")
const WealdArt=preload("res://game/art/paddock/weald.gd")

func build(level:Dictionary):
	var p:Array=level.get("dog",{}).get("p",[0.,0.])
	valley_spawn=Vector2(p[0],p[1])
	estate_gate_x=valley_spawn.x
	for gate in level.get("gates",[]):
		if gate.id=="pen_entry": estate_gate_x=(float(gate.a[0])+float(gate.b[0]))*.5
	super.build(level)

# Reframe the landmark against the open right-hand sky, not the objective HUD.
# This only changes the exterior plinth used by North Downs scenery.
func _mill_site()->Vector2:
	if not chalk: return super._mill_site()
	var z:=bounds.position.y-35.
	return Vector2(valley_spawn.x+(valley_spawn.y-z)*.31,z)

# Low parkland folds, outside the unchanged game relief and the house apron.
func _height(p:Vector2)->float:
	if marsh and margin_of(p)>=12.:
		# The marsh stays low. No changes to playing relief or existing banks.
		return .46*smoothstep(19.,70.,margin_of(p))*(.8+noise.get_noise_2dv(p*.14))
	if not estate or margin_of(p)<12.: return super._height(p)
	var margin:=margin_of(p)
	var site:=estate_site()
	var q:=Vector2(absf(p.x-site.x),absf(p.y-site.z))
	var apron:=maxf(smoothstep(17.,25.,q.x),smoothstep(11.5,20.,q.y))
	return apron*smoothstep(17.,59.,margin)*(3.2+1.45*sin(p.x*.045+p.y*.028)+1.1*noise.get_noise_2dv(p*.085))

func estate_site()->Vector3:
	# Pull the house clear of the gate camera while remaining outside play.
	var spread:=smoothstep(3.,20.,absf(valley_spawn.x-estate_gate_x))
	var z:=bounds.position.y-lerpf(25.,35.,spread)
	return Vector3(valley_spawn.x+lerpf(10.,5.,spread),0.,z)

func _manor(p:Vector3):
	if not estate:
		super._manor(p)
		return
	var start:Dictionary={}
	for key in ["walls","roof","timber"]: start[key]=batches.get(key,[]).size()
	var site:=estate_site()
	super._manor(site)
	EstateArt.dress_manor(self,site,start)
	_put("bale",site+Vector3(0,.035,8.3),Vector3(24.,.07,5.2),Color("aa9874"))

func _yew(p:Vector3,r:float):
	super._yew(p,r)
	# The existing collar was a raised clay disc. Keep the bushes and their
	# physical boundaries; let the feathered grass/earth mask meet the roots.
	if estate: batches["bale"].pop_back()

func marsh_church_site()->Vector3:
	return Vector3(valley_spawn.x+3.,0.,bounds.position.y-15.)

# Same centre lines, post spacing and rail heights as the stock fences.
# Romney uses the weathered shared rail section instead of striped boxes.
func _fence(a:Vector3,b:Vector3):
	if not marsh:
		super._fence(a,b)
		return
	var count:=ceili(a.distance_to(b)/2.5)
	if count==0: return
	for i in count+1:
		var base:=a.lerp(b,float(i)/count)
		_put("post",base+Vector3.UP*.57,Vector3(.127,1.15,.127),Color("89633d"))
		if i==count: continue
		var end:=a.lerp(b,float(i+1)/count)
		for y in [.34,.65,.96]:
			_timber(base+Vector3.UP*y,end+Vector3.UP*y,.073,.106,Color("b38b5e"),"rail")

func _marshland():
	var start:Dictionary={}
	for key in ["walls","roof","timber","spire"]: start[key]=batches.get(key,[]).size()
	super._marshland()
	var old:=Vector3(bounds.get_center().x-15.,0.,bounds.position.y-9.)
	var site:=marsh_church_site()
	var shape:=Vector3(1.20,1.26,1.20)
	var old_hut:=Vector3(bounds.get_center().x+13.,0.,bounds.position.y-7.5)
	var hut:=Vector3(bounds.position.x-12.,0.,bounds.position.y-14.)
	for key in start:
		var parts:Array=batches.get(key,[])
		for i in range(start[key],parts.size()):
			var t:Transform3D=parts[i][0]
			if absf(t.origin.x-old_hut.x)<3.5 and absf(t.origin.z-old_hut.z)<3.:
				t.origin=hut+(t.origin-old_hut)*.88
				t.basis=t.basis.scaled(Vector3.ONE*.88)
				parts[i][0]=t
				parts[i][1]=Color("9e927c") if key=="walls" else Color("615d50")
				continue
			if absf(t.origin.x-old.x)>6.5 or absf(t.origin.z-old.z)>4.: continue
			t.origin=site+(t.origin-old)*shape
			t.basis=t.basis.scaled(shape)
			parts[i][0]=t
			parts[i][1]=Color("b4ad96") if key=="walls" else Color("535c66") if key in ["roof","spire"] else Color("544a40")
	# A little worn stonework around the original windows and along the
	# eaves. All these decorative parts are outside the north fence.
	var stone:=Color("d6c6a4")
	for side in [-1,1]:
		for x in [-3.6,-1.2,1.2,3.6]:
			var centre:=site+Vector3(x*1.2,2.20,side*2.86)
			for dx in [-.5,.5]: _put("walls",centre+Vector3(dx,0,0),Vector3(.12,1.86,.18),stone)
			_put("walls",centre+Vector3(0,.88,0),Vector3(1.06,.17,.20),stone)
			_put("walls",centre+Vector3(0,-.9,0),Vector3(1.10,.14,.24),stone)
		for x in [-5.95,5.95]: _put("walls",site+Vector3(x,1.12,side*2.95),Vector3(.42,2.24,.42),stone)

	# Ragstone footing, buttresses and pale west edge. Actual masonry stays
	# outside the north fence; no collision or pen edits.
	for side in [-1,1]:
		_put("walls",site+Vector3(0,.33,side*2.85),Vector3(13.1,.65,.32),Color("938b73"))
		_put("walls",site+Vector3(0,3.64,side*2.85),Vector3(13.25,.15,.27),Color("d9c6a0"))
		for x in [-6.3,-2.85,2.85,6.3]:
			_put("walls",site+Vector3(x,1.25,side*2.9),Vector3(.43,2.5,.52),stone)
			_put("walls",site+Vector3(x,2.65,side*2.9),Vector3(.55,.23,.64),stone)
		for row in 5:
			for j in 11:
				var x:float=-6.04+j*1.12+.24*(row%2)
				var y:float=.75+row*.54
				# Only a few irregular blocks, not a grid of large bricks.
				if absf(fposmod(x+.6,2.88)-1.44)<.50 and y>1.1: continue
				if (row*7+j*3)%5==1: continue
				var tint:=Color("b2a48a").lerp(Color("d3c2a5"),.5+.5*sin(j*3.2+row*5.8))
				_put("walls",site+Vector3(x,y,side*2.78),Vector3(.79+.13*sin(j*7.+row),.30,.10),tint)
	_put("walls",site+Vector3(-6.65,1.85,0),Vector3(.22,3.72,5.7),Color("d2bb92"))
	MarshArt.dress_banks(self,valley_spawn)

func _tree(p:Vector3,scale_factor:float):
	if not estate:
		super._tree(p,scale_factor)
		return
	# Keep the same tree roots and random stream; give the avenue a higher
	# crown and clear the front of the manor without moving fences.
	var start:Dictionary={}
	for key in ["trunk","timber","crown","hedge"]: start[key]=batches.get(key,[]).size()
	super._tree(p,scale_factor)
	var site:=estate_site()
	var shape:=Vector3(1.08,1.45,1.08)
	for key in start:
		var parts:Array=batches.get(key,[])
		if p.z<bounds.position.y+3. and absf(p.x-site.x)<19.:
			parts.resize(start[key])
			continue
		for i in range(start[key],parts.size()):
			var t:Transform3D=parts[i][0]
			t.origin=p+(t.origin-p)*shape
			t.basis=t.basis.scaled(shape)
			parts[i][0]=t

# Modestly rounder hearts under the existing cutout cards, limited to
# Estate. Maintain the old radius; no three-shell return.
func _leaves(crown:bool,clipped:=false)->ArrayMesh:
	if not estate and not marsh: return super._leaves(crown,clipped)
	var ball:=SphereMesh.new()
	ball.radial_segments=10 if crown else 8 if clipped else 7
	ball.rings=4 if crown else 3
	var arrays:=ball.get_mesh_arrays()
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var shades:=PackedColorArray()
	for i in verts.size():
		var p:=verts[i]
		var grain:=noise.get_noise_3dv(p*105.)
		verts[i]=p*(1.+grain*.12)
		shades.append(Color("a5ba92").lerp(Color.WHITE,clampf(.60+p.y+grain*.23,0.,1.)))
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_COLOR]=shades
	return _compact_foliage(arrays)

func leafy(on:bool):
	if leaf_base: leaf_base.next_pass=leaf_loose if on else null

func set_sightline(layer:ShaderMaterial,lens:Vector3,seat:Vector3,on:bool):
	layer.set_shader_parameter("lens",lens)
	layer.set_shader_parameter("seat",seat)
	layer.set_shader_parameter("parting",on)

func part_leaves(lens:Vector3,seat:Vector3,on:bool):
	if painted_leaves: set_sightline(painted_leaves,lens,seat,on)
	if orchard_tree_leaves: set_sightline(orchard_tree_leaves,lens,seat,on)
	if orchard_apple_core: set_sightline(orchard_apple_core,lens,seat,on)
	if bramble_core: set_sightline(bramble_core,lens,seat,on)
	var m:Material=leaf_base
	while m is ShaderMaterial:
		set_sightline(m,lens,seat,on)
		m=m.next_pass

func detail()->ImageTexture:
	if flecks==null:
		var grain:=FastNoiseLite.new()
		grain.seed=8171
		grain.frequency=.042
		grain.fractal_octaves=4
		var tex:=grain.get_seamless_image(192,192,false,false,.2)
		tex.generate_mipmaps()
		flecks=ImageTexture.create_from_image(tex)
	return flecks

# Keep the existing batches, geometry, shadow costs and draw count.
func _flush():
	if weald:
		painted_leaves=WealdArt.new().dress_valley(self,valley_spawn)
		WealdArt.dress_brook(self)
	if chalk: painted_leaves=ChalkArt.new().dress_downs(self)
	if estate: painted_leaves=EstateArt.new().dress_park(self)
	if marsh: painted_leaves=MarshArt.new().dress_marsh(self)
	super._flush()
	if chalk: ChalkArt.dress_mill(self)
	if estate: EstateArt.finish_manor(self,detail())
	if marsh:
		MarshArt.finish_water(self,valley_spawn)
		MarshArt.finish_church(self,marsh_church_site())
		MarshArt.finish_rails(self)
	if weald:
		# This woodland begins 22 metres beyond the fence. Painted contact
		# shading carries its depth; distant crowns, trunks and exterior hedges need not be
		# redrawn into both mobile sun cascades.
		for key in ["crown","trunk","hedge"]:
			var distant:=get_node_or_null(NodePath(key)) as MultiMeshInstance3D
			if distant: distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if painted:
		var rails:=ShaderMaterial.new()
		rails.shader=load("res://game/art/paddock/rails.gdshader")
		rails.set_shader_parameter("sheet",layout.materials())
		rails.set_shader_parameter("painted",true)
		for key in ["post","rail"]:
			var wood:=get_node_or_null(NodePath(key)) as MultiMeshInstance3D
			if wood: wood.material_override=rails
	if orchard or weald or estate or marsh:
		for key in ["walls","roof","timber","trunk"]:
			var part:=get_node_or_null(NodePath(key)) as MultiMeshInstance3D
			if part and (not estate or key!="walls"): Village.finish(part,detail(),key in ["timber","trunk"])
	if offham:
		for key in ["masonry","courses","ragstone","outcrop","bale","timber","trunk","slates"]:
			var part:=get_node_or_null(NodePath(key)) as MultiMeshInstance3D
			if part: Village.finish(part,detail(),key in ["timber","trunk","bale"])
	var leaves:=Shader.new()
	leaves.code="""
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://game/art/gust.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float shell=0.;
uniform bool breeze=false;
uniform float leaf_depth=0.;
uniform vec3 lens;
uniform vec3 seat;
uniform bool parting=false;
varying vec2 branch;
varying vec3 side_grain;
varying float top;
varying vec3 leaf;
void vertex(){
	// One soft round canopy instead of flat facets, then loose leaves on top.
	NORMAL=normalize(VERTEX+vec3(0.,.0001,0.));
	vec3 size_=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	VERTEX+=NORMAL*shell*.30/max(size_,vec3(.5));
	// A clump standing between the lens and the dog folds down out of the way.
	// Whole clumps move, so there is no discard and nothing extra to draw.
	if(parting){
		vec3 o=MODEL_MATRIX[3].xyz;
		vec2 sight=seat.xz-lens.xz;
		float t=dot(o.xz-lens.xz,sight)/max(dot(sight,sight),.01);
		float wide=.5*max(size_.x,size_.z);
		float off=length(o.xz-lens.xz-sight*clamp(t,0.,1.));
		float line=mix(lens.y,seat.y,clamp(t,0.,1.));
		// Clear the lower corners earlier near the lens, taper back by Tess.
		float margin=.55*(1.-smoothstep(.0,.85,t));
		float hide=1.-smoothstep(wide+.30+margin,wide+1.14+margin,off);
		hide*=smoothstep(-1.2,-.2,t*length(sight)+wide)*(1.-smoothstep(.90,1.02,t));
		hide*=1.-smoothstep(.07,.63,line-o.y-.5*size_.y);
		hide*=smoothstep(-.75,-.20,line-o.y+.5*size_.y);
		// A low bush can miss the centre ray yet fill a bottom corner.
		// Clear its nearest edge as a whole before the lens reaches it.
		// The solid backing must retreat before its painted leaf cards,
		// including the smaller clumps around a broad blackberry bush.
		float edge=distance(o.xz,lens.xz)-wide-leaf_depth;
		float low=1.-smoothstep(1.6,3.,abs(lens.y-o.y)-.5*size_.y);
		hide=max(hide,low*(1.-smoothstep(.65,2.1,edge)));
		// Loose leaves would hang in front of the lens as large discs.
		if(shell>0.) hide=step(.02,hide);
		VERTEX=mix(VERTEX,vec3(0.,-.5,0.),hide);
	}
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	// Convert world sway into local metres even on rotated, scaled clumps.
	float sway=field_gust(MODEL_MATRIX[3].xz,TIME)*smoothstep(.2,2.,p.y);
	vec3 drift=vec3(WIND_DIR.x,0.,WIND_DIR.y)*(.025+.055*smoothstep(1.,5.,p.y))*sway;
	VERTEX+=(drift*mat3(MODEL_MATRIX))/max(size_*size_,vec3(.01));
	branch=vec2(p.x+p.z*.39, p.y-.45*p.z)*.36;
	// Switch projection on the flanks to keep the pigment from stretching
	// into horizontal streaks along the direction of the first projection.
	if(breeze){
		vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		side_grain.xy=vec2(p.z-.39*p.x,p.y+.43*p.x)*.31;
		side_grain.z=1.-smoothstep(.24,.76,abs(dot(n,normalize(vec3(-.39,.45,1.)))));
	}
	top=clamp(.52+VERTEX.y*1.25,0.,1.);
	leaf=p*7.5;
}
float h(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
void fragment(){
	if(shell>0.){vec3 q=fract(leaf)-.5;float id=h(floor(leaf));if(id<.28+.42*shell||dot(q,q)>.21*(1.25-shell)) discard;}
	float clump=texture(grain,branch).r;
	if(breeze){
		clump=mix(clump,texture(grain,side_grain.xy).r,side_grain.z);
		clump=mix(clump,.46,.39);
	}
	float light=max(smoothstep(.26,.79,clump+.35*(top-.5)),shell*.42);
	ALBEDO=COLOR.rgb*mix(vec3(.50,.70,.62),vec3(1.42,1.42,.86),light)*mix(1.,1.16,shell);
	EMISSION=COLOR.rgb*vec3(.22,.17,.02)*light*top;
	ROUGHNESS=1.;
}
"""
	var leaf_material:=ShaderMaterial.new()
	leaf_material.shader=leaves
	leaf_material.set_shader_parameter("grain",detail())
	var tier:=leaf_material
	leaf_material.set_shader_parameter("breeze",offham or orchard or weald or chalk or estate or marsh)
	for i in (0 if offham or painted or orchard or weald or chalk or estate or marsh else 3):
		var loose:=ShaderMaterial.new()
		loose.shader=leaves
		loose.set_shader_parameter("grain",detail())
		loose.set_shader_parameter("shell",(i+1)/3.0)
		tier.next_pass=loose
		tier=loose
	leaf_base=leaf_material
	bramble_core=null
	leaf_loose=leaf_material.next_pass
	for key in ["crown","hedge","quickset","bramble","belt"]:
		var batch:=get_node_or_null(NodePath(key)) as MultiMeshInstance3D
		if not batch: continue
		if key=="bramble" and mere and painted:
			bramble_core=leaf_material.duplicate()
			bramble_core.set_shader_parameter("leaf_depth",2.35)
			batch.material_override=bramble_core
		else:
			batch.material_override=leaf_material
	# Sink subpixel blades instead of allowing dark dots to flicker
	# across the far pasture. No sorting, discard or alpha blending.
	var tuft:=get_node_or_null("tuft") as MultiMeshInstance3D
	if tuft:
		var blade:=Shader.new()
		blade.code="""
shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y-=.22*smoothstep(7.,16.,distance(CAMERA_POSITION_WORLD,p));
}
void fragment(){
	ALBEDO=mix(COLOR.rgb,vec3(.67,.76,.34),.34);
	ROUGHNESS=1.;
}
"""
		var grass:=ShaderMaterial.new()
		grass.shader=blade
		tuft.material_override=grass

# No radiance cubemap.
func _light():
	var sky_env:=Environment.new()
	sky_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky_env.fog_enabled=true
	var light:=WorldEnvironment.new()
	light.environment=sky_env
	add_child(light)
	sun=DirectionalLight3D.new()
	sun.name="WinterSun"
	sun.rotation_degrees=Vector3(-34,-52,0)
	sun.light_color=Color("ffe2ae")
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=38
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	# Compatibility allocates a radiance cubemap per Sky even with flat ambient.
	# This distant unlit dome needs neither radiance nor specular probes.
	sky_env.background_mode=Environment.BG_COLOR
	sky_env.background_color=Color("9ccde3")
	sky_env.sky=null
	sky_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	sky_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sky_env.ambient_light_energy=.39
	sky_env.ambient_light_color=Color("c3e0ff")
	sky_env.fog_light_color=Color("bdcfdd")
	sky_env.fog_density=.0023
	sun.light_energy=.62
	sun.light_color=sun.light_color.lerp(Color.WHITE,.60)
	air=sky_env
	var horizon:=MeshInstance3D.new()
	var sphere:=SphereMesh.new()
	sphere.radius=172
	sphere.height=344
	sphere.flip_faces=true
	sphere.radial_segments=32
	sphere.rings=16
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 to_sun=vec3(.5,.4,.5);
uniform float warmth=0.;
uniform bool afternoon=false;
varying vec3 ray;
void vertex(){ray=VERTEX/172.;}
void fragment(){
	vec3 d=normalize(ray);
	float t=smoothstep(-.04,.40,d.y);
	vec3 sky=mix(vec3(.98,.89,.71),vec3(.20,.54,.81),t);
	vec2 uv=d.xz/(.21+max(d.y,0.))*.41;
	// Offham has broad cloud banks. Sample the coarsest shapes in the
	// same two reads as the other skies and let the edges dissolve.
	if(afternoon) uv=d.xz*(.156/(.38+max(d.y,0.)))+vec2(.17+TIME*.00072,.24);
	float mist=texture(grain,uv).r*.76+texture(grain,uv*2.84).r*.24;
	float clouds=smoothstep(.49,.69,mist)*smoothstep(.025,.15,d.y);
	// Golden hour: peach horizon, a soft sun and clouds lit from beneath.
	vec3 dusk=mix(mix(vec3(1.,.80,.50),vec3(.98,.72,.56),smoothstep(0.,.10,d.y)),mix(vec3(.52,.66,.82),vec3(.24,.44,.72),smoothstep(.15,.7,d.y)),smoothstep(.03,.34,d.y));
	float s=max(dot(d,normalize(to_sun)),0.);
	dusk+=vec3(1.,.72,.34)*(pow(s,6.)*.26+pow(s,48.)*.42+smoothstep(.9965,.9985,s)*.9);
	sky=mix(sky,dusk,warmth);
	if(afternoon){
		clouds=smoothstep(.495,.745,mist)*smoothstep(.02,.19,d.y);
		sky=mix(vec3(1.,.87,.69),vec3(.47,.705,.88),smoothstep(.025,.31,d.y));
		sky=mix(sky,vec3(.30,.58,.82),smoothstep(.31,.88,d.y));
		sky+=vec3(1.,.76,.36)*(.28*pow(s,9.)+.52*pow(s,60.)+smoothstep(.997,.999,s));
	}
	vec3 lit=mix(vec3(.98,.965,.92),mix(vec3(.93,.74,.68),vec3(1.,.93,.80),clamp(mist*1.5-.55+s*.3,0.,1.)),warmth);
	if(afternoon) lit=mix(vec3(.94,.83,.76),vec3(1.,.97,.91),smoothstep(.46,.69,mist));
	ALBEDO=mix(sky,lit,clouds*.83);
}
"""
	var mat:=ShaderMaterial.new()
	if marsh:
		mat.shader=preload("res://game/art/paddock/marsh_sky.gdshader")
		mat.set_shader_parameter("downs",preload("res://game/art/paddock/marsh.webp"))
	elif orchard or weald or chalk or estate:
		mat.shader=preload("res://game/art/paddock/winter.gdshader")
		mat.set_shader_parameter("downs",preload("res://game/art/paddock/estate.webp") if estate else preload("res://game/art/paddock/chalk.webp") if chalk else preload("res://game/art/paddock/weald.webp") if weald else preload("res://game/art/paddock/orchard.webp"))
	elif painted:
		mat.shader=load("res://game/art/paddock/winter.gdshader" if winter or wild else "res://game/art/paddock/downs.gdshader")
		mat.set_shader_parameter("downs",load("res://game/art/paddock/winter.webp" if winter else "res://game/art/paddock/dawn.webp" if wild else "res://game/art/paddock/downs.webp"))
		mat.set_shader_parameter("morning",mere)
	else:
		mat.shader=shader
		mat.set_shader_parameter("grain",detail())
	sphere.material=mat
	dome=mat
	horizon.mesh=sphere
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(horizon)

# Warm low light over the finished farm. Each farm keeps some of its own
# colour, so the marsh stays cooler than the orchard.
func golden_hour():
	if not is_instance_valid(sun) or air==null: return
	sun.light_color=sun.light_color.lerp(Color("ffc27a"),.50)
	sun.light_energy=.94
	sun.rotation_degrees.x=-27
	air.ambient_light_color=Color("c4bfe6")
	air.ambient_light_energy=.46
	air.fog_light_color=Color("dcd3b8")
	air.fog_density=.0028
	air.background_color=Color("f3c993")
	if orchard:
		# Sun through spring blossom, gentle cool shade and warm distance.
		sun.rotation_degrees=Vector3(-25,123,0)
		sun.light_color=Color("ffdc9d")
		sun.light_energy=1.06
		sun.shadow_opacity=.78
		sun.shadow_blur=1.65
		air.ambient_light_color=Color("b9d5ee")
		air.ambient_light_energy=.49
		air.fog_light_color=Color("f3d6aa")
		air.fog_density=.0018
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if weald:
		# Clear gold on the near field, cool open shade and blue-green distant
		# ridges, rather than the previous amber veil over everything.
		sun.rotation_degrees=Vector3(-23,123,0)
		sun.light_color=Color("ffe1b0")
		sun.light_energy=1.02
		sun.shadow_opacity=.66
		sun.shadow_blur=1.75
		air.ambient_light_color=Color("c1dae9")
		air.ambient_light_energy=.57
		air.fog_light_color=Color("cddfd4")
		air.fog_density=.00165
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if chalk:
		sun.rotation_degrees=Vector3(-42,123,0)
		sun.light_color=Color("fff2d2")
		sun.light_energy=.89
		sun.shadow_opacity=.70
		sun.shadow_blur=1.72
		air.ambient_light_color=Color("c4d9ec")
		air.ambient_light_energy=.46
		air.fog_light_color=Color("e3ebdf")
		air.fog_density=.0018
		air.background_color=Color("b2d9ef")
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if estate:
		# Low light across the avenue, with a cool open shade for the flock.
		sun.rotation_degrees=Vector3(-22,-48,0)
		sun.light_color=Color("ffc98b")
		sun.light_energy=.94
		sun.shadow_opacity=.47
		sun.shadow_blur=1.85
		air.ambient_light_color=Color("c9cbe0")
		air.ambient_light_energy=.75
		air.fog_light_color=Color("f3cc9e")
		air.fog_density=.0031
		air.background_color=Color("e8bc88")
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if marsh:
		sun.rotation_degrees=Vector3(-18,-132,0)
		sun.light_color=Color("ffdb9c")
		sun.light_energy=1.02
		sun.shadow_opacity=.48
		sun.shadow_blur=1.8
		air.ambient_light_color=Color("c5d5e5")
		air.ambient_light_energy=.76
		air.fog_light_color=Color("c9c3ad")
		air.fog_density=.0026
		air.background_color=Color("65788e")
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if painted:
		sun.rotation_degrees=layout.sun_angles
		if winter:
			# The last warm light on a cold evening, under a wide pale sky.
			sun.light_color=Color("ffcc92")
			sun.light_energy=.93
			sun.shadow_opacity=.55
			sun.shadow_blur=1.7
			air.ambient_light_color=Color("c6c7ec")
			air.ambient_light_energy=.51
			air.fog_light_color=Color("efceb3")
			air.fog_density=.00365
			dome.set_shader_parameter("to_sun",sun.global_basis.z)
			return
		if wild:
			# Thin early sun through haze. Nothing hard, nothing loud.
			sun.light_color=Color("fff0d8")
			sun.light_energy=.90
			sun.shadow_opacity=.58
			sun.shadow_blur=1.9
			air.ambient_light_color=Color("dbe4ea")
			air.ambient_light_energy=.52
			air.fog_light_color=Color("dfe0d6")
			air.fog_density=.0046
			dome.set_shader_parameter("to_sun",sun.global_basis.z)
			return
		if mere:
			sun.light_color=Color("ffe0ac")
			sun.light_energy=.96
			sun.shadow_opacity=.77
			sun.shadow_blur=1.48
			air.ambient_light_color=Color("d6d5f1")
			air.ambient_light_energy=.44
			air.fog_light_color=Color("ffe4bd")
			air.fog_density=.0022
			dome.set_shader_parameter("to_sun",sun.global_basis.z)
			return
		sun.light_color=Color("ffdbab")
		sun.light_energy=.88
		sun.shadow_opacity=.68
		sun.shadow_blur=1.65
		air.ambient_light_color=Color("b7d4ee")
		air.ambient_light_energy=.48
		air.fog_light_color=Color("ffdeb8")
		air.fog_density=.0026
		if layout.job in ["first_paddock","meadow_gate"]:
			# Preserve the honey sky, cool the shadows and separate the cottages.
			air.fog_light_color=Color("ebc6b6")
			air.fog_density=.00175
			air.ambient_light_color=Color("afbcea")
			air.ambient_light_energy=.46
			sun.light_energy=.98
			sun.shadow_opacity=.78
		dome.set_shader_parameter("to_sun",sun.global_basis.z)
		return
	if offham:
		sun.rotation_degrees=Vector3(-29,72,0)
		sun.light_color=Color("ffdaaa")
		air.ambient_light_color=Color("c7d9ff")
		sun.light_energy=.84
		air.ambient_light_energy=.49
		air.fog_light_color=Color("f1e4ce")
		air.fog_density=.0024
		dome.set_shader_parameter("afternoon",true)
	dome.set_shader_parameter("to_sun",sun.global_basis.z)
	dome.set_shader_parameter("warmth",1.0)

# Keep the near shadow on Balanced. One short projection avoids a
# second draw of every distant tree, rail and moving animal.
func set_quality(value:int):
	super.set_quality(value)
	# Reserve anisotropic turf filtering for High without changing
	# animal, fence, HUD or Low quality samplers.
	var field:=get_node_or_null("Pasture") as MeshInstance3D
	if field and field.material_override is BaseMaterial3D:
		var turf:=field.material_override as BaseMaterial3D
		turf.albedo_color=Color("fff0b8") if painted and mere else Color("e5edc7") if offham else Color("d8deaf") if orchard else Color("cfe39a")
		turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if quality==2 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow_budget(quality)
	if not is_instance_valid(sun): return
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	if quality==1: sun.directional_shadow_max_distance=24


# There is one game viewport. Keep a single near shadow on Balanced,
# and reserve the platform's large atlas for the two High cascades.
# Skip reallocation on sliders and level changes. Low has no sun shadows.
static var atlas_size:=0
func shadow_budget(tier:int):
	if tier==0: return
	var full:=int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
	var pixels:=mini(1024,full) if tier==1 else full
	if pixels!=atlas_size:
		RenderingServer.directional_shadow_atlas_set_size(pixels,true)
		atlas_size=pixels
