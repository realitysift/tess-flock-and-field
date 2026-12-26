extends SceneTree
## Photographs every farm and every screen from the real game, so whoever is
## changing the look can see it. FIELDS_CAPTURE is the folder to write to.
## Game frames only: nothing private is drawn, so the pictures are public.
const FARMS:=["first_paddock","long_meadow","orchard_rows","hill_and_hollow","chalk_ridge","estate_roundup","marsh_patrol"]
var game
var dest:=""
var cost:={}
## Set FIELDS_SIZE to a prefix such as "small-" to photograph the screens only.
var size_:=OS.get_environment("FIELDS_SIZE")
func _initialize(): run.call_deferred()
func save(label:String,wait:=6):
	for i in wait: await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(dest+"/"+size_+label+".jpg",.86)!=OK: print("FAIL ",label)
	else: print("SHOT ",label)
func view(label:String,p:Vector2,yaw:float,pitch:float):
	game.sim.dog.p=p
	game.sim.dog.yaw=yaw
	game.yaw=yaw
	game.pitch=pitch
	game.paint()
	game.camera(true)
	game.update_hud()
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	await save(label)
	if size_=="": cost[label]=[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
func page(label:String,name_:String):
	game.hud._go(name_)
	game.update_hud()
	await create_timer(1.2).timeout
	await save(label)
# Portraits for the app icon, drawn from the real Tess. The chosen one is
# assets/icon.png. Square, sharp and free of any screen buttons.
func icons():
	var rig:Skeleton3D=game.hero.find_children("*","Skeleton3D",true,false)[0]
	var head:Vector3=(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head"))).origin
	var frame:=SubViewport.new()
	frame.size=Vector2i(1024,1024)
	frame.world_3d=root.world_3d
	frame.msaa_3d=Viewport.MSAA_4X
	frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(frame)
	var cam:=Camera3D.new()
	cam.fov=30
	frame.add_child(cam)
	cam.make_current()
	var n:=0
	for turn in [-.75,-.4,0.0,.4,.75]:
		for drop in [-.12,.12]:
			n+=1
			var eye:Vector3=(-game.hero.global_basis.z.normalized()).rotated(Vector3.UP,turn)*1.75
			cam.position=head+eye+Vector3(0,drop,0)
			cam.look_at(head+Vector3(0,-.02,0))
			cam.reset_physics_interpolation()
			for i in 6: await RenderingServer.frame_post_draw
			frame.get_texture().get_image().save_png(dest+"/icon-%d.png"%n)
			print("ICON ",n)
	frame.queue_free()
func run():
	dest=OS.get_environment("FIELDS_CAPTURE")
	if dest=="" or "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for job in game.jobs: job.unlocked=true
	game.begin(0,true)
	await create_timer(1.6).timeout
	await save("screen-1-title")
	await page("screen-2-jobs","jobs")
	await page("screen-3-dogs","dogs")
	await page("screen-4-settings","settings")
	game.hud._go("")
	for n in (1 if size_!="" else FARMS.size()):
		for j in game.jobs.size():
			if game.jobs[j].id==FARMS[n]: game.begin(j)
		await process_frame
		var tag:="farm-%d-"%(n+1)
		var spawn:Vector2=game.sim.dog.p
		var pen=game.sim.gaps[-1]
		await view(tag+"a-start",spawn,0.0,.355)
		if size_=="": await view(tag+"b-gate",(pen[0]+pen[1])*.5+Vector2(0,7),.2,.32)
		if size_=="": await view(tag+"c-behind",spawn,PI*.75,.30)
		await view(tag+"d-map",spawn,0.0,1.08)
		if n==0:
			await view(tag+"a-start",spawn,0.0,.355)
			game.set_screen("paused")
			await create_timer(1.2).timeout
			await save("screen-5-pause")
			game.stars=3
			game.set_screen("results")
			await create_timer(2.0).timeout
			await save("screen-6-results")
			if size_=="": await icons()
			game.set_screen("summary")
			await create_timer(2.0).timeout
			await save("screen-7-ending")
			game.set_screen("active")
	if size_=="":
		# Tess pressed against a hedge and a bush with the lens behind them.
		for j in game.jobs.size():
			if game.jobs[j].id=="orchard_edge": game.begin(j)
		await process_frame
		await view("close-1-hedge-behind",Vector2(-3.66,-18),-PI*.5,.355)
		await view("close-2-hedge-beside",Vector2(-3.66,-18),0.0,.355)
		await view("close-3-bush-behind",Vector2(3,14.26),0.0,.355)
		await view("close-4-bush-corner",Vector2(.26,17),PI*.4,.355)
	if size_=="": FileAccess.open(dest+"/cost.json",FileAccess.WRITE).store_string(JSON.stringify(cost))
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("TOUR done")
	quit()
