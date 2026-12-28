extends "res://tools/art/sole_replay.gd"
## P1 isolated release trial. No runtime binding. With --test-profile,
## replay the original two touch edges. Add --sweep for all four soles,
## 24 sprint phases and paired production/trial actors on First Paddock.
class StopContact:
	## Opt-in experiment. Connect after the standard stance pass on a Tess actor.
	## Only the final walk-to-idle blend of a straight sprint stop is eligible.
	## stance.solve rotates two links and preserves the ankle orientation.
	const CONTACT_BAND:=.005
	const RATE:=.024
	const REACH:=.084
	const FADE:=.008
	const SETTLE_TICKS:=8

	var stance
	var latest:={}
	var previous:={}
	var offsets:={}
	var pending:={}
	var window:=0
	var next_window:=0
	var tick:=-1
	var changes:=0
	var largest:=0.
	var invalid:=0

	func bind(actor):
		stance=actor.get_child(0).get_meta(&"tess_paws")
		if not actor.player.mixer_applied.is_connected(sample):
			actor.player.mixer_applied.connect(sample)

	func sample():
		apply(Engine.get_physics_frames())

	func apply(frame:int):
		# Seek and advance can both sample the mixer in the same tick.
		# Only the final pose becomes the next tick's anchor.
		if tick!=frame:
			previous=latest
			offsets=pending
			window=next_window
			tick=frame
		var arriving:bool=stance.clip=="walk" and stance.remaining>0 and not stance.turning
		var settle:bool=stance.clip=="idle" and window>0
		next_window=SETTLE_TICKS if arriving else (window-1 if settle and not stance.turning else 0)
		if not arriving and not settle and offsets.is_empty():
			if not latest.is_empty(): latest={}
			if not pending.is_empty(): pending={}
			return
		latest={}
		pending={}
		var rig:Skeleton3D=stance.rig
		var root:=rig.global_transform
		for leg in stance.legs:
			var i:int=leg.paw
			var p:=root*rig.get_bone_global_pose(i).origin
			p.y-=root.origin.y+leg.floor_y
			var shift:=Vector3.ZERO
			if settle and (not stance.turning or offsets.has(i)) and previous.has(i) and p.y<=CONTACT_BAND:
				var anchor:Vector3=previous[i]
				var delta:=anchor-p
				delta.y=0
				var travel:=delta.length()
				if anchor.y<=CONTACT_BAND and travel>RATE:
					shift=delta.limit_length(minf(REACH,travel-RATE))
				shift.y=maxf(0.,-p.y)
			elif offsets.has(i):
				# Release residual horizontal displacement gradually if the
				# player moves away before the blend has settled.
				shift=offsets[i].move_toward(Vector3.ZERO,FADE)
				shift.y=0.
			if shift.length_squared()>.00000001:
				var before:=rig.get_bone_global_pose(i)
				stance.solve(leg.upper,leg.lower,leg.ankle,root.basis.inverse()*shift)
				var after:=rig.get_bone_global_pose(i)
				if not after.is_finite() or not after.basis.is_equal_approx(before.basis):
					invalid+=1
				var result:=root*after.origin
				result.y-=root.origin.y+leg.floor_y
				if result.distance_squared_to(p)>.00000001:
					pending[i]=result-p
					changes+=1
					largest=maxf(largest,result.distance_to(p))
				p=result
			latest[i]=p

var correction:StopContact

func attach_trial():
	correction=StopContact.new()
	correction.bind(game.hero)

# Keep both original edge tests and their thresholds. As on the frozen
# build, the unaddressed reverse case is expected to fail --strict.
func replay(reverse:bool):
	attach_trial.call_deferred()
	await super.replay(reverse)

class Metrics:
	var peak:=0.
	var floor_y:=INF
	var square:=0.
	var contacts:=0
	var air:=0
	var longest:=0
	var over:=0
	var sink:=0
	var jump:=0.
	var prev:={}
	var changes:=0
	var largest:=0.
	func rms(): return sqrt(square/maxi(1,contacts))
	func show(label:String):
		print("STOP ",label," pairs ",contacts," peak/rms mm ",peak*1000,"/",rms()*1000,
			" floor mm ",floor_y*1000," over40 ",over," below5 ",sink,
			" air/longest ",air,"/",longest," vertical step mm ",jump*1000)

func stop_case(start:int,trial:bool,stats:Metrics):
	game.begin(0)
	if trial: attach_trial()
	for i in 4: await process_frame
	var view:Camera3D=game.get_node("View")
	view.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var rig:Skeleton3D=game.hero.gesture.rig
	var paws:=[]
	for part in ["fl","fr","bl","br"]:
		paws.append(Sole.new(game.hero,rig,part))
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	await physics_frame
	touch(1,PAD,true)
	drag(1,PAD+UP,UP)
	touch(2,sprint,true)
	var streak:=0
	for t in range(-start,45):
		if t==0:
			if not game.sprint or game.hero.pose!="sprint": failures+=1
			touch(2,sprint,false)
			touch(1,PAD+UP,false)
		game._physics_process(DT)
		await physics_frame
		if t< -1: continue
		var low:=INF
		for i in 4:
			var v:Vector3=paws[i].sample(rig,view)
			if not v.is_finite(): failures+=1;return
			if t>=0:
				stats.peak=maxf(stats.peak,v.y)
				stats.square+=v.y*v.y
				stats.floor_y=minf(stats.floor_y,v.x)
				stats.over+=int(v.y>.040)
				stats.sink+=int(v.x< -BAND)
				stats.jump=maxf(stats.jump,absf(v.x-stats.prev[i]))
			stats.prev[i]=v.x
			low=minf(low,v.x)
		streak=streak+1 if t>=0 and low>BAND else 0
		if streak: stats.air+=1
		stats.longest=maxi(stats.longest,streak)
	for foot in paws:
		if not foot.contacts: failures+=1
		stats.contacts+=foot.contacts
	if game.hero.pose!="idle" or game.sim.ticks!=start+45 or game.sprint or game.stick.touch!=-1: failures+=1
	if trial:
		stats.changes+=correction.changes
		stats.largest=maxf(stats.largest,correction.largest)
		if correction.next_window or not correction.pending.is_empty() or correction.invalid:
			failures+=1

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	if "--sweep" not in OS.get_cmdline_user_args():
		await super.run()
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var base:=Metrics.new()
	var trial:=Metrics.new()
	for k in 24:
		await stop_case(40+k,false,base)
		await stop_case(40+k,true,trial)
	base.show("production")
	trial.show("trial")
	print("STOP corrected samples ",trial.changes," max correction mm ",trial.largest*1000)
	verify(trial.changes>0 and trial.largest<=.090,"finite bounded corrections with preserved paw orientations")
	verify(trial.contacts>=base.contacts and trial.contacts>0,"retained contact samples")
	verify(trial.peak<=.040 and trial.floor_y>=-BAND,"all four skinned soles under release limits")
	verify(trial.peak<base.peak and trial.rms()<=base.rms(),"improved release peak without RMS regression")
	verify(trial.air<=base.air and trial.longest<=base.longest and trial.jump<=base.jump+.00001,"support and vertical continuity")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 5: await process_frame
	print("STOP failures ",failures)
	quit(1 if failures else 0)
