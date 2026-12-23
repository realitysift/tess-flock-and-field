extends SceneTree
## Regression for Streamside Drive. Intersect actual imported head triangles
## after animation and pose mixing. A clear window does not certify all poses.
const Actor=preload("res://game/core/actor.gd")
const Ewe=preload("res://assets/sheep.glb")
const Coats=preload("res://game/art/ewe_coats.gd")
const Flock=preload("res://game/sim/flock.gd")
const Route=preload("res://game/sim/routes.gd").ROUTES.streamside_drive
const START:=7800
const STOP:=8080
const PAIR:=[14,17]
var faces:=PackedVector3Array()
var bounds:AABB
var boxes:Array[AABB]=[]

func inspect(part:MeshInstance3D):
	var surface:=part.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var idx:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
	var rigid:={}
	for i in v.size():
		if surface[Mesh.ARRAY_WEIGHTS][4*i]<.999: continue
		if part.skin.get_bind_name(surface[Mesh.ARRAY_BONES][4*i])=="head": rigid[i]=true
	for k in range(0,idx.size(),3):
		if not (rigid.has(idx[k]) and rigid.has(idx[k+1]) and rigid.has(idx[k+2])): continue
		var tri:=AABB(v[idx[k]],Vector3.ZERO).expand(v[idx[k+1]]).expand(v[idx[k+2]])
		boxes.append(tri)
		bounds=tri if faces.is_empty() else bounds.merge(tri)
		for m in 3: faces.append(v[idx[k+m]])

func touches(a:Transform3D,b:Transform3D)->bool:
	var local:=b.affine_inverse()*a
	if not (local*bounds).intersects(bounds): return false
	var points:=local*faces
	for j in range(0,points.size(),3):
		var box:=AABB(points[j],Vector3.ZERO).expand(points[j+1]).expand(points[j+2]).grow(.0001)
		if not box.intersects(bounds): continue
		for index in boxes.size():
			if not box.intersects(boxes[index]): continue
			var k:=index*3
			for m in 3:
				var hit=Geometry3D.segment_intersects_triangle(points[j+m],points[j+(m+1)%3],faces[k],faces[k+1],faces[k+2])
				if hit!=null: return true
	return false

func _initialize(): run.call_deferred()

func run():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	var clips:Dictionary
	for item in data.assets:
		if item.id=="sheep": clips=item.clips
	var sim:=Flock.new()
	if clips.is_empty() or not sim.setup(JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/streamside_drive.json"))):
		quit(2)
		return
	var field:=Node3D.new()
	root.add_child(field)
	var actors:=[]
	var heads:=[]
	for ewe in sim.sheep:
		var actor:=Actor.new()
		field.add_child(actor)
		actor.bind(Ewe,clips,0)
		actor.phase=Coats.apply(actor.get_child(0),ewe.id)
		actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if actors.is_empty(): inspect(actor.find_children("*","MeshInstance3D",true,false)[0])
		if actors.size() in PAIR:
			var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
			var bone:=rig.find_bone("head")
			heads.append([rig,bone,rig.get_bone_global_rest(bone).affine_inverse()])
		actors.append(actor)
	if actors.size()!=62 or boxes.size()!=720 or heads.size()!=2:
		print("FAIL review changed job or model")
		field.free()
		quit(2)
		return
	var poses=field.get_node_or_null("FlockPose")
	var pad:=Vector2(170,530)
	var hits:=0
	var samples:=0
	for pt in Route:
		var goal:=Vector2(pt[0],pt[1])
		var strength:float=pt[2] if pt.size()>2 else .4
		for i in 1300:
			var delta:=goal-sim.dog.p
			if delta.length()<.23: break
			var yaw:float=sim.level.dog.yaw
			var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
			var axis:=raw.normalized()*clampf((raw.length()-.085)/.915,0,1)
			sim.step(axis.rotated(-yaw))
			for j in actors.size(): actors[j].update_pose(sim.sheep[j],0)
			if poses: poses._physics_process(1.0/60)
			for actor in actors: actor.player.advance(1.0/60)
			if sim.ticks>=START:
				var pair:Array[Transform3D]=[]
				for h in heads: pair.append(h[0].global_transform*h[0].get_bone_global_pose(h[1])*h[2])
				samples+=1
				if touches(pair[0],pair[1]) or touches(pair[1],pair[0]):
					if hits==0: print("First crossing ",sim.ticks)
					hits+=1
			if sim.ticks==STOP: break
		if sim.ticks==STOP: break
	field.free()
	print("HEAD triangles ",boxes.size()," each, 14/17 samples ",samples," crossings ",hits)
	quit(2 if samples!=STOP-START+1 else 1 if hits else 0)
