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
var close_dist:=4.0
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
    var b=sim.level.bounds
    nav.region=Rect2i(int(b[0])+1,int(b[1])+1,int(b[2]-b[0])-1,int(b[3]-b[1])-1)
    nav.cell_size=Vector2.ONE
    nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    nav.update()
    for x in range(nav.region.position.x,nav.region.end.x):
        for z in range(nav.region.position.y,nav.region.end.y):
            if not clear(Vector2(x,z)): nav.set_point_solid(Vector2i(x,z),true)
func visible_clear(a:Vector2,b:Vector2)->bool:
    if not sim.unobstructed(a,b):return false
    var steps:=ceili(a.distance_to(b)/.5)
    for i in range(2,steps):
        var p:=a.lerp(b,float(i)/steps)
        if not clearance(p,.42):return false
    return true
func closest_cell(p:Vector2)->Vector2i:
    var c:=Vector2i(p.round()).clamp(nav.region.position,nav.region.end-Vector2i.ONE)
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
func pen_goal(s)->Vector2:
    var gap=sim.gaps.back()
    var mid:Vector2=(gap[0]+gap[1])*.5
    var half:float=sim.pen_bounds.size.x*.5
    var side:float=-1 if s.p.x<mid.x else 1
    # If alongside the pen, move around its outer edge toward the entrance.
    if s.p.y<mid.y+2 and absf(s.p.x-mid.x)>half-.4:
        return Vector2(mid.x+side*(half+5),mid.y+6)
    if s.p.y<sim.pen_bounds.position.y and not sim.inside(s.p):
        return Vector2(mid.x+side*(half+5),s.p.y)
    if s.p.y<mid.y+3 and absf(s.p.x-mid.x)>gap[0].distance_to(gap[1])*.5-1.0 and not sim.inside(s.p):
        return Vector2(mid.x,mid.y+4)
    return mid+Vector2(0,-8)
func physical_stage(s)->int:
    var stage:=0
    for i in range(sim.gaps.size()-1):
        var mid:Vector2=(sim.gaps[i][0]+sim.gaps[i][1])*.5
        if s.p.y<mid.y-.4:stage=i+1
        else:break
    return stage
func sheep_goal(s)->Vector2:
    var stage:int=physical_stage(s)
    if stage>=sim.gaps.size()-1:return pen_goal(s)
    var gap=sim.gaps[stage]
    var mid:Vector2=(gap[0]+gap[1])*.5
    var g:=mid+Vector2(0,-4)
    if absf(s.p.x-mid.x)>(gap[0].distance_to(gap[1])*.5-2) and s.p.y<mid.y+6:
        g=Vector2(mid.x,mid.y+4)
    return g
func select():
    var best:=-1e30
    var chosen=null
    for s in sim.sheep:
        if sim.occupancy.has(s.id):continue
        var stage:int=physical_stage(s)
        var g:=sheep_goal(s)
        # Work rear groups first and stay on nearby animals.
        var score:float=-stage*18 -sim.dog.p.distance_to(s.p)*.75+s.p.distance_to(g)*.35
        if s.id==target:score+=6
        if skipped.get(s.id,0)>sim.ticks:score-=700
        if score>best:best=score;chosen=s
    return chosen
func drive(s)->Vector2:
    var g:=sheep_goal(s)
    var direction:Vector2=(g-s.p).normalized()
    if direction.length()<.1:direction=Vector2.UP
    var behind:Vector2=s.p-direction*close_dist
    # If approaching from the wrong side, arc around rather than charge through.
    var radial:Vector2=sim.dog.p-s.p
    if radial.length()<9 and radial.normalized().dot(-direction)<.1:
        var side:=1.0 if radial.dot(direction.orthogonal())>=0 else -1.0
        var arc:Vector2=s.p+(radial.normalized().lerp(direction.orthogonal()*side,.7)+(-direction)*.35).normalized()*7.8
        if clear(arc) and sim.unobstructed(arc,s.p):behind=arc
    if not clear(behind) or not sim.unobstructed(behind,s.p):
        var found:=false
        for radius in [4.5,3.8,3.0,2.0,1.0]:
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
    return delta.normalized()*clampf(delta.length()*.65,.22,1.0 if delta.length()>10 else .68) if delta.length()>.12 else Vector2.ZERO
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
        if selected!=null and i-selected_tick>=360:
            if selected.p.distance_to(selected_origin)<.8:
                skipped[selected.id]=i+900
                selected=null
            else:
                selected_tick=i
                selected_origin=selected.p
        if selected==null or i%180==0 or sim.occupancy.has(selected.id):
            selected=select()
            if selected!=null and selected.id!=target:
                target=selected.id
                changes+=1
                selected_origin=selected.p
                selected_tick=i
        if i%12==0 or selected==null:axis=drive(selected) if selected!=null else Vector2.ZERO
        if sim.step(axis):events+=1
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
