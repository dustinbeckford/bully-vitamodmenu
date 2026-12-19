"""Makes overlay/icons.h: the pictures on the phone (own drawings) as small grey pictures, four bits a pixel.
usage: python tools/gen_icons.py   (needs Pillow)"""
import math, os
from PIL import Image, ImageChops, ImageDraw
K, N = 8, 32                                             # drawn eight times as large; pixels of a finished icon
S = N * K / 96                                           # the shapes below are on a field of 96 x 96

def mask(*shapes):
    m = Image.new('L', (N * K, N * K), 0)
    d = ImageDraw.Draw(m)
    for s in shapes: s(d)
    return m
def box(x0, y0, x1, y1, r=0): return lambda d: d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], r * S, fill=255)
def ball(x, y, r): return lambda d: d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=255)
def poly(*p): return lambda d: d.polygon([(x * S, y * S) for x, y in p], fill=255)
def line(w, *p):
    def f(d):
        d.line([(x * S, y * S) for x, y in p], fill=255, width=int(w * S))
        for x, y in p: ball(x, y, w / 2)(d)
    return f
def arc(x0, y0, x1, y1, a, b, w): return lambda d: d.arc([x0 * S, y0 * S, x1 * S, y1 * S], a, b, fill=255, width=int(w * S))
def cut(a, b): return ImageChops.subtract(a, b)
def gear(d):
    ball(48, 48, 29)(d)
    for i in range(8):
        c, s = math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)
        poly(*[(48 + c * u - s * v, 48 + s * u + c * v) for u, v in ((24, -9), (41, -6), (41, 6), (24, 9))])(d)
star = [(48 + (40 if i % 2 == 0 else 17) * math.sin(i * math.pi / 5), 51 - (40 if i % 2 == 0 else 17) * math.cos(i * math.pi / 5)) for i in range(10)]
ICONS = [                                                # in the order menu/phone.lua counts them
    ('messages', cut(mask(box(10, 18, 86, 68, 18), poly((24, 60), (24, 86), (50, 66))), mask(*[ball(x, 43, 5.5) for x in (30, 48, 66)]))),
    ('contacts', mask(ball(48, 32, 18), lambda d: d.pieslice([14 * S, 54 * S, 82 * S, 122 * S], 180, 360, fill=255))),
    ('map', cut(mask(ball(48, 36, 26), poly((25, 48), (71, 48), (48, 88))), mask(ball(48, 36, 11)))),
    ('jobs', cut(mask(box(10, 32, 86, 80, 9), box(32, 16, 64, 40, 7)), mask(box(39, 23, 57, 32, 2), box(10, 52, 42, 56), box(54, 52, 86, 56)))),
    ('garage', cut(mask(poly((26, 24), (70, 24), (82, 50), (14, 50)), box(8, 46, 88, 70, 8), box(14, 62, 30, 82, 4), box(66, 62, 82, 82, 4)),
                   mask(poly((31, 31), (65, 31), (72, 46), (24, 46)), ball(22, 58, 5), ball(74, 58, 5)))),
    ('fighting', cut(mask(*[box(x, 20, x + 17, 54, 8) for x in (16, 32, 48, 64)], box(16, 40, 81, 70, 12), box(26, 66, 72, 86, 5)),
                     mask(*[box(x, 26, x + 3, 48) for x in (31, 47, 63)], box(34, 53, 81, 57, 1)))),
    ('camera', ImageChops.add(cut(mask(box(8, 28, 88, 78, 10), poly((32, 30), (38, 16), (58, 16), (64, 30))), mask(ball(48, 53, 18), ball(77, 38, 4))), mask(ball(48, 53, 11)))),
    ('jimmy', mask(poly(*star))),
    ('settings', cut(mask(gear), mask(ball(48, 48, 13)))),
    ('call', mask(arc(14, 30, 82, 98, 200, 340, 15), box(10, 46, 32, 66, 7), box(64, 46, 86, 66, 7))),
    ('back', mask(line(11, (60, 18), (32, 48), (60, 78)))),
]
out = ['// made by tools/gen_icons.py: %s; %d x %d, four bits a pixel' % (', '.join(n for n, _ in ICONS), N, N), '#define ICON_SIZE %d' % N,
       'static const uint8_t ICONS[%d][%d] = {' % (len(ICONS), N * N // 2)]
for n, m in ICONS:
    p = [(v * 15 + 127) // 255 for v in m.resize((N, N), Image.LANCZOS).tobytes()]
    out.append('{' + ','.join(str(p[i] | p[i + 1] << 4) for i in range(0, N * N, 2)) + '},')
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
open(os.path.join(here, 'overlay', 'icons.h'), 'w', newline='\n').write('\n'.join(out) + '\n};\n')
print(len(ICONS), 'icons')
