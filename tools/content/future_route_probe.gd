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
func _initialize():
    run.call_deferred()
func clear(p:Vector2)->bool:
    return sim.constrained(p,.65).distance_to(p)<.005
func path_init():
    nav.region=Rect2i(-81,-76,163,153)
    nav.cell_size=Vector2.ONE
    nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    nav.update()
    for x in range(-81,82):
        for z in range(-76,77):
            if not clear(Vector2(x,z)): nav.set_point_solid(Vector2i(x,z),true)
func closest_cell(p:Vector2)->Vector2i:
    var c:=Vector2i(p.round()).clamp(Vector2i(-81,-76),Vector2i(81,76))
    if not nav.is_point_solid(c):return c
    for radius in range(1,7):
        for x in range(-radius,radius+1):
            for z in range(-radius,radius+1):
                var q:=c+Vector2i(x,z)
                if nav.region.has_point(q) and not nav.is_point_solid(q):return q
    return c
func pen_goal(s)->Vector2:
    var gap=sim.gaps.back()
    var mid:Vector2=(gap[0]+gap[1])*.5
    # Approach the pen through its proper open frontage even if sheep stray behind it.
    if s.p.y<mid.y+0.7 and not sim.inside(s.p):
        if absf(s.p.x-mid.x)>27:
            return Vector2(s.p.x,mid.y+5) if s.p.y<mid.y+4 else mid+Vector2(0,4)
        return mid+Vector2(-32 if s.p.x<mid.x else 32,5)
    return mid+Vector2(0,-8)
func sheep_goal(s)->Vector2:
    var stage:int=sim.passed.get(s.id,0)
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
        var stage:int=sim.passed.get(s.id,0)
        var g:=sheep_goal(s)
        # Work rear groups first and stay on nearby animals.
        var score:float=-stage*1000 -sim.dog.p.distance_to(s.p)*.55+s.p.distance_to(g)*.35
        if s.id==target:score+=3
        if score>best:best=score;chosen=s
    return chosen
func drive(s)->Vector2:
    var g:=sheep_goal(s)
    var direction:Vector2=(g-s.p).normalized()
    if direction.length()<.1:direction=Vector2.UP
    var behind:Vector2=s.p-direction*4.7
    # If approaching from the wrong side, arc around rather than charge through.
    var radial:Vector2=sim.dog.p-s.p
    if radial.length()<12 and radial.normalized().dot(-direction)<.4:
        var side:=1.0 if radial.dot(direction.orthogonal())>=0 else -1.0
        var arc:Vector2=s.p+(radial.normalized().lerp(direction.orthogonal()*side,.7)+(-direction)*.35).normalized()*7.8
        if clear(arc):behind=arc
    if not clear(behind):
        var found:=false
        for radius in [4.5,3.8,3.0,2.0,1.0]:
            for degrees in [0,20,-20,40,-40,65,-65,90,-90]:
                var p:Vector2=s.p-direction.rotated(deg_to_rad(degrees))*radius
                if clear(p):
                    behind=p;found=true;break
            if found:break
    behind=Vector2(closest_cell(behind)) if not clear(behind) else behind
    if not sim.unobstructed(sim.dog.p,behind):
        var cells:=nav.get_point_path(closest_cell(sim.dog.p),closest_cell(behind))
        if cells.size()>1:
            var waypoint:Vector2=cells[1]
            for i in range(2,mini(cells.size(),12)):
                if sim.unobstructed(sim.dog.p,cells[i]):waypoint=cells[i]
                else:break
            behind=waypoint
    goal=behind
    var delta:Vector2=behind-sim.dog.p
    return delta.normalized()*clampf(delta.length()*.7,.22,1.0 if delta.length()>10 else .55) if delta.length()>.12 else Vector2.ZERO
func run():
    var args=OS.get_cmdline_user_args()
    var id=args[0]
    var limit:=int(args[1]) if args.size()>1 else 30000
    var cfg=JSON.parse_string(FileAccess.get_file_as_string("res://tools/content/fixtures/future/"+id+".json"))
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
        if selected==null or i%120==0 or sim.occupancy.has(selected.id):
            selected=select()
            if selected!=null and selected.id!=target:target=selected.id;changes+=1
        if i%12==0 or selected==null:axis=drive(selected) if selected!=null else Vector2.ZERO
        if sim.step(axis):events+=1
        peak=maxi(peak,sim.occupancy.size())
        if i%3000==0:
            var stage_counts:={}
            for s in sim.sheep:
                var stage:int=sim.passed.get(s.id,0)
                stage_counts[stage]=stage_counts.get(stage,0)+1
            print(id," ticks=",i," pen=",sim.occupancy.size()," peak=",peak," stages=",stage_counts," dog=",sim.dog.p," target=",target," goal=",goal)
        if sim.won:break
    var valid:bool=sim.won and sim.occupancy.size()==sim.sheep.size() and events==1
    print("RESULT ",id," won=",valid," sheep=",sim.occupancy.size(),"/",sim.sheep.size()," peak=",peak," ticks=",sim.ticks," events=",events," ms=",Time.get_ticks_msec()-start," target_changes=",changes)
    quit(0 if valid else 1)
