extends SceneTree
## A new art-only contract for the three authored Weald routes. The older
## weald_check remains unchanged and continues to report its geometry probes.
var failures:=0
func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
    if not ok: failures+=1
    print("PASS " if ok else "FAIL ",label)
func tri(mm:MultiMesh)->int:
    return int(mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)*mm.visible_instance_count
func run():
    var game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    for id in ["valley_gathering","streamside_drive","hill_and_hollow"]:
        var index:int=game.levels.find_custom(func(level):return level.id==id)
        for job in game.jobs.slice(0,index): game.profile.best[job.id]=1
        game.refresh_jobs()
        game.begin(index)
        await process_frame
        var w=game.world
        var grass=game.feel.meadow
        check(w.weald and grass.valley and grass.green and grass.tracks!=null,id+" pressure sward")
        var b:Rect2=w.bounds.grow(3.)
        var img:Image=grass.ground.get_shader_parameter("pasture_mask").get_image()
        var errors:=0
        for ob in game.sim.level.obstacles:
            var p:=Vector2(ob.p[0],ob.p[1])
            var pixel:=Vector2i((p-b.position)/b.size*Vector2(img.get_size()))
            if img.get_pixelv(pixel).g<.95: errors+=1
        check(errors==0,id+" unplanted rock beds")
        var brook:MeshInstance3D=w.get_node("Brook")
        var minimum:=INF
        var maximum:=-INF
        for p in brook.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            minimum=minf(minimum,p.x-w.bounds.end.x)
            maximum=maxf(maximum,p.x-w.bounds.end.x)
        check(minimum>.35 and maximum<12 and brook.material_override is StandardMaterial3D and brook.material_override.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED,id+" preserved opaque brook outside fence")
        check(w.painted_leaves!=null and w.leaf_base.next_pass==null,id+" one canopy core and one cutout batch")
        w.part_leaves(Vector3(1,2,3),Vector3(4,.4,5),true)
        check(w.painted_leaves.get_shader_parameter("parting") and w.leaf_base.get_shader_parameter("parting"),id+" woodland crown and core part together")
        w.part_leaves(Vector3.ZERO,Vector3.ZERO,false)
        var leaf:=grass.get_node("Tussocks") as MultiMeshInstance3D
        for tier in [1,2]:
            grass.tier(tier)
            var sent:=tri(grass.multimesh)+tri(leaf.multimesh)
            check(sent<=[0,68000,109000][tier],id+" grass triangles "+str(tier)+": "+str(sent))
        grass.tier(1)
        var here:Vector3=game.hero.global_position
        grass.follow(here+Vector3(0,2,4),here)
        var tracks=grass.tracks
        var at:Vector2i=Vector2i((Vector2(here.x,here.z)*tracks.SCALE).round())-tracks.origin
        check(tracks.field.get_pixelv(at).b>.5,id+" Tess presses the sward")
        # Headless's dummy renderer returns identity MultiMesh transforms.
        # Exercise the actual landmark placement method and inspect the source
        # transforms before upload, including rotated roof corners.
        var start:Array=game.sim.level.dog.p
        preload("res://game/art/paddock/weald.gd").new().landmarks(w,Vector2(start[0],start[1]))
        for key in ["walls","roof"]:
            var bad:=0
            for item in w.batches.get(key,[]):
                var box:AABB=item[0]*AABB(Vector3(-.5,-.5,-.5),Vector3.ONE)
                if Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)).intersects(w.bounds): bad+=1
            check(bad==0 and w.batches.get(key,[]).size()>0,id+" "+key+" outside field, errors "+str(bad))
        w.batches.clear()
    game.begin(0)
    await process_frame
    check(not game.world.has_node("Brook") and not game.world.weald and not game.feel.meadow.valley,"back to First Paddock")
    game.queue_free()
    await process_frame
    print("WEALD SWARD failures ",failures)
    quit(1 if failures else 0)
