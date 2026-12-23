extends SceneTree
## CPU-only stress fixture. A synthetic flock in a real field with
## production steering and manually sampled poses. No game state or save.
const Flock=preload("res://game/sim/flock.gd")
const Actor=preload("res://game/core/actor.gd")
const Model=preload("res://assets/sheep.glb")
const Coats=preload("res://game/art/ewe_coats.gd")
var clips:Dictionary

func measure(count:int)->bool:
	var layout=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	layout.sheep=[]
	layout.dog.p=[0,16]
	layout.obstacles=[]
	var width:=ceili(sqrt(count*1.6))
	var sim:=Flock.new()
	for i in count:
		var x:=(i%width-.5*(width-1))*1.36
		layout.sheep.append({"id":"load-%03d"%i,"p":[x,10-(i/width)*1.36],"yaw":0})
	if not sim.setup(layout): return false
	sim.practice=true
	var bodies:=[]
	var moving:={}
	var costs:=PackedInt64Array()
	var poses:=PackedInt64Array()
	var total:=PackedInt64Array()
	var begin:=Time.get_ticks_usec()
	for ewe in sim.sheep:
		var a:=Actor.new()
		root.add_child(a)
		a.bind(Model,clips,0)
		a.phase=Coats.apply(a.get_child(0),ewe.id)
		a.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rig:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
		bodies.append([a,rig,rig.find_bone("head")])
	var build:=Time.get_ticks_usec()-begin
	var ok:=true
	for t in 660:
		var axis:=Vector2.UP.rotated(sin(t*.018)*1.1)*(.45 if t<320 else .83)
		var start:=Time.get_ticks_usec()
		if sim.step(axis,t>420,t<150,t==250): ok=false
		var split:=Time.get_ticks_usec()
		for i in count:
			var s=sim.sheep[i]
			var a=bodies[i]
			a[0].update_pose(s,0)
			a[0].player.advance(1.0/60)
			if not a[1].get_bone_global_pose(a[2]).is_finite(): ok=false
			if s.speed>.25: moving[i]=true
		var end:=Time.get_ticks_usec()
		if t>=60:
			costs.append(split-start)
			poses.append(end-split)
			total.append(end-start)
	for a in bodies: a[0].free()
	for samples in [costs,poses,total]: samples.sort()
	print("SYNTHETIC CPU ",count," moved ",moving.size()," setup_us ",build," step ",costs[299],"/",costs[569]," pose ",poses[299],"/",poses[569]," combined p50/p95 us ",total[299],"/",total[569])
	return ok and moving.size()>0 and not sim.won and sim.dwell_ticks==0

func _initialize(): run.call_deferred()

func run():
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	for item in manifest.assets:
		if item.id=="sheep": clips=item.clips
	for count in [6,20,50,80,100,160]:
		if not measure(count): quit(1);return
	quit()
