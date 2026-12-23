extends "res://game/art/paw_contact.gd"
# Preserve the braking pass. While banking, limit how far an already
# loaded foot can slide in one physics sample. Only rotate leg bones.
# Never steer the dog, move the root, or alter the timing of touchdown.
const LIMIT:=.040
const REACH:=.055
var prior:={}
var latest:={}
var bank_ticks:=0
var sampled:=false
var offsets:={}
var pending:={}

func arc(a:Vector3,b:Vector3)->Quaternion:
	var spin:=a.cross(b)
	if spin.length_squared()<1e-16: return Quaternion.IDENTITY
	return Quaternion(spin.normalized(),atan2(spin.length(),a.dot(b)))

func solve(upper:int,lower:int,ankle:int,shift:Vector3):
	var hip:=rig.get_bone_global_pose(upper)
	var knee:=rig.get_bone_global_pose(lower)
	var foot:=rig.get_bone_global_pose(ankle)
	var a:=knee.origin-hip.origin
	var b:=foot.origin-knee.origin
	var d:=a+b+shift
	var span:=d.length()
	if span>=a.length()+b.length()-.0001 or span<=absf(a.length()-b.length())+.0001: return
	var along:=(span*span+a.length_squared()-b.length_squared())/(2*span)
	var axis:=d/span
	var bend:=a-axis*axis.dot(a)
	if bend.length_squared()<.00001: return
	var joint:=axis*along+bend.normalized()*sqrt(maxf(0,a.length_squared()-along*along))
	var turn_a:=arc(a,joint)
	var turn_b:=arc(b,d-joint)
	if turn_a.w<.975 or turn_b.w<.975: return
	var thigh:=Basis(turn_a)*hip.basis
	var shin:=Basis(turn_b)*knee.basis
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(upper)).basis
	rig.set_bone_pose_rotation(upper,(parent.inverse()*thigh).get_rotation_quaternion())
	rig.set_bone_pose_rotation(lower,(thigh.inverse()*shin).get_rotation_quaternion())
	rig.set_bone_pose_rotation(ankle,(shin.inverse()*foot.basis).get_rotation_quaternion())

func apply():
	standard()
	if remaining_support>0 and resting<=20: recover()

func standard():
	var frame:=rig.global_transform
	var moved:=frame.origin.distance_squared_to(last.origin)
	var bank:=frame.basis.z.dot(last.basis.z)
	var advance:=moved>.00000001 or bank<.999999
	super.apply()
	if moved>.04 or clip in ["idle","celebrate"]:
		bank_ticks=0
		prior.clear()
		offsets.clear()
		pending.clear()
		latest.clear()
		sampled=false
		return
	if advance:
		# play and seek can emit more than once for one position.
		offsets=pending
		pending={}
		prior=latest
		latest={}
		if sampled and bank<.9999: bank_ticks=36
		elif bank_ticks: bank_ticks-=1
		sampled=true
	for leg in legs:
		var i:=leg.paw
		var point:=rig.get_bone_global_pose(i).origin
		var height:=point.y-leg.floor_y
		var at:=frame*point
		at.y=height
		if bank_ticks and prior.has(i) and absf(height)<.005 and absf(prior[i].y)<.005:
			var diff:Vector3=prior[i]-at
			diff.y=0
			var distance:=diff.length()
			if distance>LIMIT:
				var shift:=diff.limit_length(minf(REACH,distance-LIMIT))
				solve(leg.upper,leg.lower,leg.ankle,frame.basis.inverse()*shift)
				at=frame*rig.get_bone_global_pose(i).origin
				at.y=height
		# Give the lifted paw up to three samples to rejoin its swing.
		# Horizontal only, no planting during flight or landing.
		elif height>.005 and offsets.has(i):
			var ease:Vector3=offsets[i].move_toward(Vector3.ZERO,.019)
			if ease.length_squared()>.00000001:
				solve(leg.upper,leg.lower,leg.ankle,frame.basis.inverse()*ease)
				at=frame*rig.get_bone_global_pose(i).origin
				at.y=height
		var delta:=at-frame*point
		delta.y=0
		if delta.length_squared()>.00000001: pending[i]=delta
		latest[i]=at

# Only after a sprint release. Keep one world-space support sample per
# simulation tick even when play/seek emits several mixer callbacks.
# Do not advance the recovery window while a player stays at rest.
var previous_feet:={}
var feet:={}
var remaining_support:=0
var resting:=0

func step_pose(brake:bool,speed:float):
	if brake: remaining_support=60
	if not remaining_support: return
	if resting>20:
		if speed<=.001: return
		feet={}
	resting=resting+1 if speed<=.001 else 0
	if speed>.001: remaining_support-=1
	previous_feet=feet
	if not remaining_support: clear_support()

func clear_support():
	resting=0
	remaining_support=0
	previous_feet={}
	feet={}

func recover():
	if clip=="celebrate" or turning:
		clear_support()
		return
	var root:=rig.global_transform
	var inv:=root.basis.inverse()
	feet={}
	for leg in legs:
		var i:=leg.paw
		var pos:=rig.get_bone_global_pose(i).origin
		var at:=root*pos
		var h:=pos.y-leg.floor_y
		var prev:Vector3=previous_feet.get(i,at)
		var drift:=prev-at
		drift.y=0
		var shift:=Vector3.ZERO
		var above:=prev.y-root.origin.y-leg.floor_y
		if resting>8:
			# Return diagonally paired paws to the authored idle position.
			var age:=resting-9-(6 if leg==legs[1] or leg==legs[2] else 0)
			if age>=0:
				if age<5:
					shift=inv*drift*(1.0-1.0/(5-age))
					shift.y=.021*sin(PI*(age+1)/6.0)-h
					leg.solve(rig,shift)
				feet[i]=root*rig.get_bone_global_pose(i).origin
				continue
		if remaining_support>4 and previous_feet.has(i) and h<=.014 and above<=.006:
			# Give up the plant before the leg overextends. Lift the toe
			# and follow the stride without moving the actor or the floor.
			if drift.length()>.052:
				shift.y=maxf(0,.014-h)
				shift.z=clampf((inv*drift).z,-.036,.036)
			else:
				shift=inv*drift
				shift.y=-h
		elif h<-.001 or (h<.035 and above>h and above>.006 and above<.060):
			shift.y=-h
		if shift.length_squared()>.00000001:
			leg.solve(rig,shift)
			at=root*rig.get_bone_global_pose(i).origin
		feet[i]=at
