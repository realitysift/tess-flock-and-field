extends Node3D
## Shows where the sheep go. The pen has a golden straw floor, a signed arch
## with bunting at its gate, and a shaft of light over whichever opening the
## flock needs next. Scenery only: nothing here can touch a sheep.
const WOOD:=Color("7a4a28")
const GOLD:=Color("ffc93c")
const FLAGS:=[Color("e8472f"),Color("ffd23f"),Color("fff6e0"),Color("3f8fc9")]
const TALL:=4.6
var game
var beam:MeshInstance3D
var beam_mat:ShaderMaterial
var floor_mat:ShaderMaterial
var spot:=-1
var joy:=0.0
var homed:=0

func setup(owner_):
	game=owner_
	straw()
	for i in game.sim.gaps.size(): arch(game.sim.gaps[i],i==game.sim.gaps.size()-1)
	shaft()

func at(p:Vector2,h:float)->Vector3:
	return Vector3(p.x,game.height(p)+h,p.y)

func paint(tint:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.roughness=.9
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func mesh(shape:Mesh,mat:Material,shade:=true)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.mesh=shape
	m.material_override=mat
	if not shade: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func arch(gap:PackedVector2Array,home:bool):
	var tall:=TALL if home else 3.1
	var a:=at(gap[0],0)
	var b:=at(gap[1],0)
	var flat:=(gap[1]-gap[0]).normalized()
	# Stand just outside the gateway, so the opening keeps its full width.
	a-=Vector3(flat.x,0,flat.y)*.32
	b+=Vector3(flat.x,0,flat.y)*.32
	var posts:=SurfaceTool.new()
	posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [a,b]:
		var pole:=CylinderMesh.new()
		pole.top_radius=.09
		pole.bottom_radius=.13
		pole.height=tall
		pole.radial_segments=7
		pole.rings=1
		posts.append_from(pole,0,Transform3D(Basis(),p+Vector3.UP*tall*.5))
		var knob:=SphereMesh.new()
		knob.radius=.2
		knob.height=.4
		knob.radial_segments=8
		knob.rings=4
		posts.append_from(knob,0,Transform3D(Basis(),p+Vector3.UP*(tall+.1)))
	if home:
		# A crossbar carries the sign.
		var bar:=CylinderMesh.new()
		bar.top_radius=.08
		bar.bottom_radius=.08
		bar.height=a.distance_to(b)
		bar.radial_segments=6
		bar.rings=1
		var over:=(b-a).normalized()
		var side:=over.cross(Vector3.UP).normalized()
		posts.append_from(bar,0,Transform3D(Basis(side.cross(over)*-1.0,over,side).orthonormalized(),(a+b)*.5+Vector3.UP*(tall-.12)))
	mesh(posts.commit(),paint(WOOD if home else GOLD.darkened(.12)))
	# Only the pen is dressed up. Gaps on the way get plain gold posts.
	if not home: return
	var top:=[a+Vector3.UP*(tall-.15),b+Vector3.UP*(tall-.15)]
	var wide:float=a.distance_to(b)
	var count:=maxi(7,int(wide/.62))
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var u:=(i+.12)/count
		var v:=(i+.88)/count
		var l:Vector3=top[0].lerp(top[1],u)+Vector3.DOWN*sag(u,wide)
		var r:Vector3=top[0].lerp(top[1],v)+Vector3.DOWN*sag(v,wide)
		cloth.set_color(FLAGS[i%4])
		cloth.set_normal(Vector3.UP)
		for q in [l,r,(l+r)*.5+Vector3.DOWN*.62]: cloth.add_vertex(q)
	var m:=paint(Color.WHITE)
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh(cloth.commit(),m,false)
	# The board is readable from both sides and hangs over the middle.
	var mid:Vector3=(a+b)*.5+Vector3.UP*(tall+.35)
	var face:=Basis(Vector3.UP,atan2(flat.x,flat.y)+PI/2)
	var board:=BoxMesh.new()
	board.size=Vector3(2.9,1.15,.12)
	var plank:=mesh(board,paint(Color("a33a22")))
	plank.transform=Transform3D(face,mid)
	for side in [1,-1]:
		var word:=Label3D.new()
		word.text="PEN"
		word.font=preload("res://assets/fonts/Poppins-Bold.ttf")
		word.font_size=150
		word.pixel_size=.0066
		word.outline_size=26
		word.modulate=Color("fff3d0")
		word.outline_modulate=Color("4a1c0c")
		word.shaded=false
		word.double_sided=false
		word.transform=Transform3D(face*Basis(Vector3.UP,0. if side>0 else PI),mid+face.z*.075*side)
		add_child(word)

func sag(u:float,wide:float)->float:
	return minf(1.1,wide*.09)*4.0*u*(1.0-u)

func straw():
	var box:=Rect2(Vector2(game.sim.level.pen[0][0],game.sim.level.pen[0][1]),Vector2.ZERO)
	for p in game.sim.level.pen: box=box.expand(Vector2(p[0],p[1]))
	var plane:=PlaneMesh.new()
	plane.size=box.size
	plane.subdivide_width=clampi(int(box.size.x/1.2),8,48)
	plane.subdivide_depth=clampi(int(box.size.y/1.2),8,32)
	floor_mat=ShaderMaterial.new()
	floor_mat.shader=Shader.new()
	floor_mat.shader.code="""
shader_type spatial;
render_mode cull_disabled,shadows_disabled,depth_draw_never,specular_disabled;
uniform sampler2D relief:filter_linear,repeat_disable;
uniform vec4 area;
uniform vec2 span;
uniform float joy=0.;
varying vec2 at;
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y=textureLod(relief,(at-area.xy+.5)/area.zw,0.).r+.09-MODEL_MATRIX[3].y;
	NORMAL=vec3(0,1,0);
}
void fragment(){
	vec2 edge=min(UV,1.-UV)*span;
	float d=min(edge.x,edge.y)+(noise(at*.9)-.5)*1.1;
	// Strewn straw: short strands laid two ways over a warm bed.
	float strand=noise(vec2(at.x*9.+at.y*3.,at.y*1.7))*.5+noise(vec2(at.x*1.7,at.y*9.-at.x*3.))*.5;
	vec3 tint=mix(vec3(.74,.49,.13),vec3(1.,.77,.28),smoothstep(.2,.8,strand));
	ALBEDO=tint;
	ROUGHNESS=1.;
	EMISSION=vec3(1.,.66,.14)*(.10+joy*.5);
	ALPHA=smoothstep(.1,1.1,d)*mix(.62,.92,noise(at*.5));
}
"""
	floor_mat.set_shader_parameter("span",box.size)
	var land=game.world.relief
	floor_mat.set_shader_parameter("relief",land.texture())
	floor_mat.set_shader_parameter("area",Vector4(land.origin.x,land.origin.y,land.size.x,land.size.y))
	var m:=mesh(plane,floor_mat,false)
	m.position=Vector3(box.get_center().x,0,box.get_center().y)
	m.extra_cull_margin=12

func shaft():
	var tube:=CylinderMesh.new()
	tube.top_radius=1.0
	tube.bottom_radius=1.0
	tube.height=1.0
	tube.radial_segments=20
	tube.rings=1
	tube.cap_top=false
	tube.cap_bottom=false
	beam_mat=ShaderMaterial.new()
	beam_mat.shader=Shader.new()
	beam_mat.shader.code="""
shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled,depth_draw_never,fog_disabled,blend_add;
uniform float strength=.5;
varying float up;
void vertex(){ up=VERTEX.y+.5; }
void fragment(){
	float rim=pow(abs(dot(normalize(NORMAL),normalize(VIEW))),1.6);
	ALBEDO=vec3(1.,.72,.25);
	ALPHA=pow(1.-up,1.7)*rim*strength;
}
"""
	beam=mesh(tube,beam_mat,false)

func _process(dt:float):
	if not game or game.sim==null: return
	# Nothing to signpost behind the menus.
	visible=game.screen not in ["title","jobs","settings","dogs"]
	var i:int=game.guide.next_opening(game.sim)
	beam.visible=game.screen=="active" and game.profile.settings.hints
	if i!=spot:
		spot=i
		var gap:PackedVector2Array=game.sim.gaps[i]
		var c:=(gap[0]+gap[1])*.5
		var r:=clampf(gap[0].distance_to(gap[1])*.34,1.6,3.4)
		beam.scale=Vector3(r,17,r)
		beam.position=at(c,8.4)
	# Fade as Tess arrives, so the light never hides the gate itself.
	var far:float=game.sim.dog.p.distance_to(Vector2(beam.position.x,beam.position.z))
	beam_mat.set_shader_parameter("strength",lerpf(.10,.62,smoothstep(7.,26.,far))*(.92+.08*sin(game.sim.ticks*.045)))
	# The straw glows for a moment as each sheep gets home.
	var now:int=game.sim.occupancy.size()
	if now>homed: joy=1.0
	homed=now
	joy=move_toward(joy,0,dt*1.1)
	floor_mat.set_shader_parameter("joy",joy)
