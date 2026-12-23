extends SceneTree
# Diagnostic posed mesh export for private offline visual inspection.
# Does not change any gameplay inputs or source. Isolates the two animals.
const Flock=preload("res://game/sim/flock.gd")
const Actor=preload("res://game/core/actor.gd")
const Ewe=preload("res://assets/sheep.glb")
const Coats=preload("res://game/art/ewe_coats.gd")
const Routes=preload("res://game/sim/routes.gd").ROUTES
var dest:=OS.get_environment("FIELDS_QA_EXPORT")
func _initialize(): run.call_deferred()
func write_mesh(f:FileAccess,actor:Node3D,label:String,offset:int)->int:
 var mesh:MeshInstance3D=actor.find_children("*","MeshInstance3D",true,false)[0]
 var rig:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
 rig.force_update_all_bone_transforms()
 var arrays:=mesh.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var inds:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var stride:=bones.size()/verts.size()
 f.store_line("o "+label)
 for i in verts.size():
  var p:=Vector3.ZERO
  for j in stride:
   var bind:=bones[i*stride+j]
   var wt:=weights[i*stride+j]
   if wt<=0: continue
   var bone:=rig.find_bone(mesh.skin.get_bind_name(bind))
   if bone<0: bone=mesh.skin.get_bind_bone(bind)
   p+=rig.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(bind)*verts[i]*wt
  p=rig.global_transform*p
  # Convert Y-up Godot into Z-up Blender.
  f.store_line("v %.8f %.8f %.8f"%[p.x,-p.z,p.y])
 for i in range(0,inds.size(),3):
  f.store_line("f %d %d %d"%[offset+inds[i]+1,offset+inds[i+1]+1,offset+inds[i+2]+1])
 return offset+verts.size()

func run():
 var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/orchard_edge.json"))
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
 var clips:Dictionary={}
 for entry in manifest.assets:
  if entry.id=="sheep": clips=entry.clips
 var sim:=Flock.new()
 if not sim.setup(level) or dest.is_empty(): quit(2);return
 var actors:=[]
 for index in [20,21]:
  var actor=Actor.new()
  root.add_child(actor)
  actor.bind(Ewe,clips,0.0)
  actor.phase=Coats.apply(actor.get_child(0),sim.sheep[index].id)
  actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  actors.append(actor)
 for point in Routes.orchard_edge:
  var target:=Vector2(point[0],point[1])
  var strength:float=point[2] if point.size()>2 else .4
  for i in 1300:
   var delta:=target-sim.dog.p
   if delta.length()<.23: break
   var pad:=Vector2(170,530)
   var yaw:float=level.dog.yaw
   var raw:=(pad+delta.normalized().rotated(yaw)*84*(.085+.915*strength)-pad)/84
   sim.step((raw.normalized()*clampf((raw.length()-.085)/.915,0,1)).rotated(-yaw))
   for a in 2:
    actors[a].update_pose(sim.sheep[20+a],0)
    actors[a].player.advance(1.0/60)
   if sim.ticks in [7645,7657,7669]:
    var f:=FileAccess.open(dest+"/pose-%d.obj"%sim.ticks,FileAccess.WRITE)
    var count:=write_mesh(f,actors[0],"sheep_20",0)
    write_mesh(f,actors[1],"sheep_21",count)
    print("POSE ",sim.ticks," centre distance ",sim.sheep[20].p.distance_to(sim.sheep[21].p)," vertices per sheep ",count)
   if sim.ticks>=7669:
    for actor in actors: actor.free()
    quit(0);return
 quit(1)
