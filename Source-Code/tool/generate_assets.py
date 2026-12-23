"""Generate Cookiva's offline dish illustrations, category art and launcher icons.

Run from Source-Code/:
    python tool/generate_assets.py

All artwork is original, procedurally drawn flat-lay illustration created for
Cookiva's curated sample recipe collection. No network access is required.
"""

from __future__ import annotations

import math
import os
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
RECIPE_DIR = ROOT / "assets" / "images" / "recipes"
IMAGE_DIR = ROOT / "assets" / "images"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
WEB_DIR = ROOT / "web"

W, H = 800, 600
S = 2  # supersampling factor
CW, CH = W * S, H * S


# --------------------------------------------------------------------------
# Colour helpers
# --------------------------------------------------------------------------

def hex_rgb(value: str):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def as_rgb(c):
    return hex_rgb(c) if isinstance(c, str) else c


def mix(c1, c2, t):
    c1, c2 = as_rgb(c1), as_rgb(c2)
    return tuple(int(round(a + (b - a) * t)) for a, b in zip(c1, c2))


def shade(c, factor):
    c = as_rgb(c)
    if factor < 0:
        return mix(c, (0, 0, 0), -factor)
    return mix(c, (255, 255, 255), factor)


def rgba(c, a=255):
    c = as_rgb(c)
    return (c[0], c[1], c[2], a)


BACKGROUNDS = {
    "cream": ("#F6E8D5", "#EAD3B8"),
    "terracotta": ("#E9B79C", "#D58E6E"),
    "sage": ("#CFDCC9", "#AEC2A7"),
    "saffron": ("#F7D9A0", "#EDBC6C"),
    "rose": ("#F2CECB", "#DFA6A2"),
    "sand": ("#EFE2CB", "#DCC7A4"),
    "teal": ("#BFD8D4", "#93BDB7"),
    "plum": ("#D9C2D3", "#BE9CB8"),
    "mustard": ("#F1DC9C", "#DDBE66"),
    "cocoa": ("#D9C0A8", "#BD9C80"),
}

# --------------------------------------------------------------------------
# Drawing primitives (coordinates are in final 800x600 space, scaled by S)
# --------------------------------------------------------------------------

def P(x, y):
    return (x * S, y * S)


def add_shadow(base: Image.Image, draw_fn, blur=22, offset=(0, 14), alpha=90):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    draw_fn(d, offset)
    layer = layer.filter(ImageFilter.GaussianBlur(blur * S / 2))
    # scale alpha
    r, g, b, a = layer.split()
    a = a.point(lambda v: int(v * alpha / 255))
    layer = Image.merge("RGBA", (r, g, b, a))
    base.alpha_composite(layer)


def circle(d, cx, cy, r, fill, outline=None, width=0):
    d.ellipse([P(cx - r, cy - r), P(cx + r, cy + r)], fill=fill, outline=outline,
              width=int(width * S))


def ellipse(d, cx, cy, rx, ry, fill, outline=None, width=0):
    d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=fill, outline=outline,
              width=int(width * S))


def rounded(d, x1, y1, x2, y2, radius, fill, outline=None, width=0):
    d.rounded_rectangle([P(x1, y1), P(x2, y2)], radius=radius * S, fill=fill,
                        outline=outline, width=int(width * S))


def poly(d, points, fill, outline=None):
    d.polygon([P(x, y) for x, y in points], fill=fill, outline=outline)


def line(d, points, fill, width):
    d.line([P(x, y) for x, y in points], fill=fill, width=int(width * S), joint="curve")


def rot_ellipse_points(cx, cy, rx, ry, angle_deg, n=28):
    a = math.radians(angle_deg)
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = rx * math.cos(t)
        y = ry * math.sin(t)
        pts.append((cx + x * math.cos(a) - y * math.sin(a),
                    cy + x * math.sin(a) + y * math.cos(a)))
    return pts


def leaf(d, cx, cy, length, width, angle, fill):
    d.polygon([P(x, y) for x, y in rot_ellipse_points(cx, cy, length, width, angle)],
              fill=fill)


def background(base, palette):
    top, bottom = BACKGROUNDS[palette]
    c1, c2 = hex_rgb(top), hex_rgb(bottom)
    d = ImageDraw.Draw(base)
    for y in range(CH):
        t = y / (CH - 1)
        d.line([(0, y), (CW, y)], fill=rgba(mix(c1, c2, t)))
    # soft central glow
    glow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([P(150, 40), P(650, 540)], fill=(255, 248, 235, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(70 * S / 2))
    base.alpha_composite(glow)
    # decorative line-work: corner arcs + scattered dots
    deco = Image.new("RGBA", base.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    accent = shade(c2, -0.28)
    for cx, cy, r in [(40, 560, 150), (760, 60, 170), (740, 560, 95)]:
        dd.arc([P(cx - r, cy - r), P(cx + r, cy + r)], 0, 360,
               fill=rgba(accent, 45), width=int(2 * S))
    for cx, cy, r in [(40, 560, 190), (760, 60, 210)]:
        dd.arc([P(cx - r, cy - r), P(cx + r, cy + r)], 0, 360,
               fill=rgba(accent, 32), width=int(1.5 * S))
    for _ in range(26):
        x, y = random.Random(int(cx) + 7).uniform(0, W), 0
        dd.ellipse([P(x - 3, 8), P(x + 3, 14)], fill=rgba(accent, 50))
    base.alpha_composite(deco)


def plate(base, cx, cy, r, color, rim=None, inner=None):
    rim = rim or shade(color, 0.18)
    inner = inner or shade(color, -0.06)
    add_shadow(base, lambda d, off: d.ellipse(
        [P(cx - r + off[0] * 0.8, cy - r * 0.82 + off[1]), P(cx + r + off[0] * 0.8, cy + r * 0.82 + off[1])],
        fill=(40, 25, 15, 255)), blur=26, offset=(0, 18), alpha=120)
    d = ImageDraw.Draw(base, "RGBA")
    circle(d, cx, cy, r * 1.02, rgba(shade(color, -0.12)))
    circle(d, cx, cy, r, rgba(color))
    circle(d, cx, cy, r * 0.94, rgba(rim))
    circle(d, cx, cy, r * 0.84, rgba(inner))
    # rim highlight
    d.arc([P(cx - r * 0.9, cy - r * 0.9), P(cx + r * 0.9, cy + r * 0.9)], 200, 262,
          fill=rgba((255, 255, 255), 120), width=int(4 * S))


def bowl(base, cx, cy, r, bowl_color, food_color, rim=None):
    rim = rim or shade(bowl_color, 0.2)
    add_shadow(base, lambda d, off: d.ellipse(
        [P(cx - r + off[0], cy - r * 0.85 + off[1]), P(cx + r + off[0], cy + r * 0.85 + off[1])],
        fill=(40, 25, 15, 255)), blur=24, offset=(0, 16), alpha=115)
    d = ImageDraw.Draw(base, "RGBA")
    circle(d, cx, cy, r, rgba(shade(bowl_color, -0.1)))
    circle(d, cx, cy - r * 0.02, r * 0.97, rgba(bowl_color))
    circle(d, cx, cy - r * 0.02, r * 0.88, rgba(rim))
    circle(d, cx, cy, r * 0.8, rgba(food_color))
    d.arc([P(cx - r * 0.85, cy - r * 0.87), P(cx + r * 0.85, cy + r * 0.83)], 195, 260,
          fill=(255, 255, 255, 105), width=int(3.5 * S))


def rice_mound(base, cx, cy, r, color="#FBF4E6", seed=3, grains=True):
    rng = random.Random(seed)
    d = ImageDraw.Draw(base, "RGBA")
    # bumpy blob
    pts = []
    n = 46
    for i in range(n):
        t = 2 * math.pi * i / n
        wobble = 1 + 0.07 * math.sin(5 * t + seed) + 0.04 * math.sin(9 * t + seed * 2)
        pts.append((cx + r * 1.08 * wobble * math.cos(t), cy + r * 0.74 * wobble * math.sin(t)))
    add_shadow(base, lambda dd, off: dd.ellipse(
        [P(cx - r * 0.95 + off[0] * 0.5, cy - r * 0.5 + off[1] * 0.7),
         P(cx + r * 0.95 + off[0] * 0.5, cy + r * 0.62 + off[1] * 0.7)],
        fill=(40, 25, 15, 255)), blur=14, offset=(0, 12), alpha=70)
    d.polygon([P(x, y) for x, y in pts], fill=rgba(hex_rgb(color)))
    d.polygon([P(cx + (x - cx) * 1.0, cy + (y - cy) * 1.0) for x, y in pts],
              outline=rgba(shade(hex_rgb(color), -0.12)), width=int(2 * S))
    if grains:
        c = hex_rgb(color)
        for _ in range(int(r * 1.6)):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 1) ** 0.6
            gx = cx + math.cos(ang) * rad * r * 0.9
            gy = cy + math.sin(ang) * rad * r * 0.55
            tone = shade(c, rng.uniform(-0.16, -0.04))
            leaf(d, gx, gy, rng.uniform(3.2, 5.5), 1.35, rng.uniform(0, 180), rgba(tone, 220))


def rice_grains_pile(d, cx, cy, rx, ry, color, seed=1, count=240):
    rng = random.Random(seed)
    c = hex_rgb(color)
    for _ in range(count):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 1) ** 0.55
        gx = cx + math.cos(ang) * rad * rx
        gy = cy + math.sin(ang) * rad * ry
        tone = shade(c, rng.uniform(-0.18, 0.10))
        leaf(d, gx, gy, rng.uniform(4, 7.5), 1.7, rng.uniform(0, 180), rgba(tone, 235))


