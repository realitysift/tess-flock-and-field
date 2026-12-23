extends "res://game/platform/map_touch_test.gd"
## Touch the actual controls, cross the write debounce and reopen the profile.
## Changes are isolated from play scores and the other tests' campaign file.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	var path:="user://settings-touch-"+str(Time.get_ticks_usec())+".json"
	if FileAccess.file_exists(path): quit(2);return
	game.profile=game.Profile.new(path)
	var defaults:Dictionary=game.profile.settings.duplicate()
	verify(game.profile.record("first_paddock",2),"disposable score fixture")
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=dims
		for origin in ["title","paused"]:
			game.begin(0,origin=="title")
			if origin=="paused": game.command("pause")
			var tick:int=game.sim.ticks
			game.command("settings",{"master":.2,"mute":true,"timer":true,"quality":"low","sensitivity":1.8,"ambience":.15,"sfx":.25,"hints":false})
			for i in 16: await process_frame
			var before:Dictionary=game.Profile.new(path).settings
			verify(before.mute and before.quality=="low" and not before.hints,"custom settings persisted")
			await tap("Settings")
			var back:=find_button("Back")
			if not back: quit(1);return
			var anchor:=back.get_global_rect()
			for choice in ["Cancel","Restore defaults"]:
				var scroll:ScrollContainer=game.hud.root.find_children("*","ScrollContainer",true,false)[0]
				scroll.scroll_vertical=10000
				for i in 5: await process_frame
				verify(anchor==find_button("Back").get_global_rect(),"footer stays pinned")
				verify(scroll.get_global_rect().encloses(find_button("Reset settings").get_global_rect()),"reset reachable")
				await tap("Reset settings")
				await tap(choice)
				for i in 16: await process_frame
				var reloaded=game.Profile.new(path)
				verify(reloaded.settings==(before if choice=="Cancel" else defaults),origin+" "+choice+" settings on disk "+str(dims))
				verify(reloaded.best=={"first_paddock":2} and game.sim.ticks==tick,"progress and simulation unchanged")
			await tap("Back")
			verify(game.screen==origin and game.hud.local_page=="" and game.stick.touch==-1,"origin restored without held input")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	for file in [path,path+".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("SETTINGS TOUCH failures ",failures)
	quit(failures)
