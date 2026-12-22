extends SceneTree
func _initialize():
    run.call_deferred()
func run():
    var ok := true
    for id in OS.get_cmdline_user_args():
        var scene = load("res://assets/"+id+".glb").instantiate()
        root.add_child(scene)
        if id=="gate":
            var gate = scene.find_children("*","MeshInstance3D")[0]
            print(id, " ", gate.get_aabb(), " surfaces ",gate.mesh.get_surface_count())
            ok = ok and abs(gate.get_aabb().size.x-4.0)<.1
            scene.free()
            continue
        var rig = scene.find_children("*","Skeleton3D")[0]
        var player = scene.find_children("*","AnimationPlayer")[0]
        var mesh = scene.find_children("*","MeshInstance3D")[0]
        var bounds = mesh.get_aabb()
        print(id, " ", bounds, " bones ",rig.get_bone_count(), " surfaces ",mesh.mesh.get_surface_count()," tris ",mesh.mesh.get_faces().size()/3)
        print(scene.transform,rig.transform,mesh.transform)
        for i in rig.get_bone_count():
            var n = rig.get_bone_name(i)
            if n in ["head","root","muzzle","spine"]:
                print(n,rig.get_bone_global_rest(i).origin)
        for clip in player.get_animation_list():
            var a=player.get_animation(clip)
            print(clip," ",a.length," tracks ",a.get_track_count())
            player.play(clip)
            player.advance(a.length*.35)
            ok = ok and a.length>0 and a.get_track_count()>0
        scene.free()
    quit(0 if ok else 1)
