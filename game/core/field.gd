extends Node3D
const Flock=preload("res://game/sim/flock.gd")
const Actor=preload("res://game/core/actor.gd")
const Profile=preload("res://game/core/profile.gd")
const DogScene=preload("res://assets/tess.glb")
const SheepScene=preload("res://assets/sheep.glb")
var hud=preload("res://game/ui/hud.gd").new()
var sound=preload("res://game/audio/audio.gd").new()
var stick=preload("res://game/core/stick.gd").new()
var profile
var screen:="title"
var sim
var world
var field:Node3D
var hero
var flock:=[]
var index:=0
var levels:=[]
var manifest:={}
var jobs:=[]
var keys:={}
var sprint:=false
var focus:=false
var bark:=false
var nip:=false
var yaw:=0.0
var pitch:=0.355
var camera_distance:=4.2
var hint_closed:=false
var has_looked:=false
var step_distance:=0.0
var stars:=0
var countdown:=0
var tutorial:={}
var peak_pressure:=0.0
var hold_save:=0
var notice:Label

func _ready():
	get_tree().quit_on_go_back=false
	profile=Profile.new("user://fields-test.json" if "--test-profile" in OS.get_cmdline_user_args() else "user://fields-v1.json")
	for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
		manifest[item.id]=item.clips if item.has("clips") else {}
	for file in DirAccess.get_files_at("res://content/levels"):
		if not file.ends_with(".json"): continue
		var lv=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+file))
		if lv is Dictionary and lv.has("order"): levels.append(lv)
	levels.sort_custom(func(a,b):return a.order<b.order)
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(stick)
	add_child(hud)
	add_child(sound)
	notice=Label.new()
	notice.position=Vector2(54,4)
	hud.add_child(notice)
	hud.command.connect(command)
	get_viewport().size_changed.connect(clear_inputs)
	sound.cue("settings",profile.settings)
	refresh_jobs()
	if levels.is_empty():
		notice.text="No valid job data found. Restart after reinstalling the game."
		return
	begin(0,true)

func refresh_jobs():
	jobs.clear()
	for i in levels.size():
		var l=levels[i]
		jobs.append({"id":l.id,"title":l.title,"farm":l.farm,"order":l.order,"unlocked":i==0 or profile.best.has(levels[i-1].id),"stars":profile.best.get(l.id,0),"completed":profile.best.has(l.id)})

func height(p:Vector2)->float:
	return world.ground_height(p) if world.has_method("ground_height") else 0.0

