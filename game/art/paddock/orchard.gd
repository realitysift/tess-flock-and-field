extends "res://game/art/paddock/border.gd"
## Faversham's own spring canopy. The existing apple bed, trunk and
## obstacle transform are untouched. All shoots share one cutout batch,
## using the very same wind and camera parting as the approved fields.

func dress(world)->ShaderMaterial:
    rng.seed=210307
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for piece in world.batches.get("apple",[]):
        var t:Transform3D=piece[0]
        var shade:=Color(.96,.81,.91).lerp(Color(1.,1.,.98),rng.randf())
        for k in 28:
            var theta:=k*N.GOLDEN_ANGLE
            var axis:=Vector3(cos(theta),0,sin(theta))
            var upper:=k>=19
            var size:=rng.randf_range(.57,.76) if not upper else rng.randf_range(.42,.59)
            # Lay the blossoms on the OUTSIDE of the core. The tallest
            # sprays cap the leader; the others spill over the wide forks.
            # All four corners remain inside the 1.30 m bed radius.
            var radial:=.86+.07*sin(theta*2.3) if not upper else .33+.10*sin(theta)
            var root:=Vector3(axis.x*radial,1.06+.15*sin(theta*1.8) if not upper else 1.53,axis.z*radial)
            var rise:=(Vector3.UP+axis*.25).normalized()*size
            var blossom:=k%4!=0 or upper
            card(t*root,t.basis*(axis.cross(Vector3.UP)*size),t.basis*rise,
                BLOSSOM if blossom else LEAF,shade if blossom else Color(.63,.89,.59),t*Vector3(0,1.28,0))
    world.orchard_tree_leaves=finish_cards(world,"AppleSpringCrown",true)
    sprays=SurfaceTool.new()
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    # Shape each poplar with a dark solid heart and broken, sunlit edges.
    for clump in world.batches.get("crown",[]):
        var t:Transform3D=clump[0]
        var size:=t.basis.get_scale()
        clump[0]=t.scaled_local(Vector3(.78,.94,.78))
        clump[1]=Color("3d5e38").lerp(Color("6e863c"),rng.randf()*.56)
        for i in 12:
            var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*N.GOLDEN_ANGLE+t.origin.x)
            var height:=(i%4-1.5)*size.y*.19
            var spread:=.38*sqrt(maxf(.1,1.-pow(height/(size.y*.5),2)))
            var root:=t.origin+axis*Vector3(size.x*spread,0,size.z*spread)+Vector3.UP*(height-size.y*.16)
            var rise:=Vector3.UP*size.y*.34+axis*.17*size.x
            var tint:=Color(.43,.61,.32).lerp(Color(.77,.80,.44),rng.randf()*.72)
            card(root,axis.cross(Vector3.UP)*size.x*.60,rise,LEAF,tint,t.origin)
    # Replace all three old loose-leaf passes with soft alpha-cutout
    # shoots. Leave the existing hedge line and gates exactly where they are.
    for clump in world.batches.get("hedge",[]):
        # The apple crates in the northern yard use the old hedge primitive
        # as their contents; leave those alone.
        var t:Transform3D=clump[0]
        if t.basis.get_scale().y<.6: continue
        hawthorn(clump,true)
    var material:=finish_cards(world,"OrchardBlossom",false)
    petals(world)
    return material

func finish_cards(world,label:String,apple_crown:bool)->ShaderMaterial:
    var material:=ShaderMaterial.new()
    material.shader=preload("res://game/art/paddock/sprays.gdshader")
    material.set_shader_parameter("sprays",preload("res://game/art/paddock/hawthorn.webp"))
    material.set_shader_parameter("orchard_crown",apple_crown)
    material.set_shader_parameter("spring",true)
    var part:=MeshInstance3D.new()
    part.name=label
    sprays.index()
    part.mesh=sprays.commit()
    part.material_override=material
    # The solid crown provides a shadow. Tiny cards should not each
    # render in a second pass on mobile.
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(part)
    return material

