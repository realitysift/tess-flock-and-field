extends SceneTree
## Staged geometry and optics only. No progression, win or player input.
class InspectWorld extends "res://game/core/lighting.gd":
    var inputs:Dictionary
    func _flush():
        inputs=batches.duplicate()
        super._flush()

var failures:=0
var probes:=0
var blocked:=0
var outside:=0
var game
var world:=InspectWorld.new()
var max_ratio:=0.0

func _initialize():
    run.call_deferred()

func check(ok:bool,label:String):
    if not ok: failures+=1
    print("PASS " if ok else "FAIL ",label)

# Use the entire bed radius (also bounds the crown), not the much narrower trunk.
# Report distance to line segments. Posts and rail thickness are additional.
func check_clearance(level:Dictionary):
    var pen:=PackedVector2Array()
    for pt in level.pen: pen.append(Vector2(pt[0],pt[1]))
    var margins:Dictionary={}
    var ok:=true
    for stone in game.sim.stones:
        var c:=Vector2(stone.x,stone.y)
        if Geometry2D.is_point_in_polygon(c,pen): ok=false
        for j in pen.size():
            var q:=Geometry2D.get_closest_point_to_segment(c,pen[j],pen[j-1])
            margins["pen outline"]=minf(margins.get("pen outline",INF),c.distance_to(q)-stone.z)
        for seg in level.fences+level.gates:
            var a:=Vector2(seg.a[0],seg.a[1])
            var b:=Vector2(seg.b[0],seg.b[1])
            var mid:=(a+b)*.5
            if not world.bounds.grow(-.01).has_point(mid): continue
            var key:String=seg.get("id","divider")
            if key=="divider":
                var on_pen:=false
                for j in pen.size():
                    if mid.distance_to(Geometry2D.get_closest_point_to_segment(mid,pen[j],pen[j-1]))<.001:
                        on_pen=true
                if on_pen: continue
            var q:=Geometry2D.get_closest_point_to_segment(c,a,b)
            margins[key]=minf(margins.get(key,INF),c.distance_to(q)-stone.z)
    for gap in margins.values(): ok=ok and gap>.8
    check(ok and margins.has("pen_entry"),str(level.id)+" tree rim to segment metres "+str(margins))

func inspect_apples(level:Dictionary):
    check_clearance(level)
    max_ratio=0.0
    var count:int=level.obstacles.size()
    var mm:MultiMesh=world.get_node("apple").multimesh
    var points:PackedVector3Array=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    check(mm.instance_count==count and count>0,str(count)+" collider-aligned trees in one batch")
    var bad:=0
    var min_rim:=1.0
    for i in mm.instance_count:
        var t:Transform3D=world.inputs.apple[i][0]
        var stone:Vector3=game.sim.stones[i]
        var centre:=Vector2(stone.x,stone.y)
        if Vector2(t.origin.x,t.origin.z).distance_to(centre)>.001: bad+=1
        var rim:=PackedVector2Array()
        for p in points:
            var v:=t*p
            var delta:=Vector2(v.x,v.z)-centre
            max_ratio=maxf(max_ratio,delta.length()/stone.z)
            if v.y<.002: rim.append(delta)
            for gate in game.sim.gaps:
                if Geometry2D.get_closest_point_to_segment(Vector2(v.x,v.z),gate[0],gate[1]).distance_to(Vector2(v.x,v.z))<.45:
                    bad+=1
        var hull:=Geometry2D.convex_hull(rim)
        if hull.size()<24: bad+=1
        for k in hull.size()-1:
            min_rim=minf(min_rim,Geometry2D.get_closest_point_to_segment(Vector2.ZERO,hull[k],hull[k+1]).length()/stone.z)
        for j in 12:
            var d:=Vector2.RIGHT.rotated(TAU*j/12)
            for radius in [.29,.4]:
                var stop:Vector2=game.sim.constrained(centre+d*(stone.z+radius-.05),radius)
                if absf(stop.distance_to(centre)-stone.z-radius)>.001: bad+=1
    check(bad==0 and max_ratio<=1.001 and min_rim>.99,"bed radius fraction %.5f to %.5f, contacts and gate errors %d"%[min_rim,max_ratio,bad])
    var tufts_inside:=0
    for tuft in world.inputs.tuft:
        var pos:Vector3=tuft[0].origin
        for stone in game.sim.stones:
            if Vector2(pos.x-stone.x,pos.z-stone.y).length()<stone.z+.179:
                tufts_inside+=1
    check(tufts_inside==0,"tuft roots on planting bed "+str(tufts_inside))
    for q in 3:
        world.set_quality(q)
        check(mm.visible_instance_count in [-1,count],"all markers retained quality "+str(q))

