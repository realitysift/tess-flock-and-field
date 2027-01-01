extends Node3D
## Only installed on Mud Slide. Both the painted edge and the paw splashes
## use the simulation's ellipses. No contacts or animal state live here.
const Nature=preload("res://game/art/nature.gd")
const CAPACITY:=112
var spray:=MultiMesh.new()
var drops:Array[Vector3]=[]
var velocity:Array[Vector3]=[]
var cursor:=0
var sim
var last_wet:Dictionary={}
var clay:ShaderMaterial
var rings:PackedVector3Array=[]
var next_ring:=0

func lay(game):
	sim=game.sim
	# Press down the moving blades before the meadow samples its wear map.
	var grass=game.world.village
	if grass:
		var mask:Image=grass.stain
		for y in mask.get_height():
			for x in mask.get_width():
				var p:Vector2=grass.area.position+grass.area.size*Vector2(x+.5,y+.5)/Vector2(mask.get_size())
				# Keep the pool centre clear. Let tufts of varying height
				# hang over the last handspan of clay without moving grip.
				var nearest:=1.1
				for patch in sim.mud:
					var d:=Vector2((p.x-patch.x)*patch.z,(p.y-patch.y)*patch.w)
					nearest=minf(nearest,d.length_squared())
				if nearest<1.08:
					var c:=mask.get_pixel(x,y)
					c.g=maxf(c.g,1.-smoothstep(.72,1.08,nearest))
					c.r*=lerpf(.62,1.,smoothstep(.82,1.08,nearest))
					mask.set_pixel(x,y,c)
	# Keep flowers and low-detail grass on the banks of this hole.
	for kind in ["daisy","bloom","tuft"]:
		var group:=game.world.get_node_or_null(kind) as MultiMeshInstance3D
		if not group: continue
		var mm:=group.multimesh
		for i in mm.instance_count:
			var t:=mm.get_instance_transform(i)
			if sim.wet(Vector2(t.origin.x,t.origin.z)):
				t.origin.y=-2.
				mm.set_instance_transform(i,t)
	# A single surface for all five pools. Mud Slide's basin has zero roll.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for patch in sim.mud:
		for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(1,-1)]:
			var uv:Vector2=corner*1.07
			surface.set_uv(uv)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(patch.x+uv.x/patch.z,.014,patch.y+uv.y/patch.w))
	var bed:=MeshInstance3D.new()
	bed.mesh=surface.commit()
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clay=ShaderMaterial.new()
	clay.shader=Shader.new()
	clay.shader.code="""
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D downs : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D scene : filter_linear_mipmap, repeat_disable;
uniform mat4 lens;
uniform float taken=0.;
uniform float village_z=-33.;
uniform vec3 to_sun=vec3(-.797,.342,-.498);
const int RINGS=6;
uniform vec3 rings[6];
varying vec3 spot;
void vertex(){spot=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float grit(vec2 q){
	vec3 z=fract(q.xyx*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float wash(vec2 q){
	vec2 i=floor(q), f=smoothstep(vec2(0.),vec2(1.),fract(q));
	return mix(mix(grit(i),grit(i+vec2(1.,0.)),f.x),mix(grit(i+vec2(0.,1.)),grit(i+1.),f.x),f.y);
}
// The far valley, as downs.gdshader paints it.
vec3 valley(vec3 d){
	float az=atan(d.x,-d.z)+1.01;
	float u=abs(fract(az/6.2831853+.5)*2.-1.);
	float west=max(0.,-.532*d.x+.847*d.z);
	u+=.24*west*(.6-u);
	vec3 far=texture(downs,vec2(u,.81-d.y*1.54+west*(.10-.17*u))).rgb;
	float glare=max(0.,dot(d,to_sun));
	far+=vec3(1.,.79,.53)*(.095*pow(glare,18.)+.26*pow(glare,105.));
	return mix(far,vec3(.38,.64,.81),smoothstep(.40,.82,d.y));
}
// What the water sees. One picture taken as the level opens stands on a
// plane at the village, so it slides about properly as the camera moves.
vec3 mirror(vec3 at,vec3 r,float soft){
	vec3 far=valley(r);
	if(r.z<-.04 && taken>.5){
		vec3 q=at+r*((village_z-at.z)/r.z);
		vec4 c=lens*vec4(q,1.);
		vec2 uv=vec2(.5+.5*c.x/c.w,.5-.5*c.y/c.w);
		vec2 e=smoothstep(vec2(0.),vec2(.07),uv)*smoothstep(vec2(0.),vec2(.07),1.-uv);
		if(c.w>0.) far=mix(far,textureLod(scene,uv,soft).rgb,e.x*e.y);
	}
	return far;
}
// Colour of the clay or water at a spot. v points from the ground to the eye.
vec4 clay(vec2 p,vec2 oval,vec3 v,float clock){
	float d=length(oval);
	float stain=wash(p*1.7);
	float grain=wash(p*8.);
	float bank=d+.084*(stain-.5)+.043*(grain-.5);
	if(bank>1.) return vec4(0.,0.,0.,-1.);
	float wet=1.-smoothstep(.76,.98,bank+.055*(stain-.5));
	float shore=bank+.50*(wash(p*.76)-.45);
	float pool=1.-smoothstep(.60,.655,shore);
	float reach=length(v);
	v/=reach;
	float fine=1.-smoothstep(9.,26.,reach);
	// Churned clay: soft clods, crumbs and pressed hollows with a slope to light.
	float e=.05;
	float h=wash(p*2.6)*.72+wash(p*8.5)*.24*fine;
	float hx=wash((p+vec2(e,0.))*2.6)*.72+wash((p+vec2(e,0.))*8.5)*.24*fine;
	float hz=wash((p+vec2(0.,e))*2.6)*.72+wash((p+vec2(0.,e))*8.5)*.24*fine;
	vec3 n=normalize(vec3((h-hx)*.055/e,1.,(h-hz)*.055/e));
	vec3 earth=mix(vec3(.318,.238,.158),vec3(.185,.126,.088),wet);
	earth*=.72+.46*h+.22*(stain-.5);
	float sun=max(dot(n,to_sun),0.);
	vec3 col=earth*(vec3(.62,.66,.78)+vec3(1.12,.86,.58)*sun*1.55);
	// Damp clay shines where it tips toward the light.
	vec3 half_=normalize(to_sun+v);
	col+=vec3(1.,.74,.46)*pow(max(dot(n,half_),0.),60.)*.42*wet*fine;
	float graze=pow(1.-max(dot(n,v),0.),3.);
	col=mix(col,valley(normalize(reflect(-v,n)+vec3(0.,.25,0.)))*vec3(.80,.72,.66),graze*wet*.55);
	if(pool>0.){
		// Barely moving water, with rings where a paw has just landed.
		vec2 w=p*1.35+vec2(clock*.10,clock*.07);
		vec2 tip=vec2(wash(w)-wash(w+vec2(.35,0.)),wash(w+7.)-wash(w+vec2(7.,7.35)))*.030;
		tip+=vec2(wash(p*4.6+clock*.35)-.5,wash(p*4.6-clock*.31+9.)-.5)*.014*fine;
		for(int i=0;i<RINGS;i++){
			vec3 o=rings[i];
			if(o.z>2.4) continue;
			vec2 away=p-o.xy;
			float s=length(away)+.001;
			float k=(s-.18-o.z*1.15)*13.;
			tip+=away/s*sin(k)*exp(-k*k*.10)*.11*(1.-o.z/2.4);
		}
		vec3 m=normalize(vec3(tip.x,1.,tip.y));
		vec3 r=reflect(-v,m);
		r.y=abs(r.y)+.004;
		vec3 seen=mirror(vec3(p.x,0.,p.y),normalize(r),1.2);
		float f=.20+.80*pow(1.-max(dot(m,v),0.),2.6);
		// Shallow brown water: you see the bed when you look down into it.
		vec3 bed=mix(vec3(.335,.200,.118),vec3(.205,.128,.086),smoothstep(.62,.25,shore))*(.88+.24*stain);
		vec3 water=mix(bed,seen*vec3(.93,.87,.80),clamp(f,0.,.88));
		water+=vec3(1.,.82,.54)*pow(max(dot(normalize(r),to_sun),0.),220.)*.9;
		// A lit lip of clay, then a dark wet edge below it.
		float lip=smoothstep(.575,.60,shore);
		water=mix(water,earth*.62,lip*.55);
		col=mix(col,water,pool);
	}
	// Straw and moss colour the broken, drier margin.
	col=mix(col,vec3(.32,.30,.125)*(.65+.6*stain),smoothstep(.88,1.,bank)*(.38+.46*grain));
	return vec4(col,pool);
}
void fragment(){
	vec4 c=clay(spot.xz,UV,CAMERA_POSITION_WORLD-spot,TIME);
	if(c.a<0.) discard;
	vec3 seen=OUTPUT_IS_SRGB?c.rgb:pow(c.rgb,vec3(2.2));
	// The light is already in the colour. Keep a share for shadows to take.
	ALBEDO=seen;
	EMISSION=seen*.60;
	ROUGHNESS=1.;
}
void light(){DIFFUSE_LIGHT+=vec3(ATTENUATION*.40);}
"""
	clay.set_shader_parameter("downs",load("res://game/art/paddock/downs.webp"))
	clay.set_shader_parameter("to_sun",game.world.sun.global_basis.z)
	for i in 6: rings.append(Vector3(0,0,9))
	clay.set_shader_parameter("rings",rings)
	bed.material_override=clay
	add_child(bed)
	pebbles()
	var spray_node:=MultiMeshInstance3D.new()
	spray.transform_format=MultiMesh.TRANSFORM_3D
	spray.use_colors=true
	var drop:=SphereMesh.new()
	drop.radial_segments=6
	drop.rings=2
	spray.mesh=drop
	spray.instance_count=CAPACITY
	spray.custom_aabb=AABB(Vector3(-32,-2,-32),Vector3(64,5,64))
	var slick:=StandardMaterial3D.new()
	slick.vertex_color_use_as_albedo=true
	slick.vertex_color_is_srgb=true
	slick.roughness=.38
	spray_node.material_override=slick
	spray_node.multimesh=spray
	spray_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray_node)
	for i in CAPACITY:
		drops.append(Vector3.DOWN)
		velocity.append(Vector3.ZERO)
		spray.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3.DOWN))
		spray.set_instance_color(i,[Color("5c3d29"),Color("77553a"),Color("453022"),Color("6a4a33")][i%4])

