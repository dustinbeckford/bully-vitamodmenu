"""Installs (or removes) the menu on a PS Vita over VitaShell's FTP server.

usage:
  python tools/install.py --vita 192.168.1.50              install out/Scripts.* and the overlay plugin
  python tools/install.py --vita 192.168.1.50 --uninstall  take both off again

What it changes on the Vita:
  ux0:data/Bully/BullyOrig/Scripts/Scripts.img, Scripts.dir   the patched scripts (loose files win over patch.obb)
  ux0:data/Bully/bmnav.bin, bmmap.bin                         street grid and map picture, if they are in out/
  ux0:data/Bully/BullyOrig/Objects/ide.img, ide.dir           longer view distance, if out/objects/ is there
  ur0:tai/bmoverlay.suprx                                     the overlay plugin that draws the menu
  ur0:tai/config.txt                                          gets a "*BULLY0000" section that loads it for Bully only
Before anything is written, your saves and taiHEN config are copied to backup/ on this computer, and the
config is also kept on the Vita as ur0:tai/config.txt.before_bmoverlay. Reboot the Vita after the first install.
"""
import argparse, ftplib, io, os, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = '/ux0:/data/Bully'
SCRIPTS = DATA + '/BullyOrig/Scripts'
OBJECTS = DATA + '/BullyOrig/Objects'
TAI = '/ur0:/tai'
PLUGIN = 'bmoverlay.suprx'
LINE = 'ur0:tai/' + PLUGIN
SECTION = '*BULLY0000'


class Vita:
    def __init__(self, host, port): self.host, self.port = host, port

    def conn(self):
        for _ in range(5):
            try:
                f = ftplib.FTP(); f.connect(self.host, self.port, timeout=40); f.login(); f.voidcmd('TYPE I'); return f
            except Exception as e:
                print('connect:', repr(e)); time.sleep(5)
        sys.exit('no connection - is VitaShell\'s FTP server on (Select in VitaShell)?')

    def step(self, name, fn):
        for k in range(4):
            f = self.conn()
            try:
                r = fn(f); f.quit(); print(name, 'ok'); return r
            except ftplib.error_perm:
                f.close(); raise
            except Exception as e:
                print(name, 'retry', k, repr(e)); f.close(); time.sleep(4)
        sys.exit('FAILED at ' + name)

    def ls(self, path):
        def go(f):
            f.cwd(path); out = []; f.retrlines('LIST', out.append); return out
        try: return self.step('list ' + path, go)
        except ftplib.error_perm: return None

    def get(self, path, name):
        def go(f):
            b = io.BytesIO(); f.cwd(path); f.retrbinary('RETR ' + name, b.write); return b.getvalue()
        return self.step('read ' + name, go)

    def put(self, path, name, data):
        self.step('write ' + name, lambda f: (f.cwd(path), f.storbinary('STOR ' + name, io.BytesIO(data), 65536)))
        assert self.get(path, name) == data, name + ' did not arrive intact'

    def delete(self, path, name):
        # VitaShell answers DELE with 226 instead of 250, which ftplib treats as an error
        self.step('delete ' + name, lambda f: (f.cwd(path), f.putcmd('DELE ' + name), f.getline()))


def names(listing): return [l.split(None, 8)[-1] for l in (listing or [])]


def backup(v, dest):
    os.makedirs(dest, exist_ok=True)
    for l in v.ls(DATA) or []:
        n = l.split(None, 8)[-1]
        if l[0] == '-' and (n.startswith(('BullyFile', 'FileInfo')) or n == 'settings.ini'):
            open(os.path.join(dest, n), 'wb').write(v.get(DATA, n))
    open(os.path.join(dest, 'config.txt'), 'wb').write(v.get(TAI, 'config.txt'))
    print('backup in', dest)


def without_section(cfg):
    out, skip = [], False
    for line in cfg.split(b'\n'):
        t = line.strip()
        if t.startswith(b'*'): skip = t == SECTION.encode()
        if skip or t == LINE.encode(): continue
        out.append(line)
    nl = b'\r\n' if b'\r\n' in cfg else b'\n'
    return b'\n'.join(out).rstrip(b'\r\n') + nl


