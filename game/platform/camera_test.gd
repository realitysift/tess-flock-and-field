extends SceneTree
var failures:=0
var probes:=0
var worst:=0.0
var game
func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
	if not ok:
		failures+=1
		if failures<6: print("FAIL ",label)

func orbit(p:Vector2):
	# Isolated camera fixture only. No gameplay, score or progression steps.
	game.sim.dog.p=p
	game.paint()
	var cam:Camera3D=game.get_node("View")
	var last:=Vector3.ZERO
	for i in 181:
		game.yaw=TAU*i/180
		game.camera(i==0)
		var pos:=cam.position
		if i>0: worst=maxf(worst,last.distance_to(pos))
		last=pos
		check(pos.y>.7 and pos.is_finite(),"eye height")
		# Fields roll now, so measure from the land and not from zero.
		check(pos.y-game.height(Vector2(pos.x,pos.z))>.2,"eye inside a hill")
		check(tilt(cam)<37.0,"looks at the ground "+str(tilt(cam)))
		for y in [0.0,.8]:
			var projected:=cam.unproject_position(Vector3(p.x,game.height(p)+y,p.y))
			check(root.get_visible_rect().has_point(projected),"Tess leaves frame "+str(projected))
		probes+=1

# How far the view points below the horizon, in degrees.
func tilt(cam:Camera3D)->float:
	return rad_to_deg(asin(cam.global_basis.z.normalized().y))

# Jay, 26 December: near hedges and bushes the view swung down at the grass
# and neither the thumb nor Recenter could bring it back. Press Tess against
# both sides of every rail and every bush in every job, from every direction.
func pressed():
	var cam:Camera3D=game.get_node("View")
	var steepest:=0.0
	var spots:=0
	for j in game.jobs.size():
		game.jobs[j].unlocked=true
		game.begin(j)
		var at:=[]
		for w in game.sim.walls:
			var side:Vector2=(w[1]-w[0]).normalized().orthogonal()*.34
			for u in [.08,.5,.92]:
				at.append(w[0].lerp(w[1],u)+side)
				at.append(w[0].lerp(w[1],u)-side)
		for o in game.sim.stones:
			for a in 4: at.append(Vector2(o.x,o.y)+Vector2.RIGHT.rotated(a*PI*.5)*(o.z+.34))
		for p in at:
			game.sim.dog.p=p
			game.paint()
			spots+=1
			for i in 12:
				game.yaw=TAU*i/12
				game.camera(true)
				steepest=maxf(steepest,tilt(cam))
		# The thumb still tilts, and Recenter always brings the view home.
		game.pitch=1.1
		for i in 60: game.camera()
		var high:=tilt(cam)
		game.command("reset_camera")
		for i in 90: game.camera()
		check(high>40.0 and tilt(cam)<37.0,"Recenter "+game.sim.level.id+" "+str(high)+" to "+str(tilt(cam)))
	print("CAMERA pressed spots ",spots," steepest degrees ",steepest)
	check(steepest<37.0,"steep near a hedge")

# Jay, 27 December: "the camera is very not smooth". Sprint over the rolls in
# every ordinary field and feel for jolts in the height of the lens, in g.
func ride_test():
	var cam:Camera3D=game.get_node("View")
	var hardest:=0.0
	var lowest:=9.0
	for j in game.jobs.size():
		game.begin(j)
		var b:Rect2=game.world.bounds.grow(-3)
		var p:Vector2=game.sim.dog.p
		var way:=Vector2(.78,-.63)
		var seen:=[]
		# Only the land. This path would run straight through the fences.
		game.sim.walls.clear()
		game.sim.stones.clear()
		for i in 600:
			p+=way*7.2/60.0
			if p.x<b.position.x or p.x>b.end.x: way.x=-way.x
			if p.y<b.position.y or p.y>b.end.y: way.y=-way.y
			game.sim.dog.p=p.clamp(b.position,b.end)
			game.hero.position=Vector3(p.x,game.height(p),p.y)
			game.camera(i==0)
			seen.append(cam.position.y)
			lowest=minf(lowest,cam.position.y-game.height(Vector2(cam.position.x,cam.position.z)))
			if i>90: hardest=maxf(hardest,absf(seen[i]-2.0*seen[i-1]+seen[i-2])*3600.0/9.8)
	print("CAMERA ride hardest jolt g ",hardest," lowest lens ",lowest)
	check(hardest<1.6,"jolt over rolling land "+str(hardest))
	check(lowest>.2,"lens in the ground "+str(lowest))

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.get_node("View").physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	game.begin(0)
	for i in 5: await process_frame
	var guide=game.guide
	for dims in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,960)]:
		guide.size=dims
		for x in 11:
			for y in 9:
				guide.prepare_layout()
				for k in 2:
					var point:Vector2=dims*Vector2(x*.1,y*.125)
					var box:Rect2=guide.placement(point,Vector2(132,30),Vector2.UP)
					check(box.has_area(),"pin lost")
					for panel in guide.reserved: check(not box.intersects(panel),"pin under panel")
				check(not guide.labels[0].intersects(guide.labels[1]),"overlap")
	for p in [Vector2(-24.7,22.2),Vector2(3,-9.7),Vector2(3,-10.3),Vector2(0,-10),Vector2(-24,0),Vector2(23.1,2)]:
		orbit(p)
	game.sim.stones.append(Vector3(5,0,3))
	for d in [.30,1.0,2.0,3.1]: orbit(Vector2(2-d,0))
	print("CAMERA probes ",probes," peak 2-degree step metres ",worst," pin pairs 297 failures ",failures)
	check(worst<.48,"abrupt orbit")
	pressed()
	ride_test()
	if failures: print("CAMERA failures ",failures)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	quit(1 if failures else 0)
