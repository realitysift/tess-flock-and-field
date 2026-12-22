extends SceneTree
## Inspect generated geometry against the actual collision segments. No unlocks.
# The headless dummy renderer returns identity for MultiMesh instance
# readback. Capture the CPU transforms just before the real batch upload.
class Lighting extends "res://game/core/lighting.gd":
    var inputs:Dictionary={}
    func _flush():
        inputs=batches.duplicate()
        super._flush()

var failed:=0

func check(ok:bool,label:String):
    if not ok: failed+=1
    print("PASS " if ok else "FAIL ",label)

func _initialize():
    run.call_deferred()

func run():
    var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/hedge_bend.json"))
    var world=Lighting.new()
    root.add_child(world)
    world.build(level)
    var light:Vector3=world.sun.global_basis.z
    check(light.dot(Vector3.FORWARD)>.3 and light.dot(Vector3.RIGHT)>.4 and light.y>.5,"sun on muzzle and right flank "+str(light))
    var hedge:MultiMesh=world.get_node("quickset").multimesh
    var verts=hedge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var high:=0.0
    var width:=0.0
    var in_gap:=0
    var ranges:={}
    for i in hedge.instance_count:
        var t:Transform3D=world.inputs.quickset[i][0]
        var centre:=Vector2(t.origin.x,t.origin.z)
        var wall:=-1
        for j in level.fences.size():
            var f=level.fences[j]
            var a:=Vector2(f.a[0],f.a[1])
            var b:=Vector2(f.b[0],f.b[1])
            if centre.distance_to(Geometry2D.get_closest_point_to_segment(centre,a,b))<.001:
                wall=j
                break
        ranges[wall]=true
        for p in verts:
            var v:Vector3=t*p
            high=maxf(high,v.y)
            width=maxf(width,absf((v-t.origin).dot(t.basis.x.normalized())))
            for g in level.gates:
                var start:=Vector2(g.a[0],g.a[1])
                var end:=Vector2(g.b[0],g.b[1])
                var d:=(end-start).normalized()
                var rel:=Vector2(v.x,v.z)-start
                if absf(rel.cross(d))<.4 and rel.dot(d)>0 and rel.dot(d)<start.distance_to(end):
                    in_gap+=1
    check(ranges.size()==4 and ranges.has_all([4,5,6,7]),"only the four bent divider sections "+str(ranges))
    check(in_gap==0 and hedge.instance_count>150,"two clear openings, leaves in gap "+str(in_gap))
    check(high>1 and high<1.25 and width<.21,"hedge height and half width "+str(Vector2(high,width)))
    var copse:MultiMesh=world.get_node("bramble").multimesh
    var ratio:=0.0
    var coverage:={}
    for i in copse.instance_count:
        var t:Transform3D=world.inputs.bramble[i][0]
        var local_max:=0.0
        for p in copse.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            var v:Vector3=t*p
            var closest:=INF
            for ob in level.obstacles:
                closest=minf(closest,Vector2(v.x-ob.p[0],v.z-ob.p[1]).length()/ob.r)
            local_max=maxf(local_max,closest)
        ratio=maxf(ratio,local_max)
        if local_max>.9: coverage[i]=true
    check(ratio<=1.001 and coverage.size()>=12,"bramble radius ratio "+str(ratio)+" outer lobes "+str(coverage.size()))
    var grass:MultiMesh=world.get_node("tuft").multimesh
    var turf=world.get_node("Pasture").material_override
    check(turf.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and turf.albedo_texture.get_image().has_mipmaps(),"mipmapped ground")
    for q in 3:
        world.set_quality(q)
        print("quality ",q," blades ",grass.visible_instance_count*grass.mesh.get_faces().size()/3)
    world.free()
    quit(1 if failed else 0)
