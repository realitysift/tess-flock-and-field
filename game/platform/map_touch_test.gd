extends "res://game/core/play_test.gd"
## Uses the existing disposable campaign save. Does not set scores or unlocks.
func find_button(prefix:String)->Button:
	for node in game.hud.root.find_children("*","Button",true,false):
		# Match navigation literally. "Downland Drive" is a job, not the
		# Down control. Only job rows have a changing score / lock suffix.
		if not node.is_visible_in_tree(): continue
		if node.text==prefix or (prefix.ends_with("  •") and node.text.begins_with(prefix)): return node
	return null

func tap(prefix:String):
	var b:=find_button(prefix)
	verify(b!=null,"visible control "+prefix)
	if not b: return
	var centre:=b.get_global_rect().get_center()
	touch(4,centre,true)
	touch(4,centre,false)
	for i in 5: await process_frame

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for dims in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1280,960),Vector2i(960,540)]:
		root.size=dims
		for tick in 6: await process_frame
		await tap("Choose a job")
		var list=game.hud.root.find_children("*","ScrollContainer",true,false)[0]
		var original=game.profile.best.duplicate(true)
		if list.get_v_scroll_bar().max_value>list.get_v_scroll_bar().page:
			var nav:=find_button("Down")
			verify(nav!=null and nav.text=="Down" and not nav.disabled,"scroll control is not a job")
		for tick in 20:
			var down:=find_button("Down")
			if not down or down.disabled: break
			await tap("Down")
		var row:=find_button(game.jobs.back().title+"  •")
		if not row: quit(1);return
		verify(list.get_global_rect().encloses(row.get_global_rect()),"last job reachable "+str(dims))
		verify(row.disabled!=game.jobs.back().unlocked,"access reflects save")
		if row.disabled:
			await tap(row.text)
			verify(game.screen=="title" and game.hud.local_page=="jobs","locked tap inert")
		if screen_dir!="" and dims==Vector2i(1280,720): await capture("map")
		await tap("Back")
		verify(game.hud.local_page=="" and game.profile.best==original,"return without writes")
	await tap("Choose a job")
	if game.jobs.back().unlocked:
		for tick in 20:
			var down:=find_button("Down")
			if not down or down.disabled: break
			await tap("Down")
		await tap(game.jobs.back().title+"  •")
		verify(game.screen=="active" and game.index==game.jobs.size()-1 and game.stick.touch==-1,"final job entered on earned save")
		game.command("title")
		for i in 5: await process_frame
		await tap("Choose a job")
	await tap(game.jobs[0].title+"  •")
	verify(game.screen=="active" and game.index==0 and game.stick.touch==-1,"first job entered without stray input")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("MAP TOUCH failures ",failures)
	quit(failures)
