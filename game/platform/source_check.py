"""Check editable source against the release manifest and shipped geometry.

From the project root use Blender 4.3.2 in background mode with factory
settings, auto-execution disabled and --python-exit-code 2. This validates
the authoring inventory independently of Android export. It never saves
over a project and does not claim a byte-identical re-export.
"""
from hashlib import sha256
import json
from pathlib import Path
import struct

import bpy

ROOT = Path(__file__).resolve().parents[2]


def require(condition, label):
    if not condition:
        raise ValueError(label)


def inspect(asset):
    name = asset["id"]
    require(name.isidentifier(), "invalid asset ID")
    model = ROOT / "assets" / (name + ".glb")
    source = ROOT / "tools/art/source" / (name + ".blend")
    for path, key in ((model, "path"), (source, "source")):
        require(path.relative_to(ROOT).as_posix() == asset[key], name + " path")
        require(path.is_file() and path.resolve() == path, name + " missing or indirect")

    raw = model.read_bytes()
    require(sha256(raw).hexdigest() == asset["sha256"], name + " GLB digest")
    magic, version, size, chunk, kind = struct.unpack_from("<4sIII4s", raw)
    require((magic, version, size, kind) == (b"glTF", 2, len(raw), b"JSON"), name + " GLB")
    gltf = json.loads(raw[20:20 + chunk])
    require(not any("uri" in x for k in ("images", "buffers") for x in gltf.get(k, [])),
            name + " external resources")
    triangles = 0
    for mesh in gltf["meshes"]:
        for part in mesh["primitives"]:
            count = gltf["accessors"][part["indices"]]["count"]
            require(part.get("mode", 4) == 4 and count > 0 and count % 3 == 0, name + " indices")
            triangles += count // 3
    require(triangles == asset["triangles"] > 0, name + " triangle count")
    require([m["name"] for m in gltf["materials"]] == asset["materials"], name + " materials")
    clips = sorted(asset.get("clips", {}))
    require(sorted(a["name"] for a in gltf.get("animations", [])) == clips, name + " clips")
    require(all(a["channels"] and a["samplers"] for a in gltf.get("animations", [])),
            name + " empty animation")
    joints = sorted(gltf["nodes"][i]["name"] for skin in gltf.get("skins", []) for i in skin["joints"])

    loaded = bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    require("FINISHED" in loaded, name + " Blender load")
    require(not bpy.data.libraries and not bpy.utils.blend_paths(absolute=True, packed=False),
            name + " external data")
    require(any(o.type == "MESH" and len(o.data.polygons) for o in bpy.context.scene.objects),
            name + " empty scene")
    bones = sorted(b.name for rig in bpy.data.armatures for b in rig.bones)
    require(bones == joints, name + " joint names")
    require(sorted(a.name for a in bpy.data.actions) == clips, name + " action names")
    for action in bpy.data.actions:
        require(action.fcurves and all(c.keyframe_points for c in action.fcurves),
                name + " empty curves")
    print("EDITABLE", name, "triangles", triangles, "bones", len(bones), "clips", len(clips),
          "source_sha256", sha256(source.read_bytes()).hexdigest())


if __name__ == "__main__":
    assets = json.loads((ROOT / "assets/manifest.json").read_bytes())["assets"]
    names = {a["id"] for a in assets}
    require(len(names) == len(assets) and {"tess", "sheep"} <= names, "asset inventory")
    for folder, ext in [("tools/art/source", "*.blend"), ("assets", "*.glb")]:
        require({p.stem for p in (ROOT / folder).glob(ext)} == names, folder + " inventory")
    for entry in assets:
        inspect(entry)
    print("EDITABLE verified", len(assets))
