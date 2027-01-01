extends "res://game/art/paddock/orchard.gd"
## The Weald is a wooded valley rather than another orchard. Dress the
## existing copses and rails, and keep the brook and new landmarks outside
## playable bounds. The base world still owns every obstacle and height.

func dress_valley(world,spawn:Vector2)->ShaderMaterial:
    rng.seed=210410
    sprays.begin(Mesh.PRIMITIVE_TRIANGLES)
    for clump in world.batches.get("crown",[]):
        var t:Transform3D=clump[0]
        var size:=t.basis.get_scale()
        clump[0]=t.scaled_local(Vector3(.91,.96,.91))
        clump[1]=Color("254632").lerp(Color("476037"),rng.randf()*.82)
        for k in 10:
            var axis:=Vector3.RIGHT.rotated(Vector3.UP,k*N.GOLDEN_ANGLE+t.origin.x)
            var height:=(float(k%4)-1.5)*size.y*.19
            var root:=t.origin+axis*Vector3(size.x*.35,0,size.z*.35)+Vector3.UP*(height-size.y*.11)
            var rise:=Vector3.UP*size.y*.53+axis*.15*size.x
            var tint:=Color(.23,.42,.27).lerp(Color(.68,.70,.37),rng.randf())
            card(root,axis.cross(Vector3.UP)*size.x*.91,rise,LEAF,tint,t.origin)
    for clump in world.batches.get("hedge",[]):
        hawthorn(clump,false)
    var material:=finish_cards(world,"WealdWoodland",false)
    material.set_shader_parameter("spring",false)
    landmarks(world,spawn)
    return material

func landmarks(world,spawn:Vector2):
    bridge(world,spawn)
    cottage(world,cottage_site(world,spawn))

static func cottage_site(world,spawn:Vector2)->Vector3:
    # North apron, between the fence and the far woodland. The opening
    # camera sees the roof and windows well below and beside its HUD.
    var x:=clampf(spawn.x+16.,world.bounds.position.x+12.,world.bounds.end.x-12.)
    return Vector3(x,0.,world.bounds.position.y-10.5)

func piece(world,kind:String,p:Vector3,size:Vector3,tint:String,basis:=Basis.IDENTITY):
    world._put(kind,p,size,Color(tint),basis)

# A small old ragstone footbridge spans the decorative brook, never a
# gameplay crossing. The rail and existing water mesh remain in place.
func bridge(world,spawn:Vector2):
    var b:Rect2=world.bounds
    var z:=clampf(spawn.y-68.,b.position.y+9.,b.end.y-9.)
    var x:=b.end.x+6.15+sin(z*.136)*1.33+sin(z*.43)*.28
    var radius:=3.51+.42*sin(z*.21)
    var span:=radius*.69
    var deck:=3.12
    for side in [-1.,1.]:
        var dz:float=side*1.16
        # Keyed wedge-like blocks along an elliptical arch.
        for i in 14:
            var a:float=(i+.5)*PI/14.
            var p:=Vector3(x+cos(a)*span,.19+sin(a)*2.55,z+dz)
            var tangent:=Vector3(-sin(a)*span,cos(a)*2.55,0)
            piece(world,"walls",p,Vector3(tangent.length()*PI/14.+.08,.32,.42),"cbbba0",Basis(Vector3.BACK,atan2(tangent.y,tangent.x)))
        for s in [-1.,1.]:
            piece(world,"walls",Vector3(x+s*(span+.28),.57,z+dz),Vector3(.78,1.40,.58),"807362")
        piece(world,"walls",Vector3(x,deck+.25,z+dz),Vector3(2.*span+1.25,.48,.25),"c8be9b")
        piece(world,"roof",Vector3(x,deck+.51,z+dz),Vector3(2.*span+1.35,.12,.38),"a79a7c")
    piece(world,"walls",Vector3(x,deck-.13,z),Vector3(2.*span+1.16,.28,2.15),"9c9076")
    for side in [-1.,1.]:
        piece(world,"walls",Vector3(x+side*(span+.45),.70,z),Vector3(.81,1.60,2.10),"8b7964")

