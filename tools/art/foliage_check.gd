extends SceneTree
## Check every emitted triangle corner on each farm, including its normal
## and vertex tint. Count the actual quality-dependent instance prefixes.
class Audit extends "res://game/core/lighting.gd":
    var originals:={}
    var inputs:={}
    func _compact_foliage(source:Array) -> ArrayMesh:
        var old:=ArrayMesh.new()
        old.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source)
        var mesh:=super._compact_foliage(source)
        originals[mesh]=old
        return mesh

    func _flush():
        inputs=batches.duplicate()
        super._flush()

var errors:=0
var checked:=0

func _initialize(): run.call_deferred()

func check(ok:bool,reason:String):
    if not ok:
        errors+=1
        push_error(reason)

func verify(before:Mesh,after:Mesh):
    var a:=before.surface_get_arrays(0)
    var b:=after.surface_get_arrays(0)
    var src:PackedInt32Array=a[Mesh.ARRAY_INDEX]
    var dst:PackedInt32Array=b[Mesh.ARRAY_INDEX]
    var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    var cursor:=0
    check(before.get_aabb()==after.get_aabb(),"bounds")
    check(b[Mesh.ARRAY_VERTEX].size()<v.size() and dst.size()<src.size(),"no saving")
    for k in range(0,src.size(),3):
        var x:=v[src[k]]
        var y:=v[src[k+1]]
        var z:=v[src[k+2]]
        if x==y or x==z or y==z: continue
        if cursor+3>dst.size():
            check(false,"missing face")
            return
        for j in 3:
            for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR]:
                if a[channel]==null and b[channel]==null: continue
                check(a[channel][src[k+j]]==b[channel][dst[cursor]],"corner mismatch "+str(channel))
            cursor+=1
    check(cursor==dst.size(),"unexpected face")
    checked+=cursor

func budget(art:Audit,id:String):
    for q in 3:
        art.set_quality(q)
        var old:=Vector2i.ZERO
        var now:=Vector2i.ZERO
        var casts:=Vector2i.ZERO
        var total:int=art.get_node("Pasture").mesh.get_faces().size()/3
        var groups:=0
        for node in art.get_children():
            if not node is MultiMeshInstance3D: continue
            var mm:MultiMesh=node.multimesh
            var n:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
            var mesh:=mm.mesh
            var tris:=mesh.get_faces().size()/3
            total+=tris*n
            if not art.originals.has(mesh): continue
            groups+=1
            var raw:Mesh=art.originals[mesh]
            var raw_tris:=raw.get_faces().size()/3
            if q==0: verify(raw,mesh)
            check(n>0 and mm.instance_count==art.inputs[node.name].size(),"instance loss")
            old+=Vector2i(raw.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),raw_tris)*n
            now+=Vector2i(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),tris)*n
            if q>0 and node.cast_shadow: casts+=Vector2i(raw_tris,tris)*n
        # The December field is bare on purpose, so it must hold no leaf batches.
        if art.winter: check(groups==0,"leaves in winter")
        else: check(groups>0 and old.y>now.y and old.x>now.x,"empty audit")
        print(id," quality ",q," groups ",groups," foliage vertices/tris ",old," -> ",now,
            " shadow eligible tris ",casts," terrain + all instanced tris ",total+old.y-now.y," -> ",total)

func run():
    var paths:=Array(OS.get_cmdline_user_args())
    if paths.is_empty():
        for file in DirAccess.get_files_at("res://content/levels"):
            if file.ends_with(".json"): paths.append("res://content/levels/"+file)
    if paths.is_empty(): quit(2); return
    for path in paths:
        var data=JSON.parse_string(FileAccess.get_file_as_string(path))
        if not data is Dictionary: quit(2); return
        var art:=Audit.new()
        root.add_child(art)
        art.build(data)
        budget(art,data.id)
        art.free()
    print("FOLIAGE jobs ",paths.size()," matching corners tested ",checked," failures ",errors)
    quit(1 if errors else 0)
