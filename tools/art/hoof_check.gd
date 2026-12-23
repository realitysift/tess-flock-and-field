extends SceneTree
## Compare the actual skinned sole against the ground in imported clips.
func _initialize(): run.call_deferred()

func run():
    var ewe=load("res://assets/sheep.glb").instantiate()
    root.add_child(ewe)
    var rig:Skeleton3D=ewe.find_children("*","Skeleton3D")[0]
    var player:AnimationPlayer=ewe.find_children("*","AnimationPlayer")[0]
    var mesh:MeshInstance3D=ewe.find_children("*","MeshInstance3D")[0]
    var ok:=true
    for clip in ["walk","run"]:
        var speed:=1.25 if clip=="walk" else 3.2
        var duration:=player.get_animation(clip).length
        var stance:=.28/(duration*speed)
        var slide:=0.0
        var height:=0.0
        var minimum:=1.0
        var lift:=1.0
        var phases:=[0,.5,.25,.75] if clip=="walk" else [0,.5,.5,0]
        player.play(clip)
        for i in 4:
            var limb:String=["fl","fr","bl","br"][i]
            var joint:=rig.find_bone(limb+"_hoof")
            if joint<0: joint=rig.find_bone(limb+"_shin")
            var points:=PackedVector3Array()
            for s in mesh.mesh.get_surface_count():
                var data:=mesh.mesh.surface_get_arrays(s)
                var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
                var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
                var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
                for j in vertices.size():
                    if vertices[j].y>.092: continue
                    if weights[j*4]>.99 and mesh.skin.get_bind_name(bones[j*4])==rig.get_bone_name(joint):
                        points.append(vertices[j])
            if points.is_empty():
                push_error("Missing sole "+limb)
                quit(1)
                return
            var rest:=rig.get_bone_global_rest(joint)
            var centre:=Vector3(0,0,0)
            var high:=0.0
            for v in points: centre+=v
            centre/=points.size()
            for j in 122:
                var phase:=stance*j/60.0 if j<=60 else stance+(1.0-stance)*(j-60)/61.0
                player.seek(fposmod(phase-phases[i],1.0)*duration,true)
                player.advance(0)
                var delta:=rig.get_bone_global_pose(joint)*rest.affine_inverse()
                var sole:=1.0
                for v in points: sole=minf(sole,(delta*v).y)
                minimum=minf(minimum,sole)
                high=maxf(high,sole)
                if j<=60:
                    slide=maxf(slide,absf((delta*centre).z-centre.z-(phase*duration*speed-.14)))
                    height=maxf(height,absf(sole))
            lift=minf(lift,high)
        print(clip," worst stance longitudinal/sole mm ",slide*1000," / ",height*1000," minimum y mm ",minimum*1000," least swing clearance mm ",lift*1000)
        ok=ok and slide<.01 and height<.008 and minimum>-.005 and lift>.045
    ewe.free()
    quit(0 if ok else 1)
