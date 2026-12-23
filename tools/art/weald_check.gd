extends SceneTree
## In-memory art stress fixtures only. Supply Weald JSON paths after --test-profile
## to check real layouts instead. No save writes, unlocks or victory claims.
class Inspect extends "res://game/core/lighting.gd":
    var inputs:Dictionary
    func _flush():
        inputs=batches.duplicate()
        super._flush()

var game
var art:=Inspect.new()
var failures:=0
var views:=0

func _initialize(): run.call_deferred()

func check(ok:bool,label:String):
    print("PASS " if ok else "FAIL ",label)
    if not ok: failures+=1

func fixture(count:int)->Dictionary:
    var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/orchard_rows.json"))
    level.environment="weald"
    level.farm="Weald Valley Farm"
    level.seed=4200+count
    level.id="art_probe_"+str(count)
    level.title="Visual test"
    level.sheep.clear()
    for i in count:
        level.sheep.append({"id":"probe-"+str(i),"p":[-40+(i%10)*1.8,14-(i/10)*2.1],"yaw":0.0})
    for i in level.obstacles.size():
        level.obstacles[i].r=[.75,1.3,1.9,2.6,3.1][i%5]
    return level

func water():
    var brook:MeshInstance3D=art.get_node("Brook")
    var arrays:=brook.mesh.surface_get_arrays(0)
    var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
    var min_x:=INF
    var max_x:=-INF
    var bad:=0
    var shine:=0
    for p in v:
        min_x=minf(min_x,p.x-art.bounds.end.x)
        max_x=maxf(max_x,p.x-art.bounds.end.x)
        if art._height(Vector2(p.x,p.z))!=0: bad+=1
        if is_equal_approx(p.y,.04): shine+=1
    for i in range(0,indices.size(),3):
        var p:=v[indices[i]]
        if (v[indices[i+2]]-p).cross(v[indices[i+1]]-p).y<=0: bad+=1
    check(bad==0 and min_x>.35 and max_x<12 and shine>0 and not brook.material_override.transparency,
        "opaque brook x beyond east fence %.3f to %.3f m, %d triangles, bad %d"%[min_x,max_x,indices.size()/3,bad])
    var ridge:=0.0
    var intrusions:=0
    for p in art.get_node("Pasture").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
        ridge=maxf(ridge,p.y)
        if art.bounds.grow(2).has_point(Vector2(p.x,p.z)) and absf(p.y)>.0001: intrusions+=1
    # Intersect real triangles independently of the generator's height sampler.
    var surface:PackedVector3Array=art.get_node("Pasture").mesh.get_faces()
    var floating:=0
    for item in art.inputs.trunk:
        var t:Transform3D=item[0]
        var a:=t*(Vector3.DOWN*.5)
        var b:=t*(Vector3.UP*.5)
        var hit:=false
        for j in range(0,surface.size(),3):
            if absf(surface[j].x-a.x)>18 or absf(surface[j].z-a.z)>18: continue
            if Geometry3D.segment_intersects_triangle(a,b,surface[j],surface[j+1],surface[j+2])!=null:
                hit=true
                break
        if not hit: floating+=1
    check(floating==0,"trunks missing hillside %d/%d"%[floating,art.inputs.trunk.size()])
    var nearest:=INF
    for key in ["trunk","crown"]:
        var mesh:Mesh=art.get_node(key).multimesh.mesh
        for item in art.inputs[key]:
            var box:AABB=item[0]*mesh.get_aabb()
            var gap:=maxf(maxf(art.bounds.position.x-box.end.x,box.position.x-art.bounds.end.x),
                maxf(art.bounds.position.y-box.end.z,box.position.z-art.bounds.end.y))
            nearest=minf(nearest,gap)
    check(ridge>16 and intrusions==0 and nearest>14,"ridge %.2f m, flat field errors %d, woodland clearance %.2f m"%[ridge,intrusions,nearest])

func outcrops(kind:String="sandstone"):
    if game.sim.stones.is_empty():
        check(not art.has_node(kind),"empty rock set")
        return
    var mm:MultiMesh=art.get_node(kind).multimesh
    var points:PackedVector3Array=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var bad:=0
    var contacts:=0
    var minimum:=1.0
    var maximum:=0.0
    var gap:=INF
    for i in game.sim.stones.size():
        var rock:Vector3=game.sim.stones[i]
        var c:=Vector2(rock.x,rock.y)
        var t:Transform3D=art.inputs[kind][i][0]
        var ring:=PackedVector2Array()
        for p in points:
            var v:Vector3=t*p
            var offset:=Vector2(v.x,v.z)-c
            maximum=maxf(maximum,offset.length()/rock.z)
            if v.y<.002: ring.append(offset)
            if v.y>minf(.72*rock.z,1.16): bad+=1
        var hull:=Geometry2D.convex_hull(ring)
        if hull.size()<24: bad+=1
        for k in hull.size()-1:
            minimum=minf(minimum,Geometry2D.get_closest_point_to_segment(Vector2.ZERO,hull[k],hull[k+1]).length()/rock.z)
        for gate in game.sim.gaps:
            gap=minf(gap,Geometry2D.get_closest_point_to_segment(c,gate[0],gate[1]).distance_to(c)-rock.z)
        for j in 16:
            var d:=Vector2.RIGHT.rotated(TAU*j/16)
            for r in [.29,.40]:
                var q:Vector2=c+d*(rock.z+r)
                if q.distance_to(game.sim.constrained(q,r))>.001: continue
                if q.distance_to(game.sim.constrained(q-d*.045,r))>.001: bad+=1
                contacts+=1
    for item in art.inputs.tuft:
        if art._in_planting_bed(item[0].origin): bad+=1
    check(mm.instance_count==game.sim.stones.size() and minimum>.99 and maximum<1.001 and contacts>0 and gap>.4 and bad==0,
        "rim fraction %.5f–%.5f, %d contacts, gate gap %.2f m, errors %d"%[minimum,maximum,contacts,gap,bad])

