extends MultiMeshInstance3D
## Low has no shadow map. A single batch of feathered marks grounds the
## animals without rendering the farm or any animated meshes a second time.
func setup(n:int):
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
void fragment() {
	vec2 xy=UV*2.0-1.0;
	float shade=1.0-smoothstep(0.08,1.0,dot(xy,xy));
	ALBEDO=vec3(0.032,0.048,0.024);
	ALPHA=0.43*shade*shade;
}
"""
	material.shader=shader
	var patch:=PlaneMesh.new()
	patch.size=Vector2.ONE
	patch.material=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=patch
	multimesh.instance_count=n+1

func placement(index:int,animal,ground:float)->Transform3D:
	var axes:=Basis(Vector3.UP,animal.yaw).scaled_local(Vector3(.78,1.0,1.49) if index==0 else Vector3(.98,1.0,1.28))
	var centre:=Vector3(animal.p.x,ground+.012,animal.p.y)
	return Transform3D(axes,centre)

func follow(sim,world,snap:bool):
	multimesh.set_instance_transform(0,placement(0,sim.dog,world.ground_height(sim.dog.p)))
	for i in sim.sheep.size():
		var s=sim.sheep[i]
		multimesh.set_instance_transform(i+1,placement(i+1,s,world.ground_height(s.p)))
	if snap:
		for i in multimesh.instance_count: multimesh.reset_instance_physics_interpolation(i)
