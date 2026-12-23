extends "res://game/core/play_test.gd"

func click_button(label:String):
	for b in game.hud.find_children("*","Button",true,false):
		if b.text==label and b.is_visible_in_tree():
			var p:Vector2=b.get_global_rect().get_center()
			print(label, " button ",b.get_global_rect())
			touch(5,p,true)
			touch(5,p,false)
			return
	verify(false,"button "+label)

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 6: await process_frame
	var cam:Camera3D=game.get_node("View")
	var start:=cam.position
	var dog:Vector3=game.hero.position
	click_button("Dogs")
	for i in 5: await physics_frame
	verify(game.portrait.visible and game.hud.local_page=="dogs","Dogs opens the working dog viewer")
	var finger:=Vector2(1090,370)
	touch(1,finger,true)
	touch(2,finger,true)
	drag(2,finger+Vector2(200,0),Vector2(200,0))
	await physics_frame
	verify(game.portrait.owner_id==1 and cam.position==start,"second finger cannot steal preview")
	for i in 4:
		if i>0:
			touch(1,Vector2(770,370),false)
			touch(1,finger,true)
		var delta:=Vector2(-game.hud.root.size.x*.25,0)
		drag(1,finger+delta,delta)
		for tick in 25: await physics_frame
		var point:=cam.unproject_position(dog+Vector3.UP*.35)
		verify(point.x>game.hud.root.size.x*.55 and point.x<game.hud.root.size.x*.95,"framed quarter "+str(i))
		verify(absf(cam.position.distance_to(dog)-start.distance_to(dog))<.01,"constant radius "+str(i))
		if i==1: verify(cam.position.distance_to(start)>3.9,"reverse angle")
		if screen_dir!="":
			await RenderingServer.frame_post_draw
			verify(root.get_texture().get_image().save_png(screen_dir+"/portrait-"+str(i)+".png")==OK,"portrait capture")
	touch(1,finger,false)
	touch(2,finger,false)
	verify(cam.position.distance_to(start)<.01 and game.sim.ticks==0 and game.hero.position==dog,"full orbit without simulation changes")
	touch(7,finger,true)
	var cancelled:=InputEventScreenTouch.new()
	cancelled.index=7
	cancelled.position=finger
	cancelled.canceled=true
	root.push_input(cancelled,true)
	verify(game.portrait.owner_id==-1,"cancel releases preview")
	touch(7,finger,true)
	game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	verify(game.portrait.owner_id==-1,"focus loss cancels preview")
	click_button("Select Tess")
	for i in 5: await physics_frame
	verify(not game.portrait.visible and game.profile.selected_dog=="tess" and cam.position==start,"selection returns to title framing")
	click_button("Play / Continue")
	for i in 5: await physics_frame
	verify(game.screen=="active" and game.stick.touch==-1 and game.stick.orbit==-1,"clean gameplay controls")
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 5: await process_frame
	print("PORTRAIT failures ",failures)
	quit(failures)
