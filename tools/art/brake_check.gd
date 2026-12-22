extends SceneTree
## Probe High's actual controller + actor at 60 Hz. The alternative changes only
## the snapshot passed to the model in this test, never the simulated dog.
const Flock = preload("res://game/sim/flock.gd")
const Actor = preload("res://game/core/actor.gd")
const Tess = preload("res://assets/tess.glb")
const DT := 1.0/60.0
var clips:Dictionary

func _initialize():
    run.call_deferred()

func run():
    var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
    for entry in manifest.assets:
        if entry.id=="tess": clips=entry.clips
    for speed_led in [false,true]:
        var worst:=0.0
        var delay:=0
        var excess:=0.0
        var samples:=0
        for offset in 24:
            var sim=Flock.new()
            if not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))):
                quit(1)
                return
            var actor=Actor.new()
            root.add_child(actor)
            actor.bind(Tess,clips,0)
            actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
            var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
            var last:Dictionary={}
            for tick in range(-40-offset,30):
                sim.advance_dog(Vector2.UP,tick<0,tick>=0)
                var speed:float=sim.dog.speed
                var view={"p":sim.dog.p,"yaw":sim.dog.yaw,"speed":speed,"gait":sim.dog.gait}
                if speed_led and tick>=0 and speed>1.4025:
                    view.gait="sprint" if speed>=5.55 else ("run" if speed>=3.65 else ("trot" if speed>=1.75 else "walk"))
                actor.update_pose(view,0)
                actor.player.advance(DT)
                if tick>=0:
                    if actor.pose!="crouch": delay=maxi(delay,tick+1)
                    excess+=maxf(0,speed-actor.player.speed_scale*clips[actor.pose].speed)*DT
                for key in ["paw_fl","paw_fr","paw_bl","paw_br"]:
                    var idx:=rig.find_bone(key)
                    var pos:=rig.to_global(rig.get_bone_global_pose(idx).origin)
                    var floor_y:=rig.get_bone_global_rest(idx).origin.y
                    # Two successive paw centres within 5 mm of standing height.
                    if tick>=0 and absf(pos.y-floor_y)<.005 and last.has(key) and absf(last[key].y-floor_y)<.005:
                        worst=maxf(worst,absf(pos.z-last[key].z))
                        samples+=1
                    last[key]=pos
            actor.free()
        print("speed-led=",speed_led," delay ticks=",delay," mean unsupported metres=",excess/24," near-floor samples=",samples," max longitudinal mm/tick=",worst*1000)
        if samples==0 or not is_finite(worst):
            quit(1)
            return
    quit()