# Proper small Wealden cottage with warm plaster above a ragstone plinth,
# dark weatherboards, tiled pitched roof and a chimney. No new collision.
func cottage(world,p:Vector3):
    var start:Dictionary={}
    for key in ["walls","roof","timber"]: start[key]=world.batches.get(key,[]).size()
    var turn:=Basis(Vector3.UP,-.14)
    var wall:=Vector3(7.0,2.85,4.4)
    var s:=Color("f0d9b8")
    world._put("walls",p+Vector3.UP*1.43,wall,s,turn)
    world._put("walls",p+Vector3.UP*.34,Vector3(7.14,.68,4.54),Color("928374"),turn)
    for side in [-1.,1.]:
        var roof_p:=p+turn*Vector3(0,3.41,side*1.22)
        piece(world,"roof",roof_p,Vector3(7.56,.18,2.83),"9c4d31",turn*Basis(Vector3.RIGHT,side*.50))
        for i in 5:
            var z:float=side*(.43+i*.44)
            var y:=4.04-absf(z)*.55
            piece(world,"roof",p+turn*Vector3(0,y,z),Vector3(7.60,.075,.14),"bb7354",turn)
        for x in [-1.,1.]:
            var c:=p+turn*Vector3(x*2.1,1.79,side*2.23)
            piece(world,"timber",c,Vector3(1.02,1.04,.15),"453e35",turn)
            piece(world,"walls",c+turn*Vector3(0,0,side*.095),Vector3(.76,.78,.08),"e3bb75",turn)
            piece(world,"timber",c+turn*Vector3(0,0,side*.15),Vector3(.073,.9,.07),"eee0c3",turn)
            piece(world,"timber",c+turn*Vector3(0,0,side*.15),Vector3(.84,.07,.07),"eee0c3",turn)
        piece(world,"timber",p+turn*Vector3(0,1.12,side*2.24),Vector3(.99,2.24,.14),"513a30",turn)
        piece(world,"timber",p+turn*Vector3(0,2.80,side*2.25),Vector3(7.04,.17,.14),"5b4738",turn)
    for side in [-1.,1.]:
        for i in 5:
            piece(world,"walls",p+turn*Vector3(side*3.48,2.96+i*.205,0),Vector3(.18,.23,4.25-i*.79),"c8b28e",turn)
    piece(world,"roof",p+turn*Vector3(0,4.13,0),Vector3(7.61,.16,.24),"a55b40",turn)
    piece(world,"walls",p+turn*Vector3(2.54,4.32,.42),Vector3(.76,1.67,.83),"a27152",turn)
    piece(world,"roof",p+turn*Vector3(2.54,5.17,.42),Vector3(.95,.15,1.02),"695148",turn)
    # Scale only this new exterior composition, never the fence or obstacle meshes.
    const SCALE:=1.96
    for key in start:
        for i in range(start[key],world.batches[key].size()):
            var t:Transform3D=world.batches[key][i][0]
            t.origin=p+(t.origin-p)*SCALE
            t.basis=t.basis.scaled_local(Vector3.ONE*SCALE)
            world.batches[key][i][0]=t
    chimney_smoke(world,p+turn*Vector3(2.54,5.21,.42)*SCALE)
    cottage_glass(world,p,turn,SCALE)

# Lit panes are static pigment, not a local light. One mesh with a soft
# warm tint holds the small windows together even in the distant view.
static func cottage_glass(world,p:Vector3,turn:Basis,factor:float):
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-1.,1.]:
        for x in [-1.,1.]:
            var centre:=Vector3(x*2.1,1.79,side*2.415)
            for dx in [-.19,.19]:
                for dy in [-.19,.19]:
                    for corner in [Vector2(-.15,-.15),Vector2(.15,-.15),Vector2(.15,.15),Vector2(-.15,-.15),Vector2(.15,.15),Vector2(-.15,.15)]:
                        st.add_vertex(p+turn*(centre+Vector3(dx+corner.x,dy+corner.y,0.))*factor)
    var pane:=MeshInstance3D.new()
    pane.name="WealdLitGlass"
    pane.mesh=st.commit()
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.albedo_color=Color("f4cf88")
    pane.material_override=mat
    pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(pane)


# A single softly drifting billboard for the chimney, no particles, shadow,
# per-frame node updates or collision. The low-alpha edges disappear in mist.
func chimney_smoke(world,p:Vector3):
    var node:=MeshInstance3D.new()
    node.name="WealdChimneySmoke"
    var quad:=QuadMesh.new()
    quad.size=Vector2(4.8,5.2)
    node.mesh=quad
    var mat:=ShaderMaterial.new()
    mat.shader=Shader.new()
    mat.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never;
void vertex(){
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    float y=1.-UV.y;
    float x=UV.x-.34-.26*y-.055*sin(TIME*.64+y*6.);
    float width=.041+.15*y;
    float body=exp(-x*x/(width*width))*(1.-smoothstep(.52,1.,y))*smoothstep(0.,.09,y);
    float wisps=.67+.33*sin(22.*y-TIME*.9+4.*x);
    ALBEDO=vec3(.91,.82,.68);
    ALPHA=body*wisps*.27;
}
"""
    node.material_override=mat
    node.position=p+Vector3(.72,2.54,0)
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    world.add_child(node)


# The same coherent mask drives both blades and ground. Woodland shade
# and damp eastern verge break up the original flat green.
static func valley_mask(world,level:Dictionary,area:Rect2)->Image:
    var image:=grass_mask(world,level,area)
    var cell:=area.size/Vector2(image.get_size())
    for y in image.get_height():
        for x in image.get_width():
            var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
            var c:=image.get_pixel(x,y)
            var damp:=smoothstep(-9.,2.,p.x-world.bounds.end.x)
            var shade:=1.-smoothstep(0.,6.,minf(p.x-world.bounds.position.x,world.bounds.end.x-p.x))
            c.r=clampf(c.r*.88+.05-.18*damp-.13*shade,0.,1.)
            image.set_pixel(x,y,c)
    return image

# Paint the existing opaque mesh's water vertices only. Its raised silt
# banks, positions, winding, material type and outside-fence contract stay.
static func dress_brook(world):
    var brook:MeshInstance3D=world.get_node("Brook")
    var a:=brook.mesh.surface_get_arrays(0)
    var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
    var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    for i in colors.size():
        if colors[i].b<=colors[i].r: continue
        var p:=vertices[i]
        var band:=.5+.5*sin(p.z*.72+sin(p.x*1.8)*.8)
        var ripple:=smoothstep(.86,.99,sin(p.z*3.4+p.x*.7))
        colors[i]=Color("427d9a").lerp(Color("a2ced6"),band*.86).lerp(Color("f5dc9e"),ripple*.70)
    a[Mesh.ARRAY_COLOR]=colors
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    brook.mesh=mesh
