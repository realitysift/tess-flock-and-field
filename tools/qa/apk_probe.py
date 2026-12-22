#!/usr/bin/env python3
"""Offline structural APK gate. Does not prove signature, installation or play."""
import argparse, hashlib, json, pathlib, zipfile

def probe(path, expected_abi="arm64-v8a"):
    p=pathlib.Path(path)
    report={"filename":p.name,"structural_status":"FAIL","signature_status":"NOT RUN",
            "installation_status":"NOT RUN","gameplay_status":"NOT RUN","errors":[]}
    if not p.is_file():
        report["errors"].append("APK absent"); return report
    report["size_bytes"]=p.stat().st_size
    with p.open("rb") as f: report["sha256"]=hashlib.file_digest(f,"sha256").hexdigest()
    try:
        with zipfile.ZipFile(p) as z:
            names=z.namelist()
            bad=z.testzip()
            if bad: report["errors"].append("CRC failed: "+bad)
            if len(names)!=len(set(names)): report["errors"].append("duplicate ZIP members")
            if "AndroidManifest.xml" not in names: report["errors"].append("manifest absent")
            elif z.read("AndroidManifest.xml")[:4]!=b"\x03\x00\x08\x00":
                report["errors"].append("manifest is not Android binary XML")
            if not any(n.startswith("classes") and n.endswith(".dex") for n in names):
                report["errors"].append("DEX absent")
            abis=sorted({n.split("/")[1] for n in names if n.startswith("lib/") and n.endswith(".so")})
            report["abis"]=abis
            if expected_abi not in abis: report["errors"].append("missing ABI "+expected_abi)
            if not any(n.startswith("assets/") and not n.endswith("/") for n in names):
                report["errors"].append("bundled assets absent")
    except (zipfile.BadZipFile,OSError,RuntimeError,NotImplementedError) as exc:
        report["errors"].append(type(exc).__name__+": "+str(exc))
    if not report["errors"]: report["structural_status"]="PASS"
    return report

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("apk"); parser.add_argument("--abi",default="arm64-v8a")
    args=parser.parse_args()
    result=probe(args.apk,args.abi)
    print(json.dumps(result,indent=2))
    raise SystemExit(result["structural_status"]!="PASS")
