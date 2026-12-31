"""Rebuild from the editable Blender scenes with Blender 4.3.2, from repo root.

blender -b --factory-startup --python-exit-code 1 -P tools/art/export_animals.py

Each dog has a painted mesh (Paint, Finish) and editable three-point hair
curves (Pigment, Width). The closest surface triangle supplies the binding
for each lock, so combing the guides does not require repainting weights.
The ewe uses one skinned Oat surface. Its Fleece colours also tell the
wool shader where to stop at the face, ears and ankles.
"""
import hashlib
import json
from pathlib import Path
import struct
import zlib

import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / 'assets'
SOURCE = ROOT / 'tools/art/source'
BANK = ASSETS / 'dogs.bank'


def read_array(data, key, width, dtype=np.float32):
    out = np.empty((len(data), width), dtype)
    data.foreach_get(key, out.ravel())
    return out


def gl(points):
    return points[:, [0, 2, 1]] * (1., 1., -1.)


def rgb8(rgb):
    return np.rint(np.sqrt(rgb.clip(0, 1)) * 255).astype('u1')


def binding(weight):
    order = np.argsort(-weight, axis=1, kind='stable')[:, :4]
    w = np.take_along_axis(weight, order, axis=1)
    assert w.sum(1).min() > .001, 'unweighted point'
    q = np.floor(w * 255 / w.sum(1, keepdims=True)).astype(int)
    q[:, 0] += 255 - q.sum(1)
    return order.astype('<i4'), q.astype('u1')


def surface(coords, faces, roots):
    tree = BVHTree.FromPolygons(coords, faces, all_triangles=True)
    corners, bary = [], []
    for p in roots:
        hit, _, face, distance = tree.find_nearest(p)
        assert distance < .008, 'detached lock'
        corners.append(faces[face])
        bary.append(poly_3d_calc(coords[faces[face]].tolist(), hit))
    return np.array(corners), np.array(bary)[:, :, None]


def pack(name, joints):
    dog = bpy.data.objects[name.title()]
    mesh = dog.data
    xyz = read_array(mesh.vertices, 'co', 3)
    normal = read_array(mesh.vertices, 'normal', 3)
    tri = read_array(mesh.loop_triangles, 'vertices', 3, np.int32)
    rgb = rgb8(read_array(mesh.color_attributes['Paint'].data, 'color', 4)[:, :3])
    finish = read_array(mesh.attributes['Finish'].data, 'value', 1, np.int32)
    mask = np.isin(finish[:, 0], [140, 170])
    rgb[mask] = np.rint((gl(normal[mask]) + 1) * 127.5).astype('u1')
    # A hand-painted iris plane stays centred as Tess turns her head. Older
    # sculpts still project their gaze from the cornea's surface normals.
    if 'Gaze' in mesh.attributes:
        gaze = read_array(mesh.attributes['Gaze'].data, 'vector', 3)
        rgb[mask] = np.rint((gaze[mask].clip(-1, 1) + 1) * 127.5).astype('u1')
    # Keep the source paint intact. The shader uses the packed red channel
    # to shade the crease across the tongue independently of its pose.
    if 'TongueWidth' in mesh.attributes:
        across = read_array(mesh.attributes['TongueWidth'].data, 'value', 1)[:, 0]
        tongue = (finish[:, 0] >= 188) & (finish[:, 0] <= 221)
        rgb[tongue, 0] = np.rint(across[tongue].clip(0, 1) * 255).astype('u1')
    rgba = np.c_[rgb, finish].astype('u1')
    weights = np.zeros((len(xyz), len(joints)))
    columns = {g.index: joints.index(g.name) for g in dog.vertex_groups if g.name in joints}
    for v in mesh.vertices:
        for g in v.groups:
            if g.group in columns:
                weights[v.index, columns[g.group]] = g.weight
    bones, w = binding(weights)
    m = (len(xyz) + 1023) // 1024 * 1024

    def pad(a):
        return np.pad(a, ((0, m-len(a)), (0, 0)), mode='edge')

    def half(a):
        return a.astype('<f2').tobytes()

    out = [half(pad(gl(xyz))), half(pad(gl(normal))), pad(rgba).tobytes(),
           pad(bones).tobytes(), pad(w).tobytes(), tri[:, ::-1].astype('<i4').tobytes()]
    coat = bpy.data.objects[name.title() + ' • groom'].data
    k = len(coat.curves)
    assert 0 < k <= 12288 and k % 1024 == 0 and len(tri) <= 34500
    assert all(len(c.points) == 3 for c in coat.curves)
    perm = np.random.default_rng(42).permutation(k)
    roots, mid, tips = read_array(coat.position_data, 'vector', 3).reshape(k, 3, 3)[perm].transpose(1, 0, 2)
    color = read_array(coat.attributes['Pigment'].data, 'vector', 3)[perm]
    width = read_array(coat.attributes['Width'].data, 'value', 1)[perm]
    corners, bary = surface(xyz, tri, roots)
    lock_j, lock_w = binding((weights[corners] * bary).sum(1))

    def unit(v):
        return v / np.maximum(1e-8, np.linalg.norm(v, axis=1)[:, None])

    n = unit((normal[corners] * bary).sum(1))
    tangent = np.c_[gl(unit(tips - roots)), np.ones(k)]
    ink = np.c_[rgb8(color), np.rint(width.clip(.00004, .008) * 255 / .008)].astype('u1')
    out += [half(gl(v)) for v in (roots, mid, tips, n)]
    out += [half(tangent), ink.tobytes(), lock_j.tobytes(), lock_w.tobytes()]
    return m, tri.size, k, b''.join(out)


