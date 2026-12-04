"""Draws the Arefni logo (shield + Eye of Horus + Giza pyramids) and writes launcher icons.
Run once locally:  python3 tools/make_logo.py   (needs Pillow). Outputs are committed to the repo."""
import os, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 2048
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def cubic(p0, p1, p2, p3, n=80):
    out = []
    for i in range(n + 1):
        t = i / n; u = 1 - t
        out.append((u**3*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t**3*p3[0],
                    u**3*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t**3*p3[1]))
    return out

def mirror(pts): return [(S - x, y) for x, y in pts]

def stroke_mask(polys, width, closed=False):
    """Smooth thick stroke: stamps round dots along a densely sampled polyline (no jagged joints)."""
    m = Image.new('L', (S, S), 0); d = ImageDraw.Draw(m)
    r = width / 2
    for pts in polys:
        pts = list(pts) + ([pts[0]] if closed else [])
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 2))
            for i in range(n + 1):
                t = i / n; x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return m

def fill_mask(poly):
    m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).polygon(poly, fill=255); return m

def vgrad(c1, c2, y0=0, y1=S):
    g = Image.new('RGBA', (S, S)); px = g.load()
    for y in range(S):
        t = min(1, max(0, (y - y0) / (y1 - y0)))
        col = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))
        for x in range(S): px[x, y] = col
    return g

def paint(base, mask, c1, c2, y0=0, y1=S, alpha=1.0):
    g = vgrad(c1, c2, y0, y1)
    if alpha < 1: mask = mask.point(lambda v: int(v * alpha))
    base.paste(g, (0, 0), mask)

# ---------------- mark (transparent) ----------------
mark = Image.new('RGBA', (S, S), (0, 0, 0, 0))

# shield outline
right = cubic((1024, 240), (1260, 300), (1480, 440), (1648, 440)) + \
        [(1648, 440), (1648, 980)] + cubic((1648, 980), (1648, 1400), (1330, 1660), (1024, 1840))
shield = right + list(reversed(mirror(right)))

# glow behind shield
glow = stroke_mask([shield], 96, closed=True).filter(ImageFilter.GaussianBlur(46))
paint(mark, glow, (59, 130, 246, 255), (29, 78, 216, 255), 240, 1840, 0.75)
# glass fill
paint(mark, fill_mask(shield), (120, 170, 255, 255), (20, 60, 170, 255), 240, 1840, 0.20)
# gradient rim
paint(mark, stroke_mask([shield], 70, closed=True), (170, 210, 255, 255), (40, 100, 255, 255), 240, 1840)
# inner thin rim
inner = [(1024 + (x - 1024) * 0.90, 240 + (y - 240) * 0.92 + 20) for x, y in shield]
paint(mark, stroke_mask([inner], 14, closed=True), (190, 220, 255, 255), (60, 120, 255, 255), 240, 1840, 0.55)

W1, W2 = (235, 244, 255, 255), (130, 185, 255, 255)
# brow
brow = cubic((600, 640), (800, 480), (1250, 470), (1470, 600))
paint(mark, stroke_mask([brow], 52), W1, W2, 450, 700)
# eye (almond)
upper = cubic((610, 1010), (800, 720), (1240, 720), (1440, 1010))
lower = cubic((1440, 1010), (1250, 1190), (800, 1190), (610, 1010))
paint(mark, stroke_mask([upper + lower], 58, closed=True), W1, W2, 760, 1170)
# iris
d = ImageDraw.Draw(mark)
cx, cy = 1030, 985
irism = Image.new('L', (S, S), 0); ImageDraw.Draw(irism).ellipse((cx-158, cy-158, cx+158, cy+158), fill=255)
paint(mark, irism, (255, 214, 110, 255), (232, 160, 50, 255), cy-158, cy+158)
ring = Image.new('L', (S, S), 0); ImageDraw.Draw(ring).ellipse((cx-158, cy-158, cx+158, cy+158), outline=255, width=14)
paint(mark, ring, (255, 236, 170, 255), (255, 200, 90, 255), cy-158, cy+158)
d.ellipse((cx-66, cy-66, cx+66, cy+66), fill=(6, 18, 52, 255))
d.ellipse((cx-40, cy-52, cx-8, cy-22), fill=(255, 255, 255, 235))
# tail from outer corner + teardrop line with curl (Eye of Horus markings)
tail = cubic((1440, 1010), (1530, 1070), (1545, 1210), (1450, 1290))
paint(mark, stroke_mask([tail], 46), W1, W2, 1000, 1300)
d.ellipse((1450-34, 1290-34, 1450+34, 1290+34), fill=(255, 205, 100, 255))
drop = [(1000, 1160), (1000, 1330)] + cubic((1000, 1330), (1000, 1420), (900, 1450), (800, 1400))
paint(mark, stroke_mask([drop], 46), W1, W2, 1150, 1450)
d.ellipse((800-34, 1400-34, 800+34, 1400+34), fill=(255, 205, 100, 255))