func inspect_meadow(id:String):
    var data=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
    world.build(data)
    var errors:=0
    var verts=world.get_node("quickset").multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    for item in world.inputs.quickset:
        for vertex in verts:
            var p:Vector3=item[0]*vertex
            var xz:=Vector2(p.x,p.z)
            for g in data.gates:
                var a:=Vector2(g.a[0],g.a[1])
                var b:=Vector2(g.b[0],g.b[1])
                var d:=(b-a).normalized()
                var offset:=xz-a
                if absf(offset.cross(d))<.4 and offset.dot(d)>0 and offset.dot(d)<a.distance_to(b):
                    errors+=1
    check(errors==0 and not world.has_node("apple") and world.orchard_rows.is_empty() and world.bed_cells.is_empty(),id+" gate intrusions "+str(errors))

func orbit():
    probes=0
    blocked=0
    outside=0
    var cam:Camera3D=game.get_node("View")
    cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    # Conservative full-height cylinders enclose even the widest leaves.
    for stone in game.sim.stones:
        for gap in [.291,1.4,3.0,4.2]:
            var dog:Vector2=Vector2(stone.x,stone.y)+Vector2.RIGHT*(stone.z+gap)
            game.sim.dog.p=dog
            game.paint()
            for pitch in [.355,.72,1.15]:
                game.pitch=pitch
                for step in 36:
                    game.yaw=TAU*step/36.0
                    game.camera(true)
                    var eye:=cam.position
                    var dir:=Vector2(eye.x,eye.z)-dog
                    var target:=Vector3(dog.x,.35,dog.y)
                    if cam.is_position_behind(target) or not root.get_visible_rect().has_point(cam.unproject_position(target)):
                        outside+=1
                    for s in game.sim.stones:
                        var offset:=Vector2(s.x,s.y)-dog
                        var proj:=offset.dot(dir.normalized())
                        var disc:float=s.z*s.z-pow(offset.cross(dir.normalized()),2)
                        if disc<0 or proj<0: continue
                        var enter:=proj-sqrt(disc)
                        if enter>dir.length(): continue
                        var height:=lerpf(target.y,eye.y,enter/dir.length())
                        if height<1.935:
                            blocked+=1
                    probes+=1
    check(blocked==0 and outside==0,"camera probes %d cylinder hits %d out of frame %d"%[probes,blocked,outside])

func run():
    if "--test-profile" not in OS.get_cmdline_user_args(): quit(2); return
    var dest:=OS.get_environment("FIELDS_CAPTURE")
    if dest!="" and DisplayServer.get_name()=="headless": quit(2); return
    var path:="res://content/levels/orchard_rows.json"
    if not FileAccess.file_exists(path): path="res://tools/content/fixtures/candidates/orchard_rows.json"
    var level=JSON.parse_string(FileAccess.get_file_as_string(path))
    game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.levels[0]=level
    game.begin(0)
    # Optional private diagnostic stills from the game camera. These are
    # staged views, never a campaign result or evidence of input.
    if dest!="":
        for view in [["rows",Vector2(-18,30),.355],["survey",Vector2(-18,30),1.15],["gate",Vector2(23,-13),.45]]:
            game.sim.dog.p=view[1]
            game.pitch=view[2]
            game.paint()
            game.camera(true)
            game.field.reset_physics_interpolation()
            game.get_node("View").reset_physics_interpolation()
            for i in 3: await RenderingServer.frame_post_draw
            check(root.get_texture().get_image().save_png(dest+"/fixture-"+view[0]+".png")==OK,"capture "+view[0])
    root.add_child(world)
    var start:=Time.get_ticks_usec()
    world.build(level)
    print("Orchard world build ms ",(Time.get_ticks_usec()-start)*.001)
    inspect_apples(level)
    orbit()
    # Load staged layouts only in this disposable camera test. Never add
    # them to the campaign, touch the save or trigger a victory.
    for id in ["the_turning_gate","orchard_sweep"]:
        var candidate:="res://content/levels/"+str(id)+".json"
        if not FileAccess.file_exists(candidate):
            candidate="res://tools/content/fixtures/candidates/"+str(id)+".json"
        var data=JSON.parse_string(FileAccess.get_file_as_string(candidate))
        if not data is Dictionary or data.id!=id:
            check(false,"missing "+str(id))
            continue
        game.levels[0]=data
        game.begin(0)
        world.build(data)
        check(game.sim.gaps.size()==2 and game.sim.sheep.size()==data.sheep.size(),str(id)+" layout bound")
        inspect_apples(data)
        orbit()
    for id in ["orchard_edge","long_meadow"]: inspect_meadow(id)
    world.free()
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(140)
    game.queue_free()
    for i in 4: await process_frame
    quit(1 if failures else 0)
