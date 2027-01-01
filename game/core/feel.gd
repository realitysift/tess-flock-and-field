extends Node3D
## Feedback only: reads the finished tick and never changes the simulation.
var game
var fur
var meadow
const Mud=preload("res://game/core/mud.gd")
var mud:Mud
var mood
var thrill
var ring:MeshInstance3D
var ring_mat:ShaderMaterial
var ring_age:=9.0
var clods:MultiMeshInstance3D
const TURF=[Color("86a53a"),Color("6b4b2a"),Color("a9bd52")]
const CHAFF=[Color("ffdf70"),Color("c5dd65"),Color("ffeeb1")]
var bits:=[]
var birds:MultiMeshInstance3D
var bird_mat:ShaderMaterial
var next_bit:=0
var heading:=0.0
var lean:=0.0
var look:=0.0
var last_stride:=-1.0
var rush:=0.0
var last_action:=-1
var last_landing:=0
var penned:=0
var hops:={}
var startles:={}
var curtain:ColorRect
var landing:Transform3D
var last_light:Color
var last_energy:float
var streak:=0
var streak_tick:=-999
var bells:Array[AudioStreamPlayer]=[]
var won:=false
# A menu or the win screen is showing the dog up close.
var close:=false
static var bell:AudioStreamWAV
# Start the next field at the last working detail to avoid a sudden spike.
static var relief:=0
# Last resort after both steps of relief: draw the 3D a little softer.
static var strain:=false
# Only the field that failed a recovery should be held at lower detail.
# A new field gets its own chance to recover after 20 steady seconds.
var ceiling:=0
var testing_step:=false
var spare_time:=0.
var meter:Label
var meter_time:=0.0
var meter_frames:=0
var watch_time:=0.0
var watch_frames:=0
var late_frames:=0
var warmup:=.4
var last_frame_us:=0
var fixed_detail:="--test-profile" in OS.get_cmdline_user_args()

func setup(owner_game):
	game=owner_game
	set_process_input(false)
	name="Feel"
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	fur=preload("res://game/art/fur.gd").new()
	# Use the scenery choice, including the two holes that borrow Village Farm.
	var middling:bool=(game.world.painted or game.world.orchard or game.world.weald or game.world.chalk or game.world.estate or game.world.marsh) and not game.world.wild
	meadow=preload("res://game/art/paddock/wild.gd").new() if game.world.wild or middling else preload("res://game/art/meadow.gd").new()
	if middling:
		meadow.evening=true
		fur.drawn=true
		fur.sunlight=game.world.sun.global_basis.z
	add_child(meadow)
	if not game.sim.mud.is_empty():
		mud=Mud.new()
		add_child(mud)
		mud.lay(game)
	meadow.plant(game.world,game.world.quality)
	if (game.world.wild or game.sim.level.get("mood","")=="evening") and game.world.air:
		mood=preload("res://game/art/mood.gd").new()
		add_child(mood)
		mood.setup(game.world)
	if game.sim.trouble!=null:
		thrill=preload("res://game/core/thrill.gd").new()
		add_child(thrill)
		thrill.setup(game,self)
	heading=game.sim.dog.yaw
	last_action=game.sim.action_id
	ripple()
	turf()
	flock_of_birds()
	tier()
	for i in 3:
		var p:=AudioStreamPlayer.new()
		p.stream=chime()
		add_child(p)
		bells.append(p)
	if mud: mud.reflect(game)

func dress():
	var dog:Dictionary=preload("res://game/core/dogs.gd").find(game.profile.selected_dog)
	game.hero.get_child(0).scale=Vector3.ONE*float(dog.scale)
	if (close or fur.coat==null) and game.screen in ["active","paused"]: fur.prepare_play(dog.id,game.world.quality)
	close=game.screen not in ["active","paused"]
	fur.dress(game.hero,dog.id,game.world.quality,relief,close)

func tier():
	meadow.tier(game.world.quality,relief)
	if mood: mood.tier(game.world.quality,relief)
	birds.visible=game.world.quality>0
	game.world.leafy(game.world.quality>0 and relief==0)
	fur.woolly(game.flock,game.world.quality,relief,fur.drawn,game.world.chalk or game.world.estate or game.world.marsh)
	dress()