# Giza pyramids (Egyptian touch)
def pyramid(cxp, base_y, w, h):
    pts = [(cxp - w/2, base_y), (cxp, base_y - h), (cxp + w/2, base_y)]
    paint(mark, fill_mask(pts), (255, 226, 150, 255), (228, 150, 40, 255), base_y - h, base_y)
    # shaded right face
    face = [(cxp, base_y - h), (cxp + w/2, base_y), (cxp + w*0.06, base_y)]
    paint(mark, fill_mask(face), (200, 120, 30, 255), (160, 90, 20, 255), base_y - h, base_y, 0.55)
pyramid(1024, 1660, 270, 200)
pyramid(800, 1660, 150, 110)
pyramid(1250, 1660, 150, 110)
base = stroke_mask([[(640, 1678), (1408, 1678)]], 16)
paint(mark, base, (255, 214, 120, 255), (232, 160, 50, 255), 1670, 1690, 0.9)

mark1024 = mark.resize((1024, 1024), Image.LANCZOS)

# ---------------- icon with background ----------------
def icon_bg():
    bg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    base = vgrad((10, 26, 64, 255), (1, 2, 8, 255))
    glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow); gd.ellipse((300, 200, 1750, 1650), fill=(40, 100, 255, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(260))
    base = Image.alpha_composite(base, glow)
    m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, S - 1, S - 1), radius=470, fill=255)
    bg.paste(base, (0, 0), m)
    return bg

icon = Image.alpha_composite(icon_bg(), mark)
icon1024 = icon.resize((1024, 1024), Image.LANCZOS)

# ---------------- outputs ----------------
os.makedirs(f'{root}/assets/logo', exist_ok=True)
mark1024.resize((512, 512), Image.LANCZOS).save(f'{root}/assets/logo/logo.png')
icon1024.resize((512, 512), Image.LANCZOS).save(f'{root}/assets/logo/logo_icon.png')
icon1024.save(f'{root}/assets/logo/logo_icon_1024.png')

res = f'{root}/android_overlay/app/src/main/res'
legacy = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
adaptive = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}
for dens, px in legacy.items():
    os.makedirs(f'{res}/mipmap-{dens}', exist_ok=True)
    icon1024.resize((px, px), Image.LANCZOS).save(f'{res}/mipmap-{dens}/ic_launcher.png')
for dens, px in adaptive.items():
    fg = Image.new('RGBA', (px, px), (0, 0, 0, 0))
    inner_px = int(px * 0.62)
    m = mark1024.resize((inner_px, inner_px), Image.LANCZOS)
    fg.paste(m, ((px - inner_px) // 2, (px - inner_px) // 2), m)
    fg.save(f'{res}/mipmap-{dens}/ic_launcher_foreground.png')
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write(
'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''')
os.makedirs(f'{res}/values', exist_ok=True)
open(f'{res}/values/ic_launcher_background.xml', 'w').write(
'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#050B1E</color>
</resources>
''')
print('logo done')
