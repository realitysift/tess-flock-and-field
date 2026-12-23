extends "res://tools/art/weald_check.gd"
## Reuse the Weald contact and orbit probes. No level files or saves written.
## Optional real layouts follow --test-profile. Default counts are stress cases.
func fixture(count:int)->Dictionary:
    var l:=super.fixture(count)
    l.environment="north_downs"
    l.farm="North Downs Chalk Farm"
    l.seed=13000+count
    return l

func scenery():
    var terrain:Mesh=art.get_node("Pasture").mesh
    var triangles:=terrain.get_faces()
    var peak:=0.0
    var flat:=true
    for v in triangles:
        peak=maxf(peak,v.y)
        if art.bounds.grow(2).has_point(Vector2(v.x,v.z)) and absf(v.y)>.001: flat=false
    check(flat and peak>14 and triangles.size()/3<=18500,"flat pasture, peak %.2f m, %d triangles"%[peak,triangles.size()/3])
    var clearance:=INF
    var misses:=0
    for kind in ["smock_mill","trunk","hedge"]:
        var group:MultiMeshInstance3D=art.get_node(kind)
        if group.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: misses+=1
        for part in art.inputs[kind]:
            var t:Transform3D=part[0]
            var box:AABB=t*group.multimesh.mesh.get_aabb()
            var x:=maxf(art.bounds.position.x-box.end.x,box.position.x-art.bounds.end.x)
            var z:=maxf(art.bounds.position.y-box.end.z,box.position.z-art.bounds.end.y)
            clearance=minf(clearance,maxf(x,z))
            if kind=="hedge": continue
            var radius:=3.8 if kind=="smock_mill" else 0.0
            var probes:=8 if radius>0 else 1
            for k in probes:
                var q:=t.origin+Vector3.RIGHT.rotated(Vector3.UP,k*TAU/probes)*radius
                if kind=="trunk": q.y=box.position.y
                var hit:=false
                for i in range(0,triangles.size(),3):
                    if Geometry3D.segment_intersects_triangle(q,q+Vector3.UP*1.5,triangles[i],triangles[i+1],triangles[i+2])!=null:
                        hit=true
                        break
                if not hit: misses+=1
    check(misses==0 and clearance>14,"grounding or shadow errors %d, minimum exterior gap %.2f m"%[misses,clearance])

func budget():
    var ground:int=art.get_node("Pasture").mesh.get_faces().size()/3
    for q in 3:
        art.set_quality(q)
        var total:=ground
        var casts:=0
        var groups:=0
        for node in art.get_children():
            if node is MultiMeshInstance3D:
                var mm:MultiMesh=node.multimesh
                var count:=mm.instance_count if mm.visible_instance_count<0 else mm.visible_instance_count
                var n:=count*(mm.mesh.get_faces().size()/3)
                total+=n
                groups+=1
                if q>0 and node.cast_shadow: casts+=n
                if node.name in ["flint","smock_mill","timber"] and count!=mm.instance_count: failures+=1
        print("quality ",q," pasture + instanced tris ",total," batches ",groups," shadow eligible ",casts)

func shots()->Array:
    return [["drive",Vector2(-34,25),0,.355],["chalk",Vector2(-18,5.4),0,.355],
            ["mill",Vector2(-12,0),.08,.21],["survey",Vector2(-24,19),.18,1.08]]

func stage(shot:Array):
    game.sim.dog.p=shot[1]
    game.sim.dog.yaw=shot[2]
    game.yaw=shot[2]
    game.pitch=shot[3]
    game.paint()
    game.camera(true)
    game.field.reset_physics_interpolation()
    game.get_node("View").reset_physics_interpolation()

func downs_capture(dest:String,angles:Array):
    for shot in angles:
        stage(shot)
        for i in 4: await RenderingServer.frame_post_draw
        var path:=dest+"/downs-"+str(shot[0])+".png"
        check(root.get_texture().get_image().save_png(path)==OK,"saved "+path)

func run():
    var paths:=Array(OS.get_cmdline_user_args())
    if not paths.has("--test-profile"): quit(2); return
    paths.erase("--test-profile")
    var dest:=OS.get_environment("FIELDS_CAPTURE")
    if dest!="" and DisplayServer.get_name()=="headless": quit(2); return
    var levels:=[]
    if paths.is_empty():
        for n in [80,90,100]: levels.append(fixture(n))
    else:
        for path in paths: levels.append(JSON.parse_string(FileAccess.get_file_as_string(path)))
    game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.get_node("View").physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    for level in levels:
        if not level is Dictionary or not ("North Downs" in level.farm or level.get("environment","")=="north_downs"):
            push_error("Expected North Downs data"); quit(2); return
        game.levels[0]=level
        game.begin(0)
        # Orbit probes move the real hero and camera. Snapshot the spawn first.
        var spawn:Vector2=game.sim.dog.p
        var yaw:float=game.yaw
        var view:Camera3D=game.get_node("View")
        var original:=view.transform
        var label:=str(level.id).validate_filename()
        var start:=[label+"-start",spawn,yaw,game.pitch]
        var survey:=[label+"-survey",spawn,yaw,1.08]
        art.build(level)
        check(game.sim.level.id==level.id and game.flock.size()==level.sheep.size() and game.world.has_node("smock_mill") and game.world.find_children("*","DirectionalLight3D",true,false).size()==1,"loaded "+level.id+" sheep "+str(game.flock.size()))
        scenery()
        outcrops("flint")
        camera_checks()
        budget()
        stage(survey)
        check(view.position.y>original.origin.y+5,"survey above start")
        stage(start)
        check(view.transform.is_equal_approx(original) and game.sim.dog.p==spawn and game.pitch<.48,"restored spawn and chase transform")
        if dest!="":
            if not paths.is_empty(): await downs_capture(dest,[start,survey])
            elif level.sheep.size()==80: await downs_capture(dest,shots())
    var other:=fixture(80)
    other.farm="Test"
    art.build(other)
    check(art.has_node("smock_mill"),"environment key alone")
    other.environment="estate"
    other.farm="Kent Downs Estate"
    art.build(other)
    check(not art.has_node("smock_mill") and not art.has_node("flint") and art.bed_cells.is_empty(),"separate estate")
    art.free()
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(160)
    game.queue_free()
    for i in 4: await process_frame
    print("DOWNS views ",views," failures ",failures)
    quit(1 if failures else 0)
