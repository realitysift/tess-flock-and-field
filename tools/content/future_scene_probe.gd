extends SceneTree
# Disposable fixture scene start bypasses level locks only, not objective state.
var game
var failures:=0
const IDS=["woodland_margin","estate_roundup","golden_hill","marsh_patrol","ditchside_gathering","tess_grand_trial"]
func _initialize():run.call_deferred()
func verify(ok:bool,desc:String):
    print("PASS " if ok else "FAIL ",desc)
    if not ok:failures+=1
func touch(p:Vector2,pressed:bool):
    var e:=InputEventScreenTouch.new()
    e.index=5
    e.pressed=pressed
    e.position=p
    root.push_input(e,true)
func run():
    if "--test-profile" not in OS.get_cmdline_user_args():quit(2);return
    game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    for id in IDS:
        var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://tools/content/fixtures/future/"+id+".json"))
        game.levels.append(cfg)
        game.jobs.append({"id":id,"title":cfg.title,"unlocked":true})
        var index:int=game.levels.size()-1
        game.begin(index)
        for i in 3:await process_frame
        verify(game.screen=="active" and game.sim.level.id==id and game.flock.size()==cfg.sheep.size() and game.sim.sheep.size()==cfg.sheep.size(),id+" real scene and full flock")
        var orig:Vector2=game.sim.dog.p
        var pad:=Vector2(170,530)
        touch(pad,true)
        var drag:=InputEventScreenDrag.new()
        drag.index=5
        drag.position=pad+Vector2(0,-52)
        root.push_input(drag,true)
        for i in 180:game._physics_process(1.0/60)
        touch(pad,false)
        var finite:=true
        var clear:=true
        var ids:={}
        for s in game.sim.sheep:
            finite=finite and s.p.is_finite() and s.v.is_finite()
            clear=clear and game.sim.constrained(s.p,.399).distance_to(s.p)<.02
            ids[s.id]=true
        verify(game.sim.dog.p.distance_to(orig)>1 and finite and clear and ids.size()==cfg.sheep.size() and not game.sim.won,id+" real touch, collision, finite/unique sheep, no false win")
        var tick:int=game.sim.ticks
        game.command("pause")
        for i in 12:game._physics_process(1.0/60)
        verify(game.sim.ticks==tick and game.stick.axis==Vector2.ZERO,id+" pause freezes and resets input")
        game.command("resume")
        game.command("retry")
        verify(game.sim.ticks==0 and game.sim.occupancy.is_empty() and not game.sim.won,id+" retry resets objective")
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    OS.delay_msec(150)
    game.queue_free()
    for i in 3:await process_frame
    print("SCENE PROBE failures ",failures)
    quit(failures)
