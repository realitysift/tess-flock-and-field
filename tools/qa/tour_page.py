"""Make look.html from the farm_tour.gd pictures: tour_page.py FOLDER TITLE"""
import html,pathlib,sys
folder,title=pathlib.Path(sys.argv[1]),html.escape(sys.argv[2])
FARMS=["Offham Village Farm","Mereworth Meadows","Faversham Orchard Farm","Weald Valley Farm","North Downs Chalk Farm","Kent Downs Estate","Romney Marsh Sheep Farm"]
out=["<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>"+title+"</title><style>body{font:17px/1.45 system-ui;margin:0 auto;max-width:1400px;padding:18px;background:#fbf3e2;color:#3a2416}div{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,420px),1fr));gap:10px}img{width:100%;display:block;border-radius:8px}h2{margin:30px 0 8px}a{color:#8a3f0d}</style><h1>"+title+"</h1><p><a href='./'>Play this version</a>. Pictures come straight from the game.</p>"]
def group(name,shots):
    out.append("<h2>"+name+"</h2><div>"+"".join(f"<a href='look/{p.name}'><img loading=lazy src='look/{p.name}' alt='{html.escape(name+' '+p.stem)}'></a>" for p in shots)+"</div>")
shots=sorted((folder/"look").glob("*.jpg"))
for n,name in enumerate(FARMS,1):
    group(name,[p for p in shots if p.name.startswith(f"farm-{n}-")])
group("Screens",[p for p in shots if p.name.startswith("screen-")])
if len(shots)!=35: sys.exit(f"expected 35 pictures, found {len(shots)}")
(folder/"look.html").write_text("".join(out),encoding="utf-8")
print("tour page",len(shots))
