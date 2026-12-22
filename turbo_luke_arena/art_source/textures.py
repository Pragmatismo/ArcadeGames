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
