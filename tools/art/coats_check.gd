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
        ok=ok and skin.mesh.get_surface_count()==1 and wool!=null and wool.vertex_color_use_as_albedo
        if i==0:
            var colors_in_mesh=skin.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
            var dark:=0
            var pale:=0
            for c in colors_in_mesh:
                if c.r<.2: dark+=1
                if c.r>.65: pale+=1
            print("baked coat samples, dark ",dark," pale ",pale)
            ok=ok and dark>50 and pale>100
        model.free()
    print("160 spawns, ",colors.size()," wool tones, ",Coats.wool.size()," materials, ",phases.size()," phases")
    quit(0 if ok and colors.size()==4 and Coats.wool.size()==4 and phases.size()>80 else 1)
