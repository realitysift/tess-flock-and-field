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
# Every dog, close, from the sides that matter, standing and at full stretch.
func dogs(ids:=["tess","moss","bracken","fern"]):
	var cam:Camera3D=game.get_node("View")
	var was:=cam.global_transform
	var fov:=cam.fov
	game.set_process(false)
	game.feel.set_process(false)
	game.hud.hide()
	for id in ids:
		game.profile.selected_dog=id
		game.feel.dress()
		for shot in [["1-face",.55,1.15,.50,.50,30.0,"idle",.2],["2-side",1.5,1.75,.36,.55,34.0,"idle",.2],["3-run",1.2,1.95,.36,.55,36.0,"sprint",.3],["4-bark",.7,1.4,.42,.55,32.0,"bark",.5],["5-behind",PI,3.4,.36,1.5,50.0,"run",.6]]:
			var p:AnimationPlayer=game.hero.player
			p.play(shot[6]);p.seek(p.current_animation_length*shot[7],true);p.pause()
			var at:Vector3=game.hero.global_position+Vector3(0,shot[3],0)
			if shot[1]<1.0: at-=game.hero.global_basis.z*.36
			cam.global_position=at+(-game.hero.global_basis.z).rotated(Vector3.UP,shot[1])*shot[2]+Vector3(0,shot[4]-shot[3],0)
			cam.look_at(at);cam.fov=shot[5];cam.reset_physics_interpolation()
			await save("dog-"+id+"-"+shot[0])
	game.profile.selected_dog="tess"
	game.feel.dress()
	game.hero.player.play("idle")
	cam.global_transform=was;cam.fov=fov;cam.reset_physics_interpolation()
	game.hud.show()
	game.set_process(true)
	game.feel.set_process(true)
# Crazy Fields: the menu, the lie of the land, and Tess in mid air.
func silly():
	game.begin(0,true)
	await create_timer(1.2).timeout
	await page("crazy-0-locked","crazy")
	for best in [["meadow_gate",1,"crazy-0-mud-open"],["orchard_rows",3,"crazy-1-menu"]]:
		game.profile.best[best[0]]=best[1]
		game.refresh_jobs()
		game.hud._go("")
		game.update_hud()
		await page(best[2],"crazy")
	game.hud._go("")
	game.begin(game.jobs.size())
	await process_frame
	await view("crazy-2-start",game.sim.dog.p,0.0,.355)
	await view("crazy-3-map",game.sim.dog.p,0.0,1.08)
	game.sim.dog.p=Vector2(-8.73,19.5)
	game.sim.dog.yaw=0
	game.yaw=0
	game.pitch=.30
	var top:=0.0
	for i in 200:
		game.sim.step(Vector2.UP,true)
		game.paint()
		if game.sim.dog.air>.5 and game.sim.dog.rise<.4: break
	print("LEAP air ",snappedf(game.sim.dog.air,.01)," landed ",game.sim.landed," gait ",game.sim.dog.gait)
	game.camera(true)
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	await save("crazy-4-leap",3)
	var cam:Camera3D=game.get_node("View")
	var at:Vector3=game.hero.position
	cam.position=at+Vector3(3.6,.35,-1.6)
	cam.look_at(at+Vector3(0,-.1,0))
	cam.reset_physics_interpolation()
	game.hud.hide()
	await save("crazy-5-leap-side",3)
	game.hud.show()
	# Like the farm views, open the hole in the tour only. No saved stars.
	game.extras[1].unlocked=true
	game.begin(game.jobs.size()+1)
	await process_frame
	await view("crazy-6-mud-map",game.sim.dog.p,0.0,1.08)
	await view("crazy-7-mud-start",game.sim.dog.p,0.0,.355)
	var start:Vector2=game.sim.dog.p
	await view("crazy-9-mud-sun",Vector2(6,6),.85,.24)
	await view("crazy-7-mud-start",start,0.0,.355)
	game.keys[KEY_UP]=true
	game.keys[KEY_SHIFT]=true
	for i in 57: game._physics_process(1./60.)
	game.keys.clear()
	game.field.reset_physics_interpolation()
	cam.reset_physics_interpolation()
	await save("crazy-8-mud-splat",3)