def garnish_cilantro(d, cx, cy, spread, count=7, color="#3F7D3B", seed=5):
    rng = random.Random(seed)
    c = hex_rgb(color)
    for _ in range(count):
        x = cx + rng.uniform(-spread, spread)
        y = cy + rng.uniform(-spread * 0.55, spread * 0.55)
        ang = rng.uniform(0, 360)
        leaf(d, x, y, rng.uniform(7, 11), rng.uniform(3.2, 4.6), ang, rgba(shade(c, rng.uniform(-0.1, 0.18))))
    for _ in range(2):
        x = cx + rng.uniform(-spread * 0.5, spread * 0.5)
        y = cy + rng.uniform(-spread * 0.3, spread * 0.3)
        leaf(d, x, y, 2.8, 2.8, 0, rgba(shade(c, 0.25)))


def chili(d, x, y, angle, color="#C8322B"):
    leaf(d, x, y, 16, 4.6, angle, rgba(shade(hex_rgb(color), -0.08)))
    leaf(d, x, y, 10, 2.4, angle, rgba(shade(hex_rgb(color), 0.15)))


def cream_swirl(d, cx, cy, r, color="#FFF6E8", turns=1.6, width=11, start=0.2):
    pts = []
    steps = 90
    for i in range(steps):
        t = i / (steps - 1)
        ang = start * 2 * math.pi + t * turns * 2 * math.pi
        rad = r * (0.12 + 0.88 * t)
        pts.append((cx + rad * math.cos(ang), cy + rad * 0.72 * math.sin(ang)))
    line(d, pts, rgba(hex_rgb(color), 235), width)
    # droplet highlight
    circle(d, cx + r * 0.72, cy - r * 0.38, width * 0.65, rgba(hex_rgb(color), 235))


def chunk(d, x, y, size, color, angle=0, outline=True):
    c = hex_rgb(color)
    pts = rot_ellipse_points(x, y, size, size * 0.72, angle, 10)
    d.polygon([P(px, py) for px, py in pts], fill=rgba(c))
    if outline:
        d.line([P(px, py) for px, py in pts] + [P(*pts[0])],
               fill=rgba(shade(c, -0.22)), width=int(1.6 * S))
    # highlight
    leaf(d, x - size * 0.25, y - size * 0.22, size * 0.32, size * 0.16, 20, rgba(shade(c, 0.25), 190))


def mint_chutney_bowl(base, cx, cy, r):
    bowl(base, cx, cy, r, "#F4EFE4", "#5C8A45", rim="#FFFBF2")
    d = ImageDraw.Draw(base, "RGBA")
    circle(d, cx - r * 0.15, cy - r * 0.1, r * 0.2, rgba((108, 154, 76), 220))
    circle(d, cx + r * 0.18, cy + r * 0.12, r * 0.12, rgba((74, 117, 55), 220))


def coconut_chutney_bowl(base, cx, cy, r):
    bowl(base, cx, cy, r, "#F4EFE4", "#FCFBF4", rim="#FFFBF2")
    d = ImageDraw.Draw(base, "RGBA")
    circle(d, cx, cy, r * 0.74, rgba((250, 248, 238), 255))
    # tempering
    for dx, dy in [(-0.25, -0.1), (0.18, 0.06), (0.0, 0.28)]:
        leaf(d, cx + dx * r, cy + dy * r, 5.5, 2.4, 35, rgba((86, 61, 40), 220))
    leaf(d, cx + r * 0.2, cy - r * 0.25, 8, 3, 150, rgba((58, 112, 52), 240))


def sambar_bowl(base, cx, cy, r):
    bowl(base, cx, cy, r, "#EBD9B9", "#C97B33", rim="#F8EBD2")
    d = ImageDraw.Draw(base, "RGBA")
    rng = random.Random(12)
    for _ in range(9):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.1, 0.62) * r
        chunk(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad * 0.8,
              r * rng.uniform(0.08, 0.14), rng.choice(["#E7C46A", "#D9A152", "#7C9C4E", "#F1DFB8"]), rng.uniform(0, 180))
    garnish_cilantro(d, cx, cy, r * 0.35, 4)


def puri_piece(d, cx, cy, r, color="#E7B25A"):
    c = hex_rgb(color)
    # irregular puffed circle
    pts = []
    rng = random.Random(int(cx + cy))
    for i in range(18):
        t = 2 * math.pi * i / 18
        wob = 1 + 0.06 * math.sin(3 * t + rng.random())
        pts.append((cx + r * wob * math.cos(t), cy + r * 0.9 * wob * math.sin(t)))
    d.polygon([P(x, y) for x, y in pts], fill=rgba(c), outline=rgba(shade(c, -0.25)))
    ellipse(d, cx - r * 0.28, cy - r * 0.3, r * 0.32, r * 0.2, rgba(shade(c, 0.32), 170))
    rng = random.Random(int(cx * 3 + cy))
    for _ in range(5):
        bx = cx + rng.uniform(-0.55, 0.55) * r
        by = cy + rng.uniform(-0.5, 0.5) * r
        ellipse(d, bx, by, r * 0.11, r * 0.07, rgba(shade(c, -0.22), 170))


def roti(d, cx, cy, r, color="#E2B36E", char=True):
    c = hex_rgb(color)
    pts = []
    rng = random.Random(int(cx + cy))
    for i in range(40):
        t = 2 * math.pi * i / 40
        wob = 1 + 0.035 * math.sin(4 * t + rng.random()) + 0.02 * math.sin(7 * t)
        pts.append((cx + r * wob * math.cos(t), cy + r * 0.86 * wob * math.sin(t)))
    d.polygon([P(x, y) for x, y in pts], fill=rgba(c), outline=rgba(shade(c, -0.2)))
    ellipse(d, cx, cy, r * 0.85, r * 0.7, rgba(shade(c, 0.12), 140))
    if char:
        rng = random.Random(int(cx + cy) + 4)
        for _ in range(14):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 0.7) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad * 0.8,
                    r * rng.uniform(0.07, 0.17), r * rng.uniform(0.04, 0.09),
                    rgba(shade(c, -0.34), rng.randint(80, 150)))


def cashew(d, x, y, angle, color="#F0D9A8"):
    leaf(d, x, y, 10, 4.4, angle, rgba(hex_rgb(color)))
    leaf(d, x + 5 * math.cos(math.radians(angle + 40)), y + 5 * math.sin(math.radians(angle + 40)),
         6, 3.2, angle + 40, rgba(shade(hex_rgb(color), -0.12)))


def steam(base, cx, cy, color="#FFFFFF", alpha=80):
    d = ImageDraw.Draw(base, "RGBA")
    for i, dx in enumerate([-38, 0, 36]):
        pts = [(cx + dx + 10 * math.sin(t * math.pi * 1.3 + i), cy - t * 90) for t in [k / 12 for k in range(13)]]
        line(d, pts, rgba(hex_rgb(color), alpha), 4)


# --------------------------------------------------------------------------
# Dish composition templates
# --------------------------------------------------------------------------

def compose_thali_image(base, item_fn, *, plate_color="#F7EFE2", plate_r=255, plate_cx=400, plate_cy=320, side_fn=None):
    plate(base, plate_cx, plate_cy, plate_r, plate_color)
    item_fn(ImageDraw.Draw(base, "RGBA"))
    if side_fn:
        side_fn(ImageDraw.Draw(base, "RGBA"))


def style_dosa(base, cfg):
    plate(base, 400, 320, 255, "#F5EDE0")
    d = ImageDraw.Draw(base, "RGBA")
    # potato masala peeking from rolled dosas
    for i, (x, y, ang) in enumerate([(268, 300, -8), (470, 335, 6)]):
        add_shadow(base, lambda dd, off, x=x, y=y: leaf(dd, x + off[0] * 0.5, y + off[1] * 0.6, 150, 46, ang, (40, 25, 15, 255)), blur=12, offset=(0, 12), alpha=70)
        # dosa body: tapered long cone
        c = hex_rgb("#D9963F")
        pts = rot_ellipse_points(x, y, 158, 40, ang, 36)
        # taper one end
        pts = [(px, py) if idx < 18 else (px + 0.0, py) for idx, (px, py) in enumerate(pts)]
        d.polygon([P(px, py) for px, py in pts], fill=rgba(c), outline=rgba(shade(c, -0.25)))
        # crispy texture
        rng = random.Random(40 + i)
        for _ in range(26):
            gx = x + rng.uniform(-0.8, 0.8) * 140
            gy = y + rng.uniform(-0.7, 0.7) * 30
            tone = shade(c, rng.uniform(-0.25, 0.28))
            ellipse(d, gx, gy, rng.uniform(4, 12), rng.uniform(1.6, 3.6), rgba(tone, 190))
        # filling end
        ellipse(d, x - 130 * math.cos(math.radians(ang)), y - 130 * math.sin(math.radians(ang)), 30, 24, rgba(hex_rgb("#E8C065")))
        ellipse(d, x - 130 * math.cos(math.radians(ang)), y - 130 * math.sin(math.radians(ang)), 19, 15, rgba(hex_rgb("#B57C33")))
        # highlight
        leaf(d, x + 20, y - 16, 100, 5, ang, rgba((255, 230, 170), 90))
    sambar_bowl(base, 562, 402, 70)
    coconut_chutney_bowl(base, 238, 452, 66)
    d = ImageDraw.Draw(base, "RGBA")
    garnish_cilantro(d, 430, 290, 26, 4)
    steam(base, 400, 210)


