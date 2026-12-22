extends Node3D
# Development collision visualizer. Replaced by the authored farm when available.
func box(at:Vector3,size:Vector3,color:Color,angle:=0.0):
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mesh.material=mat
	node.mesh=mesh
	add_child(node)
	node.position=at
	node.rotation.y=angle

func build(sim):
	box(Vector3(0,-0.08,0),Vector3(340,0.15,340),Color("86a656"))
	for wall in sim.walls:
		var a:Vector2=wall[0]
		var b:Vector2=wall[1]
		var mid:Vector2=(a+b)*0.5
		var n:=ceili(a.distance_to(b)/2.6)
		for i in n+1:
			var pos:=a.lerp(b,float(i)/n)
			box(Vector3(pos.x,0.56,pos.y),Vector3(.14,1.12,.14),Color("684632"))
		for y in [0.38,0.85]:
			box(Vector3(mid.x,y,mid.y),Vector3(a.distance_to(b),0.15,0.09),Color("a88154"),-(b-a).angle())
	for gap in sim.gaps:
		for p in gap: box(Vector3(p.x,0.66,p.y),Vector3(.23,1.32,.23),Color("f5cb65"))
	for o in sim.stones:
		box(Vector3(o.x,.55,o.y),Vector3(o.z*1.6,1.1,o.z*1.6),Color("386b32"))
