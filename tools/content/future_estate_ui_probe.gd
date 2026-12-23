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
        if s.id==target:score+=9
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
    var Profile=preload("res://game/core/profile.gd")
    var profile=Profile.new("user://fields-test.json")
    for j in Profile.campaign():
        if j.order<=16:profile.best[j.id]=1
    if not profile.save():print("FAIL fixture seed");quit(2);return
    var game=load("res://game/core/field.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    for i in 3:await process_frame
    game.command("play")
    for i in 3:await process_frame
    if game.sim.level.id!="estate_roundup":print("FAIL unlock ",game.sim.level.id);quit(2);return
    sim=game.sim
    path_init()
    var selected=null
    var axis:=Vector2.ZERO
    var pad:=Vector2(170,530)
    var touch:=InputEventScreenTouch.new()
    touch.index=3;touch.pressed=true;touch.position=pad
    root.push_input(touch,true)
    for i in 90000:
        var secure:bool=selected!=null and sim.occupancy.has(selected.id) and selected.p.y<sim.pen_bounds.end.y-7.0
        if selected!=null and i-selected_tick>=600:
            if selected.p.distance_to(selected_origin)<.8 and sim.dog.p.distance_to(selected.p)<10:
                skipped[selected.id]=i+900
                selected=null
            else:
                selected_tick=i
                selected_origin=selected.p
        if selected==null or secure or (i%300==0 and not sim.occupancy.has(selected.id)):
            selected=select()
            if selected!=null and selected.id!=target:
                target=selected.id
                selected_origin=selected.p
                selected_tick=i
        if i%8==0 or selected==null:
            axis=drive(selected) if selected!=null else Vector2.ZERO
            var drag:=InputEventScreenDrag.new()
            drag.index=3
            drag.position=pad+axis.normalized().rotated(game.yaw)*84*(.085+.915*axis.length()) if axis.length()>0 else pad
            root.push_input(drag,true)
        game.command("sprint",sim.dog.p.distance_to(goal)>15.0)
        game._physics_process(1.0/60)
        if i%3000==0:print("ESTATE UI ",i," pen ",sim.occupancy.size())
        if sim.won:break
    for i in 70:game._physics_process(1.0/60)
    var copy=Profile.new("user://fields-test.json")
    var ok:bool=sim.won and sim.occupancy.size()==120 and game.screen=="results" and copy.best.has("estate_roundup") and game.jobs[17].unlocked
    print("ESTATE UI RESULT ",ok," pen ",sim.occupancy.size()," screen ",game.screen," saved ",copy.best.has("estate_roundup")," next ",game.jobs[17].unlocked)
    game.sound.cue("pause",{})
    game.sound.cue("ambience",{"enabled":false})
    game.queue_free()
    for i in 3:await process_frame
    quit(0 if ok else 1)
