extends "res://game/core/play_test.gd"
## Project the imported rest mesh through the live camera through a full
## selector rotation. Check menu and caption margins at landscape ratios.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.hud._go("dogs")
	game.portrait.advance()
	var mesh:MeshInstance3D=game.hero.find_children("*","MeshInstance3D",true,false)[0]
	var points:=PackedVector3Array()
	for surface in mesh.mesh.get_surface_count():
		var vertices:PackedVector3Array=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for p in vertices: points.append(mesh.global_transform*p)
	var view:Camera3D=game.get_node("View")
	view.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for dims in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1280,960)]:
		root.size=dims
		for i in 4: await process_frame
		var bounds:=Rect2(Vector2(dims)*Vector2(.74,.5),Vector2.ZERO)
		for step in 36:
			game.portrait.angle=step*TAU/36
			game.camera()
			for pt in points:
				bounds=bounds.expand(view.unproject_position(pt))
		print("FRAMING ",dims," ",points.size()," vertices ",bounds," caption ",game.portrait.get_global_rect())
		verify(bounds.position.x>dims.x*.53 and bounds.end.x<dims.x*.99,"field side clear")
		verify(bounds.position.y>0 and bounds.end.y<dims.y*.84,"caption clear")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	quit(failures)
