"""Makes overlay/font.h: the letters of the menu as small grey pictures (four bits a pixel).
usage: python tools/gen_font.py BarlowSemiCondensed-SemiBold.ttf BarlowSemiCondensed-Bold.ttf   (needs Pillow)
The font is Barlow, under the SIL Open Font License: see overlay/Barlow-OFL.txt
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

SIZES = (('F_SMALL', 0, 19), ('F_BODY', 0, 23), ('F_BIG', 1, 40))
out = ['// made by tools/gen_font.py from the font Barlow (SIL Open Font License, see Barlow-OFL.txt)',
       'typedef struct { uint16_t at; int8_t x, y; uint8_t w, h, adv; } Glyph;',
       'typedef struct { const Glyph *g; const uint8_t *px; int height; } Font;']
for name, which, size in SIZES:
    f = ImageFont.truetype(sys.argv[1 + which], size)
    top = f.getbbox('H')[1]
    px, gl = bytearray(), []
    for c in range(32, 127):
        ch = chr(c)
        x0, y0, x1, y1 = f.getbbox(ch)
        w, h = max(0, x1 - x0), max(0, y1 - y0)
        at = len(px)
        if w and h:
            im = Image.new('L', (w, h), 0)
            ImageDraw.Draw(im).text((-x0, -y0), ch, font=f, fill=255)
            p = [v * 15 // 255 for v in im.tobytes()]
            p += [0] * (len(p) & 1)
            px += bytes(p[i] | p[i + 1] << 4 for i in range(0, len(p), 2))
        else:
            w = h = 0
        gl.append('{%d,%d,%d,%d,%d,%d}' % (at, x0, y0 - top, w, h, round(f.getlength(ch))))
    assert len(px) < 65536
    out.append('static const uint8_t %s_px[] = {%s};' % (name, ','.join(map(str, px))))
    out.append('static const Glyph %s_g[] = {%s};' % (name, ','.join(gl)))
    out.append('static const Font %s = {%s_g, %s_px, %d};' % (name, name, name, f.getbbox('H')[3] - top))
    print(name, len(px), 'bytes')
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
open(os.path.join(here, 'overlay', 'font.h'), 'w', newline='\n').write('\n'.join(out) + '\n')
