extends "res://game/core/play_test.gd"
## Push real viewport events with noncontiguous IDs. Exercise every order
## of three downs and three releases, including moving over another pad.
const ORDERS=[[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const IDS=[8,1,14]
var checks:=0

func state(mask:int,kind:String):
	var ok:bool=game.stick.touch==(IDS[0] if mask&1 else -1)
	ok=ok and game.stick.orbit==(IDS[1] if mask&2 else -1)
	ok=ok and game.sprint==(kind=="sprint" and bool(mask&4))
	ok=ok and game.focus==(kind=="crouch" and bool(mask&4))
	ok=ok and game.hud.action_touches.size()==int(bool(mask&4))
	if not mask&1: ok=ok and game.stick.axis==Vector2.ZERO
	if not ok:
		if failures<4: print("FAIL owners ",mask," ",kind," ",game.stick.touch," ",game.stick.orbit," ",game.sprint," ",game.focus)
		failures+=1
	checks+=1

func lift(id:int,p:Vector2,cancelled:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=false
	e.canceled=cancelled
	root.push_input(e,true)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(0)
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=dims
		for i in 6: await process_frame
		for kind in ["sprint","crouch"]:
			var positions:=[Vector2(145,dims.y-145),Vector2(dims.x*.60,dims.y*.52),game.hud.action_buttons[kind].get_global_rect().get_center()]
			for downs in ORDERS:
				for ups in ORDERS:
					var mask:=0
					for n in downs:
						touch(IDS[n],positions[n],true)
						mask|=1<<n
						state(mask,kind)
					for n in downs:
						var dest:Vector2=positions[(n+1)%3]
						drag(IDS[n],dest,dest-positions[n])
						touch(IDS[n],dest,true)
						state(mask,kind)
					for n in ups:
						var dest:Vector2=positions[(n+1)%3]
						lift(IDS[n],dest,n==ups[0])
						mask&=~(1<<n)
						state(mask,kind)
					game.clear_inputs()
			for i in 3: touch(IDS[i],positions[i],true)
			state(7,kind)
			game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			state(0,kind)
			verify(game.screen=="paused" and game.sound.suspended,"background clears three touches "+kind)
			game.command("resume")
			for i in 6: await process_frame
			for i in 3: lift(IDS[i],positions[i],false)
			state(0,kind)
		for i in 3:
			var at:Vector2=[Vector2(145,dims.y-145),Vector2(dims.x*.60,dims.y*.52),game.hud.action_buttons.sprint.get_global_rect().get_center()][i]
			touch(IDS[i],at,true)
		state(7,"sprint")
		root.size+=Vector2i(12,4)
		for i in 3: await process_frame
		state(0,"sprint")
		for i in 3: lift(IDS[i],Vector2.ZERO,true)
		state(0,"sprint")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("TOUCH ORDERS checks ",checks," failures ",failures)
	quit(1 if failures else 0)
