#!/usr/bin/env python3
"""Small helper textures: art/grain.png (tiling noise used by the ground and walls)."""
import os
import numpy as np, cv2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art")

def noise(n, seed, power, lo=0.0, hi=1e9):
    """Noise that tiles perfectly, because it is built from whole waves."""
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(n) * n
    r = np.sqrt(f[:, None] ** 2 + f[None] ** 2); r[0, 0] = 1
    amp = r ** -power * (r >= lo) * (r <= hi); amp[0, 0] = 0
    im = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * amp).real
    im = (im - im.mean()) / im.std()
    return np.clip(0.5 + im * 0.19, 0, 1)

n = 512
im = np.dstack([noise(n, 1, 1.5, 1), noise(n, 2, 1.0, 3), noise(n, 3, 2.1, 2, 90), noise(n, 4, 0.7, 6)])
im = np.clip(im * 255, 0, 255).astype(np.uint8)
cv2.imwrite(os.path.join(OUT, "grain.png"), im[..., [2, 1, 0, 3]])

def puffs():
    """art/puffs.png: four billows of smoke. red = cover, green = how lit from above, blue = lumps for burning away"""
    s = 256; out = np.zeros((s * 2, s * 2, 3), np.float32)
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32); xx = (xx + .5) / s * 2 - 1; yy = (yy + .5) / s * 2 - 1
    for k in range(4):
        rng = np.random.default_rng(40 + k); h = np.zeros((s, s), np.float32)
        for lay, (cnt, spread, r0, r1) in enumerate(((9, .34, .26, .42), (34, .56, .11, .22), (70, .68, .05, .11))):
            for _ in range(cnt):
                a = rng.random() * 6.283; d = spread * np.sqrt(rng.random()); r = rng.uniform(r0, r1); cx, cy = d * np.cos(a), d * np.sin(a)
                b = np.sqrt(np.maximum(r * r - (xx - cx) ** 2 - (yy - cy) ** 2, 0)) + (.35 - d * .4) * (((xx - cx) ** 2 + (yy - cy) ** 2) < r * r)
                h = np.maximum(h, b)
        n = noise(s, 60 + k, 2.0, 2) - .5
        soft = cv2.GaussianBlur(h, (0, 0), 5.0); fine = cv2.GaussianBlur(h, (0, 0), 2.4)
        g = (soft * .7 + fine * .3).astype(np.float32)
        ny = (np.roll(g, -1, 0) - np.roll(g, 1, 0)) * s * .25
        lit = np.clip(.46 + .34 * np.tanh(ny * 1.15) - .16 * yy, 0, 1)  # bright on top, dark below
        lit = cv2.GaussianBlur(lit.astype(np.float32), (0, 0), 2.6)
        edge = np.clip(1.10 - np.sqrt(xx ** 2 + yy ** 2), 0, 1)
        cover = (1 - np.exp(-soft * 7.0)) * np.clip(edge * 4, 0, 1)
        cell = np.dstack([np.clip(cover * 1.05, 0, 1), lit, np.clip(soft / soft.max() * .72 + n * .62 + .14, 0, 1)])
        y, x = (k // 2) * s, (k % 2) * s; out[y:y + s, x:x + s] = cell
    cv2.imwrite(os.path.join(OUT, "puffs.png"), np.clip(out[..., ::-1] * 255 + .5, 0, 255).astype(np.uint8))

puffs()
