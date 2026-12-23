"""Original Weald sandstone outcrop. Blender 4.3.2, metres, one material."""
import bpy
from math import cos, sin, tau, hypot
from random import Random
from pathlib import Path
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(411)
points, faces, colors = [], [], []


def add(p, color, intensity=1):
    points.append(tuple(p))
    colors.append(tuple(v*intensity for v in color))


def shelf(x, y, rx, ry, z, height, n, moss):
    # Weathered lower courses, exposed ochre band and an uneven moss cap.
    previous = None
    phase = rng.random()
    cuts = [rng.uniform(.77, 1.0) for _ in range(n)]
    tilt = rng.uniform(-.25,.25)
    for scale, level, color in [
        (1, 0, (.069,.047,.028)), (.94,.44,(.28,.134,.069)),
        (.83,.54,(.158,.068,.032)), (.87,.61,(.42,.226,.112)),
        (.79,.87,(.29,.183,.115)), (.63,1,moss)]:
        first = len(points)
        for i in range(n):
            a = tau*i/n + phase
            r = scale*cuts[i]*(1+level*.083*cos(a*3+phase))
            add((x + rx*r*cos(a), y + ry*r*sin(a), z+height*level*(1+tilt*cos(a)+.12*sin(2*a)) if level else .012),
                color, rng.uniform(.82,1.17))
            if previous is not None:
                j = (i+1)%n
                faces.append((previous+i, previous+j, first+j, first+i))
        previous = first
    add((x,y,z+height*1.04),moss,1.22)
    for i in range(n):
        faces.append((first+i, first+(i+1)%n, len(points)-1))


# The round earthen apron indicates the exact obstacle footprint, radius 1 m.
for layer, (r,z,col) in enumerate([(1,0,(.108,.135,.048)),(.947,.056,(.217,.216,.065)),
                                   (.76,.113,(.208,.223,.073))]):
    for i in range(24):
        a = tau*i/24
        edge = r if layer==0 else r*(1-.095*(.5+.5*sin(7*a)))
        add((edge*cos(a),edge*sin(a),z*(1+.31*cos(5*a))),col,rng.uniform(.76,1.15))
        if layer:
            k = layer*24+i
            j = layer*24+(i+1)%24
            faces.append((k-24,j-24,j,k))
faces.append(tuple(range(48,72)))
shelf(-.15,.12,.75,.58,.06,.55,10,(.183,.194,.056))
shelf(.47,-.18,.42,.51,.045,.39,8,(.26,.227,.102))
shelf(-.23,-.51,.45,.32,.045,.27,8,(.251,.266,.069))
shelf(.10,.62,.35,.25,.045,.21,7,(.219,.166,.083))

# Faceted arching hart's tongue fronds. Folded cross sections have thickness.
for x,y in [(-.67,-.34),(.52,.42),(.09,-.72),(-.44,.59),(.69,-.32),(.03,.73)]:
    base = Vector((x,y,.081))
    for j in range(5):
        a = j*tau/5 + rng.random()*.4
        d = Vector((cos(a),sin(a),0))
        across = Vector((-sin(a),cos(a),0))
        up = Vector((0,0,rng.uniform(.19,.39)))
        col = rng.choice([(.112,.227,.036),(.244,.316,.037),(.155,.29,.061)])
        k = len(points)
        add(base,col,.48)
        for i,side in enumerate([across*.041,up*.10,-across*.041,-up*.07]):
            add(base+up+d*.092+side,col,[.83,1.31,.95,.62][i])
        add(base+up*.82+d*.203,col,1.45)
        for i in range(4):
            u,v = k+1+i,k+1+(i+1)%4
            faces.extend([(k,v,u),(u,v,k+5)])
assert max(hypot(x,y) for x,y,z in points) < 1.00001
assert min(z for x,y,z in points)==0
mesh = bpy.data.meshes.new('LowerGreensand')
mesh.from_pydata(points,[],faces)
mesh.update()
paint = mesh.color_attributes.new(name='Lichen',type='BYTE_COLOR',domain='POINT')
for i,c in enumerate(colors):
    paint.data[i].color = (*c,1)
mat = bpy.data.materials.new('Ferruginous sandstone')
mat.use_nodes = True
nodes = mat.node_tree.nodes
vc = nodes.new('ShaderNodeVertexColor')
vc.layer_name = 'Lichen'
shader = nodes['Principled BSDF']
shader.inputs['Roughness'].default_value = .94
mat.node_tree.links.new(vc.outputs[0],shader.inputs['Base Color'])
mesh.materials.append(mat)
obj = bpy.data.objects.new('WealdOutcrop',mesh)
bpy.context.collection.objects.link(obj)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path('tools/art/source/sandstone.blend').resolve()),compress=True)
bpy.ops.export_scene.gltf(filepath=str(Path('assets/sandstone.glb').resolve()),
                          export_format='GLB',export_animations=False)
