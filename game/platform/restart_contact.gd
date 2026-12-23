extends "res://tools/art/sole_replay.gd"
## First Paddock, full sprint, both fingers up, then sprint again.
## Sample each skinned sole for 38 ticks starting at the second down.
## Unlike pairwise slip, an anchor follows the SAME vertex for as long
## as it is within 5 mm and its paw does not penetrate past that band.
## Use -- --test-profile --strict to enforce all three contact limits.
var trials:=0
var slips:=0
var sinks:=0
var drifts:=0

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
	var observed:=0
	var peak:=0.0
	var sink:=0.0
	var worst:=0.0
	var anchors:=[{}, {}, {}, {}]
	await physics_frame
	touch(1,PAD,true)
	drag(1,PAD+UP,UP)
	touch(2,sprint,true)
	for t in range(-start,delay+38):
		if t==0:
			if game.hero.pose!="sprint" or not game.sprint: failures+=1
			touch(2,sprint,false)
			touch(1,PAD+UP,false)
		if t==delay:
			if game.sprint or game.stick.touch!=-1: failures+=1
			touch(1,PAD,true)
			drag(1,PAD+UP,UP)
			touch(2,sprint,true)
		game._physics_process(DT)
		await physics_frame
		if t< -1: continue
		for i in 4:
			var sole:Vector3=paws[i].sample(rig,view)
			if t<delay: continue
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
		if t>=delay:
			if not game.sprint or game.stick.touch!=1: failures+=1
			observed+=1
			if game.sprint and game.hero.pose=="sprint" and game.sim.dog.speed>5.55: active+=1
	if active<14 or observed!=38: failures+=1
	trials+=1
	slips+=int(peak>.040)
	sinks+=int(sink< -BAND)
	drifts+=int(worst>.040)
	print("RESTART hold %d delay %d gallop %d step_mm %.3f min_mm %.3f plant_mm %.3f"%[start,delay,active,peak*1000,sink*1000,worst*1000])
	touch(1,PAD+UP,false)
	touch(2,sprint,false)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for start in [40,45,52,62]:
		for delay in [1,6,12,16,18,20,22,25,30]:
			await restart_case(start,delay)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	await create_timer(.20).timeout
	OS.delay_msec(250)
	game.queue_free()
	for i in 4: await process_frame
	print("RESTART cases ",trials," control failures ",failures," slip ",slips," depth ",sinks," plant ",drifts)
	if trials!=36: failures+=1
	if "--strict" in OS.get_cmdline_user_args(): failures+=slips+sinks+drifts
	quit(failures)
