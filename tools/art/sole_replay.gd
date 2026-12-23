extends "res://game/core/play_test.gd"
## Zero-based ticks from the input edge. Test the flat ground at y=0.
## First Paddock touch replay. Use --fixed-fps 60 and -- --test-profile.
## --strict adds diagnostic thresholds, independent of the comparison in
## turn_test. Projection is a scale estimate, ignoring occlusion and motion
## of the chase camera. No image capture, animation seek or pose override.
const DT:=1.0/60.0
const PAD:=Vector2(170,530)
const UP:=Vector2(0,-84)
const BAND:=0.005

# Evaluate the actual skin, including minor influences. Keep a stable
# vertex between frames even when another toe becomes the lowest.
class Sole:
	var vertices:=[]
	var weights:PackedFloat32Array
	var bones:PackedInt32Array
	var points:PackedVector3Array
	var stride:int
	var skin:Skin
	var joints:=PackedInt32Array()
	var last:={}
	var low:=-1
	var contacts:=0

	func _init(actor,rig:Skeleton3D,part:String):
		var mesh:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
		skin=mesh.skin
		var data:=mesh.mesh.surface_get_arrays(0)
		points=data[Mesh.ARRAY_VERTEX]
		weights=data[Mesh.ARRAY_WEIGHTS]
		bones=data[Mesh.ARRAY_BONES]
		stride=bones.size()/points.size()
		for b in skin.get_bind_count():
			joints.append(rig.find_bone(skin.get_bind_name(b)))
		for i in points.size():
			for j in stride:
				var idx:=i*stride+j
				if weights[idx]>.5 and skin.get_bind_name(bones[idx])=="paw_"+part:
					vertices.append(i)
					break

	func sample(rig:Skeleton3D,view:Camera3D)->Vector3:
		var transforms:Array[Transform3D]=[]
		for b in joints.size():
			transforms.append(rig.global_transform*rig.get_bone_global_pose(joints[b])*skin.get_bind_pose(b))
		var pose:={}
		var bottom:=-1
		var y:=INF
		for v in vertices:
			var p:=Vector3.ZERO
			var total:=0.0
			for j in stride:
				var i:int=v*stride+j
				if weights[i]>0:
					p+=(transforms[bones[i]]*points[v])*weights[i]
					total+=weights[i]
			p/=total
			pose[v]=p
			if p.y<y:
				y=p.y
				bottom=v
		var motion:=Vector3(y,0,0)
		if low>=0:
			var a:Vector3=last[low]
			var b:Vector3=pose[low]
			if absf(a.y)<BAND and absf(b.y)<BAND:
				contacts+=1
				a.y=b.y
				motion.y=a.distance_to(b)
				motion.z=view.unproject_position(a).distance_to(view.unproject_position(b))*540.0/view.get_viewport().get_visible_rect().size.y
		last=pose
		low=bottom
		return motion

func replay(reverse:bool):
	game.begin(0)
	for i in 4: await process_frame
	var view:Camera3D=game.get_node("View")
	view.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rig:Skeleton3D=game.hero.gesture.rig
	var part:="bl" if reverse else "fl"
	var foot:=Sole.new(game.hero,rig,part)
	verify(not foot.vertices.is_empty() and not foot.joints.has(-1),"skin binds "+part)
	if foot.vertices.is_empty() or foot.joints.has(-1): return
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var focus:Vector2=game.hud.action_buttons.crouch.get_global_rect().get_center()
	var start:=62 if reverse else 45
	var floor_y:=INF
	var sink_tick:=-1
	var slip:=0.0
	var slide_tick:=-1
	var pixels:=0.0
	var under:=0
	await physics_frame
	touch(1,PAD,true)
	drag(1,PAD+UP,UP)
	touch(2,sprint,true)
	for t in range(-start,45):
		if t==0:
			verify(game.hero.pose=="sprint" and game.sprint,"sprint before edge")
			touch(2,sprint,false)
			if reverse:
				drag(1,PAD-UP,-2*UP)
				touch(3,focus,true)
			else: touch(1,PAD+UP,false)
			verify(not game.sprint and game.focus==reverse and game.stick.axis==(Vector2.DOWN if reverse else Vector2.ZERO),"input edge")
		game._physics_process(DT)
		await physics_frame
		if t< -1: continue
		var value:=foot.sample(rig,view)
		if not value.is_finite():
			verify(false,"finite skinned pose")
			break
		if t<0: continue
		if value.x<floor_y:
			floor_y=value.x
			sink_tick=t
		if value.x< -BAND: under+=1
		if value.y>slip:
			slip=value.y
			slide_tick=t
			pixels=value.z
	if reverse:
		touch(1,PAD-UP,false)
		touch(3,focus,false)
	verify(foot.contacts>0 and is_finite(floor_y),"measured near-floor pairs "+str(foot.contacts))
	var end:="crouch" if reverse else "idle"
	verify(game.hero.pose==end and game.sim.ticks==start+45 and not game.focus and game.stick.touch==-1,"settled and released "+end)
	print("SOLE ",end," ",part," min_mm %.3f tick %d below_band %d slide_mm %.3f tick %d px540 %.3f"%[floor_y*1000,sink_tick,under,slip*1000,slide_tick,pixels])
	if "--strict" in OS.get_cmdline_user_args():
		verify(floor_y>=-BAND and slip<=.040,"5 mm penetration and 40 mm travel budgets "+end)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await replay(false)
	await replay(true)
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 5: await process_frame
	quit(1 if failures else 0)
