extends RefCounted
## Apply once at spawn to the visual child only. Shared mesh and four wool materials.
const COATS := [Color("ebdfca"),Color("f4ead6"),Color("d9c8af"),Color("e7d2b4")]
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
    # Return normalized phase. The gameplay owner starts and changes clips.
    return posmod(seed_id*7919,997)/997.0
