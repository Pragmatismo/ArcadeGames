#!/usr/bin/env python3
"""Draws art/logo.png. Lettering: TeX Gyre Heros (as on the catalogue) and Mr Dafoe."""
import os, subprocess
import numpy as np, cv2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "logo.webp")
W, H = 1800, 980

def mask(body):
    open("/tmp/m.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}"><rect width="{W}" height="{H}" fill="#000"/>{body}</svg>')
    subprocess.check_call(["rsvg-convert", "/tmp/m.svg", "-o", "/tmp/m.png"]); return cv2.imread("/tmp/m.png", 0).astype(np.float32) / 255

def grow(m, r): return cv2.GaussianBlur(cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))), (0, 0), .9)
def shift(m, x, y): return cv2.warpAffine(m, np.float32([[1, 0, x], [0, 1, y]]), (W, H))
def ramp(stops, t):
    p = [s[0] for s in stops]; c = np.array([[int(s[1][i:i + 2], 16) / 255 for i in (0, 2, 4)] for s in stops]); return np.dstack([np.interp(t, p, c[:, k]) for k in range(3)]).astype(np.float32)
im = np.zeros((H, W, 3), np.float32); al = np.zeros((H, W), np.float32)
def lay(m, c, k=1.0):
    global im, al
    m = np.clip(m * k, 0, 1); c = np.broadcast_to(np.asarray(c, np.float32), (H, W, 3)); a = m + al * (1 - m); im = (c * m[..., None] + im * (al * (1 - m))[..., None]) / np.maximum(a, 1e-4)[..., None]; al = a
def add(m, c, k=1.0):
    global im, al
    g = np.clip(m * k, 0, 1); a = np.maximum(al, g); im = np.clip((im * al[..., None] + np.asarray(c, np.float32) * g[..., None]) / np.maximum(a, 1e-4)[..., None], 0, 1); al = a
rgb = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

T = lambda x, y, s, t: f'<text x="{x}" y="{y}" font-family="TeX Gyre Heros" font-weight="bold" font-style="italic" font-size="{s}" letter-spacing="2" fill="#fff" transform="translate({x},{y}) skewX(-7) scale(1,1.06) translate({-x},{-y})">{t}</text>'
big = mask(T(84, 336, 322, "TURBO") + T(300, 640, 322, "LUKE")); lines = {0: (104, 336), 1: (408, 640)}
top = big * (yy < 372); bot = big * (yy >= 372)
# speed bars streaming off the letters
bars = mask("".join(f'<polygon points="{x0},{y} {x1},{y} {x1 - 5},{y + 15} {x0 - 40},{y + 15}" fill="#fff"/>' for x0, x1, y in ((40, 300, 420), (90, 318, 452), (20, 296, 484), (110, 292, 516), (60, 280, 548), (150, 274, 580), (1236, 1660, 420), (1244, 1560, 452), (1236, 1710, 484), (1228, 1500, 516))))
lay(grow(bars, 7), rgb("170c2b")); lay(bars, ramp([(0, "ff2f8a"), (.5, "ff7a4d"), (1, "ffc93c")], (xx - 0) / W))
# the letters: a deep block shadow, an ink edge, then the fade
out = grow(big, 17); sh = np.zeros_like(big)
for i in range(1, 27): sh = np.maximum(sh, shift(out, i * .75, i))
lay(sh, rgb("0d0620")); lay(shift(out, 5, 6) * .0 + np.maximum.reduce([shift(grow(big, 11), i * .75, i) for i in range(6, 19, 3)]), ramp([(0, "5a1a8c"), (1, "c0257f")], (yy - 100) / 560)); lay(out, rgb("170c2b")); lay(grow(big, 8), rgb("f4f1ff"))
lay(grow(big, 3), rgb("170c2b"))
for m, (a, b) in ((top, lines[0]), (bot, lines[1])):
    t = (yy - a) / (b - a); c = ramp([(0, "ffffff"), (.10, "e6fbff"), (.34, "6fe9ff"), (.52, "22c3e8"), (.535, "0b3f86"), (.60, "2a62b8"), (.70, "5fd0d8"), (.86, "f7f08a"), (1, "ffc93c")], np.clip(t, 0, 1)); lay(m, c)
    e = np.clip(cv2.GaussianBlur(m, (0, 0), 3) - shift(cv2.GaussianBlur(m, (0, 0), 3), 4, 6), 0, 1) * m; add(e, (1, 1, 1), .9)
    d = np.clip(cv2.GaussianBlur(m, (0, 0), 4) - shift(cv2.GaussianBlur(m, (0, 0), 4), -5, -7), 0, 1) * m; im = im * (1 - (d * .5)[..., None])
# Redline, in bent neon tube
S = '<g transform="translate(1010,800) rotate(-9)"><text x="0" y="0" font-family="Mr Dafoe" font-size="350" text-anchor="middle" fill="#fff">Redline</text><path d="M-470,74 C-260,34 120,30 520,52 C200,58 -140,62 -430,108 Z" fill="#fff"/></g>'
n = mask(S); halo = cv2.GaussianBlur(grow(n, 10), (0, 0), 30); glow = cv2.GaussianBlur(grow(n, 6), (0, 0), 12)
add(halo, rgb("ff1f7a"), 1.15); lay(grow(n, 15), rgb("2a0624")); add(glow, rgb("ff2f8a"), .8); lay(grow(n, 6), rgb("ff2f8a")); core = cv2.GaussianBlur(n, (0, 0), 5.0); lay(n, ramp([(0, "ffd0e6"), (1, "ff9ac8")], (yy - 500) / 330)); lay(n * np.clip((core - .62) * 3.4, 0, 1), rgb("fff4fa"))
# star glints
for x, y, r in ((352, 116, 86), (1010, 420, 60), (1392, 560, 74), (716, 748, 46)):
    dx, dy = np.abs(xx - x) / r, np.abs(yy - y) / r; g = np.clip(1 - dx * 14, 0, 1) * np.clip(1 - dy, 0, 1) ** 1.5 + np.clip(1 - dy * 14, 0, 1) * np.clip(1 - dx, 0, 1) ** 1.5 + np.exp(-(dx * dx + dy * dy) * 34); add(g, (1, 1, 1))
o = np.dstack([im[..., ::-1], al]); ys, xs = np.where(al > .02); o = o[max(ys.min() - 4, 0):ys.max() + 4, max(xs.min() - 4, 0):xs.max() + 4]; cv2.imwrite("/tmp/logo.png", np.clip(o * 255 + .5, 0, 255).astype(np.uint8))
subprocess.check_call(["convert", "/tmp/logo.png", "-quality", "94", "-define", "webp:alpha-quality=98", OUT]); print(o.shape, os.path.getsize(OUT) // 1024, "KB")