# Breakaway: one running for it, the flow at its height, and the result.
func breakaway():
	game.begin(game.jobs.size()+2)
	await process_frame
	var brain=game.sim.trouble
	game.keys[KEY_UP]=true
	for i in 700:
		game._physics_process(1./60.)
		if brain.who!=null and brain.left<brain.run-70: break
	game.keys.clear()
	print("BOLT made ",brain.made," loose ",brain.who!=null)
	game.field.reset_physics_interpolation()
	game.get_node("View").reset_physics_interpolation()
	await save("trial-1-bolt",3)
	brain.flow=1.0
	game.feel.thrill.shown=1.0
	game.sim.dog.v=Vector2(0,-7.4)
	game.sim.dog.speed=7.4
	await save("trial-2-flow",3)
	brain.caught=5
	brain.made=6
	game.stars=3
	game.set_screen("results")
	await create_timer(1.6).timeout
	await save("trial-3-result")
# Still frames for comparing the same ewe at both phone and portrait scale.
# Only the photo session uses a fixed camera and paused animation samples.
func flock_views():
	var cam:Camera3D=game.get_node("View")
	game.begin(game.levels.find_custom(func(level):return level.id=="downland_drive"))
	await process_frame
	await view("downland-start",game.sim.dog.p,0.0,game.home_pitch)
	game.hud.hide()
	cam.global_position=Vector3(0,55,14)
	cam.look_at(Vector3(0,0,-6))
	cam.reset_physics_interpolation()
	await save("downland-map")
	game.begin(0)
	await process_frame
	game.paint()
	game.field.reset_physics_interpolation()
	game.set_process(false)
	game.feel.set_process(false)
	game.hud.hide()
	var ewe=game.flock[0]
	var at:Vector3=ewe.global_position+Vector3.UP*.43
	cam.fov=35.
	for clip in ["alert","run"]:
		for sheep in game.flock:
			var player:AnimationPlayer=sheep.player
			player.play(clip)
			player.seek(.28*player.current_animation_length,true)
			player.pause()
		for angle in ["side","behind"]:
			var axis:Vector3=ewe.global_basis.x if angle=="side" else ewe.global_basis.z
			cam.global_position=at+axis*2.7+Vector3.UP*.42
			cam.look_at(at)
			cam.reset_physics_interpolation()
			await save("ewe-"+clip+"-"+angle)

