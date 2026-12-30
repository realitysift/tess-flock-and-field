extends Node3D
const Flock=preload("res://game/sim/flock.gd")
const Actor=preload("res://game/core/actor.gd")
const Profile=preload("res://game/core/profile.gd")
const Pace=preload("res://game/core/pace.gd")
const DogScene=preload("res://assets/tess.glb")
const SheepScene=preload("res://assets/sheep.glb")
var hud=preload("res://game/ui/cosy.gd").new()
var sound=preload("res://game/core/mobile_audio.gd").new()
var stick=preload("res://game/core/stick.gd").new()
var profile
var screen:="title"
var sim
var world
var grounding
var field:Node3D
var hero
var flock:=[]
var flock_shadow
var index:=0
var levels:=[]
var manifest:={}
var jobs:=[]
# Crazy Fields levels follow the 21 jobs in `levels`, but never in `jobs`.
var extras:=[]
const HOLES:=["The Humps","Mud Slide","Windmill","Hay Bale Bounce","The Seesaw","The Tunnel"]
var thumps:=0
var keys:={}
var sprint:=false
var focus:=false
var bark:=false
var nip:=false
var yaw:=0.0
var recentering:=false
var target_yaw:=0.0
var home_pitch:=0.355
var pitch:=0.355
var camera_pitch:=0.355
var camera_distance:=4.2
var boom=preload("res://game/core/boom.gd").new()
var orbit_remaining:=0.0
var tilt_remaining:=0.0
var look_step:=0.0
var look_ticks:=0
var look_flow:=Vector2.ZERO
# The view swings round behind a running dog. A thumb on it always wins.
var follow_rate:=0.0
var follow_wait:=0
var lead:=0.0
# The camera's suspension. x is where it rides, y is how fast it is moving.
var ride:=Vector2.ZERO
var rise:=Vector2.ZERO
var reach:=Vector2(4.2,0)
var hint_closed:=false
var has_looked:=false
var calls=preload("res://game/core/flock_calls.gd").new()
var straight_travel:=false
var step_distance:=0.0
var stars:=0
var countdown:=0
var finish_story:=false
var practice_hold:=0
var tutorial:={}
var peak_pressure:=0.0
var group_driving_ticks:=0
var hold_save:=0
const RETRY_TICKS:=[60,120,240]
var save_pending:=false
var retries:=0
var notice:Label
var sunset
var backdrop=preload("res://game/ui/backdrop.gd").new()
var portrait=preload("res://game/core/portrait.gd").new()
var guide=preload("res://game/core/guide.gd").new()
const Dogs=preload("res://game/core/dogs.gd")
var feel

func _ready():
	$View.add_child(backdrop)
	get_tree().quit_on_go_back=false
	if OS.is_debug_build() and OS.has_feature("android"):
		RenderingServer.frame_post_draw.connect(sample_draw)
	var save:="user://fields-test.json" if "--test-profile" in OS.get_cmdline_user_args() else "user://fields-v1.json"
	# The preview site shares browser storage with the live game. Start from
	# a copy of that progress and never write to it.
	if OS.has_feature("preview"):
		if not FileAccess.file_exists("user://fields-preview.json") and FileAccess.file_exists(save): DirAccess.copy_absolute(save,"user://fields-preview.json")
		save="user://fields-preview.json"
	profile=Profile.new(save)
	# Recorded drives steer by a view that only they turn.
	if "--test-profile" in OS.get_cmdline_user_args(): profile.settings.follow=false
	for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
		manifest[item.id]=item.clips if item.has("clips") else {}
	levels=Profile.campaign()+Profile.crazy()+Profile.trials()
	# Godot dispatches input in reverse tree order. The stick must guard
	# duplicate owned presses before HUD hit testing, regardless of draw layer.
	add_child(hud)
	hud.visibility_changed.connect(_sync_backdrop)
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(stick)
	guide.game=self
	overlay.add_child(guide)
	overlay.add_child(portrait)
	add_child(sound)
	notice=Label.new()
	notice.position=Vector2(54,0)
	notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	notice.add_theme_font_size_override("font_size",14)
	notice.add_theme_color_override("font_outline_color",Color("10261c"))
	notice.add_theme_constant_override("outline_size",5)
	hud.add_child(notice)
	hud.command.connect(command)
	get_viewport().size_changed.connect(resized_field)
	sound.cue("settings",profile.settings)
	refresh_jobs()
	if levels.is_empty():
		notice.text="No valid job data found. Restart after reinstalling the game."
		return
	begin(0,true)

