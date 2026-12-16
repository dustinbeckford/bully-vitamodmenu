"""Makes bmmap.bin, the picture behind the Vita minimap, from the town map of your own PC copy of the game.
usage: python tools/build_map.py <game folder> <bmmap.bin>

File: "BMM1", width, height, west edge x, north edge y, units per 64 pixels (int32 each), 16 colours (ABGR),
then two pixels per byte, left pixel in the low half.
"""
import os, struct, sys
from nif_tiles import town_tiles, decode_dxt1

C0, C1, R0, R1 = 8, 20, 2, 20          # the part of the 20 x 20 grid that holds the town
PAL = [(16, 105, 16), (16, 105, 164), (139, 153, 172), (24, 28, 24), (238, 234, 238), (205, 202, 205), (115, 80, 41),
       (123, 133, 148), (74, 174, 74), (197, 186, 164), (70, 78, 80), (62, 92, 44), (16, 66, 96), (160, 163, 160),
       (40, 138, 44), (92, 112, 96)]


def build(game, out):
    tiles = town_tiles(os.path.join(game, 'Stream', 'World'))
    if len(tiles) < 100:
        raise SystemExit('the town map was not found in Stream/World.img')
    w, h = (C1 - C0) * 64, (R1 - R0) * 64
    px = bytearray(w * h)              # colour 0 where there is no tile
    near = {}

    def nearest(c):
        if c not in near:
            near[c] = min(range(16), key=lambda i: sum((a - b) ** 2 for a, b in zip(c, PAL[i])))
        return near[c]
    for t, data in tiles.items():
        c, r = t % 20 - C0, t // 20 - R0
        if not (0 <= c < C1 - C0 and 0 <= r < R1 - R0):
            continue
        rows = decode_dxt1(data)
        for y in range(64):
            a, b, o = rows[2 * y], rows[2 * y + 1], (r * 64 + y) * w + c * 64
            for x in range(64):
                q = (a[2 * x], a[2 * x + 1], b[2 * x], b[2 * x + 1])
                px[o + x] = nearest(tuple(sum(v[k] for v in q) // 4 for k in range(3)))
    with open(out, 'wb') as f:
        f.write(b'BMM1' + struct.pack('<5i', w, h, -800 + C0 * 80, 800 - R0 * 80, 80))
        f.write(b''.join(bytes(p) + b'\xff' for p in PAL))
        f.write(bytes(px[i] | px[i + 1] << 4 for i in range(0, w * h, 2)))
    print('%s: %d x %d, %d tiles' % (out, w, h, len(tiles)))


if __name__ == '__main__':
    build(sys.argv[1], sys.argv[2])
