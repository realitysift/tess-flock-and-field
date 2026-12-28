extends SceneTree
var game
var failures:=0
var screen_dir:=OS.get_environment("FIELDS_CAPTURE")

func verify(ok:bool,desc:String):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",desc)

func touch(id:int,p:Vector2,pressed:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)

func drag(id:int,p:Vector2,d:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	e.relative=d
	root.push_input(e,true)

func capture(label:String):
	if screen_dir=="": return
	RenderingServer.render_loop_enabled=true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled=false
	var shot:=root.get_texture().get_image()
	verify(shot.save_png(screen_dir+"/"+label+".png")==OK,"render "+label)

func _initialize():
	run.call_deferred()

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	for suffix in ["",".bak",".tmp"]:
		var p:String="user://fields-test.json"+suffix
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	verify(game.screen=="title" and game.jobs.size()>=3 and not game.jobs[1].unlocked,"fresh title and unlocks")
	await capture("title")
	game.command("play")
	await process_frame
	await process_frame
	verify(game.stick.teach_walk and game.hint().contains("gold ring"),"short throw shown before movement")
	var left:=Vector2(170,530)
	var right:=Vector2(825,330)
	var sprint_pos:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	touch(1,left,true)
	drag(1,left+Vector2(0,-40),Vector2(0,-40))
	touch(1,sprint_pos,true)
	verify(not game.sprint and game.stick.touch==1,"duplicate ID cannot steal joystick for sprint")
	touch(1,sprint_pos,false)
	for i in 30: await physics_frame
	verify(game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.sim.path_length==0,"cross-control release has zero travel")
	touch(2,right,true)
	touch(2,game.hud.bark.get_global_rect().get_center(),true)
	touch(2,right,false)
	verify(not game.bark and game.stick.orbit==-1,"duplicate camera press cannot bark")
	touch(3,left,true)
	drag(3,left+Vector2(32,-32),Vector2(32,-32))
	touch(4,right,true)
	drag(4,right+Vector2(20,0),Vector2(20,0))
	var b:Vector2=game.hud.bark.get_global_rect().get_center()
	touch(7,b,true)
	touch(7,b,false)
	touch(4,right,false)
	for i in 8: await physics_frame
	verify(game.stick.touch==3 and game.stick.orbit==-1 and game.sim.dog.p.x>0 and game.yaw<0 and game.sim.action_id==1,"three fingers, camera drag, one local bark, continued diagonal")
	touch(4,right,true)
	for i in 20:
		drag(4,right+Vector2(0,18*(i+1)),Vector2(0,18))
		await physics_frame
	touch(4,right,false)
	for i in 48: await physics_frame
	verify(game.camera_distance>17 and game.get_node("View").position.y>15,"raised survey via drag")
	await capture("survey")
	game.command("reset_camera")
	for i in 48: await physics_frame
	verify(game.camera_distance<4.3 and absf(game.camera_pitch-game.home_pitch)<.01,"smooth recenter from survey")
	game.command("pause")
	var ticks:int=game.sim.ticks
	for i in 3: await physics_frame
	verify(game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.sim.ticks==ticks,"pause neutralises input and freezes time")
	game.command("resume")
	game.command("retry")
	await process_frame
	await process_frame
	touch(3,left,true)
	var offset:=Vector2(0,-84*(0.085+0.43*0.915))
	drag(3,left+offset,offset)
	for i in 850:
		await physics_frame
		if i==35: await capture("chase")
		if i==60: verify(not game.stick.teach_walk and game.tutorial.has("move"),"walking dismisses short throw guide")
		if i==466: await capture("gate")
		if game.screen=="results": break
	touch(3,left,false)
	verify(game.screen=="results" and game.sim.occupancy.size()==6 and game.jobs[1].unlocked,"first job by stick only, all six, stable dwell and results")
	await capture("result")
	var copy=game.Profile.new("user://fields-test.json")
	verify(copy.best.has("first_paddock"),"new reader sees saved result")
	game.command("next")
	verify(game.index==1 and game.sim.sheep.size()==8 and game.sim.ticks==0,"next job loaded once")
	game.command("next")
	verify(game.index==1,"duplicate ignored")
	game.command("title")
	game.command("play")
	verify(game.index==1,"continue chooses unlocked job")
	print("INTEGRATED FAILURES ",failures)
	game.sound.cue("reset",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	RenderingServer.render_loop_enabled=true
	for env in game.world.find_children("*","WorldEnvironment",true,false): env.environment=null
	game.queue_free()
	for i in 5: await process_frame
	await process_frame
	quit(1 if failures else 0)
