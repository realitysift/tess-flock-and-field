extends SceneTree
## Diagnostic companion to game/platform/pressure_test.gd. A common interior
## point proves overlap. A miss cannot exclude other contacts or loose curls.
const Flock=preload("res://game/sim/flock.gd")
const Actor=preload("res://game/core/actor.gd")
const Coats=preload("res://game/art/ewe_coats.gd")
const Ewe=preload("res://assets/sheep.glb")
const CENTRE:=Vector3(0,.48,0)
const RADII:=Vector3(.23,.263,.421)
var clips:Dictionary
var inner:=1.0
var total:=0
var nose_hits:=0
var meetings:=0
var nearest:=INF
var encounter:=""
# Centre of pilot.py's black nose. Each radius is at least 49 mm.
const NOSE:=Vector3(0,.605,-.639)
var closest:=INF
var peak:=0.0
var example:=""
var muzzle:=Vector3.ZERO
var shell:="--shell" in OS.get_cmdline_user_args()
var stride:=1 if "--every-tick" in OS.get_cmdline_user_args() else 6
var vertices:=PackedVector3Array()
var shell_hits:=0
var head_box:=AABB()

func _initialize(): run.call_deferred()

func inspect(mesh:MeshInstance3D)->bool:
    # pilot.py first wool icosphere. Verify its imported triangles, weighting
    # and inscribed radius in unit coordinates before testing posed actors.
    var a:=mesh.mesh.surface_get_arrays(0)
    var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
    var core:={}
    for i in v.size():
        var bone:=mesh.skin.get_bind_name(a[Mesh.ARRAY_BONES][4*i])
        if a[Mesh.ARRAY_WEIGHTS][4*i]<.999: continue
        if bone=="head":
            if v[i].z<muzzle.z: muzzle=v[i]
            if shell and not vertices.has(v[i]): vertices.append(v[i])
        if bone!="spine": continue
        var p:=(v[i]-CENTRE)/RADII
        if absf(p.length()-1)<.0005: core[i]=p
    if shell:
        if vertices.is_empty(): return false
        head_box=AABB(vertices[0],Vector3.ZERO)
        for vtx in vertices: head_box=head_box.expand(vtx)
    var count:=0
    var planes:Array[Plane]=[]
    var edges:={}
    var welded:={}
    for k in range(0,idx.size(),3):
        var i:=idx[k]
        var j:=idx[k+1]
        var l:=idx[k+2]
        if not (core.has(i) and core.has(j) and core.has(l)): continue
        var plane:=Plane(core[i],core[j],core[l])
        planes.append(plane)
        inner=minf(inner,absf(plane.d))
        count+=1
        for e in [Vector2i(i,j),Vector2i(j,l),Vector2i(l,i)]:
            # UV splits may duplicate a position in the imported buffer.
            for index in [e.x,e.y]:
                if not welded.has(v[index]): welded[v[index]]=index
            var x:int=welded[v[e.x]]
            var y:int=welded[v[e.y]]
            var key:=Vector2i(mini(x,y),maxi(x,y))
            edges[key]=edges.get(key,0)+1
    for plane in planes:
        for index in welded.values():
            if plane.distance_to(core[index])*signf(plane.d)>.0001: return false
    print("core faces ",count," edges ",edges.size()," inner radius ",inner," nose ",muzzle)
    return count==320 and edges.size()==480 and edges.values().all(func(n):return n==2) and inner>.96 and muzzle.z<-.65

func pressure(n:int,mirror:int):
    var label:="rail %d mirror %d"%[n,mirror]
    var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
    level.sheep=[]
    level.dog.p=[mirror*5.7,4]
    for i in n:
        var id:="rail-%03d"%i
        level.sheep.append({"id":id,"p":[mirror*(4.3+i%4*.98),-9.45+floori(i/4.0)*.97],"yaw":0})
    replay(level,label,[])

