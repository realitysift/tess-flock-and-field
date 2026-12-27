extends "res://game/core/play_test.gd"
## Run after campaign_test, using the jobs it actually unlocked.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 4: await process_frame
	if game.profile.best.size()!=game.jobs.size():
		print("FAIL earn the campaign first")
		quit(2)
		return
	var guide=game.guide
	var plan=guide.plan
	var checks:=0
	var errors:=0
	game.profile.settings.hints=true
	for job in game.jobs.size():
		game.begin(job)
		for i in 4: await process_frame
		var sim=game.sim
		var large:bool=job>=3 # the fourth job on, whatever the flock
		verify(not guide.show_plan(),"chase clear "+sim.level.id)
		if sim.level.id=="hedge_bend":
			for i in 310: game._physics_process(1.0/60)
			verify(game.hint().contains("field map"),"survey discoverable while standing back")
		var start:=Vector2(805,211)
		touch(8,start,true)
		drag(8,start+Vector2(0,330),Vector2(0,330))
		for i in 35: game._physics_process(1.0/60)
		touch(8,start+Vector2(0,330),false)
		verify(guide.show_plan()==large,"right thumb survey "+sim.level.id)
		if not large: continue
		verify(game.tutorial.has("survey") and not game.hint().contains("field map"),"actual survey dismisses tip")
		game.profile.settings.hints=false
		verify(not guide.show_plan(),"hidden with hints")
		game.profile.settings.hints=true
		var points:=PackedVector2Array([sim.dog.p])
		for ewe in sim.sheep: points.append(ewe.p)
		for wall in sim.walls: points.append_array(wall)
		for gap in sim.gaps: points.append_array(gap)
		for dims in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,960),Vector2(960,540)]:
			guide.prepare_layout()
			for i in 36:
				var yaw:=TAU*i/36
				if not plan.layout(sim,yaw,dims,guide.reserved):
					errors+=1
					continue
				for box in guide.reserved:
					if box.intersects(plan.area): errors+=1
				for pt in points:
					checks+=1
					if not plan.area.grow(-8).has_point(plan.project(pt)): errors+=1
				var actual:Vector2=plan.project(sim.dog.p+Vector2.UP.rotated(-yaw))-plan.project(sim.dog.p)
				if actual.normalized().distance_to(Vector2.UP)>.001: errors+=1
		if sim.level.id in ["hill_and_hollow","three_gate_trial"] and screen_dir!="":
			game.field.reset_physics_interpolation()
			game.get_node("View").reset_physics_interpolation()
			await capture("hollow-plan" if sim.level.id=="hill_and_hollow" else "trial-plan")
			RenderingServer.render_loop_enabled=true
		game.command("pause")
		verify(not guide.show_plan(),"no overlay when paused")
		game.command("resume")
		game.command("reset_camera")
		for i in 35: game._physics_process(1.0/60)
		verify(not guide.show_plan(),"recenter clears plan")
	verify(checks>30000 and errors==0,"map geometry and stick orientation "+str(checks)+" points, "+str(errors)+" errors")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("SURVEY failures ",failures)
	quit(failures)
