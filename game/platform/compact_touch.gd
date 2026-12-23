extends "res://game/core/play_test.gd"
## Verify actual button, joystick and camera ownership in an unscaled
## viewport. Use the disposable profile earned by campaign_test.gd.
var checks:=0

func exercise(label:String):
	for i in 5: await process_frame
	var origin:=Vector2(145,root.size.y*.4+1)
	var look:=Vector2(root.size.x*.66,root.size.y*.6)
	touch(5,origin,true)
	drag(5,origin+Vector2.UP*44,Vector2.UP*44)
	touch(7,look,true)
	drag(7,look+Vector2.LEFT*23,Vector2.LEFT*23)
	var owned:bool=game.stick.touch==5 and game.stick.orbit==7 and game.stick.axis.y<-.45 and game.stick.delta.x<0
	touch(5,origin,false)
	owned=owned and game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.stick.orbit==7
	touch(7,look,false)
	if not owned or game.stick.orbit!=-1:
		print("FAIL compact touch ",root.size," ",label)
		failures+=1
	checks+=1

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(960,540)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 6: await process_frame
	if game.profile.best.size()!=game.jobs.size(): quit(2);return
	game.profile.settings.hints=true
	for j in game.jobs.size():
		game.begin(j)
		await exercise(game.sim.level.id)
	var sample:={"screen":"active","objective":"Guide every sheep through the final gate into the pen","count":159,"total":160,"hint":"Give the remaining sheep plenty of space. Move wide around the outside, then walk behind the flock towards the gate.","settings":{"timer":true},"seconds":1234}
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(960,540)]:
		root.size=dims
		for level in game.levels:
			for hint in level.tutorial:
				var data:=sample.duplicate(true)
				data.objective=level.objective
				data.hint=hint.text
				game.hud.present(data)
				await exercise(level.id+" "+hint.id)
		game.hud.present(sample)
		await exercise("synthetic 160")
	# Force at least one header overlap even with a responsive layout.
	sample.hint=sample.hint.repeat(2)
	game.hud.present(sample)
	await exercise("wrapped hint")
	var buttons=game.hud.hint_row.find_children("*","Button",true,false)
	if buttons.is_empty(): quit(2);return
	var p:Vector2=buttons[0].get_global_rect().get_center()
	verify(not game.hint_closed and p.y<root.size.y,"hint action available")
	touch(9,p,true)
	touch(9,p,false)
	for i in 5: await process_frame
	verify(game.hint_closed and game.stick.touch==-1 and game.stick.orbit==-1,"skip still works")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("COMPACT TOUCH checks ",checks," failures ",failures)
	quit(1 if failures else 0)