def style_idli(base, cfg):
    plate(base, 400, 320, 255, "#F5EDE0")
    d = ImageDraw.Draw(base, "RGBA")
    # banana leaf accent
    leaf(d, 400, 330, 190, 120, 0, rgba((106, 143, 84), 235))
    leaf(d, 400, 330, 178, 108, 0, rgba((128, 163, 100), 235))
    line(d, [(240, 330), (560, 330)], rgba((88, 124, 68), 140), 2.5)
    positions = [(315, 250, 78), (455, 275, 82), (370, 380, 80)]
    for i, (cx, cy, r) in enumerate(positions):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, r=r: dd.ellipse([P(cx - r + 4, cy - r * 0.85 + 14), P(cx + r + 4, cy + r * 0.85 + 14)], fill=(40, 25, 15, 255)), blur=14, offset=(0, 10), alpha=70)
        ellipse(d, cx, cy, r, r * 0.84, rgba(hex_rgb("#FDFBF4")), outline=rgba(hex_rgb("#E3D8C4")), width=2.5)
        ellipse(d, cx - r * 0.12, cy - r * 0.16, r * 0.62, r * 0.46, rgba((255, 255, 255), 200))
        rng = random.Random(20 + i)
        for _ in range(15):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.1, 0.62) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad * 0.8, 2.4, 1.6, rgba((226, 214, 192), 150))
        leaf(d, cx + r * 0.3, cy + r * 0.2, 3.4, 2.2, 30, rgba((80, 120, 58), 230))
        leaf(d, cx - r * 0.3, cy + r * 0.25, 3.0, 2.0, 70, rgba((80, 120, 58), 230))
    sambar_bowl(base, 566, 408, 76)
    coconut_chutney_bowl(base, 228, 432, 70)
    steam(base, 400, 205)


def style_poha(base, cfg):
    plate(base, 400, 320, 255, "#F3E9DA")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 328, 190, 112, 0, rgba((112, 146, 86), 230))
    leaf(d, 400, 328, 178, 100, 0, rgba((133, 166, 104), 230))
    # poha mound
    add_shadow(base, lambda dd, off: dd.ellipse([P(300 + 4, 260 + 16), P(520 + 4, 410 + 16)], fill=(40, 25, 15, 255)), blur=16, offset=(0, 10), alpha=70)
    ellipse(d, 405, 330, 128, 94, rgba(hex_rgb("#E8C25D")))
    rng = random.Random(3)
    for _ in range(520):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 1) ** 0.5
        gx = 405 + math.cos(ang) * rad * 122
        gy = 330 + math.sin(ang) * rad * 86
        tone = shade(hex_rgb("#E8C25D"), rng.uniform(-0.2, 0.25))
        leaf(d, gx, gy, rng.uniform(3.4, 6), 1.9, rng.uniform(0, 180), rgba(tone, 235))
    # peanuts
    for _ in range(8):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.05, 0.8)
        leaf(d, 405 + math.cos(ang) * rad * 108, 330 + math.sin(ang) * rad * 72, 8, 5, rng.uniform(0, 180), rgba(hex_rgb("#C98A45")))
    # sev
    for _ in range(16):
        x = 405 + rng.uniform(-100, 100)
        y = 330 + rng.uniform(-62, 62)
        leaf(d, x, y, 9, 1.8, rng.uniform(0, 180), rgba(hex_rgb("#E9B23F"), 220))
    # lemon wedge + cilantro
    poly(d, [(232, 362), (292, 330), (304, 372)], rgba((255, 255, 255), 60))
    leaf(d, 262, 356, 34, 18, -16, rgba(hex_rgb("#F2D048")))
    leaf(d, 262, 356, 27, 12, -16, rgba(hex_rgb("#FAE37A")))
    line(d, [(240, 360), (286, 340)], rgba((255, 250, 220), 220), 2)
    garnish_cilantro(d, 405, 318, 44, 6)
    chili(d, 468, 290, 35)


def style_chole_bhature(base, cfg):
    plate(base, 400, 320, 255, "#F4EBDE")
    d = ImageDraw.Draw(base, "RGBA")
    # bhature (two puffed puris)
    for cx, cy, rx, ry, col in [(285, 285, 120, 92, "#E9B45E"), (300, 405, 108, 82, "#EDBD6C")]:
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, rx=rx, ry=ry: dd.ellipse([P(cx - rx + 4, cy - ry + 14), P(cx + rx + 4, cy + ry + 14)], fill=(40, 25, 15, 255)), blur=14, offset=(0, 10), alpha=70)
        pts = []
        rng = random.Random(cx)
        for i in range(36):
            t = 2 * math.pi * i / 36
            wob = 1 + 0.05 * math.sin(4 * t + 1) + 0.03 * math.sin(7 * t)
            pts.append((cx + rx * wob * math.cos(t), cy + ry * wob * math.sin(t)))
        d.polygon([P(x, y) for x, y in pts], fill=rgba(hex_rgb(col)), outline=rgba(shade(hex_rgb(col), -0.25)))
        ellipse(d, cx - rx * 0.25, cy - ry * 0.3, rx * 0.42, ry * 0.26, rgba(shade(hex_rgb(col), 0.35), 150))
        rng = random.Random(cx + 9)
        for _ in range(18):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.2, 0.85)
            ellipse(d, cx + math.cos(ang) * rad * rx * 0.9, cy + math.sin(ang) * rad * ry * 0.85,
                    rng.uniform(5, 13), rng.uniform(3, 7), rgba(shade(hex_rgb(col), -0.28), rng.randint(70, 140)))
    # chole bowl
    bowl(base, 520, 315, 126, "#F1E4CD", "#8E4B26", rim="#FBF0DC")
    d = ImageDraw.Draw(base, "RGBA")
    rng = random.Random(8)
    for _ in range(26):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 0.72) * 100
        x, y = 520 + math.cos(ang) * rad, 315 + math.sin(ang) * rad * 0.86
        ellipse(d, x, y, rng.uniform(8, 12), rng.uniform(7, 10), rgba(rng.choice([hex_rgb("#D8A75C"), hex_rgb("#C2863F"), hex_rgb("#E6BE7B")])),
                outline=rgba((92, 46, 20), 160))
    # gravy swirl
    line(d, [(470, 290), (500, 270), (548, 278), (566, 314)], rgba((196, 108, 52), 170), 7)
    garnish_cilantro(d, 520, 305, 44, 6)
    # onion rings + lemon
    for r in (24, 15):
        circle(d, 618, 448, r, rgba((0, 0, 0), 0), outline=rgba(hex_rgb("#A56E9A")), width=3.5)
    chili(d, 372, 208, 20)


def style_baati(base, cfg):
    plate(base, 400, 320, 258, "#F2E7D6")
    d = ImageDraw.Draw(base, "RGBA")
    # baati balls
    for i, (cx, cy, r) in enumerate([(292, 300, 72), (380, 392, 64), (268, 420, 58)]):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, r=r: dd.ellipse([P(cx - r + 4, cy - r + 14), P(cx + r + 4, cy + r + 14)], fill=(40, 25, 15, 255)), blur=14, offset=(0, 10), alpha=75)
        circle(d, cx, cy, r, rgba(hex_rgb("#D29A4D")), outline=rgba(hex_rgb("#A56C2B")), width=2.5)
        ellipse(d, cx - r * 0.28, cy - r * 0.3, r * 0.5, r * 0.32, rgba(hex_rgb("#E4B66B"), 170))
        rng = random.Random(i + 30)
        for _ in range(22):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.2, 0.9) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, rng.uniform(3, 9), rng.uniform(2, 4.5), rgba(hex_rgb("#8D5A22"), 150))
        # ghee crack line
        pts = [(cx - r * 0.45 + k * r * 0.22, cy - 6 + 5 * math.sin(k * 1.7 + i)) for k in range(5)]
        line(d, pts, rgba(hex_rgb("#F7D77C"), 220), 5)
    # dal bowl
    bowl(base, 555, 286, 96, "#F1E3C9", "#E0B347", rim="#FBF1DD")
    d = ImageDraw.Draw(base, "RGBA")
    line(d, [(505, 276), (535, 256), (578, 266), (596, 294)], rgba((240, 206, 110), 210), 6)
    garnish_cilantro(d, 555, 280, 32, 5)
    chili(d, 604, 250, -30, "#4C8A3E")
    # churma mound
    add_shadow(base, lambda dd, off: dd.ellipse([P(470, 388), P(600, 492)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 10), alpha=70)
    ellipse(d, 540, 446, 76, 50, rgba(hex_rgb("#C58B4B")), outline=rgba(hex_rgb("#9E6A33")), width=2)
    rng = random.Random(6)
    for _ in range(80):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 1) ** 0.5
        ellipse(d, 540 + math.cos(ang) * rad * 64, 446 + math.sin(ang) * rad * 40, rng.uniform(2.5, 5.5), rng.uniform(2, 4),
                rgba(shade(hex_rgb("#C58B4B"), rng.uniform(-0.22, 0.25))))
    circle(d, 542, 432, 15, rgba(hex_rgb("#F3D27E"), 230))
    ellipse(d, 535, 426, 6, 3.2, rgba((255, 255, 255), 140))


