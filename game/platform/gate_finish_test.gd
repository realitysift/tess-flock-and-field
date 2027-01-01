extends "res://game/core/play_test.gd"
## Drive First Paddock through the touch layer. A fresh press can dismiss
## the victory pose, but releasing the steering finger must not skip it.
const PAD:=Vector2(170,530)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2); return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	game.command("bark")
	game._physics_process(1./60)
	var quiet:float=game.feel.ring_mat.get_shader_parameter("strength")
	verify(quiet<.2 and game.feel.ring.scale.x<2.,"empty bark stays close to Tess")
	touch(7,PAD,true)
	drag(7,PAD+Vector2.UP*84,Vector2.UP*84)
	for i in 60: game._physics_process(1./60)
	game.command("bark")
	game._physics_process(1./60)
	verify(game.feel.ring_mat.get_shader_parameter("strength")>quiet and game.feel.ring.scale.x==game.sim.BARK_RANGE,"nearby flock gets a readable response")
	touch(7,PAD,false)
	for skip in [false,true]:
		game.begin(0)
		for i in 4: await process_frame
		touch(7,PAD,true)
		var pull:=Vector2.UP*84*(.085+.915*.43)
		drag(7,PAD+pull,pull)
		var hopped:={}
		var gap:=INF
		for i in 1100:
			game._physics_process(1./60)
			if game.sim.won: break
			if game.sim.occupancy.is_empty(): continue
			await process_frame
			var h=game.hud
			gap=minf(gap,h.pace_label.get_global_rect().position.x-h.count_label.get_global_rect().end.x)
			for j in game.feel.hops:
				var ewe=game.sim.sheep[j]
				if game.flock[j].position.y>game.height(ewe.p)+ewe.air+.08: hopped[j]=true
		touch(7,PAD,false)
		verify(hopped.size()==6 and gap>=8.,"six visible hops and clear star label")
		verify(game.sim.won and game.countdown>0 and game.screen=="active","release leaves the win in view")
		if not game.sim.won: quit(1); return
		var best:Dictionary=game.profile.best.duplicate()
		if skip:
			var spot:Vector2=game.hud.bark.get_global_rect().get_center()
			touch(8,spot,true)
			touch(8,spot,false)
		else:
			for i in 65: game._physics_process(1./60)
			verify(game.screen=="active" and game.feel.curtain.modulate.a>.99,"camera cut fully covered")
			game._physics_process(1./60)
		verify(game.screen=="results" and game.countdown==0 and not game.bark,"results without leaked input, skip "+str(skip))
		verify(best.has("first_paddock") and best==game.profile.best,"reward recorded before transition")
	# Let the queued result bells finish before shutting down the audio bus.
	await create_timer(1.).timeout
	for bell in game.feel.bells: bell.stop()
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("FINISH failures ",failures)
	quit(1 if failures else 0)