func ripple():
	ring=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2,2)
	plane.subdivide_width=23
	plane.subdivide_depth=23
	ring.mesh=plane
	var s:=Shader.new()
	s.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,fog_disabled;
uniform float age=0.;
uniform float strength=.26;
uniform vec3 tint:source_color;
uniform sampler2D relief:filter_linear,repeat_disable;
uniform vec4 area;
void vertex(){
	// Drape the ring over the rise and fall of the ground.
	vec2 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	VERTEX.y=textureLod(relief,(at-area.xy+.5)/area.zw,0.).r+.14-MODEL_MATRIX[3].y;
}
void fragment(){
	float r=length(UV-.5)*2.;
	// A single soft front, fading well before it reaches the distance.
	float wave=1.-smoothstep(.0,.054,abs(r-age));
	ALBEDO=tint;
	// Hold to the edge: where it stops is exactly how far the bark reaches.
	ALPHA=wave*strength*(1.-smoothstep(.70,.96,age));
}
"""
	ring_mat=ShaderMaterial.new()
	ring_mat.shader=s
	ring_mat.set_shader_parameter("tint",Color("fff0c2"))
	var land=game.world.relief
	ring_mat.set_shader_parameter("relief",land.texture())
	ring_mat.set_shader_parameter("area",Vector4(land.origin.x,land.origin.y,land.size.x,land.size.y))
	ring.material_override=ring_mat
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible=false
	add_child(ring)

func turf():
	clods=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	mm.mesh=box
	mm.instance_count=48
	mm.custom_aabb=AABB(Vector3(-300,-2,-300),Vector3(600,8,600))
	clods.multimesh=mm
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=1
	clods.material_override=m
	clods.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clods)
	for i in 48:
		bits.append({"life":0.0,"p":Vector3.ZERO,"v":Vector3.ZERO,"size":Vector3.ONE*.02,"spin":0.0})
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*.0001),Vector3(0,-1,0)))
		mm.set_instance_color(i,TURF[i%3])

func kick(at:Vector3,push:Vector3,count:int,celebrate:=false):
	for i in count:
		var b:Dictionary=bits[next_bit]
		var colours:=CHAFF if celebrate else TURF
		clods.multimesh.set_instance_color(next_bit,colours[next_bit%3])
		next_bit=(next_bit+1)%bits.size()
		b.life=.55+randf()*.25
		b.p=at+Vector3(randf_range(-.12,.12),.04,randf_range(-.12,.12))
		b.v=push*randf_range(.25,.7)+Vector3(randf_range(-.6,.6),randf_range(1.0,2.5),randf_range(-.6,.6))
		b.size=Vector3(randf_range(.012,.03),randf_range(.01,.02),randf_range(.02,.055))
		if celebrate:
			b.size*=1.8
			b.v.x*=2.
			b.v.z*=2.
			b.v.y+=.85
		b.spin=randf()*TAU

func advance_turf(dt:float):
	for i in bits.size():
		var b:Dictionary=bits[i]
		if b.life<=0: continue
		b.life-=dt
		b.v.y-=9.8*dt
		b.p+=b.v*dt
		if b.p.y<.01:
			b.p.y=.01
			b.v*=.4
		b.spin+=dt*9
		var k:=clampf(b.life*5,0,1)
		clods.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3(.4,.8,.3).normalized(),b.spin).scaled_local(b.size*maxf(k,.001)),b.p))

func flock_of_birds():
	birds=MultiMeshInstance3D.new()
	var v:=PackedVector3Array([Vector3(0,0,-.16),Vector3(.62,0,.10),Vector3(0,0,.13),Vector3(0,0,-.16),Vector3(0,0,.13),Vector3(-.62,0,.10)])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=9
	for i in 9:
		var row:=(i+1)/2
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3((-1 if i%2 else 1)*row*1.5,row*.25*sin(i*1.7),row*1.35)))
	mm.custom_aabb=AABB(Vector3(-200,-20,-200),Vector3(400,80,400))
	birds.multimesh=mm
	var s:=Shader.new()
	s.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
void vertex(){
	float beat=sin(TIME*7.+float(INSTANCE_ID)*1.3)*mix(.25,1.,.5+.5*sin(TIME*.6+float(INSTANCE_ID)));
	VERTEX.y+=abs(VERTEX.x)*beat*.65;
}
void fragment(){ALBEDO=vec3(.15,.12,.13);}
"""
	bird_mat=ShaderMaterial.new()
	bird_mat.shader=s
	birds.material_override=bird_mat
	birds.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	birds.visible=game.world.quality>0
	add_child(birds)

