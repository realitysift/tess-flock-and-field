extends SceneTree
## The new sward is presentation only: all three job starts use the same
## authored mask, keep bed and gate geometry, and stay inside a near/far budget.
var failures:=0
func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func tri(mm:MultiMesh)->int:
	var a:=mm.mesh.surface_get_arrays(0)
	return int(a[Mesh.ARRAY_INDEX].size()/3)*mm.visible_instance_count
func run():
	var game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for id in ["orchard_rows","the_turning_gate","orchard_sweep"]:
		var index:int=game.levels.find_custom(func(level):return level.id==id)
		for job in game.jobs.slice(0,index): game.profile.best[job.id]=1
		game.refresh_jobs()
		game.begin(index)
		await process_frame
		var w=game.world
		var grass=game.feel.meadow
		check(w.orchard and grass.orchard and grass.green and grass.tracks!=null,id+" shared pressure sward")
		var img:Image=grass.ground.get_shader_parameter("pasture_mask").get_image()
		var box:Rect2=w.bounds.grow(3.)
		var errors:=0
		for ob in game.sim.level.obstacles:
			var p:=Vector2(ob.p[0],ob.p[1])
			var pixel:=Vector2i((p-box.position)/box.size*Vector2(img.get_size()))
			if img.get_pixelv(pixel).g<.95: errors+=1
		check(errors==0,id+" all orchard beds remain bare")
		var apple:MultiMesh=w.get_node("apple").multimesh
		var a:=apple.mesh.surface_get_arrays(0)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var foliage:=0
		var wood:=0
		var invalid:=0
		for i in verts.size():
			if uv[i].x>.5:
				foliage+=1
				if verts[i].y<.80: invalid+=1
			else: wood+=1
		check(wood>0 and foliage>0 and invalid==0,id+" crown-only tag wood %d foliage %d lower %d"%[wood,foliage,invalid])
		w.part_leaves(Vector3(1,2,3),Vector3(4,.4,5),true)
		check(w.orchard_apple_core.get_shader_parameter("parting") and w.orchard_tree_leaves.get_shader_parameter("parting"),id+" core and painted crown share camera sightline")
		w.part_leaves(Vector3.ZERO,Vector3.ZERO,false)
		check(not w.orchard_apple_core.get_shader_parameter("parting"),id+" parting clears outside play")
		var leaf:=grass.get_node("Tussocks") as MultiMeshInstance3D
		for tier in [1,2]:
			grass.tier(tier)
			var sent:=tri(grass.multimesh)+tri(leaf.multimesh)
			check(sent<=[0,82000,130000][tier],id+" near/far triangles tier %d: %d"%[tier,sent])
		grass.tier(1)
		var here:Vector3=game.hero.global_position
		grass.follow(here+Vector3(0,2,4),here)
		var tracks=grass.tracks
		var at:Vector2i=Vector2i((Vector2(here.x,here.z)*tracks.SCALE).round())-tracks.origin
		check(tracks.field.get_pixelv(at).b>.5,id+" Tess presses the sward")
	game.queue_free()
	await process_frame
	print("ORCHARD SWARD failures ",failures)
	quit(1 if failures else 0)
