extends SceneTree
## Pair the same actor before/after the optional post-mix pass. No controller,
## timing or asset overrides. Also works once the lead binds it in Actor.
const Contact=preload("res://game/art/paw_contact.gd")
const Actor=preload("res://game/core/actor.gd")
const Model=preload("res://assets/tess.glb")
const Flock=preload("res://game/sim/flock.gd")
const DT:=1.0/60.0
var clips:Dictionary
var failures:=0
var dead:Array[WeakRef]=[]

func _initialize(): run.call_deferred()
func check(ok:bool,label:String):
    print("PASS " if ok else "FAIL ",label)
    if not ok: failures+=1

func attach(actor,enabled:bool):
    var model:Node=actor.get_child(0)
    if enabled:
        Contact.new().bind(actor.player,model)
        Contact.new().bind(actor.player,model)
        var pass_ref=model.get_meta(&"tess_paws")
        if not actor.player.mixer_applied.is_connected(pass_ref.apply) or actor.player.mixer_applied.get_connections().size()!=2:
            failures+=1
        dead.append(weakref(pass_ref))
    elif model.has_meta(&"tess_paws"):
        actor.player.mixer_applied.disconnect(model.get_meta(&"tess_paws").apply)
        model.remove_meta(&"tess_paws")

class Stats:
    var peak:=0.0
    var square:=0.0
    var contacts:=0
    var air:=0
    var longest:=0
    var gap:=0
    var jump:=0.0
    var sink:=0.0
    var last:={}
    func sample(actor,tick:int):
        var s:Skeleton3D=actor.gesture.rig
        var low:=INF
        for tag in ["fl","fr","bl","br"]:
            var paw:=s.find_bone("paw_"+tag)
            var p:=s.to_global(s.get_bone_global_pose(paw).origin)
            p.y-=s.get_bone_global_rest(paw).origin.y
            low=minf(low,p.y)
            if tick>=0:
                var prev:Vector3=last[tag]
                jump=maxf(jump,absf(p.y-prev.y))
                sink=minf(sink,p.y)
                if absf(prev.y)<.005 and absf(p.y)<.005:
                    var slip:=Vector2(p.x-prev.x,p.z-prev.z).length()
                    peak=maxf(peak,slip)
                    square+=slip*slip
                    contacts+=1
            last[tag]=p
        gap=gap+1 if tick>=0 and low>.005 else 0
        if gap: air+=1
        longest=maxi(longest,gap)
    func show(label:String):
        print(label," near-floor samples ",contacts," peak/rms mm ",peak*1000,"/",sqrt(square/maxi(contacts,1))*1000,
            " all airborne ticks/longest ",air,"/",longest," lowest mm ",sink*1000," peak vertical step mm ",jump*1000)

func actor_pair(manual:bool)->Array:
    var pair:=[]
    for enabled in [false,true]:
        var actor:=Actor.new()
        root.add_child(actor)
        actor.bind(Model,clips,0)
        attach(actor,enabled)
        if manual: actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        pair.append(actor)
    return pair

func compare(pair:Array)->bool:
    var a=pair[0]
    var b=pair[1]
    if a.transform!=b.transform or a.pose!=b.pose or a.player.current_animation_position!=b.player.current_animation_position: return false
    for bone in ["root","spine","head","jaw","tail"]:
        var j:int=a.gesture.rig.find_bone(bone)
        if a.gesture.rig.get_bone_global_pose(j)!=b.gesture.rig.get_bone_global_pose(j): return false
    return true

func brake(live:bool):
    var control:=Stats.new()
    var test:=Stats.new()
    var errors:=0
    var cost:=[[],[]]
    for offset in ([1] if live else range(24)):
        var sim:=Flock.new()
        if not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))):
            failures+=1
            return
        var pair:=actor_pair(not live)
        if live: await physics_frame
        for tick in range(-40-offset,30):
            sim.advance_dog(Vector2.UP,tick<0,tick>=0)
            for j in 2:
                var start:=Time.get_ticks_usec()
                pair[j].update_pose(sim.dog,0)
                if not live:
                    pair[j].player.advance(DT)
                    if tick>=0: cost[j].append(Time.get_ticks_usec()-start)
            if live: await physics_frame
            if not compare(pair): errors+=1
            control.sample(pair[0],tick)
            test.sample(pair[1],tick)
        for actor in pair: actor.free()
    print("physics callbacks" if live else "24 start phases")
    control.show("before")
    test.show("after")
    check(errors==0 and test.contacts>=control.contacts and test.air<=control.air and test.longest<=control.longest,
        "timing, root, upper body and support")
    check(test.peak<.025 and test.peak<control.peak and test.sink>-.005 and test.jump<=control.jump,"braking limits")
    for row in cost:
        if row.is_empty(): continue
        row.sort()
        print("update + advance p50/p95 us ",row[row.size()/2],"/",row[int(.95*row.size())])

func exits():
    var errors:=0
    var worst:=0.0
    var peaks:=[0.0,0.0]
    for clip in ["idle","celebrate"]:
        for cut in [5,10,16,20]:
            var sim:=Flock.new()
            sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json")))
            var pair:=actor_pair(true)
            var prev:=[{},{}]
            var reached:=false
            for tick in range(-41,cut+84):
                sim.advance_dog(Vector2.UP if tick<cut else Vector2.ZERO,tick<0,tick>=0 and tick<cut)
                for actor in pair:
                    actor.update_pose(sim.dog,0,clip if tick==cut and clip=="celebrate" else "",1)
                    actor.player.advance(DT)
                if not compare(pair): errors+=1
                for k in 2:
                    var sk:Skeleton3D=pair[k].gesture.rig
                    for name in ["paw_fl","paw_fr","paw_bl","paw_br"]:
                        var coord:=sk.get_bone_global_pose(sk.find_bone(name)).origin
                        if tick>=cut and pair[k].pose==clip:
                            peaks[k]=maxf(peaks[k],coord.distance_to(prev[k][name]))
                        prev[k][name]=coord
                if tick>=cut and pair[0].pose==clip:
                    reached=true
                    for i in pair[0].gesture.rig.get_bone_count():
                        var a:Transform3D=pair[0].gesture.rig.get_bone_global_pose(i)
                        var b:Transform3D=pair[1].gesture.rig.get_bone_global_pose(i)
                        worst=maxf(worst,a.origin.distance_to(b.origin))
                if tick==cut+83 and pair[1].pose!="idle": errors+=1
            if not reached: errors+=1
            for actor in pair: actor.free()
    print("exit peak paw step relative to root mm ",peaks[0]*1000," -> ",peaks[1]*1000)
    check(errors==0 and worst<.0001,"idle and celebration identical to original, max delta mm "+str(worst*1000))

func run():
    if not "--test-profile" in OS.get_cmdline_user_args(): quit(2); return
    for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
        if item.id=="tess": clips=item.clips
    await brake(false)
    await brake(true)
    exits()
    var game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    for i in 8:
        game.begin(0)
        attach(game.hero,true)
        await physics_frame
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(160)
    game.queue_free()
    for i in 4: await process_frame
    check(dead.all(func(w): return w.get_ref()==null),"released "+str(dead.size())+" bindings including eight field restarts")
    print("PAW failures ",failures)
    quit(1 if failures else 0)
