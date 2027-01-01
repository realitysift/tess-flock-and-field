"""AJ Labs original dwarf apple. Run from repo root in Blender 4.3.2."""
import bpy as b
import math
import os
import random
from mathutils import Vector
from math import sin,cos,tau

b.ops.wm.read_factory_settings(use_empty=True)
rng=random.Random(245)
points=[]
faces=[]
colors=[]
leaf_faces=set()
def add(p,col,k=1):
    points.append(tuple(p))
    colors.append(tuple(min(1,c*k) for c in col))

def stem(start,end,r0,r1,col,n=6):
    axis=Vector(end)-Vector(start)
    u=axis.orthogonal().normalized()
    v=axis.normalized().cross(u)
    offset=len(points)
    for p,r in [(start,r0),(end,r1)]:
        for i in range(n):
            a=tau*i/n
            add(Vector(p)+r*(u*cos(a)+v*sin(a)),col,.9+.13*cos(3*a))
    for i in range(n):
        j=(i+1)%n
        faces.append(tuple(offset+k for k in (i,j,j+n,i+n)))
    faces.append(tuple(reversed(range(offset,offset+n))))
    faces.append(tuple(range(offset+n,offset+n*2)))

def cluster(p,scale,col,n=10,rough=.045):
    # Three rounded bands, softly lit at the tips. Keep the lower core
    # well inside the painted outer leaves, so cards rather than a
    # faceted green ball define the outline.
    base=len(points)
    add((p[0],p[1],p[2]-scale[2]),col,.64)
    rings=[(-.60,.80),(.04,1.0),(.64,.77)]
    for layer,(z,width) in enumerate(rings):
        for i in range(n):
            a=tau*(i+layer*.36)/n
            k=width*rng.uniform(.95,1.05)
            add((p[0]+scale[0]*cos(a)*k,p[1]+scale[1]*sin(a)*k,
                 p[2]+scale[2]*(z+rng.uniform(-rough,rough))),col,.95+.39*z+rng.uniform(-.08,.08))
    top=len(points)
    add((p[0],p[1],p[2]+scale[2]),col,1.31)
    for i in range(n):
        a=base+1+i
        d=base+1+(i+1)%n
        leaf_faces.add(len(faces))
        faces.append((base,d,a))
        for j in range(2):
            q=a+j*n
            r=d+j*n
            leaf_faces.add(len(faces))
            faces.append((q,r,r+n,q+n))
        leaf_faces.add(len(faces))
        faces.append((a+2*n,d+2*n,top))

# Raised earth and pale straw rim. Outermost ring is exactly the solid radius.
rings=[(1.3,0,(.113,.061,.032)),(1.3,.075,(.33,.19,.082)),
       (1.19,.104,(.49,.315,.125)),(1.10,.086,(.23,.117,.046)),(.22,.123,(.125,.064,.028))]
for j,(radius,z,color) in enumerate(rings):
    for i in range(24):
        a=tau*i/24
        add((radius*cos(a),radius*sin(a),z),color,rng.uniform(.86,1.12))
        if j:
            k=j*24+i
            m=j*24+(i+1)%24
            faces.append((k-24,m-24,m,k))
faces.append(tuple(range(96,120)))
oak=(.174,.077,.034)
stake=(.42,.255,.11)
stem((0,0,.1),(.055,-.025,.76),.15,.103,oak,8)
stem((.055,-.025,.76),(-.045,.05,1.51),.102,.052,oak)
# Staked and tied leader. The guard marks a solid even at sheep eye level.
for sign in [-1,1]:
    stem((.47*sign,0,.09),(.47*sign,0,.97),.047,.04,stake,5)
    stem((.47*sign,0,.65),(.024,0,.61),.027,.027,(.088,.087,.048),4)
    stem((.47*sign,0,.88),(.47*sign,0,.975),.045,.045,(.77,.57,.29),5)
palette=[(.13,.25,.06),(.19,.31,.082),(.115,.235,.067),(.16,.29,.062)]
for i in range(6):
    a=i*tau/6+.17
    d=Vector((cos(a),sin(a),0))
    side=Vector((-d.y,d.x,0))
    fork=d*.46+Vector((0,0,.84+.064*(i%3)))
    centre=d*.60+Vector((0,0,1.21+.165*(i%2)))
    stem((.042,-.014,.58+.044*i),fork,.066,.046,oak)
    stem(fork,centre,.045,.029,oak,5)
    cluster(centre,(.37,.37,.36),palette[i%4])
    cluster(centre+side*.21+Vector((0,0,.15)),(.29,.27,.28),palette[(i+1)%4],9)
    # The orchard is in blossom, not harvest. The shared painted blossom
    # sheet dresses the outer branches in the game instead of rigid fruit.
cluster((0,0,1.49),(.47,.47,.385),(.186,.329,.075),11)
mesh=b.data.meshes.new("CiderApple")
mesh.from_pydata(points,[],faces)
mesh.update()
for poly in mesh.polygons:
    poly.use_smooth = poly.index in leaf_faces
paint=mesh.color_attributes.new(name='Orchard',type='BYTE_COLOR',domain='POINT')
for i,c in enumerate(colors):paint.data[i].color=(*c,1)
mat=b.data.materials.new('KentApple')
mat.use_nodes=True
nodes=mat.node_tree.nodes
vc=nodes.new('ShaderNodeVertexColor')
vc.layer_name='Orchard'
shader=nodes['Principled BSDF']
shader.inputs['Roughness'].default_value=.87
mat.node_tree.links.new(vc.outputs[0],shader.inputs['Base Color'])
mesh.materials.append(mat)
tree=b.data.objects.new('CiderApple',mesh)
b.context.collection.objects.link(tree)
b.context.view_layer.objects.active=tree
tree.select_set(True)
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('tools/art/source/apple.blend'),compress=True)
b.ops.export_scene.gltf(filepath=os.path.abspath('assets/apple.glb'),export_format='GLB',export_animations=False)