func begin(i:int,title:=false):
	if i<0 or i>=jobs.size() or not jobs[i].unlocked: return
	var fresh=Flock.new()
	if not fresh.setup(levels[i]):
		notice.text="That field could not be loaded."
		return
	index=i
	sim=fresh
	if field:
		var environments=world.find_children("*","WorldEnvironment",true,false)
		for env in environments: env.environment=null
		remove_child(field)
		field.queue_free()
	field=Node3D.new()
	add_child(field)
	world=preload("res://game/art/world.gd").new()
	field.add_child(world)
	world.build(levels[i])
	var sky_env=world.find_children("*","WorldEnvironment",true,false)[0].environment
	# Compatibility allocates a radiance cubemap per Sky even with flat ambient.
	# This distant unlit dome needs neither radiance nor specular probes.
	sky_env.background_mode=Environment.BG_COLOR
	sky_env.background_color=Color("9ccde3")
	sky_env.sky=null
	sky_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	sky_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sky_env.ambient_light_energy=.39
	sky_env.ambient_light_color=Color("d8e7fc")
	sky_env.fog_light_color=Color("d1e2d9")
	sky_env.fog_density=.003
	world.sun.light_energy=.57
	world.sun.light_color=world.sun.light_color.lerp(Color.WHITE,.60)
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
varying float altitude;
void vertex(){altitude=VERTEX.y/172.0;}
void fragment(){
	float t=smoothstep(-.035,.36,altitude);
	ALBEDO=mix(vec3(.94,.92,.79),vec3(.32,.63,.86),t);
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	sphere.material=mat
	horizon.mesh=sphere
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(horizon)
	quality()
	flock.clear()
	hero=Actor.new()
	field.add_child(hero)
	hero.bind(DogScene,manifest.tess,0.0)
	for s in sim.sheep:
		var actor=Actor.new()
		field.add_child(actor)
		actor.bind(SheepScene,manifest.sheep,fposmod(flock.size()*0.618,1.0))
		actor.phase=preload("res://game/art/ewe_coats.gd").apply(actor.get_child(0),s.id)
		flock.append(actor)
	yaw=sim.dog.yaw
	pitch=0.355
	camera_distance=4.2
	stars=0
	countdown=0
	hint_closed=false
	tutorial.clear()
	peak_pressure=0
	has_looked=false
	step_distance=0
	sound.cue("reset",{})
	sound.cue("resume",{})
	sound.cue("ambience",{"enabled":not title})
	set_screen("title" if title else "active")
	paint()
	camera(true)
	field.reset_physics_interpolation()
	$View.reset_physics_interpolation()

func clear_inputs():
	keys.clear()
	stick.reset()
	sprint=false
	focus=false
	bark=false
	nip=false
	if hud.is_inside_tree() and hud.has_method("_release_held"): hud._release_held()

func set_screen(name_:String):
	screen=name_
	clear_inputs()
	stick.visible=screen=="active"
	field.process_mode=Node.PROCESS_MODE_DISABLED if screen=="paused" else Node.PROCESS_MODE_INHERIT
	update_hud()

func command(name_:String,value:Variant=true):
	match name_:
		"play":
			if screen!="title": return
			var next:=0
			for j in jobs.size():
				if jobs[j].unlocked: next=j
			begin(next)
		"select_job":
			for j in jobs.size():
				if jobs[j].id==value: begin(j)
		"pause":
			if screen=="active" and not sim.won:
				sound.cue("pause",{})
				sim.dwell_ticks=0
				set_screen("paused")
		"resume":
			if screen=="paused":
				sound.cue("resume",{})
				set_screen("active")
		"next":
			if screen=="results": begin(index+1)
		"retry": begin(index)
		"title": begin(0,true)
		"settings":
			profile.patch(value)
			quality()
			sound.cue("settings",profile.settings)
			hold_save=12
			update_hud()
		"dog":
			if value=="tess": profile.selected_dog="tess";hold_save=1
		_:
			if screen!="active" or sim.won: return
			match name_:
				"sprint": sprint=value
				"crouch": focus=value
				"bark": bark=value
				"nip": nip=value
				"reset_camera": yaw=sim.dog.yaw;pitch=0.355
				"skip": hint_closed=true;update_hud()

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_GO_BACK_REQUEST]:
		if hold_save>0: persist()
		clear_inputs()
		if screen=="active": command("pause")
		elif screen=="paused" and what==NOTIFICATION_WM_GO_BACK_REQUEST: command("resume")

func _input(e):
	if screen!="active": return
	if e is InputEventScreenTouch and (not e.pressed or e.canceled): stick.up(e.index)
	if e is InputEventScreenDrag: stick.drag(e.index,e.position,e.relative)
	if e is InputEventMouseButton and not e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION: stick.up(1000)
	if e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION: stick.drag(1000,e.position,e.relative)
	if e is InputEventKey and not e.pressed: keys.erase(e.keycode)

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			command("resume" if screen=="paused" else "pause")
			return
		if screen!="active": return
		keys[e.keycode]=true
		match e.keycode:
			KEY_B: command("bark")
			KEY_N: command("nip")
			KEY_C: command("reset_camera")
	if screen!="active": return
	if e is InputEventScreenTouch and e.pressed and not e.canceled:
		stick.down(e.index,e.position)
		get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.pressed and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: stick.down(1000,e.position)

func camera(snap:=false):
	var p:Vector3=hero.position
	if screen=="title":
		$View.position=p+Vector3(1.3,0.82,-1.56)
		$View.look_at(p+Vector3(.57,.36,.46))
		return
	var back:=Vector3(sin(yaw),0,cos(yaw))
	var pivot:=p+Vector3.UP*0.63
	var desired:float=3.28+sim.dog.speed*0.13
	var dir:=back*cos(pitch)+Vector3.UP*sin(pitch)
	for i in range(1,17):
		var pos:=pivot+dir*(desired*i/16.0)
		var at:=Vector2(pos.x,pos.z)
		var ground:=height(at)
		if pos.y<ground+0.2 or (pos.y<ground+1.4 and sim.constrained(at,0.21).distance_squared_to(at)>0.00001):
			desired=maxf(1.2,desired*(i-1)/16.0)
			break
		for o in sim.stones:
			if at.distance_to(Vector2(o.x,o.y))<o.z+0.22:
				desired=maxf(1.2,desired*(i-1)/16.0)
				break
		if desired<3.28: break
	camera_distance=desired if snap else minf(desired,lerpf(camera_distance,desired,0.078))
	$View.position=pivot+dir*camera_distance
	$View.look_at(pivot-back*minf(2.2,camera_distance*0.50))

func quality():
	world.set_quality({"low":0,"balanced":1,"high":2}.get(profile.settings.quality,1))

