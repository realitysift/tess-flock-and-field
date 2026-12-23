"""QA-only: authored initial stages for horizontal, full-width intermediate dividers.
Reject ambiguous geometry instead of guessing. Current engine requires all dividers, including final pen line, to span the field.
Does not initialize gameplay state or authorize promotion.
"""
from collections import Counter
import json
from pathlib import Path
import sys
import math

EPS=0.40

def stages(level):
    x,z,X,Z=level["bounds"]
    if not all(math.isfinite(v) for v in (x,z,X,Z)) or not (x<X and z<Z):
        raise ValueError("invalid bounds")
    gates=level["gates"]
    if not gates: raise ValueError("no gates")
    ys=[]
    rails={frozenset((tuple(f["a"]),tuple(f["b"]))) for f in level["fences"]}
    for i,g in enumerate(gates):
        a,b=g["a"],g["b"]
        if g["open"] is not True or a[1]!=b[1] or not x<a[0]<b[0]<X or not z<a[1]<Z:
            raise ValueError("closed or ambiguous gate")
        y=a[1]
        if ys and y>=ys[-1]:raise ValueError("gates not ordered along route")
        ys.append(y)
        if True:
            if frozenset(((x,y),tuple(a))) not in rails or frozenset((tuple(b),(X,y))) not in rails:
                raise ValueError("intermediate divider must span the field")
    result={}
    for s in level["sheep"]:
        sid=s["id"]; px,py=s["p"]
        if sid in result:raise ValueError("duplicate sheep")
        if not (x+EPS<=px<X-EPS and z+EPS<=py<Z-EPS):raise ValueError("spawn outside bounds")
        if any(abs(py-y)<EPS for y in ys):raise ValueError("ambiguous gate line spawn")
        if py<ys[-1]:raise ValueError("spawn beyond final gate")
        stage=sum(py<y for y in ys[:-1])
        result[sid]=stage
    return result

def validate(level):
    expected=stages(level)
    for s in level["sheep"]:
        if "initial_stage" in s or "start_stage" not in s:
            raise ValueError("missing or obsolete stage metadata")
        actual=s["start_stage"]
        if type(actual) is not int or actual!=expected[s["id"]]:
            raise ValueError("missing or contradictory initial stage: "+s["id"])
    return Counter(expected.values())

if __name__=="__main__":
    for name in sys.argv[1:]:
        data=json.loads(Path(name).read_text())
        print(name, dict(sorted(validate(data).items())))
