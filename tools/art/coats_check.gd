extends SceneTree
const Coats=preload("res://game/art/ewe_coats.gd")
func _initialize():
    var ewe=load("res://assets/sheep.glb")
    var phases:Dictionary={}
    var colors:Dictionary={}
    var ok:=true
    for i in 160:
        var model=ewe.instantiate()
        var id="ewe-%03d"%i
        var phase=Coats.apply(model,id)
        phases[phase]=true
        ok=ok and phase==Coats.apply(model,id) and phase>=0 and phase<1
        var skin=model.find_children("*","MeshInstance3D",true,false)[0]
        var wool=skin.get_surface_override_material(0)
        if wool:
            colors[wool.albedo_color]=true
        ok=ok and skin.get_surface_override_material(1)==null
        model.free()
    print("160 spawns, ",colors.size()," wool tones, ",Coats.wool.size()," materials, ",phases.size()," phases")
    quit(0 if ok and colors.size()==4 and Coats.wool.size()==4 and phases.size()>80 else 1)
