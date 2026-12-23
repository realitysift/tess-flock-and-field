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
