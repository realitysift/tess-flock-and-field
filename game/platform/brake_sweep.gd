extends "res://tools/art/sole_replay.gd"
## Compare each four-paw take through a complete sprint brake, with
## optional restarts. Include time off the floor and successive airborne
## ticks to catch 'success' from simply lifting all four legs.
var trace:="--trace-motion" in OS.get_cmdline_user_args()
var trials:=0
var slips:=0
var sinks:=0
var drifts:=0
var unsupported:=0
var longest:=0
var contacts:=0
var jump:=0.0

func restart_case(start:int,delay:int,travel:=84.0,separation:=0,reverse:=false,gallop:=true,bank:=0,keep_sprint:=false):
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
	var push:=Vector2.UP*travel
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var focus:Vector2=game.hud.action_buttons.crouch.get_global_rect().get_center()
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
	drag(1,PAD+push,push)
	if gallop: touch(2,sprint,true)
	var bent:=push.rotated(deg_to_rad(bank))
	var duration:=85 if bank else (45 if reverse else delay+70)
	for t in range(-start,duration):
		if t==mini(0,separation):
			if game.sprint!=gallop or game.stick.touch!=1: failures+=1
			if gallop and game.hero.pose!="sprint": failures+=1
			if not gallop and (game.hero.pose=="sprint" or game.sim.dog.speed<1.0): failures+=1
		if gallop and not keep_sprint and t==separation: touch(2,sprint,false)
		if t==0 and bank:
			drag(1,PAD+bent,bent-push)
		elif t==0 and reverse:
			drag(1,PAD-push,-2*push)
			touch(3,focus,true)
		elif t==0: touch(1,PAD+push,false)
		if delay>0 and t==delay:
			if game.sprint or game.stick.touch!=-1: failures+=1
			touch(1,PAD,true)
			drag(1,PAD+push,push)
			touch(2,sprint,true)
		game._physics_process(DT)
		if bank and t>=0:
			if game.focus or game.sprint!=keep_sprint or game.stick.touch!=1: failures+=1
		if delay>0 and t>=delay and game.sprint and game.hero.pose=="sprint": active+=1
		await physics_frame
		if trace and t>=-2: print("TRACE ",trials," ",t," ",game.sim.dog.p," ",game.sim.dog.speed," ",game.sim.dog.yaw)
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
	print("OBS ",start," ",delay," ",steps," ",air_count," ",flight," ",pairs)
	trials+=1
	if delay>0 and active<14: failures+=1
	slips+=int(peak>.040)
	sinks+=int(sink< -BAND)
	drifts+=int(worst>.040)
	print("RESTART hold %d delay %d gallop %d step_mm %.3f min_mm %.3f plant_mm %.3f"%[start,delay,active,peak*1000,sink*1000,worst*1000])
	if reverse:
		if game.hero.pose!="crouch" or not game.focus: failures+=1
		touch(3,focus,false)
	if bank:
		touch(1,PAD+bent,false)
	else:
		touch(1,PAD-push if reverse else PAD+push,false)
	touch(2,sprint,false)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	# --orders adds partial throw and staggered finger lifts. Restart
	# after the missed Sprint-first order, including immediate reinput.
	var args:=OS.get_cmdline_user_args()
	var orders:="--orders" in args
	var expected:=180 if orders else 60
	var pivot:="--pivot" in args or "--pivot-gaps" in args or "--pivot-cruise" in args
	var minimum_pairs:=18600 if orders else 6200
	var steer:=("--steer" in args or "--steer-coast" in args)
	if steer:
		# Separate free steering from the existing Focus reversal. Sample
		# the return to steady stride as well as the actual change in yaw.
		expected=192
		minimum_pairs=5000
		for angle in [30,60,90,120,150,180]:
			for side in [1,-1]:
				for pixels in [40.0,84.0]:
					print("TURN ",angle*side," throw ",pixels," held ","--steer" in args)
					for start in range(40,64,3):
						await restart_case(start,0,pixels,0,false,true,side*angle,"--steer" in args)
	elif "--cruise" in args:
		expected=96
		minimum_pairs=9000
		for pixels in [24.0,40.0,64.0,84.0]:
			for start in range(40,64): await restart_case(start,0,pixels,0,false,false)
	elif "--late" in args:
		expected=240
		minimum_pairs=24000
		for gap in [7,10,15,30,60]:
			for pixels in [40.0,84.0]:
				# Always reach gallop before the coast starts.
				for start in range(40,64): await restart_case(start+gap,0,pixels,-gap)
	elif "--pivot-cruise" in args:
		# Once the gallop has fully blended to run or trot, the
		# previous contact must still be valid on reversal.
		expected=192
		minimum_pairs=5800
		for gap in [16,24,35,60]:
			for pixels in [40.0,84.0]:
				for start in range(40,64): await restart_case(start+gap,0,pixels,-gap,true)
	elif "--pivot-gaps" in args:
		expected=432
		minimum_pairs=14400
		for gap in [14,10,7,6,5,3,2,1,0]:
			for pixels in [40.0,84.0]:
				for start in range(40,64): await restart_case(start,0,pixels,-gap,true)
	elif pivot:
		minimum_pairs=800
		expected=24
		for start in range(40,64): await restart_case(start,0,84.0,0,true)
	elif "--coast" in args:
		minimum_pairs=14000
		expected=144
		for gap in [2,3,5]:
			for pixels in [40.0,84.0]:
				for start in range(40,64): await restart_case(start,0,pixels,-gap)
	else:
		if orders:
			for stagger in [-1,0,1]:
				for pixels in [40.0,84.0]:
					for start in range(40,64): await restart_case(start,0,pixels,stagger)
		else:
			for start in range(40,64): await restart_case(start,0)
		for start in [40,45,52,62]:
			for delay in [1,6,12,16,18,20,22,25,30]:
				await restart_case(start,delay,84.0,-1 if orders else 0)
	print("CONTACTS ",contacts," air ",unsupported," longest ",longest," jump ",jump*1000)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	await create_timer(.20).timeout
	OS.delay_msec(250)
	game.queue_free()
	for i in 4: await process_frame
	print("RESTART cases ",trials," control failures ",failures," slip ",slips," depth ",sinks," plant ",drifts)
	if trials!=expected or contacts<minimum_pairs or longest>8: failures+=1
	if jump>(.100 if pivot or steer else .066): failures+=1
	if "--strict" in OS.get_cmdline_user_args(): failures+=slips+sinks+drifts
	quit(failures)
