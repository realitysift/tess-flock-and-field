extends SceneTree
# Capture the same live world at different exposures for camera review.
func _initialize(): run.call_deferred()
func run():
	var dest:=OS.get_environment("FIELDS_CAPTURE")
	if dest=="" or "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	# Check moving shadow anchors and compare the crowded gates. Early
	# field measurements cannot establish a saving at the gate.
	var errors:int=await preload("res://game/platform/stride_view.gd").new().record(self,dest)
	if not errors: errors+=await preload("res://game/platform/stride_view.gd").new().ring(self,dest)
	if not errors: errors+=await preload("res://game/platform/stride_view.gd").new().edges(self,dest)
	if not errors and not "--stride-only" in OS.get_cmdline_user_args():
		errors+=await preload("res://game/platform/shadow_pair.gd").new().run(self,dest,true)
	if errors or DisplayServer.get_name()=="headless":
		quit(1 if errors else 0)
		return
	var game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	game.command("play")
	game.set_physics_process(false)
	var env:Environment=game.world.find_children("*","WorldEnvironment",true,false)[0].environment
	var sun:DirectionalLight3D=game.world.sun
	print("Lights ",game.find_children("*","DirectionalLight3D",true,false).size()," active sky ",env.sky," colour ",sun.light_color," energy ",sun.light_energy)
	var tests=[
		["reference",1.21,.52,1.0,1.0],
		["linear",1.21,.52,1.0,1.0],
		["day",.76,.39,.90,.75],
		["late",.66,.33,.8,.65],
		["deep",.42,.22,.70,.45]
	]
	for m in tests:
		if m[0]!="reference": env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
		sun.light_energy=m[1]
		env.ambient_light_energy=m[2]
		env.tonemap_exposure=m[3]
		env.background_energy_multiplier=m[4]
		for i in 4: await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		if image.save_png(dest+"/"+m[0]+".png")!=OK: quit(3);return
	game.queue_free()
	for i in 5: await process_frame
	quit()
