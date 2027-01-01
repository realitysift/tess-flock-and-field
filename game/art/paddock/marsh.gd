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

# New pools sit only on the non-playable apron. Their irregular outline
# avoids the old obvious cylinder circles; the original ditch and reedbed
# batches are untouched. The start looks north at these two water meadows.
static func pools(world,spawn:Vector2)->Array[Vector4]:
    var b:Rect2=world.bounds
    var width:float=b.size.x*.19
    var middle:float=b.get_center().x
    return [Vector4(middle-b.size.x*.27,b.position.y-7.0,width,4.15),
        Vector4(middle+b.size.x*.27,b.position.y-7.7,width*.94,4.25),
        Vector4(b.position.x-8.2,spawn.y-14.,2.7,15.),
        Vector4(b.end.x+8.2,spawn.y-18.,2.8,16.)]

static func pool_edge(p:Vector4,a:float)->Vector2:
    var wave:=1.+.065*sin(3.*a+p.x)+.046*cos(5.*a+p.y)
    return Vector2(p.x,p.y)+wave*Vector2(p.z*cos(a),p.w*sin(a))

static func dress_banks(world,spawn:Vector2):
    for p in pools(world,spawn):
        for i in 58:
            var a:=TAU*float(i)/58.
            if (i/4)%4==2: continue
            var q:=pool_edge(p,a)
            if world.margin_of(q)<1.5: continue
            # Loose interrupted stands; leave a broad band of visible water.
            var tone:=Color("b8ab64").lerp(Color("6b9352"),.5+.5*sin(i*2.1+p.x))
            world._put("reed",Vector3(q.x,0,q.y),Vector3(1.8,8.2+2.3*sin(i*1.7),1.8),tone,Basis(Vector3.UP,a))

static func exterior_water(world,spawn:Vector2,shader:Shader):
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for p in pools(world,spawn):
        var mid:=Vector3(p.x,.15,p.y)
        for i in 48:
            var a:=TAU*float(i)/48.
            var b:=TAU*float(i+1)/48.
            for v in [Vector3(mid.x,.15,mid.z),Vector3(pool_edge(p,b).x,.15,pool_edge(p,b).y),Vector3(pool_edge(p,a).x,.15,pool_edge(p,a).y)]:
                st.set_normal(Vector3.UP)
                st.set_uv(Vector2(0. if v==mid else 1.,0.))
                st.set_color(Color("6a9caa"))
                st.add_vertex(v)
    var node:=MeshInstance3D.new()
    node.name="MarshExteriorWater"
    node.mesh=st.commit()
    var mat:=ShaderMaterial.new()
    mat.shader=shader
    mat.set_shader_parameter("sky",preload("res://game/art/paddock/marsh.webp"))
    mat.set_shader_parameter("pool",true)
    mat.set_shader_parameter("outskirts",true)
    node.material_override=mat
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(node)

static func glass_quad(st:SurfaceTool,at:Vector3,w:float,h:float,side:int,tint:Color):
    for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
        st.set_normal(Vector3(0,0,side))
        st.set_color(tint)
        st.add_vertex(at+Vector3(p.x*w*.5,p.y*h*.5,0.))

static func finish_church(world,site:Vector3):
    # A muted amber glass inset, not point lights or additional bloom.
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1,1]:
        for x in [-4.32,-1.44,1.44,4.32]:
            for j in 3:
                for i in [-1,1]:
                    var tint:=Color("c79452").lerp(Color("ffe0a1"),.32+.28*sin(x+j*2.+i))
                    glass_quad(st,site+Vector3(x+i*.18,1.76+.41*j,side*2.89),.29,.34,side,tint)
            glass_quad(st,site+Vector3(x,2.99,side*2.89),.35,.27,side,Color("ecbf77"))
        for j in 3:
            glass_quad(st,site+Vector3(-5.16,7.46+.32*j,side*1.17),.40,.26,side,Color("cda065").lightened(.07*j))
    var node:=MeshInstance3D.new()
    node.name="MarshLitGlass"
    node.mesh=st.commit()
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    node.material_override=mat
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(node)

static func finish_rails(world):
    var rails:=ShaderMaterial.new()
    rails.shader=preload("res://game/art/paddock/rails.gdshader")
    rails.set_shader_parameter("sheet",preload("res://game/art/paddock/ragstone.webp"))
    rails.set_shader_parameter("painted",true)
    for key in ["post","rail"]:
        var wood:=world.get_node_or_null(NodePath(key)) as MultiMeshInstance3D
        if wood: wood.material_override=rails

static func finish_water(world,spawn:Vector2):
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode unshaded,specular_disabled,cull_disabled;
uniform sampler2D sky : source_color,filter_linear,repeat_enable;
uniform bool pool=false;
uniform bool outskirts=false;
varying vec3 world_pos;
varying float bank;
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float w=length(MODEL_MATRIX[0].xyz);
    float l=length(MODEL_MATRIX[2].xyz);
    bank=outskirts?UV.x:(pool?length(VERTEX.xz)*2.:2.*abs(w<l?VERTEX.x:VERTEX.z));
}
void fragment(){
    if(pool && !outskirts && COLOR.b<COLOR.r){
        ALBEDO=mix(vec3(.27,.34,.15),vec3(.12,.24,.10),smoothstep(.65,1.,bank));
    }else{
        vec3 ray=reflect(normalize(world_pos-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
        vec2 p=world_pos.xz;
        float ripple=sin(p.x*2.2+p.y*.38-TIME*.49)+.45*sin(p.y*1.2-p.x*.67+TIME*.34);
        ray.y=max(.016,ray.y+.008*ripple);
        ray=normalize(ray);
        vec3 pigment=textureLod(sky,vec2(atan(ray.x,-ray.z)/TAU+.5,clamp((51.-degrees(asin(ray.y)))/60.,.002,.998)),0.).rgb;
        float rim=smoothstep(.71,1.0,bank);
        float streak=.5+.5*sin(p.x*.54+p.y*3.15+1.4*sin(p.x*.29)-TIME*.42);
        float gold=smoothstep(.23,.88,streak)*(.45+.55*smoothstep(-.08,.42,ray.z*-1.));
        vec3 still=mix(vec3(.24,.37,.46),pigment,.66);
        still=mix(still,vec3(.91,.70,.39),gold*.48);
        still+=vec3(.045,.044,.028)*ripple;
        ALBEDO=mix(still,vec3(.23,.33,.19),rim*.70);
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
    exterior_water(world,spawn,shader)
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
