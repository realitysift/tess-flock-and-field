extends SceneTree
const ROUTES=preload("res://game/sim/routes.gd").ROUTES
const Play=preload("res://game/core/field.tscn")
var game
var pad:=Vector2(170,530)
func _initialize():
	run.call_deferred()

func press(p:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=3
	e.pressed=down
	e.position=p
	root.push_input(e,true)

func click(text:String)->bool:
	for b in game.hud.find_children("*","Button",true,false):
		if b.text==text and b.is_visible_in_tree() and not b.disabled:
			var point:Vector2=b.get_global_rect().get_center()
			press(point,true)
			press(point,false)
			return true
	return false

func test_routes()->Dictionary:
	return ROUTES

func capture_field(label:String):
	var dest:=OS.get_environment("FIELDS_CAPTURE")
	if dest=="": return
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	for i in 3: await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(dest+"/"+label+".png")!=OK:
		push_error("Field capture failed")

# The campaign pauses its input replay here. Compare the same scene at
# all three presets, using real draw completion times on desktop software GL.
# This isolates drawing plus idle work, not end-to-end Android performance.
func measure_view():
	if OS.get_environment("FIELDS_CAPTURE")=="" or DisplayServer.get_name()=="headless": return
	var original:String=game.profile.settings.quality
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	# Use the same geometry, pose and controls as 91cf5dbe. The atlas-only
	# comparison isolates shadow resolution from the reduced colour pass.
	for preset in ["low_reference","low","balanced_reference","atlas_only","balanced","high"]:
		var mode:String=preset.trim_suffix("_reference")
		if mode=="atlas_only": mode="balanced"
		game.profile.settings.quality=mode
		game.quality()
		if preset=="balanced_reference": game.world.shadow_budget(2)
		if preset.ends_with("_reference") or preset=="atlas_only":
			var cap:float=540.0 if mode=="low" else 810.0
			root.scaling_3d_scale=clampf(cap/maxi(root.size.y,1),.5,.75 if mode=="low" else .90)
		if game.sim.level.id=="first_paddock" and preset in ["balanced_reference","balanced","low_reference","low"]:
			await capture_field("budget-"+preset.replace("_","-"))
		for i in 5: await RenderingServer.frame_post_draw
		var times:=PackedInt64Array()
		var last:=Time.get_ticks_usec()
		for i in 30:
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			times.append(now-last)
			last=now
		times.sort()
		print("VIEW_GL ",game.sim.level.id," tick ",game.sim.ticks," ",preset," n 30 p50_us ",times[14]," p95_us ",times[28]," draw_calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," scale ",root.scaling_3d_scale," atlas ",game.world.atlas_size if game.world.sun.shadow_enabled else 0)
	game.profile.settings.quality=original
	game.quality()

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	for ext in ["",".bak",".tmp"]:
		var p:String="user://fields-test.json"+ext
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	game=Play.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var completed:=0
	var routes:=test_routes()
	for id in routes:
		for i in 4: await process_frame
		if not click("Play / Continue" if completed==0 else "Next job"): break
		for i in 3: await process_frame
		if game.screen!="active" or game.sim.level.id!=id: break
		if id=="hedge_bend": await capture_field("mereworth")
		if id in ["orchard_edge","long_meadow","orchard_rows","the_turning_gate","orchard_sweep","valley_gathering","streamside_drive","hill_and_hollow","downland_drive","chalk_ridge","three_gate_trial","woodland_margin","estate_roundup","golden_hill","marsh_patrol","ditchside_gathering","tess_grand_trial"]: await capture_field(id)
		var saw_rescue:=false
		var saw_settle:=false
		var lane_tick:=0
		press(pad,true)
		for pt in routes[id]:
			var dest:=Vector2(pt[0],pt[1])
			var strength:float=pt[2] if pt.size()>2 else .4
			for i in 1300:
				var delta:Vector2=dest-game.sim.dog.p
				if delta.length()<.23: break
				var e:=InputEventScreenDrag.new()
				e.index=3
				e.position=pad+delta.normalized().rotated(game.yaw)*84*(.085+.915*strength)
				root.push_input(e,true)
				game._physics_process(1.0/60)
				if id=="orchard_rows" and lane_tick==0 and not game.tutorial.has("gather") and game.hint()==game.sim.level.tutorial[1].text:
					lane_tick=game.sim.ticks
					print("Lane guidance while dispersed ",lane_tick)
				if game.sim.ticks==3500 and id=="hedge_bend": await capture_field("hedge-gap")
				if game.sim.ticks==3500 and id=="orchard_rows": await capture_field("lanes")
				if game.sim.ticks==13170 and id=="the_turning_gate": await capture_field("turn")
				if game.sim.ticks==28074 and id=="orchard_sweep": await capture_field("sweep")
				if game.sim.ticks==11181 and id=="valley_gathering": await capture_field("valley")
				if game.sim.ticks==7713 and id=="streamside_drive": await capture_field("stream")
				if game.sim.ticks==11000 and id=="hill_and_hollow": await capture_field("hollow")
				if game.sim.ticks==11600 and id=="downland_drive": await capture_field("downs-pen")
				if game.sim.ticks==17400 and id=="chalk_ridge": await capture_field("ridge-pen")
				if game.sim.ticks==24300 and id=="three_gate_trial": await capture_field("gate-trial")
				if (game.sim.ticks==360 and id=="first_paddock") or (game.sim.ticks==28074 and id=="orchard_sweep") or (game.sim.ticks==22000 and id=="hill_and_hollow") or (game.sim.ticks==24300 and id=="three_gate_trial"):
					await measure_view()
				if game.sim.occupancy.size()>0 and not game.sim.won:
					if game.sim.dwell_ticks>0:
						saw_settle=saw_settle or game.hint()==("Hold back while the flock settles." if game.profile.settings.hints else "")
					else:
						var expected:=""
						if game.profile.settings.hints:
							expected="Circle wide behind the sheep still outside."
							for step in game.sim.level.tutorial:
								if step.id=="rescue" and step.trigger=="win": expected=step.text
						if game.sim.gaps.size()>2 and game.profile.settings.hints:
							saw_rescue=saw_rescue or game.hint().begins_with("Guide this group") or "through gap " in game.hint()
						else: saw_rescue=saw_rescue or game.hint()==expected
				if game.sim.won: break
			if game.sim.won: break
		press(pad,false)
		for i in 70: game._physics_process(1.0/60)
		print("TOUCH ",id," ",game.screen," ",game.sim.occupancy.size()," / ",game.sim.sheep.size()," saved ",game.profile.best)
		if game.screen not in ["results","summary"] or not game.profile.best.has(id): break
		if game.sim.gaps.size()>1 and game.sim.passed.size()!=game.sim.sheep.size():
			push_error("Missed passage "+id+" "+str(game.sim.passed.size()))
			break
		if game.sim.gaps.size()>2:
			for a in game.sim.sheep:
				if game.sim.passed.get(a.id,0)!=game.sim.gaps.size()-1:
					push_error("Missed divider "+a.id)
					quit(1)
					return
		if id=="orchard_rows" and game.profile.settings.hints and not lane_tick:
			push_error("Missing dispersed group cue")
			break
		if not game.tutorial.has("gate") or not game.tutorial.has("win") or not saw_settle or not saw_rescue:
			push_error("Incomplete pen feedback "+id)
			break
		completed+=1
	var saved=game.Profile.new("user://fields-test.json")
	print("CAMPAIGN ",completed," reloaded ",saved.best.size())
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	var inventory:int=game.levels.size()
	game.queue_free()
	for i in 4: await process_frame
	quit(0 if completed==routes.size() and completed==inventory and saved.best.size()==completed else 1)
