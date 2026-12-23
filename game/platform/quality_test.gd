extends "res://game/core/play_test.gd"

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	game.command("play")
	game.set_physics_process(false)
	var pos:Vector2=game.sim.dog.p
	var bounds:Rect2=root.get_visible_rect()
	for tier in [0,2,1,2,0,1]:
		var mode:String=["low","balanced","high"][tier]
		game.profile.settings.quality=mode
		game.quality()
		await process_frame
		var sun:DirectionalLight3D=game.world.sun
		verify(sun.shadow_enabled==(tier>0),mode+" shadow")
		verify((sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)==(tier==2),mode+" splits")
		if tier>0: verify(sun.directional_shadow_max_distance==(55 if tier==2 else 24),mode+" distance")
		verify(is_equal_approx(root.mesh_lod_threshold,[2.4,1.5,1.0][tier]),mode+" lod")
		verify(root.scaling_3d_scale>=.5 and root.scaling_3d_scale<=[.751,.901,1.001][tier],mode+" resolution")
		verify(game.sim.dog.p==pos and root.get_visible_rect()==bounds,mode+" field and canvas unchanged")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("QUALITY failures ",failures)
	quit(failures)