def style_curry(base, cfg):
    """Main curry/stew bowl with optional rice, roti or bread on the side."""
    side = cfg.get("side", "rice")
    bowl_cx, bowl_cy, bowl_r = 392, 315, 196
    # side items first (behind bowl)
    d = ImageDraw.Draw(base, "RGBA")
    if side == "rice":
        plate(base, 625, 400, 112, "#EFE5D4")
        rice_mound(base, 625, 392, 84, seed=cfg.get("seed", 4))
    elif side == "roti":
        plate(base, 628, 402, 116, "#EDE0CC")
        roti(ImageDraw.Draw(base, "RGBA"), 628, 402, 94, cfg.get("roti_color", "#E2B36E"))
    elif side == "naan":
        plate(base, 630, 398, 118, "#EDE0CC")
        roti(ImageDraw.Draw(base, "RGBA"), 632, 405, 96, "#EBC98C")
        d = ImageDraw.Draw(base, "RGBA")
        for k in range(5):
            ellipse(d, 632 + (k - 2) * 30, 380 + (k % 2) * 42, 9, 4, rgba((120, 78, 34), 130))
    bowl(base, bowl_cx, bowl_cy, bowl_r, cfg.get("bowl_color", "#F3E7D3"), cfg["food"], rim=cfg.get("rim", "#FCF2E2"))
    d = ImageDraw.Draw(base, "RGBA")
    food = hex_rgb(cfg["food"])
    rng = random.Random(cfg.get("seed", 1))
    # gravy mottling
    for _ in range(26):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.05, 0.82) * bowl_r * 0.72
        x, y = bowl_cx + math.cos(ang) * rad, bowl_cy + math.sin(ang) * rad * 0.95
        ellipse(d, x, y, rng.uniform(8, 22), rng.uniform(5, 12), rgba(shade(food, rng.uniform(-0.15, 0.12)), 75))
    # chunks
    kind = cfg.get("chunk_kind", "chunks")
    if kind == "paneer":
        for ang, rad in [(0.4, 0.25), (2.2, 0.42), (3.8, 0.3), (5.3, 0.46), (1.3, 0.62), (4.5, 0.62), (2.9, 0.15)]:
            x, y = bowl_cx + math.cos(ang) * rad * bowl_r * 0.8, bowl_cy + math.sin(ang) * rad * bowl_r * 0.76
            sz = 25
            pts = rot_ellipse_points(x, y, sz, sz * 0.8, -12, 4)
            d.polygon([P(px, py) for px, py in pts], fill=rgba(hex_rgb("#FBF3DC")), outline=rgba(hex_rgb("#D8C49A")))
            leaf(d, x - 5, y - 4, sz * 0.5, 4, -12, rgba((255, 255, 255), 130))
    elif kind == "chicken":
        for ang, rad in [(0.2, 0.3), (1.2, 0.5), (2.4, 0.28), (3.3, 0.55), (4.4, 0.32), (5.4, 0.52), (2.9, 0.1)]:
            x, y = bowl_cx + math.cos(ang) * rad * bowl_r * 0.8, bowl_cy + math.sin(ang) * rad * bowl_r * 0.78
            chunk(d, x, y, rng.uniform(28, 36), cfg.get("chunk_color", "#B86A36"), rng.uniform(0, 180))
    elif kind == "fish":
        for ang, rad in [(0.5, 0.34), (2.5, 0.42), (4.2, 0.36), (5.6, 0.16)]:
            x, y = bowl_cx + math.cos(ang) * rad * bowl_r * 0.82, bowl_cy + math.sin(ang) * rad * bowl_r * 0.8
            leaf(d, x, y, 46, 22, rng.uniform(0, 180), rgba(hex_rgb(cfg.get("chunk_color", "#E8D3A8"))))
            leaf(d, x + 6, y - 3, 32, 4, rng.uniform(0, 180), rgba(hex_rgb("#C9813D"), 160))
    elif kind == "veggies":
        for ang, rad in [(0.5, 0.3), (1.9, 0.46), (3.0, 0.25), (4.0, 0.5), (5.2, 0.32), (2.6, 0.62)]:
            x, y = bowl_cx + math.cos(ang) * rad * bowl_r * 0.78, bowl_cy + math.sin(ang) * rad * bowl_r * 0.74
            c = rng.choice(["#E6A94B", "#D9853B", "#7FA351", "#EBD9AD", "#C9583C"])
            chunk(d, x, y, rng.uniform(22, 30), c, rng.uniform(0, 180))
    elif kind == "chickpeas":
        for _ in range(20):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 0.74) * bowl_r * 0.75
            ellipse(d, bowl_cx + math.cos(ang) * rad, bowl_cy + math.sin(ang) * rad,
                    rng.uniform(9, 13), rng.uniform(8, 11), rgba(rng.choice([hex_rgb("#E2B364"), hex_rgb("#C98D45")])),
                    outline=rgba((104, 54, 22), 150))
    # cream swirl / tempering
    if cfg.get("cream"):
        cream_swirl(d, bowl_cx - 6, bowl_cy - 4, bowl_r * 0.6, cfg.get("cream_color", "#FFF6E8"),
                    width=cfg.get("cream_width", 12), turns=cfg.get("turns", 1.5))
    if cfg.get("butter"):
        rounded(d, bowl_cx - 22, bowl_cy - 26, bowl_cx + 22, bowl_cy + 8, 8, rgba(hex_rgb("#F7DA83")), outline=rgba(hex_rgb("#DDBB5E")))
        leaf(d, bowl_cx - 4, bowl_cy - 12, 14, 5, 45, rgba((255, 250, 210), 170))
    # garnish
    if cfg.get("garnish", True):
        garnish_cilantro(d, bowl_cx - 20, bowl_cy - 30, bowl_r * 0.35, 8, seed=cfg.get("seed", 1) + 3)
    if cfg.get("chili", True):
        chili(d, bowl_cx + bowl_r * 0.3, bowl_cy - bowl_r * 0.45, 30)
    if cfg.get("leaf_temper"):
        rng = random.Random(7)
        for _ in range(10):
            x, y = bowl_cx + rng.uniform(-0.5, 0.5) * bowl_r, bowl_cy - rng.uniform(-0.3, 0.38) * bowl_r
            leaf(d, x, y, 12, 4.2, rng.uniform(0, 180), rgba(hex_rgb("#3E6B33")))
    steam(base, bowl_cx, bowl_cy - bowl_r - 14, alpha=70)


def style_ricebowl(base, cfg):
    """Bowl of rice dish (bisi bele bath / pongal / rasam rice) with accompaniments."""
    bowl(base, 392, 315, 198, cfg.get("bowl_color", "#F3E7D3"), cfg["food"], rim="#FCF2E2")
    d = ImageDraw.Draw(base, "RGBA")
    food = hex_rgb(cfg["food"])
    rng = random.Random(cfg.get("seed", 2))
    # rice grain texture
    for _ in range(260):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 1) ** 0.55 * 148
        gx, gy = 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad
        leaf(d, gx, gy, rng.uniform(4, 7), 1.8, rng.uniform(0, 180), rgba(shade(food, rng.uniform(-0.2, 0.22)), 190))
    for _ in range(cfg.get("chunks", 12)):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 0.74) * 140
        c = rng.choice(cfg.get("chunk_colors", ["#E9A63F", "#D26A35", "#5E8C43", "#F2DCA4"]))
        chunk(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, rng.uniform(13, 21), c, rng.uniform(0, 180))
    if cfg.get("cashews", True):
        for _ in range(6):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 0.62) * 140
            cashew(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, rng.uniform(0, 180))
    if cfg.get("ghee"):
        cream_swirl(d, 386, 310, 96, "#F8DF9A", width=10, turns=1.2)
    if cfg.get("pepper"):
        for _ in range(16):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.15, 0.8) * 140
            circle(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, rng.uniform(2.5, 4), rgba((38, 30, 26)))
    if cfg.get("leaf_temper", True):
        for _ in range(8):
            x, y = 392 + rng.uniform(-0.55, 0.55) * 140, 315 + rng.uniform(-0.55, 0.55) * 140
            leaf(d, x, y, 13, 4.4, rng.uniform(0, 180), rgba(hex_rgb("#3E6B33")))
    garnish_cilantro(d, 380, 300, 34, 5, seed=cfg.get("seed", 2))
    # side
    side = cfg.get("side", "papad")
    if side == "papad":
        plate(base, 612, 410, 102, "#EFE4D2")
        roti(ImageDraw.Draw(base, "RGBA"), 612, 406, 84, "#EDC26E", char=False)
        d = ImageDraw.Draw(base, "RGBA")
        for _ in range(18):
            rng2 = random.Random(77)
            ang = rng2.uniform(0, 2 * math.pi)
            rad = rng2.uniform(0, 0.7) * 80
            ellipse(d, 612 + math.cos(ang) * rad, 406 + math.sin(ang) * rad * 0.85, 5, 3.5, rgba((120, 76, 32), 130))
    elif side == "rasam":
        bowl(base, 612, 404, 92, "#EFE0C8", "#B94A2E", rim="#FBF0DC")
        d = ImageDraw.Draw(base, "RGBA")
        rng = random.Random(19)
        for _ in range(8):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 0.55) * 64
            leaf(d, 612 + math.cos(ang) * rad, 404 + math.sin(ang) * rad, 8, 3, rng.uniform(0, 180), rgba((78, 104, 50)))
            circle(d, 612 + rng.uniform(-40, 40), 404 + rng.uniform(-34, 34), 2.5, rgba((60, 30, 20)))
    if cfg.get("extra") == "appam":
        # appams at lower-left
        for cx, cy in [(245, 418)]:
            plate(base, cx, cy, 104, "#EFE4D2")
            d = ImageDraw.Draw(base, "RGBA")
            for rr, cc in [(82, "#FBF2DC"), (68, "#F3DDA9"), (40, "#FBF4E2")]:
                circle(d, cx, cy, rr, rgba(hex_rgb(cc)))
            rng = random.Random(3)
            for _ in range(22):
                ang = rng.uniform(0, 2 * math.pi)
                rad = rng.uniform(0.3, 0.9) * 74
                circle(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, 3, rgba(hex_rgb("#C99A57"), 180))
            ellipse(d, cx - 8, cy - 4, 34, 26, rgba((255, 251, 240), 220))
    steam(base, 392, 150, alpha=70)


