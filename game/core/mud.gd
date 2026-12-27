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

func lay(game):
	sim=game.sim
	# Press down the moving blades before the meadow samples its wear map.
	var grass=game.world.village
	if grass:
		var mask:Image=grass.stain
		for y in mask.get_height():
			for x in mask.get_width():
				var p:Vector2=grass.area.position+grass.area.size*Vector2(x+.5,y+.5)/Vector2(mask.get_size())
				if sim.wet(p):
					mask.set_pixel(x,y,Color(mask.get_pixel(x,y).r,1,0))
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
	var clay:=ShaderMaterial.new()
	clay.shader=Shader.new()
	clay.shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float grit(vec2 q){
	vec3 z=fract(q.xyx*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float wash(vec2 q){
	vec2 i=floor(q), f=smoothstep(vec2(0.),vec2(1.),fract(q));
	return mix(mix(grit(i),grit(i+vec2(1,0)),f.x),mix(grit(i+vec2(0,1)),grit(i+1.),f.x),f.y);
}
void fragment(){
	float d=length(UV);
	float grain=wash(p*8.);
	float stain=wash(p*1.7);
	float bank=d+.084*(stain-.5)+.043*(grain-.5);
	if(bank>1.) discard;
	float wet=1.-smoothstep(.82,.99,bank+.055*(stain-.5));
	float pool=1.-smoothstep(.60,.664,bank+.54*(wash(p*.76)-.45));
	vec3 earth=mix(vec3(.62,.385,.196),vec3(.379,.177,.088),wet);
	earth*=.76+.38*grain+.24*stain;
	// Amber light on shallow water, with a broken rim of damp clay.
	vec2 ripple=vec2(p.x*1.6,p.y*16.+sin(p.x*2.+TIME)*.38);
	float sheen=wash(ripple);
	float glint=smoothstep(.72,.93,sheen);
	vec3 water=mix(vec3(.415,.226,.139),vec3(.865,.684,.469),sheen*.54+glint*.46);
	vec3 silt=mix(earth,water,pool);
	ALBEDO=OUTPUT_IS_SRGB?silt:pow(silt,vec3(2.2));
	EMISSION=vec3(.36,.237,.141)*(glint*pool+pool*(1.-pool)*2.);
	ROUGHNESS=mix(.96,.27,pool);
}
"""
	bed.material_override=clay
	add_child(bed)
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
		spray.set_instance_color(i,[Color("854221"),Color("c27a42"),Color("60341f"),Color("a75b2e")][i%4])

func splat(a,interval:int):
	var now:bool=sim.wet(a.p)
	var entered:bool=now and not last_wet.has(a.id)
	if not now:
		last_wet.erase(a.id)
		return
	last_wet[a.id]=true
	if a.speed<1.6 or (not entered and (sim.ticks+a.slot)%interval!=0): return
	var v:=Vector3(a.v.x,0,a.v.y)
	var side:=v.normalized().cross(Vector3.UP)
	for i in (12 if entered else 5):
		var seed:int=sim.ticks+i*3+a.slot
		var out:=side*(1. if i%2 else -1.)
		drops[cursor]=Vector3(a.p.x,.06,a.p.y)+out*.18-v*.026
		velocity[cursor]=out*(.5+Nature.spread(seed)*1.95)+Vector3.UP*(1.7+Nature.spread(seed*7)*2.)-v*.19
		cursor=(cursor+1)%CAPACITY

func tick():
	splat(sim.dog,5)
	for s in sim.sheep: splat(s,11)
	for i in CAPACITY:
		if drops[i].y<0.: continue
		velocity[i].y-=12./60.
		drops[i]+=velocity[i]/60.
		var r:=.032+.089*Nature.spread(i)
		if drops[i].y<.024:
			drops[i]=Vector3.DOWN
		var shape:=Basis(Quaternion(Vector3.UP,velocity[i].normalized())).scaled_local(Vector3(r,1.62*r,r))
		spray.set_instance_transform(i,Transform3D(shape,drops[i]))
