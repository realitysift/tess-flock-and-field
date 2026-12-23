extends "res://game/core/play_test.gd"
## Rehearse the emulator gestures at 1280 by 720 with a completed campaign.
## No placement edits or score writes. This is a desktop input check only.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var path:="user://fields-test.json"
	var digest:=FileAccess.get_sha256(path)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 6: await process_frame
	if game.profile.best.size()!=game.jobs.size(): quit(2);return
	var start:=Vector2(348,242)
	touch(1,start,true)
	touch(1,start,false)
	for i in 12: await process_frame
	verify(game.screen=="active" and game.index==game.jobs.size()-1,"Continue opens "+str(game.jobs.back().id))
	var pad:=Vector2(180,540)
	touch(4,pad,true)
	for i in 180:
		drag(4,pad+Vector2.UP*77*(i+1)/180.0,Vector2.UP*77/180.0)
		await process_frame
	touch(4,pad+Vector2.UP*77,false)
	for i in 20: await process_frame
	verify(game.sim.path_length>1 and game.stick.touch==-1,"last field travel and release")
	var look:=Vector2(805,211)
	touch(2,look,true)
	for i in 60:
		drag(2,look+Vector2.DOWN*355*(i+1)/60.0,Vector2.DOWN*355/60.0)
		await process_frame
	touch(2,look+Vector2.DOWN*355,false)
	for i in 30: await process_frame
	verify(game.guide.show_plan() and game.stick.orbit==-1,"survey visible and orbit released")
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	verify(game.screen=="paused" and not game.sim.won and game.sound.suspended,"paused without a result")
	verify(FileAccess.get_sha256(path)==digest,"unchanged earned scores")
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("LAST FIELD failures ",failures)
	quit(failures)
