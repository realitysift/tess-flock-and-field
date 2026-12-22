extends SceneTree
const Game=preload("res://game/core/field.tscn")
var game
var failures:=0
func _initialize():
	run.call_deferred()
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func touch(id:int,p:Vector2,down:bool, canceled:=false):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	e.canceled=canceled
	root.push_input(e,true)
func drag(id:int,p:Vector2,relative:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	e.relative=relative
	root.push_input(e,true)
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	for suffix in ["",".bak",".tmp"]:
		var p:String="user://fields-test.json"+str(suffix)
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	await process_frame
	game.command("play")
	await process_frame
	await process_frame
	var pad:=Vector2(170,530)
	var look:=Vector2(850,330)
	var sprint_pos:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var bark_pos:Vector2=game.hud.bark.get_global_rect().get_center()
	check(game.hint().begins_with("Move Tess"),"fresh move hint")
	touch(1,pad,true)
	drag(1,pad+Vector2(0,-60),Vector2(0,-60))
	touch(2,look,true)
	drag(2,look+Vector2(20,0),Vector2(20,0))
	touch(3,sprint_pos,true)
	touch(4,bark_pos,true)
	touch(4,bark_pos,false)
	for i in 45: game._physics_process(1.0/60.0)
	check(game.tutorial.has("move") and game.tutorial.has("look"),"move/look recognized via actual synthetic touch")
	check(game.stick.touch==1 and game.stick.orbit==2 and game.sprint and game.sim.action_id==1,"four simultaneous touch owners")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.screen=="paused" and game.stick.touch==-1 and game.stick.orbit==-1 and not game.sprint and game.hud.action_touches.is_empty(),"focus loss clears all owners")
	var tick:int=game.sim.ticks
	game._physics_process(1.0/60.0)
	check(tick==game.sim.ticks,"paused tick stable")
	game.command("resume")
	touch(1,pad,false)
	touch(2,look,false)
	touch(3,sprint_pos,false)
	check(game.stick.axis==Vector2.ZERO and not game.sprint,"late releases after resume harmless")
	game.command("retry")
	await process_frame
	await process_frame
	touch(1,pad,true)
	drag(1,pad+Vector2(0,-40),Vector2(0,-40))
	touch(1,sprint_pos,true)
	print("CROSS_DUP_STATE stick=",game.stick.touch," held=",game.sprint," actions=",game.hud.action_touches)
	touch(1,sprint_pos,false)
	print("CROSS_RELEASE_STATE stick=",game.stick.touch," axis=",game.stick.axis," held=",game.sprint," actions=",game.hud.action_touches)
	var before:float=game.sim.path_length
	for i in 30: game._physics_process(1.0/60.0)
	print("CROSS_RELEASE_TRAVEL ",game.sim.path_length-before)
	check(game.stick.touch==-1 and not game.sprint and game.hud.action_touches.is_empty(),"duplicate cross-owner down release leaves no stuck control")
	game.command("retry")
	await process_frame
	await process_frame
	touch(1,pad,true)
	drag(1,pad+Vector2(0,-84*(0.085+0.43*0.915)),Vector2(0,-40))
	for i in 850:
		game._physics_process(1.0/60.0)
		if game.screen=="results": break
	touch(1,pad,false)
	check(game.screen=="results" and game.sim.occupancy.size()==6,"real joystick route wins first job")
	print("TUTORIAL_AT_WIN ",game.tutorial)
	check(game.tutorial.has("gate") and game.tutorial.has("win"),"gate/win triggers recorded in action tutorial")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 4: await process_frame
	print("INDEPENDENT FAILURES ",failures)
	quit(1 if failures else 0)

