extends Node3D
var player:AnimationPlayer
var one_shot:=""
var last_event:=-1
var speeds:={}
var pose:=""
var phase:=0.0
var gesture
var support
const Motion=preload("res://game/sim/flock.gd")
const TRANSITIONS={
	"walk":{"trot":Motion.TROT_AT},
	"trot":{"walk":Motion.TROT_AT,"run":Motion.RUN_AT},
	"run":{"trot":Motion.RUN_AT,"sprint":Motion.SPRINT_AT},
	"sprint":{"run":Motion.SPRINT_AT}
}
var last_speed:=-1.0
var prior_speed:=-1.0

# Allow the arrival and settling sample to select the gait. Once
# travelling steadily inside the overlap, keep that clip until speed
# leaves the band. A one-pixel drift cannot repeatedly restart a blend.
# Speed matching below always uses the current physical reading.
func stride(request:String,speed:float)->String:
	var earlier:=prior_speed
	prior_speed=last_speed
	last_speed=speed
	if request!=pose and TRANSITIONS.has(pose):
		var edge:float=TRANSITIONS[pose].get(request,-1.0)
		# One stick pixel spans 0.121 m/s at the new sprint threshold.
		var band:=.125 if edge==Motion.SPRINT_AT else .11
		if edge>0 and absf(speed-edge)<=band and absf(prior_speed-edge)<=band and absf(earlier-edge)<=band:
			return pose
	return request

func bind(model:PackedScene,clips:Dictionary,start_phase:float):
	phase=start_phase
	var mesh=model.instantiate()
	add_child(mesh)
	player=mesh.find_children("*","AnimationPlayer")[0]
	if player.has_animation("bark") and player.has_animation("nip"):
		gesture=preload("res://game/core/action.gd").new()
		gesture.bind(player,mesh)
		support=preload("res://game/core/stance.gd").new()
		support.bind(player,mesh)
	for clip in player.get_animation_list():
		var cfg:Dictionary=clips.get(clip,{})
		speeds[clip]=cfg.get("speed",0)
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR if cfg.get("loop",clip not in ["bark","nip","celebrate"]) else Animation.LOOP_NONE

func update_pose(a,ground:float,action:="",event:=0,straight_release:=false,tilt:=0.0,flying:=false):
	position=Vector3(a.p.x,ground,a.p.y)
	rotation.y=a.yaw
	if tilt!=0.0 or rotation.x!=0.0: rotation.x=lerpf(rotation.x,tilt,.28) if absf(tilt-rotation.x)>.0005 else tilt
	if gesture:
		gesture.tick()
		# Only acquire support from a loaded stride. A transition that
		# was already slowing into Focus retains its authored exit.
		support.step_pose(a.get("state")=="brake" and ((pose=="sprint" and last_speed>=prior_speed-.01) or straight_release),a.speed)
	if action!="" and event!=last_event and player.has_animation(action):
		last_event=event
		if gesture: gesture.start(player,action)
		if not gesture or not gesture.clip:
			one_shot=action
			player.speed_scale=1.0
			player.play(action,0.07)
			pose=action
	if one_shot!="" and player.is_playing(): return
	one_shot=""
	var clip:String=stride(a.gait,a.speed) if gesture else a.gait
	if not player.has_animation(clip): clip="graze" if player.has_animation("graze") else "idle"
	if pose!=clip:
		var start:=phase
		if speeds.get(pose,0)>0 and speeds.get(clip,0)>0 and player.current_animation_length>0:
			start=player.current_animation_position/player.current_animation_length
		player.play(clip,0.11 if pose!="" else 0.0)
		player.seek(start*player.get_animation(clip).length,true)
		pose=clip
	var nominal:float=speeds.get(clip,0)
	player.speed_scale=clampf(a.speed/nominal,0,1.65 if gesture else 2.2) if nominal>0 else 1.0
	# Legs hang and paddle slowly while she is off the ground.
	if flying: player.speed_scale=.3
