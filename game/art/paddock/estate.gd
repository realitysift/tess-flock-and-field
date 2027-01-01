extends "res://game/art/paddock/orchard.gd"
## Soft late-summer oak and hawthorn, a warm brick facade, and mown parkland.
## The existing internal obstacles, their roots and the field relief stay put.

func dress_park(world)->ShaderMaterial:
    rng.seed=210601
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for kind in ["crown","hedge","bramble"]:
        for clump in world.batches.get(kind,[]):
            var t:Transform3D=clump[0]
            var size:=t.basis.get_scale()
            var inside:bool=world.bounds.has_point(Vector2(t.origin.x,t.origin.z))
            var exterior:=not inside
            var site:Vector3=world.estate_site()
            if kind=="hedge" and t.origin.z<world.bounds.position.y and absf(t.origin.x-site.x)<16. and t.origin.y<2.:
                # Lower the visual hedge to reveal the facade; rails stay put.
                t.origin.y*=.54
                t=t.scaled_local(Vector3(1.,.56,1.))
                size=t.basis.get_scale()
            clump[0]=t.scaled_local(Vector3(.82,.89,.82) if kind=="bramble" else Vector3(.87,.90,.87))
            clump[1]=Color("47683a").lerp(Color("838c42"),rng.randf()*.67)
            for i in (11 if kind=="crown" and exterior else 6 if exterior else 8 if kind=="bramble" else 5):
                var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*N.GOLDEN_ANGLE+t.origin.x)
                var radial:=.39 if exterior else .27 if kind=="bramble" else .24
                var root:=t.origin+Vector3(axis.x*size.x*radial,-size.y*.19+(i%3)*size.y*.11,axis.z*size.z*radial)
                var rise:=Vector3.UP*size.y*.48+axis*size.x*(.13 if exterior else .035)
                var tint:=Color(.47,.65,.33).lerp(Color(.81,.81,.43),rng.randf()*.57)
                card(root,axis.cross(Vector3.UP)*size.x*(.65 if exterior else .46 if kind=="bramble" else .36),rise,LEAF,tint,t.origin)
    var material:=finish_cards(world,"EstateOak",false)
    material.set_shader_parameter("spring",false)
    return material

static func estate_mask(world,level:Dictionary,area:Rect2)->Image:
    var image:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(image.get_size())
    for y in image.get_height():
        for x in image.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=image.get_pixel(x,y)
            var folds:=sin(p.x*.23+sin(p.y*.16)*1.3)+.52*cos(p.y*.33+p.x*.10)
            var mown:=smoothstep(-.2,.6,sin(p.x*.08+p.y*.05)+.45*cos(p.y*.09))
            var rows:=sin(p.x*.95+p.y*.075+.20*sin(p.y*.11))
            var rough:=.36*c.r+.61*smoothstep(-.68,.81,folds)+.025
            c.r=clampf(lerpf(rough,.47+.24*rows,mown*.85),0.,1.)
            if c.g>=.99:
                for ob in level.get("obstacles",[]):
                    var r:=float(ob.r)
                    var d:=p.distance_to(Vector2(ob.p[0],ob.p[1]))
                    if d<r+.18:
                        c.g=minf(c.g,.12+.80*(1.-smoothstep(r*.52,r+.18,d)))
            image.set_pixel(x,y,c)
    return image

static func dress_manor(world,site:Vector3,start:Dictionary):
    var brick:=Color("714335")
    var stone:=Color("c1a47c")
    for key in ["walls","roof","timber"]:
        var pieces:Array=world.batches.get(key,[])
        for i in range(start[key],pieces.size()):
            var tint:Color=pieces[i][1]
            if key=="walls":
                if tint.r>tint.g*1.23 and tint.r>tint.b*1.35:
                    pieces[i][1]=brick.lerp(tint,.14)
                else: pieces[i][1]=stone.lerp(tint,.24)
            elif key=="roof":
                pieces[i][1]=Color("3b4652").lerp(tint,.20)
            elif tint.b>tint.r and tint.g>tint.r:
                pieces[i][1]=Color("455f69").lerp(Color("a78455"),.43 if i%4==1 else .0)
    for j in [-1,1]:
        for y in [1.9,5.0]:
            for x in [-.58,.58]:
                world._put("walls",site+Vector3(j*12.2+x,y,4.56),Vector3(.06,1.65,.05),stone)
                world._put("walls",site+Vector3(j*12.2+x,y+.14,4.56),Vector3(.94,.06,.05),stone)
            world._put("walls",site+Vector3(j*12.2,y-1.03,4.6),Vector3(2.7,.16,.24),stone)
        for y in [1.15,2.1,3.06,4.03,5.0,5.97]:
            world._put("walls",site+Vector3(j*10.38,y,3.12),Vector3(.46,.27,.22),stone)
        for x in [-.31,.31]:
            world._put("walls",site+Vector3(j*6.4+x,11.62,-.50),Vector3(.39,.55,.38),brick.darkened(.13))
    for i in 7:
        var x:float=(i-3)*2.55
        for y in [1.9,5.15]:
            if i==3 and y<2.: continue
            world._put("walls",site+Vector3(x,y-1.13,3.15),Vector3(1.63,.15,.24),stone)
            world._put("walls",site+Vector3(x,y+1.15,3.12),Vector3(1.62,.15,.20),stone)

# Softly painted mortar/courses on existing boxes. Fade the fine grid at
# distance, rather than introducing a shimmering screen-space outline.
static func finish_manor(world,grain:Texture2D):
    var walls:=world.get_node_or_null("walls") as MultiMeshInstance3D
    if not walls: return
    var material:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D pigment : repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
varying vec3 normal_w;
void vertex(){
    world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    normal_w=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 base=COLOR.rgb;
    float brick=smoothstep(.035,.15,base.r-base.g)*smoothstep(.04,.15,base.r-base.b);
    brick*=1.-smoothstep(.56,.78,base.g);
    vec2 p=vec2(abs(normal_w.z)>.5?world_pos.x:world_pos.z,world_pos.y);
    vec2 q=p/vec2(.62,.30);
    q.x+=mod(floor(q.y),2.)*.5;
    vec2 tile=fract(q);
    float minedge=min(min(tile.x,1.-tile.x),min(tile.y,1.-tile.y));
    float aa=max(fwidth(q.x),fwidth(q.y));
    float mortar=(1.-smoothstep(.042,.042+aa,minedge))*(1.-smoothstep(.12,.55,aa));
    float brush=texture(pigment,p*.29).r;
    float mottling=texture(pigment,floor(q)*.095).r;
    vec3 wash=base*mix(.79,1.12,brush);
    vec3 red=wash*mix(.78,1.02,mottling);
    red=mix(red,vec3(.37,.29,.23),mortar*.32);
    ALBEDO=mix(wash,red,brick)*mix(.76,1.,smoothstep(0.,1.8,world_pos.y));
    ROUGHNESS=1.;
}
"""
    material.shader=shader
    material.set_shader_parameter("pigment",grain)
    walls.material_override=material
