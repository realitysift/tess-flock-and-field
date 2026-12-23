extends SceneTree
## First Paddock regression. Compare the actual skinned pose across 24
## sprint phases. No action overlay or manual placement of the dog.
const Model=preload("res://assets/tess.glb")
const Actor=preload("res://game/core/actor.gd")
const Flock=preload("res://game/sim/flock.gd")
const Stick=preload("res://game/core/stick.gd")
var level:Dictionary
var clips:Dictionary
var failures:=0
var samples:=0

func _initialize(): run.call_deferred()

func probe(px:int,hold:int,sprinting:bool,starts:int,reverse:=false):
	var peak:=0.0
	var square:=0.0
	var pairs:=0
	var switches:=0
	var clipped:=0
	var raw_switches:=0
	var bad_pose:=0
	for k in starts:
		var sim:=Flock.new()
		if not sim.setup(level): failures+=1;return
		var actor:=Actor.new()
		root.add_child(actor)
		actor.bind(Model,clips,0)
		actor.player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rig:Skeleton3D=actor.gesture.rig
		var paws:=[]
		var last:={}
		for suffix in ["fl","fr","bl","br"]: paws.append(rig.find_bone("paw_"+suffix))
		var pad:=Stick.new()
		pad.size=Vector2(1280,720)
		pad.down(8,Vector2(170,530))
		var count:=0
		var requested:=0
		for tick in range(-40-k,60):
			var travel:=84 if tick<0 else px
			if tick>=0 and hold>0 and bool((tick/hold)%2)!=reverse: travel+=1
			pad.drag(8,Vector2(170,530-travel),Vector2.ZERO)
			var old_pose:=actor.pose
			var old_gait:=sim.dog.gait
			sim.step(pad.axis,tick<0 or sprinting)
			actor.update_pose(sim.dog,0)
			actor.player.advance(1.0/60)
			if tick<29: continue
			if tick>=30:
				count+=int(old_pose!=actor.pose)
				requested+=int(old_gait!=sim.dog.gait)
				if hold==0 and actor.pose!=sim.dog.gait: bad_pose+=1
				if absf(actor.player.speed_scale*actor.speeds[actor.pose]-sim.dog.speed)>.005: clipped+=1
			for paw in paws:
				var p:=rig.to_global(rig.get_bone_global_pose(paw).origin)
				p.y-=rig.get_bone_global_rest(paw).origin.y
				if tick>=30 and absf(p.y)<.005 and absf(last[paw].y)<.005:
					var prev:Vector3=last[paw]
					var moved:=Vector2(p.x-prev.x,p.z-prev.z).length()
					peak=maxf(peak,moved)
					square+=moved*moved
					pairs+=1
				last[paw]=p
		# A large change must leave the overlap and the animation must
		# settle to the requested gait, then return to idle on release.
		for travel in [px+6,px-6,px+7]:
			for i in 8:
				pad.drag(8,Vector2(170,530-travel),Vector2.ZERO)
				sim.step(pad.axis,sprinting)
				actor.update_pose(sim.dog,0)
				actor.player.advance(1.0/60)
				if i==7 and actor.pose!=sim.dog.gait: bad_pose+=1
		for i in 27:
			sim.step(Vector2.ZERO)
			actor.update_pose(sim.dog,0)
			actor.player.advance(1.0/60)
		if actor.pose!="idle" or sim.dog.speed>.055: bad_pose+=1
		switches=maxi(switches,count)
		raw_switches=maxi(raw_switches,requested)
		actor.free()
		pad.free()
		samples+=30
	var rms:=sqrt(square/maxi(1,pairs))
	print("STRIDE px ",px," hold ",hold," reverse ",reverse," sprint ",sprinting," starts ",starts," raw ",raw_switches," switches ",switches," pairs ",pairs," peak_mm ",peak*1000," rms_mm ",rms*1000," clipped ",clipped," bad ",bad_pose)
	var near_boundary:=not sprinting or px==34
	if clipped or bad_pose or switches or not pairs: failures+=1
	if hold>0 and near_boundary and not raw_switches: failures+=1
	if not near_boundary and raw_switches: failures+=1
	if px==63 and not sprinting and (peak>.045 or rms>.024): failures+=1

func run():
	level=JSON.parse_string(FileAccess.get_file_as_string("res://content/levels/first_paddock.json"))
	for asset in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")).assets:
		if asset.id=="tess": clips=asset.clips
	for pixels in [63,64]: probe(pixels,0,false,24)
	for hold in [1,3,6,7,8,9,12,15,24]:
		for reverse in [false,true]:
			probe(63,hold,false,24,reverse)
			probe(34,hold,false,8,reverse)
			# Cubic sprint reaches the 5.55 m/s boundary at 34–35 px.
			probe(34,hold,true,8,reverse)
	print("STRIDE samples ",samples," failures ",failures)
	# Check the former threshold separately. It must now stay in sprint.
	for hold in [1,3,6,7,8,9,12,15,24]:
		for reverse in [false,true]:
			probe(64,hold,true,8,reverse)
	print("STRIDE including former boundary ",samples," failures ",failures)
	quit(1 if failures else 0)