func hint()->String:
	if not profile.settings.hints or hint_closed: return ""
	if sim.occupancy.size()==sim.sheep.size(): return "Hold back while the flock settles."
	if sim.occupancy.size()>0: return "Circle wide behind the sheep still outside."
	if sim.dog.speed>4.3 and peak_pressure>0.1: return "Slow down near the flock. Give them room to stay together."
	if sim.path_length>1.0: tutorial.move=true
	if has_looked: tutorial.look=true
	if focus or keys.has(KEY_CTRL): tutorial.focus=true
	var nearby:=0.0
	var centre:=Vector2.ZERO
	for s in sim.sheep:
		nearby=maxf(nearby,s.alert)
		centre+=s.p
	centre/=sim.sheep.size()
	var spread:=0.0
	for s in sim.sheep: spread=maxf(spread,centre.distance_to(s.p))
	peak_pressure=maxf(peak_pressure,nearby)
	if nearby>0.1: tutorial.approach=true
	if nearby<0.06 and peak_pressure>0.15: tutorial.release=true
	if spread<6.2: tutorial.gather=true
	if sim.action!="": tutorial[sim.action]=true
	for step in sim.level.tutorial:
		if tutorial.has(step.trigger): continue
		if step.trigger=="look" and sim.path_length>5: continue
		if step.trigger=="release" and nearby<0.65: continue
		if step.trigger=="focus" and sim.path_length>12: continue
		if step.trigger=="bark" and (nearby<0.03 or sim.path_length>18): continue
		if step.trigger=="nip" and sim.nip_target()==null: continue
		return step.text
	return "Walk behind the flock towards the gate."

func update_hud():
	if not sim: return
	notice.text=profile.warning
	hud.present({"screen":screen,"job_id":sim.level.id,"title":sim.level.title,"jobs":jobs,"dogs":[{"id":"tess","name":"Tess"}],"selected_dog":"tess","objective":sim.level.objective,"count":sim.occupancy.size(),"total":sim.sheep.size(),"seconds":sim.ticks/60.0,"calm":sim.calm,"stars":stars,"settings":profile.settings,"hint":hint(),"can_bark":not sim.bark_wait,"can_nip":not sim.nip_wait and sim.nip_target()!=null})

func persist():
	hold_save=0
	if not profile.save() and profile.warning=="": profile.warning="Progress could not be saved."
	notice.text=profile.warning

func paint():
	hero.update_pose(sim.dog,height(sim.dog.p),sim.action,sim.action_id)
	for i in flock.size():
		var s=sim.sheep[i]
		flock[i].update_pose(s,height(s.p))

func _physics_process(_dt):
	if hold_save>0:
		hold_save-=1
		if hold_save==0: persist()
	if screen!="active": return
	if countdown>0:
		countdown-=1
		if not countdown: set_screen("results" if index+1<jobs.size() else "summary")
		return
	var drag:Vector2=stick.delta*profile.settings.sensitivity
	stick.delta=Vector2.ZERO
	if drag.length()>0.2: has_looked=true
	yaw-=clampf(drag.x*0.004,-0.24,0.24)
	pitch=clampf(pitch+drag.y*0.003,0.21,0.96)
	var move:=Vector2(int(keys.has(KEY_D) or keys.has(KEY_RIGHT))-int(keys.has(KEY_A) or keys.has(KEY_LEFT)),int(keys.has(KEY_S) or keys.has(KEY_DOWN))-int(keys.has(KEY_W) or keys.has(KEY_UP)))
	if stick.touch!=-1: move=stick.axis
	var victory:bool=sim.step(move.rotated(-yaw),sprint or keys.has(KEY_SHIFT),focus or keys.has(KEY_CTRL) or keys.has(KEY_SPACE),bark,nip)
	bark=false
	nip=false
	if sim.action!="": sound.cue(sim.action,{"event_id":sim.action_id})
	step_distance+=sim.dog.speed/60.0
	if step_distance>clampf(sim.dog.speed*0.22,0.40,1.7):
		step_distance=0.0
		sound.cue("footstep",{"gain":0.20,"pitch":1.0+sin(sim.ticks)*0.08})
	if victory:
		stars=1+int(sim.calm>=0.65)+int(sim.calm>=0.90 and sim.path_length<sim.dog.p.distance_to(Flock.point(sim.level.dog.p))*1.8+19)
		if not profile.record(sim.level.id,stars): profile.warning="Could not save this result. Keep the game open."
		refresh_jobs()
		clear_inputs()
		sim.action="celebrate"
		sim.action_id+=1
		sound.cue("confirm",{})
		countdown=66
	paint()
	camera()
	if sim.ticks%4==0 or sim.action!="" or victory: update_hud()
