extends Node3D
## A curtain call in the real field. Reuse a few of the flock in a quiet
## composition. The next job or retry always starts with fresh actors.
const MARKS:=[
	Vector3(-1.73,-3.1,-1.06),Vector3(.85,-2.6,1.24),
	Vector3(-2.87,-4.0,1.0),Vector3(-.61,-4.96,-.32),
	Vector3(1.67,-4.15,1.73),Vector3(-2.28,-6.55,-1.4),
	Vector3(.59,-6.18,-.9),Vector3(2.54,-6.64,.35)
]
var rig:Skeleton3D
var dog:Node3D
var elapsed:=0.0
var chest:int
var rest:Vector3
var head:int
var nod:Quaternion
var tilt:Vector3

func settle(game):
	game.field.add_child(self)
	var start:=Vector2(game.sim.level.dog.p[0],game.sim.level.dog.p[1])
	position=Vector3(start.x,game.height(start),start.y)
	game.hero.hide()
	game.hero.position=position
	if game.grounding: game.grounding.hide()
	if game.flock_shadow: game.flock_shadow.enable(false)
	for i in game.flock.size():
		var ewe=game.flock[i]
		if i>=MARKS.size():
			ewe.hide()
			continue
		var point:=start+Vector2(MARKS[i].x,MARKS[i].y)
		ewe.position=Vector3(point.x,game.height(point),point.y)
		ewe.rotation.y=MARKS[i].z
		ewe.player.speed_scale=.75
		ewe.player.play("graze")
		ewe.player.seek(fmod(i*.77,2.0),true)
		ewe.reset_physics_interpolation()
	dog=preload("res://assets/tess.glb").instantiate()
	add_child(dog)
	dog.rotation.y=2.14
	preload("res://game/art/fur.gd").new().dress(dog,"tess",game.world.quality,game.feel.relief,true)
	rig=dog.find_children("*","Skeleton3D",true,false)[0]
	rig.reset_bone_poses()
	lie_down()
	# Only this shot has the lower sun. The farm and its lighting are
	# discarded together on leaving, just like any other finished job.
	var sun:DirectionalLight3D=game.world.sun
	sun.rotation_degrees=Vector3(-13,174,0)
	sun.light_color=Color("ffb472")
	game.world.air.ambient_light_color=Color("ead3c3")
	game.world.air.ambient_light_energy=.55
	game.world.air.fog_light_color=Color("ffbc81")
	game.world.air.fog_density=.009
	game.world.dome.set_shader_parameter("afternoon",false)
	game.world.dome.set_shader_parameter("to_sun",sun.global_basis.z)
	frame(game.get_node("View"))
	reset_physics_interpolation()

func frame(cam:Camera3D):
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	cam.fov=55.0
	var distance:=maxf(1.32,2.30/aspect)
	cam.position=position+Vector3(-.13,.63,distance)
	cam.look_at(position+Vector3(-.245*aspect*distance,.36,0))
	cam.reset_physics_interpolation()

# Work in the model's rest axes. Keep every bone length, tuck the hocks
# beside the hips and stretch both forepaws out along the grass.
func aim(name_:String,child:String,direction:Vector3):
	var i:=rig.find_bone(name_)
	var pose:=rig.get_bone_global_pose(i)
	var now:=rig.get_bone_global_pose(rig.find_bone(child)).origin-pose.origin
	var turn:=Basis(Quaternion(now.normalized(),direction.normalized()))
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i))
	rig.set_bone_pose_rotation(i,(parent.basis.inverse()*turn*pose.basis).orthonormalized().get_rotation_quaternion())

func lie_down():
	chest=rig.find_bone("spine")
	rest=rig.get_bone_pose_position(chest)-Vector3.UP*.243
	rig.set_bone_pose_position(chest,rest)
	for side in ["l","r"]:
		var x:float=-1 if side=="l" else 1
		var f:String="f"+side
		var b:String="b"+side
		aim("upper_"+f,"lower_"+f,Vector3(.048*x,-.16,.058))
		aim("lower_"+f,"ankle_"+f,Vector3(.012*x,.003,-.187))
		aim("ankle_"+f,"paw_"+f,Vector3(0,-.006,-.055))
		aim("upper_"+b,"lower_"+b,Vector3(.06*x,-.104,-.114))
		aim("lower_"+b,"ankle_"+b,Vector3(.012*x,-.045,.189))
		aim("ankle_"+b,"paw_"+b,Vector3(.005*x,-.002,-.113))
		for leg in [f,b]:
			var i:=rig.find_bone("paw_"+leg)
			var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i))
			rig.set_bone_pose_rotation(i,(parent.basis.inverse()*rig.get_bone_global_rest(i).basis).orthonormalized().get_rotation_quaternion())
	aim("tail","tail1",Vector3(.05,-.08,.09))
	aim("tail1","tail2",Vector3(.055,-.05,.10))
	aim("tail2","tail3",Vector3(.08,-.013,.09))
	head=rig.find_bone("head")
	var neck:=rig.get_bone_global_pose(rig.get_bone_parent(head)).basis
	tilt=neck.inverse()*Vector3.RIGHT
	nod=(neck.inverse()*Basis(Vector3.UP,.50)*rig.get_bone_global_pose(head).basis).orthonormalized().get_rotation_quaternion()

func _process(dt):
	elapsed+=dt
	rig.set_bone_pose_position(chest,rest+Vector3.UP*.004*sin(elapsed*2.9))
	rig.set_bone_pose_rotation(head,Quaternion(tilt.normalized(),.04*sin(elapsed*1.35)-.05)*nod)
