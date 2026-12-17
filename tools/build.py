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

PARTS = ['BModMenu', 'BModStr', 'BModFgt', 'BModUi', 'BModMor', 'BModCar']


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--original', default=os.path.join(ROOT, 'original'))
    ap.add_argument('--out', default=os.path.join(ROOT, 'out'))
    ap.add_argument('--luac', default=os.path.join(ROOT, 'tools', 'vluac.exe'))
    ap.add_argument('--lur-only', action='store_true', help='only compile the scripts into installer/build/')
    a = ap.parse_args()

    tmp = tempfile.mkdtemp()
    menu_dir = os.path.join(ROOT, 'menu')
    # the game takes scripts of less than 100,000 bytes, so there are six: BModMenu imports the others
    def write(name, text): open(os.path.join(tmp, name), 'w', encoding='utf-8', newline='\n').write(text)
    def part(name): return open(os.path.join(menu_dir, name), encoding='utf-8').read()
    def scope(name): return '\ndo\n' + part(name) + '\nend\n'
    write('BModMenu.lua', part('menu.lua').replace('--@foe.lua\n', scope('foe.lua')))
    write('BModStr.lua', part('data.lua') + 'BMDATA = {LANDMARKS, CLOTHES}\n' + part('street.lua') + scope('race.lua') + scope('ninja.lua'))
    write('BModFgt.lua', part('combat.lua'))
    write('BModUi.lua', part('ui.lua') + scope('text.lua') + scope('lock.lua') + scope('fight.lua') + scope('maker.lua'))
    write('BModMor.lua', part('more.lua'))
    write('BModCar.lua', part('garage.lua') + scope('extra.lua') + scope('phone.lua') + scope('tekken.lua') + scope('hud.lua'))

    def comp(p):
        o = os.path.join(tmp, os.path.basename(p) + 'c')
        # run from the file's own folder: the compiler stores the name it is given inside the script
        subprocess.check_call([os.path.abspath(a.luac), os.path.basename(p), o], cwd=os.path.dirname(os.path.abspath(p)))
        return open(o, 'rb').read()
    boot_src = os.path.join(menu_dir, 'boot.lua')
    parts = [(n, comp(os.path.join(tmp, n + '.lua'))) for n in PARTS]
    boot = comp(boot_src)
    sizes = ', '.join('%s %d' % (n, len(b)) for n, b in parts)
    assert max(len(b) for _, b in parts) < 100000, sizes
    if a.lur_only:
        b = os.path.join(ROOT, 'installer', 'build')
        os.makedirs(b, exist_ok=True)
        for n, code in parts: open(os.path.join(b, n + '.lur'), 'wb').write(code)
        open(os.path.join(b, 'boot.lur'), 'wb').write(boot)
        print('compiled into', b, '-', sizes)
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
    for n, code in parts: d += struct.pack('<II', *add(code)) + (n + '.lur').encode().ljust(24, b'\0')

    os.makedirs(a.out, exist_ok=True)
    open(os.path.join(a.out, 'Scripts.dir'), 'wb').write(d)
    open(os.path.join(a.out, 'Scripts.img'), 'wb').write(im)
    print('entries', len(d) // 32, 'image', len(im), '-', sizes, '->', a.out)


if __name__ == '__main__':
    main()
