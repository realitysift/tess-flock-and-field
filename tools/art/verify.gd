extends SceneTree
const CLIPS={
    "sheep":["alert","graze","run","settle","walk"],
    "tess":["bark","celebrate","crouch","idle","nip","run","sprint","trot","walk"]
}
func _initialize():
    run.call_deferred()

func _check(model:Node3D,id:String) -> bool:
    var meshes=model.find_children("*","MeshInstance3D",true,false)
    if meshes.size()!=1 or not model.transform.is_equal_approx(Transform3D.IDENTITY):return false
    var mesh:MeshInstance3D=meshes[0]
    var bounds=mesh.get_aabb()
    var tris=mesh.mesh.get_faces().size()/3
    var surfaces=mesh.mesh.get_surface_count()
    print(id," ",bounds," surfaces ",surfaces," tris ",tris)
    if abs(bounds.position.y)>.002 or surfaces>3:return false
    for i in surfaces:
        if mesh.mesh.surface_get_material(i)==null:return false
    if id=="apple":
        return surfaces==1 and tris<=1200 and mesh.transform.is_equal_approx(Transform3D.IDENTITY) and absf(bounds.size.x-2.6)<.003 and bounds.size.y<2 and mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo
    if id=="smock_mill":
        return surfaces==1 and tris<=1200 and mesh.transform.is_equal_approx(Transform3D.IDENTITY) and bounds.size.y>19 and bounds.size.y<22 and mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo
    if id in ["sandstone","flint"]:
        return surfaces==1 and tris<=750 and mesh.transform.is_equal_approx(Transform3D.IDENTITY) and absf(bounds.size.x-2)<.003 and bounds.size.y<.8 and mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo
    if id=="gate":return abs(bounds.size.x-4.0)<.1 and abs(bounds.position.x)<.05
    if not CLIPS.has(id):return false
    var skeletons=model.find_children("*","Skeleton3D",true,false)
    var players=model.find_children("*","AnimationPlayer",true,false)
    if skeletons.size()!=1 or players.size()!=1:return false
    var rig:Skeleton3D=skeletons[0]
    var player:AnimationPlayer=players[0]
    var names=["head","spine","root"]
    if id=="tess":
        names.append_array(["paw_fl","paw_fr","paw_bl","paw_br","muzzle","chest","tail"])
        if tris>25000 or not mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo:return false
    else:
        names.append_array(["fl_hoof","fr_hoof","bl_hoof","br_hoof"])
        if tris>4000 or surfaces!=1 or not mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo:return false
    for n in names:
        if rig.find_bone(n)<0:return false
    if rig.get_bone_global_rest(rig.find_bone("head")).origin.z>=0:return false
    print(id," bones ",rig.get_bone_count()," clips ",player.get_animation_list())
    for clip in CLIPS[id]:
        if not player.has_animation(clip):return false
        var a=player.get_animation(clip)
        if a.length<=0 or a.get_track_count()==0:return false
        player.play(clip)
        var min_y=1.0
        for step in 41:
            player.seek(a.length*step/40.0,true)
            player.advance(0)
            if rig.get_bone_global_pose(rig.find_bone("root")).origin.length()>.001:return false
            if clip=="graze":
                var idx=rig.find_bone("head")
                var nose=rig.get_bone_global_pose(idx)*rig.get_bone_global_rest(idx).affine_inverse()*Vector3(0,.605,-.639)
                min_y=minf(min_y,nose.y)
        if clip=="graze":
            print("lowest grazing muzzle centre ",min_y)
            if min_y<.035 or min_y>.09:return false
    return true

func run():
    var ids=OS.get_cmdline_user_args()
    if ids.is_empty():ids=PackedStringArray(["sheep","gate","tess","apple","sandstone","flint","smock_mill"])
    for id in ids:
        var packed=load("res://assets/"+id+".glb")
        if packed==null:
            quit(1)
            return
        var model=packed.instantiate()
        root.add_child(model)
        var passed=_check(model,id)
        model.free()
        if not passed:
            push_error("Contract failed for "+id)
            quit(1)
            return
    print("Art import checks passed")
    quit(0)
