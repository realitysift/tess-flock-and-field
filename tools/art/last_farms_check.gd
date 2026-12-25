extends SceneTree
## Estate and Romney Marsh: load every job, audit scenery against the play
## area, time the solver and optionally save real frames. No save writes.
const ROUTES=preload("res://game/sim/routes.gd").ROUTES
const Flock=preload("res://game/sim/flock.gd")
const JOBS:=["woodland_margin","estate_roundup","golden_hill","marsh_patrol","ditchside_gathering","tess_grand_trial"]
var game
var failures:=0
func check(ok:bool,label:String):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func _initialize():
	run.call_deferred()

func shoot(dest:String,label:String,p:Vector2,yaw:float,pitch:float):
	game.sim.dog.p=p
	game.sim.dog.yaw=yaw
	game.yaw=yaw
	game.pitch=pitch
	game.paint()
	game.camera(true)
	game.update_hud()
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	for i in 4: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dest+"/"+label+".png")==OK,"saved "+label)

func pace(id:String):
	# The solver alone, on the recorded drive. Desktop CPU, not a phone.
	var sim=Flock.new()
	sim.setup(game.levels[game.index])
	var times:=PackedInt64Array()
	for pt in ROUTES[id]:
		for i in 1300:
			var delta:Vector2=Vector2(pt[0],pt[1])-sim.dog.p
			if delta.length()<.23 or times.size()>=1800: break
			var from:=Time.get_ticks_usec()
			sim.step(delta.normalized()*(pt[2] if pt.size()>2 else .4))
			times.append(Time.get_ticks_usec()-from)
	times.sort()
	print("SOLVER ",id," sheep ",sim.sheep.size()," p50_us ",times[times.size()/2]," p95_us ",times[int(times.size()*.95)])

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var dest:=OS.get_environment("FIELDS_CAPTURE")
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	check(game.levels.size()==21,"twenty-one jobs")
	for id in JOBS+["three_gate_trial"]:
		for j in game.jobs.size():
			if game.jobs[j].id==id:
				game.jobs[j].unlocked=true
				game.begin(j)
		await process_frame
		check(game.sim.level.id==id and game.flock.size()==game.sim.level.sheep.size(),"loaded "+id)
		pace(id)
		if id not in JOBS: continue
		var world=game.world
		var play:Rect2=world.bounds.grow(-.5)
		var total:int=world.get_node("Pasture").mesh.get_faces().size()/3
		var inside:=0
		for node in world.get_children():
			if not node is MultiMeshInstance3D: continue
			var mm:MultiMesh=node.multimesh
			total+=mm.instance_count*(mm.mesh.get_faces().size()/3)
			# Leaves, walls and roofs in the field must sit on a known solid.
			if node.name not in ["crown","trunk","walls","roof","bramble"]: continue
			for i in mm.instance_count:
				var o:=mm.get_instance_transform(i).origin
				var at:=Vector2(o.x,o.z)
				if not play.has_point(at): continue
				var owned:=false
				for stone in game.sim.stones: owned=owned or at.distance_to(Vector2(stone.x,stone.y))<=stone.z
				if not owned: inside+=1
		# The headless renderer reports identity transforms for every instance.
		if DisplayServer.get_name()!="headless": check(inside==0,"scenery clear of the field "+id)
		print("SCENE ",id," triangles ",total)
		if dest!="" and DisplayServer.get_name()!="headless":
			var spawn:Vector2=game.sim.dog.p
			await shoot(dest,id+"-start",spawn,0.0,.355)
			var gap=game.sim.gaps[0]
			await shoot(dest,id+"-gate",(gap[0]+gap[1])*.5+Vector2(-9 if game.sim.gaps.size()>1 else 0,6.5),-.25,.33)
			var pen=game.sim.gaps[-1]
			await shoot(dest,id+"-pen",(pen[0]+pen[1])*.5+Vector2(0,-9),0.0,.30)
			var ob=game.sim.stones[1]
			await shoot(dest,id+"-solid",Vector2(ob.x,ob.y+ob.z+2.6),.12,.30)
			await shoot(dest,id+"-survey",spawn,.0,1.08)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("LAST FARMS failures ",failures)
	quit(1 if failures else 0)
