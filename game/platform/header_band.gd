extends "res://game/core/play_test.gd"
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 6: await process_frame
	game.begin(0)
	for dims in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,720),Vector2i(960,540)]:
		root.size=dims
		var runs:=0
		var bad:=0
		var worst:=0.0
		for level in game.levels:
			for hint in level.tutorial:
				game.hud.present({"screen":"active","objective":level.objective,"count":level.sheep.size()-1,"total":level.sheep.size(),"hint":hint.text,"settings":{"timer":true},"seconds":1234})
				for i in 5: await process_frame
				var area:Rect2=game.hud.objective.get_parent().get_parent().get_global_rect()
				var pt:=Vector2(145,dims.y*.4+1)
				touch(5,pt,true)
				if game.stick.touch!=5 or area.end.y>dims.y*.4:
					bad+=1
					print("BLOCK ",level.id," ",hint.id," edge ",area.end.y)
				touch(5,pt,false)
				worst=maxf(worst,area.end.y)
				runs+=1
		print("HEADER ",dims," checks ",runs," bad ",bad," deepest ",worst)
		failures+=bad
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	quit(1 if failures else 0)
