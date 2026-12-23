extends "res://game/core/play_test.gd"
## Isolated renderer probe. The field is held on its actual opening camera.
## This does not measure playable frame rate or verify progression.
const MODES:=["control","flock","atlas","vertex","proxy","canopy","control"]
var drawn:=false

func sample(tag:String,pass_id:int):
	var warm:=8 if drawn else 1
	for i in warm:
		if drawn: await RenderingServer.frame_post_draw
		else: await process_frame
	if not drawn: return
	var times:=PackedInt64Array()
	var prev:=Time.get_ticks_usec()
	for i in 32:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		times.append(now-prev)
		prev=now
	times.sort()
	print("COST ",game.sim.level.id," ",pass_id," ",tag," median_us ",times[15]," p95_us ",times[30]," n ",times.size()," triangles ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if pass_id==0 and screen_dir!="":
		var file:String=screen_dir+"/"+game.sim.level.id+"-"+tag+".png"
		if not FileAccess.file_exists(file):
			verify(root.get_texture().get_image().save_png(file)==OK,"capture "+tag)

func field_test(job:int):
	# Disposable render fixture only. No profile or save writes.
	game.jobs[job].unlocked=true
	game.begin(job)
	await process_frame
	var world:Node=game.world
	verify(game.index==job and world.quality==1,"balanced "+game.sim.level.id)
	var turf:BaseMaterial3D=world.get_node("Pasture").material_override
	var bodies:Array[MeshInstance3D]=[]
	for actor in game.flock:
		bodies.append(actor.find_children("*","MeshInstance3D",true,false)[0])
	var leaves:Array[MultiMeshInstance3D]=[]
	for key in ["crown","hedge","quickset","bramble","trunk","timber"]:
		var branch:=world.get_node_or_null(key)
		if branch: leaves.append(branch)
	var original:={}
	for branch in leaves: original[branch]=branch.cast_shadow
	var size:int=world.atlas_size
	var tick:int=game.sim.ticks
	var view:Transform3D=game.get_node("View").global_transform
	var shade:=turf.shading_mode
	var shadow=game.flock_shadow
	for pass_id in 2:
		var order:=MODES.duplicate()
		if pass_id: order.reverse()
		for tag in order:
			for body in bodies: body.lod_bias=.45 if tag=="flock" else 1.
			if drawn: RenderingServer.directional_shadow_atlas_set_size(768 if tag=="atlas" else size,true)
			turf.shading_mode=BaseMaterial3D.SHADING_MODE_PER_VERTEX if tag=="vertex" else shade
			if shadow: shadow.enable(tag!="proxy")
			for branch in leaves:
				branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tag=="canopy" else original[branch]
			await sample(tag,pass_id)
			verify(game.sim.ticks==tick and game.get_node("View").global_transform==view,"fixed scene "+tag)

# Fixed input at 60 simulation ticks per second, one step per draw.
# Measure wall-clock render intervals under movement, not device FPS.
func route(job:int,reference:bool,pass_id:int)->String:
	game.jobs[job].unlocked=true
	game.begin(job)
	await process_frame
	var turf:BaseMaterial3D=game.world.get_node("Pasture").material_override
	verify(game.index==job and game.world.quality==1,"balanced course")
	verify(turf.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,"balanced sampler")
	if reference: turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var label:="reference" if reference else "balanced"
	for i in 10:
		if drawn: await RenderingServer.frame_post_draw
		else: await process_frame
	var pad:=Vector2(170,530)
	var delta:=Vector2.UP*40
	var button:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var times:=PackedInt64Array()
	var trace:=""
	var now:=Time.get_ticks_usec()
	touch(1,pad,true)
	drag(1,pad+delta,delta)
	for frame in 96:
		if frame==12: touch(2,button,true)
		if frame==52:
			drag(1,pad+Vector2.RIGHT*40,Vector2.RIGHT*40-delta)
		if frame==68: touch(2,button,false)
		if frame==80: touch(1,pad+Vector2.RIGHT*40,false)
		game._physics_process(1.0/60)
		if drawn: await RenderingServer.frame_post_draw
		else: await process_frame
		var end:=Time.get_ticks_usec()
		if frame>=8: times.append(end-now)
		now=end
		trace+=str(game.sim.dog.p,game.sim.dog.speed,game.sim.dog.yaw,game.hero.pose)
		if drawn and pass_id==0 and frame in [32,70]:
			var file:String=screen_dir+"/"+game.sim.level.id+"-"+label+"-"+str(frame)+".png"
			verify(root.get_texture().get_image().save_png(file)==OK,"moving capture")
			now=Time.get_ticks_usec()
	verify(game.stick.touch==-1 and not game.sprint and game.sim.path_length>2,"released after running")
	if drawn:
		times.sort()
		print("DRIVE ",game.sim.level.id," ",pass_id," ",label," median_us ",times[43]," p95_us ",times[83]," n ",times.size()," triangles ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	return trace

func moving(job:int):
	var base:=await route(job,true,0)
	verify(base==await route(job,false,0),"outward movement")
	verify(base==await route(job,false,1),"return movement")
	verify(base==await route(job,true,1),"repeat control")

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	drawn=DisplayServer.get_name()!="headless"
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 5: await process_frame
	for job in [0,11,14]:
		if "--drive" in OS.get_cmdline_user_args(): await moving(job)
		else: await field_test(job)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(300)
	game.queue_free()
	for i in 4: await process_frame
	print("RENDER CHECK drawn ",drawn," failures ",failures)
	quit(failures)
