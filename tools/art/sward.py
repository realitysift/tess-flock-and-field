"""Original seamless pasture detail, 4 metres per repeat, no input imagery."""
import math
from pathlib import Path
import random
import struct
import zlib

size = 256
rng = random.Random(481)
field = [235.] * (size * size)
for count, width, height, contrast in [(260, 14, 17, 10), (8000, 1.15, 3, 16)]:
    for _ in range(count):
        x, y = rng.randrange(size), rng.randrange(size)
        a = rng.uniform(-1.1, 1.1)
        value = rng.uniform(-contrast, contrast)
        for j in range(-height, height + 1):
            for i in range(-math.ceil(width), math.ceil(width) + 1):
                falloff = 1 - (i / width)**2 - (j / height)**2
                if falloff > 0:
                    k = (y + j) % size * size + (x + i + round(j * a)) % size
                    field[k] += value * falloff

def chunk(tag, data):
    return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data))

raw = bytes(max(185, min(255, round(v))) for v in field)
rows = b''.join(b'\0' + raw[i:i+size] for i in range(0, len(raw), size))
Path('assets/sward.png').write_bytes(b'\x89PNG\r\n\x1a\n' +
    chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 0, 0, 0, 0)) +
    chunk(b'IDAT', zlib.compress(rows, 9)) + chunk(b'IEND', b''))