def style_dhokla(base, cfg):
    plate(base, 400, 320, 255, "#F4EBDE")
    d = ImageDraw.Draw(base, "RGBA")
    # banana leaf
    leaf(d, 400, 326, 185, 110, 0, rgba((104, 143, 82), 235))
    leaf(d, 400, 326, 172, 98, 0, rgba((127, 163, 100), 235))
    # dhokla pieces arranged
    pieces = [(330, 270, -4), (432, 288, 5), (352, 356, -2), (456, 368, -6)]
    for cx, cy, ang in pieces:
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 48 + 2, cy - 34 + 12), P(cx + 48 + 2, cy + 34 + 12)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 9), alpha=70)
        # cube: top and side faces via slight offset
        leaf(d, cx, cy + 10, 50, 31, ang - 4, rgba(hex_rgb("#D9A52E")))
        leaf(d, cx, cy, 52, 34, ang, rgba(hex_rgb("#F3D45E")))
        leaf(d, cx, cy - 2, 42, 25, ang, rgba(hex_rgb("#F9E38C")))
        rng = random.Random(int(cx))
        for _ in range(24):
            gx = cx + rng.uniform(-0.7, 0.7) * 44
            gy = cy + rng.uniform(-0.6, 0.6) * 26
            circle(d, gx, gy, rng.uniform(1.2, 2.4), rgba(hex_rgb("#CFA437"), 190))
    # sev + cilantro on top
    rng = random.Random(5)
    for _ in range(40):
        x, y = 392 + rng.uniform(-110, 110), 316 + rng.uniform(-62, 66)
        leaf(d, x, y, 8, 1.6, rng.uniform(0, 180), rgba(hex_rgb("#EDB93F"), 230))
    garnish_cilantro(d, 390, 308, 46, 7)
    green_chili(d, 470, 250, -25, "#5F9440")
    mint_chutney_bowl(base, 240, 438, 66)


def green_chili(d, x, y, angle, color="#4F8B3A"):
    leaf(d, x, y, 19, 5, angle, rgba(shade(hex_rgb(color), -0.12)))
    leaf(d, x, y, 13, 2.6, angle, rgba(shade(hex_rgb(color), 0.22)))


def style_vadai(base, cfg):
    plate(base, 400, 320, 255, "#F3E9DA")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 326, 185, 108, 0, rgba((112, 146, 86), 235))
    leaf(d, 400, 326, 172, 96, 0, rgba((134, 166, 106), 235))
    for cx, cy, r in [(310, 272, 66), (438, 318, 70), (328, 396, 62)]:
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, r=r: dd.ellipse([P(cx - r + 3, cy - r + 14), P(cx + r + 3, cy + r + 14)], fill=(40, 25, 15, 255)), blur=14, offset=(0, 9), alpha=70)
        circle(d, cx, cy, r, rgba(hex_rgb("#C6872F")), outline=rgba(hex_rgb("#9B6421")), width=2.5)
        circle(d, cx, cy, r * 0.3, rgba(hex_rgb("#F2E3C4")))
        circle(d, cx, cy, r * 0.3, (0, 0, 0, 0), outline=rgba(hex_rgb("#A56B27")), width=3)
        rng = random.Random(int(cx + cy))
        for _ in range(40):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.36, 0.92) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, rng.uniform(2.5, 5), rng.uniform(1.6, 3.2),
                    rgba(shade(hex_rgb("#C6872F"), rng.uniform(-0.25, 0.3)), 200))
    sambar_bowl(base, 592, 396, 72)
    coconut_chutney_bowl(base, 208, 420, 64)
    steam(base, 400, 200)


def style_panipuri(base, cfg):
    plate(base, 400, 320, 255, "#F3E9DD")
    d = ImageDraw.Draw(base, "RGBA")
    # pani bowl
    bowl(base, 558, 400, 96, "#F1E5CF", "#6E9B4C", rim="#FBF1DE")
    d = ImageDraw.Draw(base, "RGBA")
    circle(d, 540, 386, 30, rgba(hex_rgb("#84AE5E"), 200))
    garnish_cilantro(d, 558, 394, 40, 6)
    # puris
    rng = random.Random(11)
    centers = [(292, 300), (388, 258), (338, 376), (440, 352), (235, 392)]
    for i, (cx, cy) in enumerate(centers):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 50 + 2, cy - 44 + 12), P(cx + 52 + 2, cy + 48 + 12)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 9), alpha=65)
        # hollow puri shell
        ellipse(d, cx, cy + 6, 54, 46, rgba(hex_rgb("#D8A34B")), outline=rgba(hex_rgb("#B47D2C")), width=2.2)
        ellipse(d, cx, cy, 54, 46, rgba(hex_rgb("#EBC172")), outline=rgba(hex_rgb("#C28D3C")), width=2.2)
        ellipse(d, cx - 8, cy - 10, 34, 22, rgba(hex_rgb("#F8DFA2"), 180))
        # opening with filling
        ellipse(d, cx, cy - 6, 30, 20, rgba(hex_rgb("#B98736")))
        ellipse(d, cx, cy - 4, 26, 16, rgba(hex_rgb("#6D8F3F")))
        for _ in range(9):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0, 0.6)
            ellipse(d, cx + math.cos(ang) * rad * 30, cy - 4 + math.sin(ang) * rad * 20, 2.6, 2, rgba(hex_rgb("#E7BF57")))
        ellipse(d, cx - 4, cy - 6, 12, 8, rgba(hex_rgb("#4E3A28"), 200))
        rng2 = random.Random(i + 4)
        for _ in range(5):
            ang = rng2.uniform(0, 2 * math.pi)
            ellipse(d, cx + math.cos(ang) * 42, cy + 12 + math.sin(ang) * 30, 4, 2.4, rgba(hex_rgb("#D6A24A"), 180))
    # sev sprinkle
    for _ in range(34):
        x, y = 360 + rng.uniform(-150, 150), 330 + rng.uniform(-90, 90)
        leaf(d, x, y, 8, 1.6, rng.uniform(0, 180), rgba(hex_rgb("#EDB93F"), 220))
    garnish_cilantro(d, 360, 300, 60, 6)


def style_samosa(base, cfg):
    plate(base, 400, 320, 255, "#F3E9DC")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 330, 190, 112, 0, rgba((116, 148, 92), 160))
    # samosas
    for cx, cy, sc, rot, col in [(310, 280, 1.0, -12, "#DDA044"), (430, 330, 1.12, 8, "#D9973C"), (322, 398, 0.94, -4, "#D39237")]:
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 72 + 4, cy - 54 + 16), P(cx + 76 + 4, cy + 60 + 16)], fill=(40, 25, 15, 255)), blur=14, offset=(0, 10), alpha=75)
        # triangle with curved bottom
        base_pts = [(-70, 48), (0, -66), (72, 46), (36, 62), (0, 52), (-36, 62)]
        ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        pts = [(cx + (x * ca - y * sa) * sc, cy + (x * sa + y * ca) * sc) for x, y in base_pts]
        d.polygon([P(x, y) for x, y in pts], fill=rgba(hex_rgb(col)), outline=rgba(shade(hex_rgb(col), -0.32)))
        # seam ridge
        line(d, [pts[0], pts[1]], rgba(shade(hex_rgb(col), 0.25)), 4)
        line(d, [pts[1], pts[2]], rgba(shade(hex_rgb(col), 0.22)), 4)
        rng = random.Random(int(cx))
        for _ in range(10):
            t = rng.uniform(0.15, 0.75)
            sx = cx + rng.uniform(-50, 50) * sc
            sy = cy + rng.uniform(-30, 45) * sc
            ellipse(d, sx, sy, rng.uniform(5, 12), rng.uniform(3, 6), rgba(shade(hex_rgb(col), -0.25), 120))
        leaf(d, cx - 15 * sc, cy - 18 * sc, 28 * sc, 7 * sc, -50 + rot, rgba(shade(hex_rgb(col), 0.35), 130))
    mint_chutney_bowl(base, 572, 436, 70)
    garnish_cilantro(d, 382, 244, 30, 5)


