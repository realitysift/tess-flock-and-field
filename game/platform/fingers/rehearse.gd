extends "res://game/core/play_test.gd"
## Viewport rehearsal of the test gesture, not an Android receipt.
func frames(n:int):
	for i in n:
		game._physics_process(1.0/60)
		game.sample_controls()

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	# Test double for the job screen only, without writing progress.
	game.levels[0]=game.levels[1]
	game.begin(0)
	for i in 5: await process_frame
	verify(game.sim.level.id=="market_garden","job")
	var move:=Vector2(180,540)
	var orbit:=Vector2(792,300)
	var run_button:=Vector2(1000,596)
	verify(game.hud.action_buttons.sprint.get_global_rect().has_point(run_button),"Sprint target")
	touch(0,move,true)
	# Begin with the out-of-band sample observed on the first 15-job
	# build. A corrected sample must be logged under the same owners.
	drag(0,move+Vector2.UP*53,Vector2.UP*53)
	touch(1,orbit,true)
	frames(4)
	drag(0,move+Vector2.UP*40,Vector2.DOWN*13)
	frames(24)
	touch(2,run_button,true)
	drag(0,move+Vector2.UP*84,Vector2.UP*44)
	for i in 8:
		orbit.x+=26
		drag(1,orbit,Vector2(26,0))
		frames(3)
	frames(20)
	touch(1,orbit,false)
	frames(24)
	touch(2,run_button,false)
	# Simulate the missed hold from the previous Android run. The
	# verifier must still see an independent walking sample before UP.
	frames(2)
	drag(0,move+Vector2.UP*21.35,Vector2.DOWN*62.65)
	frames(4)
	for i in 24:
		var travel:=39 if i%2==0 else 40
		drag(0,move+Vector2.UP*travel,Vector2.UP*(1 if i%2 else -1))
		frames(2)
	touch(0,move+Vector2.UP*40,false)
	frames(30)
	verify(not game.sprint and game.stick.orbit<0 and game.stick.touch<0 and game.sim.dog.speed<.05,"neutral and braked")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	quit(failures)
