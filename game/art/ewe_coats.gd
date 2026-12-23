extends RefCounted
## Apply once at spawn to the visual child only. Shared mesh and four wool materials.
const COATS := [Color("d5cab5"),Color("dfd6c4"),Color("c6b499"),Color("d1ba97")]
static var wool:Dictionary = {}

static func apply(model:Node3D, sheep_id:String) -> float:
    var seed_id:=sheep_id.hash()
    var slot:=posmod(seed_id,COATS.size())
    var meshes:=model.find_children("*","MeshInstance3D",true,false)
    for part:MeshInstance3D in meshes:
        for i in part.mesh.get_surface_count():
            var original=part.mesh.surface_get_material(i)
            if original==null or original.resource_name!="Oat": continue
            if not wool.has(slot):
                var coat:=original.duplicate() as StandardMaterial3D
                coat.albedo_color=COATS[slot]
                wool[slot]=coat
            part.set_surface_override_material(i,wool[slot])
    # Every bound sheep is a child of its Actor in the current field.
    var actor:=model.get_parent()
    if actor is Node3D and actor.get_parent() is Node3D:
        var field:=actor.get_parent()
        var poses=field.get_node_or_null("FlockPose")
        if not poses:
            poses=preload("res://game/art/flock_pose.gd").new()
            poses.name="FlockPose"
            poses.process_physics_priority=1
            field.add_child(poses)
        poses.register(actor,model)
    # Return normalized phase. The gameplay owner starts and changes clips.
    return posmod(seed_id*7919,997)/997.0
