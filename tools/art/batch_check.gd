extends SceneTree
## Geometry budget before culling, excludes animals, individual props and shadows.
func _initialize():
    for id in ["first_paddock","hedge_bend","orchard_edge","long_meadow","orchard_rows","the_turning_gate","orchard_sweep"]:
        var path:="res://content/levels/"+str(id)+".json"
        if not FileAccess.file_exists(path): path="res://tools/content/fixtures/candidates/"+str(id)+".json"
        var data=JSON.parse_string(FileAccess.get_file_as_string(path))
        var art=preload("res://game/core/lighting.gd").new()
        art.build(data)
        for q in 3:
            art.set_quality(q)
            var counts:Dictionary={}
            var total:=0
            for group in art.get_children():
                if group is MultiMeshInstance3D:
                    var mm:MultiMesh=group.multimesh
                    var shown:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
                    var faces:=mm.mesh.get_faces().size()/3
                    counts[group.name]=faces*shown
                    total+=faces*shown
            print(id," quality ",q," batches ",counts.size()," instanced triangles ",total," ",counts)
        art.free()
    quit()
