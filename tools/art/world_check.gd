extends SceneTree
const WorldArt=preload("res://game/art/world.gd")
func _initialize():
    run.call_deferred()
func run():
    var source=OS.get_cmdline_user_args()[0]
    var data=JSON.parse_string(FileAccess.get_file_as_string(source))
    var art=WorldArt.new()
    root.add_child(art)
    for farm in ["Offham","Faversham","Mereworth","Weald","North Downs Chalk","Kent Downs Estate","Romney Marsh"]:
        data.farm=farm
        var t=Time.get_ticks_usec()
        art.build(data)
        var pasture=art.get_node("Pasture")
        var arrays=pasture.mesh.surface_get_arrays(0)
        var normal=arrays[Mesh.ARRAY_NORMAL][arrays[Mesh.ARRAY_VERTEX].size() >> 1]
        print(farm," nodes ",art.get_child_count()," ground normal ",normal," build ms ",(Time.get_ticks_usec()-t)*.001)
        var tile=pasture.material_override.albedo_texture
        var tris=arrays[Mesh.ARRAY_INDEX].size()/3
        print("ground triangles ",tris,", tile ",tile.get_size())
        if tris>36000 or tile.get_size()!=Vector2(256,256) or arrays[Mesh.ARRAY_TEX_UV].size()!=arrays[Mesh.ARRAY_VERTEX].size():
            quit(1)
            return
        if normal.y<.8 or art.ground_height(Vector2.ZERO)!=0 or not art.sun.shadow_enabled:
            quit(1)
            return
        art.set_quality(0)
        if art.sun.shadow_enabled:
            quit(1)
            return
        art.set_quality(1)
    art.free()
    quit()
