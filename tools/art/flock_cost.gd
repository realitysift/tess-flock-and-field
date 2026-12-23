extends SceneTree
## CPU cost of Actor pose updates and synchronous AnimationPlayer samples only.
## No simulation, rendering, physics or device FPS inference.
const Actor=preload("res://game/core/actor.gd")
const Coats=preload("res://game/art/ewe_coats.gd")
const Model=preload("res://assets/sheep.glb")
var clips:Dictionary
var bad:=false

func _initialize(): run.call_deferred()

func sample(count:int):
    var agents:=[]
    var surfaces:=0
    var t:=Time.get_ticks_usec()
    for i in count:
        var actor=Actor.new()
        root.add_child(actor)
        actor.bind(Model,clips,0)
        actor.phase=Coats.apply(actor.get_child(0),"bench-"+str(i))
        actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        var mesh:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
        var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
        surfaces+=mesh.mesh.get_surface_count()
        agents.append([actor,rig,rig.find_bone("head")])
    var setup:=Time.get_ticks_usec()-t
    var samples:=PackedInt64Array()
    var poses:=[]
    for gait in ["graze","alert","walk","run","walk","settle"]:
        poses.append({"p":Vector2.ZERO,"yaw":0.0,"speed":clips[gait].speed,"gait":gait})
    for tick in 330:
        t=Time.get_ticks_usec()
        for i in count:
            var item=agents[i]
            var pose=poses[((tick+i*7)/30)%poses.size()]
            item[0].update_pose(pose,0)
            item[0].player.advance(1.0/60)
            if not item[1].get_bone_global_pose(item[2]).is_finite(): bad=true
        if tick>=30: samples.append(Time.get_ticks_usec()-t)
    samples.sort()
    print("actors ",count," surfaces ",surfaces," spawn ms ",setup*.001," pose p50/p95 us ",samples[149],"/",samples[284])
    for a in agents: a[0].free()

func run():
    var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
    for entry in manifest.assets:
        if entry.id=="sheep": clips=entry.clips
    for count in [6,32,46,80,160]: sample(count)
    quit(1 if bad else 0)
