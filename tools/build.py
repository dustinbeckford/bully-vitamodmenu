"""Adds the menu to the game's Scripts.img / Scripts.dir.

usage: python tools/build.py [--original original] [--out out] [--luac tools/vluac.exe]

original/  the game's own Scripts.img and Scripts.dir (get them with tools/fetch_scripts.py)
out/       the patched pair, ready for tools/install.py

How it works: the game's main script imports SLvesEff once at startup. That entry is pointed at a small boot
script (menu/boot.lua) that runs the original (kept as SLvesOrg) and then launches the menu (BModMenu).
Nothing else in the archive changes.
"""
import argparse, os, struct, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--original', default=os.path.join(ROOT, 'original'))
    ap.add_argument('--out', default=os.path.join(ROOT, 'out'))
    ap.add_argument('--luac', default=os.path.join(ROOT, 'tools', 'vluac.exe'))
    ap.add_argument('--lur-only', action='store_true', help='only compile the scripts into installer/build/')
    a = ap.parse_args()

    tmp = tempfile.mkdtemp()
    full = os.path.join(tmp, 'BModMenu.lua')
    menu_dir = os.path.join(ROOT, 'menu')
    # the game takes scripts of less than 100,000 bytes, so there are three: BModMenu imports BModStr and BModFgt
    def write(name, text): open(os.path.join(tmp, name), 'w', encoding='utf-8', newline='\n').write(text)
    def part(name): return open(os.path.join(menu_dir, name), encoding='utf-8').read()
    write('BModMenu.lua', part('menu.lua'))
    write('BModStr.lua', part('data.lua') + 'BMDATA = {LANDMARKS, CLOTHES}\n' + part('street.lua'))
    write('BModFgt.lua', part('combat.lua'))

    def comp(p):
        o = os.path.join(tmp, os.path.basename(p) + 'c')
        # run from the file's own folder: the compiler stores the name it is given inside the script
        subprocess.check_call([os.path.abspath(a.luac), os.path.basename(p), o], cwd=os.path.dirname(os.path.abspath(p)))
        return open(o, 'rb').read()
    boot_src = os.path.join(menu_dir, 'boot.lua')
    menu, more, fight, boot = comp(full), comp(os.path.join(tmp, 'BModStr.lua')), comp(os.path.join(tmp, 'BModFgt.lua')), comp(boot_src)
    assert max(len(menu), len(more), len(fight)) < 100000, (len(menu), len(more), len(fight))
    if a.lur_only:
        b = os.path.join(ROOT, 'installer', 'build')
        os.makedirs(b, exist_ok=True)
        open(os.path.join(b, 'BModMenu.lur'), 'wb').write(menu)
        open(os.path.join(b, 'BModStr.lur'), 'wb').write(more)
        open(os.path.join(b, 'BModFgt.lur'), 'wb').write(fight)
        open(os.path.join(b, 'boot.lur'), 'wb').write(boot)
        print('compiled into', b)
        return

    d = bytearray(open(os.path.join(a.original, 'Scripts.dir'), 'rb').read())
    im = bytearray(open(os.path.join(a.original, 'Scripts.img'), 'rb').read())
    names = [bytes(d[k + 8:k + 32]).split(b'\0')[0].lower() for k in range(0, len(d), 32)]
    if b'bmodmenu.lur' in names:
        sys.exit('these Scripts files already contain the menu: use the untouched originals')
    assert len(im) % 2048 == 0 and b'slveseff.lur' in names, 'these do not look like the Vita port\'s Scripts files'

    def add(b):
        o = len(im) // 2048
        im.extend(b + b'\0' * (-len(b) % 2048))
        return o, (len(b) + 2047) // 2048
    k = names.index(b'slveseff.lur') * 32
    d += d[k:k + 8] + b'SLvesOrg.lur'.ljust(24, b'\0')   # the original script under a new name
    d[k:k + 8] = struct.pack('<II', *add(boot))           # its old name now starts the menu as well
    d += struct.pack('<II', *add(menu)) + b'BModMenu.lur'.ljust(24, b'\0')
    d += struct.pack('<II', *add(more)) + b'BModStr.lur'.ljust(24, b'\0')
    d += struct.pack('<II', *add(fight)) + b'BModFgt.lur'.ljust(24, b'\0')

    os.makedirs(a.out, exist_ok=True)
    open(os.path.join(a.out, 'Scripts.dir'), 'wb').write(d)
    open(os.path.join(a.out, 'Scripts.img'), 'wb').write(im)
    print('entries', len(d) // 32, 'image', len(im), 'menu', len(menu), '+', len(more), '+', len(fight), '->', a.out)


if __name__ == '__main__':
    main()
