extends SceneTree
## Inspect pre-upload transforms. Headless MultiMesh readback is identity.
class Inspect extends "res://game/core/lighting.gd":
    var marking:=false
    var landmarks:=[]
    var barns:=0
    var kilns:=0
    var sheds:=0
    var poplars:=0
    func _put(kind:String,p:Vector3,size:Vector3,tint:Color,basis:=Basis.IDENTITY):
        super._put(kind,p,size,tint,basis)
        if marking: landmarks.append([kind,batches[kind].back()[0]])
    func _barn(p:Vector3):
        barns+=1
        super._barn(p)
    func _oast(p:Vector3):
        marking=true
        super._oast(p)
        marking=false
    func _kiln_house(p:Vector3):
        kilns+=1
        marking=true
        super._kiln_house(p)
        marking=false
    func _packhouse(p:Vector3):
        sheds+=1
        marking=true
        super._packhouse(p)
        marking=false
    func _windbreak(p:Vector3,dir:Vector3,n:int):
        poplars+=n
        marking=true
        super._windbreak(p,dir,n)
        marking=false

func _initialize():
    run.call_deferred()

func run():
    var fail:=false
    if "--test-profile" not in OS.get_cmdline_user_args(): quit(2); return
    # Sample the actual unsmoothed target and the eased return from survey.
    # No boom lift in the centre of the first paddock. A lift reduces XZ reach.
    var game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.begin(0)
    game.sim.dog.p=Vector2.ZERO
    game.sim.dog.speed=7.5
    game.paint()
    var cam:Camera3D=game.get_node("View")
    var reach:=0.0
    for i in range(210,1161):
        game.pitch=i*.001
        game.camera(true)
        reach=maxf(reach,Vector2(cam.position.x,cam.position.z).length())
    print("Steady sprint horizontal reach ",reach)
    for pitch in [.21,.355,.72,1.16]:
        game.pitch=1.16
        game.camera(true)
        game.pitch=pitch
        for frame in 90:
            game.camera()
            reach=maxf(reach,Vector2(cam.position.x,cam.position.z).length())
    print("Including survey return ",reach)
    if reach<13: fail=true
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    game.queue_free()
    for i in 4: await process_frame
    for id in ["first_paddock","market_garden","meadow_gate","hedge_bend","orchard_edge","long_meadow","orchard_rows","the_turning_gate","orchard_sweep"]:
        var path:="res://content/levels/"+str(id)+".json"
        if not FileAccess.file_exists(path): path="res://tools/content/fixtures/candidates/"+str(id)+".json"
        var level=JSON.parse_string(FileAccess.get_file_as_string(path))
        var art:=Inspect.new()
        root.add_child(art)
        art.build(level)
        var ok:=art.find_children("*","DirectionalLight3D",true,false).size()==1
        var gap:=INF
        for part in art.landmarks:
            var group:MultiMeshInstance3D=art.get_node(part[0])
            var box:AABB=part[1]*group.multimesh.mesh.get_aabb()
            var dx:=maxf(art.bounds.position.x-box.end.x,box.position.x-art.bounds.end.x)
            var dz:=maxf(art.bounds.position.y-box.end.z,box.position.z-art.bounds.end.y)
            gap=minf(gap,maxf(dx,dz))
        var arrays=art.get_node("Pasture").mesh.surface_get_arrays(0)
        var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
        var mean:=Color(0,0,0,0)
        var count:=0
        for i in vertices.size():
            var v:=vertices[i]
            if art.bounds.has_point(Vector2(v.x,v.z)):
                if absf(v.y)>.0001: ok=false
                mean+=colors[i]
                count+=1
        mean/=maxi(count,1)
        var profile:=[art.barns,art.kilns,art.sheds,art.poplars]
        match level.environment:
            "offham": ok=ok and profile==[1,0,0,0] and mean.g>mean.r+.08
            "mereworth": ok=ok and profile==[0,1,0,0] and art.has_node("spire") and mean.b>mean.r
            "faversham": ok=ok and profile==[0,0,1,28] and art.has_node("apple") and mean.r>mean.b+.23
            _: ok=false
        ok=ok and count>0 and (art.barns==1 or (is_finite(gap) and gap>reach+.4))
        print("PASS " if ok else "FAIL ",id," landmarks ",profile," new exterior gap ",gap if is_finite(gap) else "n/a"," mean grass ",mean)
        fail=fail or not ok
        art.free()
    quit(1 if fail else 0)
