extends "res://game/core/play_test.gd"
## Actual viewport input regression; run only with --test-profile.
## Long rescue text and 160 count are layout fixtures, not shipped gameplay.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var path := "user://coach-test-"+str(Time.get_ticks_usec())+".json"
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.profile=game.Profile.new(path)
	game.refresh_jobs()
	game.begin(0)
	for i in 6: await process_frame
	verify(game.stick.teach_walk and game.hint().contains("gold ring"),"first run walking coach visible")
	for i in 90: game._physics_process(1.0/60)
	verify(game.stick.teach_walk and not game.tutorial.has("move"),"idle time cannot dismiss coach")
	for size in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=size
		var data=game.hud.snapshot.duplicate(true)
		data.settings.timer=true
		data.seconds=365
		data.count=159
		data.total=160
		data.objective="Keep 160 sheep clear of the protected margin and guide them into the far holding pen."
		data.hint="If sheep stall at the crop fence end, circle well around its tip. Approach the strays from behind, then guide them into the pen."
		game.hud.present(data)
		for i in 6: await process_frame
		var left:=Vector2(170,350)
		var right:=Vector2(float(size.x)*0.65,360)
		touch(1,left,true)
		drag(1,left+Vector2(0,-40),Vector2(0,-40))
		touch(2,right,true)
		drag(2,right+Vector2(20,0),Vector2(20,0))
		verify(game.stick.touch==1 and game.stick.orbit==2 and game.stick.axis.length()>0.3,"long hint / timer / count, two owners "+str(size))
		touch(1,left,false)
		verify(game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.stick.orbit==2,"independent joystick release "+str(size))
		touch(2,right,false)
		verify(game.stick.orbit==-1,"camera release "+str(size))
	root.size=Vector2i(1280,720)
	game.begin(0)
	for i in 6: await process_frame
	var left:=Vector2(170,530)
	var offset:=Vector2(0,-40)
	touch(3,left,true)
	drag(3,left+offset,offset)
	for i in 80: game._physics_process(1.0/60)
	verify(game.sim.path_length>1.0 and game.tutorial.has("move") and not game.stick.teach_walk,"real walking dismisses coach")
	game.command("pause")
	verify(game.stick.touch==-1 and game.stick.axis==Vector2.ZERO,"pause clears held input")
	game.hud._go("confirm_title")
	var warning_found:=false
	for label in game.hud.root.find_children("*","Label",true,false):
		if label.text.contains("follow its instructions"): warning_found=true
	verify(warning_found,"leave confirmation does not promise a successful save")
	game.command("resume")
	verify(game.screen=="active" and not game.stick.teach_walk,"resume retains verified tutorial movement")
	game.command("retry")
	verify(game.stick.teach_walk and not game.tutorial.has("move"),"retry resets attempt coach")
	game.command("skip")
	verify(not game.stick.teach_walk and game.hint().is_empty(),"skip is optional and immediate")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	quit(failures)
