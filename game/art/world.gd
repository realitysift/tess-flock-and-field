extends Node3D
## TF v1 visual layer. Geometry follows the level. Simulation alone owns collisions.
const GATE = preload("res://assets/gate.glb")
var rng := RandomNumberGenerator.new()
var bounds := Rect2()
var batches := {}
var orchard_rows:Dictionary={}
var bed_cells:Dictionary={}
var ground_detail:Array[MultiMeshInstance3D]=[]
var last_sink:=-1.0
var meadow := Color("a2b757")
var canopy := Color("54783a")
var farm := ""
var offham:=false
var painted:=false
const Layout=preload("res://game/art/paddock/layout.gd")
var layout:Layout
var painted_leaves:ShaderMaterial
var orchard_tree_leaves:ShaderMaterial
var orchard_apple_core:ShaderMaterial
var border
const Village=preload("res://game/art/offham.gd")
var village:Village
var chalk:=false
var weald:=false
var mere:=false
var wild:=false # "mood":"dawn" in a level: deep soft grass on a hazy morning
var winter:=false # Market Garden: the real field, on a December evening
var orchard:=false
var estate:=false
var marsh:=false
var quality := 1
var sun: DirectionalLight3D

var noise := FastNoiseLite.new()

var mounds:Array[Vector4]=[]
var relief=preload("res://game/art/relief.gd").new()
func ground_height(p:Vector2) -> float:
    return relief.at(p)

func _point(a) -> Vector3:
    return Vector3(a[0],0,a[1])

func _r(a:float,b:float) -> float:
    return rng.randf_range(a,b)

func _paint() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.vertex_color_use_as_albedo = true
    m.vertex_color_is_srgb = true
    m.roughness = .92
    return m

func _put(kind:String, p:Vector3, size:Vector3, tint:Color, basis:=Basis.IDENTITY):
    if not batches.has(kind): batches[kind]=[]
    p.y+=ground_height(Vector2(p.x,p.z))
    batches[kind].append([Transform3D(basis.scaled_local(size),p),tint])

func _timber(a:Vector3,b:Vector3,width:float,depth:float,color:Color,kind:="timber"):
    var direction := b-a
    var up := Vector3.UP if abs(direction.normalized().y)<.98 else Vector3.RIGHT
    _put(kind,(a+b)*.5,Vector3(width,depth,direction.length()),color,Basis.looking_at(direction,up))

func _tuft() -> ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 5:
        var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
        var root:=d*(.045+.014*i)
        var side:=d.cross(Vector3.UP)*.019
        for p in [root-side,root+side,root+d*.062+Vector3.UP*(.064+.011*i)]:
            st.set_normal(Vector3.UP)
            st.set_color(Color.WHITE if p.y>0 else Color(.87,.91,.78))
            st.add_vertex(p)
    return st.commit()

# These untextured, instanced meshes use position, normal and optional
# colour only. SphereMesh duplicates both poles for every longitude and
# wraps a UV seam. Weld only matching attributes, preserving face order.
func _compact_foliage(source:Array) -> ArrayMesh:
    var points:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
    var normals:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
    var indices:PackedInt32Array=source[Mesh.ARRAY_INDEX]
    var shaded:=source[Mesh.ARRAY_COLOR]!=null
    var lookup:={}
    var remap:=PackedInt32Array()
    var verts:=PackedVector3Array()
    var dirs:=PackedVector3Array()
    var colors:=PackedColorArray()
    var faces:=PackedInt32Array()
    for i in points.size():
        var tint:Color=source[Mesh.ARRAY_COLOR][i] if shaded else Color.WHITE
        var key:=[points[i],normals[i],tint]
        if not lookup.has(key):
            lookup[key]=verts.size()
            verts.append(points[i])
            dirs.append(normals[i])
            if shaded: colors.append(tint)
        remap.append(lookup[key])
    for i in range(0,indices.size(),3):
        var a:=remap[indices[i]]
        var b:=remap[indices[i+1]]
        var c:=remap[indices[i+2]]
        if a==b or a==c or b==c: continue
        faces.append(a)
        faces.append(b)
        faces.append(c)
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_NORMAL]=dirs
    if shaded: arrays[Mesh.ARRAY_COLOR]=colors
    arrays[Mesh.ARRAY_INDEX]=faces
    var out:=ArrayMesh.new()
    out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return out

# Deform a shared mesh once per batch. Shared pole and seam positions must
# sample identical noise. Dark undersides give volume even on shadowless Low.
func _leaves(crown:bool,clipped:=false) -> ArrayMesh:
    var ball:=SphereMesh.new()
    ball.radial_segments=6 if weald and crown else 8 if crown else 7 if clipped else 6
    ball.rings=3 if weald and crown else 4 if crown else 3 if clipped else 2
    if offham:
        ball.radial_segments=10 if crown else 5 if clipped else 7
        ball.rings=5 if crown else 2 if clipped else 3
    var arrays:=ball.get_mesh_arrays()
    var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var shades:=PackedColorArray()
    for i in verts.size():
        var p:=verts[i]
        var n:=noise.get_noise_3dv(p*105)
        verts[i]=p*(clampf(1.0+n*.16,.87,1.0) if clipped else 1.0+n*(.18 if offham else .31))
        shades.append(Color("9eac89").lerp(Color.WHITE,clampf(.55+p.y+n*.36,0,1)))
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_COLOR]=shades
    return _compact_foliage(arrays)

func _flush():
    for kind in batches:
        var mesh:Mesh
        var mat = _paint()
        if kind in ["apple","sandstone","flint","smock_mill"]:
            var scene:PackedScene
            match kind:
                "apple": scene=preload("res://assets/apple.glb")
                "sandstone": scene=preload("res://assets/sandstone.glb")
                "flint": scene=preload("res://assets/flint.glb")
                "smock_mill": scene=preload("res://assets/smock_mill.glb")
            var source:=scene.instantiate()
            var instance:MeshInstance3D=source.find_children("*","MeshInstance3D",true,false)[0]
            mesh=instance.mesh
            mat=mesh.surface_get_material(0)
            if kind=="apple" and orchard:
                orchard_apple_core=ShaderMaterial.new()
                orchard_apple_core.shader=preload("res://game/art/paddock/apple_core.gdshader")
                mat=orchard_apple_core
            source.free()
        elif kind in ["rail","post"]:
            mesh=preload("res://game/art/paddock/rails.gd").section(kind=="post")
        elif kind in ["tuft","reed"]:
            mesh=_tuft()
            mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        elif kind in ["crown","hedge","quickset","bramble"]:
            mesh=_leaves(kind=="crown",kind in ["quickset","bramble"])
        elif kind in ["foxglove","parsley","daisy"]:
            mesh=preload("res://game/art/wildflowers.gd").new().mesh("clover" if painted and kind=="daisy" else kind)
            mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        elif kind=="belt":
            mesh=_leaves(false,true)
        elif kind=="courses":
            mesh=QuadMesh.new()
        elif kind=="outcrop":
            mesh=Village.outcrop_mesh()
        elif kind=="ragstone":
            mesh=Village.stone_mesh()
        elif kind in ["stone","bloom"]:
            var s:=SphereMesh.new()
            s.radial_segments=4 if kind=="bloom" else 5
            s.rings=1 if kind=="bloom" else 2
            s.radius=.5
            s.height=1
            mesh=_compact_foliage(s.get_mesh_arrays())
        elif kind in ["trunk","bale","spire"]:
            var c:=CylinderMesh.new()
            c.radial_segments=9
            c.rings=0
            c.height=1
            c.top_radius=.32 if kind=="trunk" else .085 if kind=="spire" else .5
            mesh=c
        else:
            mesh=BoxMesh.new()
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_colors=true
        mm.mesh=mesh
        mm.instance_count=batches[kind].size()
        for i in mm.instance_count:
            mm.set_instance_transform(i,batches[kind][i][0])
            mm.set_instance_color(i,batches[kind][i][1])
        var group:=MultiMeshInstance3D.new()
        group.name=kind
        group.multimesh=mm
        group.material_override=mat
        # The barn and walls already cast a continuous shadow from the
        # backing masonry. Skip a second shadow of every facing stone.
        if kind in ["ragstone","bloom","tuft","reed","ditch","stone","smock_mill","courses","belt","foxglove","parsley","daisy"] or (chalk and kind in ["trunk","hedge"]):
            group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if kind in ["tuft","bloom"]:
            ground_detail.append(group)
            group.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
        add_child(group)
    batches.clear()

