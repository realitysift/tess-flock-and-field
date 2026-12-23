extends "res://game/core/play_test.gd"
## Only touch a new disposable profile. The independent fixture covers a win
## during the fault. These checks cover retry timing, conflicts and backups.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var path:="user://storage-test-"+str(Time.get_ticks_usec())+".json"
	var blocked:=path+".tmp"
	for name in [path,blocked,path+".bak"]:
		if FileAccess.file_exists(name) or DirAccess.dir_exists_absolute(name): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.profile=game.Profile.new(path)
	verify(game.profile.record("first_paddock",2),"initial save")
	if DirAccess.make_dir_absolute(blocked)!=OK: quit(2);return
	game.profile.patch({"timer":true})
	game.persist()
	verify(game.hold_save==60 and game.save_pending and game.notice.text!="","retry scheduled")
	for i in 60: game._physics_process(1.0/60)
	verify(game.hold_save==120,"backoff")
	for i in 500: game._physics_process(1.0/60)
	verify(game.save_pending and game.hold_save==0 and game.retries==3,"bounded retries")
	verify(not game.Profile.new(path).settings.timer,"last good save still readable")
	if DirAccess.remove_absolute(blocked)!=OK: quit(2);return
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	verify(game.Profile.new(path).settings.timer and not game.save_pending and game.notice.text=="","background flush after recovery")
	verify(game.Profile.new(path+".bak").best.first_paddock==2,"backup retained")
	if DirAccess.make_dir_absolute(blocked)!=OK: quit(2);return
	game.persist()
	if DirAccess.remove_absolute(blocked)!=OK: quit(2);return
	var other=game.Profile.new(path)
	verify(other.record("first_paddock",3),"newer writer")
	for i in 65: game._physics_process(1.0/60)
	verify(game.profile.conflict and game.hold_save==0 and not game.save_pending and not game.notice.text.is_empty(),"conflict stops retries")
	verify(game.Profile.new(path).best.first_paddock==3,"no stale overwrite")
	for name in [path,path+".bak"]: DirAccess.remove_absolute(name)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("STORAGE failures ",failures)
	quit(failures)