func refresh_jobs():
	jobs.clear()
	var available:=true
	for i in Profile.campaign().size():
		var l=levels[i]
		jobs.append({"id":l.id,"title":l.title,"farm":l.farm,"order":l.order,"unlocked":available or OS.has_feature("preview"),"stars":profile.best.get(l.id,0),"completed":profile.best.has(l.id)})
		available=available and profile.best.has(l.id)

	# These locks hold in the preview too.
	extras.clear()
	for l in Profile.crazy():
		extras.append({"id":l.id,"title":l.title,"farm":"Crazy Fields","order":l.order,"unlocked":Profile.hole_open(profile.best,l.id),"stars":profile.best.get(l.id,0),"completed":profile.best.has(l.id),"line":l.get("line","")})
	for l in Profile.trials():
		extras.append({"id":l.id,"title":l.title,"farm":"Trial","order":l.order,"unlocked":true,"stars":profile.best.get(l.id,0),"completed":profile.best.has(l.id),"line":l.get("line","")})

func entry(i:int)->Dictionary:
	return jobs[i] if i<jobs.size() else extras[i-jobs.size()]

# All six holes for the menu, with the ones still being built.
func holes()->Array:
	var list:=[]
	var ready:=Profile.crazy().size()
	for n in HOLES.size():
		var job:Dictionary=extras[n].duplicate() if n<ready else {"id":"","title":HOLES[n],"order":n+1,"unlocked":false,"stars":0,"completed":false,"line":""}
		job.built=n<ready
		list.append(job)
	return list

func height(p:Vector2)->float:
	return world.ground_height(p) if world.has_method("ground_height") else 0.0

func begin(i:int,title:=false,practice:=false):
	if i<0 or i>=jobs.size()+extras.size() or not entry(i).unlocked: return
	if practice and (title or not entry(i).get("completed",false)): return
	var fresh=Flock.new()
	fresh.practice=practice
	fresh.traits=Dogs.find(profile.selected_dog).traits
	if not fresh.setup(levels[i]):
		notice.text="That field could not be loaded."
		return
	if save_pending: persist()
	index=i
	sim=fresh
	if field:
		var environments=world.find_children("*","WorldEnvironment",true,false)
		for env in environments: env.environment=null
		remove_child(field)
		field.queue_free()
	field=Node3D.new()
	add_child(field)
	world=preload("res://game/core/lighting.gd").new()
	field.add_child(world)
	# A crazy hole can borrow the finished scenery of an ordinary field.
	var scene:Dictionary=levels[i]
	if scene.has("look"):
		scene=scene.duplicate()
		scene.id=scene.look
	world.build(scene)
	world.golden_hour()
	feel=null
	grounding=null
	flock_shadow=null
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
	feel=preload("res://game/core/feel.gd").new()
	field.add_child(feel)
	feel.setup(self)
	yaw=sim.dog.yaw
	recentering=false
	home_pitch=.29 if world.wild else .355
	pitch=home_pitch
	camera_distance=4.2
	stars=0
	countdown=0
	practice_hold=0
	thumps=0
	hint_closed=false
	tutorial.clear()
	peak_pressure=0
	group_driving_ticks=0
	has_looked=false
	step_distance=0
	calls.reset()
	sound.cue("reset",{})
	sound.cue("resume",{})
	sound.cue("ambience",{"enabled":not title})
	set_screen("title" if title else "active")
	paint()
	camera(true)
	field.reset_physics_interpolation()
	$View.reset_physics_interpolation()
	# Trials on the 70 and 100 sheep jobs support reserving
	# a second representation. Keep all lit models and animation intact.
	if flock.size()>=70:
		var batch:=preload("res://game/core/flock_shadow.gd").new()
		field.add_child(batch)
		if batch.bind(flock):
			flock_shadow=batch
			batch.enable(world.quality==1)
		else:
			batch.free()

func resized_field():
	if world!=null: apply_view_quality()
	clear_inputs()
	if screen=="summary" and is_instance_valid(sunset):
		sunset.frame($View)
		backdrop.focus_at($View.position.distance_to(sunset.position))
	elif screen=="results" and is_instance_valid(hero):
		frame_win()
	elif screen=="title" and is_instance_valid(hero):
		camera(true)
		$View.reset_physics_interpolation()