# Real reflections do not run in a browser, and drawing the village twice
# would cost a phone half its speed. So photograph it once, from beside the
# pools, before play begins, and let the water look at the photograph.
func reflect(game):
	if game.world.quality==0 or DisplayServer.get_name()=="headless": return
	var hidden:=[]
	for root in [game.hero,game.feel]+game.flock:
		if root==null: continue
		for part in root.find_children("*","VisualInstance3D",true,false):
			if part.layers==1:
				part.layers=2
				hidden.append(part)
	var view:=SubViewport.new()
	view.size=Vector2i(1024,512)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	var eye:=Camera3D.new()
	eye.fov=62
	eye.cull_mask=1
	eye.near=.3
	eye.far=400
	var plain:Environment=game.world.air.duplicate()
	plain.adjustment_enabled=false
	eye.environment=plain
	view.add_child(eye)
	add_child(view)
	eye.global_transform=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(13)),Vector3(1.5,1.3,10))
	eye.current=true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	for part in hidden:
		if is_instance_valid(part): part.layers=1
	if not is_inside_tree(): return
	var shot:=view.get_texture().get_image()
	if shot and not shot.is_empty():
		shot.convert(Image.FORMAT_RGB8)
		shot.generate_mipmaps()
		clay.set_shader_parameter("scene",ImageTexture.create_from_image(shot))
		clay.set_shader_parameter("lens",eye.get_camera_projection()*Projection(eye.global_transform.affine_inverse()))
		clay.set_shader_parameter("village_z",game.world.bounds.position.y-10.5)
		clay.set_shader_parameter("taken",1.)
	view.queue_free()

