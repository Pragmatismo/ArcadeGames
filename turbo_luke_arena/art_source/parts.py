"""Bits shared by the vehicles: pictures laid onto surfaces, bands of clothing, common paints."""
from kit import *
from decals import uv

CHROME = Paint("ffffff", 2.0); STEEL = Paint("b9b4d6", 2.0); IRON = Paint("8d86a8", 1.6); INK = Paint("241a44", 0.5)
RUBBER = Paint("2a2140", 0.25); GOLD = Paint("ffc22e", 1.0)

def decal(name, w, h, flip=False, rev=False):
    """a flat square carrying one picture, facing +x (or -x when flipped)"""
    n = 6; v, f, fuv = [], [], []
    for j in range(n + 1):
        for i in range(n + 1): v.append((0, h * (0.5 - j / n), w * (i / n - 0.5) * (1 if flip else -1)))
    for j in range(n):
        for i in range(n):
            q = [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]
            q = q[::-1]  # face outwards
            f.append(q); fuv.append([uv(name, 1 - (k % (n + 1)) / n if rev else (k % (n + 1)) / n, (k // (n + 1)) / n) for k in q])
    return Shape(np.array(v), f, 60.0, fuv)

def wrap(sh, target, push=0.012, way=(-1, 0, 0)):
    """lays a decal onto a surface"""
    t = BVHTree.FromPolygons([Vector(p) for p in target.v], target.f)
    d = Vector(way).normalized(); ok = set()
    for i, p in enumerate(sh.v):
        h = t.ray_cast(Vector(p) - d * 2.0, d, 4.0)
        if h[0] is not None: sh.v[i] = np.array(h[0]) - np.array(d) * push; ok.add(i)
    keep = [i for i, q in enumerate(sh.f) if all(k in ok for k in q)]  # nothing flaps off the edge
    sh.f = [sh.f[i] for i in keep]; sh.fuv = [sh.fuv[i] for i in keep] if sh.fuv else None
    return sh

def band(b, S, bone, y, rx, rz, rad, cz=0.0, cx=0.0, n=26, flat=1.0):
    """a band round a body at a resting height; hides where two pieces of clothing meet"""
    r, t = b.G[bone]
    return tube([r @ (np.array([cx + rx * math.sin(a), y, cz - rz * math.cos(a)]) * S) + t for a in np.linspace(0, 2 * math.pi, n)], rad, 8, cap=False, flat=flat)
