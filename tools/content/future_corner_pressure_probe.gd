extends SceneTree
# Independent corner contact repro: standard axis and bark only.
const Flock=preload("res://game/sim/flock.gd")
func _initialize():run.call_deferred()
func run():
    var args=OS.get_cmdline_user_args()
    var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://tools/content/fixtures/alternatives/"+args[0]+".json"))
    var sim=Flock.new()
    if not sim.setup(cfg):quit(2);return
    var bounds=cfg.bounds
    var corner:=Vector2(bounds[0],bounds[3])
    var sweep:=[Vector2(3.0,-3.0),Vector2(.8,-3.2),Vector2(3.2,-.8),Vector2(1.7,-1.7),Vector2(5,-.8),Vector2(.8,-5)]
    var pinned_at:=-1
    var recovered:=false
    var max_after_pin:=0.0
    for i in 12000:
        var target:Vector2=corner+sweep[0 if i<600 else 1+(int((i-600)/600)%5)]
        var d:Vector2=target-sim.dog.p
        var axis:=d.normalized()*clampf(d.length()*.7,0,1.0)
        sim.step(axis,false,false,i%180==0)
        var r:float=sim.sheep[0].p.distance_to(corner)
        if pinned_at<0 and r<.62:pinned_at=i
        if pinned_at>=0:
            max_after_pin=maxf(max_after_pin,r)
            if r>2.5:recovered=true;break
    print("CORNER_PRESSURE ",args[0]," pinned_at=",pinned_at," recovered=",recovered," max_after_pin=",max_after_pin," final=",sim.sheep[0].p)
    quit(0 if recovered else 1)
