extends "res://game/core/play_test.gd"
# Isolated disposable-profile filesystem error injection; never use a real user profile.
const PATH:="user://qa-save-failure-only.json"
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var blocked:=PATH+".tmp"
	if FileAccess.file_exists(PATH) or FileAccess.file_exists(blocked) or DirAccess.dir_exists_absolute(blocked) or FileAccess.file_exists(PATH+".bak"):
		print("Disposable fixture already exists; refusing overwrite")
		quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.profile=game.Profile.new(PATH)
	game.refresh_jobs()
	game.begin(0)
	await process_frame
	await process_frame
	verify(DirAccess.make_dir_absolute(blocked)==OK,"fixture temporary save path blocked by directory")
	var pad:=Vector2(170,530)
	touch(3,pad,true)
	var offset:=Vector2(0,-84*(0.085+0.43*0.915))
	drag(3,pad+offset,offset)
	for i in 850:
		game._physics_process(1.0/60)
		if game.screen=="results":break
	touch(3,pad,false)
	verify(game.screen=="results" and game.sim.occupancy.size()==6,"first job physically complete")
	print("SAVE_WARNING ",game.profile.warning," unlocked=",game.jobs[1].unlocked," durable=",FileAccess.file_exists(PATH))
	verify(not game.Profile.new(PATH).best.has("first_paddock") and not game.profile.warning.is_empty(),"failed write is not falsely persisted and warning appears")
	verify(DirAccess.remove_absolute(blocked)==OK,"transient write obstruction removed")
	for i in 120: game._physics_process(1.0/60)
	game.command("next")
	for i in 120: game._physics_process(1.0/60)
	var durable:bool=game.Profile.new(PATH).best.has("first_paddock")
	print("POST_RECOVERY durable=",durable," current_job=",game.sim.level.id," warning=",game.profile.warning)
	verify(durable,"pending result retried after storage recovers and next job starts")
	game.command("settings",{"timer":true})
	for i in 15: game._physics_process(1.0/60)
	verify(game.Profile.new(PATH).best.has("first_paddock"),"settings-triggered save recovers pending result")
	for suffix in ["",".tmp",".bak"]:
		var p:String=PATH+str(suffix)
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("SAVE FAILURE FIXTURE FAILURES ",failures)
	quit(1 if failures else 0)
