extends "res://game/core/play_test.gd"
# Independent disposable-profile probe. Real touch victory + competing writer;
# synthetic malformed save injection. Never opens a player profile.
func put(path:String,best:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":1,"best":best,"settings":{},"dog":"tess"}))
	f.close()
func clean(path:String):
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var stem:="user://qa-save-integrity-"+str(Time.get_ticks_usec())
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var path:=stem+"-conflict.json"
	game.profile=game.Profile.new(path)
	game.refresh_jobs()
	game.begin(0)
	await process_frame
	await process_frame
	var peer=game.Profile.new(path)
	verify(peer.record("first_paddock",3),"competing writer committed newer result")
	var saved_sha:=FileAccess.get_sha256(path)
	var pad:=Vector2(170,530)
	touch(3,pad,true)
	var off:=Vector2(0,-84*(0.085+0.43*0.915))
	drag(3,pad+off,off)
	for i in 850:
		game._physics_process(1.0/60)
		if game.screen=="results":break
	touch(3,pad,false)
	verify(game.screen=="results" and game.sim.occupancy.size()==6,"real touch victory under stale writer")
	verify(game.profile.conflict and game.profile.warning.contains("Another session"),"victory retains specific conflict guidance")
	for i in 480: game._physics_process(1.0/60)
	verify(not game.save_pending and game.hold_save==0 and FileAccess.get_sha256(path)==saved_sha,"no transient retry or stale overwrite")
	verify(game.Profile.new(path).best.first_paddock==3,"newer result durably retained")
	clean(path)
	for case in ["fractional","noncontiguous"]:
		path=stem+"-"+case+".json"
		var good:={"first_paddock":3}
		var invalid:={"first_paddock":1.5} if case=="fractional" else {"market_garden":2}
		put(path+".bak",good)
		var backup_sha:=FileAccess.get_sha256(path+".bak")
		put(path,invalid)
		game.profile=game.Profile.new(path)
		game.refresh_jobs()
		print("MALFORMED ",case," best=",game.profile.best," warning=",game.profile.warning," unlocked=",game.jobs.map(func(j): return j.unlocked))
		verify(game.profile.best==good,case+" primary rejected in favor of valid backup")
		game.profile.patch({"timer":true})
		var ok:bool=game.profile.save()
		verify(ok,case+" settings persist")
		verify(FileAccess.get_sha256(path+".bak")==backup_sha,case+" healthy backup preserved")
		clean(path)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("SAVE INTEGRITY FAILURES ",failures)
	quit(1 if failures else 0)