def write_bank(joints):
    rows, data = [], bytearray()
    for name in ['tess', 'moss', 'bracken', 'fern']:
        m, n, k, raw = pack(name, joints)
        chunk = zlib.compress(raw, 9)
        entry = dict(id=name, skin=m, index=n, locks=k, at=len(data),
                     packed=len(chunk), size=len(raw))
        print('COAT', entry)
        rows.append(entry)
        data += chunk
    head = json.dumps(dict(joints=joints, dogs=rows)).encode()
    head += b' ' * (-len(head) % 4)
    packed = struct.pack('<I', len(head)) + head + data
    assert len(packed) <= 3100000, len(packed)
    BANK.write_bytes(packed)


def export(entry):
    name = entry['id']
    is_dog = name == 'tess'
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE / (name + '.blend')), load_ui=False, use_scripts=False)
    rig, = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    bpy.context.scene.frame_set(0)
    bpy.ops.object.select_all(action='DESELECT')
    body = bpy.data.objects['Tess' if is_dog else 'KentEwe']
    for obj in [rig, body]:
        obj.hide_set(False)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = body
    file = ASSETS / (name + '.glb')
    bpy.ops.export_scene.gltf(filepath=str(file), export_format='GLB', use_selection=True,
                              export_animation_mode='ACTIONS', export_frame_range=False,
                              export_force_sampling=False, export_yup=True)
    glb = file.read_bytes()
    g = json.loads(glb[20:20+struct.unpack_from('<I', glb, 12)[0]])
    # Losing the vertex group names can leave a mesh with weights but no skin.
    skin, = g['skins']
    joints = [g['nodes'][i]['name'] for i in skin['joints']]
    assert len(joints) == (29 if is_dog else 15)
    assert set(joints) == set(rig.data.bones.keys())
    assert any(n.get('skin') == 0 and n.get('mesh') == 0 for n in g['nodes'])
    part, = g['meshes'][0]['primitives']
    assert {'COLOR_0', 'JOINTS_0', 'WEIGHTS_0'} <= part['attributes'].keys()
    access = g['accessors']
    count = access[part['indices']]['count'] // 3
    assert count <= (25000 if is_dog else 3112), count
    assert len(glb) <= (1700000 if is_dog else 400000), len(glb)
    assert [m['name'] for m in g['materials']] == entry['materials']
    assert {a['name'] for a in g['animations']} == set(entry['clips'])
    for a in g['animations']:
        end = max(access[c['input']]['max'][0] for c in a['samplers'])
        assert abs(entry['clips'][a['name']]['duration'] - end) < .000001
    entry.update(triangles=count, sha256=hashlib.sha256(glb).hexdigest())
    print('MODEL', name, count, len(glb))
    if is_dog:
        write_bank(joints)
        entry['bank'] = dict(path='assets/dogs.bank', sha256=hashlib.sha256(BANK.read_bytes()).hexdigest())


if __name__ == '__main__':
    manifest = ASSETS / 'manifest.json'
    data = json.loads(manifest.read_bytes())
    for item in data['assets']:
        if item['id'] in ('tess', 'sheep'):
            export(item)
    manifest.write_text(json.dumps(data, indent=2) + '\n')
