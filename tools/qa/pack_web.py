"""Squash an exported web build and fingerprint it for web/shell.html."""
import gzip,hashlib,json,pathlib,sys
root=pathlib.Path(sys.argv[1]);ids={}
for name in ("index.wasm","index.pck"):
    raw=(root/name).read_bytes()
    small=gzip.compress(raw,9,mtime=0)
    assert gzip.decompress(small)==raw
    (root/(name+".gz")).write_bytes(small)
    ids[name]={"id":hashlib.sha256(raw).hexdigest()[:16],"size":len(small)}
    print(name,round(len(raw)/1e6,1),"MB to",round(len(small)/1e6,1),"MB")
page=root/"index.html";text=page.read_text(encoding="utf8")
mark='<script src="index.js"></script>'
assert text.count(mark)==1 and "FIELDS_FILES=" not in text
page.write_text(text.replace(mark,"<script>window.FIELDS_FILES="+json.dumps(ids)+"</script>\n"+mark),encoding="utf8")
