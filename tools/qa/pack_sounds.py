"""Fail an export that lost the bark or sheep recordings."""
import pathlib,sys
pack=pathlib.Path(sys.argv[1]).read_bytes()
for name in ("voice.bank","sheep.bank","flow.bank"):
    if pathlib.Path("assets",name).read_bytes() not in pack: sys.exit("missing from export: "+name)
    print("in export:",name)