def style_sweets(base, cfg):
    """Bowl of round sweets in syrup (gulab jamun / rasgulla)."""
    cfg = dict(cfg)
    cfg["chunk_kind"] = "none"
    cfg["garnish"] = False
    cfg["chili"] = False
    cfg["cream"] = False
    bowl(base, 392, 315, 200, cfg.get("bowl_color", "#F3E7D3"), cfg["food"], rim=cfg.get("rim", "#FCF2E2"))
    d = ImageDraw.Draw(base, "RGBA")
    ball_color = hex_rgb(cfg["ball"])
    balls = cfg.get("balls", [(305, 300, 62), (455, 292, 60), (382, 378, 64), (490, 386, 52), (292, 396, 50)])
    for i, (cx, cy, r) in enumerate(balls):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, r=r: dd.ellipse([P(cx - r + 2, cy - r + 10), P(cx + r + 2, cy + r + 10)], fill=(40, 25, 15, 255)), blur=10, offset=(0, 7), alpha=70)
        circle(d, cx, cy, r, rgba(ball_color), outline=rgba(shade(ball_color, -0.25)), width=2)
        ellipse(d, cx - r * 0.28, cy - r * 0.32, r * 0.42, r * 0.26, rgba(shade(ball_color, 0.32), 150))
        circle(d, cx - r * 0.32, cy - r * 0.36, r * 0.1, rgba((255, 255, 255), 170))
        rng = random.Random(i + 7)
        for _ in range(12):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.3, 0.85) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, rng.uniform(3, 7), rng.uniform(2, 4), rgba(shade(ball_color, rng.uniform(-0.2, 0.15)), 110))
    # syrup sheen + garnish
    rng = random.Random(3)
    for _ in range(8):
        x, y = 392 + rng.uniform(-110, 110), 330 + rng.uniform(-70, 80)
        circle(d, x, y, rng.uniform(3, 6), rgba(shade(hex_rgb(cfg["food"]), 0.35), 160))
    if cfg.get("garnish_kind") == "pistachio":
        for _ in range(16):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.1, 0.75) * 120
            leaf(d, 392 + math.cos(ang) * rad, 322 + math.sin(ang) * rad * 0.85, 8, 2.8, rng.uniform(0, 180), rgba(rng.choice([hex_rgb("#7FA64C"), hex_rgb("#9DC06A"), hex_rgb("#F2D886")])))
    elif cfg.get("garnish_kind") == "saffron":
        for _ in range(10):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.1, 0.7) * 120
            leaf(d, 392 + math.cos(ang) * rad, 322 + math.sin(ang) * rad * 0.85, 6, 1.5, rng.uniform(0, 180), rgba(hex_rgb("#D9642B")))


def style_barfi(base, cfg):
    plate(base, 400, 320, 255, "#F3E9DB")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 326, 185, 108, 0, rgba((116, 148, 92), 200))
    pieces = [(318, 268, -6), (436, 280, 5), (346, 356, 4), (462, 372, -5)]
    for i, (cx, cy, ang) in enumerate(pieces):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 58 + 3, cy - 40 + 14), P(cx + 58 + 3, cy + 40 + 14)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 9), alpha=70)
        leaf(d, cx, cy + 11, 60, 38, ang, rgba(hex_rgb("#D9B23C")))
        leaf(d, cx, cy, 61, 40, ang, rgba(hex_rgb("#F2D264")))
        leaf(d, cx, cy - 2, 50, 30, ang, rgba(hex_rgb("#F9E28B")))
        rng = random.Random(i + 5)
        for _ in range(14):
            gx = cx + rng.uniform(-0.7, 0.7) * 48
            gy = cy + rng.uniform(-0.5, 0.6) * 28
            ellipse(d, gx, gy, rng.uniform(2, 4), rng.uniform(1.5, 2.6), rgba(rng.choice([hex_rgb("#7FA64C"), hex_rgb("#E7C157")]), 200))
    garnish_cilantro(d, 392, 318, 44, 5)


def style_dessert(base, cfg):
    """Creamy payasam / kheer bowl."""
    bowl(base, 392, 315, 200, cfg.get("bowl_color", "#F3E7D3"), cfg["food"], rim="#FCF2E2")
    d = ImageDraw.Draw(base, "RGBA")
    rng = random.Random(9)
    food = hex_rgb(cfg["food"])
    for _ in range(70):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 0.86) * 145
        gx, gy = 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad
        ang2 = rng.uniform(0, 180)
        leaf(d, gx, gy, rng.uniform(10, 20), 2.4, ang2, rgba(shade(food, rng.uniform(-0.16, 0.22)), 180))
    for _ in range(7):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.2, 0.75) * 140
        cashew(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, rng.uniform(0, 180))
    for _ in range(6):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.2, 0.75) * 140
        ellipse(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, 9, 6, rgba(hex_rgb("#6E3A2A")), outline=rgba(hex_rgb("#4A2418")))
    for _ in range(14):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0.1, 0.75) * 140
        leaf(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, 6, 1.6, rng.uniform(0, 180), rgba(hex_rgb("#D9642B")))
    if cfg.get("garnish", True):
        for _ in range(8):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.1, 0.7) * 130
            leaf(d, 392 + math.cos(ang) * rad, 315 + math.sin(ang) * rad, 9, 3, rng.uniform(0, 180), rgba(rng.choice([hex_rgb("#7FA64C"), hex_rgb("#9DC06A")])))
    if cfg.get("side") == "laddoo":
        plate(base, 622, 406, 106, "#EFE4D2")
        for cx, cy, r in [(600, 396, 40), (648, 420, 34)]:
            circle(d, cx, cy, r, rgba(hex_rgb("#E3B24E")), outline=rgba(hex_rgb("#C08F33")), width=2)
            rng2 = random.Random(int(cx))
            for _ in range(24):
                ang = rng2.uniform(0, 2 * math.pi)
                rad = rng2.uniform(0, 0.85) * r
                ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, 3, 1.8, rgba(hex_rgb("#C59036"), 190))
            for _ in range(3):
                ellipse(d, cx + rng2.uniform(-0.4, 0.4) * r, cy + rng2.uniform(-0.4, 0.4) * r, 3.2, 2.4, rgba(hex_rgb("#7FA64C")))
    steam(base, 392, 148, alpha=55)


def style_modak(base, cfg):
    plate(base, 400, 320, 255, "#F3EADD")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 328, 190, 110, 0, rgba((112, 146, 86), 235))
    leaf(d, 400, 328, 178, 98, 0, rgba((134, 166, 106), 235))
    for i, (cx, cy, sc) in enumerate([(310, 340, 1.0), (432, 350, 1.07), (374, 268, 0.96)]):
        # modak: pleated teardrop
        body = []
        for k in range(40):
            t = 2 * math.pi * k / 40
            # teardrop-ish blob
            x = 62 * math.sin(t) * (0.62 + 0.38 * math.cos(t / 2) ** 2)
            y = -58 * math.cos(t) + 26 * math.sin(t) ** 2 * 0.42
            body.append((cx + x * sc, cy + y * sc))
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 58 + 3, cy - 42 + 14), P(cx + 58 + 3, cy + 56 + 14)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 9), alpha=70)
        d.polygon([P(x, y) for x, y in body], fill=rgba(hex_rgb("#F3E4C2")), outline=rgba(hex_rgb("#D4BE92")))
        # pleats fanning from the tip
        tip = (cx, cy - 58 * sc)
        for k in range(7):
            fx = cx + math.sin(math.radians(-54 + k * 18)) * 60 * sc
            fy = cy + 18 * sc + abs(k - 3) * 2.5 * sc
            pts = [tip, (cx + (k - 3) * 17 * sc, cy - 30 * sc), (fx, fy)]
            line(d, pts, rgba(hex_rgb("#D6C096"), 190), 2.2)
        # base fold + filling peek
        ellipse(d, cx, cy + 24 * sc, 42 * sc, 13 * sc, rgba(hex_rgb("#EAD9B4")))
        ellipse(d, cx - 12 * sc, cy - 10 * sc, 24 * sc, 16 * sc, rgba((255, 250, 236), 160))
        # ghee sheen
        leaf(d, cx - 24 * sc, cy - 20 * sc, 18 * sc, 5 * sc, -55, rgba((255, 250, 230), 170))
        # pistachio on top
        for _ in range(3):
            leaf(d, cx + random.Random(i + 10).uniform(-26, 26) * sc, cy + 4 * sc, 7, 2.6, 20, rgba(hex_rgb("#7FA64C")))
    steam(base, 400, 200, alpha=65)