func clear_inputs():
	straight_travel=false
	portrait.cancel()
	keys.clear()
	settle_view()
	stick.reset()
	sprint=false
	focus=false
	bark=false
	nip=false
	if hud.is_inside_tree() and hud.has_method("_release_held"): hud._release_held()

# Debug timing uses actual draw completions. Never infer hardware speed
# from the fixed physics clock, headless replay or screen recording.
var draw_start:=0
var intervals:=PackedInt64Array()
var control_sample:=-1
func sample_controls():
	# Only state changes on completed debug draws. Never store coordinates,
	# raw events or pointer IDs. Sampling cannot drive or change the game.
	var bits:=int(stick.touch!=-1)+2*int(stick.orbit!=-1)+4*int(sprint)
	var radius:float=stick.axis.length()
	# Log a settled analogue value even if ownership was unchanged.
	# Keep this quantisation completely outside the movement solver.
	var sample:=bits+8*roundi(radius*32.0)
	if sample!=control_sample:
		control_sample=sample
		print("Fields controls ",sim.level.id," ",sim.ticks," ",bits," ",radius," ",yaw," ",sim.path_length)

func sample_draw():
	if screen!="active": return
	sample_controls()
	var now:=Time.get_ticks_usec()
	if draw_start>0: intervals.append(now-draw_start)
	draw_start=now
	if intervals.size()>=240: report_draws()

func report_draws():
	var n:=intervals.size()
	if n>=10:
		intervals.sort()
		var slow:=0
		for us in intervals:
			if us>50000: slow+=1
		print("Fields draws ",sim.level.id," ",profile.settings.quality," n ",n," p50_us ",intervals[(n-1)>>1]," p95_us ",intervals[ceili(n*.95)-1]," above_50ms ",slow)
	intervals.clear()

# Stage the working dog at the clear start spot. The finishing position
# can be right against a wall. Only the actor moves, never the simulation.
func frame_win():
	var start:=Flock.point(sim.level.dog.p)
	hero.position=Vector3(start.x,height(start),start.y)
	hero.rotation.y=0
	hero.reset_physics_interpolation()
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var reach:=maxf(1.0,1.72/aspect)
	$View.fov=47.0
	var aim:Vector3=hero.position+Vector3(0,.43,-.12)
	var eye:=Vector3(.68,.24,-1.31)
	$View.position=aim+eye*reach
	var right:=Vector3.UP.cross(eye).normalized()
	$View.look_at(aim-right*minf(.71,aspect*.31)*reach)
	backdrop.focus_at(eye.length()*reach)
	$View.reset_physics_interpolation()

func _sync_backdrop():
	# A hidden HUD also means a model review or a clean camera capture.
	backdrop.visible=hud.visible and screen in ["title","results","summary"]

func set_screen(name_:String):
	if draw_start>0:
		report_draws()
		draw_start=0
	portrait.close()
	screen=name_
	_sync_backdrop()
	if screen=="active" and sim.ticks==0: $View.fov=55.0
	if world!=null: apply_view_quality()
	if world!=null and screen not in ["active","paused"]: world.part_leaves(Vector3.ZERO,Vector3.ZERO,false)
	if screen=="results":
		frame_win()
		hero.player.speed_scale=1.0
		hero.player.play("celebrate",.15)
		hero.player.queue("idle")
	elif screen=="summary":
		sunset=preload("res://game/ui/sunset.gd").new()
		sunset.settle(self)
		backdrop.focus_at($View.position.distance_to(sunset.position))
	if OS.is_debug_build(): print("Fields screen ",screen," job ",sim.level.id," ticks ",sim.ticks," distance ",sim.path_length)
	clear_inputs()
	stick.visible=screen=="active"
	guide.visible=screen=="active"
	field.process_mode=Node.PROCESS_MODE_DISABLED if screen=="paused" else Node.PROCESS_MODE_INHERIT
	update_hud()

