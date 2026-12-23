extends SceneTree
# QA only: real actor/skinned paw samples around a direct release of sprint.
const Actor=preload("res://game/core/actor.gd")
const Flock=preload("res://game/sim/flock.gd")
const Model=preload("res://assets/tess.glb")
func _initialize(): run.call_deferred()
func run():
 var level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
 var clips:Dictionary
 for a in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
  if a.id=="tess": clips=a.clips
 var peak:=0.0
 var square:=0.0
 var samples:=0
 var air:=0
 var worst_gap:=0
 var sink:=0.0
 var bad:=0
 for phase in 24:
  var sim:=Flock.new()
  if not sim.setup(level): quit(2); return
  var actor:=Actor.new()
  root.add_child(actor)
  actor.bind(Model,clips,0)
  actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var rig:Skeleton3D=actor.gesture.rig
  var prev:={}
  var gap:=0
  for tick in range(-40-phase,60):
   sim.advance_dog(Vector2.UP if tick<0 else Vector2.ZERO,tick<0,false)
   actor.update_pose(sim.dog,0)
   actor.player.advance(1.0/60)
   var lowest:=INF
   for label in ["fl","fr","bl","br"]:
    var i:=rig.find_bone("paw_"+label)
    var p:=rig.to_global(rig.get_bone_global_pose(i).origin)
    p.y-=rig.get_bone_global_rest(i).origin.y
    if not p.is_finite(): bad+=1
    if tick>=0:
     lowest=minf(lowest,p.y)
     sink=minf(sink,p.y)
     if absf(p.y)<.005 and absf(prev[label].y)<.005:
      var q:Vector3=prev[label]
      var d:=Vector2(p.x-q.x,p.z-q.z).length()
      peak=maxf(peak,d); square+=d*d; samples+=1
    prev[label]=p
   if tick>=0:
    gap=gap+1 if lowest>.005 else 0
    if gap: air+=1
    worst_gap=maxi(worst_gap,gap)
  if actor.pose!="idle" or sim.dog.speed>.055: bad+=1
  actor.free()
 print("SPRINT_RELEASE samples ",samples," peak_mm ",peak*1000," rms_mm ",sqrt(square/maxi(samples,1))*1000," sink_mm ",sink*1000," airborne ",air," longest ",worst_gap," bad ",bad)
 quit(1 if bad or samples==0 else 0)
