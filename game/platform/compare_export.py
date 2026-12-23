"""Verify the installed runtime against a separately produced Android ZIP.

Use a clean tree at the exact source SHA and the same Godot version.
The generated UID cache and scene binaries may have new resource IDs.
Compare their names and presence only. The APK's sparse pack and command
line belong to the Android template. Compare all other payload bytes.
"""
from pathlib import Path
import sys
from zipfile import ZipFile


def compare(apk, pack):
    with ZipFile(apk) as installed, ZipFile(pack) as rebuilt:
        for archive in (installed, rebuilt):
            if len(set(archive.namelist())) != len(archive.namelist()):
                raise ValueError("Duplicate member")
        runtime = {n[7:] for n in installed.namelist() if n.startswith("assets/")}
        runtime -= {"assets.sparsepck", "_cl_"}
        diff = runtime.symmetric_difference(rebuilt.namelist())
        if diff:
            raise ValueError(f"Payload inventory differs {sorted(diff)}")
        scripts = {n for n in runtime if n.endswith(".gdc")}
        if not scripts or "game/core/field.gdc" not in scripts:
            raise ValueError("Missing runtime scripts")
        generated = {n for n in runtime if n.endswith(".scn") or n == ".godot/uid_cache.bin"}
        for n in generated:
            if min(installed.getinfo("assets/" + n).file_size, rebuilt.getinfo(n).file_size) <= 0:
                raise ValueError(f"Empty generated file {n}")
        stable = runtime - generated
        changed = [n for n in sorted(stable) if installed.read("assets/" + n) != rebuilt.read(n)]
        if changed:
            raise ValueError(f"Payload byte mismatch {changed}")
        print("EXPORT MATCH compiled scripts", len(scripts), "stable entries", len(stable),
              "generated names only", len(generated), "total", len(runtime))


if __name__ == "__main__":
    compare(Path(sys.argv[1]), Path(sys.argv[2]))
