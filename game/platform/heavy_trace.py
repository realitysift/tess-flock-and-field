"""Verify the extra drive separately from Android's own first win."""
from pathlib import Path
import json
import re
import sys


def earned(path):
    levels = sorted((json.loads(p.read_text()) for p in Path("content/levels").glob("*.json")),
                    key=lambda level: level["order"])
    save = json.loads(Path(path).read_text())
    best = save["best"]
    if save["version"] != 1 or set(best) != {level["id"] for level in levels}:
        raise ValueError("incomplete earned profile")
    if any(type(v) is not int or v not in (1, 2, 3) for v in best.values()):
        raise ValueError("bad score")
    if not save["settings"]["hints"] or save["settings"]["quality"] != "balanced":
        raise ValueError("unexpected test settings")
    last = levels[-1]
    if not re.fullmatch("[a-z_]+", last["id"]):
        raise ValueError("unexpected job identifier")
    return last["id"], len(last["sheep"])


def verify(path, log):
    job, count = earned(path)
    def rows(prefix):
        return [line.split(prefix, 1)[1].split() for line in log.splitlines() if prefix in line]
    states = rows("Fields screen ")
    if [r[:3] for r in states] != [["title", "job", "first_paddock"], ["active", "job", job], ["paused", "job", job]]:
        raise ValueError(f"Unexpected drive {states}")
    distance = float(states[-1][-1])
    if not 0.25 < distance < 200:
        raise ValueError("no plausible movement")
    draws = rows("Fields draws " + job + " balanced n ")
    if not draws or any(int(r[0]) < 10 or not 0 < int(r[2]) <= int(r[4]) for r in draws):
        raise ValueError("missing draw statistics")
    masks = [int(r[1]) for r in rows("Fields controls " + job + " ")]
    if 1 not in masks or 2 not in masks or masks[-1] != 0:
        raise ValueError(f"missing stick, orbit or release {masks}")
    print("HEAVY_ANDROID desktop-earned profile", job, "sheep", count, "distance", distance,
          "stick and camera released. No Android campaign completion inferred.")


if __name__ == "__main__":
    if len(sys.argv) == 2:
        print(earned(sys.argv[1])[0])
    else:
        verify(sys.argv[1], Path(sys.argv[2]).read_text(errors="replace"))
