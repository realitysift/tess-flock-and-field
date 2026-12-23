extends SceneTree
## Estimate grass aliasing risk from real camera projections, without claiming
## raster coverage or GPU timing. FIELDS_CAPTURE enables short rendered sweeps.
class Art extends "res://game/core/lighting.gd":
    var tufts:Array
    func _flush():
        tufts=batches.tuft
        super._flush()

var game
var dest:=OS.get_environment("FIELDS_CAPTURE")
var failed:=false
func _initialize(): run.call_deferred()

func sample(world:Art,cam:Camera3D,label:String):
    var grass:MultiMesh=world.get_node("tuft").multimesh
    var active:MultiMeshInstance3D=game.world.get_node("tuft")
    var flowers:MultiMeshInstance3D=game.world.get_node("bloom")
    var raised:=label.begins_with("raised")
    if raised==active.visible or flowers.visible!=active.visible: failed=true
    if raised:
        print(label," eye y ",cam.position.y," grass visible ",active.visible," bloom visible ",flowers.visible)
        return
    if not is_zero_approx(active.position.y): failed=true
    var blade:=grass.mesh.get_faces()
    var small:=0
    var count:=0
    var viewport:=root.get_visible_rect()
    for i in grass.visible_instance_count:
        var t:Transform3D=world.tufts[i][0]
        if cam.is_position_behind(t.origin) or game.hero.position.distance_squared_to(t.origin)>144: continue
        if not viewport.has_point(cam.unproject_position(t.origin)): continue
        for j in range(0,blade.size(),3):
            var a:=cam.unproject_position(t*blade[j])
            var b:=cam.unproject_position(t*blade[j+1])
            var c:=cam.unproject_position(t*blade[j+2])
            if absf((b-a).cross(c-a))<2: small+=1
            count+=1
    print(label," within 12m, blades below 1 square pixel ",small," / ",count," at ",viewport.size)
    if count==0: failed=true

func run():
    if "--test-profile" not in OS.get_cmdline_user_args(): quit(2); return
    if dest!="" and DisplayServer.get_name()=="headless": quit(2); return
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
    game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.begin(0)
    var cam:Camera3D=game.get_node("View")
    cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
    var world:=Art.new()
    # Detached duplicate of this job for inspecting the pre-upload transforms.
    world.build(game.sim.level)
    world.set_quality(1)
    for view in [["chase",0.0,.355],["cross",1.2,.52],["raised",-.65,.88],["return",0.0,.355]]:
        for i in 12:
            game.yaw=view[1]+i*.003
            game.pitch=view[2]
            game.camera(true)
            game.world._process(0)
            if i in [0,11]: sample(world,cam,view[0]+str(i))
            if dest!="" and view[0]!="return":
                await RenderingServer.frame_post_draw
                var filename:="%s/%s-%02d.png"%[dest,view[0],i]
                if root.get_texture().get_image().save_png(filename)!=OK: failed=true
    for q in 3:
        game.world.set_quality(q)
        var last:=0.0
        var active:MultiMeshInstance3D=game.world.get_node("tuft")
        var original:=active.multimesh.visible_instance_count
        for step in 61:
            game.pitch=lerpf(.355,1.15,step/60.0)
            game.camera(true)
            game.world._process(0)
            if active.position.y>last+.0001 or active.position.y<last-.025: failed=true
            last=active.position.y
        if active.visible or not game.world.get_node("Pasture").visible: failed=true
        game.pitch=.355
        game.camera(true)
        await process_frame
        await process_frame
        if not active.visible or active.multimesh.visible_instance_count!=original: failed=true
        print("survey return quality ",q," visible ",active.visible," instances ",active.multimesh.visible_instance_count)
    world.free()
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(140)
    game.queue_free()
    for i in 4: await process_frame
    quit(1 if failed else 0)