func command(name_:String,value:Variant=true):
	match name_:
		"play":
			if screen!="title": return
			var next:=0
			for j in jobs.size():
				if jobs[j].unlocked and (not OS.has_feature("preview") or j==0 or jobs[j-1].completed): next=j
			begin(next)
		"select_job":
			for j in jobs.size():
				if jobs[j].id==value: begin(j)
		"select_crazy":
			for j in extras.size():
				if extras[j].id==value: begin(jobs.size()+j)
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
		"practice":
			if screen in ["results","summary","paused"] and not sim.practice and entry(index).get("completed",false):
				begin(index,false,true)
		"retry": begin(index,false,sim.practice)
		"title": begin(0,true)
		"settings":
			profile.patch(value)
			quality()
			sound.cue("settings",profile.settings)
			hold_save=12
			update_hud()
		"dog":
			if Dogs.find(str(value)).id==value:
				if OS.is_debug_build(): print("Fields selected ",Dogs.find(value).name," after orbit radians ",portrait.angle)
				profile.selected_dog=value
				if feel!=null: feel.dress()
				hold_save=1
				update_hud()
		_:
			if screen!="active" or sim.won: return
			match name_:
				"sprint": sprint=value
				"crouch": focus=value
				"bark": bark=value
				"nip": nip=value
				"reset_camera":
					settle_view()
					target_yaw=sim.dog.yaw
					recentering=true
					pitch=home_pitch
				"skip": hint_closed=true;update_hud()

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_GO_BACK_REQUEST]:
		if hold_save>0 or save_pending: persist()
		clear_inputs()
		if screen=="active": command("pause")
		elif screen=="paused" and what==NOTIFICATION_WM_GO_BACK_REQUEST: command("resume")

func _input(e):
	if screen=="title" and hud.local_page=="dogs":
		if portrait.pointer(e,hud.root.size.x): get_viewport().set_input_as_handled()
		return
	if screen!="active": return
	# Long instructions can extend into the movement zone on a short
	# screen. Accept touches through passive text before GUI dispatch.
	# A button always keeps its tap, including Skip hint and Pause.
	if e is InputEventScreenTouch and e.pressed and not e.canceled and stick.movement_zone(e.position):
		for button in hud.root.find_children("*","BaseButton",true,false):
			if button.is_visible_in_tree() and button.get_global_rect().has_point(e.position): return
		stick.down(e.index,e.position)
		get_viewport().set_input_as_handled()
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

# Critically damped: it settles without bouncing, and never starts or stops
# with a jerk. The bare ground has a crease every metre and used to come
# straight through to the view.
static func ease_to(now:Vector2,want:float,stiff:float)->Vector2:
	var pace:=now.y+(stiff*stiff*(want-now.x)-2.0*stiff*now.y)/60.0
	return Vector2(now.x+pace/60.0,pace)

func camera(snap:=false):
	var p:Vector3=hero.position
	if screen=="title":
		# Keep the dog on the clear side of the menu on tablets and phones.
		var aspect:=get_viewport().get_visible_rect().size.aspect()
		var distance:=maxf(1.06,2.05/aspect)
		$View.fov=42.0
		var shift:=clampf(aspect*.502,.60,1.08)
		var centre:=p+Vector3.UP*.36
		$View.position=centre+Vector3(1.05,.36,-1.75).rotated(Vector3.UP,portrait.angle)*distance
		$View.look_at(centre+Vector3(.63,0,.378).rotated(Vector3.UP,portrait.angle)*shift*distance)
		backdrop.focus_at($View.position.distance_to(centre))
		return
	var back:=Vector3(sin(yaw),0,cos(yaw))
	ride=Vector2(p.y,0) if snap else ease_to(ride,p.y,6.0)
	p.y=ride.x
	var pivot:=p+Vector3.UP*0.63
	# A continuous right drag changes the chase view into a raised survey.
	camera_pitch=pitch if snap else lerpf(camera_pitch,pitch,.15)
	var survey:=smoothstep(.48,1.15,camera_pitch)
	var desired:float=3.28+sim.dog.speed*0.13+survey*16.0
	reach=Vector2(desired,0) if snap else ease_to(reach,desired,9.0 if absf(desired-reach.x)>.5 or survey>.01 else 4.5)
	camera_distance=reach.x
	var elevation:float=boom.solve(sim,Vector2(back.x,back.z),camera_pitch,camera_distance,snap)
	var dir:=back*cos(elevation)+Vector3.UP*sin(elevation)
	var eye:=pivot+dir*camera_distance
	# Clear any rise between the lens and the dog, through the same springs.
	var need:=0.0
	for i in range(2,9):
		var at:=pivot.lerp(eye,i/8.0)
		need=maxf(need,(height(Vector2(at.x,at.z))+.24-at.y)*8.0/i)
	rise=Vector2(need,0) if snap else ease_to(rise,need,7.0)
	eye.y=maxf(eye.y+rise.x,height(Vector2(eye.x,eye.z))+.21)
	var forward_speed:float=-sim.dog.v.dot(Vector2(back.x,back.z))
	lead=0.0 if snap else lerpf(lead,clampf(forward_speed*.11,-.42,.78),.075)
	var aim:=minf(2.2+lead+survey*2.9,camera_distance*.50)
	aim*=1.0-.84*smoothstep(1.16,1.51,elevation)
	$View.position=eye
	$View.look_at(pivot-back*aim+Vector3.UP*.19*(1.0-survey))
	world.part_leaves(eye,p+Vector3.UP*.40,true)