static func chime()->AudioStreamWAV:
	if bell!=null: return bell
	var rate:=22050
	var n:=int(rate*.9)
	var data:=PackedByteArray()
	data.resize(n*2)
	for i in n:
		var t:=float(i)/rate
		var s:=0.0
		for h in [[1.0,.50,4.5],[2.0,.22,7.0],[3.01,.12,10.0],[5.4,.05,18.0]]:
			s+=sin(TAU*523.25*h[0]*t)*h[1]*exp(-t*h[2])
		data.encode_s16(i*2,int(clampf(s*minf(1,t*400)*.55,-.95,.95)*32767))
	bell=AudioStreamWAV.new()
	bell.format=AudioStreamWAV.FORMAT_16_BITS
	bell.mix_rate=rate
	bell.data=data
	return bell

# A major pentatonic run. It climbs as the pen fills, and always resolves.
const NOTES=[0,2,4,7,9,12,14,16,19,21,24]
func ring_bell(step:float,gain:=1.0):
	# A quick skip and retry can detach this field before a delayed bell.
	if not is_inside_tree(): return
	var s:Dictionary=game.profile.settings
	if s.mute or s.master*s.sfx<=0: return
	var pick:AudioStreamPlayer=bells[0]
	for b in bells:
		if not b.playing:
			pick=b
			break
	pick.pitch_scale=pow(2.0,NOTES[clampi(int(step*(NOTES.size()-1)),0,NOTES.size()-1)]/12.0)
	pick.volume_linear=s.master*s.sfx*.42*gain
	pick.play()

func buzz(ms:int):
	if OS.has_feature("mobile") or OS.has_feature("web_android"): Input.vibrate_handheld(ms)

# The rear right and left leave the ground half way and three fifths
# through the sprint clip. Sample its actual playback, including blends.
func push_off()->float:
	var player:AnimationPlayer=game.hero.player
	if player.current_animation!="sprint" or player.current_animation_length<=0.:
		last_stride=-1.
		return 0.
	var phase:=player.current_animation_position/player.current_animation_length
	var prior:=last_stride
	last_stride=phase
	if prior<0. or phase<prior: return 0.
	if prior<.49 and phase>=.49: return .078
	if prior<.61 and phase>=.61: return -.078
	return 0.