func run():
	dest=OS.get_environment("FIELDS_CAPTURE")
	if dest=="" or "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for job in game.jobs: job.unlocked=true
	game.begin(0,true)
	await create_timer(1.6).timeout
	# Isolated four-view comparison for each changed campaign job. The
	# default gallery and every existing check use exactly the same path.
	var only:=OS.get_environment("FIELDS_FARM_LEVEL")
	if not only.is_empty():
		var index:int=game.levels.find_custom(func(level):return level.id==only)
		if index<0: quit(2);return
		for job in game.jobs.slice(0,index): game.profile.best[job.id]=1
		game.refresh_jobs()
		game.begin(index)
		await process_frame
		if game.sim.level.id!=only: quit(2);return
		var spawn:Vector2=game.sim.dog.p
		var pen=game.sim.gaps[-1]
		await view("start",spawn,0.0,game.home_pitch)
		await view("gate",(pen[0]+pen[1])*.5+Vector2(0,7),.2,.32)
		await view("behind",spawn,PI*.75,.30)
		await view("map",spawn,0.0,1.08)
		FileAccess.open(dest+"/cost.json",FileAccess.WRITE).store_string(JSON.stringify(cost))
		print("FIELD FOUR VIEWS ",only," ",cost)
		quit()
		return
	# Inspect the eight launch fields long before the longest film finishes.
	if OS.get_environment("FIELDS_PORTRAIT")=="starts":
		await save("screen-1-title")
		await page("screen-2-jobs","jobs")
		await page("screen-3-dogs","dogs")
		game.hud._go("")
		for hole in game.extras: hole.unlocked=true
		var launch:=["first_paddock","market_garden","meadow_gate","long_meadow","hedge_bend","orchard_edge","the_humps","mud_slide","the_breakaway"]
		for id in launch:
			var index:int=game.levels.find_custom(func(level):return level.id==id)
			if index<0: quit(2);return
			game.begin(index)
			await process_frame
			if game.sim.level.id!=id: quit(2);return
			await view(id,game.sim.dog.p,0.0,game.home_pitch)
			if id=="first_paddock":
				game.stars=3
				for result in ["results","summary"]:
					game.set_screen(result)
					await create_timer(2.).timeout
					await save("screen-6-results" if result=="results" else "screen-7-ending")
				game.set_screen("active")
			if id=="market_garden": await view("track",Vector2(-14.6,21),-.10,.22)
		await flock_views()
		print("START COST ",cost)
		quit()
		return
	# Optional quick comparison from the same camera as the full gallery.
	if OS.get_environment("FIELDS_PORTRAIT")=="1":
		game.hud._go("")
		await dogs()
		game.begin(0)
		await process_frame
		await view("farm-1-a-start",game.sim.dog.p,0.0,game.home_pitch)
		print("FIRST COST ",cost)
		quit()
		return
	await save("screen-1-title")
	await page("screen-2-jobs","jobs")
	await page("screen-3-dogs","dogs")
	await page("screen-4-settings","settings")
	if size_!="": await page("screen-8-crazy","crazy")
	game.hud._go("")
	if size_=="": await dogs()
	for n in (1 if size_!="" else FARMS.size()):
		for j in game.jobs.size():
			if game.jobs[j].id==FARMS[n]: game.begin(j)
		await process_frame
		var tag:="farm-%d-"%(n+1)
		var spawn:Vector2=game.sim.dog.p
		var pen=game.sim.gaps[-1]
		await view(tag+"a-start",spawn,0.0,game.home_pitch)
		if size_=="": await view(tag+"b-gate",(pen[0]+pen[1])*.5+Vector2(0,7),.2,.32)
		if size_=="": await view(tag+"c-behind",spawn,PI*.75,.30)
		await view(tag+"d-map",spawn,0.0,1.08)
		if n==0:
			await view(tag+"a-start",spawn,0.0,game.home_pitch)
			if size_=="":
				game.hud.praise("5 in a row!",.8)
				await create_timer(.35).timeout
				await save("screen-9-praise")
			game.set_screen("paused")
			await create_timer(1.2).timeout
			await save("screen-5-pause")
			game.stars=3
			game.set_screen("results")
			await create_timer(2.0).timeout
			await save("screen-6-results")
			game.set_screen("summary")
			await create_timer(2.0).timeout
			await save("screen-7-ending")
			game.set_screen("active")
	if size_=="":
		# Market Garden is a real field Jay walks, on a December evening.
		for j in game.jobs.size():
			if game.jobs[j].id=="market_garden": game.begin(j)
		await process_frame
		var gate:Vector2=game.sim.dog.p
		await view("farm-1-e-garden",gate,0.0,.355)
		await view("farm-1-f-garden-track",Vector2(-14.6,21),-.10,.22)
		await view("farm-1-g-garden-back",Vector2(-4,2),PI*.8,.28)
		await view("farm-1-h-garden-map",gate,0.0,1.08)
		# Tess pressed against a hedge and a bush with the lens behind them.
		for j in game.jobs.size():
			if game.jobs[j].id=="orchard_edge": game.begin(j)
		await process_frame
		await view("close-1-hedge-behind",Vector2(-3.66,-18),-PI*.5,.355)
		await view("close-2-hedge-beside",Vector2(-3.66,-18),0.0,.355)
		await view("close-3-bush-behind",Vector2(3,14.26),0.0,.355)
		await view("close-4-bush-corner",Vector2(.26,17),PI*.4,.355)
	if size_=="": await silly()
	if size_=="": await breakaway()
	if size_=="": FileAccess.open(dest+"/cost.json",FileAccess.WRITE).store_string(JSON.stringify(cost))
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(160)
	game.queue_free()
	for i in 4: await process_frame
	print("TOUR done")
	quit()
