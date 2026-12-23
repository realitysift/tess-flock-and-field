extends "res://game/core/play_test.gd"
# Actual nine-job scene, synthetic completed prefix only; headless input events.
func settle(n:=8):
	for i in n: await process_frame
func locate(prefix:String)->Button:
	for b in game.hud.root.find_children("*","Button",true,false):
		if b.text.begins_with(prefix) and b.is_visible_in_tree(): return b
	return null
func tap(b:Button):
	if b==null:
		verify(false,"missing visible menu button")
		return
	var p:=b.get_global_rect().get_center()
	touch(9,p,true)
	touch(9,p,false)
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var path:="user://qa-footer-"+str(Time.get_ticks_usec())+".json"
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.profile=game.Profile.new(path)
	game.refresh_jobs()
	game.begin(0,true)
	await settle()
	verify(game.levels.size()==9,"nine installed real jobs")
	for size in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=size
		game.profile=game.Profile.new(path+str(size.x))
		game.refresh_jobs()
		game.begin(0,true)
		await settle()
		tap(locate("Choose a job"))
		await settle()
		var last:=locate("Orchard Sweep")
		var scroll:ScrollContainer=game.hud.root.find_children("*","ScrollContainer",true,false)[0]
		verify(last!=null and last.disabled,"final locked "+str(size))
		var down:=locate("Down")
		for i in 12:
			if down.disabled: break
			tap(down)
			await settle(2)
		verify(down.disabled and scroll.scroll_vertical>0 and scroll.get_global_rect().has_point(last.get_global_rect().get_center()),"touch footer reaches last locked row "+str(size))
		tap(last)
		await settle()
		verify(game.screen=="title" and game.index==0,"locked late job tap ignored "+str(size))
		tap(locate("Back"))
		await settle()
		for i in game.levels.size()-1: game.profile.record(game.levels[i].id,3)
		game.refresh_jobs()
		game.begin(0,true)
		await settle()
		tap(locate("Choose a job"))
		await settle()
		down=locate("Down")
		for i in 12:
			if down.disabled: break
			tap(down)
			await settle(2)
		last=locate("Orchard Sweep")
		scroll=game.hud.root.find_children("*","ScrollContainer",true,false)[0]
		verify(last!=null and not last.disabled and scroll.get_global_rect().has_point(last.get_global_rect().get_center()),"final ready visible "+str(size))
		tap(last)
		await settle()
		verify(game.screen=="active" and game.sim.level.id=="orchard_sweep","touch launches exact final real job "+str(size))
		game.command("title")
		await settle()
		tap(locate("Choose a job"))
		await settle()
		tap(locate("First Paddock"))
		await settle()
		verify(game.screen=="active" and game.sim.level.id=="first_paddock","touch replay exact first job "+str(size))
		var before:Dictionary=game.profile.best.duplicate()
		verify(game.profile.record("first_paddock",1) and game.Profile.new(path+str(size.x)).best==before,"worse replay persists unchanged bests "+str(size))
		game.command("title")
		await settle()
		for suffix in ["",".tmp",".bak"]:
			var file:String=path+str(size.x)+suffix
			if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	await settle()
	print("MAP FOOTER failures ",failures)
	quit(failures)
