extends RefCounted
## Use the authored GLB neck, face and ear rotations after locomotion mixing.
## The base player retains sole control of root, shoulders, legs and stride.
var rig:Skeleton3D
var tracks:={}
var clip:Animation
var current:=""
var elapsed:=0.0
# Extra yaw shared by neck and head so the dog can watch the flock.
var look:=0.0
var tuck:=0.0

func bind(player:AnimationPlayer,model:Node):
	rig=model.find_children("*","Skeleton3D")[0]
	for name_ in ["bark","nip"]:
		var anim:=player.get_animation(name_)
		var indices:={}
		for i in anim.get_track_count():
			var path:=anim.track_get_path(i)
			if anim.track_get_type(i)!=Animation.TYPE_ROTATION_3D or path.get_subname_count()!=1: continue
			var bone:=path.get_subname(0)
			if bone in ["neck","head","jaw","ear_l","ear_r"] and rig.find_bone(bone)>=0:
				indices[i]=rig.find_bone(bone)
		tracks[name_]=indices
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	player.mixer_applied.connect(apply)

func start(player:AnimationPlayer,name_:String):
	elapsed=0
	current=name_
	clip=player.get_animation(name_) if tracks.has(name_) else null

func tick():
	if not clip: return
	elapsed+=1.0/60.0
	if elapsed>=clip.length:
		clip=null
		current=""

func apply():
	if absf(look)>.002 or tuck>.002:
		for step in [["neck",.45],["head",.55]]:
			var idx:=rig.find_bone(step[0])
			var parent:=rig.get_bone_global_pose(rig.get_bone_parent(idx)).basis.orthonormalized()
			var whole:=rig.get_bone_global_pose(idx).basis.orthonormalized()
			# Reach forward from the neck while keeping her gaze level.
			var tilt:=Basis(Vector3.RIGHT,tuck*(-.17 if step[0]=="neck" else .15))
			var aim:=Basis(Vector3.UP,look*step[1])*tilt
			rig.set_bone_pose_rotation(idx,(parent.inverse()*aim*whole).get_rotation_quaternion())
	if not clip: return
	var weight:=smoothstep(.0,.065,minf(elapsed,clip.length-elapsed))
	for track in tracks[current]:
		var idx:int=tracks[current][track]
		var rotation:=clip.rotation_track_interpolate(track,elapsed)
		rig.set_bone_pose_rotation(idx,rig.get_bone_pose_rotation(idx).slerp(rotation,weight))