func quality():
	world.set_quality({"low":0,"balanced":1,"high":2}.get(profile.settings.quality,1))
	apply_view_quality()
	if feel!=null: feel.tier()
	if flock_shadow!=null: flock_shadow.enable(world.quality==1)
	if world.quality==0 and grounding==null:
		grounding=preload("res://game/core/grounding.gd").new()
		field.add_child(grounding)
		grounding.setup(sim.sheep.size())
	if grounding!=null:
		grounding.visible=world.quality==0
		if grounding.visible: grounding.follow(sim,world,true)

# Change the cost of the 3D pass only. The HUD, the stick dead zone
# and pointer coordinates stay in the original canvas.
func apply_view_quality():
	var vp:=get_viewport()
	var tier:int=world.quality
	# Limit total shaded pixels on wide screens as well as 16:9 phones.
	var window:=vp.get_window().size
	var pixels:=maxf(1.0,maxf(window.y,sqrt(float(window.x)*window.y*9.0/16.0)))
	var cap:float=[468.0,900.0,1440.0][tier]
	vp.mesh_lod_threshold=[2.4,1.5,1.0][tier]
	# Smooth edges. iPhones wait until someone has checked them there: open the
	# page with ?smooth to try it (godotengine/godot#126426).
	var smooth:=tier>0 and (not OS.has_feature("web_ios") or str(JavaScriptBridge.eval("location.search")).contains("smooth"))
	vp.msaa_3d=Viewport.MSAA_4X if smooth and tier==2 else Viewport.MSAA_2X if smooth else Viewport.MSAA_DISABLED
	var scale_:=clampf(cap/pixels,.5,[.65,1.0,1.0][tier])
	# Nothing races on these screens, so draw Tess's close-up finer.
	if feel!=null and feel.strain and screen=="active": scale_*=.78
	if smooth and screen in ["title","results","summary"]: scale_=clampf(1350.0/pixels,scale_,1.6)
	vp.scaling_3d_scale=scale_

func observe_tutorial():
	# Observe real events even when the player has turned the text off.
	if sim.won: tutorial.win=true
	if sim.occupancy.size()>0: tutorial.gate=true
	if sim.dog.air>.15: tutorial.leap=true
	if sim.landed>0: tutorial.thump=true
	if sim.action in ["nip","bark"]: tutorial[sim.action]=true
	if focus or keys.has(KEY_CTRL) or keys.has(KEY_SPACE): tutorial.focus=true
	if sim.ticks%4!=0: return
	if sim.path_length>1.0: tutorial.move=true
	if camera_pitch>.7: tutorial.survey=true
	if has_looked: tutorial.look=true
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
	# A dispersed drive can have a useful working group without every
	# animal crowding around the same centroid. Never award gather here.
	if spread_out() and not tutorial.has("drive_group"):
		var working:=0
		var gap=sim.gaps[0]
		var centre_gap:Vector2=(gap[0]+gap[1])*.5
		for ewe in sim.sheep:
			if ewe.alert>.04 and ewe.v.dot((centre_gap-ewe.p).normalized())>.45: working+=1
		group_driving_ticks=clampi(group_driving_ticks+(4 if working>=3 else -4),0,48)
		if group_driving_ticks==48: tutorial.drive_group=true

# From the fourth job on, the groups start too far apart to see at once.
func spread_out()->bool: return index>=3 and index<jobs.size()

func teaching_walk()->bool:
	return index==0 and profile.settings.hints and not hint_closed and not tutorial.has("move")

