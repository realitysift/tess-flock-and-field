extends "res://game/core/play_test.gd"
## Synthetic geometry checks only. No campaign records or success events.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for name_ in ["valley_gathering","streamside_drive","hill_and_hollow"]:
		var path:String="res://tools/content/fixtures/candidates/"+name_+".json"
		if not FileAccess.file_exists(path): path="res://content/levels/"+name_+".json"
		game.levels.append(null)
		game.levels[-1]=JSON.parse_string(FileAccess.get_file_as_string(path))
		game.jobs.append({"unlocked":true,"title":name_,"id":name_})
		game.begin(game.levels.size()-1)
		game.profile.settings.hints=true
		var sim=game.sim
		var g=game.guide
		var a=sim.sheep[0]
		sim.occupancy[a.id]=true
		print("PARTIAL ",game.hint()," ",sim.level.tutorial.back())
		verify(game.hint()!=sim.level.tutorial.back().text or sim.level.tutorial.back().id=="rescue","no early completion text "+name_)
		sim.occupancy.clear()
		if sim.gaps.size()!=3: continue
		var b=sim.sheep.back()
		sim.dog.p=a.p
		verify(g.next_opening(sim)==0,"begin at first divider")
		var north:=Vector2.UP*.035
		var first:=Vector2(-23,5)
		var second:=Vector2(-18,-8)
		sim.track_passage(a.id,second-north,second+north)
		verify(g.next_opening(sim)==0,"cannot skip first")
		sim.track_passage(a.id,first-north,first+north)
		verify(g.next_opening(sim)==1 and game.hint().begins_with("0/70 through gap 2"),"point to second opening")
		sim.dog.p=b.p
		verify(g.next_opening(sim)==0 and game.hint().begins_with("1/70 through gap 1"),"split flock follows nearby group")
		sim.dog.p=a.p
		sim.track_passage(a.id,second-north,second+north)
		verify(g.next_opening(sim)==2 and game.hint().contains("pen"),"pen once across both")
		sim.occupancy[a.id]=true
		verify(g.next_opening(sim)==0,"skip penned group")
		sim.occupancy.clear()
		sim.track_passage(a.id,second+north,second-north)
		verify(g.next_opening(sim)==1 and game.hint().begins_with("0/70 through gap 2"),"reverse second")
		sim.track_passage(a.id,first+north,first-north)
		verify(g.next_opening(sim)==0 and sim.passed.is_empty(),"reverse first")
		verify(not sim.won and sim.dwell_ticks==0,"guidance independent of score")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("DIVIDER failures ",failures)
	quit(failures)
