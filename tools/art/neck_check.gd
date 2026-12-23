extends SceneTree
## Check the normal scene's live physics / idle ordering, then isolate CPU
## cost with identical manual animation samples. No rendering or phone FPS.
const Ewe=preload("res://assets/sheep.glb")
const Actor=preload("res://game/core/actor.gd")
const Coats=preload("res://game/art/ewe_coats.gd")
var failed:=false

func _initialize(): run.call_deferred()

func check(ok:bool,reason:String):
    if not ok: failed=true
    print("PASS " if ok else "FAIL ",reason)

func benchmark(n:int,clips:Dictionary):
    var field:=Node3D.new()
    root.add_child(field)
    var actors:=[]
    for i in n:
        var actor=Actor.new()
        field.add_child(actor)
        actor.bind(Ewe,clips,0)
        actor.phase=Coats.apply(actor.get_child(0),str(i))
        actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        actors.append(actor)
    var poses=field.get_node("FlockPose")
    var dt:=1.0/60
    # Alternating order reduces clock drift bias. Time the whole sample and
    # the proximity pass separately. The control disconnects the pose hook.
    for spacing in [2.0,.90]:
        var base:=PackedInt64Array()
        var guarded:=PackedInt64Array()
        var grid:=PackedInt64Array()
        for i in n:
            var pos:Vector2=Vector2(i%10-5,i/10-5)*spacing
            actors[i].update_pose({"p":pos,"yaw":0.0,"gait":"walk","speed":clips.walk.speed},0)
        for enabled in [false,true,true,false]:
            for i in n:
                var signal_:Signal=actors[i].player.mixer_applied
                var hook:Callable=poses.flock[i].after_clip
                if signal_.is_connected(hook): signal_.disconnect(hook)
                if enabled: signal_.connect(hook)
            for frame in 170:
                var t:=Time.get_ticks_usec()
                if enabled: poses._physics_process(dt)
                var after:=Time.get_ticks_usec()
                for a in actors: a.player.advance(dt)
                var elapsed:=Time.get_ticks_usec()-t
                if frame<20: continue
                if enabled:
                    grid.append(after-t)
                    guarded.append(elapsed)
                else: base.append(elapsed)
        base.sort()
        grid.sort()
        guarded.sort()
        print(n," sheep at ",spacing," m, 300 samples each p50/p95 us baseline ",base[149],"/",base[284]," guarded ",guarded[149],"/",guarded[284]," grid ",grid[149],"/",grid[284])
    field.free()

# Mirrored approaches vary heading and offset. A fixed turn direction can
# push previously separated muzzles into one another on an offset approach.
func approaches(clips:Dictionary):
    var field:=Node3D.new()
    root.add_child(field)
    var a:=[]
    for i in 2:
        var x=Actor.new()
        field.add_child(x)
        x.bind(Ewe,clips,0)
        x.phase=Coats.apply(x.get_child(0),str(i))
        x.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        a.append(x)
    var poses=field.get_node("FlockPose")
    var worst:=INF
    var where:=""
    var overlaps:=0
    var count:=0
    for angle in range(-60,61,10):
        for step in range(-25,26):
            var dx:=step*.02
            for n in poses.flock:
                n.weight=0.0
                n.turn=0.0
            for f in 30:
                var gap:=1.62-.025*f
                var points:=[]
                for i in 2:
                    var dir:=1.0 if i else -1.0
                    var p:=Vector2(dx,gap)*dir*.5
                    var yaw:float=(0 if i else PI)+deg_to_rad(angle*.5)*dir
                    a[i].update_pose({"p":p,"yaw":yaw,"speed":.75,"gait":"walk"},0)
                poses._physics_process(1.0/60)
                for i in 2:
                    a[i].player.advance(1.0/60)
                    var n=poses.flock[i]
                    points.append(n.rig.global_transform*n.rig.get_bone_global_pose(n.head)*n.rig.get_bone_global_rest(n.head).affine_inverse()*Vector3(0,.605,-.639))
                var d:float=points[0].distance_to(points[1])
                count+=1
                if d<.084: overlaps+=1
                if d<worst:
                    worst=d
                    where=str("angle ",angle," dx ",dx," gap ",gap)
    check(overlaps==0 and count==19890,str(count," approaches sampled, nose centres below 84 mm ",overlaps," minimum m ",worst," ",where))
    field.free()

func run():
    if not "--test-profile" in OS.get_cmdline_user_args(): quit(2); return
    var game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    game.begin(0)
    var poses=game.field.get_node("FlockPose")
    var neck=poses.flock[0]
    var rig:Skeleton3D=neck.rig
    var original:Vector2=game.sim.sheep[0].p
    # Move only two visual actors. Let real physics and mixer callbacks run.
    var origin:=Vector3(-51,0,-50)
    var follower=game.flock[0]
    var leader=game.flock[1]
    follower.position=origin
    follower.rotation.y=0
    leader.position=origin+Vector3.FORWARD*2
    for i in 5: await process_frame
    check(poses.flock.size()==game.flock.size() and is_zero_approx(neck.weight),"field registration and clear lane")
    leader.position=origin+Vector3.FORWARD*.875
    for i in 12: await process_frame
    check(is_equal_approx(neck.weight,1) and rig.get_bone_pose(neck.head).is_equal_approx(neck.raised),"automatic lift in mixer")
    game.command("pause")
    leader.position=origin+Vector3.FORWARD*2
    for i in 5: await process_frame
    check(is_equal_approx(neck.weight,1),"paused field freezes lift")
    game.command("resume")
    for i in 24: await process_frame
    check(is_zero_approx(neck.weight) and not rig.get_bone_pose(neck.head).is_equal_approx(neck.raised),"clip restored in clear space")
    check(game.sim.sheep[0].p==original and game.sim.ticks==0,"visual tests did not move simulation")
    game.begin(0)
    for i in 3: await process_frame
    check(not is_instance_valid(poses) and game.field.get_node("FlockPose").flock.size()==game.flock.size(),"field replacement frees old pass")
    var clips:Dictionary=game.manifest.sheep
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(150)
    game.queue_free()
    for i in 4: await process_frame
    approaches(clips)
    for n in [6,20,50,80,100,160]: benchmark(n,clips)
    quit(1 if failed else 0)
