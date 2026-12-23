extends SceneTree
# Automated dog-only input probe. Reads live positions, never writes game state.
const Flock=preload("res://game/sim/flock.gd")
var sim
var nav:=AStarGrid2D.new()
var target:String=""
var trace:=PackedVector3Array()
var stalls:=0
var last_progress:=0
var goal:Vector2
var phase:=0
var skipped:={}
var selected_origin:=Vector2.ZERO
var selected_tick:=0
var last_dog:=Vector2.ZERO
var rescue:=false
var close_dist:=3.1
func _initialize():
    run.call_deferred()
func clear(p:Vector2)->bool:
    return clearance(p,.65)
func clearance(p:Vector2,r:float)->bool:
    for w in sim.walls:
        if p.distance_to(Geometry2D.get_closest_point_to_segment(p,w[0],w[1]))<r:return false
    for o in sim.stones:
        if p.distance_to(Vector2(o.x,o.y))<o.z+r:return false
    return true
func path_init():
    nav.region=Rect2i(-81,-76,163,153)
    nav.cell_size=Vector2.ONE
    nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    nav.update()
    for x in range(-81,82):
        for z in range(-76,77):
            if not clear(Vector2(x,z)): nav.set_point_solid(Vector2i(x,z),true)
func visible_clear(a:Vector2,b:Vector2)->bool:
    if not sim.unobstructed(a,b):return false
    var steps:=ceili(a.distance_to(b)/.5)
    for i in range(2,steps):
        var p:=a.lerp(b,float(i)/steps)
        if not clearance(p,.42):return false
    return true
func closest_cell(p:Vector2)->Vector2i:
    var c:=Vector2i(p.round()).clamp(Vector2i(-81,-76),Vector2i(81,76))
    var best:=c
    var distance:=INF
    for radius in range(0,5):
        for x in range(-radius,radius+1):
            for z in range(-radius,radius+1):
                var q:=c+Vector2i(x,z)
                if not nav.region.has_point(q) or nav.is_point_solid(q):continue
                var d:=p.distance_squared_to(Vector2(q))
                if d<distance and sim.unobstructed(p,Vector2(q)):
                    best=q;distance=d
        if distance<INF:return best
    return c
func destination()->Vector2:
    return sim.pen_bounds.get_center()
func sheep_goal(s)->Vector2:
    var g:=destination()
    if visible_clear(s.p,g):return g
    var cells:=nav.get_point_path(closest_cell(s.p),closest_cell(g))
    if cells.size()<2:return g
    var waypoint:Vector2=cells[1]
    for i in range(2,mini(cells.size(),15)):
        if visible_clear(s.p,cells[i]):waypoint=cells[i]
        else:break
    return waypoint
func select():
    var best:=-1e30
    var chosen=null
    for s in sim.sheep:
        if sim.occupancy.has(s.id):continue
        var score:float=s.p.distance_to(destination())*.65-sim.dog.p.distance_to(s.p)*.55
        if s.id==target:score+=9 if not rescue else -12
        if skipped.get(s.id,0)>sim.ticks:score-=90
        if score>best:best=score;chosen=s
    return chosen
func drive(s)->Vector2:
    var g:=sheep_goal(s)
    var direction:Vector2=(g-s.p).normalized()
    if direction.length()<.1:direction=Vector2.UP
    var behind:Vector2=s.p-direction*close_dist
    var radial:Vector2=sim.dog.p-s.p
    if radial.length()<12 and radial.length()>.1 and radial.normalized().dot(-direction)<.4:
        var angle:=radial.angle_to(-direction)
        var arc:Vector2=s.p+radial.normalized().rotated(clampf(angle,-.48,.48))*7.0
        if clear(arc) and sim.unobstructed(arc,s.p):behind=arc
    if not clear(behind) or not sim.unobstructed(behind,s.p):
        var found:=false
        for radius in [4.0,3.0,2.0,1.0]:
            for degrees in [0,15,-15,30,-30,45,-45,60,-60,75,-75,90,-90,105,-105]:
                var p:Vector2=s.p-direction.rotated(deg_to_rad(degrees))*radius
                if clear(p) and sim.unobstructed(p,s.p):
                    behind=p;found=true;break
            if found:break
    behind=Vector2(closest_cell(behind)) if not clear(behind) else behind
    if not visible_clear(sim.dog.p,behind):
        var cells:=nav.get_point_path(closest_cell(sim.dog.p),closest_cell(behind))
        if cells.size()>1:
            var waypoint:Vector2=cells[0] if sim.dog.p.distance_to(cells[0])>.75 else cells[1]
            for i in range(2,mini(cells.size(),12)):
                if visible_clear(sim.dog.p,cells[i]):waypoint=cells[i]
                else:break
            behind=waypoint
    goal=behind
    var delta:Vector2=behind-sim.dog.p
    return delta.normalized()*clampf(delta.length()*.7,.22,1.0 if delta.length()>8 else .8) if delta.length()>.12 else Vector2.ZERO
