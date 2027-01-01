extends "res://game/art/paddock/orchard.gd"
## The Downs: low windswept thorns, a bright working smock mill and scuffed
## chalk. No new gameplay geometry, and no extra shadow or translucent passes.

func dress_downs(world)->ShaderMaterial:
    rng.seed=210501
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for clump in world.batches.get("hedge",[]):
        var t:Transform3D=clump[0]
        var size:=t.basis.get_scale()
        clump[0]=t.scaled_local(Vector3(.83,.88,.83))
        clump[1]=Color("365938").lerp(Color("648945"),rng.randf()*.72)
        for i in 9:
            var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*N.GOLDEN_ANGLE+t.origin.x)
            var rise:=Vector3.UP*size.y*.38+Vector3(.14,0,.06)*size.x
            var p:=t.origin+Vector3(axis.x*size.x*.38,-size.y*.21,axis.z*size.z*.38)
            card(p,axis.cross(Vector3.UP)*size.x*.58,rise,LEAF,Color(.47,.65,.34).lerp(Color(.73,.84,.49),rng.randf()*.76),t.origin)
    # Enlarge the exterior landmark in place, on its existing seated plinth.
    # The full rotor remains north of the fence even at maximum extension.
    for part in world.batches.get("smock_mill",[]):
        var t:Transform3D=part[0]
        t.basis=t.basis.scaled_local(Vector3.ONE*1.18)
        part[0]=t
    var material:=finish_cards(world,"DownlandThorns",false)
    material.set_shader_parameter("spring",false)
    return material

static func chalk_mask(world,level:Dictionary,area:Rect2)->Image:
    var image:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(image.get_size())
    for y in image.get_height():
        for x in image.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=image.get_pixel(x,y)
            var fleck:float=world.noise.get_noise_2dv(p*12.)
            var folds:=sin(p.x*.21+sin(p.y*.17)*1.8)+.51*cos(p.y*.28+p.x*.09)
            c.r=clampf(.70*c.r+.26*smoothstep(-.7,.85,folds)+.06,0.,1.)
            c.g=clampf(c.g*(.79+.21*smoothstep(-.43,.49,fleck)),0.,1.)
            image.set_pixel(x,y,c)
    return image

static func dress_mill(world):
    var mill:=world.get_node_or_null("smock_mill") as MultiMeshInstance3D
    if not mill: return
    var material:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode diffuse_lambert,specular_disabled;
varying float lime;
void vertex(){
    // The original mesh's four shutter sails lie on local z=4.28.
    // Exclude the stage, whose railing ends at y=5.05.
    // Rotate the rigid rotor only, not the plinth or building.
    float rotor=step(4.05,VERTEX.z)*step(5.06,VERTEX.y);
    float a=TIME*.19;
    mat2 r=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
    VERTEX.xy=mix(VERTEX.xy,vec2(0.,12.8)+r*(VERTEX.xy-vec2(0.,12.8)),rotor);
    NORMAL.xy=mix(NORMAL.xy,r*NORMAL.xy,rotor);
    // Advance the sails clear of the gallery rail as they turn.
    VERTEX.z+=rotor*.90;
    lime=max(rotor,step(4.1,VERTEX.y)*(1.-step(11.93,VERTEX.y)));
}
void fragment(){
    vec3 whitewash=mix(COLOR.rgb,vec3(.95,.94,.86),.72*lime*smoothstep(.43,.81,COLOR.r));
    ALBEDO=whitewash;
    ROUGHNESS=.94;
}
"""
    material.shader=shader
    mill.material_override=material
    # Rotation exceeds the parked sail mesh bounds.
    mill.extra_cull_margin=4.