func _height(p:Vector2) -> float:
    var v:Vector2=(p-bounds.get_center()).abs()-bounds.size*.5
    var margin:float=max(v.x,v.y)
    if margin<12: return ground_height(p)
    if offham or painted: return village.hills(p,margin)
    if chalk:
        # A long scarp and a second, gentler fold. Keep a flat apron at
        # the fence and a level seat under the mill, away from the boom.
        var along:=p.x*.047+p.y*.018
        var crest:=margin+6.0*sin(along)
        var scarp:=smoothstep(14,48,crest)*(1.0-smoothstep(51,86,crest))
        var ridge:=smoothstep(66,113,margin)*(15+6*cos(along*.87)+noise.get_noise_2dv(p*.18)*10)
        var hills:=scarp*(12+4*sin(along*1.36)+noise.get_noise_2dv(p*.22)*5)+ridge
        return smoothstep(12,21,margin)*lerpf(5.0,hills,smoothstep(9,23,p.distance_to(_mill_site())))
    if weald:
        var bend:=p.x-bounds.get_center().x+sin(p.y*.046)*16
        var notch:=smoothstep(4,50,absf(bend))
        var folds:=noise.get_noise_2dv(p*Vector2(.22,.34))
        return smoothstep(12,66,margin)*(6+notch*19+folds*13)
    var amplitude:=1.9 if "Marsh" in farm else (22.0 if "Downs" in farm else 13.0)
    if orchard:
        # Only a low apron in front of the painted orchard horizon.
        return smoothstep(12,68,margin)*2.0*(.76+noise.get_noise_2dv(p*.24))
    if mere:
        return smoothstep(12,76,margin)*10.0*(.8+noise.get_noise_2dv(p*Vector2(.17,.42)))
    return smoothstep(12,76,margin)*amplitude*(.58+noise.get_noise_2dv(p*.47))

func margin_of(p:Vector2)->float:
    var v:Vector2=(p-bounds.get_center()).abs()-bounds.size*.5
    return maxf(v.x,v.y)

func _pasture(level:Dictionary):
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var grid:=48 if chalk or orchard else 66
    var coords:Array[Vector2]=[]
    for i in range(-grid,grid+1):
        var f:=float(i)/grid
        var edge:float=sign(f)*pow(abs(f),4)*155.0
        coords.append(bounds.get_center()+f*(bounds.size*.65+Vector2(12,12))+Vector2(edge,edge))
    var width:=coords.size()
    # SurfaceTool can reorder vertices when baking normals. Preserve the
    # row-major heights for the exterior placement pass only.
    var grid_points:=PackedVector3Array()
    if weald or chalk or (offham and not painted): grid_points.resize(width*width)
    var tracks:Array[Vector2]=[]
    for gate in level.get("gates",[]):
        var p:=(_point(gate.a)+_point(gate.b))*.5
        tracks.append(Vector2(p.x,p.z))
    var shade:=Color("36694c") if mere else Color("486e35") if orchard else Color("437039")
    for z in width:
        for x in width:
            var p:=Vector2(coords[x].x,coords[z].y)
            var h:=_height(p)
            var mottling:=noise.get_noise_2dv(p*2.5)*.39+noise.get_noise_2dv(p*18)*.13
            var color:=meadow.lerp(shade,clampf(.35+mottling,0,1))
            if not orchard_rows.is_empty() and bounds.has_point(p):
                # Mown lanes follow planted rows. No added walls or track collisions.
                var band:float=.5+.5*cos(p.x*TAU/8.0)
                color=color.lerp(Color("b7bd70"),band*.27)
                for row in orchard_rows:
                    var span:Vector2=orchard_rows[row]
                    if p.y>span.x-2 and p.y<span.y+2:
                        color=color.lerp(Color("82683c"),.49*(1.0-smoothstep(.6,2.2,absf(p.x-row))))
            elif weald:
                var wet:=smoothstep(-10,3,p.x-bounds.end.x)
                color=color.lerp(Color("457265"),wet*.58)
                color=color.lerp(Color("c9ae5e"),.26*smoothstep(.1,.55,noise.get_noise_2dv(p*.78)))
            elif mere:
                # Broad headlands and distant arable strips baked into existing vertices.
                var rim:=maxf(absf(p.x-bounds.get_center().x)-bounds.size.x*.5,absf(p.y-bounds.get_center().y)-bounds.size.y*.5)
                var stripe:=sin(p.x*.082+p.y*.19+h*.21)
                if rim>3:
                    color=color.lerp(Color("d5aa50"),smoothstep(3,18,rim)*smoothstep(-.36,.12,stripe)*.86)
                else:
                    color=color.lerp(Color("c1ba63"),smoothstep(-4.0,-.3,rim)*.54)
            if chalk:
                # Pigment in the single pasture surface. No decals, overdraw
                # or individual chalk pebbles on the dry slopes.
                var swale:=sin(p.y*.18+sin(p.x*.077)*2.3)
                color=color.lerp(Color("ceb979"),.30*smoothstep(-.65,.81,swale))
                if h>.1:
                    var seam:=absf(h-7.6-1.3*sin(p.x*.224+p.y*.104))
                    var exposure:=smoothstep(-.45,.46,cos(p.x*.059-p.y*.08))
                    color=color.lerp(Color("e4dcc0"),.94*exposure*(1-smoothstep(.9,3.7,seam)))
                    color=color.lerp(Color("779687"),.70*smoothstep(12,21,h))
            elif h>.1:
                color=color.lerp(Color("658970") if mere else Color("759263"),.25 if mere else .4+.2*sin(p.x*.2))
            for t in tracks:
                color=color.lerp(Color("c2ae74"),.78*(1-smoothstep(1.0,3.6,p.distance_to(t))))
            if (offham or painted) and village.area.has_point(p):
                color=village.pasture(p,mottling)
            elif offham or painted:
                color=village.distant_colour(p,color)
            if not mounds.is_empty() and margin_of(p)<0.0:
                # Sun-bleached crests and deep green dips, so a hump reads as
                # a hump from any side.
                color=color.lerp(Color("6f8f3e"),.30*(1.0-smoothstep(.0,.55,h))).lerp(Color("dfe09a"),.42*smoothstep(.7,1.6,h))
            elif margin_of(p)<0.0 and not winter:
                # Damp green in the dips, drier straw on the rises.
                color=color.lerp(Color("577f3a"),.22*(1.0-smoothstep(.03,.50,h))).lerp(Color("d9d28a"),.24*smoothstep(.62,1.15,h))
            if painted:
                const Shade=preload("res://game/art/paddock/shade.gd")
                st.set_uv2((p*(Shade.SCALE/Shade.SIZE)+Vector2(.5,.5)).clamp(Vector2(.001,.001),Vector2(.999,.999)))
            st.set_uv(p*.25)
            st.set_color(color)
            st.add_vertex(Vector3(p.x,h,p.y))
            if weald or chalk or (offham and not painted): grid_points[z*width+x]=Vector3(p.x,h,p.y)
            if x>0 and z>0:
                var k:=z*width+x
                for index in [k-width-1,k-width,k,k-width-1,k,k-1]:
                    st.add_index(index)
    st.generate_normals()
    var ground:=MeshInstance3D.new()
    ground.name="Pasture"
    ground.mesh=st.commit()
    var turf:=_paint()
    turf.albedo_texture=preload("res://assets/sward.png")
    if painted or orchard:
        turf.albedo_texture=load("res://game/art/paddock/grazing.webp")
        turf.uv1_scale=Vector3(.82,.82,1)
    turf.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    ground.material_override=turf
    ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ground)
    if painted: layout.plant(self)
    elif offham: village.boundary(grid_points,width)
    if weald: _valley(grid_points,width)
    if chalk: _downs(grid_points,width)

