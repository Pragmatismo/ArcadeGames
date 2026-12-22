#!/usr/bin/env python3
"""Builds art/sky.png (clouds and stars) and art/ridge.png (mountain outlines).

sky.png:  red = cloud cover, green = how sunlit it is, blue = high wisps, alpha = stars
ridge.png: outline height of the far (red) and near (green) mountains, all the way round
The game mixes these with each level's colours, so one picture gives every level its own sky.
"""
import os, subprocess, sys
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "turbo_luke", "art")
W, H = 4096, 1024

def clouds():
    exe = "/tmp/clouds"
    subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", os.path.join(HERE, "clouds.c"), "-o", exe, "-lm"])
    cuts = [0, 560, 1024]  # two halves at once; the lower one is slower
    jobs = [subprocess.Popen([exe, str(W), str(H), str(a), str(b)], stdout=open(f"/tmp/cl_{a}.bin", "wb")) for a, b in zip(cuts, cuts[1:])]
    for j in jobs:
        j.wait()
    return np.vstack([np.fromfile(f"/tmp/cl_{a}.bin", np.float32).reshape(b - a, W, 4) for a, b in zip(cuts, cuts[1:])])

def wrap_blur(im, s):
    k = int(s * 4) | 1
    p = cv2.copyMakeBorder(im, k, k, k, k, cv2.BORDER_WRAP)
    p[:k] = p[k:k + 1]; p[-k:] = p[-k - 1:-k]
    return cv2.GaussianBlur(p, (0, 0), s)[k:-k, k:-k]

def build_sky():
    a = clouds()
    cover, light, wisps = a[..., 0], a[..., 1], a[..., 2]
    # carry the light out past the edges, so mixing never picks up black
    w = np.clip(cover, 0.0005, 1)
    spread = wrap_blur((light * w).astype(np.float32), 6) / np.maximum(wrap_blur(w.astype(np.float32), 6), 1e-4)
    light = np.where(cover > 0.02, light, spread)
    # a touch of smoothing that respects edges: reads as airbrush rather than photograph
    rgb = np.dstack([cover, np.clip(light / 1.5, 0, 1), wisps]).astype(np.float32)
    rgb = cv2.bilateralFilter(rgb, 7, 0.10, 2.4)
    rng = np.random.default_rng(5)
    stars = np.zeros((H, W), np.float32)
    n = 2600
    ys = (rng.random(n) ** 1.15 * H * 0.72).astype(int); xs = rng.integers(0, W, n)
    stars[ys, xs] = rng.random(n) ** 3 * 0.9 + 0.1
    big = rng.integers(0, n, 70)
    glow = np.zeros_like(stars); glow[ys[big], xs[big]] = 1
    stars = np.clip(wrap_blur(stars, 0.7) * 3.0 + wrap_blur(glow, 1.5) * 9 + wrap_blur(glow, 5) * 12, 0, 1)
    im = np.dstack([rgb, stars])
    im8 = np.clip(im * 255 + rng.random(im.shape) - 0.5, 0, 255).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, "sky.png"), im8[..., [2, 1, 0, 3]])

def ridge(seed, waves, sharp):
    rng = np.random.default_rng(seed)
    x = np.arange(W) / W * 2 * np.pi
    y = np.zeros(W)
    amp = 1.0
    for f in waves:
        p = rng.random(3) * 6.28
        y += amp * (1 - np.abs(np.sin(x * f / 2 + p[0] + 0.6 * np.sin(x * round(f / 3 + 1) + p[1])))) ** sharp
        amp *= 0.52
    y -= y.min()
    return y / y.max()

def build_ridge():
    far = ridge(11, [6, 14, 30, 62, 126, 250], 1.0)
    near = ridge(23, [4, 10, 22, 50, 104, 212, 420], 1.25)
    # leave a gap for the sun (north is the middle of the picture)
    x = (np.arange(W) + 0.5) / W - 0.5
    gap = 1 - 0.55 * np.exp(-(x / 0.045) ** 2)
    im = np.zeros((4, W, 3), np.uint8)
    im[..., 2] = far * gap * 255
    im[..., 1] = near * gap * 255
    cv2.imwrite(os.path.join(OUT, "ridge.png"), im)

if __name__ == "__main__":
    build_ridge()
    if "ridge" not in sys.argv:
        build_sky()