func camera_checks():
    var camera:Camera3D=game.get_node("View")
    var errors:=0
    var probes:=[]
    for s in game.sim.stones:
        for radius in [.30,2.0,3.5]:
            probes.append(Vector2(s.x+s.z+radius,s.y))
    for i in 12:
        probes.append(Vector2(art.bounds.end.x-.30,art.bounds.position.y+art.bounds.size.y*(i+.5)/12))
    for gate in game.sim.gaps:
        probes.append((gate[0]+gate[1])*.5)
    for pos in probes:
        var p:Vector2=game.sim.constrained(pos,.29)
        game.sim.dog.p=p
        game.paint()
        for pitch in [.21,.355,.76,1.16]:
            game.pitch=pitch
            for j in 24:
                game.yaw=TAU*j/24
                game.camera(true)
                var eye:=camera.position
                var target:=Vector3(p.x,.35,p.y)
                if camera.is_position_behind(target) or not root.get_visible_rect().has_point(camera.unproject_position(target)): errors+=1
                var dir:=Vector2(eye.x,eye.z)-p
                for s in game.sim.stones:
                    var d:=Vector2(s.x,s.y)-p
                    var disc:float=s.z*s.z-pow(d.cross(dir.normalized()),2)
                    if disc<0: continue
                    var enter:=d.dot(dir.normalized())-sqrt(disc)
                    if enter>0 and enter<dir.length() and lerpf(.35,eye.y,enter/dir.length())<minf(s.z,1.6)*.70:
                        errors+=1
                views+=1
    check(errors==0,"camera views %d, framing or outcrop hits %d"%[probes.size()*96,errors])

func measure():
    for q in 3:
        art.set_quality(q)
        var tris:=0
        var groups:=0
        for node in art.get_children():
            if node is MultiMeshInstance3D:
                var mm:MultiMesh=node.multimesh
                var count:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
                tris+=count*(mm.mesh.get_faces().size()/3)
                groups+=1
        print("quality ",q," instanced triangles ",tris," batches ",groups)

# Optional private stills from the actual game camera in a display-enabled run.
# These are staged compositions. Never advance progression or write a score.
func capture(dest:String):
    for shot in [["ridge",Vector2(-34,24),0,.355],["rock",Vector2(-18,5),0,.355],
                 ["brook",Vector2(42,16),-1.13,.85],["bank",Vector2(42,25),-.51,.48]]:
        game.sim.dog.p=shot[1]
        game.sim.dog.yaw=shot[2]
        game.yaw=shot[2]
        game.pitch=shot[3]
        game.paint()
        game.camera(true)
        game.field.reset_physics_interpolation()
        game.get_node("View").reset_physics_interpolation()
        for i in 4: await RenderingServer.frame_post_draw
        var path:=dest+"/weald-"+str(shot[0])+".png"
        check(root.get_texture().get_image().save_png(path)==OK,"saved "+path)

func run():
    var args:=OS.get_cmdline_user_args()
    if not args.has("--test-profile"): quit(2); return
    var dest:=OS.get_environment("FIELDS_CAPTURE")
    if dest!="" and DisplayServer.get_name()=="headless": quit(2); return
    var paths:=Array(args)
    paths.erase("--test-profile")
    var levels:=[]
    if paths.is_empty():
        for n in [54,62,70]: levels.append(fixture(n))
    else:
        for path in paths: levels.append(JSON.parse_string(FileAccess.get_file_as_string(path)))
    game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.get_node("View").physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    for level in levels:
        if not level is Dictionary or not ("Weald" in level.farm or level.get("environment","")=="weald"):
            push_error("Expected Weald level"); quit(2); return
        game.levels[0]=level
        game.begin(0)
        art.build(level)
        check(game.sim.level.id==level.id and game.flock.size()==level.sheep.size() and game.world.has_node("Brook") and game.world.find_children("*","DirectionalLight3D",true,false).size()==1,"loaded "+level.id+" sheep "+str(game.flock.size()))
        water()
        outcrops()
        camera_checks()
        measure()
        if dest!="" and paths.is_empty() and level.sheep.size()==54:
            await capture(dest)
    art.build(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json")))
    check(not art.has_node("Brook") and not art.has_node("sandstone") and art.bed_cells.is_empty(),"back to Offham")
    art.free()
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(160)  # Allow the dummy audio server to retire the stopped voice.
    game.queue_free()
    for i in 4: await process_frame
    print("WEALD views ",views," failures ",failures)
    quit(1 if failures else 0)