# Bin expanded bed footprints once per build instead of scanning the full
# orchard for every tuft. Cell lookup is a broad phase, not a collider.
func _index_bed(x:float,z:float,r:float):
    for u in range(floori((x-r)/4),floori((x+r)/4)+1):
        for v in range(floori((z-r)/4),floori((z+r)/4)+1):
            var cell:=Vector2i(u,v)
            if not bed_cells.has(cell): bed_cells[cell]=[]
            bed_cells[cell].append(Vector3(x,z,r*r))

func _in_planting_bed(pos:Vector3) -> bool:
    var cell:=Vector2i(floori(pos.x/4),floori(pos.z/4))
    if not bed_cells.has(cell): return false
    for bed:Vector3 in bed_cells[cell]:
        if Vector2(pos.x,pos.z).distance_squared_to(Vector2(bed.x,bed.y))<bed.z: return true
    return false

func _tree(p:Vector3,scale_factor:float):
    if painted:
        border.trees.append(Vector4(p.x,p.y,p.z,scale_factor))
        return
    var wood:=Color("655039")
    var h:=scale_factor
    if offham:
        # Each tree has its own lean, fork height, spread and summer colour.
        # Derive them from its position so quality changes keep the silhouette.
        var seed_angle:=p.x*.73+p.z*1.63
        var lean:=Vector3(cos(seed_angle),0,sin(seed_angle))
        var shape:=sin(p.x*.97-p.z*.37)
        var fork:=p+(lean*.39+Vector3.UP*(2.35+.32*shape))*h
        var green:=canopy.lerp(Color("5b802f"),.45+.4*cos(seed_angle))
        _timber(p,fork,.47*h,.44*h,wood)
        for i in 9:
            var a:=i*2.4+seed_angle
            var axis:=Vector3(cos(a),0,sin(a))
            var spread:=(1.97-.16*i)*(1.-.19*shape)+.19*sin(a*3.2)
            var rise:=.98+.30*i+shape*i*.07+.35*cos(a*1.7)
            var tip:=fork+(axis*spread+Vector3.UP*rise+lean*.08*i)*h
            _timber(fork-Vector3.UP*.45*h,tip,.23*h,.19*h,wood)
            var colour:=green.lerp(Color("89a543"),.07+i*.063)
            var size:=Vector3(3.43+.4*sin(a),2.6+.38*shape+.43*cos(a),3.12)
            _put("crown",tip,size*h,colour,Basis(Vector3.UP,-a))
            var spray:=tip+(axis*1.14+Vector3.UP*(.41*sin(a)))*h
            _put("hedge",spray,Vector3(2.12,1.58+.29*cos(a),1.86)*h,colour.lightened(.025))
        return
    _put("trunk",p+Vector3.UP*1.43*h,Vector3(.57,3.02,.57)*h,wood)
    for i in 6:
        var a:=i*2.4
        var centre:=p+Vector3(cos(a)*1.15,3.35+.26*i,sin(a)*1.15)*h
        _timber(p+Vector3.UP*1.67*h,centre,.205*h,.19*h,wood)
        _put("crown",centre,Vector3(_r(2,3.35),_r(2,3.14),_r(2.4,3.1))*h,canopy.lightened(_r(.01,.12)))
        if i%2==0:
            var spray:=centre+Vector3(cos(a)*.88,.76,sin(a)*.88)*h
            _put("hedge",spray,Vector3(1.79,1.39,1.83)*h,canopy.lightened(.21+.05*sin(a)))
# Divide on internal stock lines only. Pen edges (including the two short
# segments beside an entrance) and perimeter rails must stay legible.
func _divider(a:Vector3,b:Vector3,pen:Array) -> bool:
    var mid:=Vector2(a.x+b.x,a.z+b.z)*.5
    if not bounds.grow(-.01).has_point(mid): return false
    for i in pen.size():
        var u:=Vector2(pen[i][0],pen[i][1])
        var v:=Vector2(pen[i-1][0],pen[i-1][1])
        if Geometry2D.get_closest_point_to_segment(mid,u,v).distance_to(mid)<.01:
            return false
    return true

func _quickset(a:Vector3,b:Vector3):
    var length:=a.distance_to(b)
    if length<1.22:
        _fence(a,b)
        return
    var line:=Basis.looking_at(b-a,Vector3.UP)
    var n:=ceili(length/.68)
    for i in n:
        # Upright, narrow bushes. Leave headroom under the camera boom and
        # inset each end so even the outermost leaves miss the gate opening.
        var d:=lerpf(.61,length-.61,float(i)/(n-1))
        var p:=a+(b-a)*d/length
        var wave:=sin(p.x*2.1+p.z*1.41)
        _put("quickset",p+Vector3.UP*.45,Vector3(.39,1.02+.09*wave,1.16),canopy.darkened(.08+.07*wave),line)
        _put("quickset",p+Vector3.UP*(.87+.06*wave),Vector3(.32,.50,.91),canopy.lightened(.13+.07*cos(d*3)),line)

func _copse(p:Vector3,r:float):
    # Broad blackberry clumps follow the circular solid at ground level.
    _put("bramble",p+Vector3.UP*r*.14,Vector3(1.83,.83,1.83)*r,canopy.darkened(.14))
    for i in 9:
        var a:=TAU*i/9
        var pos:=p+Vector3(sin(a)*.66,.18,cos(a)*.66)*r
        _put("bramble",pos,Vector3(.68,.69+.18*sin(i*4.0),.68)*r,canopy.lightened(.05+.05*cos(a*3)))

func _oast(p:Vector3):
    if painted:
        # White hoods and projecting tails turn together into the westerly.
        for i in 2:
            var cap:Vector3=p+Vector3(i*5.7,13.16-i*.88,-i*1.6)
            _put("spire",cap+Vector3.UP*.38,Vector3(1.86,.94,1.86),Color("fff9e6"))
            _timber(cap+Vector3(.34,.32,0),cap+Vector3(2.23,.99,-.42),.19,.24,Color("faf3d5"))
        return
    # Paired brick kilns with slate spires and white wind cowls beyond the field.
    for i in 2:
        var base:=p+Vector3.RIGHT*i*5.3
        _put("bale",base+Vector3.UP*3.4,Vector3(4.8,6.8,4.8),Color("a65e40"))
        _put("bale",base+Vector3.UP*6.68,Vector3(5.15,.26,5.15),Color("513935"))
        _put("spire",base+Vector3.UP*9.05,Vector3(5.36,4.6,5.36),Color("465866"))
        _put("bale",base+Vector3.UP*11.9,Vector3(1.12,1.25,1.12),Color("f6edca"))
        _put("spire",base+Vector3.UP*12.83,Vector3(1.55,.74,1.55),Color("fff8da"))
        _timber(base+Vector3(0,12.1,0),base+Vector3(1.55,12.74,0),.35,.27,Color("f6edca"))
        for y in [2.2,4.8]:
            _put("walls",base+Vector3(0,y,2.36),Vector3(.79,1.11,.12),Color("3e443f"))
            _put("timber",base+Vector3(0,y-.59,2.39),Vector3(1.02,.14,.22),Color("d8bc8a"))

# Exterior landmarks share the existing wall, timber, roof and foliage batches.
func _kiln_house(p:Vector3):
    if painted:
        village.site(layout.barn,Village.BARN_YAW)
        village.stacks()
        preload("res://game/art/paddock/oast.gd").new().build(village)
        return
    _put("walls",p+Vector3(0,2.3,0),Vector3(14,4.6,6),Color("935035"))
    _put("walls",p+Vector3(0,4,0),Vector3(14.1,1.26,6.1),Color("e7d5ad"))
    for side in [-1,1]:
        _put("roof",p+Vector3(0,5.32,side*1.6),Vector3(14.85,.22,3.68),Color("744234"),Basis(Vector3.RIGHT,side*.48))
        for i in 6:
            _put("walls",p+Vector3(side*6.95,4.66+i*.24,0),Vector3(.15,.26,5.9-i*.94),Color("dec69a"))
        for i in 7:
            _put("timber",p+Vector3(-6+i*2,3.97,side*3.07),Vector3(1.12,.86,.09),Color("30403c"))

