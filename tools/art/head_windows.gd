extends "res://game/platform/head_clearance.gd"
## Additional close passes on recorded drives. Reuse the lead's triangle
## intersection test. Run with -- followed by job IDs to select a subset.
const CASES={
    "hill_and_hollow":[26,25,673],
    "streamside_drive":[19,17,5598],
    "orchard_rows":[27,24,28141],
    "orchard_sweep":[29,18,25661]
}

func run():
    var clips:Dictionary
    for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
        if item.id=="sheep": clips=item.clips
    var model:=Ewe.instantiate()
    inspect(model.find_children("*","MeshInstance3D",true,false)[0])
    model.free()
    if clips.is_empty() or boxes.size()!=720: quit(2); return
    var jobs:=Array(OS.get_cmdline_user_args())
    if jobs.is_empty(): jobs=CASES.keys()
    var failures:=0
    for id in jobs:
        if not CASES.has(id): quit(2); return
        var hits:=replay(id,clips)
        if hits<0: quit(2); return
        failures+=hits
    quit(1 if failures else 0)

func replay(id:String,clips:Dictionary)->int:
    var spec:Array=CASES[id]
    var start:int=spec[2]-140
    var stop:int=spec[2]+140
    var sim:=Flock.new()
    if not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))): return -1
    var field:=Node3D.new()
    root.add_child(field)
    var actors:=[]
    var heads:=[]
    for sheep in sim.sheep:
        var actor:=Actor.new()
        field.add_child(actor)
        actor.bind(Ewe,clips,0)
        actor.phase=Coats.apply(actor.get_child(0),sheep.id)
        actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        actors.append(actor)
    for i in [spec[0],spec[1]]:
        var rig:Skeleton3D=actors[i].find_children("*","Skeleton3D",true,false)[0]
        var head:=rig.find_bone("head")
        heads.append([rig,head,rig.get_bone_global_rest(head).affine_inverse()])
    var poses=field.get_node("FlockPose")
    var pad:=Vector2(170,530)
    var samples:=0
    var hits:=0
    var first:=-1
    for pt in preload("res://game/sim/routes.gd").ROUTES[id]:
        var goal:=Vector2(pt[0],pt[1])
        var strength:float=pt[2] if pt.size()>2 else .4
        for tick in 1300:
            var delta:=goal-sim.dog.p
            if delta.length()<.23: break
            var yaw:float=sim.level.dog.yaw
            var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
            sim.step((raw.normalized()*clampf((raw.length()-.085)/.915,0,1)).rotated(-yaw))
            for j in actors.size(): actors[j].update_pose(sim.sheep[j],0)
            poses._physics_process(1.0/60)
            for actor in actors: actor.player.advance(1.0/60)
            if sim.ticks>=start:
                var pair:Array[Transform3D]=[]
                for h in heads: pair.append(h[0].global_transform*h[0].get_bone_global_pose(h[1])*h[2])
                if touches(pair[0],pair[1]) or touches(pair[1],pair[0]):
                    if hits==0: first=sim.ticks
                    hits+=1
                samples+=1
            if sim.ticks==stop: break
        if sim.ticks==stop: break
    field.free()
    print(id," ",spec[0],"/",spec[1]," ticks ",start,"–",stop," crossings ",hits,"/",samples," first ",first)
    return hits if samples==281 else -1