func hint(brief:=false)->String:
	if not profile.settings.hints or hint_closed: return ""
	if sim.practice and sim.occupancy.size()==sim.sheep.size():
		return "All in! Keep exploring." if brief else "Everyone is in. Keep exploring, or pause to restart practice."
	if sim.won: return "All safely in."
	if teaching_walk(): return "Push up to the gold ring." if brief else "Move Tess at a walk. Slide the left stick up to the gold ring. Let go to stop."
	if sim.occupancy.size()==sim.sheep.size(): return "Hold back while the flock settles."
	if sim.gaps.size()>2 and not sim.passed.is_empty():
		var goal:int=guide.next_opening(sim)
		if goal<sim.gaps.size()-1:
			var through:=0
			for stage in sim.passed.values():
				if stage>goal: through+=1
			# Some sheep start beyond this crossing. Count the work
			# left here, without crediting the player for those groups.
			if brief: return "%d sheep still to cross" % (sim.sheep.size()-through)
			return "%d/%d through gap %d of %d. Leave room for the turn." % [through,sim.sheep.size(),goal+1,sim.gaps.size()-1]
		return "Take this group to the pen." if brief else "Guide this group into the pen. Check behind both fences for strays."
	if sim.occupancy.size()>0:
		for step in sim.level.tutorial:
			if step.trigger=="win" and step.id=="rescue": return "Circle behind the strays." if brief else step.text
		return "Circle behind the strays." if brief else "Circle wide behind the sheep still outside."
	if spread_out() and sim.passed.is_empty() and not tutorial.has("survey") and sim.ticks>=300 and sim.ticks<630 and not tutorial.has("approach"):
		return "Swipe down on the right for the map." if brief else "Pull down on the right to see the field map. Tap Recenter to come back."
	var nearby:=0.0
	for s in sim.sheep: nearby=maxf(nearby,s.alert)
	if sim.gaps.size()>1 and sim.passed.size()==sim.sheep.size():
		return "Drive them to the pen." if brief else "The flock is through. Circle wide and guide them towards the pen."
	if sim.gaps.size()>1 and not sim.passed.is_empty():
		if brief:
			return "Get behind the strays." if guide.guide_to_gap(sim) else "Take this group to the pen."
		var progress:="%d/%d through the gap. " % [sim.passed.size(),sim.sheep.size()]
		if guide.guide_to_gap(sim): return progress+"Get behind the remaining group."
		return progress+"Guide this group to the pen, then circle back."
	for step in sim.level.tutorial:
		if step.trigger=="win" or tutorial.has(step.trigger): continue
		if step.trigger=="gather" and tutorial.has("drive_group"): continue
		if step.trigger=="look" and sim.path_length>5: continue
		if step.trigger=="release" and nearby<0.65: continue
		if step.trigger=="focus" and sim.path_length>12: continue
		if step.trigger=="bark" and nearby<0.03: continue
		if step.trigger=="nip" and sim.nip_target()==null: continue
		return guide.short_tip(sim.level.id,step) if brief else step.text
	return "Get behind them and run!" if brief else "Get behind the flock and run them to the gate."

func field_goal()->String:
	if sim.practice: return "Practice • No score"
	if sim.gaps.size()>1:
		var gap:int=guide.next_opening(sim)
		if gap<sim.gaps.size()-1:
			return "Through the gap" if sim.gaps.size()==2 else "Through gap %d of %d" % [gap+1,sim.gaps.size()-1]
	return "Bring the sheep into the pen"

func update_hud():
	if not sim: return
	notice.text=profile.warning
	stick.teach_walk=teaching_walk()
	hud.present({"screen":screen,"job_id":sim.level.id,"title":sim.level.title,"jobs":jobs,"crazy":holes(),"dogs":Dogs.ALL,"selected_dog":profile.selected_dog,"practice":sim.practice,"can_practice":entry(index).get("completed",false),"objective":field_goal(),"count":sim.occupancy.size(),"total":sim.sheep.size(),"seconds":sim.clock/60.0,"trial":[] if sim.trouble==null else [sim.trouble.caught,sim.trouble.made],"pace":Pace.read(sim.level.id,sim.clock),"stars":stars,"settings":profile.settings,"hint":hint(true),"can_bark":not sim.bark_wait,"can_nip":not sim.nip_wait and sim.nip_target()!=null})

