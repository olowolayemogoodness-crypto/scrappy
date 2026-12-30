# Draws the Scrappy logo. Run: python3 make_logo.py  (needs Pillow)
import math, os
from PIL import Image, ImageDraw, ImageFilter

S = 4096                      # draw big, shrink at the end for smooth edges
OUT = os.path.dirname(os.path.abspath(__file__))
ORANGE_A, ORANGE_B = (251, 146, 60), (194, 65, 12)
INK, PAPER, RULE, MARGIN = (41, 37, 36), (255, 253, 248), (147, 197, 253), (252, 165, 165)

def gradient(size):
    g = Image.new('RGB', (size, size))
    px = g.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size)
            px[x, y] = tuple(int(ORANGE_A[i] + (ORANGE_B[i] - ORANGE_A[i]) * t) for i in range(3))
    return g

def rot(p, c, a):
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a))

def stroke(d, pts, w, col):
    for a, b in zip(pts, pts[1:]):
        d.line([a, b], fill=col, width=int(w))
    for p in pts:
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=col)

def cursive(x0, base, width, loops, h, steps=1400):
    # A run of joined cursive loops (like 'elle') sitting on a ruled line.
    rx = width / (2 * math.pi * loops) * 1.35
    pts = []
    for i in range(steps + 1):
        t = i / steps
        k = 2 * math.pi * loops * t
        lift = min(1, t * 12, (1 - t) * 12)          # start and end on the line
        tall = 1.0 if int(loops * t) % 2 == 0 else 0.62  # alternate tall/short letters
        x = x0 + width * t - rx * math.sin(k)
        y = base - h * tall * lift * (1 + math.cos(k)) / 2
        pts.append((x, y))
    return pts

def mark(scale=1.0):
    """The page + handwriting + pencil on a transparent canvas."""
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    c = (S / 2, S / 2)
    a = math.radians(-8)
    pw, ph = S * 0.50 * scale, S * 0.62 * scale
    x0, y0 = c[0] - pw / 2, c[1] - ph / 2
    # soft shadow
    sh = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon([rot(p, c, a) for p in [(x0 + 60, y0 + 90), (x0 + pw + 60, y0 + 90), (x0 + pw + 60, y0 + ph + 90), (x0 + 60, y0 + ph + 90)]], fill=(90, 30, 0, 110))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(70)))
    page = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    pd = ImageDraw.Draw(page)
    pd.rounded_rectangle([x0, y0, x0 + pw, y0 + ph], radius=pw * 0.07, fill=PAPER)
    lh = ph / 7.2
    for i in range(1, 7):
        y = y0 + lh * i + lh * 0.35
        pd.line([(x0 + pw * 0.05, y), (x0 + pw * 0.95, y)], fill=RULE, width=int(S * 0.006))
    pd.line([(x0 + pw * 0.2, y0 + ph * 0.03), (x0 + pw * 0.2, y0 + ph * 0.97)], fill=MARGIN, width=int(S * 0.007))
    w = S * 0.013 * scale
    line = lambda i: y0 + lh * i + lh * 0.35 - w * 0.6
    stroke(pd, cursive(x0 + pw * 0.26, line(2), pw * 0.62, 6, lh * 0.62), w, INK)
    stroke(pd, cursive(x0 + pw * 0.26, line(3), pw * 0.46, 5, lh * 0.62), w, INK)
    stroke(pd, cursive(x0 + pw * 0.26, line(4), pw * 0.24, 3, lh * 0.62), w, (234, 88, 12))
    img.alpha_composite(page.rotate(8, resample=Image.BICUBIC, center=c))
    # pencil, lying across the bottom-right corner
    pc = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(pc)
    L, W = S * 0.46 * scale, S * 0.075 * scale
    cx, cy = c[0] + S * 0.19 * scale, c[1] + S * 0.22 * scale
    body = [(cx - L / 2, cy - W / 2), (cx + L / 2 - W * 1.4, cy - W / 2), (cx + L / 2 - W * 1.4, cy + W / 2), (cx - L / 2, cy + W / 2)]
    d.polygon(body, fill=(250, 204, 21))
    d.rectangle([cx - L / 2, cy - W / 2, cx - L / 2 + W * 0.9, cy + W / 2], fill=(244, 114, 182))
    d.rectangle([cx - L / 2 + W * 0.9, cy - W / 2, cx - L / 2 + W * 1.25, cy + W / 2], fill=(214, 211, 209))
    d.line([(cx - L / 2 + W * 1.25, cy), (cx + L / 2 - W * 1.4, cy)], fill=(234, 179, 8), width=int(W * 0.12))
    tip0 = cx + L / 2 - W * 1.4
    d.polygon([(tip0, cy - W / 2), (cx + L / 2, cy), (tip0, cy + W / 2)], fill=(253, 230, 190))
    d.polygon([(cx + L / 2 - W * 0.45, cy - W * 0.16), (cx + L / 2, cy), (cx + L / 2 - W * 0.45, cy + W * 0.16)], fill=INK)
    img.alpha_composite(pc.rotate(-38, resample=Image.BICUBIC, center=(cx, cy)))
    return img

def save(img, name, size):
    img.resize((size, size), Image.LANCZOS).save(os.path.join(OUT, name))

bg = gradient(512).resize((S, S), Image.BICUBIC).convert('RGBA')

# 1. App icon: full square (Android/iOS round the corners themselves)
icon = bg.copy(); icon.alpha_composite(mark(1.0))
save(icon, 'icon.png', 1024)
# 2. Logo with rounded corners for README / store / in-app
mask = Image.new('L', (S, S), 0); ImageDraw.Draw(mask).rounded_rectangle([0, 0, S, S], radius=S * 0.22, fill=255)
logo = Image.new('RGBA', (S, S), (0, 0, 0, 0)); logo.paste(icon, (0, 0), mask)
save(logo, 'logo.png', 1024)
# 3. Adaptive-icon / splash foreground: mark only, shrunk to the safe zone
save(mark(0.62), 'foreground.png', 1024)
print('ok')
