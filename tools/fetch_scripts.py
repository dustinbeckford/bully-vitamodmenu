"""Copies the game's original Scripts.img / Scripts.dir out of your own patch.obb.

The menu is added to these two files by build.py. They are Rockstar's, so they are not in this repository:
every player takes them from their own copy of the game.

usage:
  python tools/fetch_scripts.py --vita 192.168.1.50      read patch.obb straight off the Vita (VitaShell FTP, port 1337)
  python tools/fetch_scripts.py --obb path/to/patch.obb   read a copy on this computer
Writes Scripts.img, Scripts.dir and (for tools/view_distance.py) ide.img, ide.dir into original/.
"""
import argparse, ftplib, os, struct, zlib

OBB_DIR = '/ux0:/data/Bully/Android'
WANT = ('BullyOrig/Scripts/Scripts.img', 'BullyOrig/Scripts/Scripts.dir', 'BullyOrig/Objects/ide.img', 'BullyOrig/Objects/ide.dir')


class Local:
    def __init__(self, path): self.f = open(path, 'rb'); self.size = os.path.getsize(path)
    def read(self, off, n): self.f.seek(off); return self.f.read(n)


class Remote:
    def __init__(self, host, port):
        self.host, self.port = host, port
        f = self.conn(); f.cwd(OBB_DIR); listing = []; f.retrlines('LIST', listing.append); f.quit()
        sizes = {l.split(None, 8)[-1]: int(l.split(None, 8)[4]) for l in listing if l[:1] == '-'}
        if 'patch.obb' not in sizes: raise SystemExit('no patch.obb in ux0:data/Bully/Android')
        self.size = sizes['patch.obb']
    def conn(self):
        f = ftplib.FTP(); f.connect(self.host, self.port, timeout=40); f.login(); f.voidcmd('TYPE I'); return f
    def read(self, off, n):
        f = self.conn(); f.cwd(OBB_DIR)
        c = f.transfercmd('RETR patch.obb', off); b = bytearray()
        while len(b) < n:
            x = c.recv(min(262144, n - len(b)))
            if not x: break
            b += x
        c.close(); f.close()
        return bytes(b)


def entries(src):
    tail = src.read(max(0, src.size - 65557), min(src.size, 65557))
    i = tail.rfind(b'PK\5\6')
    assert i >= 0, 'not a zip file'
    n, cs, co = struct.unpack_from('<HII', tail, i + 10)
    cd = src.read(co, cs); p = 0; out = {}
    while cd[p:p + 4] == b'PK\1\2':
        m, = struct.unpack_from('<H', cd, p + 10)
        c, u = struct.unpack_from('<II', cd, p + 20)
        a, b, k = struct.unpack_from('<HHH', cd, p + 28)
        o, = struct.unpack_from('<I', cd, p + 42)
        out[cd[p + 46:p + 46 + a].decode('latin1')] = (m, c, u, o)
        p += 46 + a + b + k
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument('--vita', metavar='IP'); g.add_argument('--obb', metavar='FILE')
    ap.add_argument('--port', type=int, default=1337)
    ap.add_argument('--out', default='original')
    a = ap.parse_args()
    src = Remote(a.vita, a.port) if a.vita else Local(a.obb)
    ents = entries(src)
    os.makedirs(a.out, exist_ok=True)
    for name in WANT:
        assert name in ents, name + ' is not in this patch.obb'
        m, c, u, o = ents[name]
        h = src.read(o, 30); q, r = struct.unpack_from('<HH', h, 26)
        d = src.read(o + 30 + q + r, c)
        d = zlib.decompress(d, -15) if m == 8 else d
        assert len(d) == u, 'short read'
        dest = os.path.join(a.out, os.path.basename(name))
        open(dest, 'wb').write(d)
        print('wrote', dest, len(d), 'bytes')


if __name__ == '__main__':
    main()