# Called after the tick has been drawn.
func tick():
	var sim=game.sim
	var dog=sim.dog
	var dt:=1.0/60.0
	var hero:Vector3=game.hero.position
	var travel:=Vector3(dog.v.x,0,dog.v.y)
	if sim.action_id!=last_action:
		last_action=sim.action_id
		if sim.action=="bark":
			var reach:float=sim.BARK_RANGE*sim.traits.bark
			var heard:=false
			for i in sim.sheep.size():
				var sheep=sim.sheep[i]
				if sheep.in_pen or sheep.answered!=sim.action_id: continue
				heard=true
				# Each one jumps as the ring passes under it.
				startles[i]=sim.ticks+int(dog.p.distance_to(sheep.p)/reach*36.)
			ring_mat.set_shader_parameter("strength",.62 if heard else .13)
			var radius:=reach if heard else 1.55
			ring.position=hero+Vector3.UP*.12
			ring.scale=Vector3(radius,1,radius)
			ring_age=0.0
			buzz(28)
		elif sim.action=="nip": buzz(16)
	startle(sim)
	if sim.landed!=last_landing:
		last_landing=sim.landed
		ring_mat.set_shader_parameter("strength",.46)
		ring.position=hero+Vector3.UP*.3
		ring.scale=Vector3(sim.landing,1,sim.landing)
		ring_age=0.0
		kick(hero,travel*.3,18)
		buzz(40)
	# Turf flies when momentum and facing disagree, or she digs in to stop.
	var facing:=Vector3(-sin(dog.yaw),0,-cos(dog.yaw))
	var slip:=travel.cross(facing).length()
	var digging:bool=dog.state=="brake" and dog.speed>3.0
	var toe:=push_off()
	rush=lerpf(rush,smoothstep(5.1,7.45,dog.speed) if dog.air<=0. and not sim.won else 0.,.16)
	if mud: mud.tick()
	if dog.air>0.0 or (mud and sim.wet(dog.p)): pass
	elif sim.ticks%2==0 and (slip>1.5 and dog.speed>3.2 or digging): kick(hero,travel*.55,3)
	elif toe!=0. and dog.gait=="sprint":
		var rear:=hero-facing*.38+facing.cross(Vector3.UP)*toe
		kick(rear,-travel*.29,2)
	advance_turf(dt)
	# Tess watches the nearest group unless she is looking where she runs.
	var want:=0.0
	var near:=16.0
	for s in sim.sheep:
		var to:Vector2=s.p-dog.p
		var d:=to.length()
		if d>near or s.in_pen: continue
		var a:=angle_difference(dog.yaw,atan2(-to.x,-to.y))
		if absf(a)<1.75:
			near=d
			want=clampf(a,-.85,.85)
	if dog.gait=="sprint": want*=.35
	look=lerpf(look,want,.09)
	if game.hero.gesture:
		game.hero.gesture.look=look
		game.hero.gesture.tuck=rush
	var local:=travel.rotated(Vector3.UP,-dog.yaw)
	fur.wind(Vector3(-local.x*.035,.02*sin(sim.ticks*.11),-local.z*(.045+.036*rush)+(.05+.044*rush)*sin(sim.ticks*.14)))
	# Pen count and win.
	var count:int=sim.occupancy.size()
	gate_feedback(sim,count)
	if count>penned and not sim.won:
		ring_bell(float(count)/sim.sheep.size(),.8)
		if game.hud.has_method("cheer"): game.hud.cheer()
		# Sheep that go in close together make a run. Praise only, no score.
		if sim.ticks-streak_tick>110: streak=0
		streak+=count-penned
		streak_tick=sim.ticks
		if game.hud.has_method("praise"):
			var all:int=sim.sheep.size()
			if count==all: game.hud.praise("The whole flock!",1.0)
			elif all-count==1: game.hud.praise("One to go!",.6)
			elif streak>=3: game.hud.praise(str(streak)+" in a row!",clampf(streak/float(all),0,1))
	penned=count
	if sim.won and not won:
		won=true
		buzz(60)
		fanfare()
		start_finish()
	if thrill!=null: thrill.tick()
	view()

# A bark has to be seen to work, so every sheep that heard it starts.
# Offset just the drawn actor, never the sheep.
func startle(sim):
	for i in startles.keys():
		var t:float=(sim.ticks-startles[i])/17.
		if t<0.: continue
		if t>=1.:
			startles.erase(i)
			continue
		if t==0.: kick(game.flock[i].position,Vector3.UP*1.1,8)
		game.flock[i].position.y+=.48*4.*t*(1.-t)

# grid() records who was penned before this step, score() who is in now.
# Offset just the actor after paint(), never the sheep or its physical jump.
func gate_feedback(sim,count:int):
	if count>0:
		for i in sim.sheep.size():
			var ewe=sim.sheep[i]
			if ewe.in_pen or not sim.occupancy.has(ewe.id): continue
			var last:bool=count==sim.sheep.size()
			hops[i]=sim.ticks
			kick(game.flock[i].position,Vector3.UP*(1.4 if last else .4),16 if last else 6,true)
	if hops.is_empty(): return
	for i in hops.keys():
		var t:float=(sim.ticks-hops[i])/23.
		if t>=1.:
			hops.erase(i)
			continue
		var lift:=lerpf(.13,.26,float(count)/sim.sheep.size())
		game.flock[i].position.y+=lift*4.*t*(1.-t)

