extends RefCounted
## Compare shadow geometry alone in the same frozen scene. The real
## controller approaches the flock. No game scores or save edits.
const Batch=preload("res://game/platform/flock_shadow.gd")
var failures:=0

func pair(tree:SceneTree,game,batch,dest:String,label:String):
	var timings:=[PackedInt64Array(),PackedInt64Array()]
	var primitives:=[0,0]
	var draws:=[0,0]
	var frozen:Vector2=game.sim.dog.p
	var tick:int=game.sim.ticks
	var rendered:=DisplayServer.get_name()!="headless"
	for option in [0,1,1,0]:
		batch.enable(option==1)
		if batch.visible!=(option==1) or batch.active!=(option==1): failures+=1
		for part in batch.bodies:
			if part.cast_shadow!=1-option or not part.is_visible_in_tree(): failures+=1
		for i in 6: await tree.process_frame
		if not rendered: continue
		for i in 6: await RenderingServer.frame_post_draw
		var last:=Time.get_ticks_usec()
		for i in 25:
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			timings[option].append(now-last)
			last=now
		primitives[option]=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		draws[option]=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if timings[option].size()==25:
			var snap:=tree.root.get_texture().get_image()
			if snap.save_png(dest+"/"+label+"-"+str(option)+".png")!=OK: failures+=1
		if option==1:
			for idx in [0,batch.rigs.size()-1]:
				var rig:Skeleton3D=batch.rigs[idx]
				var frame:Transform3D=batch.global_transform.affine_inverse()*rig.get_global_transform_interpolated()
				for i in batch.PARTS:
					var expected:Transform3D=frame*rig.get_bone_global_pose(batch.ids[i])*batch.offsets[i]
					var actual:Transform3D=batch.multimesh.get_instance_transform(idx*batch.PARTS+i)
					if actual.origin.distance_to(expected.origin)>.003 or not actual.is_finite(): failures+=1
	if game.sim.dog.p!=frozen or game.sim.ticks!=tick or game.sim.won: failures+=1
	if rendered:
		for i in 2:
			timings[i].sort()
			print("SHADOW_GL ",label," batch ",i," n ",timings[i].size()," p50_us ",timings[i][24]," p95_us ",timings[i][47]," draws ",draws[i]," primitives ",primitives[i])
	else: print("SHADOW headless state only ",label," instances ",batch.multimesh.instance_count)

# Use the same control events as the campaign replay. Keep the scene
# alive and unchanged between the two draws. No spawn or score overrides.
func approach(tree:SceneTree,game,id:String,limit:int):
	var pad:=Vector2(170,530)
	var press:=InputEventScreenTouch.new()
	press.index=3
	press.pressed=true
	press.position=pad
	tree.root.push_input(press,true)
	for point in preload("res://game/sim/routes.gd").ROUTES[id]:
		var target:=Vector2(point[0],point[1])
		var power:float=point[2] if point.size()>2 else .4
		for i in 1300:
			var diff:Vector2=target-game.sim.dog.p
			if diff.length()<.23 or game.sim.won or game.sim.ticks>=limit: break
			var drag:=InputEventScreenDrag.new()
			drag.index=3
			drag.position=pad+diff.normalized().rotated(game.yaw)*84*(.085+.915*power)
			tree.root.push_input(drag,true)
			game._physics_process(1./60)
		if game.sim.ticks>=limit or game.sim.won: break
	press.pressed=false
	tree.root.push_input(press,true)
	print("GATE TEST ",id," tick ",game.sim.ticks," position ",game.sim.dog.p," home ",game.sim.occupancy.size()," path ",game.sim.path_length)
	if game.sim.ticks!=limit or game.sim.won or game.stick.touch!=-1: failures+=1

# Restore normal animation and advance 48 fixed ticks after the paired
# frames. Check both ends of the instance buffer against the interpolated
# skeleton on a real renderer. Headless does not return drawn transforms.
func moving(tree:SceneTree,game,batch):
	game.field.process_mode=Node.PROCESS_MODE_INHERIT
	batch.process_mode=Node.PROCESS_MODE_INHERIT
	game.quality()
	var rendered:=DisplayServer.get_name()!="headless"
	var count:=0
	var start:int=game.sim.ticks
	if not batch.active: failures+=1;return
	game.stick.touch=3
	for i in 48:
		game.stick.axis=Vector2.UP.rotated(.02*i)*.45
		game._physics_process(1./60)
		if not rendered:
			await tree.process_frame
			continue
		await RenderingServer.frame_post_draw
		for idx in [0,batch.rigs.size()-1]:
			var rig:Skeleton3D=batch.rigs[idx]
			var basis:Transform3D=batch.global_transform.affine_inverse()*rig.get_global_transform_interpolated()
			for k in batch.PARTS:
				var expected:Transform3D=basis*rig.get_bone_global_pose(batch.ids[k])*batch.offsets[k]
				var actual:Transform3D=batch.multimesh.get_instance_transform(idx*batch.PARTS+k)
				if actual.origin.distance_to(expected.origin)>.003 or not actual.is_finite(): failures+=1
				count+=1
	game.clear_inputs()
	if game.sim.ticks!=start+48 or game.sim.won or (rendered and count!=672): failures+=1
	print("SHADOW MOVE ",game.sim.level.id," ticks ",game.sim.ticks-start," drawn anchors ",count," failures ",failures)

func run(tree:SceneTree,dest:String,late:=false):
	var game=load("res://game/core/field.tscn").instantiate()
	tree.root.add_child(game)
	game.set_physics_process(false)
	for i in 6: await tree.process_frame
	# Isolated presentation fixtures. The source geometry and spawn positions
	# are the authored jobs. Never unlock or persist a completed profile.
	var gates:={"hill_and_hollow":22000,"three_gate_trial":24300}
	for id in (gates.keys() if late else ["first_paddock","streamside_drive","three_gate_trial"]):
		game.levels[0]=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
		game.profile.settings.quality="balanced"
		game.begin(0)
		var batch=game.flock_shadow
		if game.flock.size()<70:
			batch=Batch.new()
			game.field.add_child(batch)
			if not batch.bind(game.flock): failures+=1;break
		if batch==null or batch.multimesh.instance_count!=game.flock.size()*Batch.PARTS:
			failures+=1
			break
		if late:
			for i in 4: await tree.process_frame
			approach(tree,game,id,gates[id])
		else:
			game.stick.touch=3
			game.stick.axis=Vector2.UP
			for tick in (120 if id=="first_paddock" else 295):
				game._physics_process(1./60)
		game.clear_inputs()
		game.field.reset_physics_interpolation()
		game.get_node("View").reset_physics_interpolation()
		for i in 6: await tree.process_frame
		game.field.process_mode=Node.PROCESS_MODE_DISABLED
		batch.process_mode=Node.PROCESS_MODE_ALWAYS
		var label:String=id+"-late" if late else id
		await pair(tree,game,batch,dest,label)
		if id=="three_gate_trial":
			game.pitch=.97
			game.camera(true)
			game.get_node("View").reset_physics_interpolation()
			await pair(tree,game,batch,dest,label+"-survey")
		if late: await moving(tree,game,batch)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 5: await tree.process_frame
	print("SHADOW PAIR failures ",failures)
	return failures