def style_gujiya(base, cfg):
    plate(base, 400, 320, 255, "#F3EADD")
    d = ImageDraw.Draw(base, "RGBA")
    leaf(d, 400, 328, 190, 108, 0, rgba((112, 146, 86), 200))
    for i, (cx, cy, ang, sc) in enumerate([(305, 292, -18, 1.0), (430, 290, 12, 1.08), (356, 398, 8, 1.0), (478, 402, -12, 0.92)]):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy: dd.ellipse([P(cx - 78 + 4, cy - 42 + 16), P(cx + 78 + 4, cy + 54 + 16)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 10), alpha=75)
        # crescent / half moon
        ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        outer = []
        for k in range(25):
            t = math.pi * k / 24
            outer.append((cx + (78 * math.cos(t)) * sc * ca - (44 * math.sin(t)) * sc * sa,
                          cy + (78 * math.cos(t)) * sc * sa + (44 * math.sin(t)) * sc * ca))
        inner = []
        for k in range(25):
            t = math.pi * k / 24
            inner.append((cx + (70 * math.cos(t)) * sc * ca - (-20 * math.sin(t)) * sc * sa,
                          cy + (70 * math.cos(t)) * sc * sa + (-20 * math.sin(t)) * sc * ca))
        pts = outer + inner
        d.polygon([P(x, y) for x, y in pts], fill=rgba(hex_rgb("#E0A94B")), outline=rgba(hex_rgb("#B27D2D")))
        # crimped edge
        for k in range(1, 24, 2):
            p = outer[k]
            ellipse(d, p[0], p[1], 5, 4, rgba(hex_rgb("#F2CE86")))
        # sheen
        leaf(d, cx - 20 * sc, cy - 12 * sc, 36 * sc, 12 * sc, ang - 4, rgba(hex_rgb("#F5D792"), 160))
        rng = random.Random(i + 2)
        for _ in range(8):
            ellipse(d, cx + rng.uniform(-45, 45) * sc, cy + rng.uniform(-15, 20) * sc, 5, 3.4, rgba(hex_rgb("#F8F0E0"), 170))
    # powdered sugar dust
    rng = random.Random(3)
    for _ in range(34):
        x, y = 390 + rng.uniform(-150, 150), 340 + rng.uniform(-100, 90)
        circle(d, x, y, rng.uniform(1.2, 2.6), rgba((255, 255, 255), 190))
    # pistachio
    for _ in range(8):
        leaf(d, 390 + rng.uniform(-80, 80), 340 + rng.uniform(-40, 50), 7, 2.5, rng.uniform(0, 180), rgba(hex_rgb("#7FA64C")))


def style_litti(base, cfg):
    plate(base, 400, 320, 255, "#F2E7D5")
    d = ImageDraw.Draw(base, "RGBA")
    # litti balls (roasted wheat)
    for i, (cx, cy, r) in enumerate([(288, 282, 70), (382, 262, 64), (318, 390, 66)]):
        add_shadow(base, lambda dd, off, cx=cx, cy=cy, r=r: dd.ellipse([P(cx - r + 4, cy - r + 14), P(cx + r + 4, cy + r + 14)], fill=(40, 25, 15, 255)), blur=12, offset=(0, 10), alpha=75)
        circle(d, cx, cy, r, rgba(hex_rgb("#B77D42")), outline=rgba(hex_rgb("#8C5A2B")), width=2.5)
        ellipse(d, cx - r * 0.25, cy - r * 0.26, r * 0.48, r * 0.32, rgba(hex_rgb("#CF9A5C"), 160))
        rng = random.Random(i + 4)
        for _ in range(26):
            ang = rng.uniform(0, 2 * math.pi)
            rad = rng.uniform(0.2, 0.9) * r
            ellipse(d, cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, rng.uniform(3, 8), rng.uniform(2, 4.5), rgba(hex_rgb("#6F4520"), 160))
        # crack with ghee / sattu
        line(d, [(cx - r * 0.4, cy + 4), (cx - 4, cy - 4), (cx + r * 0.35, cy + 8)], rgba(hex_rgb("#E7BC4E"), 230), 5)
    # chokha bowl
    bowl(base, 556, 352, 124, "#F1E4CD", "#C06A3A", rim="#FBF0DC")
    d = ImageDraw.Draw(base, "RGBA")
    rng = random.Random(15)
    for _ in range(24):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 0.74) * 98
        ellipse(d, 556 + math.cos(ang) * rad, 352 + math.sin(ang) * rad * 0.86, rng.uniform(9, 18), rng.uniform(6, 11),
                rgba(rng.choice([hex_rgb("#D98C4A"), hex_rgb("#B95B32"), hex_rgb("#E3AE6C"), hex_rgb("#8C9A4E")]), 200))
    garnish_cilantro(d, 556, 342, 42, 6)
    green_chili(d, 560, 280, 20, "#4F8B3A")
    # lemon wedge
    leaf(d, 616, 444, 28, 15, 25, rgba(hex_rgb("#F0CE4A")))
    leaf(d, 616, 444, 21, 10, 25, rgba(hex_rgb("#F8E27C")))


def style_saag(base, cfg):
    """Saag bowl with white butter + stack of makki roti."""
    # roti stack
    plate(base, 588, 366, 150, "#EFE3D0")
    d = ImageDraw.Draw(base, "RGBA")
    for k in range(3):
        roti(d, 588 + k * 3, 394 - k * 22, 96, ["#E6AE4C", "#EBB95C", "#F0C46C"][k], char=True)
    # saag bowl
    bowl(base, 330, 318, 192, "#F2E6D2", "#4F7A3A", rim="#FBF1E0")
    d = ImageDraw.Draw(base, "RGBA")
    rng = random.Random(18)
    food = hex_rgb("#4F7A3A")
    for _ in range(40):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 0.8) * 145
        ellipse(d, 330 + math.cos(ang) * rad, 318 + math.sin(ang) * rad, rng.uniform(8, 20), rng.uniform(5, 11), rgba(shade(food, rng.uniform(-0.2, 0.15)), 100))
    # white butter cube
    rounded(d, 304, 282, 356, 318, 8, rgba(hex_rgb("#FBF3D9")), outline=rgba(hex_rgb("#E6D8AE")))
    leaf(d, 318, 294, 16, 5, 45, rgba((255, 255, 255), 170))
    # ginger juliennes
    for _ in range(7):
        leaf(d, 330 + rng.uniform(-80, 80), 318 + rng.uniform(-70, 74), 12, 3, rng.uniform(0, 180), rgba(hex_rgb("#EBD99D")))
    chili(d, 384, 238, 30)
    steam(base, 330, 152, alpha=70)


def style_sweets_plate(base, cfg):
    """Assorted sweets on a plate (not used by default)."""
    style_barfi(base, cfg)


STYLE_BUILDERS = {
    "dosa": style_dosa,
    "idli": style_idli,
    "poha": style_poha,
    "chole": style_chole_bhature,
    "baati": style_baati,
    "curry": style_curry,
    "ricebowl": style_ricebowl,
    "dhokla": style_dhokla,
    "vadai": style_vadai,
    "panipuri": style_panipuri,
    "samosa": style_samosa,
    "sweets": style_sweets,
    "barfi": style_barfi,
    "dessert": style_dessert,
    "modak": style_modak,
    "gujiya": style_gujiya,
    "litti": style_litti,
    "saag": style_saag,
}


# --------------------------------------------------------------------------
# Recipe visual specifications (id -> palette/style/colours)
# --------------------------------------------------------------------------

