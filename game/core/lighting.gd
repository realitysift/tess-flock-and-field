extends "res://game/art/world.gd"
# Override only the light factory. Do not allocate the procedural radiance sky.
func _light():
	var sky_env:=Environment.new()
	sky_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky_env.fog_enabled=true
	var light:=WorldEnvironment.new()
	light.environment=sky_env
	add_child(light)
	sun=DirectionalLight3D.new()
	sun.name="WinterSun"
	sun.rotation_degrees=Vector3(-39,-38,0)
	sun.light_color=Color("ffe2ae")
	sun.shadow_enabled=quality>0
	sun.directional_shadow_max_distance=38
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	# Compatibility allocates a radiance cubemap per Sky even with flat ambient.
	# This distant unlit dome needs neither radiance nor specular probes.
	sky_env.background_mode=Environment.BG_COLOR
	sky_env.background_color=Color("9ccde3")
	sky_env.sky=null
	sky_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	sky_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sky_env.ambient_light_energy=.39
	sky_env.ambient_light_color=Color("d8e7fc")
	sky_env.fog_light_color=Color("d1e2d9")
	sky_env.fog_density=.003
	sun.light_energy=.57
	sun.light_color=sun.light_color.lerp(Color.WHITE,.60)
	var horizon:=MeshInstance3D.new()
	var sphere:=SphereMesh.new()
	sphere.radius=172
	sphere.height=344
	sphere.flip_faces=true
	sphere.radial_segments=32
	sphere.rings=16
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
varying float altitude;
void vertex(){altitude=VERTEX.y/172.0;}
void fragment(){
	float t=smoothstep(-.035,.36,altitude);
	ALBEDO=mix(vec3(.94,.92,.79),vec3(.32,.63,.86),t);
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	sphere.material=mat
	horizon.mesh=sphere
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(horizon)

# Keep the near shadow on Balanced. One short projection avoids a
# second draw of every distant tree, rail and moving animal.
func set_quality(value:int):
	super.set_quality(value)
	# Preserve grass texture detail at grazing angles without changing
	# animal, fence, HUD or Low quality samplers.
	var field:=get_node_or_null("Pasture") as MeshInstance3D
	if field and field.material_override is BaseMaterial3D:
		var turf:=field.material_override as BaseMaterial3D
		turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if quality>0 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow_budget(quality)
	if not is_instance_valid(sun): return
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	if quality==1: sun.directional_shadow_max_distance=24


# There is one game viewport. Keep a single near shadow on Balanced,
# and reserve the platform's large atlas for the two High cascades.
# Skip reallocation on sliders and level changes. Low has no sun shadows.
static var atlas_size:=0
func shadow_budget(tier:int):
	if tier==0: return
	var full:=int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"))
	var pixels:=mini(1024,full) if tier==1 else full
	if pixels!=atlas_size:
		RenderingServer.directional_shadow_atlas_set_size(pixels,true)
		atlas_size=pixels
