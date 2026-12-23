extends "res://tools/art/sole_replay.gd"
## Independent field input-only mixed throw transitions, before and after
## an authored trot change. No pose/clock/position injection. Contact
## measured on actual skinned vertices at the flat First Paddock spawn.
## 16 trials, mirrored yaw + eight phases. A stage boundary resets anchor
## distances, so this is additive evidence, not a replacement for long-stop tests.
const MEASURES := [[24.0,0,false],[40.0,0,false],[54.0,20,false],[84.0,20,false],[40.0,20,true],[40.0,-35,true],[40.0,-35,false],[24.0,-35,false],[0.0,0,false]]
var totals:={"cases":0,"step":0,"depth":0,"anchor":0,"air":0,"pairs":0,"worst_step":0.0,"min_depth":0.0,"worst_anchor":0.0,"longest":0}
func trial(id:int,phase_offset:int,side:int):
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
	var boost:=false
	var offset:=Vector2.ZERO
	touch(1,PAD,true)
	await physics_frame
	for stage in MEASURES.size():
		var target:Vector2=Vector2.UP.rotated(deg_to_rad(float(MEASURES[stage][1])*side))*float(MEASURES[stage][0])
		if stage==MEASURES.size()-1:
			touch(1,PAD+offset,false)
		else:
			drag(1,PAD+target,target-offset)
		offset=target
		var should_boost:bool=MEASURES[stage][2]
		if boost!=should_boost:
			touch(2,sprint,should_boost)
			boost=should_boost
		var anchors:=[{}, {}, {}, {}]
		var peak:=0.0
		var sink:=0.0
		var worst:=0.0
		var streak:=0
		var longest:=0
		var before_pairs:=0
		for paw in paws: before_pairs+=paw.contacts
		var gait_counts:={}
		var frames:=48+phase_offset if stage==1 else 48
		for t in frames:
			game._physics_process(DT)
			await physics_frame
			if game.sprint!=boost or game.stick.touch!=(1 if stage!=MEASURES.size()-1 else -1): failures+=1
			var pose:String=game.hero.pose
			gait_counts[pose]=int(gait_counts.get(pose,0))+1
			var low:=INF
			for pi in 4:
				var sole:Vector3=paws[pi].sample(rig,view)
				if not sole.is_finite(): failures+=1;return
				low=minf(low,sole.x)
				sink=minf(sink,sole.x)
				peak=maxf(peak,sole.y)
				for vertex in paws[pi].last:
					var point:Vector3=paws[pi].last[vertex]
					if absf(point.y)>BAND or sole.x< -BAND: anchors[pi].erase(vertex)
					elif not anchors[pi].has(vertex): anchors[pi][vertex]=point
					else:
						var diff:Vector3=point-anchors[pi][vertex]
						diff.y=0
						worst=maxf(worst,diff.length())
			streak=streak+1 if low>BAND else 0
			longest=maxi(streak,longest)
			print("KIN ",id," ",stage," ",t," ",game.sim.dog.p," ",game.sim.dog.speed," ",game.sim.dog.yaw," ",game.hero.pose)
		var pairs:=-before_pairs
		for paw in paws: pairs+=paw.contacts
		totals.cases+=1
		totals.step+=int(peak>.040)
		totals.depth+=int(sink< -BAND)
		totals.anchor+=int(worst>.040)
		totals.air+=int(longest>8)
		totals.pairs+=pairs
		totals.worst_step=maxf(totals.worst_step,peak)
		totals.min_depth=minf(totals.min_depth,sink)
		totals.worst_anchor=maxf(totals.worst_anchor,worst)
		totals.longest=maxi(totals.longest,longest)
		print("STAGE %d %d step_mm %.3f depth_mm %.3f anchor_mm %.3f air %d pairs %d gait %s"%[id,stage,peak*1000,sink*1000,worst*1000,longest,pairs,str(gait_counts)])
	if game.hero.pose!="idle" or game.sim.dog.speed>.01: failures+=1
	touch(2,sprint,false)
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var id:=0
	for side in [-1,1]:
		for phase_offset in [0,3,6,9,12,15,18,21]:
			await trial(id,phase_offset,side)
			id+=1
	print("MIXED ",JSON.stringify(totals)," control_failures ",failures)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	quit(1 if failures or totals.cases!=144 else 0)
