extends "res://game/core/play_test.gd"
## Dense-field visual regression. Load each authored fixture in an isolated
## test slot. The dog uses ordinary movement input. No campaign writes.
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	var digest:=FileAccess.get_sha256("user://fields-test.json") if FileAccess.file_exists("user://fields-test.json") else ""
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var previous:WeakRef
	var frames:=0
	var toggles:=0
	for id in ["first_paddock","streamside_drive","hill_and_hollow","downland_drive","chalk_ridge","three_gate_trial","first_paddock"]:
		game.levels[0]=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
		game.profile.settings.quality="balanced"
		game.begin(0)
		for i in 3: await process_frame
		if previous!=null and previous.get_ref()!=null: failures+=1
		var dense:bool=game.flock.size()>=70
		var batch=game.flock_shadow
		if (batch!=null)!=dense: failures+=1;break
		if dense:
			previous=weakref(batch)
			if not batch.active or batch.multimesh.instance_count!=7*game.flock.size(): failures+=1
		var pad:=Vector2(170,530)
		touch(3,pad,true)
		drag(3,pad+Vector2.UP*48,Vector2.UP*48)
		for tier in ["balanced","low","balanced","high","balanced","low","high","balanced"]:
			var tick:int=game.sim.ticks
			var p:Vector2=game.sim.dog.p
			game.profile.settings.quality=tier
			game.quality()
			if game.sim.ticks!=tick or game.sim.dog.p!=p or game.stick.touch!=3: failures+=1
			var active:bool=dense and tier=="balanced"
			if dense:
				if batch.active!=active or batch.visible!=active or batch.is_processing()!=active: failures+=1
				for mesh in batch.bodies:
					if not is_equal_approx(mesh.lod_bias,.45 if active else 1.): failures+=1
					if mesh.cast_shadow!=int(not active) or not mesh.is_visible_in_tree(): failures+=1
			if (game.grounding!=null and game.grounding.visible)!=(tier=="low"): failures+=1
			if game.world.sun.shadow_enabled!=(tier!="low"): failures+=1
			for i in 12:
				game._physics_process(1./60)
				await process_frame
				frames+=1
			toggles+=1
		touch(3,pad,false)
		if game.stick.touch!=-1 or game.sim.path_length<1 or game.sim.won: failures+=1
		print("CAST ",id," flock ",game.flock.size()," dense ",dense," failures ",failures)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 5: await process_frame
	var end:=FileAccess.get_sha256("user://fields-test.json") if FileAccess.file_exists("user://fields-test.json") else ""
	if end!=digest: failures+=1
	print("CAST updates ",frames," toggles ",toggles," failures ",failures)
	quit(1 if failures else 0)
