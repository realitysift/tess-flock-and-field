extends Node3D
var player:AnimationPlayer
var one_shot:=""
var last_event:=-1
var speeds:={}
var pose:=""
var phase:=0.0
var gesture

func bind(model:PackedScene,clips:Dictionary,start_phase:float):
	phase=start_phase
	var mesh=model.instantiate()
	add_child(mesh)
	player=mesh.find_children("*","AnimationPlayer")[0]
	if player.has_animation("bark") and player.has_animation("nip"):
		gesture=preload("res://game/core/action.gd").new()
		gesture.bind(player,mesh)
	for clip in player.get_animation_list():
		var cfg:Dictionary=clips.get(clip,{})
		speeds[clip]=cfg.get("speed",0)
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR if cfg.get("loop",clip not in ["bark","nip","celebrate"]) else Animation.LOOP_NONE

func update_pose(a,ground:float,action:="",event:=0):
	position=Vector3(a.p.x,ground,a.p.y)
	rotation.y=a.yaw
	if gesture: gesture.tick()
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
	var clip:String=a.gait
	if not player.has_animation(clip): clip="graze" if player.has_animation("graze") else "idle"
	if pose!=clip:
		var start:=phase
		if speeds.get(pose,0)>0 and speeds.get(clip,0)>0 and player.current_animation_length>0:
			start=player.current_animation_position/player.current_animation_length
		player.play(clip,0.11 if pose!="" else 0.0)
		player.seek(start*player.get_animation(clip).length,true)
		pose=clip
	var nominal:float=speeds.get(clip,0)
	player.speed_scale=clampf(a.speed/nominal,0,1.65) if nominal>0 else 1.0