func _packhouse(p:Vector3):
    # Same two loading bays. A brick plinth, timber framing, old boards,
    # a pitched clay roof and recessed green doors read from the far gate.
    for j in [-1,1]:
        var c:Vector3=p+Vector3.RIGHT*j*4.5
        _put("walls",c+Vector3.UP*2.3,Vector3(9,4.6,7),Color("c38b52"))
        _put("walls",c+Vector3.UP*.53,Vector3(9.12,1.06,7.12),Color("a75c42"))
        for side in [-1,1]:
            _put("roof",c+Vector3(side*2.25,5.36,0),Vector3(4.92,.23,7.85),Color("b75c3e"),Basis(Vector3.BACK,-side*.34))
            _put("timber",c+Vector3(side*4.53,4.67,0),Vector3(.16,.22,7.85),Color("543c2b"))
            for i in 6:
                _put("walls",c+Vector3(0,4.68+i*.25,side*3.43),Vector3(8.5-i*1.38,.28,.15),Color("b98450"))
            # Deep lintels, cills, shadow behind the two shutters.
            _put("timber",c+Vector3(0,1.75,side*3.55),Vector3(5.6,3.5,.14),Color("3d4737"))
            for x in [-2.88,2.88]:
                _put("timber",c+Vector3(x,1.83,side*3.63),Vector3(.24,3.66,.18),Color("674431"))
                _put("timber",c+Vector3(x*1.32,2.9,side*3.57),Vector3(.90,1.05,.15),Color("493d33"))
                _put("timber",c+Vector3(x*1.32,2.9,side*3.67),Vector3(.08,1.11,.08),Color("ddc59e"))
                _put("timber",c+Vector3(x*1.32,2.34,side*3.66),Vector3(1.13,.12,.24),Color("b79b71"))
            for x in range(-2,3):
                _put("timber",c+Vector3(x*1.04,1.75,side*3.64),Vector3(.09,3.32,.055),Color("627c5c").darkened(.045*abs(x)))
            # Broad old board courses catch the light from across the job.
            for i in 8:
                for x in [-3.8,3.8]:
                    _put("timber",c+Vector3(x,1.09+i*.44,side*3.53),Vector3(1.44,.10,.11),Color("f3bd78").darkened(.06*(i%3)))
            _put("timber",c+Vector3(0,3.59,side*3.64),Vector3(6.05,.25,.30),Color("614734"))
            for i in 3:
                _put("timber",c+Vector3(0,4.81+i*.22,side*3.54),Vector3(2.4,.14,.12),Color("70503c"))
        _put("roof",c+Vector3(0,6.18,0),Vector3(.31,.18,7.91),Color("704335"))
        for x in [-3.8,3.8]:
            _put("timber",c+Vector3(x,1.86,5.4),Vector3(.22,3.72,.22),Color("624534"))
    _put("roof",p+Vector3(0,3.91,4.65),Vector3(18.65,.18,2.62),Color("9d6146"),Basis(Vector3.RIGHT,.16))
    _put("timber",p+Vector3(0,3.68,5.85),Vector3(18.6,.21,.18),Color("664933"))

func _windbreak(p:Vector3,dir:Vector3,n:int):
    # Columnar poplars with a lit upper spray. Keep the far bank below the crowns.
    for i in n:
        var base:=p+dir*i*3.25
        base.y=_height(Vector2(base.x,base.z))-.14
        var h:=9.8+sin(i*2.28)*1.3+cos(base.x*.3)*.75
        _put("trunk",base+Vector3.UP*2.3,Vector3(.46,4.6,.46),Color("706240"))
        _put("crown",base+Vector3.UP*h*.53,Vector3(2.95,h*.77,2.76),Color("456338"))
        _put("crown",base+Vector3(.28,h*.76,.17),Vector3(2.14,h*.55,2.02),Color("819432"))

# The stream runs beside the east rail, entirely on the flat 12 m apron.
# Banks and water share a continuous opaque mesh with vertex-colour ripples.
# No transparent layer, screen read, reflection pass or per-frame work.
func _brook():
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var steps:=ceili((bounds.size.y+20)*1.65)
    var offsets:=[-1.0,-.69,-.54,-.48,-.32,-.12,.05,.26,.48,.53,.75,1.0]
    var heights:=[-.031,.19,.085,.04,.04,.04,.04,.04,.04,.08,.23,-.031]
    var shades:=[Color("61773d"),Color("86964b"),Color("876444"),Color("466f63"),
        Color("4f8b82"),Color("4c8382"),Color("6b9a9f"),Color("538886"),
        Color("38645c"),Color("8e6944"),Color("638239"),Color("49692e")]
    var width:=offsets.size()
    for i in steps+1:
        var z:=lerpf(bounds.position.y-10,bounds.end.y+10,float(i)/steps)
        var x:=bounds.end.x+6.15+sin(z*.136)*1.33+sin(z*.43)*.28
        var radius:=3.51+.42*sin(z*.21)
        var end_fade:=1.0-smoothstep(0,5,mini(i,steps-i))
        for j in width:
            var water:=j>=3 and j<=8
            var shade:Color=shades[j]
            var offset:float=offsets[j]
            if water and j>3 and j<8:
                offset+=.056*sin(z*1.6+j)
                shade=shade.lerp(Color("a4c7b9"),.37*pow(maxf(0,sin(z*.82+j)),12))
                shade=shade.lerp(Color("315554"),.44*smoothstep(.2,.88,sin(z*.5+offset*2)))
            if not water:
                offset+=.038*sin(z*1.12+j)
                shade=shade.darkened(.08+.07*sin(z*1.72+j))
            st.set_color(shade)
            st.add_vertex(Vector3(x+offset*radius,heights[j]-.34*end_fade,z))
            if i>0 and j>0:
                var k:=i*width+j
                for index in [k-width-1,k-width,k,k-width-1,k,k-1]: st.add_index(index)
        # Small groups of bent rushes, rooted in the raised outer bank.
        if end_fade==0 and i%19<4:
            var side:=1 if i%38<4 else -1
            for blade in 6:
                var foot:=Vector3(x+side*radius*.71+.08*cos(blade*2.4),.115,z+.09*sin(blade*2.4))
                var tip:=foot+Vector3(.165*cos(blade*2.4),.34+.19*sin(blade*3.6+i),.11*sin(blade*2.4))
                _timber(foot,tip,.033,.041,Color("b99f52") if blade%3==0 else Color("647733"))
    st.generate_normals()
    var brook:=MeshInstance3D.new()
    brook.name="Brook"
    brook.mesh=st.commit()
    brook.material_override=_paint()
    brook.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(brook)

# Match the actual triangles of the increasingly coarse exterior grid.
# A second noise sample can leave trees hanging above a steep bank.
func _surface_y(p:Vector2,v:PackedVector3Array,w:int)->float:
    var x:=0
    var z:=0
    while x<w-2 and v[x+1].x<p.x: x+=1
    while z<w-2 and v[(z+1)*w].z<p.y: z+=1
    var a:=z*w+x
    var u:=inverse_lerp(v[a].x,v[a+1].x,p.x)
    var t:=inverse_lerp(v[a].z,v[a+w].z,p.y)
    var middle:=a+1 if u>=t else a+w
    return v[a].y*(1-maxf(u,t))+v[middle].y*absf(u-t)+v[a+w+1].y*minf(u,t)

func _mill_site()->Vector2:
    return Vector2(bounds.get_center().x-bounds.size.x*.19,bounds.position.y-26)

func _downs(verts:PackedVector3Array,width:int):
    var site:=_mill_site()
    _put("smock_mill",Vector3(site.x,_surface_y(site,verts,width)-.35,site.y),Vector3.ONE,Color.WHITE)
    # Broken stands of windswept thorn on the flanks. Both ends of the
    # pasture stay open. Reuse the small hedge mesh for distant crowns.
    for side in [-1,1]:
        for i in 15:
            var x:=bounds.get_center().x+float(side)*(bounds.size.x*.5+_r(20,36))
            var z:=bounds.get_center().y+bounds.size.y*(floorf(i/5.0)-1)*.38+(i%5-2)*4.4
            var at:=Vector2(x,z)
            var foot:=Vector3(x,_surface_y(at,verts,width)-.46,z)
            var h:=_r(.77,1.37)
            _put("trunk",foot+Vector3.UP*1.83*h,Vector3(.68,3.72,.68)*h,Color("554939"))
            _put("hedge",foot+Vector3(.28,3.42,0)*h,Vector3(4.8,2.88,3.84)*h,canopy)
            _put("hedge",foot+Vector3(1.33,4.23,.38)*h,Vector3(4.27,2.06,3.39)*h,canopy.lightened(.10))

