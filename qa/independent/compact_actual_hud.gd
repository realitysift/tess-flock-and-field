extends "res://game/core/play_test.gd"
# Check real installed starting objective/hint at 960x540 and a late-stage
# maximum count fixture. Real viewport touch, no player profile changes.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,540)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 5: await process_frame
	verify(game.profile.best.size()==12,"earned disposable profile")
	for j in game.jobs.size():
		game.begin(j)
		for i in 5: await process_frame
		var box:Rect2=game.hud.objective.get_parent().get_parent().get_global_rect()
		var p:=Vector2(145,222)
		touch(5,p,true)
		print("ACTUAL ",game.sim.level.id," header end ",box.end.y," origin ",p," owner ",game.stick.touch," hint ",game.hint())
		verify(game.stick.touch==5,"upper start-band joystick "+game.sim.level.id)
		touch(5,p,false)
	# Synthetic 160-sheep HUD (future fixture, not installed campaign).
	game.hud.present({"screen":"active","objective":"Guide every sheep through the final gate into the pen","count":159,"total":160,"hint":"Give the remaining sheep plenty of space. Move wide around the outside, then walk behind the flock towards the gate.","settings":{"timer":true},"seconds":1234})
	for i in 5: await process_frame
	var box:Rect2=game.hud.objective.get_parent().get_parent().get_global_rect()
	touch(5,Vector2(145,222),true)
	print("SYNTHETIC header end ",box.end.y," owner ",game.stick.touch)
	verify(game.stick.touch==5,"synthetic valid upper start band")
	touch(5,Vector2(145,222),false)
	touch(6,Vector2(145,395),true)
	verify(game.stick.touch==6,"nominal joystick")
	touch(6,Vector2(145,395),false)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 5:await process_frame
	print("COMPACT ACTUAL failures ",failures)
	quit(failures)
