#!/usr/bin/env python3
"""Nava-style wallpaper: pastel arched sails with thin white rims.
Usage: make-sails-wallpaper.py OUT.png [W H] [light|dark]"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[1]
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3840, 2160)
mode = sys.argv[4] if len(sys.argv) > 4 else "light"

if mode == "dark":
    bg = [(0.0, (20, 34, 62)), (0.5, (30, 40, 86)), (1.0, (24, 70, 88))]
    sails = [(116, 140, 230), (70, 150, 170), (130, 110, 200), (60, 120, 160), (90, 170, 180)]
    alpha, rim = 120, (200, 220, 255, 110)
else:
    bg = [(0.0, (196, 214, 250)), (0.5, (222, 214, 246)), (1.0, (244, 214, 232))]
    sails = [(205, 196, 246), (186, 200, 250), (246, 206, 226), (214, 190, 240), (250, 214, 210)]
    alpha, rim = 120, (255, 255, 255, 200)

def grad(t):
    for (a, ca), (b, cb) in zip(bg, bg[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return tuple(int(ca[i] + (cb[i] - ca[i]) * k) for i in range(3))
    return bg[-1][1]

small = Image.new("RGB", (256, 144))
small.putdata([grad(min(1, (x / 255) * 0.75 + (y / 143) * 0.25)) for y in range(144) for x in range(256)])
img = small.resize((W, H), Image.BICUBIC).convert("RGBA")

def arch(cx, top, half, color):
    """Asymmetric dome rising from below the screen; returns fill + rim layers."""
    pts = []
    for i in range(121):
        t = i / 120                      # 0..1 across the arch
        x = cx - half + 2 * half * t
        lean = 0.35 * (t - 0.5)          # slight sail-like lean
        y = top + (1.15 - top) * (abs(2 * t - 1) ** 1.7) - lean * 0.08
        pts.append((x * W, y * H))
    fill = Image.new("RGBA", (W, H))
    ImageDraw.Draw(fill).polygon(pts + [((cx + half) * W, 1.2 * H), ((cx - half) * W, 1.2 * H)], fill=color + (alpha,))
    edge = Image.new("RGBA", (W, H))
    ImageDraw.Draw(edge).line(pts, fill=rim, width=max(2, W // 900))
    return fill, edge  # no blur: PIL blurs unpremultiplied RGBA, which greys white rims

for (cx, top, half), col in zip([(0.30, 0.25, 0.30), (0.52, 0.18, 0.28), (0.68, 0.33, 0.30), (0.20, 0.45, 0.30), (0.82, 0.42, 0.28)], sails):
    f, e = arch(cx, top, half, col)
    img = Image.alpha_composite(Image.alpha_composite(img, f), e)

img.convert("RGB").save(out, optimize=True)
assert Image.open(out).size == (W, H)
print(out)