func _valley(verts:PackedVector3Array,width:int):
    _brook()
    # Layered copses with breaks for long views. Keep every trunk and crown
    # beyond the survey-return radius. Use the existing instanced foliage.
    for edge in 4:
        var d:=Vector2.RIGHT if edge%2==0 else Vector2.DOWN
        var side:=d.orthogonal()*(1 if edge<2 else -1)
        var span:=bounds.size.dot(d)
        var centre:=bounds.get_center()+side*absf(bounds.size.dot(side))*.5
        for group in 6:
            if (group+edge)%4==2: continue
            var along:=(group-2.5)*span*.19
            for i in 5:
                var loc:=centre+d*(along+i*3.7-7+_r(-1,1))+side*_r(22,38)
                var base:=Vector3(loc.x,_surface_y(loc,verts,width)-.8,loc.y)
                var h:=_r(.73,1.49)
                _put("trunk",base+Vector3.UP*2.6*h,Vector3(.75,5.6,.75)*h,Color("655344"))
                var leaf:=canopy.lerp(Color("c08d38"),_r(.0,.78))
                for j in 3:
                    var a:=j*2.1+i
                    var p:=base+Vector3(1.53*cos(a),4.6+j*.74,1.53*sin(a))*h
                    _put("crown",p,Vector3(5.55,4.3+.41*j,5.28)*h,leaf.lightened(.065*j))
    # Low ragstone courses behind sections of the fence. Never fill a gate.
    for i in ceili(bounds.size.x/.86):
        if i%29>=21: continue
        var x:=bounds.position.x+.86*i
        for j in 2:
            var p:=Vector3(x+j*.38,.16+j*.30,bounds.position.y-1.54)
            _put("walls",p,Vector3(.85,.32,.56),Color("958465").darkened(_r(.0,.24)),Basis(Vector3.UP,_r(-.07,.07)))
        _put("walls",Vector3(x,.69,bounds.position.y-1.54),Vector3(.84,.15,.65),Color("ac9d75"))

func _fence(a:Vector3,b:Vector3):
    var count:=ceili(a.distance_to(b)/2.5)
    if count==0:return
    for i in count+1:
        var base:=a.lerp(b,float(i)/count)
        _put("post" if painted else "timber",base+Vector3.UP*.57,Vector3(.127,1.15,.127),Color("89633d"))
        if i==count:continue
        var end:=a.lerp(b,float(i+1)/count)
        for y in [.34,.65,.96]:
            _timber(base+Vector3.UP*y,end+Vector3.UP*y,.073,.106,Color("b38b5e"),"rail" if painted else "timber")

# Clipped yew. A drum and a dome stay under the camera boom's allowance
# for a round obstacle (1.45 r - 0.30 m) and match its footprint.
func _yew(p:Vector3,r:float):
    var top:=1.45*r-.34
    var leaf:=Color("35552f")
    _put("bale",p+Vector3.UP*.07,Vector3(2.02,.14,2.02)*Vector3(r,1,r),Color("8d7a4c"))
    _put("bramble",p+Vector3.UP*top*.36,Vector3(1.9*r,top*.86,1.9*r),leaf)
    _put("bramble",p+Vector3.UP*top*.66,Vector3(1.42*r,top*.66,1.42*r),leaf.lightened(.09))

# A stand of saplings over fern. It hides sheep, which is the job.
func _spinney(p:Vector3,r:float):
    var top:=minf(1.45*r-.4,3.5)
    _put("bramble",p+Vector3.UP*.34,Vector3(1.88*r,1.05,1.88*r),canopy.darkened(.12))
    for i in 7:
        var a:=i*2.4
        var reach:float=r*.62*sqrt(i/6.0)
        var foot:=p+Vector3(cos(a),0,sin(a))*reach
        var h:=top*_r(.80,1.0)
        _put("trunk",foot+Vector3.UP*h*.34,Vector3(.17,h*.68,.17),Color("6b5a43"))
        _put("crown",foot+Vector3.UP*h*.74,Vector3(r*.68,h*.52,r*.68),canopy.lerp(Color("b98f38"),_r(0,.5)).lightened(.05))

func _manor(p:Vector3):
    # Brick and stone front facing the park. Entirely on the flat apron.
    var brick:=Color("a5614a")
    var stone:=Color("dccfac")
    var glass:=Color("37505c")
    var slate:=Color("57646c")
    _put("walls",p+Vector3.UP*3.5,Vector3(21,7,6),brick)
    for j in [-1,1]:
        var wing:=p+Vector3(j*12.2,0,.7)
        _put("walls",wing+Vector3.UP*3.5,Vector3(6.2,7,7.4),brick.lightened(.04))
        for side in [-1,1]:
            _put("roof",wing+Vector3(side*1.66,8.1,0),Vector3(3.95,.22,7.9),slate,Basis(Vector3.BACK,-side*.62))
        for i in 7: _put("walls",wing+Vector3(0,7.14+i*.33,3.62),Vector3(5.9-i*.88,.34,.18),stone)
        for y in [1.9,5.0]:
            _put("walls",wing+Vector3(0,y,3.74),Vector3(2.5,2.0,.1),stone)
            for x in [-.58,.58]: _put("timber",wing+Vector3(x,y,3.81),Vector3(.94,1.66,.08),glass)
        _put("walls",p+Vector3(j*6.4,9.7,-.5),Vector3(1.25,3.0,1.0),brick.darkened(.12))
        _put("walls",p+Vector3(j*6.4,11.25,-.5),Vector3(1.5,.24,1.24),stone)
    for side in [-1,1]:
        _put("roof",p+Vector3(0,8.18,side*1.6),Vector3(21.2,.22,3.9),slate.darkened(.05),Basis(Vector3.RIGHT,side*.62))
    for y in [3.52,6.92]: _put("walls",p+Vector3(0,y,3.06),Vector3(18.4,.26,.2),stone)
    for i in 7:
        var x:=(i-3)*2.55
        for y in [1.9,5.15]:
            if i==3 and y<2: continue
            _put("walls",p+Vector3(x,y,3.03),Vector3(1.42,2.2,.1),stone)
            _put("timber",p+Vector3(x,y,3.1),Vector3(1.12,1.9,.08),glass)
            _put("walls",p+Vector3(x,y,3.16),Vector3(.07,1.9,.05),stone)
            _put("walls",p+Vector3(x,y+.1,3.16),Vector3(1.12,.07,.05),stone)
    # Porch, steps and a low terrace wall.
    _put("timber",p+Vector3(0,1.4,3.12),Vector3(1.5,2.8,.12),Color("2f4a3c"))
    for x in [-1.25,1.25]: _put("bale",p+Vector3(x,1.6,4.0),Vector3(.36,3.2,.36),stone)
    _put("walls",p+Vector3(0,3.3,3.72),Vector3(3.4,.36,1.5),stone)
    for i in 3: _put("walls",p+Vector3(0,.1+i*.0,4.7+i*.42),Vector3(4.2-i*.4,.26-i*.07,.5),stone.darkened(.04*i))
    for x in range(-16,17,2):
        if absi(x)<3: continue
        _put("walls",p+Vector3(x,.36,6.5),Vector3(1.94,.72,.34),stone.darkened(.10))
        _put("walls",p+Vector3(x,.76,6.5),Vector3(2.0,.12,.46),stone)

