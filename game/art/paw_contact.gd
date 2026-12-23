extends RefCounted
## Visual-only support for Tess's 60 Hz downshifts. Bind once after the
## action mixer. No clip seeking, root movement or controller changes.
var rig:Skeleton3D
var mixer:AnimationPlayer
var legs:Array[Leg]=[]
var clip:=""
var last:=Transform3D.IDENTITY
var remaining:=0
var stride:=0.0
var turning:=false
var straight:=0

class Leg:
    var upper:int
    var lower:int
    var ankle:int
    var paw:int
    var floor_y:float
    var bend:float
    var raw:Vector3
    var output:Vector3
    var previous:Vector3
    var planted:Vector3

    func _init(s:Skeleton3D,suffix:String):
        upper=s.find_bone("upper_"+suffix)
        lower=s.find_bone("lower_"+suffix)
        ankle=s.find_bone("ankle_"+suffix)
        paw=s.find_bone("paw_"+suffix)
        bend=1.0 if suffix.begins_with("f") else -1.0
        floor_y=s.get_bone_global_rest(paw).origin.y

    # Solve in the sagittal plane. Preserve the ankle and paw orientations
    # and use rotations only, so the original bone lengths cannot stretch.
    func solve(s:Skeleton3D,shift:Vector3):
        var hip:=s.get_bone_global_pose(upper)
        var knee:=s.get_bone_global_pose(lower)
        var heel:=s.get_bone_global_pose(ankle)
        var a:=knee.origin-hip.origin
        var b:=heel.origin-knee.origin
        var d:=a+b+shift
        var length:=clampf(d.length(),absf(a.length()-b.length())+.0001,a.length()+b.length()-.0001)
        var along:=(length*length+a.length_squared()-b.length_squared())/(2*length)
        var side:=sqrt(maxf(0,a.length_squared()-along*along))*bend
        var axis:=d.normalized()
        var joint:=axis*along+axis.cross(Vector3.RIGHT)*side
        var thigh:=Basis(Vector3.RIGHT,a.signed_angle_to(joint,Vector3.RIGHT))*hip.basis
        var shin:=Basis(Vector3.RIGHT,b.signed_angle_to(axis*length-joint,Vector3.RIGHT))*knee.basis
        var parent:=s.get_bone_global_pose(s.get_bone_parent(upper)).basis
        s.set_bone_pose_rotation(upper,(parent.inverse()*thigh).get_rotation_quaternion())
        s.set_bone_pose_rotation(lower,(thigh.inverse()*shin).get_rotation_quaternion())
        s.set_bone_pose_rotation(ankle,(shin.inverse()*heel.basis).get_rotation_quaternion())

    func sample(s:Skeleton3D,frame:Transform3D,advance:bool,ticks:int,release:bool,sprint:bool):
        if advance:
            previous=raw
            planted=output
        var pos:=s.get_bone_global_pose(paw).origin
        raw=frame*pos
        output=raw
        if ticks==0: return
        var inv:=frame.affine_inverse()
        var anchor:=inv*planted
        var travel:=absf(pos.z-anchor.z)
        var target:=pos
        var prior:=inv*previous
        if release:
            # Never acquire a new plant while steering. Only unwind a
            # previously displaced paw if the authored foot is still low.
            if absf(anchor.y-floor_y)>.005 or absf(pos.y-floor_y)>.005: return
            var residual:=anchor.z-prior.z
            if absf(residual)<.0001 and absf(prior.y-floor_y)<.005: return
            var shift:=Vector3.ZERO
            var dz:=pos.z-anchor.z
            var budget:=minf(.050,.012*ticks)
            # Give back up to 12 mm per tick. If a lateral step cannot be
            # held by the sagittal chain, lift the toe instead of twisting it.
            shift.z=clampf(clampf(dz,-.045,.045)-dz,-budget,budget)
            if Vector2(pos.x-anchor.x,dz+shift.z).length()>.060:
                shift=Vector3.UP*(floor_y+.024-pos.y)
            if shift.length_squared()>.00000001:
                solve(s,shift)
                output=frame*s.get_bone_global_pose(paw).origin
            return
        # Leave the original sprint touchdown alone until weight is on it.
        if sprint and anchor.y>floor_y+.005: return
        var drift:=absf(pos.z-prior.z)
        # Pin a loaded foot inside a 51 mm reach budget, returning up to
        # 9 mm per tick near release. Leave the outgoing toe free to lift.
        var weight:=smoothstep(0,5,ticks)
        var descending:=pos.y<prior.y or (pos.y<=floor_y+.005 and ticks>6)
        var landing:=drift<.063 and pos.y<=floor_y+.024 and descending
        if anchor.y<=floor_y+.005 and pos.y<=floor_y+.032 and travel<.051:
            target.z=move_toward(pos.z,anchor.z,minf(.051,.009*ticks))
            target.y=floor_y
        elif anchor.y>floor_y+.005 and landing and (ticks>4 or drift<.014):
            target.y=floor_y
        else:
            target.y=maxf(pos.y,floor_y+.034*smoothstep(.003,.060,travel))
        # Bound the descent through a rapid handover between support legs.
        target.y=maxf(target.y,minf(pos.y+.055,anchor.y-.052))
        if target.y>floor_y+.005 and travel>.10:
            target.z=move_toward(pos.z,anchor.z,minf(.032,travel-.10)*weight)
        target.y=lerpf(pos.y,target.y,weight)
        if target.distance_squared_to(pos)<.00000001: return
        solve(s,target-pos)
        output=frame*s.get_bone_global_pose(paw).origin

func bind(player:AnimationPlayer,model:Node):
    if model.has_meta(&"tess_paws"): return
    # Signal connections alone do not retain a RefCounted. The model owns
    # this pass for the lifetime of its player and skeleton.
    model.set_meta(&"tess_paws",self)
    mixer=player
    rig=model.find_children("*","Skeleton3D",true,false)[0]
    for suffix in ["fl","fr","bl","br"]: legs.append(Leg.new(rig,suffix))
    mixer.mixer_applied.connect(apply)

func apply():
    var frame:=rig.global_transform
    var next:=mixer.current_animation
    # play and seek can both emit before the actual animation sample.
    # Keep one contact history entry per moving root position.
    var moved:=frame.origin.distance_squared_to(last.origin)
    var advance:=moved>.00000001
    # Require six straight sprint samples before rearming. Steering may
    # finish before the deceleration or interrupt it partway through.
    if frame.basis.z.dot(last.basis.z)<.9999:
        turning=true
        straight=0
    elif advance and next=="sprint" and stride<=sqrt(moved)+.003:
        straight=mini(straight+1,6)
        if straight>=6: turning=false
    else:
        straight=0
    if advance:
        remaining=maxi(remaining-1,0)
        var step:=sqrt(moved)
        if not turning and clip=="sprint" and next==clip and stride-step>.003: remaining=7
        stride=step
    if next!=clip:
        if clip=="sprint" and next=="run":
            if not turning: remaining=10
        elif remaining and next in ["trot","walk","crouch"]:
            if not turning: remaining=13
        else: remaining=0
        clip=next
    if turning:
        remaining=mini(remaining,5)
    if moved>.04:
        remaining=0
        stride=0
    last=frame
    if remaining or clip=="sprint":
        for leg in legs: leg.sample(rig,frame,advance,remaining,turning,next=="sprint")
