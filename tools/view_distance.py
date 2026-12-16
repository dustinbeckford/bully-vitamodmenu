"""Makes buildings, trees and roads show up from further away.

usage: python tools/view_distance.py <folder with the Vita's own ide.img and ide.dir> <out folder> [factor]

The pair comes from BullyOrig/Objects in your own patch.obb. Copy the result to
ux0:data/Bully/BullyOrig/Objects/ ; delete it there to undo. The default factor is 1.5: every object that is
drawn for longer costs speed and memory, so raise it with care.
"""
import os, struct, sys

# the outdoor lists; interiors, people and props stay as they are
AREAS = ('tschool', 'tbusines', 'trich', 'tindust', 'tcarni', 'tglobal', 'tjyard', 'tgokart', 'psc_veg')


def distances(b):
    """offsets of the draw distances in one .idb: entries are id, name, texture set, number of distances, distances, flags"""
    size, kind, count = struct.unpack_from('<I4sI', b, 0)
    if kind != b'sjbo': raise ValueError('not an object list')
    p, out = 16, []
    for _ in range(count):
        p += 4
        for _ in range(2):                                    # two strings, padded to 4 bytes
            e = b.index(0, p)
            if not b[p:e].decode('ascii').isprintable(): raise ValueError('unexpected data at %d' % p)
            p = (e + 4) & ~3
        n, = struct.unpack_from('<I', b, p)
        if not 1 <= n <= 3: raise ValueError('unexpected entry at %d' % p)
        out += [p + 4 + 4 * i for i in range(n)]
        p += 4 + 4 * n + 36
    return out, p, size


def main():
    src, dst = sys.argv[1:3]
    factor = float(sys.argv[3]) if len(sys.argv) > 3 else 1.5
    d, im = open(os.path.join(src, 'ide.dir'), 'rb').read(), bytearray(open(os.path.join(src, 'ide.img'), 'rb').read())
    total = 0
    for k in range(0, len(d), 32):
        name = d[k + 8:k + 32].split(b'\0')[0].decode().lower()
        if name.rsplit('.', 1)[0] not in AREAS: continue
        o, s = (v * 2048 for v in struct.unpack_from('<II', d, k))
        at, _, _ = distances(bytes(im[o:o + s]))
        for i in at:
            v, = struct.unpack_from('<f', im, o + i)
            if not 1 <= v <= 3000: raise ValueError('%s: unexpected distance %r' % (name, v))
            struct.pack_into('<f', im, o + i, v * factor)
        total += len(at)
    os.makedirs(dst, exist_ok=True)
    open(os.path.join(dst, 'ide.img'), 'wb').write(im); open(os.path.join(dst, 'ide.dir'), 'wb').write(d)
    print(total, 'objects, x', factor)


if __name__ == '__main__': main()
