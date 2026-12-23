extends "res://tools/art/sole_replay.gd"
## Independent QA extension of lead #99 brake_sweep.gd. Identical actual First Paddock touch replay.
## order 0 simultaneous, 1 Sprint one tick first, 2 stick one tick first.
## 40/84px throw, 24 stop phases each; 36 Sprint-first full-stick restarts.
## Run --headless --fixed-fps 60 -s qa/independent/edge_order_contact.gd -- --test-profile --strict.
## Strict exit counts per-metric failures, not unique cases. Air/jump recorded diagnostically.
var throw_px:=84.0
var edge_order:=0
var trials:=0
var slips:=0
var sinks:=0
var drifts:=0
var unsupported:=0
var longest:=0
var contacts:=0
var jump:=0.0

func restart_case(start:int,delay:int):
	game.begin(0)
	for i in 4: await process_frame
	var view:Camera3D=game.get_node("View")
	view.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rig:Skeleton3D=game.hero.gesture.rig
	var paws:=[]
	for part in ["fl","fr","bl","br"]:
		var foot:=Sole.new(game.hero,rig,part)
		if foot.vertices.is_empty() or foot.joints.has(-1): failures+=1;return
		paws.append(foot)
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var active:=0
	var streak:=0
	var prior:={}
	var peak:=0.0
	var sink:=0.0
	var worst:=0.0
	var air_count:=0
	var flight:=0
	var pairs:=0
	var steps:=0
	var anchors:=[{}, {}, {}, {}]
	await physics_frame
	touch(1,PAD,true)
	drag(1,PAD+Vector2.UP*throw_px,Vector2.UP*throw_px)
	touch(2,sprint,true)
	for t in range(-start,delay+70):
		if t==-1:
			if game.hero.pose!="sprint" or not game.sprint: failures+=1
			if edge_order==1: touch(2,sprint,false)
			if edge_order==2: touch(1,PAD+Vector2.UP*throw_px,false)
		if t==0:
			if edge_order!=1: touch(2,sprint,false)
			if edge_order!=2: touch(1,PAD+Vector2.UP*throw_px,false)
		if delay>0 and t==delay:
			if game.sprint or game.stick.touch!=-1: failures+=1
			touch(1,PAD,true)
			drag(1,PAD+Vector2.UP*throw_px,Vector2.UP*throw_px)
			touch(2,sprint,true)
		game._physics_process(DT)
		if delay>0 and t>=delay and game.sprint and game.hero.pose=="sprint": active+=1
		await physics_frame
		if t< -1: continue
		var low:=INF
		for i in 4:
			var sole:Vector3=paws[i].sample(rig,view)
			if t>=0:
				jump=maxf(jump,absf(sole.x-prior[i]))
			prior[i]=sole.x
			if t<0: continue
			low=minf(low,sole.x)
			if not sole.is_finite(): failures+=1;return
			var pose:Dictionary=paws[i].last
			var planted:Dictionary=anchors[i]
			for vertex in pose:
				var point:Vector3=pose[vertex]
				if absf(point.y)>BAND or sole.x < -BAND:
					planted.erase(vertex)
				elif not planted.has(vertex): planted[vertex]=point
				else:
					var diff:Vector3=point-planted[vertex]
					diff.y=0
					worst=maxf(worst,diff.length())
			peak=maxf(peak,sole.y)
			sink=minf(sink,sole.x)
		streak=streak+1 if t>=0 and low>BAND else 0
		longest=maxi(streak,longest)
		if streak:
			air_count+=1
			unsupported+=1
		if t>=0:steps+=1
		flight=maxi(flight,streak)
	for paw in paws:
		pairs+=paw.contacts
		contacts+=paw.contacts
	print("OBS ",throw_px," ",edge_order," ",start," ",delay," ",steps," ",air_count," ",flight," ",pairs)
	trials+=1
	if delay>0 and active<14: failures+=1
	slips+=int(peak>.040)
	sinks+=int(sink< -BAND)
	drifts+=int(worst>.040)
	print("EDGE throw %d order %d hold %d delay %d step_mm %.3f min_mm %.3f plant_mm %.3f"%[throw_px,edge_order,start,delay,peak*1000,sink*1000,worst*1000])
	touch(1,PAD+Vector2.UP*throw_px,false)
	touch(2,sprint,false)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for amount in [40.,84.]:
		throw_px=amount
		for order in [0,1,2]:
			edge_order=order
			for start in range(40,64):await restart_case(start,0)
	throw_px=84.
	edge_order=1
	for start in [40,45,52,62]:
		for delay in [1,6,12,16,18,20,22,25,30]:await restart_case(start,delay)
	print("CONTACTS ",contacts," air ",unsupported," longest ",longest," jump ",jump*1000)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	await create_timer(.20).timeout
	OS.delay_msec(250)
	game.queue_free()
	for i in 4: await process_frame
	print("RESTART cases ",trials," control failures ",failures," slip ",slips," depth ",sinks," plant ",drifts)
	if trials!=180: failures+=1
	if "--strict" in OS.get_cmdline_user_args(): failures+=slips+sinks+drifts
	quit(failures)
