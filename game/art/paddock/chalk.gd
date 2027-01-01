extends "res://game/art/paddock/orchard.gd"
## The Downs: low windswept thorns, a bright working smock mill and scuffed
## chalk. No new gameplay geometry, and no extra shadow or translucent passes.

# Reconstruct just the four vertices of the original 48-ring ground grid.
# The exterior roots use its seated triangle, never the analytic hill alone.
static func seated(world,p:Vector2)->float:
    var centre:Vector2=world.bounds.get_center()
    var size:Vector2=world.bounds.size*.65+Vector2(12,12)
    var lo:=centre-size-Vector2(155,155)
    var hi:=lo
    for i in range(-47,49):
        var f:=float(i)/48.
        var q:=centre+size*f+Vector2.ONE*signf(f)*pow(absf(f),4)*155.
        if q.x<=p.x: lo.x=q.x
        elif hi.x<=p.x: hi.x=q.x
        if q.y<=p.y: lo.y=q.y
        elif hi.y<=p.y: hi.y=q.y
    var u:=inverse_lerp(lo.x,hi.x,p.x)
    var v:=inverse_lerp(lo.y,hi.y,p.y)
    var mid:=Vector2(hi.x,lo.y) if u>=v else Vector2(lo.x,hi.y)
    return world._height(lo)*(1.-maxf(u,v))+world._height(mid)*absf(u-v)+world._height(hi)*minf(u,v)

func scrub(world):
    var b:Rect2=world.bounds
    var site:Vector2=world._mill_site()
    # Broken, low hedgerow over the north fold; mill and open skyline remain clear.
    for k in ceili(b.size.x/2.9)+1:
        if k%19>=14: continue
        var x:=b.position.x+k*2.9
        var p:=Vector2(x,b.position.y-35.+3.2*sin(x*.075))
        if p.distance_to(site)<17.: continue
        var h:=rng.randf_range(1.35,2.15)
        world._put("hedge",Vector3(p.x,seated(world,p)+h*.30,p.y),Vector3(rng.randf_range(2.9,4.1),h,2.65),Color("496538"))
    # Scattered low hawthorn/gorse on the outer slopes, in irregular drifts.
    for side in 4:
        for k in 13:
            var t:=rng.randf()
            var p:Vector2
            if side<2:
                p=Vector2(lerpf(b.position.x,b.end.x,t),b.position.y-rng.randf_range(23,45) if side==0 else b.end.y+rng.randf_range(23,45))
            else:
                p=Vector2(b.position.x-rng.randf_range(23,45) if side==2 else b.end.x+rng.randf_range(23,45),lerpf(b.position.y,b.end.y,t))
            if p.distance_to(site)<17.: continue
            for j in 2+k%2:
                var q:=p+Vector2(rng.randf_range(-1.8,1.8),rng.randf_range(-1.5,1.5))
                var h:=rng.randf_range(.67,1.36)
                world._put("hedge",Vector3(q.x,seated(world,q)+h*.24,q.y),Vector3(rng.randf_range(1.6,2.6),h,rng.randf_range(1.6,2.4)),Color("637343"))

func dress_downs(world)->ShaderMaterial:
    rng.seed=210501
    scrub(world)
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
    # Keep the landmark legible, with room for its turning sails above the HUD.
    # The full rotor remains north of the fence even at maximum extension.
    for part in world.batches.get("smock_mill",[]):
        var t:Transform3D=part[0]
        t.basis=t.basis.scaled_local(Vector3.ONE*1.12)
        part[0]=t
    var material:=finish_cards(world,"DownlandThorns",false)
    material.set_shader_parameter("spring",false)
    return material

static func chalk_mask(world,level:Dictionary,area:Rect2)->Image:
    var image:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(image.get_size())
    var spawn:=Vector2(level.dog.p[0],level.dog.p[1])
    var aim:=spawn+Vector2(0,-20)
    var nearest:=INF
    for gate in level.get("gates",[]):
        var at:=(Vector2(gate.a[0],gate.a[1])+Vector2(gate.b[0],gate.b[1]))*.5
        if spawn.distance_to(at)<nearest:
            nearest=spawn.distance_to(at)
            aim=at
    var direction:=(aim-spawn).normalized()
    if direction.length_squared()<.001: direction=Vector2.UP
    var reach:=minf(31.,maxf(9.,spawn.distance_to(aim)))
    for y in image.get_height():
        for x in image.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=image.get_pixel(x,y)
            var fleck:float=world.noise.get_noise_2dv(p*12.)
            var folds:=sin(p.x*.21+sin(p.y*.17)*1.8)+.51*cos(p.y*.28+p.x*.09)
            c.r=clampf(.70*c.r+.26*smoothstep(-.7,.85,folds)+.06,0.,1.)
            var q:=p-spawn
            var along:=q.dot(direction)
            var cross:=absf(q.cross(direction)-.62*sin(along*.27)-.29*fleck)
            var breaks:=smoothstep(-.57,.48,sin(along*1.32+fleck*2.6)+.39*sin(along*3.17))
            var trail:=(1.-smoothstep(.22,.86,cross+.34*fleck+.13*(1.-breaks)))*smoothstep(-3.,-.8,along)*(1.-smoothstep(reach*.53,reach+3.,along))
            c.g=clampf(maxf(c.g*(.89+.14*fleck),trail*(.69+.19*breaks+.10*fleck)),0.,1.)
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