# Romney Marsh stock is held by water, not rails. The banks sit inside
# the 0.4 m sheep clearance so no animal stands in the ditch.
func _dyke(a:Vector3,b:Vector3):
    var length:=a.distance_to(b)
    if length<.05: return
    var along:=(b-a)/length
    var turn:=Basis.looking_at(along,Vector3.UP)
    var across:=turn*Vector3.RIGHT
    var mid:=(a+b)*.5
    _put("ditch",mid+Vector3.UP*.022,Vector3(.62,.04,length),Color("5f8f98"),turn)
    for side in [-1,1]:
        _put("timber",mid+across*side*.36+Vector3.UP*.035,Vector3(.17,.09,length),Color("6f6038"),turn)
    var n:=ceili(length/.23)
    for i in n:
        var t:=(i+.5)/n
        var side:float=-1.0 if i%2 else 1.0
        var foot:=a.lerp(b,t)+across*side*(.24+.05*sin(i*1.9))
        var tall:=5.6+1.7*sin(i*.43+a.x)+_r(-.6,.6)
        _put("reed",foot,Vector3(1.7,tall,1.7),Color("b7a052").lerp(Color("6f8443"),.5+.5*sin(i*.71)),Basis(Vector3.UP,_r(0,TAU)))
    # Marker posts carry the line of the ditch into the distance.
    for i in ceili(length/7.0)+1:
        var post:=a.lerp(b,minf(1.0,i*7.0/length))
        _put("timber",post+Vector3.UP*.52,Vector3(.11,1.04,.11),Color("ddd3b6"))

func _reedbed(p:Vector3,r:float):
    _put("bale",p+Vector3.UP*.02,Vector3(1.96*r,.05,1.96*r),Color("75683f"))
    _put("bale",p+Vector3.UP*.045,Vector3(1.55*r,.05,1.55*r),Color("5f8f98"))
    for i in 54:
        var a:=i*2.39996
        var d:=r*(.93-.22*fposmod(i*.618,1.0))
        _put("reed",p+Vector3(cos(a),.02,sin(a))*Vector3(d,1,d),Vector3(2.1,_r(8.5,13.0),2.1),Color("bba355").lerp(Color("718746"),_r(0,1)),Basis(Vector3.UP,a))

func _willow(p:Vector3,h:float):
    # Pollard: a stout bole and a round head of whips.
    _put("trunk",p+Vector3.UP*1.25*h,Vector3(1.05,2.5,1.05)*h,Color("73664d"))
    for i in 5:
        var a:=i*TAU/5
        _put("crown",p+Vector3(cos(a)*.82,3.15+.24*(i%2),sin(a)*.82)*h,Vector3(1.9,2.0,1.9)*h,Color("93a565").lightened(_r(0,.12)))

func _marshland():
    var c:=bounds.get_center()
    # Looker's hut by the pen. One brick room and an oversized chimney.
    var hut:=Vector3(c.x+13,0,bounds.position.y-7.5)
    _put("walls",hut+Vector3.UP*1.35,Vector3(4.6,2.7,3.6),Color("9c5b41"))
    for side in [-1,1]:
        _put("roof",hut+Vector3(0,3.32,side*1.02),Vector3(5.0,.2,2.55),Color("7c4a38"),Basis(Vector3.RIGHT,side*.62))
    for i in 5:
        for x in [-2.24,2.24]: _put("walls",hut+Vector3(x,2.8+i*.26,0),Vector3(.13,.27,3.3-i*.68),Color("9c5b41"))
    _put("walls",hut+Vector3(2.55,2.5,0),Vector3(.8,5.0,1.2),Color("8a4e39"))
    _put("timber",hut+Vector3(-.8,1.05,1.84),Vector3(.95,2.1,.1),Color("3c5a55"))
    _put("timber",hut+Vector3(.95,1.55,1.84),Vector3(.8,.8,.1),Color("dfd5b7"))
    # A small church standing alone, tiled to the eaves.
    var nave:=Vector3(c.x-15,0,bounds.position.y-9)
    _put("walls",nave+Vector3.UP*1.5,Vector3(11,3,4.6),Color("a86a50"))
    for side in [-1,1]:
        _put("roof",nave+Vector3(0,4.35,side*1.5),Vector3(11.5,.24,4.1),Color("8c5140"),Basis(Vector3.RIGHT,side*.78))
        for x in [-3.6,-1.2,1.2,3.6]: _put("timber",nave+Vector3(x,1.75,side*2.33),Vector3(.72,1.35,.1),Color("e9e2cb"))
    for i in 9:
        for x in [-5.42,5.42]: _put("walls",nave+Vector3(x,3.15+i*.31,0),Vector3(.16,.33,4.3-i*.5),Color("a86a50"))
    _put("walls",nave+Vector3(-4.3,6.3,0),Vector3(1.9,2.1,1.9),Color("f1ecdc"))
    _put("spire",nave+Vector3(-4.3,8.4,0),Vector3(2.9,2.3,2.9),Color("6c4437"))
    # Willows and wide water beyond the rails on both flanks.
    for side in [-1,1]:
        var x:float=c.x+side*(bounds.size.x*.5+4.2)
        _put("ditch",Vector3(x,.0,c.y),Vector3(2.3,.05,bounds.size.y+18),Color("7ba6ad"))
        for i in 7:
            var z:=lerpf(bounds.position.y+2,bounds.end.y-2,i/6.0)+_r(-2,2)
            _willow(Vector3(x+side*_r(3.2,6.4),0,z),_r(.86,1.22))
        for i in ceili(bounds.size.y/.55):
            var bank:=Vector3(x-side*_r(1.1,1.7),0,bounds.position.y+i*.55)
            _put("reed",bank,Vector3(2.2,_r(7,12),2.2),Color("b9a256").lerp(Color("768b4a"),_r(0,1)),Basis(Vector3.UP,_r(0,TAU)))

func _showground():
    # The last job is an event: bunting on the north rail and a marquee.
    var y0:=bounds.position.y-1.1
    var hues:=[Color("d8503f"),Color("f3c14b"),Color("3f7fa8"),Color("fff6df"),Color("5d9a55")]
    var poles:=ceili(bounds.size.x/6.0)
    for i in poles+1:
        var x:=lerpf(bounds.position.x,bounds.end.x,float(i)/poles)
        _put("timber",Vector3(x,1.5,y0),Vector3(.1,3.0,.1),Color("f3ead2"))
        if i==poles: continue
        var span:=bounds.size.x/poles
        for j in 9:
            var t:=(j+.5)/9.0
            var sag:=2.88-.62*4*t*(1-t)
            _put("spire",Vector3(x+span*t,sag-.17,y0),Vector3(.44,.36,.07),hues[(i*9+j)%5],Basis(Vector3.BACK,PI))
    var tent:=Vector3(bounds.get_center().x,0,bounds.position.y-7.6)
    _put("walls",tent+Vector3.UP*1.3,Vector3(9,2.6,6),Color("f4eedd"))
    for side in [-1,1]:
        _put("roof",tent+Vector3(0,3.55,side*1.66),Vector3(9.5,.14,3.95),Color("fffaf0"),Basis(Vector3.RIGHT,side*.56))
    for i in 6:
        _put("walls",tent+Vector3(-3.75+i*1.5,2.45,3.05),Vector3(.75,.42,.08),hues[0])
    _put("timber",tent+Vector3(0,1.15,3.06),Vector3(2.2,2.3,.1),Color("4a5a50"))

func _barn(p:Vector3):
    if offham:
        village.barn(p)
        village.village(bounds)
        return
    _put("walls",p+Vector3.UP*2.1,Vector3(9,4.2,6),Color("984e32"))
    for side in [-1,1]:
        _put("roof",p+Vector3(side*2.34,5.03,0),Vector3(5.15,.18,6.78),Color("45515a"),Basis(Vector3.BACK,-side*.4))
        for i in 8:
            _put("walls",p+Vector3(0,4.2+i*.21,side*2.94),Vector3(8.7-i*1.06,.24,.14),Color("723c29"))
        for j in [-1,1]:
            _put("timber",p+Vector3(j*.98,1.58,side*3.04),Vector3(1.94,3.16,.13),Color("3b463c"))
            _timber(p+Vector3(0,.12,side*3.14),p+Vector3(j*1.88,3.03,side*3.14),.115,.104,Color("d6c5a0"))
        for x in [-4.4,-2,2,4.4]:
            _put("timber",p+Vector3(x,2.1,side*3.07),Vector3(.15,4.2,.16),Color("e8d8b9"))
    for i in 5:
        _put("bale",p+Vector3(5.6+(i%3)*1.52+(0.76 if i>=3 else 0),.75+(1.31 if i>=3 else 0),1.92),Vector3(1.5,1.32,1.5),Color("d6ae60"),Basis(Vector3.RIGHT,PI/2))

