extends MultiMeshInstance3D
## A single directional shadow draw for the flock. The lit pass still uses
## the original skinned models. Each part follows a bone in the current
## animation sample, including head turns and the four independent hooves.
const BONES=[&"spine",&"head",&"fl_hoof",&"fr_hoof",&"bl_hoof",&"br_hoof",&"head"]
const PARTS=7
var rigs:Array[Skeleton3D]=[]
var bodies:Array[MeshInstance3D]=[]
var ids:=PackedInt32Array()
var offsets:Array[Transform3D]=[]
var active:=false

func bind(flock:Array)->bool:
	if flock.is_empty() or multimesh!=null: return false
	for actor in flock:
		var bones=actor.find_children("*","Skeleton3D",true,false)
		var shapes=actor.find_children("*","MeshInstance3D",true,false)
		if bones.size()!=1 or shapes.size()!=1: return false
		rigs.append(bones[0])
		bodies.append(shapes[0])
	var rig:=rigs[0]
	for n in BONES:
		var i:=rig.find_bone(n)
		if i<0: return false
		ids.append(i)
		var centre:=Vector3(0,.48,0)
		var size:=Vector3(.268,.304,.482)
		if ids.size()==PARTS: # Ear span, on the same bone as the muzzle.
			centre=Vector3(0,.733,-.451)
			size=Vector3(.267,.052,.059)
		elif n==&"head":
			centre=Vector3(0,.666,-.483)
			size=Vector3(.132,.153,.216)
		elif n!=&"spine":
			centre=rig.get_bone_global_rest(i).origin+Vector3.UP*.14
			size=Vector3(.049,.184,.058)
		offsets.append(rig.get_bone_global_rest(i).affine_inverse()*Transform3D(Basis.from_scale(size),centre))
	var ball:=SphereMesh.new()
	ball.radius=1
	ball.height=2
	ball.radial_segments=8
	ball.rings=4
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=ball
	multimesh.instance_count=rigs.size()*PARTS
	process_priority=20
	set_process(false)
	visible=false
	return true

func enable(value:bool):
	if active==value: return
	active=value
	for body in bodies:
		# Balanced, dense fields only. Let the renderer select imported
		# detail by projected size. Keep the original rig and near mesh.
		body.lod_bias=.45 if active else 1.
		body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if active else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if active: sync()
	visible=active
	set_process(active)

func sync():
	# MultiMesh transforms are field-local. Use interpolated roots once,
	# after the idle AnimationPlayer samples. Never interpolate a second time.
	var inv:=global_transform.affine_inverse()
	var batch:=multimesh
	var slot:=0
	for rig in rigs:
		var xform:=inv*rig.get_global_transform_interpolated()
		for k in PARTS:
			batch.set_instance_transform(slot,xform*rig.get_bone_global_pose(ids[k])*offsets[k])
			slot+=1

func _process(_dt):
	sync()
