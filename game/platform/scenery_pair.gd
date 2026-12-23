extends "res://game/core/play_test.gd"
## Swap the original and compact scenery meshes in a frozen real scene.
## Include identical material overrides, instance buffers, sun and HUD.
## ABBA with five warm-up frames per block. No Android timing inference.
const Audit=preload("res://tools/art/foliage_check.gd").Audit

func measure(job:int):
	game.begin(job)
	game.profile.settings.quality="balanced"
	game.quality()
	for i in 6: await process_frame
	game.field.process_mode=Node.PROCESS_MODE_DISABLED
	var art:=Audit.new()
	art.build(game.levels[job])
	var pairs:=[]
	for batch in art.get_children():
		if not batch is MultiMeshInstance3D or not art.originals.has(batch.multimesh.mesh): continue
		var active:MultiMesh=game.world.get_node(NodePath(str(batch.name))).multimesh
		var original:Mesh=art.originals[batch.multimesh.mesh]
		verify(active.instance_count==batch.multimesh.instance_count and active.mesh.get_aabb()==original.get_aabb(),"matching batch "+str(batch.name))
		pairs.append([active,original,active.mesh])
	art.free()
	verify(pairs.size()>0,"paired foliage present")
	var rendered:=DisplayServer.get_name()!="headless"
	var frames:=[PackedInt64Array(),PackedInt64Array()]
	var counts:=[0,0]
	var pixels:=PackedByteArray()
	for version in [0,1,1,0]:
		for pair in pairs: pair[0].mesh=pair[1+version]
		if not rendered: continue
		for i in 5: await RenderingServer.frame_post_draw
		var last:=Time.get_ticks_usec()
		for i in 20:
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			frames[version].append(now-last)
			last=now
		counts[version]=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var sample:=root.get_texture().get_image().get_data()
		if pixels.is_empty(): pixels=sample
		print("SCENE_RGBA ",game.sim.level.id," compact ",version," identical ",pixels==sample)
	for pair in pairs: pair[0].mesh=pair[2]
	if not rendered: return
	for i in 2:
		var a:PackedInt64Array=frames[i]
		a.sort()
		print("SCENE_GL ",game.sim.level.id," compact ",i," n ",a.size()," p50_us ",a[19]," p95_us ",a[37]," primitives ",counts[i])

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 4: await process_frame
	var all_open:bool=game.profile.best.size()==game.jobs.size()
	if not all_open and DisplayServer.get_name()!="headless":
		print("FAIL earn the campaign first")
		quit(2)
		return
	await measure(0)
	if all_open: await measure(game.jobs.size()-1)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("SCENERY failures ",failures)
	quit(failures)
