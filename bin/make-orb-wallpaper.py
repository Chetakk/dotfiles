#!/usr/bin/env python3
"""Lunaria-style wallpaper: soft blue orb with thin white arcs.
Usage: make-orb-wallpaper.py OUT.png [W H] [light|dark]"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

out = sys.argv[1]
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3840, 2160)
mode = sys.argv[4] if len(sys.argv) > 4 else "light"
top, bottom = ((232, 242, 255), (204, 224, 252)) if mode == "light" else ((8, 22, 48), (14, 46, 92))

bg = Image.new("RGB", (1, 256))
bg.putdata([tuple(int(top[i] + (bottom[i] - top[i]) * y / 255) for i in range(3)) for y in range(256)])
img = bg.resize((W, H), Image.BICUBIC)

# orb: cyan -> blue diagonal gradient, masked by a blurred circle (L-mode mask blurs cleanly)
cx, cy, r = 0.5 * W, 0.47 * H, 0.15 * W
orb = Image.new("RGB", (2, 2)); orb.putdata([(46, 200, 255), (40, 150, 255), (40, 150, 255), (22, 96, 255)])
orb = orb.resize((W, H), Image.BICUBIC)
mask = Image.new("L", (W, H)); ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
img = Image.composite(orb, img, mask.filter(ImageFilter.GaussianBlur(r * 0.10)))

# facet: a lighter crescent on the orb's upper right, like the previews
facet = Image.new("L", (W, H)); ImageDraw.Draw(facet).ellipse([cx - r * 0.2, cy - r * 1.25, cx + r * 1.6, cy + r * 0.55], fill=70)
facet = ImageChops.multiply(facet, mask).filter(ImageFilter.GaussianBlur(r * 0.04))
img = Image.composite(Image.new("RGB", (W, H), (150, 225, 255)), img, facet)

# thin white arcs sweeping across the screen
lines = Image.new("L", (W, H)); d = ImageDraw.Draw(lines)
for (ox, oy, rr, a0, a1, alpha) in [(1.35, 1.25, 0.95, 170, 262, 230), (0.10, -0.85, 1.20, 20, 110, 110)]:
    d.arc([(ox - rr) * W, oy * H - rr * W, (ox + rr) * W, oy * H + rr * W], a0, a1, fill=alpha, width=max(2, W // 1100))
img = Image.composite(Image.new("RGB", (W, H), (255, 255, 255)), img, lines.filter(ImageFilter.GaussianBlur(0.6)))

img.save(out, optimize=True)
assert Image.open(out).size == (W, H)
print(out)