SPECS = {
    "masala_dosa": {"style": "dosa", "bg": "saffron"},
    "idli_sambar": {"style": "idli", "bg": "sage"},
    "kanda_poha": {"style": "poha", "bg": "mustard"},
    "chole_bhature": {"style": "chole", "bg": "rose"},
    "dal_baati_churma": {"style": "baati", "bg": "sand"},
    "bisi_bele_bath": {"style": "ricebowl", "bg": "terracotta", "food": "#C97A3A", "seed": 4, "chunk_colors": ["#E9B04B", "#C95B31", "#6D9648", "#F2DCA4"]},
    "rasam_rice": {"style": "ricebowl", "bg": "cream", "food": "#F3E5C4", "seed": 6, "chunks": 4, "chunk_colors": ["#D9B25A", "#C25C2D"], "side": "rasam", "ghee": False, "pepper": False},
    "goan_fish_curry_rice": {"style": "curry", "bg": "teal", "food": "#D9772F", "bowl_color": "#F2E5D0", "chunk_kind": "fish", "chunk_color": "#EAD6A7", "side": "rice", "cream": True, "cream_color": "#FBEBD0", "cream_width": 8, "turns": 0.9, "seed": 21},
    "butter_chicken": {"style": "curry", "bg": "rose", "food": "#C8522A", "bowl_color": "#F4E7D3", "chunk_kind": "chicken", "chunk_color": "#B4602F", "side": "naan", "cream": True, "cream_color": "#FFF4E2", "cream_width": 13, "turns": 1.5, "seed": 8},
    "palak_paneer": {"style": "curry", "bg": "sage", "food": "#4F7A3B", "bowl_color": "#F3E9D8", "chunk_kind": "paneer", "cream": True, "cream_color": "#F7F1DC", "cream_width": 8, "turns": 1.0, "side": "roti", "seed": 14},
    "appam_vegetable_stew": {"style": "curry", "bg": "cream", "food": "#F4EAD2", "bowl_color": "#EAD9BD", "rim": "#FFF7E8", "chunk_kind": "veggies", "cream": True, "cream_color": "#FBF6EA", "cream_width": 10, "turns": 1.1, "side": "none", "seed": 31, "chili": False},
    "rogan_josh": {"style": "curry", "bg": "plum", "food": "#A83325", "bowl_color": "#F1E3CE", "chunk_kind": "chicken", "chunk_color": "#8F3A24", "side": "rice", "cream": False, "turns": 0, "garnish": True, "seed": 17},
    "khaman_dhokla": {"style": "dhokla", "bg": "sage"},
    "medu_vadai": {"style": "vadai", "bg": "saffron"},
    "pani_puri": {"style": "panipuri", "bg": "mustard"},
    "aloo_samosa": {"style": "samosa", "bg": "terracotta"},
    "gulab_jamun": {"style": "sweets", "bg": "plum", "food": "#B96A2F", "ball": "#8E4A22", "garnish_kind": "pistachio"},
    "mysore_pak": {"style": "barfi", "bg": "sand"},
    "rasgulla": {"style": "sweets", "bg": "cream", "food": "#F3E6CE", "ball": "#FDFBF5", "garnish_kind": "saffron", "balls": [(308, 300, 62), (455, 294, 64), (382, 380, 66), (486, 388, 52)]},
    "semiya_payasam": {"style": "dessert", "bg": "saffron", "food": "#EBC988", "side": "laddoo"},
    "ukadiche_modak": {"style": "modak", "bg": "mustard"},
    "ven_pongal": {"style": "ricebowl", "bg": "sage", "food": "#EAD7A2", "seed": 12, "chunks": 4, "chunk_colors": ["#E9C35A", "#F4E8C8"], "cashews": True, "ghee": True, "pepper": True, "side": "none"},
    "gujiya": {"style": "gujiya", "bg": "rose"},
    "litti_chokha": {"style": "litti", "bg": "sand"},
    "chicken_chettinad": {"style": "curry", "bg": "cocoa", "food": "#7E4222", "bowl_color": "#F1E4CF", "chunk_kind": "chicken", "chunk_color": "#9B552E", "side": "rice", "cream": False, "turns": 0, "garnish": True, "seed": 27, "leaf_temper": True},
    "sarson_ka_saag": {"style": "saag", "bg": "cocoa"},
    "masor_tenga": {"style": "curry", "bg": "teal", "food": "#DDA23B", "bowl_color": "#F2E5D0", "chunk_kind": "fish", "chunk_color": "#EAD9B2", "side": "rice", "cream": False, "turns": 0, "seed": 33},
}


def render_recipe(recipe_id: str):
    spec = dict(SPECS[recipe_id])
    style = spec.pop("style")
    bg = spec.pop("bg")
    random.seed(recipe_id)
    base = Image.new("RGBA", (CW, CH), (0, 0, 0, 255))
    background(base, bg)
    STYLE_BUILDERS[style](base, spec)
    # subtle vignette
    vignette = Image.new("RGBA", base.size, (0, 0, 0, 0))
    vd = ImageDraw.Draw(vignette)
    vd.rectangle([0, 0, CW, CH], outline=(60, 35, 20, 60), width=int(26 * S))
    vignette = vignette.filter(ImageFilter.GaussianBlur(18 * S))
    base.alpha_composite(vignette)
    out = base.convert("RGB").resize((W, H), Image.LANCZOS)
    RECIPE_DIR.mkdir(parents=True, exist_ok=True)
    out.save(RECIPE_DIR / f"{recipe_id}.png", optimize=True)


# --------------------------------------------------------------------------
# App icon, launcher icons and web icons
# --------------------------------------------------------------------------

def draw_logo(size: int, background_only: bool = False, transparent: bool = False) -> Image.Image:
    scale = 4
    n = size * scale
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")

    def sp(x, y, _=0):
        return (x * n, y * n)

    if not transparent and not background_only:
        # rounded square warm gradient
        grad = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        gd = ImageDraw.Draw(grad)
        c1, c2 = hex_rgb("#D9744F"), hex_rgb("#B44A2C")
        for y in range(n):
            gd.line([(0, y), (n, y)], fill=rgba(mix(c1, c2, y / n)))
        mask = Image.new("L", (n, n), 0)
        md = ImageDraw.Draw(mask)
        md.rounded_rectangle([0, 0, n, n], radius=int(n * 0.22), fill=255)
        img.paste(grad, (0, 0), mask)
        # subtle pattern rings
        for rr, alpha in [(0.47, 46), (0.40, 34)]:
            d.ellipse(sp(0.5 - rr, 0.5 - rr, 0) + sp(0.5 + rr, 0.5 + rr, 0), outline=(255, 236, 214, alpha), width=int(n * 0.006))
    elif background_only:
        d.rectangle([0, 0, n, n], fill=rgba(hex_rgb("#C65D3B")))

    if not background_only:
        ink = (255, 247, 236, 255)
        # bowl
        bowl_cy = 0.60
        d.pieslice([sp(0.20, bowl_cy - 0.22, 0), sp(0.80, bowl_cy + 0.24, 0)], 0, 180, fill=ink)
        d.rounded_rectangle(sp(0.16, bowl_cy - 0.055, 0) + sp(0.84, bowl_cy + 0.035, 0), radius=n * 0.02, fill=ink)
        d.rounded_rectangle(sp(0.42, bowl_cy + 0.24, 0) + sp(0.58, bowl_cy + 0.28, 0), radius=n * 0.015, fill=ink)
        # terracotta stripe on bowl
        d.arc(sp(0.29, bowl_cy - 0.08, 0) + sp(0.71, bowl_cy + 0.13, 0), 20, 160, fill=(198, 93, 59, 255), width=int(n * 0.022))
        # steam curls
        for dx, h, w in [(-0.11, 0.20, 0.022), (0.0, 0.25, 0.024), (0.11, 0.20, 0.022)]:
            pts = []
            for k in range(25):
                t = k / 24
                x = 0.5 + dx + 0.028 * math.sin(t * math.pi * 2.2 + dx * 30)
                y = bowl_cy - 0.10 - t * h
                pts.append((x * n, y * n))
            d.line(pts, fill=(255, 240, 220, 235), width=int(n * w), joint="curve")
        # leaf accent
        leaf(d, 0.66 * n / scale, 0.27 * n / scale, 0.075 * n / scale, 0.032 * n / scale, -35, (154, 191, 130, 255))
        leaf(d, 0.72 * n / scale, 0.32 * n / scale, 0.06 * n / scale, 0.026 * n / scale, 20, (154, 191, 130, 235))
    return img.resize((size, size), Image.LANCZOS)


def generate_icons():
    IMAGE_DIR.mkdir(parents=True, exist_ok=True)
    # master logo for in-app splash / about
    draw_logo(512).save(IMAGE_DIR / "app_icon.png", optimize=True)
    draw_logo(512, transparent=True).save(IMAGE_DIR / "app_icon_transparent.png", optimize=True)
    # Android legacy mipmaps
    densities = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for folder, px in densities.items():
        target_dir = ANDROID_RES / f"mipmap-{folder}"
        target_dir.mkdir(parents=True, exist_ok=True)
        draw_logo(px).save(target_dir / "ic_launcher.png", optimize=True)
    # web icons
    icons_dir = WEB_DIR / "icons"
    icons_dir.mkdir(parents=True, exist_ok=True)
    draw_logo(192).save(icons_dir / "Icon-192.png", optimize=True)
    draw_logo(512).save(icons_dir / "Icon-512.png", optimize=True)
    draw_logo(192).save(icons_dir / "Icon-maskable-192.png", optimize=True)
    draw_logo(512).save(icons_dir / "Icon-maskable-512.png", optimize=True)
    draw_logo(32).save(WEB_DIR / "favicon.png", optimize=True)


def build_contact_sheet():
    """Preview sheet saved to a temp path for design review (not bundled)."""
    ids = sorted(SPECS)
    cols = 4
    rows = math.ceil(len(ids) / cols)
    tw, th = 320, 240
    sheet = Image.new("RGB", (cols * tw, rows * th), (255, 255, 255))
    for i, rid in enumerate(ids):
        img = Image.open(RECIPE_DIR / f"{rid}.png").resize((tw, th), Image.LANCZOS)
        sheet.paste(img, ((i % cols) * tw, (i // cols) * th))
    out = Path(os.environ.get("COOKIVA_PREVIEW", ROOT / "build" / "recipe_preview.png"))
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)
    print(f"Preview sheet: {out}")


def main():
    for rid in SPECS:
        render_recipe(rid)
        print(f"rendered {rid}.png")
    generate_icons()
    print("icons generated")
    if "--preview" in os.sys.argv:
        build_contact_sheet()


if __name__ == "__main__":
    main()