# The last hop and settling second flow into the 66-tick victory pose.
# Cross the camera cut under a short warm fade, above both HUD layers.
func start_finish():
	# Compress the 64-frame paw tuck into the airborne beat before the fade.
	# The simulation has already awarded the win. Only the actor moves.
	landing=game.hero.transform
	last_light=game.world.sun.light_color
	last_energy=game.world.sun.light_energy
	game.hero.player.speed_scale=game.hero.player.get_animation("celebrate").length/.6
	game.hero.player.queue("idle")
	game.hero.gesture.tuck=0.
	kick(game.hero.position,Vector3.UP*1.9,24,true)
	game.stick.visible=false
	game.guide.visible=false
	var layer:=CanvasLayer.new()
	layer.layer=25
	add_child(layer)
	curtain=ColorRect.new()
	curtain.color=Color("302219")
	curtain.modulate.a=0.
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process_input(true)

func finish_tick(left:int):
	var beat:=66-left
	if beat<=36:
		# Lift the nose on takeoff and reach down with the front feet to land.
		var t:=clampf((beat-3.)/33.,0.,1.)
		var lift:=4.*t*(1.-t)
		var pose:=landing
		pose.origin.y+=.29*lift
		pose.basis=landing.basis*Basis(Vector3.RIGHT,.24*sin(TAU*t)*lift)
		game.hero.transform=pose
		if beat==6: game.hero.gesture.start(game.hero.player,"bark")
		if beat==11: game.sound.cue("bark",{"gain":.65})
		if beat==36:
			game.hero.player.speed_scale=1.
			kick(landing.origin,Vector3.UP*.55,10,true)
	game.hero.gesture.tick()
	var gold:=smoothstep(0.,21.,beat)*smoothstep(0.,29.,left)
	game.world.sun.light_color=last_light.lerp(Color("ffbd75"),gold*.43)
	game.world.sun.light_energy=last_energy*(1.+gold*.16)
	advance_turf(1./60.)
	game.hud.root.modulate.a=smoothstep(43.,66.,float(left))
	curtain.modulate.a=1.-smoothstep(1.,26.,float(left))

func reveal(skipped:bool):
	set_process_input(false)
	game.hero.transform=landing
	game.hero.player.speed_scale=1.
	game.hero.gesture.start(game.hero.player,"")
	game.world.sun.light_color=last_light
	game.world.sun.light_energy=last_energy
	game.hud.root.modulate.a=1.
	if not skipped:
		var fade:=curtain.create_tween()
		fade.tween_property(curtain,"modulate:a",0.,.36).set_trans(Tween.TRANS_SINE)
		fade.tween_callback(curtain.get_parent().queue_free)
	else:
		curtain.get_parent().queue_free()

func _input(event:InputEvent):
	if game.countdown<=0 or game.screen!="active": return
	var tap:bool=event is InputEventScreenTouch and event.pressed and not event.canceled
	var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION
	if tap or click:
		get_viewport().set_input_as_handled()
		game.finish_win(true)

func fanfare():
	for i in 5:
		get_tree().create_timer(.12*i).timeout.connect(func(): ring_bell([0,.2,.3,.5,1.0][i],1.0))

func view():
	var cam:Camera3D=game.get_node("View")
	var dog=game.sim.dog
	var pace:=smoothstep(4.8,7.4,dog.speed)
	cam.fov=lerpf(cam.fov,55.0+8.0*pace+(thrill.widen() if thrill!=null else 0.0),.07)
	var turn:=angle_difference(heading,dog.yaw)*60.0
	heading=dog.yaw
	lean=lerpf(lean,clampf(turn*.011*smoothstep(1.5,6.0,dog.speed),-.035,.035),.08)
	cam.rotate_object_local(Vector3.BACK,lean)

