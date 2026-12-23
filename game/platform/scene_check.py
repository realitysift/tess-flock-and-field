"""Compare the generated part of Fields' Godot 4.8 Android payload.

Run alongside compare_export.py with the same inputs on Linux with libzstd.
Godot assigns per-node IDs when importing a scene. Check the shape and
uniqueness of those IDs and all bytes outside the array. Cache records
can have a different order, so compare their full path-to-ID mappings.
Only the eight current scenes and their known node counts are supported.
"""
import ctypes as c
import struct
import sys
from zipfile import ZipFile

lib = c.CDLL("libzstd.so.1")
decode = lib.ZSTD_decompress
decode.argtypes = [c.c_void_p, c.c_size_t, c.c_char_p, c.c_size_t]
decode.restype = c.c_size_t

SCENES = {"apple": 2, "flint": 2, "gate": 2, "sandstone": 2, "sheep": 5,
          "smock_mill": 2, "tess": 5, "field": 2}


def require(cond, why):
    if not cond:
        raise ValueError(why)


def expand(p):
    if p[:4] == b"RSRC":
        require(p[-4:] == b"RSRC", "scene trailer")
        return p
    require(p[:4] == p[-4:] == b"RSCC", "compressed scene")
    mode, block, size = struct.unpack_from("<III", p, 4)
    require(mode == 2 and block == 4096 and 0 < size < 16000000, "compression format")
    count = size // block + 1
    sizes = struct.unpack_from(f"<{count}I", p, 16)
    off = 16 + count * 4
    require(off + sum(sizes) + 4 == len(p), "compressed length")
    buf = c.create_string_buffer(block)
    out = []
    for i, length in enumerate(sizes):
        data = p[off:off + length]
        n = decode(buf, block, data, length)
        require(n == min(block, size - i * block), "broken block")
        out.append(buf.raw[:n])
        off += length
    return b"".join(out)


def uids(p):
    count, = struct.unpack_from("<I", p)
    table = {}
    off = 4
    for _ in range(count):
        uid, n = struct.unpack_from("<QI", p, off)
        off += 12
        name = p[off:off + n].decode()
        off += n
        require(name.startswith("res://") and name not in table
                and uid not in table.values(), "UID table")
        table[name] = uid
    require(off == len(p) and len(table) >= len(SCENES), "UID length")
    return table


def scene(raw, nodes):
    marker = b"node_ids\0" + struct.pack("<II", 32, nodes)
    require(raw.count(marker) == 1, "node list")
    off = raw.index(marker) + len(marker)
    end = off + nodes * 4
    require(raw[end:].startswith(struct.pack("<II", 5, 11) + b"conn_count\0"), "node list end")
    require(len(set(struct.unpack_from(f"<{nodes}I", raw, off))) == nodes, "duplicate node ID")
    return raw[:off], raw[end:]


def verify(apk, pack):
    with ZipFile(apk) as installed, ZipFile(pack) as rebuilt:
        cache = ".godot/uid_cache.bin"
        records = uids(rebuilt.read(cache))
        require(records == uids(installed.read("assets/" + cache)), "cache differs")
        found = set()
        compared = 0
        for path in rebuilt.namelist():
            if not path.endswith(".scn"):
                continue
            name = path.split("/")[-1].split(".")[0]
            if path.startswith(".godot/exported/") and path.endswith("-field.scn"):
                name = "field"
            require(name in SCENES and name not in found, path)
            found.add(name)
            ref = scene(expand(rebuilt.read(path)), SCENES[name])
            actual = scene(expand(installed.read("assets/" + path)), SCENES[name])
            require(actual == ref, "scene mismatch " + name)
            compared += sum(map(len, ref))
        require(found == set(SCENES), "missing scene")
        print("SCENE MATCH", len(found), "checked bytes", compared,
              "local node IDs excluded", sum(SCENES.values()), "UID mappings", len(records))


if __name__ == "__main__":
    verify(sys.argv[1], sys.argv[2])