func _light():
    var env:=Environment.new()
    var sky:=Sky.new()
    var sky_mat:=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color("4285bd")
    sky_mat.sky_horizon_color=Color("fcebc3")
    sky_mat.ground_horizon_color=Color("ecdcbf")
    sky_mat.sky_curve=.23
    sky.sky_material=sky_mat
    env.background_mode=Environment.BG_SKY
    env.sky=sky
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("e2ecff")
    env.ambient_light_energy=.52
    env.fog_enabled=true
    env.fog_light_color=Color("e9edda")
    env.fog_density=.004
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    var world:=WorldEnvironment.new()
    world.environment=env
    add_child(world)
    sun=DirectionalLight3D.new()
    sun.name="WinterSun"
    sun.rotation_degrees=Vector3(-39,-38,0)
    sun.light_color=Color("ffe2ae")
    sun.light_energy=1.21
    sun.shadow_enabled=quality>0
    sun.directional_shadow_max_distance=38
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    add_child(sun)

func set_quality(value:int):
    quality=clampi(value,0,2)
    if is_instance_valid(sun):
        sun.shadow_enabled=quality>0
        sun.directional_shadow_max_distance=55 if quality==2 else 38
    for key in ["tuft","bloom"]:
        var node:=get_node_or_null(key) as MultiMeshInstance3D
        if node:
            node.multimesh.visible_instance_count=int(node.multimesh.instance_count*[.28,.72,1.0][quality])

# Keep the mipmapped pasture at all distances. Sink the two cosmetic
# batches through the flat field as the survey rises, then cull both.
# No per-instance writes, alpha pass or change to gameplay obstacles.
func _process(_delta:float):
    var camera:=get_viewport().get_camera_3d()
    if camera==null: return
    var sink:=smoothstep(5.0,10.0,camera.global_position.y-global_position.y)
    if is_equal_approx(sink,last_sink): return
    last_sink=sink
    for group in ground_detail:
        group.position.y=-.16*sink
        group.visible=sink<1.0

