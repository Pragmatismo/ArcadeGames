#!/usr/bin/env python3
"""Turns the studio renders into airbrushed paintings and saves them as art/faces/<who>_<frame>.webp"""
import os, subprocess, sys
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "turbo_luke", "art", "faces"); RAW = os.environ.get("RAW", "/tmp/raw")

def brush(im, r, q=6.0):
    exe = "/tmp/kuwahara"
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(os.path.join(HERE, "kuwahara.c")): subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", os.path.join(HERE, "kuwahara.c"), "-o", exe, "-lm"])
    h, w = im.shape[:2]; o = subprocess.run([exe, str(w), str(h), str(r), str(q)], input=im.astype(np.float32).tobytes(), stdout=subprocess.PIPE, check=True).stdout; return np.frombuffer(o, np.float32).reshape(h, w, 4).copy()

def load(p):
    im = cv2.imread(p, cv2.IMREAD_UNCHANGED).astype(np.float32); im /= 65535.0 if im.max() > 256 else 255.0; return im[..., [2, 1, 0, 3]]

def grade(c, warm=(1.0, .93, .84), cool=(.20, .07, .34)):
    """rich darks that lean violet, creamy lights, stronger colour"""
    l = c @ np.array([.30, .55, .15], np.float32); l = l[..., None]; c = l + (c - l) * 1.16
    c = np.clip(c, 0, 1); c = c + (c * c * (3 - 2 * c) - c) * .42
    sh = np.clip(1 - l * 2.6, 0, 1) ** 1.5; c = c * (1 - .20 * sh) + np.array(cool, np.float32) * .20 * sh
    hi = np.clip((l - .72) / .28, 0, 1); return np.clip(c * (1 - .30 * hi) + np.array(warm, np.float32) * np.maximum(c.max(-1, keepdims=True), .9) * .30 * hi, 0, 1)

def paint(im, scale=1.0, outline=.55):
    a = im[..., 3:]; p = np.dstack([im[..., :3] * a, a]); p = brush(p, 5.2 * scale, 7.0); fine = brush(np.dstack([im[..., :3] * a, a]), 2.6 * scale, 5.0)
    # keep the finer strokes where there's real detail: eyes, lips, hair
    g = cv2.GaussianBlur(np.abs(fine - p).sum(-1), (0, 0), 3 * scale); k = np.clip(g * 9, 0, 1)[..., None] * .85; p = p * (1 - k) + fine * k
    a = np.clip(p[..., 3:], 0, 1); c = p[..., :3] / np.maximum(a, 1e-3); c = grade(c)
    # crisp contour, painted not inked
    L = cv2.cvtColor((np.clip(c, 0, 1)).astype(np.float32), cv2.COLOR_RGB2GRAY); d = cv2.GaussianBlur(L, (0, 0), 1.0 * scale) - cv2.GaussianBlur(L, (0, 0), 2.6 * scale); ink = np.clip(-d * 9 - .10, 0, 1)[..., None] * outline; c = c * (1 - ink) + np.array([.16, .05, .20], np.float32) * ink
    edge = np.clip(1 - np.abs(cv2.GaussianBlur(a[..., 0], (0, 0), 1.6 * scale) - .5) * 2.4, 0, 1)[..., None]; c = c * (1 - edge * .45) + np.array([.12, .04, .18], np.float32) * edge * .45
    rng = np.random.default_rng(3); grain = cv2.GaussianBlur(rng.standard_normal(a.shape[:2]).astype(np.float32), (0, 0), .7) * .020; c = c + grain[..., None] * (1 - np.abs(L[..., None] - .5))
    return np.dstack([np.clip(c, 0, 1), a])

if __name__ == "__main__":
    who = sys.argv[1]; os.makedirs(OUT, exist_ok=True); rest = load(f"{RAW}/{who}_rest.png"); s = rest.shape[0] / 1100
    for fr in ("rest", "mid", "open", "blink", "down"):
        f = f"{RAW}/{who}_{fr}.png"
        if not os.path.exists(f): continue
        im = rest.copy()
        if fr != "rest":  # only the face was photographed again
            n = load(f); m = (n[..., 3] > 0).astype(np.uint8); ys, xs = np.where(m); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; w = np.zeros(m.shape, np.float32); w[y0 + 14:y1 - 14, x0 + 14:x1 - 14] = 1; w = cv2.GaussianBlur(w, (0, 0), 5)[..., None]; im = rest * (1 - w) + n * w
        o = paint(im, s); cv2.imwrite(f"{OUT}/{who}_{fr}.png", np.clip(o[..., [2, 1, 0, 3]] * 255 + .5, 0, 255).astype(np.uint8)); subprocess.check_call(["convert", f"{OUT}/{who}_{fr}.png", "-quality", "92", "-define", "webp:alpha-quality=95", f"{OUT}/{who}_{fr}.webp"]); os.remove(f"{OUT}/{who}_{fr}.png"); print(who, fr, os.path.getsize(f"{OUT}/{who}_{fr}.webp") // 1024, "KB")
