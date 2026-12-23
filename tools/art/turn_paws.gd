extends "res://tools/art/paw_check.gd"
## Delayed and simultaneous steering across all 24 sprint phases. The two
## actors receive identical controller snapshots, action edges and time.
func probe(level:Dictionary,onset:int,angle:float):
    var a:=Stats.new()
    var b:=Stats.new()
    var errors:=0
    for offset in 24:
        var sim:=Flock.new()
        if not sim.setup(level): quit(2); return
        var pair:=actor_pair(true)
        var steer:=Vector2.UP.rotated(angle*(-1 if offset%2 else 1))
        for tick in range(-40-offset,45):
            sim.advance_dog(Vector2.UP if tick<onset else steer,tick<0,tick>=0)
            for actor in pair:
                actor.update_pose(sim.dog,0,"bark" if tick==2 else "",1)
                actor.player.advance(DT)
            if tick>=0 and not compare(pair): errors+=1
            a.sample(pair[0],tick)
            b.sample(pair[1],tick)
        for actor in pair: actor.free()
    var rms:=sqrt(a.square/maxi(1,a.contacts))*1000
    var corrected:=sqrt(b.square/maxi(1,b.contacts))*1000
    var slip:=(b.peak-a.peak)*1000
    print("TURN %d %.4f peak %.3f %.3f rms %.3f %.3f air %d %d streak %d %d contacts %d %d diff %.3f %.3f"%[onset,angle,a.peak*1000,b.peak*1000,rms,corrected,a.air,b.air,a.longest,b.longest,a.contacts,b.contacts,slip,corrected-rms])
    # Compare per-angle peaks, RMS travel (0.05 mm tolerance) and longest
    # unsupported interval. Keep sample counts visible for review.
    if errors or a.contacts==0 or b.contacts==0 or slip>.05 or corrected-rms>.05 or b.longest>a.longest: failures+=1

func run():
    for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
        if item.id=="tess": clips=item.clips
    var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
    var cases:=Array(OS.get_cmdline_user_args())
    var angles:=[.25,.78,1.57,2.6,PI]
    if cases.has("--wide"):
        cases.erase("--wide")
        angles.append_array([.05,.12,.45,1.05,2.1,2.9])
        if cases.is_empty(): cases=range(-5,29)
    if cases.is_empty(): cases=[-5,0,3,6,9,12,15,18,21]
    for tick in cases:
        for angle in angles: probe(level,int(tick),angle)
    print("TURN failures ",failures)
    quit(1 if failures else 0)