func build(level:Dictionary):
    ground_detail.clear()
    last_sink=-1.0
    for child in get_children():
        remove_child(child)
        child.queue_free()
    mounds.clear()
    for m in level.get("mounds",[]): mounds.append(Vector4(m.p[0],m.p[1],m.r,m.h))
    relief.shape(level,mounds)
    rng.seed=int(level.get("seed",731))
    noise.seed=rng.seed
    noise.frequency=.043
    farm=str(level.get("farm","Village Farm"))
    var rect=level.bounds
    bounds=Rect2(rect[0],rect[1],rect[2]-rect[0],rect[3]-rect[1])
    offham="Village" in farm
    winter=level.get("id","")=="market_garden"
    wild=level.get("wild",level.get("mood","")=="dawn")
    painted=level.get("id","") in ["first_paddock","market_garden","meadow_gate","hedge_bend","orchard_edge","long_meadow"]
    layout=Layout.new(self,level) if painted else null
    painted_leaves=null
    orchard_tree_leaves=null
    orchard_apple_core=null
    border=load("res://game/art/paddock/border.gd").new() if painted else null
    mere="Mereworth" in farm or level.get("environment","")=="mereworth"
    orchard=not mere and ("Faversham" in farm or "Orchard" in farm or level.get("environment","")=="faversham")
    weald="Weald" in farm or level.get("environment","")=="weald"
    chalk="North Downs" in farm or level.get("environment","")=="north_downs"
    marsh="Marsh" in farm or level.get("environment","")=="romney_marsh"
    estate=not chalk and ("Estate" in farm or level.get("environment","")=="estate")
    meadow=Color("b8be72") if "Downs" in farm else Color("8cad69") if marsh else Color("9ab962")
    canopy=Color("4a7139") if orchard else Color("537635")
    orchard_rows.clear()
    bed_cells.clear()
    if orchard:
        meadow=Color("94ad58")
        for ob in level.get("obstacles",[]):
            var x:=float(ob.p[0])
            var z:=float(ob.p[1])
            _index_bed(x,z,float(ob.r)+.18)
            var span:Vector2=orchard_rows.get(x,Vector2(z,z))
            orchard_rows[x]=Vector2(minf(span.x,z),maxf(span.y,z))
    if mere:
        meadow=Color("78ad7b")
        canopy=Color("426937")
    if weald or chalk:
        meadow=Color("bbc47e") if chalk else Color("96af74")
        canopy=Color("506839") if chalk else Color("355f48")
        for ob in level.get("obstacles",[]):
            _index_bed(ob.p[0],ob.p[1],ob.r+.18)
    if estate or marsh:
        meadow=Color("c3bf69") if estate else Color("a3b377")
        canopy=Color("5d7434") if estate else Color("6d8450")
        for ob in level.get("obstacles",[]):
            _index_bed(ob.p[0],ob.p[1],ob.r+.18)
    _light()
    # Front three-quarter light on the title pose. Preserve the integrated
    # factory's energy, fog, shadow budget and sky.
    sun.rotation_degrees.y=123
    if orchard: sun.light_color=sun.light_color.lerp(Color("ffdda2"),.26)
    if mere: sun.light_color=sun.light_color.lerp(Color("e5f5ff"),.32)
    if weald: sun.light_color=sun.light_color.lerp(Color("ffcd8c"),.34)
    if chalk: sun.light_color=sun.light_color.lerp(Color("fff7e1"),.40)
    if marsh: sun.light_color=sun.light_color.lerp(Color("dcecff"),.36)
    village=null
    var barn_anchor:=Vector3(bounds.get_center().x-9,0,bounds.position.y-6)
    if offham or painted:
        village=Village.new(self)
        if painted: barn_anchor=layout.barn-Village.BARN_OFFSET
        village.paint(level,barn_anchor)
    _pasture(level)
    for seg in level.get("fences",[]):
        var start:=_point(seg.a)
        var end:=_point(seg.b)
        if mere and _divider(start,end,level.get("pen",[])):
            _quickset(start,end)
        elif marsh and _divider(start,end,level.get("pen",[])):
            _dyke(start,end)
        else:
            _fence(start,end)
    for gate in level.get("gates",[]):
        var a:=_point(gate.a)
        var d:=_point(gate.b)-a
        var leaf:=GATE.instantiate() as Node3D
        leaf.position=a+Vector3(-d.z,0,d.x).normalized()*.17 if gate.get("open",true) else a
        leaf.rotation.y=-atan2(d.z,d.x)+(PI if gate.get("open",true) else 0.0)
        leaf.scale.x=minf(1.0,d.length()/4.0) if gate.get("open",true) else d.length()/4.0
        add_child(leaf)
        for foot in [a,a+d]:
            _put("timber",foot+Vector3.UP*.71,Vector3(.19,1.42,.19),Color("664125"))
            _put("timber",foot+Vector3.UP*1.35,Vector3(.205,.14,.205),Color("eabc53"))
    for ob in level.get("obstacles",[]):
        var pos:=_point(ob.p)
        var r:=float(ob.r)
        if weald or chalk:
            var size:=Vector3(r,minf(r,1.6)*_r(.83,.93),r)
            _put("flint" if chalk else "sandstone",pos,size,Color.WHITE.lerp(Color("e3c79f"),_r(0,.45)),Basis(Vector3.UP,_r(0,TAU)))
        elif mere:_copse(pos,r)
        elif estate:
            if r<2.0: _yew(pos,r)
            else: _spinney(pos,r)
        elif marsh:_reedbed(pos,r)
        elif orchard:
            # The GLB's flush soil disc has a 1.30 m circumradius.
            # Keep canopy within the existing round-obstacle camera envelope.
            var scale_xz:=r/1.30
            var scale_y:=minf(1.0,scale_xz)*_r(.91,1.0)
            var tint:=Color.WHITE.lerp(Color("eef5df"),_r(0,.18))
            _put("apple",pos,Vector3(scale_xz,scale_y,scale_xz),tint,Basis(Vector3.UP,_r(0,TAU)))
        elif winter:
            # A stack of round straw bales, seven touching and three on top.
            # It fills the same circle as the stones it stands in for.
            var w:=r/3.0
            for k in 10:
                var up:=k>6
                var seat:=pos
                if up: seat+=Vector3.RIGHT.rotated(Vector3.UP,(k-7)*TAU/3.0+pos.x)*w*1.16
                elif k>0: seat+=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/6.0+pos.x)*w*2.0
                var tall:=1.22 if r>2.2 else 1.08
                var straw:=Color("cda968").lerp(Color("e6cb8f"),fposmod(k*.618,1.0))
                _put("bale",seat+Vector3.UP*tall*(1.5 if up else .5),Vector3(w*2.0,tall,w*2.0),straw.darkened(0.0 if up else .10),Basis(Vector3.UP,k*1.3))
                _put("bale",seat+Vector3.UP*tall*(2.005 if up else 1.005),Vector3(w*1.35,.02,w*1.35),straw.darkened(.20),Basis(Vector3.UP,k*2.1))
        elif offham:
            var turn:=Basis(Vector3.UP,pos.x*.23+pos.z*.46)
            _put("outcrop",pos+Vector3.UP*.25*r,Vector3(1.94,1.4,1.89)*r,Color.WHITE,turn)
        else:_put("stone",pos+Vector3.UP*.25*r,Vector3(1.94,1.4,1.89)*r,Color("999682"))
    if estate:
        sun.light_color=Color("ffd6a3")
        sun.rotation_degrees.x=-29
        _manor(Vector3(bounds.get_center().x,0,bounds.position.y-8.2))
    if marsh:
        _marshland()
        if level.get("id","")=="tess_grand_trial": _showground()
    if winter: _oast(layout.landmark)
    if mere and painted:
        _oast(layout.landmark)
        _kiln_house(layout.cottages[1])
    elif mere:
        _oast(Vector3(bounds.get_center().x-21,0,bounds.position.y-19))
        _kiln_house(Vector3(bounds.get_center().x-5,0,bounds.position.y-19))
        for i in 11:
            var x:=bounds.position.x+2+i*2.65
            _put("crop",Vector3(x,.26,bounds.end.y+8),Vector3(2.25,.56,11),Color("c4ae56") if i%2 else Color("ab9f4b"))
    if orchard:
        var north:=bounds.position.y-22
        _packhouse(Vector3(bounds.get_center().x+7,0,north))
        _windbreak(Vector3(bounds.position.x+4,0,north),Vector3.RIGHT,7)
        _windbreak(Vector3(bounds.end.x-10,0,north),Vector3.RIGHT,4)
        _windbreak(Vector3(bounds.end.x+19,0,bounds.get_center().y-17),Vector3.BACK,11)
        _windbreak(Vector3(bounds.position.x-19,0,bounds.end.y-18),Vector3.BACK,6)
    elif not marsh and not mere and not weald and not chalk and not estate:
        _barn(barn_anchor)
    if estate:
        for j in 34:
            # Parkland belts on both flanks. The view north stays open.
            var out:float=16.0+_r(0,17)
            var p:=Vector2(bounds.position.x-out if j%2 else bounds.end.x+out,_r(bounds.position.y,bounds.end.y))
            _tree(Vector3(p.x,_height(p),p.y),_r(1.0,1.55))
    if "Chalk" in farm and not chalk:
        for i in 80:
            var x:=_r(bounds.position.x,bounds.end.x)
            _put("stone",Vector3(x,.19,bounds.end.y+1),Vector3(1.2,.72,.86),Color("ccc4a1"))
    if marsh:
        for side in [-1,1]:
            var z:float=bounds.get_center().y+side*(bounds.size.y*.5+3)
            _put("ditch",Vector3(bounds.get_center().x,0,z),Vector3(bounds.size.x+15,.032,2.1),Color("729ea2"))
            for k in 78:
                var x:=_r(bounds.position.x,bounds.end.x)
                _put("tuft",Vector3(x,0,z-1),Vector3(2.0,_r(2,5),2.0),Color("9c924b"))
    for edge in 4:
        if painted or chalk or (weald and edge in [0,1]): continue
        var start:=bounds.get_center()
        var dir:=Vector2.RIGHT if edge%2==0 else Vector2.DOWN
        var side:=dir.orthogonal()*(1 if edge<2 else -1)
        var span:=bounds.size.dot(dir)
        start+=side*(absf(bounds.size.dot(side))*.5+1.3)-dir*span*.5
        for i in ceili(span):
            var v:=start+dir*i
            var dx:=v.x-bounds.get_center().x
            var yard:=edge==0 and (absf(dx-7)<10 if orchard else absf(dx+11)<15 if mere else absf(dx)<18 if estate else absf(dx+9)<5)
            if offham:
                if edge==0 and dx>-18 and dx<15: continue
                if edge==2 and dx>=-12 and dx<=6: continue
            if not marsh and not yard:
                _put("hedge",Vector3(v.x,.54,v.y),Vector3(_r(1.65,2.2),_r(1.4,2.1),_r(1.7,2.1)),canopy.darkened(_r(0,.24)))
                var shoulder:=v+dir*.43-side*.33
                _put("hedge",Vector3(shoulder.x,.84+.23*sin(i*1.72),shoulder.y),Vector3(1.32,1.07,1.25),canopy.lightened(.06+.05*cos(i*2.37)))
            if orchard or weald or (mere and edge in [0,1]): continue
            var spacing:=13 if mere else 8
            if i%spacing==0 and not marsh and (edge!=0 or absf(dx+9)>(30 if estate else 6)):
                var loc:=v+side*_r(2,6)
                if offham:
                    if edge==0 and dx<21: continue
                    loc+=dir*village.rng.randf_range(-2.8,2.8)
                var scale_factor:=_r(.78,1.42)
                _tree(Vector3(loc.x,0,loc.y),scale_factor)
    if orchard:
        # Packing area beyond the north boundary. Keep stacked bins out of play.
        for i in 8:
            var base:=Vector3(bounds.get_center().x+3+i*1.54,0,bounds.position.y-3.4)
            for j in (2 if i%3 else 1):
                var p:=base+Vector3.UP*(.5+j*1.02)
                _put("walls",p,Vector3(1.4,.94,1.28),Color("ae713a"))
                for y in [-.35,0,.35]:
                    _put("timber",p+Vector3(0,y,.66),Vector3(1.44,.093,.082),Color("ddb379"))
                _put("hedge",p+Vector3.UP*.45,Vector3(1.25,.37,1.05),Color("b44624") if i%2 else Color("e5bc47"))
    if mere and not painted:
        for i in 7:
            for j in 3:
                _tree(Vector3(bounds.end.x+4+j*3.6,0,bounds.get_center().y-12+i*4),.91)
    for i in mini(3300 if chalk else 6500,int(bounds.get_area()*2.6)):
        var x:=_r(bounds.position.x,bounds.end.x)
        var z:=_r(bounds.position.y,bounds.end.y)
        var pos:=Vector3(x,0,z)
        if (orchard or weald or chalk or estate or marsh) and _in_planting_bed(pos): continue
        if (offham or painted) and village.sample(Vector2(x,z)).g>.35: continue
        var k:=_r(.35,.91)
        _put("tuft",pos,Vector3.ONE*k,meadow.lerp(canopy,_r(.05,.48)),Basis(Vector3.UP,_r(0,TAU)))
        if i%17==0 and not painted:
            _put("bloom",pos+Vector3.UP*.086*k,Vector3(.052,.035,.05),Color("f9dd64") if i%3 else Color("fff8eb"))
    if orchard:
        painted_leaves=preload("res://game/art/paddock/orchard.gd").new().dress(self)
    if painted:
        painted_leaves=border.plant(self)
        preload("res://game/art/paddock/shade.gd").new().plant(self,border)
        border=null
    _flush()
    set_quality(quality)
