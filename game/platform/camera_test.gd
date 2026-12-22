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
		var xz:=Vector2(pos.x,pos.z)
		if i>0: worst=maxf(worst,last.distance_to(pos))
		last=pos
		check(pos.y>.7 and pos.is_finite(),"eye height")
		for y in [0.0,.8]:
			var projected:=cam.unproject_position(Vector3(p.x,y,p.y))
			check(root.get_visible_rect().has_point(projected),"Tess leaves frame "+str(projected))
		for wall in game.sim.walls:
			var hit=Geometry2D.segment_intersects_segment(p,xz,wall[0],wall[1])
			if hit!=null:
				var h:=lerpf(.63,pos.y,p.distance_to(hit)/p.distance_to(xz))
				check(h>1.42,"rail clipping "+str(h))
		for o in game.sim.stones:
			for j in range(1,21):
				if p.lerp(xz,j*.05).distance_to(Vector2(o.x,o.y))<o.z:
					check(lerpf(.63,pos.y,j*.05)>o.z*1.45,"stone clipping")
		probes+=1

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
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	quit(1 if failures else 0)
