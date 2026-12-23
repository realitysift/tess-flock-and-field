extends "res://game/core/play_test.gd"
## Isolated renderer probe. The field is held on its actual opening camera.
## This does not measure playable frame rate or verify progression.
const MODES:=["control","linear","sky","leaves","tufts","shadow","control"]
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
	print("COST ",game.sim.level.id," ",pass_id," ",tag," median_us ",times[15]," p95_us ",times[30]," n ",times.size())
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
	var filtering:=turf.texture_filter
	var dome:MeshInstance3D
	for node in world.get_children():
		if node is MeshInstance3D and node.mesh is SphereMesh and node.mesh.radius==172:
			dome=node
	if dome==null or not world.has_node("tuft"):
		verify(false,"expected sky and grass")
		return
	var flat:=StandardMaterial3D.new()
	flat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color=Color("9ccde3")
	var blade:Material=world.get_node("tuft").material_override
	var plain:StandardMaterial3D=world._paint()
	plain.cull_mode=BaseMaterial3D.CULL_DISABLED
	var crown:StandardMaterial3D=world._paint()
	var originals:={}
	for key in ["crown","hedge","quickset","bramble"]:
		var branch:=world.get_node_or_null(key)
		if branch!=null: originals[branch]=branch.material_override
	verify(not originals.is_empty(),"leaf batches")
	var tick:int=game.sim.ticks
	var view:Transform3D=game.get_node("View").global_transform
	for pass_id in 2:
		var order:=MODES.duplicate()
		if pass_id: order.reverse()
		for tag in order:
			turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if tag=="linear" else filtering
			dome.material_override=flat if tag=="sky" else null
			world.get_node("tuft").material_override=plain if tag=="tufts" else blade
			for branch in originals:
				branch.material_override=crown if tag=="leaves" else originals[branch]
			world.sun.shadow_enabled=tag!="shadow"
			await sample(tag,pass_id)
			verify(game.sim.ticks==tick and game.get_node("View").global_transform==view,"fixed scene "+tag)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	drawn=DisplayServer.get_name()!="headless"
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 5: await process_frame
	for job in [0,11,14]: await field_test(job)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(300)
	game.queue_free()
	for i in 4: await process_frame
	print("RENDER CHECK drawn ",drawn," failures ",failures)
	quit(failures)