func replay(level:Dictionary,label:String,route:Array):
    var n:int=level.sheep.size()
    var actors:=[]
    var field:=Node3D.new()
    root.add_child(field)
    for entry in level.sheep:
        var id:String=entry.id
        var actor:=Actor.new()
        field.add_child(actor)
        actor.bind(Ewe,clips,0.0)
        actor.phase=Coats.apply(actor.get_child(0),id)
        actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
        var spine:=rig.find_bone("spine")
        var head:=rig.find_bone("head")
        actors.append([actor,rig,spine,head,rig.get_bone_global_rest(spine).affine_inverse(),rig.get_bone_global_rest(head).affine_inverse()])
    var poses=field.get_node("FlockPose")
    var raw_clips:="--raw-clips" in OS.get_cmdline_user_args()
    var sim:=Flock.new()
    if not sim.setup(level): quit(2); return
    var shell_start:=shell_hits
    var before:=total
    var start:=nose_hits
    var frames:=0
    var dest_index:=0
    var steps:=0
    var peak_before:=peak
    var prior_example:=example
    peak=0
    example=""
    var pad:=Vector2(170,530)
    for tick in (360 if route.is_empty() else 1300*route.size()):
        if route.is_empty():
            var drive:=Vector2.UP if tick<112 else (Vector2.DOWN if tick<238 else Vector2.ZERO)
            sim.step(drive,true,false,tick==73)
        else:
            # Match campaign_test and entry_test, including the per-waypoint
            # limit on routes that push against a barrier before backing off.
            while dest_index<route.size() and (steps>=1300 or Vector2(route[dest_index][0],route[dest_index][1]).distance_to(sim.dog.p)<.23):
                dest_index+=1
                steps=0
            if dest_index==route.size(): break
            steps+=1
            var pt=route[dest_index]
            var delta:=Vector2(pt[0],pt[1])-sim.dog.p
            var strength:float=pt[2] if pt.size()>2 else .4
            var yaw:float=level.dog.yaw
            var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
            var axis:=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
            sim.step(axis.rotated(-yaw))
        var transforms:Array[Transform3D]=[]
        var centres:=PackedVector3Array()
        var noses:=PackedVector3Array()
        var snouts:=PackedVector3Array()
        var heads:Array[Transform3D]=[]
        var initial:=total
        var positions:=PackedVector2Array()
        for i in n:
            actors[i][0].update_pose(sim.sheep[i],0)
            positions.append(sim.sheep[i].p)
        if not raw_clips: poses._physics_process(1.0/60)
        for i in n:
            var row=actors[i]
            var rig:Skeleton3D=row[1]
            row[0].player.advance(1.0/60)
            if not route.is_empty() and tick%stride!=0: continue
            var t:Transform3D=rig.global_transform*rig.get_bone_global_pose(row[2])*row[4]
            centres.append(t*CENTRE)
            transforms.append(t.affine_inverse())
            var head:Transform3D=rig.global_transform*rig.get_bone_global_pose(row[3])*row[5]
            noses.append(head*muzzle)
            snouts.append(head*NOSE)
            if shell: heads.append(head)
            for j in i:
                var d:=positions[i].distance_to(positions[j])
                closest=minf(closest,d)
                if d>1.6: continue
                var gap:=snouts[i].distance_squared_to(snouts[j])
                if gap<nearest:
                    nearest=gap
                    encounter="%s tick %d pair %d/%d"%[label,tick+1,i,j]
                if gap<.084*.084: meetings+=1
                for pair in [Vector2i(i,j),Vector2i(j,i)]:
                    var point:=transforms[pair.x]*noses[pair.y]
                    if ((point-CENTRE)/RADII).length()<inner: nose_hits+=1
                    if shell:
                        # All rigid head vertices, one hit per directed pair and sample.
                        var relative:=transforms[pair.x]*heads[pair.y]
                        if not (relative*head_box).intersects(AABB(CENTRE-RADII,2*RADII)): continue
                        for vertex in vertices:
                            if ((relative*vertex-CENTRE)/RADII).length_squared()<inner*inner:
                                shell_hits+=1
                                break
                if d>.88: continue
                var margin:=0.0
                for k in range(2,9):
                    var p:=centres[i].lerp(centres[j],k*.1)
                    var u:=((transforms[i]*p-CENTRE)/RADII).length()
                    var v:=((transforms[j]*p-CENTRE)/RADII).length()
                    margin=maxf(margin,inner-maxf(u,v))
                if margin>0:
                    total+=1
                    if margin>peak:
                        peak=margin
                        example="%s tick %d pair %d/%d spacing %.4f m"%[label,tick+1,i,j,d]
        if total>initial: frames+=1
        if sim.won: break
    print(label," ticks ",sim.ticks," won ",sim.won," torso pair-samples ",total-before," affected samples ",frames," muzzle samples ",nose_hits-start," lower bound mm ",peak*RADII.x*1000," ",example)
    if shell: print("Head vertices ",vertices.size()," pair-samples ",shell_hits-shell_start)
    if peak_before>peak:
        peak=peak_before
        example=prior_example
    field.free()
    if not route.is_empty() and not sim.won:
        push_error("Incomplete route "+label)
        incomplete=true

var incomplete:=false

func run():
    var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
    for entry in data.assets:
        if entry.id=="sheep": clips=entry.clips
    var model:=Ewe.instantiate()
    var ok:=inspect(model.find_children("*","MeshInstance3D",true,false)[0])
    model.free()
    if not ok: quit(2); return
    if "--routes" in OS.get_cmdline_user_args():
        print("Contact stride ",stride,", poses advanced every tick")
        var routes:Dictionary=preload("res://game/sim/routes.gd").ROUTES
        var selected:=Array(OS.get_cmdline_user_args())
        selected.erase("--routes")
        selected.erase("--raw-clips")
        selected.erase("--shell")
        selected.erase("--every-tick")
        if selected.is_empty(): selected=routes.keys()
        for id in selected:
            if not routes.has(id): quit(2); return
            var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/"+id+".json"))
            replay(level,id,routes[id])
    else:
        for count in [8,16,32]:
            for side in [-1,1]: pressure(count,side)
    if shell: print("All head pair-samples ",shell_hits)
    print("Nose centres under 84 mm ",meetings," min mm ",sqrt(nearest)*1000," ",encounter)
    print("FLEECE minimum spacing ",closest," torso pair-samples ",total," muzzle samples ",nose_hits)
    print("Largest witnessed common interior ball >= %.2f mm at "%(peak*RADII.x*1000),example)
    # Diagnostic only. Return a distinct result for overlap vs invalid fixture.
    quit(2 if incomplete else 1 if total or nose_hits or shell_hits or meetings else 0)
