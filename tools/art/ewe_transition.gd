extends SceneTree
## Sample the live Actor's 110 ms blend, not just the exported clip poses.
const Actor=preload("res://game/core/actor.gd")
const Ewe=preload("res://assets/sheep.glb")
func _initialize(): run.call_deferred()

func run():
    var clips:Dictionary
    for entry in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
        if entry.id=="sheep": clips=entry.clips
    var lowest:=1.0
    var steps:=0
    var ankle_error:=0.0
    var max_reset:=0.0
    var ok:=true
    for phase in 20:
        var actor=Actor.new()
        root.add_child(actor)
        actor.bind(Ewe,clips,float(phase)/20.0)
        actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
        var head:=rig.find_bone("head")
        var hoofs:=[]
        for key in ["fl","fr","bl","br"]:
            var idx:=rig.find_bone(key+"_hoof")
            if idx<0:
                actor.free()
                quit(1)
                return
            var rest:=rig.get_bone_global_rest(idx)
            var shin:=rig.find_bone(key+"_shin")
            var anchor:=rig.get_bone_global_rest(shin).affine_inverse()*rest.origin
            hoofs.append([idx,rest.affine_inverse()*(rest.origin+Vector3(0,-.04,0)),shin,anchor])
        for gait in ["graze","alert","walk","run","walk","graze","run","settle","alert"]:
            var view:={"p":Vector2.ZERO,"yaw":0.0,"gait":gait,"speed":clips[gait].speed}
            for tick in 15:
                actor.update_pose(view,0)
                actor.player.advance(1.0/60.0)
                for hoof in hoofs:
                    var point:Vector3=rig.get_bone_global_pose(hoof[0])*hoof[1]
                    ok=ok and point.is_finite()
                    lowest=minf(lowest,point.y)
                    var joint:Vector3=rig.get_bone_global_pose(hoof[2])*hoof[3]
                    ankle_error=maxf(ankle_error,joint.distance_to(rig.get_bone_global_pose(hoof[0]).origin))
                steps+=1
            if gait=="alert":
                max_reset=maxf(max_reset,rig.get_bone_pose_position(head).distance_to(rig.get_bone_rest(head).origin))
            ok=ok and actor.pose==gait
        actor.free()
    print("20 start phases, ",steps," ticks, minimum sole centre mm ",lowest*1000," alert head position error mm ",max_reset*1000)
    print("maximum distance from shin endpoint to hoof pivot mm ",ankle_error*1000)
    quit(0 if ok and ankle_error<.03 and lowest>-.001 and max_reset<.001 else 1)
