extends "res://tools/art/turn_paws.gd"
## Compare the production binding against the straight brake pass alone.
## Run without --test-profile (the parent accepts integer onset arguments).
var max_shift:=0.
var max_vertical:=0.
var max_angle:=0.
var samples:=0
var changes:=0
var violations:=0
var old:={}

var peak_let_go:=0.
var peak_total:=[0.,0.]
var joints:=PackedInt32Array()
var offsets:=PackedFloat32Array()

func actor_pair(manual:bool)->Array:
	var pair:=super.actor_pair(manual)
	attach(pair[0],true)
	if pair[1].get_child(0).get_meta(&"tess_paws").get_script()!=preload("res://game/core/stance.gd"):
		failures+=1
	old.clear()
	if joints.is_empty():
		var rig:Skeleton3D=pair[1].gesture.rig
		for part in ["fl","fr","bl","br"]:
			for bone in ["upper_","lower_","ankle_","paw_"]:
				joints.append(rig.find_bone(bone+part))
			offsets.append(rig.get_bone_global_rest(joints[-1]).origin.y)
	return pair

func compare(pair:Array)->bool:
	if not super.compare(pair): return false
	var a:Skeleton3D=pair[0].gesture.rig
	var b:Skeleton3D=pair[1].gesture.rig
	for j in 4:
		var paw:=joints[4*j+3]
		var raw:=a.get_bone_global_pose(paw)
		var pose:=b.get_bone_global_pose(paw)
		var diff:=pose.origin-raw.origin
		var change:=diff.length()
		samples+=1
		var here:=[a.to_global(raw.origin),b.to_global(pose.origin)]
		if old.has(paw):
			for k in 2:
				peak_total[k]=maxf(peak_total[k],here[k].distance_to(old[paw][k]))
			if raw.origin.y-offsets[j]>.005:
				peak_let_go=maxf(peak_let_go,here[1].distance_to(old[paw][1])-here[0].distance_to(old[paw][0]))
		old[paw]=here
		if not pose.is_finite() or not is_finite(change): return false
		if change<.00001: continue
		changes+=1
		max_vertical=maxf(max_vertical,absf(diff.y))
		max_shift=maxf(max_shift,change)
		if absf(diff.y)>.00002 or change>.0551 or (absf(raw.origin.y-offsets[j])>.0051 and change>.0361): violations+=1
		if raw.basis.get_rotation_quaternion().angle_to(pose.basis.get_rotation_quaternion())>.002: violations+=1
		for n in 3:
			var bone:=joints[4*j+n]
			var left:=a.get_bone_global_pose(bone)
			var right:=b.get_bone_global_pose(bone)
			if not right.is_finite() or not a.get_bone_pose_position(bone).is_equal_approx(b.get_bone_pose_position(bone)): violations+=1
			max_angle=maxf(max_angle,left.basis.get_rotation_quaternion().angle_to(right.basis.get_rotation_quaternion()))
	return violations==0 and max_angle<=.46

func run():
	super.run()
	print("SUPPORT samples ",samples," modified ",changes," max_mm ",max_shift*1000," height_mm ",max_vertical*1000," angle ",max_angle," release_extra_mm ",peak_let_go*1000," all_peak ",peak_total," violations ",violations)
	if violations or not changes or max_angle>.46: quit(1)
