extends "res://game/core/play_test.gd"
## Isolated candidate content appended to the actual shipped 15 jobs.
## Uses an earned disposable 15-job save; no score or simulation state writes.
## Verify title Continue, live HUD guidance and actual touches, retry,
## and read-only cold profile. This is not a full candidate win.
func check_initial(label:String,expected_total:int,expected_passed:int):
	verify(game.screen=="active" and game.index==15,label+" active candidate")
	verify(game.sim.sheep.size()==expected_total and game.sim.passed.size()==expected_passed,label+" seeded guidance")
	verify(game.sim.occupancy.is_empty() and not game.sim.won and game.sim.dwell_ticks==0,label+" no seeded pen")
	verify(game.hud.count_label.text=="0 / %d sheep"%expected_total,label+" actual HUD count")
	var g:int=game.guide.next_opening(game.sim)
	var through:=0
	for stage in game.sim.passed.values():
		if stage>g: through+=1
	var target:="%d/%d through gap %d of %d."%[through,expected_total,g+1,game.sim.gaps.size()-1]
	verify(game.hint().begins_with(target) and game.hud.hint.text==game.hint(),label+" actual staged hint "+game.hint())
func run():
	if "--test-profile" not in OS.get_cmdline_user_args():quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 5: await process_frame
	var expected_total:int=game.levels[-1].sheep.size()
	var expected_passed:=0
	for ewe in game.levels[-1].sheep: expected_passed+=int(ewe.start_stage>0)
	verify(game.profile.best.size()==15 and game.jobs.size()==16 and game.jobs[-1].unlocked,"earned disposable profile unlocks isolated job")
	var before:=FileAccess.get_sha256("user://fields-test.json")
	game.command("play")
	for i in 5: await process_frame
	check_initial("continue",expected_total,expected_passed)
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=dims
		for k in 8: await process_frame
		check_initial(str(dims),expected_total,expected_passed)
		var area:Rect2=game.hud.objective.get_parent().get_parent().get_global_rect()
		verify(area.end.y<=dims.y*.4,"header free reach "+str(dims)+" edge "+str(area.end.y))
		var p:=Vector2(145,dims.y*.4+1)
		touch(5,p,true)
		verify(game.stick.touch==5,"actual upper stick "+str(dims))
		touch(5,p,false)
	root.size=Vector2i(1280,720)
	for k in 8: await process_frame
	var p:=Vector2(170,530)
	var before_pos:Vector2=game.sim.dog.p
	touch(1,p,true)
	drag(1,p+Vector2.UP*40,Vector2.UP*40)
	for k in 60:
		game._physics_process(1.0/60.0)
		await physics_frame
	touch(1,p+Vector2.UP*40,false)
	for k in 22:
		game._physics_process(1.0/60.0)
		await physics_frame
	verify(game.sim.dog.p.distance_to(before_pos)>1.0 and game.stick.touch==-1 and game.hero.pose=="idle","natural movement and release")
	game.command("retry")
	for k in 5: await process_frame
	check_initial("retry",expected_total,expected_passed)
	game.command("title")
	for k in 5: await process_frame
	game.command("play")
	for k in 5: await process_frame
	check_initial("title continue",expected_total,expected_passed)
	verify(FileAccess.get_sha256("user://fields-test.json")==before,"earned profile bytes unchanged")
	print("STAGE HUD ",game.sim.level.id," failures ",failures)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 5: await process_frame
	quit(failures)
