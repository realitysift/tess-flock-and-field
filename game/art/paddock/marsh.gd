extends "res://game/art/paddock/orchard.gd"
## Romney: low willow crowns, wet grazing and bank plants. Existing
## ditch/crossing footprints and reed roots remain exactly where laid out.

func dress_marsh(world)->ShaderMaterial:
    rng.seed=210701
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for clump in world.batches.get("crown",[]):
        var t:Transform3D=clump[0]
        var size:=t.basis.get_scale()
        clump[0]=t.scaled_local(Vector3(.84,.87,.84))
        clump[1]=Color("42634a").lerp(Color("899653"),rng.randf()*.65)
        for i in 8:
            var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*N.GOLDEN_ANGLE+t.origin.x)
            var root:=t.origin+Vector3(axis.x*size.x*.32,-size.y*.16+(i%3)*size.y*.10,axis.z*size.z*.32)
            card(root,axis.cross(Vector3.UP)*size.x*.56,Vector3.UP*size.y*.38+axis*size.x*.09,LEAF,Color(.46,.66,.40).lerp(Color(.80,.84,.55),rng.randf()*.64),t.origin)
    var mat:=finish_cards(world,"MarshWillows",false)
    mat.set_shader_parameter("spring",false)
    return mat

static func marsh_mask(world,level:Dictionary,area:Rect2)->Image:
    var img:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(img.get_size())
    var dykes:Array[PackedVector2Array]=[]
    for seg in level.get("fences",[]):
        var a:=Vector2(seg.a[0],seg.a[1])
        var b:=Vector2(seg.b[0],seg.b[1])
        if world._divider(Vector3(a.x,0,a.y),Vector3(b.x,0,b.y),level.pen): dykes.append(PackedVector2Array([a,b]))
    for y in img.get_height():
        for x in img.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=img.get_pixel(x,y)
            var wet:=sin(p.x*.12+p.y*.07+1.7*sin(p.y*.09))+.43*sin(p.x*.31-p.y*.24)
            c.r=clampf(.38*c.r+.62*smoothstep(-.92,.91,wet)+.07,0.,1.)
            # Keep the water body free of blades, including the narrow
            # inner banks. Open causeways are not in the segment list.
            for seg in dykes:
                var d:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,seg[0],seg[1]))
                c.g=maxf(c.g,.94*(1.-smoothstep(.34,.92,d)))
            img.set_pixel(x,y,c)
    return img

static func finish_water(world):
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode unshaded,specular_disabled;
uniform sampler2D sky : source_color,filter_linear,repeat_enable;
uniform bool pool=false;
varying vec3 world_pos;
varying float bank;
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float w=length(MODEL_MATRIX[0].xyz);
    float l=length(MODEL_MATRIX[2].xyz);
    bank=pool?length(VERTEX.xz)*2.:2.*abs(w<l?VERTEX.x:VERTEX.z);
}
void fragment(){
    if(pool && COLOR.b<COLOR.r){
        ALBEDO=COLOR.rgb*vec3(.87,.92,.75);
    }else{
        vec3 ray=reflect(normalize(world_pos-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
        vec2 p=world_pos.xz;
        float ripple=sin(p.x*2.2+p.y*.38-TIME*.49)+.45*sin(p.y*1.2-p.x*.67+TIME*.34);
        ray.y=max(.016,ray.y+.008*ripple);
        ray=normalize(ray);
        vec3 pigment=textureLod(sky,vec2(atan(ray.x,-ray.z)/TAU+.5,clamp((51.-degrees(asin(ray.y)))/60.,.002,.998)),0.).rgb;
        float rim=smoothstep(.65,1.0,bank);
        vec3 still=mix(vec3(.19,.34,.36),pigment,.68);
        still+=vec3(.025,.036,.025)*ripple;
        ALBEDO=mix(still,vec3(.19,.28,.22),rim*.48);
    }
}
"""
    for key in ["ditch","bale"]:
        var node:=world.get_node_or_null(NodePath(key)) as MultiMeshInstance3D
        if not node: continue
        var mat:=ShaderMaterial.new()
        mat.shader=shader
        mat.set_shader_parameter("sky",preload("res://game/art/paddock/marsh.webp"))
        mat.set_shader_parameter("pool",key=="bale")
        node.material_override=mat
    var reed:=world.get_node_or_null("reed") as MultiMeshInstance3D
    if reed:
        var reeds:=ShaderMaterial.new()
        reeds.shader=Shader.new()
        reeds.shader.code="""
shader_type spatial;
render_mode cull_disabled,specular_disabled;
#include "res://game/art/gust.gdshaderinc"
varying float tip;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    tip=smoothstep(0.,.105,VERTEX.y);
    float sway=field_gust(root.xz,TIME);
    VERTEX.xz*=.76;
    vec3 bend=vec3(WIND_DIR.x,0.,WIND_DIR.y)*(.025+.055*sway)*tip*tip;
    VERTEX+=inverse(mat3(MODEL_MATRIX))*bend;
    // Sink the distant subpixel stems rather than letting black spikes flicker.
    VERTEX.y*=1.-.52*smoothstep(18.,46.,distance(root,CAMERA_POSITION_WORLD));
}
void fragment(){
    ALBEDO=COLOR.rgb*mix(vec3(.64,.79,.61),vec3(1.10,1.12,.81),tip);
    EMISSION=COLOR.rgb*vec3(.08,.10,.03)*tip;
    ROUGHNESS=1.;
}
"""
        reed.material_override=reeds
