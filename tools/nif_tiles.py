"""Reads the town map pictures (DXT1, 128x128) out of the player's own Stream/World.img.

The town is a square of 1600 units around the origin, cut into 20 x 20 tiles of 80 units.
Tile number = row * 20 + column; row 0 is the north edge. Tiles that are all water are stored as tiny pictures.
"""
import re, struct, zlib


def town_tiles(world):
    """world: path without extension, e.g. <game>/Stream/World. Returns {tile number: 8192 bytes of DXT1}."""
    d = open(world + '.dir', 'rb').read()
    out = {}
    with open(world + '.img', 'rb') as f:
        for k in range(0, len(d), 32):
            name = d[k + 8:k + 32].split(b'\0')[0].decode('latin1')
            if not re.fullmatch(r'EXTradar\d+\.nft', name, re.I):
                continue
            o, s = struct.unpack_from('<II', d, k)
            f.seek(o * 2048)
            b = f.read(s * 2048)
            # two pictures per file, in the order of their names
            names = [int(x) for x in re.findall(rb'(?<!\w)radar(\d+)\.tga', b[:1200])]
            p = -1
            while True:
                p = b.find(struct.pack('<II', 8192, 1), p + 1)
                if p < 0 or p + 8200 > len(b):
                    break
                out[names[0] if p < 500 else names[1]] = b[p + 8:p + 8200]
                p += 8199
    return out


def decode_dxt1(b, w=128, h=128):
    """-> list of rows, each a list of (r, g, b)"""
    px = [[None] * w for _ in range(h)]

    def rgb(c):
        return ((c >> 11) * 255 // 31, (c >> 5 & 63) * 255 // 63, (c & 31) * 255 // 31)
    for i in range(0, w * h // 2, 8):
        c0, c1, bits = struct.unpack_from('<HHI', b, i)
        p, q = rgb(c0), rgb(c1)
        if c0 > c1:
            pal = (p, q, tuple((2 * x + y) // 3 for x, y in zip(p, q)), tuple((x + 2 * y) // 3 for x, y in zip(p, q)))
        else:
            pal = (p, q, tuple((x + y) // 2 for x, y in zip(p, q)), (0, 0, 0))
        bx, by = i // 8 % (w // 4) * 4, i // 8 // (w // 4) * 4
        for k in range(16):
            px[by + k // 4][bx + k % 4] = pal[bits >> 2 * k & 3]
    return px


def write_png(path, w, h, raw, alpha=False):
    """raw: h rows of w pixels, 3 (or 4) bytes each"""
    n = w * (4 if alpha else 3)
    z = zlib.compress(b''.join(b'\0' + raw[y * n:y * n + n] for y in range(h)), 9)

    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6 if alpha else 2, 0, 0, 0))
                + chunk(b'IDAT', z) + chunk(b'IEND', b''))
