extends "res://game/core/play_test.gd"
## A fresh test profile. Win once through steering, then repeat the same
## physical drive in practice. No profile or animal injection.
const PAD:=Vector2(170,530)
const PROFILE:="user://fields-test.json"
func tap_button(label:String):
	for i in 5: await process_frame
	for b in game.hud.root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.text==label:
			var point:Vector2=b.get_global_rect().get_center()
			verify(root.get_visible_rect().has_point(point),"visible "+label)
			touch(13,point,true)
			touch(13,point,false)
			for i in 4: await process_frame
			return
	verify(false,"missing "+label)

func drive():
	touch(7,PAD,true)
	var pull:=Vector2.UP*84*(.085+.915*.43)
	drag(7,PAD+pull,pull)
	for i in 950:
		game._physics_process(1.0/60)
		if game.sim.occupancy.size()==6: break
	touch(7,PAD,false)
	for i in 200: game._physics_process(1.0/60)
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	for ext in ["",".tmp",".bak"]:
		if FileAccess.file_exists(PROFILE+ext): DirAccess.remove_absolute(PROFILE+ext)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 4: await process_frame
	game.command("practice")
	verify(game.screen=="title" and not game.sim.practice,"title cannot start invalid session")
	game.command("play")
	game.command("pause")
	game.command("practice")
	verify(game.screen=="paused" and not game.sim.practice and not game.hud.snapshot.can_practice,"unfinished job unavailable")
	game.command("resume")
	drive()
	verify(game.screen=="results" and game.hud.snapshot.can_practice and game.profile.best.size()==1,"win grants practice")
	var baseline:=FileAccess.get_file_as_bytes(PROFILE)
	var before:Dictionary=game.profile.best.duplicate()
	await tap_button("Practice this job")
	verify(game.screen=="active" and game.sim.practice and game.sim.ticks==0 and game.hud.snapshot.objective.contains("No score"),"fresh unscored practice")
	drive()
	verify(game.sim.occupancy.size()==6 and game.sim.ticks>600 and game.screen=="active" and not game.sim.won and game.sim.dwell_ticks==0 and not game.countdown,"full physical hold stays active")
	verify(game.hint().contains("exploring"),"holding advice does not promise a win")
	var last:int=game.sim.ticks
	touch(3,PAD,true)
	drag(3,PAD+Vector2.RIGHT*70,Vector2.RIGHT*70)
	for i in 50: game._physics_process(1.0/60)
	game.command("pause")
	verify(game.stick.touch==-1 and game.sim.ticks==last+50 and game.sim.dog.speed>0,"move after hold and clear touch on pause")
	game.command("resume")
	game.command("pause")
	await tap_button("Restart practice")
	await tap_button("Confirm")
	verify(game.sim.practice and game.sim.ticks==0 and game.sim.occupancy.is_empty(),"restart preserves practice")
	game.command("pause")
	await tap_button("Main menu")
	await tap_button("Confirm")
	verify(not game.sim.practice and game.profile.best==before and baseline==FileAccess.get_file_as_bytes(PROFILE),"same save after practice")
	game.command("play")
	verify(game.sim.level.id=="market_garden" and not game.sim.practice and not game.jobs[2].unlocked,"normal continue without additional unlocks")
	# A previous win enables practice from pause on a normal replay.
	game.command("pause")
	game.command("title")
	game.command("select_job","first_paddock")
	verify(not game.sim.practice and game.hud.snapshot.can_practice,"practice entry on completed job only")
	touch(9,PAD,true)
	drag(9,PAD+Vector2.UP*50,Vector2.UP*50)
	for i in 60: game._physics_process(1.0/60)
	touch(9,PAD,false)
	game.command("pause")
	var replay_position:Vector2=game.sim.dog.p
	await tap_button("Practice this job")
	await tap_button("Cancel")
	verify(game.screen=="paused" and not game.sim.practice and game.sim.ticks==60 and game.sim.dog.p==replay_position,"cancel preserves scored replay")
	await tap_button("Practice this job")
	await tap_button("Confirm")
	verify(game.sim.ticks==0 and game.sim.practice and game.screen=="active","confirm starts unscored session")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	verify(game.screen=="paused" and game.sim.practice,"app switch pauses practice")
	game.command("resume")
	verify(game.screen=="active" and game.sim.practice and game.profile.best==before and baseline==FileAccess.get_file_as_bytes(PROFILE),"practice resume remains unscored")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("PRACTICE failures ",failures)
	quit(failures)
