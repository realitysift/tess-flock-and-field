extends "res://game/core/play_test.gd"
# Test actual shipped job list, synthetic disposable completed profile to reach
# late replay navigation. No authored or fabricated missions.
func settle(n:=8):
	for i in n: await process_frame
func locate(prefix:String)->Button:
	for b in game.hud.root.find_children("*","Button",true,false):
		if b.text.begins_with(prefix): return b
	return null
func click(b:Button):
	if b==null: verify(false,"required menu button missing");return
	var p:=b.get_global_rect().get_center()
	touch(9,p,true)
	touch(9,p,false)
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	var path:="user://qa-map-replay-"+str(Time.get_ticks_usec())+".json"
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.profile=game.Profile.new(path)
	game.refresh_jobs()
	game.begin(0,true)
	await settle()
	click(locate("Choose a job"))
	await settle()
	var locked:=locate("Market Garden")
	verify(locked!=null and locked.disabled,"uncompleted second job disabled")
	click(locked)
	await settle()
	verify(game.screen=="title" and game.index==0,"locked touch cannot jump progression")
	for i in game.levels.size():
		if i<game.levels.size()-1: game.profile.record(game.levels[i].id,3)
	game.refresh_jobs()
	game.begin(0)
	game.command("title")
	await settle()
	click(locate("Choose a job"))
	await settle()
	var scroll:ScrollContainer=game.hud.root.find_children("*","ScrollContainer",true,false)[0]
	var last:=locate("Orchard Rows")
	verify(last!=null and not last.disabled,"last real job available after prerequisite wins")
	var srect:=scroll.get_global_rect()
	print("JOB MAP real viewport=",srect," last=",last.get_global_rect()," scroll_max=",scroll.get_v_scroll_bar().max_value)
	verify(srect.has_point(last.get_global_rect().get_center()),"last shipped job visible in list")
	if srect.has_point(last.get_global_rect().get_center()):
		click(last)
		await settle()
		verify(game.screen=="active" and game.sim.level.id=="orchard_rows","touch selects final available job")
	else:
		verify(false,"touch selects final available job")
	game.command("title")
	await settle()
	click(locate("Choose a job"))
	await settle()
	click(locate("First Paddock"))
	await settle()
	verify(game.screen=="active" and game.sim.level.id=="first_paddock","completed job replay accessible")
	var previous:Dictionary=game.profile.best.duplicate()
	verify(game.profile.record("first_paddock",1),"lower replay score persists safely")
	var loaded:Dictionary=game.Profile.new(path).best
	var same:bool=loaded.size()==previous.size()
	for id in previous:
		same=same and int(loaded.get(id,0))==int(previous[id])
	print("REPLAY prior=",previous," disk=",loaded)
	verify(same,"replay cannot lower best score or relock later jobs")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("MAP REPLAY FAILURES ",failures)
	quit(failures)
