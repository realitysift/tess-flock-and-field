"""Original North Downs props. Run from project root with Blender 4.3.2."""
from math import cos, sin, tau, hypot
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

rng = Random(1315)
points, faces, colors = [], [], []


def vertex(p, tint, k=1):
    points.append(tuple(p))
    colors.append(tuple(min(1, k*c) for c in tint))


def stack(n, rows, offset=0, cuts=None):
    """Join coloured rings. Rows contain centre, radii and linear tint."""
    first = len(points)
    for j, (x, y, z, rx, ry, tint) in enumerate(rows):
        base = len(points)
        for i in range(n):
            a = tau*i/n + offset
            r = cuts[i] if cuts else 1
            vertex((x+rx*r*cos(a), y+ry*r*sin(a), z), tint, .94+.06*cos(a*3))
            if j:
                p, q = base+i, base+(i+1)%n
                faces.append((p-n, q-n, q, p))
    faces.extend([tuple(reversed(range(first,first+n))), tuple(range(base,base+n))])


def beam(start, end, width, depth, color):
    a, b = Vector(start), Vector(end)
    d = (b-a).normalized()
    u = d.cross(Vector((0,1,0)))
    if u.length < .01:
        u = Vector((1,0,0))
    u.normalize()
    v = d.cross(u)
    base = len(points)
    for p in [a,b]:
        for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            vertex(p + u*i*width*.5 + v*j*depth*.5, color)
    for i in range(4):
        p, q = base+i, base+(i+1)%4
        faces.append((p,q,q+4,p+4))
    faces.extend([(base+3,base+2,base+1,base),tuple(range(base+4,base+8))])


def export(name, material):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    assert not mesh.validate()
    paint = mesh.color_attributes.new(name='Finish',type='BYTE_COLOR',domain='POINT')
    for i,c in enumerate(colors):
        paint.data[i].color = (*c,1)
    mat = bpy.data.materials.new(material)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    vc = nodes.new('ShaderNodeVertexColor')
    vc.layer_name = 'Finish'
    bsdf = nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = .92
    mat.node_tree.links.new(vc.outputs[0],bsdf.inputs['Base Color'])
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(Path('tools/art/source',name+'.blend').resolve()),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(Path('assets',name+'.glb').resolve()),
                              export_format='GLB',export_animations=False)
    points.clear()
    colors.clear()
    faces.clear()


# Static smock mill. Front is Blender -Y (Godot +Z). Oak staging, brick
# plinth, octagonal weatherboarding, black cap and parked shutter sails.
oak, slate, lime = (.109,.062,.043), (.056,.072,.079), (.91,.828,.634)
brick, cream = (.33,.126,.067), (.68,.608,.464)
stack(8,[(0,0,z,r,r,c) for z,r,c in [
    (0,3.85,oak),(3.7,3.48,brick),(3.95,3.52,oak),(4.1,3.45,cream),
    (7.0,2.94,lime),(11.75,2.04,lime),(11.94,2.21,slate),
    (12.47,2.23,slate),(13.61,1.69,slate),(14.15,.6,(.17,.17,.15))]],tau/16)
stack(12,[(0,0,3.71,4.78,4.78,oak),(0,0,3.97,4.78,4.78,cream)])
for i in range(12):
    a = tau*i/12
    d = Vector((cos(a),sin(a),0))
    b = Vector((cos(a+tau/12),sin(a+tau/12),0))
    up = Vector((0,0,1))
    beam(d*3.12+up*2.4,d*4.49+up*3.84,.17,.19,oak)
    beam(d*4.63+up*3.9,d*4.63+up*4.98,.14,.14,oak)
    beam(d*4.63+up*4.93,b*4.63+up*4.93,.135,.12,oak)
for side in [-1,1]:
    for z,r in [(5.42,2.99),(8.49,2.48)]:
        beam((0,side*r,z),(0,side*(r-.19),z+1.11),.83,.17,slate)
    beam((0,side*3.56,.08),(0,side*3.39,2.43),1.58,.19,oak)
hub = Vector((0,-4.28,12.8))
beam((0,0,12.8),hub,.59,.59,slate)
beam((0,-4.1,12.8),(0,-4.72,12.8),.94,.94,brick)
for i in range(4):
    a = .63+i*tau/4
    d = Vector((cos(a),0,sin(a)))
    s = Vector((-sin(a),0,cos(a)))
    beam(hub,hub+d*9.32,.27,.19,slate)
    beam(hub+d*2.77+s*.76,hub+d*9.27+s*.76,1.27,.115,lime)
    beam(hub+d*2.69+s*1.43,hub+d*9.33+s*1.43,.12,.165,oak)
    for j in range(6):
        p = hub+d*(2.76+j*1.3)
        beam(p,p+s*1.49,.115,.14,oak)
export('smock_mill','Weatherboard')

# The full circular sill is the solid. Fractured chalk faces, dark flint
# seams, ochre turf and sparse thrift flowers distinguish the rocks from wool.
stack(24,[(0,0,0,1,1,(.11,.098,.043)),(0,0,.073,.95,.95,(.28,.26,.10)),
          (0,0,.119,.75,.75,(.37,.32,.174))])
for x,y,r,h in [(-.23,.16,.63,.67),(.42,.08,.47,.47),(-.08,-.44,.42,.39),(.49,-.45,.23,.26)]:
    cuts = [rng.uniform(.80,1) for _ in range(7)]
    stack(7,[(x,y,.02,r,r,(.12,.113,.081)),(x,y,.48*h,r,.94*r,(.44,.39,.294)),
             (x,y,.53*h,.93*r,.94*r,(.108,.107,.102)),
             (x,y,.61*h,.95*r,.92*r,(.54,.5,.412)),
             (x-.05*r,y,.91*h,.84*r,.78*r,(.79,.744,.58)),
             (x-.08*r,y,h,.69*r,.61*r,(.47,.426,.25))],.27,cuts)
for x,y in [(-.64,-.47),(.24,.74),(.81,-.12)]:
    for i in range(3):
        a = i*tau/3
        q = (x+.10*cos(a), y+.10*sin(a), rng.uniform(.25,.42))
        beam((x,y,.066),q,.028,.027,(.21,.33,.047))
        stack(4,[(*q,.044,.044,(.23,.077,.18)),(q[0],q[1],q[2]+.073,.032,.032,(.73,.311,.46))])
assert max(hypot(x,y) for x,y,z in points)<1.00001
export('flint','DownlandChalk')
