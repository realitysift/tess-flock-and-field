extends "res://game/core/play_test.gd"
# Full live Field + HUD, earned isolated save, physical/window-coordinate
# events through default project stretch and forced unscaled stress mode.
# No synthetic unlock or score writes. Test after a 15-job campaign replay.
var cases:=0
func window_touch(id:int,p:Vector2,pressed:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=pressed
	root.push_input(e,false)
func window_drag(id:int,p:Vector2,d:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	e.relative=d
	root.push_input(e,false)
func settle():
	for i in 5: await process_frame
func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await settle()
	verify(game.profile.best.size()==15 and game.jobs.size()==15,"earned actual 15-job profile")
	if failures: quit(2);return
	for mode in [Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,Window.CONTENT_SCALE_MODE_DISABLED]:
		root.content_scale_mode=mode
		var dims_list:=[Vector2i(960,540),Vector2i(800,600),Vector2i(1600,720)] if mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS else [Vector2i(960,540)]
		for dims in dims_list:
			root.size=dims
			await settle()
			for j in game.jobs.size():
				game.begin(j)
				await settle()
				var pos:=Vector2(dims.x*.151,dims.y*.411)
				var look:=Vector2(dims.x*.66,dims.y*.60)
				var local:Vector2=root.get_final_transform().affine_inverse()*pos
				var scale:float=root.get_final_transform().get_scale().y
				# Window-coordinate drag corresponds to 44 logical pixels.
				var move:=Vector2(0,-44*scale)
				var orbit:=Vector2(-23*scale,0)
				window_touch(5,pos,true)
				window_drag(5,pos+move,move)
				window_touch(7,look,true)
				window_drag(7,look+orbit,orbit)
				var ok:bool=game.stick.touch==5 and game.stick.orbit==7 and game.stick.axis.y<-.45 and game.stick.delta.x<0
				window_touch(5,pos,false)
				ok=ok and game.stick.touch==-1 and game.stick.axis==Vector2.ZERO and game.stick.orbit==7
				window_touch(7,look,false)
				ok=ok and game.stick.orbit==-1
				print("FULL SCENE ",mode," ",dims," ",game.sim.level.id," logical ",local," success ",ok)
				verify(game.sim.level.id==game.jobs[j].id and ok,"real field movement + orbit + release")
				cases+=1
				var skip:Button
				for b in game.hud.hint_row.find_children("*","Button",true,false):
					if b.is_visible_in_tree() and not b.disabled: skip=b;break
				if skip!=null:
					var p:Vector2=root.get_final_transform()*skip.get_global_rect().get_center()
					window_touch(9,p,true)
					window_touch(9,p,false)
					await settle()
					verify(game.hint_closed and game.stick.touch==-1 and game.stick.orbit==-1,"real Skip action / not captured")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	await settle()
	print("FULL COMPACT cases ",cases," failures ",failures)
	quit(1 if failures else 0)