def install(v, a):
    for n in ('Scripts.img', 'Scripts.dir'):
        if not os.path.exists(os.path.join(a.out, n)): sys.exit('no %s/%s - run tools/build.py first' % (a.out, n))
    if v.ls(DATA) is None: sys.exit(DATA + ' not found - is the Bully port installed?')
    backup(v, a.backup)
    if v.ls(DATA + '/BullyOrig') is None: v.step('mkdir BullyOrig', lambda f: f.mkd(DATA + '/BullyOrig'))
    if v.ls(SCRIPTS) is None: v.step('mkdir Scripts', lambda f: f.mkd(SCRIPTS))
    for n in ('Scripts.img', 'Scripts.dir'):
        v.put(SCRIPTS, n, open(os.path.join(a.out, n), 'rb').read())
    for n in ('bmnav.bin', 'bmmap.bin'):
        if os.path.exists(os.path.join(a.out, n)): v.put(DATA, n, open(os.path.join(a.out, n), 'rb').read())
        else: print('no out/%s: the map will %s' % (n, 'not be shown' if n == 'bmnav.bin' else 'show the streets only'))
    if os.path.exists(os.path.join(a.out, 'objects', 'ide.img')):
        if v.ls(OBJECTS) is None: v.step('mkdir Objects', lambda f: f.mkd(OBJECTS))
        for n in ('ide.img', 'ide.dir'): v.put(OBJECTS, n, open(os.path.join(a.out, 'objects', n), 'rb').read())
    v.put(TAI, PLUGIN, open(a.plugin, 'rb').read())
    cfg = v.get(TAI, 'config.txt')
    if LINE.encode() in cfg:
        print('config.txt already loads the plugin')
    else:
        if 'config.txt.before_bmoverlay' not in names(v.ls(TAI)):
            v.put(TAI, 'config.txt.before_bmoverlay', cfg)
        nl = b'\r\n' if b'\r\n' in cfg else b'\n'
        v.put(TAI, 'config.txt', cfg.rstrip(b'\r\n') + nl + nl + SECTION.encode() + nl + LINE.encode() + nl)
        print('config.txt: added the', SECTION, 'section - reboot the Vita once')
    print('installed. Start Bully, walk a few steps, then hold D-pad Down.')


def uninstall(v, a):
    backup(v, a.backup)
    have = names(v.ls(SCRIPTS))
    for n in ('Scripts.img', 'Scripts.dir'):
        if n in have: v.delete(SCRIPTS, n)
    if v.ls(SCRIPTS) == []:
        try: v.step('remove folder', lambda f: f.rmd(SCRIPTS))
        except ftplib.error_perm: pass
    for n in ('bmnav.bin', 'bmmap.bin'):
        if n in names(v.ls(DATA)): v.delete(DATA, n)
    if 'ide.img' in names(v.ls(OBJECTS)) and os.path.exists(os.path.join(a.out, 'objects', 'ide.img')):  # only if it came from here
        for n in ('ide.img', 'ide.dir'): v.delete(OBJECTS, n)
    cfg = v.get(TAI, 'config.txt'); new = without_section(cfg)
    if new != cfg: v.put(TAI, 'config.txt', new)
    if PLUGIN in names(v.ls(TAI)): v.delete(TAI, PLUGIN)
    print('removed. Reboot the Vita.')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--vita', metavar='IP', required=True)
    ap.add_argument('--port', type=int, default=1337)
    ap.add_argument('--out', default=os.path.join(ROOT, 'out'))
    ap.add_argument('--plugin', default=os.path.join(ROOT, 'release', PLUGIN))
    ap.add_argument('--backup', default=os.path.join(ROOT, 'backup', time.strftime('%Y-%m-%d_%H%M%S')))
    ap.add_argument('--uninstall', action='store_true')
    a = ap.parse_args()
    v = Vita(a.vita, a.port)
    uninstall(v, a) if a.uninstall else install(v, a)


if __name__ == '__main__':
    main()
