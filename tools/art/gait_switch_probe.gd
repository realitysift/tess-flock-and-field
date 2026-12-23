extends "res://tools/art/paw_check.gd"
## Compare presentation policies without changing game input, speed, or the
## controller's gait. Attach only in this diagnostic. Use a 1280 x 720 root.
const Stick=preload("res://game/core/stick.gd")
const PAD:=Vector2(170,530)
const BAND:=.06

func probe(level:Dictionary,stick,period:int,first:int):
    var rows:=[Stats.new(),Stats.new(),Stats.new(),Stats.new()]
    var counts:=[0,0,0,0]
    var timing_errors:=0
    for k in 24:
        var sim:=Flock.new()
        if not sim.setup(level): quit(2); return
        var actors:=actor_pair(true)+actor_pair(true)
        attach(actors[2],true)
        var pending:=0
        stick.down(1,PAD)
        for tick in range(-40-k,60):
            var distance:=84
            if tick>=0:
                distance=first
                if period>0 and (tick/period)%2: distance=127-first
            stick.drag(1,PAD+Vector2.UP*distance,Vector2.ZERO)
            sim.step(stick.axis,tick<0,false)
            for i in 4:
                var actor=actors[i]
                var old:String=actor.pose
                var gait:String=sim.dog.gait
                var speed:float=sim.dog.speed
                if old in ["run","trot"] and gait in ["run","trot"] and old!=gait:
                    if i==2 and absf(speed-3.65)<BAND: gait=old
                    if i==3:
                        pending+=1
                        if pending<4: gait=old
                        else: pending=0
                elif i==3: pending=0
                var snapshot={"p":sim.dog.p,"yaw":sim.dog.yaw,"speed":speed,"gait":gait}
                actor.update_pose(snapshot,0)
                actor.player.advance(DT)
                if tick>=30:
                    if actor.pose!=old: counts[i]+=1
                    if absf(actor.speeds[actor.pose]*actor.player.speed_scale-speed)>.001: timing_errors+=1
                rows[i].sample(actor,tick-30)
        stick.reset()
        for actor in actors: actor.free()
    print("INPUT first ",first," period ",period," last 30 ticks across 24 starts")
    for i in 4:
        rows[i].show(["base","paw","paw + band","paw + four ticks"][i]+" switches "+str(counts[i]/24.0))
    check(timing_errors==0 and counts[2]==0,"speed matched and band stable")

func run():
    for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
        if item.id=="tess": clips=item.clips
    var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
    var stick:=Stick.new()
    root.add_child(stick)
    stick.down(1,PAD)
    if stick.touch!=1: quit(2); return
    stick.reset()
    for row in [[0,63],[0,64],[3,63],[3,64],[6,63],[6,64]]:
        probe(level,stick,row[0],row[1])
    stick.free()
    print("SWITCH failures ",failures)
    quit(1 if failures else 0)
