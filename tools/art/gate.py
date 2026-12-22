"""Original 4 m field gate. Origin at left hinge, +X towards latch."""
import bpy as b,sys,os,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pilot as P
oak=P.material('Honey oak',(.365,.178,.065))
end=P.material('Oak rail',(.46,.266,.115))
iron=P.material('Galvanised',(.11,.14,.145))
def beam(p,q,w,d,m):
    a=P.Vector(p)
    v=P.Vector(q)-a
    b.ops.mesh.primitive_cube_add(size=1,location=a+v/2)
    obj=b.context.object
    obj.rotation_euler=v.to_track_quat('Z','Y').to_euler()
    obj.dimensions=(w,d,v.length)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel=obj.modifiers.new('Rounded edges','BEVEL')
    bevel.width=.005
    bevel.segments=1
    b.ops.object.modifier_apply(modifier=bevel.name)
    obj.data.materials.append(m)
    P.parts.append(obj)
for x in [.06,2,3.94]:
    beam((x,0,0),(x,0,1.21),.106,.096,oak)
for z in [.144,.345,.56,.815,1.1]:
    beam((.025,0,z),(3.975,0,z),.046,.088,end)
for x in [.08,3.92]:
    beam((x,.066,.115),(2,.066,1.12),.038,.092,oak)
    for z in [.15,1.102]:
        beam((x,-.064,z),(x+(.32 if x<1 else -.32),-.064,z),.022,.065,iron)
        for d in [0,.235]:
            b.ops.mesh.primitive_cylinder_add(vertices=8,radius=.022,depth=.025,rotation=(math.pi/2,0,0),location=(x+(d if x<1 else -d),-.077,z))
            o=b.context.object
            o.data.materials.append(iron)
            P.parts.append(o)
for z in [.145,1.1]:
    b.ops.mesh.primitive_cylinder_add(vertices=10,radius=.037,depth=.14,location=(0,-.06,z))
    b.context.object.data.materials.append(iron)
    P.parts.append(b.context.object)
b.ops.object.select_all(action='SELECT')
b.context.view_layer.objects.active=P.parts[0]
b.ops.object.join()
b.ops.object.transform_apply()
b.context.object.name='AshGate'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('tools/art/source/gate.blend'),compress=True)
b.ops.export_scene.gltf(filepath=os.path.abspath('assets/gate.glb'),export_format='GLB',export_animations=False)
