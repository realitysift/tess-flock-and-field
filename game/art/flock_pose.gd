extends Node
## One field-local visual pass after movement. No writes to agents, colliders
## or animation resources. Cache joint indices and the lifted pose at spawn.
class Neck:
    var actor:Node3D
    var rig:Skeleton3D
    var head:int
    var raised:Transform3D
    var weight:=-1.0
    var turn:=0.0
    var tuck:=0.0
    var side:=1.0

    func bind(body:Node3D,model:Node3D):
        actor=body
        rig=model.find_children("*","Skeleton3D",true,false)[0]
        head=rig.find_bone("head")
        var spine:=rig.get_bone_parent(head)
        # Draw the neck back into the shoulders while lifting the chin.
        var rest:=rig.get_bone_global_rest(head)
        rest.origin+=Vector3(0,.08,.075)
        rest.basis=Basis(Vector3.RIGHT,.40)*rest.basis
        raised=rig.get_bone_global_rest(spine).affine_inverse()*rest
        var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
        player.mixer_applied.connect(after_clip)

    func after_clip():
        if weight<=0: return
        # All five clips key both channels. Blend from this sample, never
        # from the previous offset. Keep spine bob, ear detail and all feet.
        var pose:=rig.get_bone_pose(head)
        var target:=raised
        if turn>0:
            target.origin+=Vector3(0,-.068*tuck,.031)*turn
            # The spine local Z axis is up.
            target.basis=Basis(Vector3.BACK,.62*turn*(2.0-turn)*side)*target.basis
        rig.set_bone_pose(head,pose.interpolate_with(target,weight))

# The longest ear reaches 26 cm sideways. Start lifting early enough for a
# turning grazer to clear wool with that ear as well as the nose.
const REACH:=.82
# Scan around the tucked nose. A second muzzle can extend .63 * .81 m
# from its own centre. Include the complete .58 m approach range.
const PROBE:=1.10
const CELL:=2.0*PROBE
const OFFSETS:=[Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]
var flock:Array[Neck]=[]
var grid:={}
var positions:=PackedVector2Array()
var tips:=PackedVector2Array()
var next:=PackedInt32Array()

func register(actor:Node3D,model:Node3D):
    if actor.has_meta(&"ewe_neck"): return
    var neck:=Neck.new()
    neck.bind(actor,model)
    actor.set_meta(&"ewe_neck",true)
    flock.append(neck)
    positions.append(Vector2.ZERO)
    tips.append(Vector2.ZERO)
    next.append(-1)

func _physics_process(delta:float):
    # Cell width equals the diameter of the forward search disc, so its
    # bounding square touches at most four cells, including negative space.
    grid.clear()
    for i in flock.size():
        var p:=flock[i].actor.position
        var at:=Vector2(p.x,p.z)
        positions[i]=at
        var z:=flock[i].actor.basis.z
        tips[i]=at-Vector2(z.x,z.z)*.63
        var key:=Vector2i((at/CELL).floor())
        next[i]=grid.get(key,-1)
        grid[key]=i
    for i in flock.size():
        var neck:=flock[i]
        var nose:=tips[i]
        var tucked:=positions[i].lerp(nose,.81)
        var cell:=Vector2i(((tucked-Vector2(PROBE,PROBE))/CELL).floor())
        var best:=REACH*REACH
        var snout:=.58*.58
        var other:=-1
        for shift in OFFSETS:
            var j:int=grid.get(cell+shift,-1)
            while j>=0:
                if j!=i:
                    if tucked.distance_squared_to(positions[j])<PROBE*PROBE:
                        best=minf(best,nose.distance_squared_to(positions[j]))
                        var gap:=tucked.distance_squared_to(positions[j].lerp(tips[j],.81))
                        if gap<snout:
                            snout=gap
                            other=j
                j=next[j]
        var goal:=1.0-smoothstep(.60,REACH,sqrt(best))
        # Opposing heads can meet midway through a lift even when the bodies
        # remain far apart. Finish the tuck before the two muzzles meet.
        var turn:=1.0-smoothstep(.26,.58,sqrt(snout))
        if other>=0 and neck.turn<.04:
            # Both choose the same local side using their relative heading.
            # Hold it through the encounter to avoid flips at the centreline.
            var axis:=(tips[i]-positions[i])-(tips[other]-positions[other])
            neck.side=-1.0 if (positions[i]-positions[other]).cross(axis)<-.02 else 1.0
        # Leave the neck extended for shoulder-to-shoulder encounters.
        var room:=smoothstep(.91,.97,positions[i].distance_to(positions[other])) if other>=0 else 1.0
        neck.tuck=room if neck.turn==0 else move_toward(neck.tuck,room,delta*16)
        neck.turn=turn if neck.weight<0 else move_toward(neck.turn,turn,delta*8.0)
        goal=maxf(goal,turn)
        neck.weight=goal if neck.weight<0 else move_toward(neck.weight,goal,delta*(9.0 if goal>neck.weight else 3.5))
