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

# A sharp turn out of gallop needs an earlier toe lift than a straight
# brake. Track one world-space anchor per paw and per moving physics
# sample, including when play/seek causes a second mixer callback.
var pivot_prior:={}
var pivot_now:={}
var pivot_decay:=0
var steering_ticks:=0
var contact_age:={}
var prior_age:={}


func apply():
    var frame:=rig.global_transform
    var next:=mixer.current_animation
    # play and seek can both emit before the actual animation sample.
    # Keep one contact history entry per moving root position.
    var moved:=frame.origin.distance_squared_to(last.origin)
    var bank:=frame.basis.z.dot(last.basis.z)
    # Keep pivot support in each forward gait. Even a long stagger
    # between lifting Sprint and reversing must not drop the toe lift.
    var loaded:=clip in ["sprint","run","trot","walk"] or (remaining>0 and not turning)
    var advance:=moved>.00000001
    if moved>.04 or next in ["idle","celebrate"]:
        pivot_decay=0
        steering_ticks=0
        contact_age.clear()
        prior_age.clear()
        pivot_prior.clear()
        pivot_now.clear()
    elif (advance or bank<.999999) and (pivot_decay>0 or loaded or next=="sprint"):
        prior_age=contact_age
        contact_age={}
        pivot_prior=pivot_now
        pivot_now={}
        # A sustained bank can blend down to walk and back into gallop
        # after the yaw stops. Guard the new stance through that blend.
        # Brief taps and the low Focus gait keep their short handoff.
        if bank<.9985 and bank>.96 and (pivot_decay>0 or loaded):
            steering_ticks=mini(steering_ticks+1,5)
            pivot_decay=36 if steering_ticks==5 and next!="crouch" else 10
        else:
            steering_ticks=0
            if pivot_decay: pivot_decay-=1
    # Require six straight sprint samples before rearming. Steering may
    # finish before the deceleration or interrupt it partway through.
    if bank<.9999:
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
    if pivot_decay: pivot()
    elif clip in ["sprint","run","trot","walk"] or remaining>0:
        for leg in legs:
            pivot_now[leg.paw]=frame*rig.get_bone_global_pose(leg.paw).origin

func aim_leg(a:Vector3,b:Vector3)->Quaternion:
    var spin:=a.cross(b)
    if spin.length_squared()<1e-16: return Quaternion.IDENTITY
    return Quaternion(spin.normalized(),atan2(spin.length(),a.dot(b)))

# Rotate the two bones around the existing knee plane and counterrotate
# the ankle. Clamp reach for a lifting toe. Banking can decline a shift.
func solve(upper:int,lower:int,ankle:int,shift:Vector3,allow_lift:=false):
    var hip:=rig.get_bone_global_pose(upper)
    var knee:=rig.get_bone_global_pose(lower)
    var foot:=rig.get_bone_global_pose(ankle)
    var a:=knee.origin-hip.origin
    var b:=foot.origin-knee.origin
    var d:=a+b+shift
    var span:=d.length()
    if span<.0001: return
    var safe:=clampf(span,absf(a.length()-b.length())+.0001,a.length()+b.length()-.0001)
    if allow_lift:
        span=safe
        d=d.normalized()*span
    elif safe!=span: return
    var along:=(span*span+a.length_squared()-b.length_squared())/(2*span)
    var axis:=d/span
    var bend:=a-axis*axis.dot(a)
    if bend.length_squared()<.00001: return
    var joint:=axis*along+bend.normalized()*sqrt(maxf(0,a.length_squared()-along*along))
    var turn_a:=aim_leg(a,joint)
    var turn_b:=aim_leg(b,d-joint)
    if turn_a.w<.975 or turn_b.w<.975: return
    var thigh:=Basis(turn_a)*hip.basis
    var shin:=Basis(turn_b)*knee.basis
    var parent:=rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
    rig.set_bone_pose_rotation(upper,(parent.inverse()*thigh).get_rotation_quaternion())
    rig.set_bone_pose_rotation(lower,(thigh.inverse()*shin).get_rotation_quaternion())
    rig.set_bone_pose_rotation(ankle,(shin.inverse()*foot.basis).get_rotation_quaternion())


func pivot():
    var root:=rig.global_transform
    var inverse:=root.basis.inverse()
    for leg in legs:
        var i:=leg.paw
        var pos:=rig.get_bone_global_pose(i).origin
        var world:=root*pos
        var h:=pos.y-leg.floor_y
        var prev:Vector3=pivot_prior.get(i,world)
        var prev_h:=prev.y-root.origin.y-leg.floor_y
        var drift:=prev-world
        drift.y=0
        var horizontal:=inverse*drift
        var lift:=0.0
        var distance:=drift.length()
        if h<.029:
            var shift:=Vector3.ZERO
            if pivot_prior.has(i) and absf(prev_h)<.006:
                # Even at small displacements the toes twist about the
                # paw centre. Release after five loaded steps at most.
                if prior_age.get(i,0)<5 and distance<minf(.035,.014*pivot_decay):
                    shift=horizontal
                else:
                    lift=.012
                    shift=horizontal.limit_length(.015)
            elif h>.012 and (prev_h<=h or prev_h>.060): lift=h
            if pivot_decay<3 and h>.005: lift=h
            shift.y=lift-h
            if shift.length_squared()>.00000001:
                solve(leg.upper,leg.lower,leg.ankle,shift.limit_length(.055),true)
        pivot_now[i]=root*rig.get_bone_global_pose(i).origin
        if absf(pivot_now[i].y-root.origin.y-leg.floor_y)<.006:
            contact_age[i]=prior_age.get(i,0)+1
        else: contact_age[i]=0
