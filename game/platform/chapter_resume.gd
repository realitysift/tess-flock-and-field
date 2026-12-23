extends "res://game/platform/map_touch_test.gd"
## Use a disposable copy of an earlier campaign save. Never set any stars
## or synthesize a win. Check what Continue actually opens after an update.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var file:="user://fields-test.json"
	if not FileAccess.file_exists(file): quit(2);return
	var digest:=FileAccess.get_sha256(file)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 6: await process_frame
	var completed:int=game.profile.best.size()
	if completed==0 or completed>=game.jobs.size(): quit(2);return
	for i in game.jobs.size():
		var j=game.jobs[i]
		verify(j.completed==(i<completed) and j.unlocked==(i<=completed),"previous progression "+j.id)
	await tap("Play / Continue")
	verify(game.screen=="active" and game.index==completed and game.stick.touch==-1,"next unplayed job")
	verify(digest==FileAccess.get_sha256(file),"no save rewrite on resume")
	print("RESTORE ",completed," previous scores, now ",game.sim.level.id," failures ",failures)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	quit(failures)
