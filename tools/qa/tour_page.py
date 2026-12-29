"""Make look.html from the farm_tour.gd pictures: tour_page.py FOLDER TITLE"""
import html,json,pathlib,sys
folder,title=pathlib.Path(sys.argv[1]),html.escape(sys.argv[2])
FARMS=["Village Farm","Mereworth Meadows","Faversham Orchard Farm","Weald Valley Farm","North Downs Chalk Farm","Kent Downs Estate","Romney Marsh Sheep Farm"]
out=["<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>"+title+"</title><style>body{font:17px/1.45 system-ui;margin:0 auto;max-width:1400px;padding:18px;background:#fbf3e2;color:#3a2416}div{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,420px),1fr));gap:10px}img{width:100%;display:block;border-radius:8px}h2{margin:30px 0 8px}a{color:#8a3f0d}</style><h1>"+title+"</h1><p><a href='./'>Play this version</a>. Pictures come straight from the game.</p>"]
def group(name,shots,note=""):
    out.append("<h2>"+name+"</h2>"+(f"<p>{note}</p>" if note else "")+"<div>"+"".join(f"<a href='look/{p.name}'><img loading=lazy src='look/{p.name}' alt='{html.escape(name+' '+p.stem)}'></a>" for p in shots)+"</div>")
shots=sorted((folder/"look").glob("*.jpg"))
cost=json.loads((folder/"look/cost.json").read_text())
def heaviest(n):
    rows=[v for k,v in cost.items() if k.startswith(f"farm-{n}-")]
    return f"Heaviest view: {max(int(r[1]) for r in rows):,} triangles, {max(int(r[0]) for r in rows):,} draw calls."
group("Trials",[p for p in shots if p.name.startswith("trial-")])
group("Crazy Fields",[p for p in shots if p.name.startswith("crazy-")])
group("The dogs",[p for p in shots if p.name.startswith("dog-")])
for n,name in enumerate(FARMS,1):
    group(name,[p for p in shots if p.name.startswith(f"farm-{n}-")],heaviest(n))
group("Screens on a wide phone",[p for p in shots if p.name.startswith("screen-")])
group("Screens on a small phone",[p for p in shots if p.name.startswith("small-")])
group("Screens on a tablet",[p for p in shots if p.name.startswith("tablet-")])
group("Close to hedges and bushes",[p for p in shots if p.name.startswith("close-")])
expected=3+40+10+11+4+20+10
if len(shots)!=expected: sys.exit(f"expected {expected} pictures, found {len(shots)}")
for n in range(1,8): print("COST farm",n,heaviest(n))
(folder/"look.html").write_text("".join(out),encoding="utf-8")
print("tour page",len(shots))