# Near blades follow the worn lanes and the circular bed footprint.
# Bed edges are sampled in world metres, not in screen space.
static func grass_mask(world,level:Dictionary={},area:=Rect2())->Image:
    const RES:=224
    var image:=Image.create(RES,RES,false,Image.FORMAT_RG8)
    if not area.has_area(): area=world.bounds
    var cell:=area.size/float(RES)
    var spawn:Vector2=world.bounds.get_center()
    if level.has("dog"): spawn=Vector2(level.dog.p[0],level.dog.p[1])
    var gates:Array[Vector2]=[]
    for gate in level.get("gates",[]):
        gates.append((Vector2(gate.a[0],gate.a[1])+Vector2(gate.b[0],gate.b[1]))*.5)
    var aim:=spawn+Vector2(0,-14)
    var nearest:=INF
    for gate in gates:
        if gate.distance_to(spawn)<nearest:
            nearest=gate.distance_to(spawn)
            aim=gate
    var direction:=(aim-spawn).normalized()
    if direction.length_squared()<.001: direction=Vector2.UP
    var lane_length:=minf(18.,aim.distance_to(spawn))
    for y in RES:
        for x in RES:
            var p:=area.position+Vector2(x+.5,y+.5)*cell
            var q:=p-spawn
            var grain:float=world.noise.get_noise_2dv(p*15.)
            var band:=sin(p.x*.42+p.y*.24)+.55*cos(p.x*.23-p.y*.37)
            var sun:=clampf(.50+.53*smoothstep(-.95,.85,band)-.27+.12*grain,0.,1.)
            var wear:=0.
            for row in world.orchard_rows:
                var span:Vector2=world.orchard_rows[row]
                if p.y>span.x-2. and p.y<span.y+2.:
                    wear=maxf(wear,.53*(1.-smoothstep(.34,1.38,absf(p.x-row)+.18*grain)))
            # The desire line is painted, never a path collider. A curved
            # scuff starts where Tess stands and fades into the orchard rows.
            var along:=q.dot(direction)
            var cross:=absf(q.cross(direction)-.55*sin(along*.35)-.29*grain)
            var footway:=(1.-smoothstep(.10,.72,cross+.24*grain))*smoothstep(-3.,-.5,along)*(1.-smoothstep(lane_length*.42,lane_length+4.,along))
            wear=maxf(wear,footway*(.58+.15*grain))
            for gate in gates:
                wear=maxf(wear,.70*(1.-smoothstep(.45,2.6,p.distance_to(gate))))
            # Fade into a low, flat earth disc but keep the existing bed
            # radius and sparse grass clearance.
            if world._in_planting_bed(Vector3(p.x,0,p.y)): wear=1.
            image.set_pixel(x,y,Color(sun,wear,0.))
    return image

# A handful of individual petals fall from each dwarf tree. No CPU particle
# emitters, blending or collision. The same broad gust as the grass bends them.
func petals(world):
    var apples:Array=world.batches.get("apple",[])
    if apples.is_empty(): return
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in 6:
        for v in [Vector3.ZERO,Vector3(.048*cos(k*TAU/6.),.007*sin(k*2.),.033*sin(k*TAU/6.)),Vector3(.048*cos((k+1)*TAU/6.),0,.033*sin((k+1)*TAU/6.))]:
            surface.set_color(Color(.98,.83,.82) if k%2==0 else Color(.87,.72,.70))
            surface.add_vertex(v)
    surface.generate_normals()
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    mm.mesh=surface.commit()
    mm.instance_count=apples.size()*6
    for i in apples.size():
        var t:Transform3D=apples[i][0]
        for j in 6:
            var a:=j*N.GOLDEN_ANGLE
            var p:=t*Vector3(.55*cos(a),1.48,.55*sin(a))
            var n:=i*6+j
            mm.set_instance_transform(n,Transform3D(Basis.IDENTITY,p))
            mm.set_instance_custom_data(n,Color(N.spread(n),N.spread(n,1.2),N.spread(n,2.4),1.))
    var mat:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled;
#include "res://game/art/gust.gdshaderinc"
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float t=fract(TIME*(.23+.10*INSTANCE_CUSTOM.g)+INSTANCE_CUSTOM.r);
    float sway=field_gust(root.xz,TIME);
    float show_ = smoothstep(0.,.14,t)*(1.-smoothstep(.80,1.,t));
    VERTEX*=show_;
    float tilt=sin(TIME*2.5+INSTANCE_CUSTOM.b*6.28);
    VERTEX.y+=VERTEX.x*tilt;
    VERTEX.xz+=WIND_DIR*(.26+.43*sway)*t+vec2(-WIND_DIR.y,WIND_DIR.x)*.12*sin(t*6.28+INSTANCE_CUSTOM.b*6.28);
    VERTEX.y-=t*1.32;
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
    mat.shader=shader
    var group:=MultiMeshInstance3D.new()
    group.name="FallingPetals"
    group.multimesh=mm
    group.material_override=mat
    group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(group)