# Keep the live result playable during a storage outage. Retry from the
# latest profile, never a cached snapshot, and stop on a revision conflict.
func after_write(ok:bool):
	hold_save=0
	save_pending=not ok and not profile.conflict
	if save_pending:
		if retries<RETRY_TICKS.size():
			profile.warning="Progress not saved. Retrying…"
			hold_save=RETRY_TICKS[retries]
			retries+=1
		else:
			profile.warning="Progress not saved. Free some space and try again from Settings."
	else:
		retries=0
	notice.text=profile.warning

func persist():
	after_write(profile.save())

func paint(straight_release:=false):
	if grounding!=null and grounding.visible: grounding.follow(sim,world,false)
	hero.update_pose(sim.dog,height(sim.dog.p)+sim.dog.air,sim.action,sim.action_id,straight_release,pitch_of(sim.dog),sim.dog.air>.08)
	for i in flock.size():
		var s=sim.sheep[i]
		flock[i].update_pose(s,height(s.p)+s.air,"",0,false,pitch_of(s),s.air>.08)

# Nose up on the way up a hump, and down again as she lands.
func pitch_of(a)->float:
	if a.air>0.0: return atan2(a.rise,maxf(a.speed,3.0))*.75
	return atan(world.relief.climb(a.p,a.forward()))

func settle_view():
	orbit_remaining=0.0
	tilt_remaining=0.0
	look_step=0.0
	look_ticks=0
	look_flow=Vector2.ZERO
	follow_rate=0.0
	follow_wait=0

# The view turns by the distance the thumb travels, so three short swipes
# equal one long one and stopping the thumb stops the view. Phones hold back
# a drag until it is clearly not a tap, then report all of it at once. Only
# that first jump is trimmed.
func turn_view():
	var drag:Vector2=stick.delta
	stick.delta=Vector2.ZERO
	var pace:float=profile.settings.sensitivity
	if drag.length()*pace>0.2:
		has_looked=true
		recentering=false
	if recentering:
		var turn:=angle_difference(yaw,target_yaw)
		yaw+=clampf(turn*.18,-.12,.12)
		if absf(turn)<.001:
			yaw=target_yaw
			recentering=false
	var gain:=1.0
	if stick.orbit==-1:
		if look_ticks>0: orbit_remaining=clampf(orbit_remaining,-1.0,1.0)
		look_ticks=0
	elif look_ticks>0 or not drag.is_zero_approx():
		look_ticks+=1
		# The held back part is under 35 pixels. Keep the rest of a quick
		# flick, and all of a pull down to the field map.
		if look_ticks==1 and absf(drag.x)>10.0: drag.x=signf(drag.x)*maxf(10.0,absf(drag.x)-24.0)
		# Height still starts gently, so a tap cannot tip the view.
		gain=lerpf(.12,1.0,smoothstep(0.0,8.0,look_ticks))
	# A sideways swipe always wanders a little. Tilt only once the drag is
	# mostly up or down, so looking around cannot start the field map.
	look_flow=look_flow*.82+drag.abs()
	var tilt:=smoothstep(.42,.70,look_flow.y/maxf(look_flow.x+look_flow.y,.001))
	if drag.x*orbit_remaining<0: orbit_remaining*=.3
	orbit_remaining=clampf(orbit_remaining+drag.x*pace*.0062,-2.6,2.6)
	look_step=lerpf(look_step,clampf(orbit_remaining*.3,-.14,.14),.7)
	if absf(orbit_remaining)<.0015 and absf(look_step)<.0015: look_step=orbit_remaining
	yaw-=look_step
	orbit_remaining-=look_step
	# A quick pull must still reach the field map. Height is smoothed twice
	# below and in camera(), so it needs less easing than a turn.
	tilt_remaining+=drag.y*sqrt(pace)*.003*tilt*maxf(gain,.65)
	var before:=pitch
	pitch=clampf(pitch+tilt_remaining*.25,0.21,1.16)
	tilt_remaining=tilt_remaining*.75 if not is_equal_approx(before,pitch) else 0.0
	follow_dog()

