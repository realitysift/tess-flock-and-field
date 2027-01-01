extends "res://game/core/play_test.gd"

func run():
	if "--test-profile" not in OS.get_cmdline_user_args(): quit(2);return
	game=load("res://game/core/field.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	game.command("play")
	game.set_physics_process(false)
	var pos:Vector2=game.sim.dog.p
	var bounds:Rect2=root.get_visible_rect()
	for tier in [0,2,1,2,0,1]:
		var mode:String=["low","balanced","high"][tier]
		game.profile.settings.quality=mode
		game.quality()
		await process_frame
		var sun:DirectionalLight3D=game.world.sun
		var turf:Material=game.world.get_node("Pasture").material_override
		var filtering:=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if tier==2 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if turf is ShaderMaterial:
			# Painted grass declares its sampler in the shader itself.
			verify(turf.get_shader_parameter("strokes") is Texture2D,mode+" painted strokes")
			verify(turf.get_shader_parameter("pasture_mask") is Texture2D,mode+" painted mask")
			verify("sampler2D strokes : filter_linear_mipmap," in turf.shader.code,mode+" stroke filtering")
		else:
			verify(turf is BaseMaterial3D and turf.texture_filter==filtering,mode+" pasture sampler")
		verify(game.grounding.visible==(tier==0),mode+" contact batch")
		if tier==0:
			var marks:MultiMesh=game.grounding.multimesh
			verify(marks.instance_count==game.sim.sheep.size()+1,"single batch for all animals")
			for k in marks.instance_count:
				var actor=game.hero if k==0 else game.flock[k-1]
				var animal=game.sim.dog if k==0 else game.sim.sheep[k-1]
				# The headless renderer always returns identity for a batch.
				# Check the submitted pose math there and GPU buffer on GL.
				var mark:Transform3D=game.grounding.placement(k,animal,game.height(animal.p)) if DisplayServer.get_name()=="headless" else marks.get_instance_transform(k)
				verify(mark.origin.distance_to(actor.position+Vector3.UP*.012)<.0001,"contact position "+str(k))
		verify(sun.shadow_enabled==(tier>0),mode+" shadow")
		verify((sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)==(tier==2),mode+" splits")
		if tier>0: verify(sun.directional_shadow_max_distance==(55 if tier==2 else 24),mode+" distance")
		verify(is_equal_approx(root.mesh_lod_threshold,[2.4,1.5,1.0][tier]),mode+" lod")
		var area:=float(root.size.x)*root.size.y
		var ceiling:float=[.65,1.0,1.0][tier]
		var limit:float=[468.0,900.0,1440.0][tier]
		var target:=clampf(limit/maxf(1.0,maxf(root.size.y,sqrt(area*9.0/16.0))),.5,ceiling)
		verify(is_equal_approx(root.scaling_3d_scale,target),mode+" colour budget")
		var samples:=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X]
		if OS.has_feature("web_ios") and not str(JavaScriptBridge.eval("location.search")).contains("smooth"):
			samples.fill(Viewport.MSAA_DISABLED)
		verify(root.msaa_3d==samples[tier],mode+" edge sampling")
		if tier>0:
			var full:=int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
			verify(game.world.atlas_size==(full if tier==2 else mini(1024,full)),mode+" shadow budget")
		verify(game.sim.dog.p==pos and root.get_visible_rect()==bounds,mode+" field and canvas unchanged")
	# Weald was the non-painted sample; it now has the painted shared sward.
	# Keep this fixture and verify its new shader at all tiers, then still
	# require the former fixed sampler contract on untouched Kent Downs Estate.
	game.jobs[11].unlocked=true
	game.begin(11)
	await process_frame
	for tier in [0,2,1]:
		game.profile.settings.quality=["low","balanced","high"][tier]
		game.quality()
		await process_frame
		var material:Material=game.world.get_node("Pasture").material_override
		verify(game.world.weald and material is ShaderMaterial,"Weald painted sampler "+str(tier))
		if material is ShaderMaterial:
			verify(material.get_shader_parameter("strokes") is Texture2D,"Weald painted strokes "+str(tier))
			verify(material.get_shader_parameter("pasture_mask") is Texture2D,"Weald painted mask "+str(tier))
			verify("sampler2D strokes : filter_linear_mipmap," in material.shader.code,"Weald stroke filtering "+str(tier))
	# The new cottage's actual lit panes and smoke remain wholly outside the
	# north fence on all three jobs. No added local light or shadow pass.
	for job in [9,10,11]:
		game.jobs[job].unlocked=true
		game.begin(job)
		await process_frame
		var site:Vector3=preload("res://game/art/paddock/weald.gd").cottage_site(game.world,game.sim.dog.p)
		var glass:=game.world.get_node_or_null("WealdLitGlass") as MeshInstance3D
		var exterior:=glass!=null and not glass.cast_shadow
		if exterior:
			for point in glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				exterior=exterior and point.z<game.world.bounds.position.y-.5
		verify(exterior and site.z<game.world.bounds.position.y-9.,"Weald new panes outside north fence "+str(job))
		var smoke:=game.world.get_node_or_null("WealdChimneySmoke") as MeshInstance3D
		verify(smoke!=null and smoke.position.z<game.world.bounds.position.y and not smoke.cast_shadow,"Weald chimney exterior "+str(job))
		verify(game.world.find_children("*","Light3D",true,false).size()==1,"Weald no local window light "+str(job))
	var original_sheep:=preload("res://assets/sheep.glb").instantiate()
	var original_mesh:Mesh=original_sheep.find_children("*","MeshInstance3D",true,false)[0].mesh
	var imported_lods:Array=RenderingServer.mesh_get_surface(original_mesh.get_rid(),0).get("lods",[])
	original_sheep.free()
	game.jobs[12].unlocked=true
	game.begin(12)
	await process_frame
	for tier in [0,2,1]:
		game.profile.settings.quality=["low","balanced","high"][tier]
		game.quality()
		await process_frame
		var material:Material=game.world.get_node("Pasture").material_override
		verify(game.world.chalk and material is ShaderMaterial,"Chalk painted sampler "+str(tier))
		if material is ShaderMaterial:
			verify(material.get_shader_parameter("chalk")==true,"Chalk weather "+str(tier))
			verify(material.get_shader_parameter("strokes") is Texture2D,"Chalk painted strokes "+str(tier))
			verify(material.get_shader_parameter("pasture_mask") is Texture2D,"Chalk painted mask "+str(tier))
			verify("sampler2D strokes : filter_linear_mipmap," in material.shader.code,"Chalk stroke filtering "+str(tier))
		var mill:MultiMeshInstance3D=game.world.get_node("smock_mill")
		verify(mill.material_override is ShaderMaterial and not mill.cast_shadow,"Chalk rotor and shadow "+str(tier))
		if tier>0:
			var sheep:Mesh=game.flock[0].find_children("*","MeshInstance3D",true,false)[0].mesh
			var source:Dictionary=RenderingServer.mesh_get_surface(sheep.get_rid(),0)
			verify(not imported_lods.is_empty() and source.get("lods",[])==imported_lods,"Chalk wool retains exact imported LOD indices "+str(tier))
	# Each real Downs job retains both native flower drifts, and the visual
	# mill is seated outside the playable bounds on the opening camera's right.
	for job in [12,13,14]:
		game.jobs[job].unlocked=true
		game.begin(job)
		await process_frame
		var meadow=game.feel.meadow
		for label in ["ChalkPoppies","ChalkOxeye"]:
			var drift:=meadow.get_node_or_null(label) as MultiMeshInstance3D
			verify(drift!=null and drift.multimesh.instance_count>0 and not drift.cast_shadow,"Chalk native drift "+label+" "+str(job))
		var site:Vector2=game.world._mill_site()
		verify(site.x>game.sim.dog.p.x and site.y<game.world.bounds.position.y-22.,"Chalk opening landmark right and exterior "+str(job))
	for job in [15,16,17]:
		game.jobs[job].unlocked=true
		game.begin(job)
		await process_frame
		for tier in [0,2,1]:
			game.profile.settings.quality=["low","balanced","high"][tier]
			game.quality()
			await process_frame
			var mat:Material=game.world.get_node("Pasture").material_override
			verify(game.world.estate and mat is ShaderMaterial,"Estate painted sampler "+str(job)+" "+str(tier))
			if mat is ShaderMaterial:
				verify(mat.get_shader_parameter("estate")==true and mat.get_shader_parameter("pasture_mask") is Texture2D,"Estate shared mask "+str(job)+" "+str(tier))
			if tier>0:
				var sheep:Mesh=game.flock[0].find_children("*","MeshInstance3D",true,false)[0].mesh
				var source:Dictionary=RenderingServer.mesh_get_surface(sheep.get_rid(),0)
				verify(not imported_lods.is_empty() and source.get("lods",[])==imported_lods,"Estate exact imported LOD "+str(job)+" "+str(tier))
		var site:Vector3=game.world.estate_site()
		verify(site.x>game.sim.dog.p.x and site.z<game.world.bounds.position.y-12.,"Estate exterior manor "+str(job))
		var drift:=game.feel.meadow.get_node_or_null("EstateClover") as MultiMeshInstance3D
		verify(drift!=null and drift.multimesh.instance_count>0 and not drift.cast_shadow,"Estate clover "+str(job))
		var oxeye:=game.feel.meadow.get_node_or_null("EstateOxeye") as MultiMeshInstance3D
		verify(oxeye!=null and oxeye.multimesh.instance_count>0 and not oxeye.cast_shadow,"Estate oxeye "+str(job))
		verify(game.world._height(Vector2(site.x,site.z+9.))==0.,"Estate exterior apron "+str(job))
	for job in [18,19,20]:
		game.jobs[job].unlocked=true
		game.begin(job)
		await process_frame
		for tier in [0,2,1]:
			game.profile.settings.quality=["low","balanced","high"][tier]
			game.quality()
			await process_frame
			var mat:Material=game.world.get_node("Pasture").material_override
			verify(game.world.marsh and mat is ShaderMaterial,"Romney painted sampler "+str(job)+" "+str(tier))
			if mat is ShaderMaterial:
				verify(mat.get_shader_parameter("romney")==true and mat.get_shader_parameter("pasture_mask") is Texture2D,"Romney shared mask "+str(job)+" "+str(tier))
			var ditch:MultiMeshInstance3D=game.world.get_node("ditch")
			verify(ditch.material_override is ShaderMaterial and not ditch.cast_shadow and ditch.material_override.get_shader_parameter("sky") is Texture2D,"Romney painted water "+str(job)+" "+str(tier))
			if tier>0:
				var sheep:Mesh=game.flock[0].find_children("*","MeshInstance3D",true,false)[0].mesh
				var source:Dictionary=RenderingServer.mesh_get_surface(sheep.get_rid(),0)
				verify(not imported_lods.is_empty() and source.get("lods",[])==imported_lods,"Romney exact imported LOD "+str(job)+" "+str(tier))
		var water:=game.world.get_node_or_null("MarshExteriorWater") as MeshInstance3D
		var exterior:=water!=null and not water.cast_shadow
		if exterior:
			for point in water.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				exterior=exterior and game.world.margin_of(Vector2(point.x,point.z))>1.5
		verify(exterior,"Romney new water entirely outside play "+str(job))
		var glass:=game.world.get_node_or_null("MarshLitGlass") as MeshInstance3D
		verify(glass!=null and not glass.cast_shadow,"Romney painted glass without extra light "+str(job))
		var rail:=game.world.get_node_or_null("rail") as MultiMeshInstance3D
		verify(rail!=null and rail.material_override is ShaderMaterial and rail.material_override.get_shader_parameter("painted")==true,"Romney weathered shared rails "+str(job))
		var church:Vector3=game.world.marsh_church_site()
		verify(church.x>game.sim.dog.p.x and church.z<game.world.bounds.position.y-12.,"Romney exterior church "+str(job))
	# Every campaign farm now has shared painted sward. Exercise the same
	# former standard sampler independently on actual raw scenery, before
	# Feel replaces the material, rather than removing this assertion.
	var raw=preload("res://game/core/lighting.gd").new()
	root.add_child(raw)
	raw.build(game.levels[18])
	for tier in [0,2,1]:
		raw.set_quality(tier)
		var material:Material=raw.get_node("Pasture").material_override
		var expected:=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if tier==2 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		verify(material is BaseMaterial3D and material.texture_filter==expected,"standard pasture sampler "+str(tier))
	raw.queue_free()
	if screen_dir!="":
		game.begin(0)
		await process_frame
		game.profile.settings.quality="low"
		game.quality()
		game.field.reset_physics_interpolation()
		game.get_node("View").reset_physics_interpolation()
		await capture("contact-low")
		RenderingServer.render_loop_enabled=true
	game.sound.cue("pause",{})
	game.sound.cue("ambience",{"enabled":false})
	OS.delay_msec(140)
	game.queue_free()
	for i in 4: await process_frame
	print("QUALITY failures ",failures)
	quit(failures)
