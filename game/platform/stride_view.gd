extends RefCounted
## Test-only lateral view of the real animated character. Sample the
## regular player once per fixed step. No alteration of the mixer, motion,
## FOV, profile or result. Images are for pose review, never FPS evidence.
func press(tree:SceneTree,id:int,p:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	tree.root.push_input(e,true)

func record(tree:SceneTree,dest:String)->int:
	var failures:=0
	var game=load("res://game/core/field.tscn").instantiate()
	tree.root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	for i in 5: await tree.process_frame
	var view:Camera3D=game.get_node("View")
	var pad:=Vector2(170,530)
	var sprint:Vector2=game.hud.action_buttons.sprint.get_global_rect().get_center()
	var rendered:=DisplayServer.get_name()!="headless"
	var frames:=0
	var poses:={}
	var switches:=0
	var prior:=""
	var last:=0
	for tick in 168:
		if tick==0: press(tree,3,pad,true)
		if tick==38: press(tree,4,sprint,true)
		if tick==90: press(tree,4,sprint,false)
		if tick==144: press(tree,3,pad+Vector2.UP*last,false)
		elif tick<144:
			var travel:=26 if tick<19 else (46 if tick<38 else (84 if tick<90 else 63+(tick/3)%2))
			var move:=InputEventScreenDrag.new()
			move.index=3
			move.position=pad+Vector2.UP*travel
			move.relative=Vector2.UP*(travel-last)
			tree.root.push_input(move,true)
			last=travel
		game._physics_process(1./60)
		var pose:String=game.hero.pose
		if tick==0 or prior!=pose:
			poses[pose]=true
			print("STRIDE VIEW ",tick," ",pose," m/s ",game.sim.dog.speed)
			if tick>=114 and tick<144: switches+=1
		prior=pose
		if game.sprint!=(tick>=38 and tick<90): failures+=1
		# Lateral review camera follows the root with a little lead room.
		# The active HUD remains available to all test inputs.
		var focus:Vector3=game.hero.global_position+Vector3(0,.4,-.10)
		view.position=focus+Vector3(1.64,.34,.46)
		view.look_at(focus,Vector3.UP)
		view.reset_physics_interpolation()
		if rendered:
			await RenderingServer.frame_post_draw
			var frame:=tree.root.get_texture().get_image()
			if frame.save_png(dest+"/stride-%03d.png"%tick)!=OK: failures+=1
			else: frames+=1
		else: await tree.process_frame
	if rendered and frames!=168: failures+=1
	for gait in ["walk","trot","run","sprint","idle"]:
		if not poses.has(gait): failures+=1
	if switches or game.stick.touch!=-1 or game.sim.dog.speed>.05 or game.sim.won: failures+=1
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(150)
	game.queue_free()
	for i in 5: await tree.process_frame
	print("STRIDE VIEW frames ",frames," repeated blends ",switches," failures ",failures)
	return failures
