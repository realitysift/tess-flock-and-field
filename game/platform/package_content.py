"""Compare the Android export to this checkout. Run after apksigner and apk_probe."""
from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import re
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]


def check(condition, reason):
    if not condition:
        raise ValueError(reason)


def verify(package):
    with ZipFile(package) as z:
        names = set(z.namelist())
        check(len(names) == len(z.infolist()), "duplicate member")
        for name in names:
            path = PurePosixPath(name)
            check(not path.is_absolute() and ".." not in path.parts, "unsafe path")
            check(path.suffix.lower() not in {
                ".apk", ".zip", ".crt", ".key", ".keystore", ".jks", ".pem",
                ".blend", ".mp4", ".mov", ".heic", ".jpg", ".jpeg", ".md", ".py"
            }, "unexpected media or source file " + name)
            if name.startswith("assets/"):
                check(name.startswith(("assets/assets/", "assets/game/", "assets/.godot/", "assets/content/levels/"))
                      or name in ("assets/project.binary", "assets/_cl_", "assets/assets.sparsepck"), "unexpected runtime asset " + name)
                check(not name.startswith("assets/game/platform/") and "_test.gd" not in name,
                      "test code in export " + name)

        levels = {"assets/content/levels/" + p.name: p for p in (ROOT / "content/levels").glob("*.json")}
        check(levels and set(levels) == {n for n in names if n.startswith("assets/content/levels/")},
              "installed job inventory differs from checkout")
        for name, path in levels.items():
            check(z.read(name) == path.read_bytes(), "changed level " + name)

        raw = (ROOT / "assets/manifest.json").read_bytes()
        check(z.read("assets/assets/manifest.json") == raw, "asset manifest differs from checkout")
        models = json.loads(raw)["assets"]
        for asset in models:
            path = asset["path"]
            check(sha256((ROOT / path).read_bytes()).hexdigest() == asset["sha256"], "source digest " + path)
            meta = z.read("assets/" + path + ".import").decode()
            target = re.search(r'^path="res://([.]godot/imported/[^"]+[.]scn)"', meta, re.MULTILINE)
            check(target and z.getinfo("assets/" + target[1]).file_size > 0, "scene remap " + path)
        scripts = [p for p in (ROOT / "game").glob("*/*.gd") if p.parent.name != "platform"
                   and not p.stem.endswith("_test") and p.stem not in {"check", "regression", "routes"}]
        runtime = {"assets/" + p.relative_to(ROOT).as_posix() + "c" for p in scripts}
        packed = {n for n in names if n.startswith("assets/game/") and n.endswith(".gdc")}
        check(runtime == packed, "script inventory differs " + str(sorted(runtime ^ packed)))
        for name in runtime:
            check(z.getinfo(name).file_size > 0 and name[:-1] + ".remap" in names, "script remap " + name)
        print("CONTENT exact levels", len(levels), "manifest and source digests", len(models),
              "imported scenes", len(models), "compiled scripts present", len(runtime))


if __name__ == "__main__":
    verify(sys.argv[1])
