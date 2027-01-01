extends "res://game/art/paddock/oast.gd"
## Market Garden on a December evening: two oasts, a long barn and a pale
## wall across the fields, then puddles, poles and a footpath post nearer by.
const WATER="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D downs : source_color, filter_linear, repeat_enable;
varying vec3 spot;
float grit(vec2 q){vec3 z=fract(q.xyx*vec3(.1031,.103,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float wash(vec2 q){vec2 i=floor(q),f=smoothstep(vec2(0.),vec2(1.),fract(q));return mix(mix(grit(i),grit(i+vec2(1.,0.)),f.x),mix(grit(i+vec2(0.,1.)),grit(i+1.),f.x),f.y);}
void vertex(){spot=VERTEX;}
void fragment(){
	float edge=length(UV)+.62*(wash(spot.xz*2.3)-.5)+.20*(wash(spot.xz*8.)-.5);
	// Feather the shallow edge into the actual earth beneath this patch.
	float lip=clamp(fwidth(edge),.04,.18);
	float cover=1.-smoothstep(.80-lip,1.04+lip,edge);
	vec3 v=normalize(CAMERA_POSITION_WORLD-spot);
	vec2 tip=vec2(wash(spot.xz*3.+TIME*.22)-.5,wash(spot.xz*3.-TIME*.19+7.)-.5)*.035;
	vec3 r=reflect(-v,normalize(vec3(tip.x,1.,tip.y)));
	float el=degrees(asin(clamp(abs(r.y),0.,1.)));
	vec3 sky=textureLod(downs,vec2(atan(r.x,-r.z)/TAU+.5,clamp((51.-el)/60.,.002,.998)),0.).rgb;
	float f=.42+.58*pow(1.-max(v.y,0.),3.);
	vec3 mud=vec3(.27,.21,.17);
	// Wet earth fades into the track, so the water has no drawn outline.
	vec3 bank=mix(vec3(.31,.24,.195),vec3(.46,.37,.30),smoothstep(.80,1.02,edge));
	ALBEDO=mix(mix(mud,sky*.98,f),bank,smoothstep(.52,.91,edge));
	ALPHA=cover;
}
"""

func ivy(_x:float,_top:float,_z:float,_width:float,_length:float): pass

func build(v):
    village=v
    var plan=v.world.layout
    shell.begin(Mesh.PRIMITIVE_TRIANGLES)
    roundel(plan.landmark,0)
    roundel(plan.landmark+Vector3(5.7,0,-1.6),1)
    var yard:=Transform3D(Basis(Vector3.UP,.06),plan.barn)
    site=yard
    stone_shell(8.5,3.2,2.9)
    roof(8.5,3.2,2.9,2.3,Color("545d6b"))
    site=Transform3D(Basis.IDENTITY,plan.landmark+Vector3(2.8,0,4.6))
    stone_shell(4.6,2.6,3.4)
    roof(4.6,2.6,3.4,2.1,Color("8a6a5c"))
    site=Transform3D(Basis.IDENTITY,plan.barn+Vector3(0,0,6.))
    for x in [-23,9]: face(x,0,14.,1.5,0,LIME,Color("d9cdb8"))
    face(9.,0,22.,1.4,.4,LIME,Color("d2c4ae"))
    shell.index()
    var part:=MeshInstance3D.new()
    part.name="Village"
    part.mesh=shell.commit()
    var mat:=ShaderMaterial.new()
    mat.shader=load("res://game/art/paddock/walls.gdshader")
    mat.set_shader_parameter("sheet",load("res://game/art/paddock/surfaces.webp"))
    part.material_override=mat
    v.world.add_child(part)
    puddles(v)
    # Poles walking off to the left, and the footpath post beside the track.
    for i in 6:
        var p:=Vector3(-46.-i*13.,0,-47.-i*5.)
        v.world._timber(p,p+Vector3.UP*7.4,.24,.24,Color("6b5a4c"))
        v.world._timber(p+Vector3(-.8,6.8,0),p+Vector3(.8,6.8,0),.12,.14,Color("6b5a4c"))
    var north:float=v.world.bounds.position.y
    var post:=Vector3(v.track(north-1.6)+2.7,0,north-1.6)
    v.world._timber(post,post+Vector3.UP*1.35,.13,.13,Color("ece4d4"))
    v.world._timber(post+Vector3.UP*.92,post+Vector3.UP*1.14,.15,.15,Color("b8402f"))

# Shallow water lying in the ruts. Drape it, since the land rolls.
func puddles(v):
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for k in 8:
        var z:float=[14.2,12.6,8.4,3.1,-2.2,-9.6,-16.4,-22.7][k]
        var side:=-.78 if k%2 else .74
        var c:=Vector2(v.track(z)+side,z)
        var r:=Vector2(.82+.55*N.spread(k),.42+.62*N.spread(k,.4))
        if k==1 or k==5:
            c.x=v.track(z)
            r=Vector2(1.95,.52)
        const CUT:=7
        for y in CUT:
            for x in CUT:
                for q:Vector2 in [Vector2(x,y),Vector2(x+1,y),Vector2(x+1,y+1),Vector2(x,y),Vector2(x+1,y+1),Vector2(x,y+1)]:
                    var uv:=q/CUT*2.-Vector2.ONE
                    var p:=c+uv*r*1.35
                    st.set_uv(uv*1.35)
                    st.add_vertex(Vector3(p.x,v.world.ground_height(p)+.026,p.y))
    var node:=MeshInstance3D.new()
    node.name="Puddles"
    node.mesh=st.commit()
    var m:=ShaderMaterial.new()
    m.shader=Shader.new()
    m.shader.code=WATER
    m.set_shader_parameter("downs",load("res://game/art/paddock/winter.webp"))
    node.material_override=m
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    v.world.add_child(node)
