extends "res://game/core/play_test.gd"
## Replay the largest shipped rescue hint with the timer and a two-digit count.
## Go through viewport dispatch so an expanding HUD cannot silently steal input.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	var data=game.hud.snapshot.duplicate(true)
	data.total=22
	data.count=19
	data.settings.timer=true
	data.seconds=365
	# Pin the Orchard Edge strings here so pre-promotion branches can reproduce the same layout.
	data.objective="Keep 22 sheep clear of the protected margin and guide them into the far holding pen."
	data.hint="If sheep stall at the crop fence end, circle well around its tip. Approach the strays from behind, then guide them into the pen."
	game.hud.present(data)
	for i in 6: await process_frame
	print("HEADER ",game.hud.root.get_child(0).get_global_rect()," viewport ",game.hud.root.size)
	for point in [Vector2(145,575),Vector2(180,540),Vector2(170,350),Vector2(190,215),Vector2(600,500)]:
		touch(1,point,true)
		drag(1,point+Vector2(0,-45),Vector2(0,-45))
		verify(game.stick.touch==1 and game.stick.axis.length()>.45,"owner "+str(point))
		touch(2,Vector2(830,360),true)
		drag(2,Vector2(850,360),Vector2(20,0))
		verify(game.stick.orbit==2 and game.stick.touch==1 and game.stick.axis.length()>.45,"simultaneous orbit "+str(point))
		touch(1,point,false)
		verify(game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.stick.orbit==2,"independent release "+str(point))
		touch(2,Vector2(850,360),false)
		verify(game.stick.orbit==-1,"orbit release "+str(point))
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	quit(failures)
