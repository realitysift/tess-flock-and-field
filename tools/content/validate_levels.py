#!/usr/bin/env python3
"""Static JSON geometry audit, TF level contract v1. No game simulation."""
import argparse, json, math, pathlib
from collections import deque
STEP=0.5
SHEEP_R=.40
DOG_R=.29
# Conservative extra clearance reserves some room for fence thickness and numerical error.
CLEAR=.25
def dist(a,b): return math.hypot(a[0]-b[0],a[1]-b[1])
def segdist(p,a,b):
 dx,dz=b[0]-a[0],b[1]-a[1]
 q=dx*dx+dz*dz
 t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/q)) if q else 0
 return dist(p,(a[0]+t*dx,a[1]+t*dz))
def inside(p,poly):
 x,z=p; result=False
 for a,b in zip(poly,poly[1:]+poly[:1]):
  if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]: result=not result
 return result
def check(j):
 errors=[]
 def need(c,msg):
  if not c: errors.append(msg)
 keys="version id title farm order seed bounds dog sheep fences obstacles gates pen dwell objective tutorial".split()
 if any(k not in j for k in keys): return ["missing contract keys"],{}
 need(j["version"]==1,"unsupported version")
 need(isinstance(j["order"],int) and j["order"]>=1,"invalid order")
 need(j["dwell"]==1.0,"nonstandard dwell")
 x,z,X,Z=j["bounds"]
 if not(x<X and z<Z): return ["invalid bounds"],{}
 fences=[(tuple(f["a"]),tuple(f["b"])) for f in j["fences"]]
 obstacles=[(o["p"],o["r"]) for o in j["obstacles"]]
 def inbounds(p): return x<=p[0]<=X and z<=p[1]<=Z
 for a,b in fences: need(inbounds(a) and inbounds(b) and dist(a,b)>0,"invalid fence")
 for p,r in obstacles: need(r>0 and inbounds(p),"invalid obstacle")
 def free(p,r):
  return x+r<=p[0]<=X-r and z+r<=p[1]<=Z-r and all(segdist(p,a,b)>=r for a,b in fences) and all(dist(p,q)>=r+s for q,s in obstacles)
 ids=[s["id"] for s in j["sheep"]]; need(bool(ids) and len(set(ids))==len(ids),"empty or duplicate sheep IDs")
 need(free(j["dog"]["p"],DOG_R+CLEAR),"blocked dog spawn")
 for i,s in enumerate(j["sheep"]):
  need(free(s["p"],SHEEP_R+CLEAR),f'blocked sheep spawn {s["id"]}')
  need(not inside(s["p"],j["pen"]),f'already in pen {s["id"]}')
  need(dist(s["p"],j["dog"]["p"])>=3.5,f'dog too close to {s["id"]}')
  for t in j["sheep"][:i]: need(dist(s["p"],t["p"])>=1.0,f'overlap {s["id"]}/{t["id"]}')
 gate_ids=[]
 for g in j["gates"]:
  a,b=g["a"],g["b"]; gate_ids.append(g["id"])
  need(g["open"] is True,"closed gate not supported in this content set")
  need(dist(a,b)>=4.0,f'narrow gate {g["id"]}')
  need(all(any(dist(p,k)<1e-5 for f in fences for k in f) for p in (a,b)),f'gate endpoints do not meet fences {g["id"]}')
  # Entire central aperture (minus endpoint clearance) must be physically empty.
  for i in range(1,20):
   t=i/20; p=[a[0]+t*(b[0]-a[0]),a[1]+t*(b[1]-a[1])]
   if min(dist(p,a),dist(p,b))>=SHEEP_R+CLEAR:
    need(free(p,SHEEP_R+CLEAR),f'obstructed gate {g["id"]} at {p}')
 need(len(set(gate_ids))==len(gate_ids),"duplicate gate IDs")
 poly=j["pen"]; need(len(poly)>=3 and all(inbounds(p) for p in poly),"invalid pen polygon")
 # Rasterized free-space graph: four-neighbour edges and midpoint checks prevent crossing thin walls.
 # Conservative graph, not a substitute for actual game mechanics or continuous navigation.
 nx=math.ceil((X-x)/STEP); nz=math.ceil((Z-z)/STEP)
 def point(c): return (x+(c[0]+.5)*STEP,z+(c[1]+.5)*STEP)
 def cell(p): return (math.floor((p[0]-x)/STEP),math.floor((p[1]-z)/STEP))
 freecells={(i,k) for i in range(nx) for k in range(nz) if free(point((i,k)),SHEEP_R+CLEAR)}
 def flood(start):
  seen=set()
  if start not in freecells:return seen
  seen.add(start); queue=deque([start])
  while queue:
   a=queue.popleft()
   for di,dj in ((0,1),(0,-1),(1,0),(-1,0)):
    b=(a[0]+di,a[1]+dj)
    if b not in freecells or b in seen: continue
    p,q=point(a),point(b)
    if not free(((p[0]+q[0])/2,(p[1]+q[1])/2),SHEEP_R+CLEAR):continue
    seen.add(b);queue.append(b)
  return seen
 start=cell(j["dog"]["p"]); reachable=flood(start)
 need(bool(reachable),"dog disconnected on sheep-clear graph")
 for s in j["sheep"]: need(cell(s["p"]) in reachable,f'unreachable sheep {s["id"]}')
 goals={c for c in reachable if inside(point(c),poly) and all(segdist(point(c),a,b)>=SHEEP_R for a,b in zip(poly,poly[1:]+poly[:1]))}
 # One-metre lattice conservative capacity; not proof of crowding behaviour.
 slots=sum(c[0]%2==0 and c[1]%2==0 for c in goals)
 need(slots>=len(ids),f'pen capacity {slots} < {len(ids)}')
 need(len(freecells-reachable)==0,f'{len(freecells-reachable)} isolated clear cells (potential trap)')
 return errors,dict(sheep=len(ids),free_cells=len(freecells),reachable_cells=len(reachable),pen_slots=slots)
def main():
 p=argparse.ArgumentParser();p.add_argument("directory",nargs="?",default="content/levels"); args=p.parse_args()
 files=sorted(pathlib.Path(args.directory).glob("*.json"))
 jobs=[json.loads(f.read_text()) for f in files]; passed=True
 if not jobs: raise SystemExit("NO LEVELS")
 if len(set(j["id"] for j in jobs))!=len(jobs) or sorted(j["order"] for j in jobs)!=list(range(1,len(jobs)+1)): raise SystemExit("Invalid campaign IDs/order")
 for j in sorted(jobs,key=lambda j:j["order"]):
  errors,metrics=check(j); print(j["id"],"FAIL" if errors else "PASS (static only)",metrics)
  for e in errors: print(" -",e)
  passed &= not errors
 return 0 if passed else 1
if __name__=="__main__":raise SystemExit(main())