# Smooth beats pretty. Two long seconds below about 51 frames a second drop
# one step of fur, grass and leaves, and then some sharpness. Input and simulation are not involved.
# Open the page with ?fps to see this phone's real numbers.
func count_frames(dt:float):
	if meter==null:
		if meter_frames<0: return
		if not OS.has_feature("web") or not str(JavaScriptBridge.eval("location.search")).contains("fps"):
			meter_frames=-1
			return
		var layer:=CanvasLayer.new()
		layer.layer=90
		add_child(layer)
		meter=Label.new()
		meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
		meter.add_theme_font_size_override("font_size",24)
		meter.add_theme_constant_override("outline_size",8)
		meter.add_theme_color_override("font_outline_color",Color.BLACK)
		meter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		meter.position.y=8
		layer.add_child(meter)
	meter_frames+=1
	meter_time+=dt
	if meter_time<1.0: return
	meter.text="%d fps  detail %d of 4" % [roundi(meter_frames/meter_time),4-relief-int(strain)]
	meter_frames=0
	meter_time=0.0

# Spend spare time on clarity first. Count sustained missed frames too,
# since a 120 Hz screen can average 60 fps while visibly hitching.
# A slow window after restoring a step rules out that step for this field.
func sample_quality(fps:float,seconds:float,uneven:=false)->bool:
	var step:=relief+int(strain)
	if fps<51. or uneven:
		spare_time=0.
		if step==3: return false
		step+=1
		if testing_step:
			ceiling=step
			testing_step=false
	elif fps>=57. and step>ceiling:
		spare_time+=seconds
		if spare_time<20.: return false
		spare_time=0.
		step-=1
		testing_step=true
	else:
		spare_time=0.
		return false
	relief=mini(step,2)
	strain=step==3
	return true

# Use elapsed time for settling. Counting down 90 frames made the slowest
# devices wait the longest. A single expensive frame must not shed detail.
func pressure(dt:float)->bool:
	if dt<=0. or dt>.25:
		watch_frames=0
		watch_time=0.
		late_frames=0
		spare_time=0.
		warmup=.4
		return false
	if warmup>0.:
		warmup-=dt
		return false
	watch_frames+=1
	watch_time+=minf(dt,.067)
	if dt>.026: late_frames+=1
	if watch_time<.65: return false
	var fps:=watch_frames/watch_time
	if fps>=43. and watch_time<1.: return false
	var change:=sample_quality(fps,watch_time,late_frames>=7 and late_frames*9>=watch_frames)
	watch_time=0.
	watch_frames=0
	late_frames=0
	if change: warmup=.4
	return change

func guard(dt:float):
	if game.screen!="active" or game.world.quality==0 or fixed_detail:
		if watch_frames>0 or spare_time>0.: pressure(0.)
		return
	var was_soft:=strain
	if pressure(dt):
		if was_soft!=strain: game.apply_view_quality()
		else: tier()

func _process(_dt):
	if game==null or not is_instance_valid(game.hero): return
	# Measure frame intervals independently of the fixed simulation.
	var now:=Time.get_ticks_usec()
	var elapsed:float=(now-last_frame_us)*.000001 if last_frame_us!=0 else 0.
	last_frame_us=now
	guard(elapsed)
	count_frames(elapsed)
	if close!=(game.screen not in ["active","paused"]): dress()
	ring_age+=_dt*1.5
	ring.visible=ring_age<.96
	if ring.visible: ring_mat.set_shader_parameter("age",ring_age)
	var cam:Camera3D=game.get_node("View")
	var ahead:=-cam.global_basis.z
	ahead.y=0
	var p:Vector3=game.hero.get_global_transform_interpolated().origin
	meadow.follow(p+ahead.normalized()*4.6,p)
	var t:=Time.get_ticks_msec()*.001
	var c:Vector2=game.world.bounds.get_center()
	var a:=t*.045
	birds.position=Vector3(c.x+cos(a)*62,22+3*sin(t*.2),c.y+sin(a)*52-18)
	birds.rotation.y=-a+PI
