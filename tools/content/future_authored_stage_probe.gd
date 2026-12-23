extends SceneTree
# QA-only setup/retry contract. No production state writes, no fabricated win.
const Flock=preload("res://game/sim/flock.gd")
func _initialize():run.call_deferred()
func run():
    var args=OS.get_cmdline_user_args()
    if args.size()!=1:quit(2);return
    var path:String="res://tools/content/fixtures/alternatives/"+args[0]+".json"
    var config=JSON.parse_string(FileAccess.get_file_as_string(path))
    if not config is Dictionary:quit(2);return
    var expected:={}
    for s in config.sheep:
        if s.get("initial_stage",0)>0:expected[s.id]=int(s.initial_stage)
    var failures:=0
    for attempt in 2:
        var sim=Flock.new()
        if not sim.setup(config):print("SETUP REJECT ",args[0]);quit(2);return
        var valid:bool=sim.passed==expected and sim.occupancy.is_empty() and not sim.won and sim.ticks==0
        print("AUTHORED_STAGE ",args[0]," retry=",attempt," expected=",expected.size()," actual=",sim.passed.size()," pen=",sim.occupancy.size()," victory=",sim.won," valid=",valid)
        if not valid:failures+=1
    quit(1 if failures>0 else 0)
