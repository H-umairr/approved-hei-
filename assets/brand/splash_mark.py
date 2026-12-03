"""Renders the native splash mark (run: python3 assets/brand/splash_mark.py assets/brand): a lime disc with a midnight geometric "?".
Geometry is in a 96-unit box and must match SplashMarkPainter in splash_view.dart."""
import math, sys
from PIL import Image, ImageDraw

LIME = (0xD4, 0xFF, 0x3A, 255)
MID = (0x11, 0x11, 0x14, 255)

def mark(px, canvas_px=None, ss=8):
    canvas_px = canvas_px or px
    S = canvas_px * ss
    k = px * ss / 96.0            # units -> supersampled px
    off = (S - px * ss) / 2.0
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    u = lambda x, y: (off + x * k, off + y * k)
    # disc
    d.ellipse([u(0, 0), u(96, 96)], fill=LIME)
    # "?" centre line, stroke width 10 with round caps (union of discs).
    w = 10 * k
    pts = []
    cx, cy, r = 48, 38, 13
    a0, sweep = math.radians(190), math.radians(260)
    n = 600
    for i in range(n + 1):
        a = a0 + sweep * i / n
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    for i in range(101):
        pts.append((48, 51 + 5 * i / 100))
    for (x, y) in pts:
        X, Y = u(x, y)
        d.ellipse([X - w / 2, Y - w / 2, X + w / 2, Y + w / 2], fill=MID)
    X, Y = u(48, 68)
    rr = 6 * k
    d.ellipse([X - rr, Y - rr, X + rr, Y + rr], fill=MID)
    return img.resize((canvas_px, canvas_px), Image.LANCZOS)

out = sys.argv[1]
mark(384).save(f'{out}/splash_mark.png')               # 96 dp at 4x
mark(384, canvas_px=1152).save(f'{out}/splash_mark_android12.png')  # 288 dp icon box at 4x
print('ok')