# A few stones pressed into the banks.
func pebbles():
	var stone:=SphereMesh.new()
	stone.radial_segments=7
	stone.rings=4
	stone.radius=.5
	stone.height=.62
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=stone
	mm.instance_count=sim.mud.size()*21
	var i:=0
	for patch in sim.mud:
		for k in 21:
			var way:=Vector2.RIGHT.rotated(k*2.39996+patch.x)*(.74+.30*Nature.spread(k,patch.y))
			var r:=.07+.13*pow(Nature.spread(k*5,patch.x),2.)
			var at:=Vector3(patch.x+way.x/patch.z,.015,patch.y+way.y/patch.w)
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,k*1.7).scaled_local(Vector3(r*1.35,r,r)),at))
			mm.set_instance_color(i,[Color("8d8577"),Color("a59a86"),Color("6f675d")][k%3])
			i+=1
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	var skin:=StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo=true
	skin.vertex_color_is_srgb=true
	skin.roughness=.6
	node.material_override=skin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func splat(a,interval:int):
	var now:bool=sim.wet(a.p)
	var entered:bool=now and not last_wet.has(a.id)
	if not now:
		last_wet.erase(a.id)
		return
	last_wet[a.id]=true
	if a.speed<1.6 or (not entered and (sim.ticks+a.slot)%interval!=0): return
	rings[next_ring]=Vector3(a.p.x,a.p.y,0)
	next_ring=(next_ring+1)%rings.size()
	var v:=Vector3(a.v.x,0,a.v.y)
	var side:=v.normalized().cross(Vector3.UP)
	for i in (12 if entered else 5):
		var seed:int=sim.ticks+i*3+a.slot
		var out:=side*(1. if i%2 else -1.)
		drops[cursor]=Vector3(a.p.x,.06,a.p.y)+out*.18-v*.026
		velocity[cursor]=out*(.5+Nature.spread(seed)*1.95)+Vector3.UP*(1.7+Nature.spread(seed*7)*2.)-v*.19
		cursor=(cursor+1)%CAPACITY

func tick():
	var moving:=false
	for i in rings.size():
		if rings[i].z<2.5:
			rings[i].z+=1./60.
			moving=true
	splat(sim.dog,5)
	for s in sim.sheep: splat(s,11)
	if moving or rings[posmod(next_ring-1,rings.size())].z<=.02: clay.set_shader_parameter("rings",rings)
	for i in CAPACITY:
		if drops[i].y<0.: continue
		velocity[i].y-=12./60.
		drops[i]+=velocity[i]/60.
		var r:=.032+.089*Nature.spread(i)
		if drops[i].y<.024:
			drops[i]=Vector3.DOWN
		var shape:=Basis(Quaternion(Vector3.UP,velocity[i].normalized())).scaled_local(Vector3(r,1.62*r,r))
		spray.set_instance_transform(i,Transform3D(shape,drops[i]))
