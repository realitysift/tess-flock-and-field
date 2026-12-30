extends SceneTree
const Actor=preload("res://game/core/actor.gd")
const Model=preload("res://assets/tess.glb")
const Flock=preload("res://game/sim/flock.gd")
var failed:=0
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failed+=1
func _initialize(): run.call_deferred()

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var sim=Flock.new()
	sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json")))
	var clips=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets
	var actors:=[]
	for i in 2:
		var actor=Actor.new()
		root.add_child(actor)
		for asset in clips:
			if asset.id=="tess": actor.bind(Model,asset.clips,0.0)
		actors.append(actor)
	var runner=actors[0]
	var reference=actors[1]
	var rig:Skeleton3D=runner.gesture.rig
	var control:Skeleton3D=reference.gesture.rig
	var jaw:=rig.find_bone("jaw")
	var paws:=["paw_fl","paw_fr","paw_bl","paw_br"].map(func(n): return rig.find_bone(n))
	var peak_paw:=0.0
	var peak_jaw:=0.0
	var clipped:=0
	var crouch_tick:=-1
	for i in 125:
		sim.step(Vector2.RIGHT,true,i>=92,i==49)
		var dog=sim.dog
		runner.update_pose(dog,0,sim.action,sim.action_id)
		reference.update_pose(dog,0)
		if i>=92 and dog.gait=="crouch" and crouch_tick<0: crouch_tick=i-92
		if dog.speed>.055 and absf(runner.player.speed_scale*runner.speeds[runner.pose]-dog.speed)>.005: clipped+=1
		await physics_frame
		if i>=49 and i<78:
			for paw in paws:
				peak_paw=maxf(peak_paw,rig.get_bone_global_pose(paw).origin.distance_to(control.get_bone_global_pose(paw).origin))
			peak_jaw=maxf(peak_jaw,rig.get_bone_pose_rotation(jaw).angle_to(control.get_bone_pose_rotation(jaw)))
	check(peak_jaw>.2 and sim.action_id==1,"one bark with jaw difference radians "+str(peak_jaw))
	check(peak_paw<.001,"bark vs silent sprint max four-paw delta metres "+str(peak_paw))
	# About 0.4 s from a gallop to a crouch at 1 g of grip.
	check(clipped==0 and crouch_tick>=0 and crouch_tick<30,"speed matched through sprint to focus, clipped ticks "+str(clipped)+" crouch tick "+str(crouch_tick))
	runner.update_pose(sim.dog,0,"nip",2)
	var neck:=rig.find_bone("neck")
	for i in 12:
		await physics_frame
		runner.update_pose(sim.dog,0,"nip",2)
	check(runner.gesture.elapsed>.18 and rig.get_bone_pose_rotation(neck).angle_to(control.get_bone_pose_rotation(neck))>.22,"nip lowers neck and repeated event cannot restart")
	runner.update_pose(sim.dog,0,"celebrate",3)
	check(runner.pose=="celebrate" and not runner.gesture.clip,"full body victory cancels overlay")
	for actor in actors: actor.queue_free()
	var game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	game.profile.settings.sensitivity=1.0
	for parts in [1,3,6,12]:
		game.yaw=0
		for tick in 90:
			if tick<parts: game.stick.delta.x=360.0/parts
			game._physics_process(1.0/60.0)
		check(absf(game.yaw+2.232)<.001,"orbit yaw "+str(game.yaw)+" from "+str(parts)+" batches")
	game.stick.delta.x=345
	game._physics_process(1.0/60.0)
	game.command("pause")
	var before:float=game.yaw
	game.command("resume")
	for i in 10: game._physics_process(1.0/60.0)
	check(game.yaw==before,"pause cancels remaining camera drag")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("MOTION failures ",failed)
	quit(1 if failed else 0)