func run():
    var args=OS.get_cmdline_user_args()
    var id=args[0]
    var limit:=int(args[1]) if args.size()>1 else 30000
    var path:String="res://tools/content/fixtures/alternatives/"+id+".json" if id.ends_with("_trial") else "res://tools/content/fixtures/future/"+id+".json"
    var cfg=JSON.parse_string(FileAccess.get_file_as_string(path))
    sim=Flock.new()
    if not sim.setup(cfg):print("SETUP FAIL ",id);quit(2);return
    path_init()
    var selected=null
    var axis:=Vector2.ZERO
    var events:=0
    var peak:=0
    var changes:=0
    var start:=Time.get_ticks_msec()
    for i in limit:
        if not rescue and sim.occupancy.size()>=ceili(sim.sheep.size()*.94):
            rescue=true
            selected=null
            print("RESCUE mode ",i," pen ",sim.occupancy.size())
        if rescue:
            if selected!=null and i-selected_tick>=720:
                if selected.p.distance_to(selected_origin)<.5 and (sim.dog.p.distance_to(last_dog)<1.0 or sim.dog.p.distance_to(selected.p)<7):
                    skipped[selected.id]=i+1800
                    selected=null
                selected_tick=i
                last_dog=sim.dog.p
                if selected!=null:selected_origin=selected.p
            if selected==null or (sim.occupancy.has(selected.id) and selected.p.y<sim.pen_bounds.end.y-7.0):
                selected=select()
                if selected!=null:
                    target=selected.id
                    changes+=1
                    selected_origin=selected.p
                    selected_tick=i
                    last_dog=sim.dog.p
        else:
            if selected!=null and i-selected_tick>=360:
                if selected.p.distance_to(selected_origin)<.8:
                    skipped[selected.id]=i+900
                    selected=null
                else:
                    selected_tick=i
                    selected_origin=selected.p
            if selected==null or i%300==0 or sim.occupancy.has(selected.id):
                selected=select()
                if selected!=null and selected.id!=target:
                    target=selected.id
                    changes+=1
                    selected_origin=selected.p
                    selected_tick=i
        if i%8==0 or selected==null:axis=drive(selected) if selected!=null else Vector2.ZERO
        if sim.occupancy.size()==sim.sheep.size():axis=Vector2.ZERO
        if sim.step(axis,sim.dog.p.distance_to(goal)>15.0):events+=1
        peak=maxi(peak,sim.occupancy.size())
        if i%3000==0:
            var stage_counts:={}
            for s in sim.sheep:
                var stage:int=sim.passed.get(s.id,0)
                stage_counts[stage]=stage_counts.get(stage,0)+1
            print(id," ticks=",i," pen=",sim.occupancy.size()," peak=",peak," stages=",stage_counts," dog=",sim.dog.p," target=",target," goal=",goal," sheep=",selected.p if selected!=null else Vector2.ZERO)
        if sim.won:break
    var valid:bool=sim.won and sim.occupancy.size()==sim.sheep.size() and events==1
    print("RESULT ",id," won=",valid," sheep=",sim.occupancy.size(),"/",sim.sheep.size()," peak=",peak," ticks=",sim.ticks," events=",events," ms=",Time.get_ticks_msec()-start," target_changes=",changes)
    quit(0 if valid else 1)
