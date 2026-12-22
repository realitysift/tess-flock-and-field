extends SceneTree
func _initialize():
    run.call_deferred()
func run():
    var scene = load("res://assets/tess.glb").instantiate()
    root.add_child(scene)
    var rig = scene.find_children("*","Skeleton3D")[0]
    var player = scene.find_children("*","AnimationPlayer")[0]
    var speeds = {"walk":1.25,"trot":2.8,"run":5.0,"sprint":7.5,"crouch":0.85}
    var ok := true
    for clip in speeds:
        var length = player.get_animation(clip).length
        var speed = speeds[clip]
        var fast = speed>3
        var stance = min(.61,(.34 if fast else .31)/(speed*length))
        var phases = [0,.12,.51,.63] if fast else ([0,.5,.5,0] if clip=="trot" else [0,.5,.25,.75])
        player.play(clip)
        var worst_slide = 0.0
        var worst_lift = 0.0
        for i in 4:
            var paw = rig.find_bone("paw_"+["fl","fr","bl","br"][i])
            var home = rig.get_bone_global_rest(paw).origin
            for step in 41:
                var phase = stance * step / 40.0
                player.seek(fposmod(phase-phases[i],1.0)*length,true)
                player.advance(0)
                var pos = rig.get_bone_global_pose(paw).origin
                worst_slide = max(worst_slide,abs(pos.z-home.z-(phase-.5*stance)*speed*length))
                worst_lift = max(worst_lift,abs(pos.y-home.y))
        print(clip," max stance longitudinal error mm ",snapped(worst_slide*1000,.1)," height mm ",snapped(worst_lift*1000,.1))
        ok = ok and worst_slide<.02 and worst_lift<.02
    scene.free()
    quit(0 if ok else 1)