# Turn on the spot and nothing moves. Run off to one side and the view comes
# round behind her, about 40 degrees a second at most. It fades to nothing
# when she runs at the lens, so circling back never spins the view. It waits
# after a swipe, and rests in Focus and on the raised map.
func follow_dog():
	var want:=0.0
	if not profile.settings.follow or stick.orbit!=-1 or recentering or absf(orbit_remaining)>.01:
		follow_wait=45
	elif follow_wait>0: follow_wait-=1
	elif not focus and pitch<.62:
		var off:=angle_difference(yaw,sim.dog.yaw)
		want=sin(off)*smoothstep(.10,.45,absf(off))*.7*smoothstep(2.0,5.0,sim.dog.speed)
	# Let go at once for a thumb. Otherwise ease in and out.
	follow_rate=0.0 if stick.orbit!=-1 else lerpf(follow_rate,want,.06)
	yaw+=follow_rate/60.0

func _physics_process(_dt):
	if hold_save>0:
		hold_save-=1
		if hold_save==0: persist()
	if screen=="title":
		if hud.local_page=="dogs":
			portrait.advance()
			camera()
		elif portrait.visible or portrait.owner_id!=-1:
			portrait.close()
			camera()
			$View.reset_physics_interpolation()
		return
	if screen!="active": return
	if countdown>0:
		countdown-=1
		if not countdown:
			# The preview can finish the last trial before the other farms.
			# Show the ending on earning the last missing job in any order.
			set_screen("summary" if finish_story else "results")
		return
	turn_view()
	var move:=Vector2(int(keys.has(KEY_D) or keys.has(KEY_RIGHT))-int(keys.has(KEY_A) or keys.has(KEY_LEFT)),int(keys.has(KEY_S) or keys.has(KEY_DOWN))-int(keys.has(KEY_W) or keys.has(KEY_UP)))
	if stick.touch!=-1: move=stick.axis
	var running:=sprint or keys.has(KEY_SHIFT)
	var stalking:=focus or keys.has(KEY_CTRL) or keys.has(KEY_SPACE)
	var old_yaw:float=sim.dog.yaw
	var victory:bool=sim.step(move.rotated(-yaw),running,stalking,bark,nip)
	# Follow the actual stick-to-neutral edge, including a long coast
	# after Sprint. A turn, Focus, a collision that stops the dog or an
	# input reset cannot load the next brake. This only affects leg pose.
	var straight:bool=not stalking and absf(angle_difference(old_yaw,sim.dog.yaw))<.0001
	var straight_release:bool=straight and straight_travel and move.is_zero_approx()
	straight_travel=straight and not move.is_zero_approx() and sim.dog.speed>.1
	stick.show_pace(running and not stalking,sim.dog.speed,sim.dog.gait=="sprint")
	bark=false
	nip=false
	if OS.is_debug_build() and sim.practice:
		practice_hold=practice_hold+1 if sim.occupancy.size()==sim.sheep.size() else 0
		if practice_hold==90:
			print("Fields practice held ",sim.level.id," count ",sim.occupancy.size()," ticks ",sim.ticks," dwell ",sim.dwell_ticks," screen ",screen," won ",sim.won)
	observe_tutorial()
	if sim.action!="": sound.cue(sim.action,{"event_id":sim.action_id})
	var bumped:bool=sim.landed!=thumps
	if bumped:
		thumps=sim.landed
		sound.cue("footstep",{"gain":.95,"pitch":.55})
	if not victory and (sim.ticks>=calls.next_tick or sim.action!="" or bumped):
		var call_data:Dictionary=calls.advance(sim.ticks,sim.dog.p,sim.sheep,sim.action!="" or bumped)
		if not call_data.is_empty(): sound.cue("bleat",call_data)
	if sim.dog.air<=0.0: step_distance+=sim.dog.speed/60.0
	if step_distance>clampf(sim.dog.speed*0.22,0.40,1.7):
		step_distance=0.0
		sound.cue("footstep",{"gain":0.20,"pitch":1.0+sin(sim.ticks)*0.08})
	if victory:
		stars=Pace.stars(sim.level.id,sim.clock)
		retries=0
		var first_clear:bool=not entry(index).completed
		after_write(profile.record(sim.level.id,stars))
		refresh_jobs()
		finish_story=index<jobs.size() and (first_clear or index==jobs.size()-1) and jobs.all(func(job): return job.completed)
		clear_inputs()
		sim.action="celebrate"
		sim.action_id+=1
		sound.cue("confirm",{})
		countdown=66
	paint(straight_release)
	camera()
	if feel!=null: feel.tick()
	if sim.ticks%4==0 or sim.action!="" or victory: update_hud()
