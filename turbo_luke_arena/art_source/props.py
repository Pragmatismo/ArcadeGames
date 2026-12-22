#!/usr/bin/env python3
"""Everything lying about the arena -> art/props.glb

Colours carry meaning, so a glance is enough:
  teal and white: grab it.  gold: jump off it.  orange stripes: jump over it or smash it.
  red with a flame: explodes.  glowing glass and televisions: smash them.  dark blue stone: go round.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from parts import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "props.glb")
WHITE = Paint("f2efff", .85); TEAL = Paint("22cfc4", .85); NEON = Paint("4dfff0", .4, glow=1.0); NGOLD = Paint("ffcf40", .5, glow=1.0); NPINK = Paint("ff4a9c", .5, glow=1.0); NORANGE = Paint("ff8a2a", .5, glow=1.0)

def post():
    """a grapple post: a streetlight from a 1950s idea of the future"""
    m = Model("post")
    m.add(lathe([(1.15, 0), (1.20, .12), (.95, .30), (.60, .50), (.48, .90)], 10, "y", cap=False), Paint("3a2c66", .7)); m.add(torus(1.0, .07, 14, 5, "y").move(0, .22, 0), NEON)
    m.add(lathe([(.46, .8), (.38, 3.0), (.27, 7.0), (.20, 9.9)], 9, "y", cap=False), WHITE)
    for y, r in ((3.0, .42), (3.35, .41), (6.6, .32)): m.add(torus(r, .10, 12, 5, "y").move(0, y, 0), NEON)
    for i in range(3):
        f = plate([(.40, 1.0), (1.25, .35), (1.10, 1.0), (.62, 3.0), (.36, 4.6)], .09, .025); m.add(f.rot(y=120 * i + 60), TEAL)
    m.add(lathe([(.20, 9.7), (.42, 10.05), (.50, 10.3), (.20, 10.45)], 10, "y", cap=False), CHROME)
    m.add(ball(.92, 14, 9).move(0, 11.3, 0), NEON); m.add(torus(1.55, .085, 24, 5, "y").scale(1, 1, 1).rot(x=16, z=10).move(0, 11.3, 0), WHITE); m.add(cyl(.05, .0, 1.1, 8, 0, "y").move(0, 12.7, 0), CHROME)
    return m

def rock(name, seed):
    """unit size: about 1 across the middle and 1 tall"""
    rng = np.random.default_rng(seed); n = 11; rings = []
    ang = np.sort(rng.uniform(0, 2 * math.pi, n) * .35 + np.arange(n) / n * 2 * math.pi * .65 + np.linspace(0, 2 * math.pi * .35, n))
    ang = np.linspace(0, 2 * math.pi, n, endpoint=False) + rng.uniform(-.16, .16, n)
    for y, r in ((-.06, 1.06), (.16, 1.0), (.42, .86), (.70, .74), (.90, .56), (1.0, .34)):
        w = rng.uniform(.88, 1.10, n); lx, lz = rng.uniform(-.05, .05, 2) * (y * 2)
        rings.append([(math.cos(a) * r * k + lx, y + rng.uniform(-.045, .045) * (y > 0), math.sin(a) * r * k + lz) for a, k in zip(ang, w)])
    s = loft(rings); s.smooth = 14
    tri = []
    for q in s.f: tri += [[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)]
    s.f = tri
    def col(sh):
        out = []
        for q in sh.f:
            c = sh.v[q].mean(0); k = min(max(c[1], 0), 1); band = .06 * math.sin(c[1] * 26 + seed)
            out.append(Paint(rgb("2a2270") * (1 - k) + rgb("6a55c8") * k + band, .30))
        return out
    m = Model(name); m.add(s, col); return m

def ramp(name, L, W, H):
    m = Model(name); b = [(-W, -L), (W, -L)]
    top = .9
    S = Shape([(-W, 0, L), (W, 0, L), (W, H, top), (-W, H, top), (W, H, -top), (-W, H, -top), (W, 0, -L), (-W, 0, -L)],
              [[0, 1, 2, 3], [3, 2, 4, 5], [5, 4, 6, 7], [1, 6, 4, 2], [0, 3, 5, 7]]); S.smooth = 10
    m.add(S, lambda sh: [Paint("4a2a96", .55) if abs(np.cross(sh.v[q[1]] - sh.v[q[0]], sh.v[q[2]] - sh.v[q[0]])[0]) < 1e-3 else Paint("2a1a5e", .5) for q in sh.f])
    # chevrons: this way up
    for s in (-1, 1):
        for i in range(4):
            u = .14 + i * .22; z0 = s * (L + (top - L) * u); z1 = s * (L + (top - L) * (u + .115)); y0, y1 = H * u, H * (u + .115); tip = (top - L) * .10 * s; ty = H * .10
            for e in (-1, 1):
                v = [(0, y0 + ty + .05, z0 + tip), (e * W * .72, y0 + .05, z0), (e * W * .72, y1 + .05, z1), (0, y1 + ty + .05, z1 + tip)]
                m.add(Shape(v, [[0, 1, 2, 3]]), Paint(rgb("ffb52e") * (.72 + .28 * i / 3), .4, glow=.55 + .15 * i))
    for e in (-1, 1):
        m.add(tube([(e * W, .1, L), (e * W, H + .05, top), (e * W, H + .05, -top), (e * W, .1, -L)], .17, 6), NEON)
        for s in (-1, 1):
            for i in range(1, 4): u = i / 4; m.add(box(.18, H * u, .22, 0).move(e * (W + .02), H * u / 2, s * (L + (top - L) * u)), Paint("6a4ac0", .5))
    for z in (-top, top): m.add(tube([(-W, H + .07, z), (W, H + .07, z)], .20, 6), NGOLD)
    return m

def hurdle():
    """two metres of barrier; the game lines them up"""
    m = Model("hurdle"); m.add(box(1.98, .72, .30, .05).move(0, .80, 0), WHITE); d = decal("hazard", 1.96, .66).rot(y=90)
    a = d.copy(); a.v[:, 2] = -.165; m.add(a.move(0, .80, 0), WHITE); b = d.rot(y=180); b.v[:, 2] = .165; m.add(b.move(0, .80, 0), WHITE)
    for x in (-.8, .8): m.add(plate([(-.42, 0), (.42, 0), (.10, .75), (-.10, .75)], .12, .02).move(x), Paint("2b1a4a", .5))
    m.add(cyl(.13, .13, .16, 12, .03, "y").move(-.8, 1.24, 0), INK); m.add(ball(.15, 12, 7).move(-.8, 1.36, 0), NORANGE); return m

def drums():
    m = Model("drums"); R = Paint("e0203c", .95)
    for x, z, a in ((-.82, -.1, 10), (.82, .1, 200), (0, 1.25, 100)):
        b = lathe([(.0, 0), (.70, .0), (.74, .06), (.72, .14), (.72, .62), (.76, .68), (.72, .74), (.72, 1.30), (.76, 1.36), (.72, 1.42), (.72, 1.90), (.74, 1.98), (.70, 2.04), (.64, 2.0), (.0, 1.98)], 14, "y"); m.add(b.move(x, 0, z), R)
        band = lathe([(.728, .78), (.728, 1.26)], 18, "y", cap=False); m.add(band.move(x, 0, z), Paint("ffc93c", .7, glow=.35))
        for k in (0, 120, 240):
            d = decal("fire", .62, .62); t = np.radians(k + a); cs, sn = math.cos(t), math.sin(t); v = d.v.copy(); th = v[:, 2] / .74
            d.v = np.stack([x + .742 * np.cos(th + t), v[:, 1] + 1.02, z + .742 * np.sin(th + t) * 1.0], 1); d.f = [q[::-1] for q in d.f]; d.fuv = [q[::-1] for q in d.fuv]; m.add(d, Paint("ffc93c", .7, glow=.35))
        m.add(cyl(.10, .10, .07, 10, .02, "y").move(x + .35, 2.03, z), CHROME)
    return m

def mine():
    m = Model("mine"); m.add(ball(.85, 18, 12, 1, .72, 1).move(0, .62, 0), Paint("2b2438", .95)); m.add(torus(.86, .07, 24, 6, "y").move(0, .62, 0), Paint("ff3b30", .5, glow=1.0)); m.add(ball(.24, 12, 8).move(0, 1.24, 0), Paint("ff5a4a", .5, glow=1.0))
    for i in range(8):
        a = i * math.pi / 4; d = np.array([math.cos(a), .35, math.sin(a)]); q = np.array(Vector((0, 0, 1)).rotation_difference(Vector(d)).to_matrix()); s = cyl(.10, .02, .5, 8, 0).move(0, 0, .25); s.v = s.v @ q.T + d * np.array([.74, .5, .74]) + [0, .56, 0]; m.add(s, STEEL)
    return m

def crystal():
    m = Model("crystal"); n = 6
    r = lambda rad, y, o=0: [(rad * math.cos(2 * math.pi * (i + o) / n), y, rad * math.sin(2 * math.pi * (i + o) / n)) for i in range(n)]
    v = [(0, -1.25, 0)] + r(.46, -.35) + r(.62, .30, .5) + [(0, 1.30, 0)]; f = [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)]
    for i in range(n): a, b = 1 + i, 1 + (i + 1) % n; c, d = 7 + i, 7 + (i + n - 1) % n; f += [[a, b, c], [a, c, d]]
    f += [[13, 7 + i, 7 + (i + 1) % n] for i in range(n)]
    s = Shape(v, f, 5); cols = [Paint(rgb(c), 1.0, glow=g) for c, g in (("8ffff2", .75), ("2fe0d4", .55), ("c8fffa", .85), ("16b8c8", .45))]
    m.add(s, lambda sh: [cols[(i * 5 + i // 6) % 4] for i in range(len(sh.f))])
    return m

def telly(m, w, h, d, at, turn, body, legs=False, seed=0):
    """an old television. The screen's picture is drawn by the shader"""
    M = lambda sh: sh.rot(y=turn).move(*at)
    m.add(M(box(w, h, d, .09, 1)), body); m.add(M(loft([ring(w * .62, h * .62, d * .42, 0, p=3, n=8), ring(w * .34, h * .40, d * .72, 0, p=3, n=8)])), INK)
    sw, sh_ = w * .66, h * .74; n = 3; v, f, fuv = [], [], []
    for j in range(n + 1):
        for i in range(n + 1): x, y = i / n * 2 - 1, j / n * 2 - 1; v.append((x * sw / 2 * (1 - .05 * y * y) - w * .10, -y * sh_ / 2 * (1 - .05 * x * x), -d / 2 - .02 - .10 * (1 - x * x) * (1 - y * y)))
    for j in range(n):
        for i in range(n): q = [j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i]; f.append(q); fuv.append([(seed * 2 + 1 + .02 + .96 * (k % (n + 1)) / n, .02 + .96 * (k // (n + 1)) / n) for k in q])
    s = Shape(v, f, 60, fuv); m.add(M(s), Paint("ffffff", 1.0, warn=1.0))
    for y in (.20, .0): m.add(M(cyl(.09, .09, .10, 6, 0).move(w * .37, h * y, -d / 2 - .04)), CHROME)
    m.add(M(box(w * .16, h * .22, .04, .0).move(w * .37, -h * .24, -d / 2 - .01)), INK)

def tower():
    """a stack of old tellies, thirteen metres of them, waiting to be driven through"""
    m = Model("tower"); rng = np.random.default_rng(6); y = 0; cols = ["ff5fa2", "35cfc4", "ffb52e", "8a5cf0", "ff7a3d", "f2efff"]; k = 0
    m.add(box(5.4, .35, 5.4, .06).move(0, .17, 0), Paint("2b1a4a", .5)); y = .35
    for lay, (w, h, d, n) in enumerate(((2.5, 2.1, 2.0, 4), (2.3, 1.9, 1.9, 4), (2.9, 2.4, 2.2, 2), (2.1, 1.8, 1.8, 3), (2.7, 2.1, 2.0, 2), (1.7, 1.4, 1.4, 1))):
        for i in range(n):
            a = 360 * i / n + lay * 31 + rng.uniform(-6, 6); r = d * .62 if n > 1 else 0; t = math.radians(a)
            telly(m, w, h, d, (-math.sin(t) * r, y + h / 2, -math.cos(t) * r), a, Paint(cols[k % 6], .8), seed=k); k += 1
        y += h + .02
    for s in (-1, 1): m.add(tube([(0, y, 0), (s * 1.0, y + 1.7, .2)], .035, 4), CHROME); m.add(ball(.10, 6, 4).move(s * 1.0, y + 1.7, .2), NPINK)
    return m

def rocket(name, small):
    m = Model(name)
    if small:
        m.add(lathe([(.0, -1.35), (.10, -1.18), (.17, -.95), (.19, -.6), (.19, .7), (.15, .85), (.10, .86)], 12), Paint("ffd23c", .95)); m.add(lathe([(.0, -1.37), (.11, -1.18), (.178, -.94)], 12, cap=False), Paint("ff2f8a", .8, glow=.8))
        for i in range(4): m.add(plate([(.35, .16), (.95, .16), (1.05, .46), (.75, .46)], .03, 0).rot(z=90 * i), Paint("ff2f8a", .8, glow=.4))
        m.add(lathe([(.10, .86), (.0, .75)], 10, cap=False), Paint("fff2b0", .2, glow=1.0)); return m
    b = lathe([(.0, -1.85), (.12, -1.72), (.26, -1.42), (.35, -1.0), (.38, -.4), (.36, .6), (.27, 1.05), (.20, 1.15)], 18); m.add(b, Paint("8f98b8", .95)); m.add(lathe([(.0, -1.88), (.125, -1.72), (.262, -1.46)], 18, cap=False), Paint("ff2f8a", .9, glow=.7))
    for sx in (1, -1): d = decal("shark", 1.05, .50, sx < 0, rev=sx > 0).move(sx, -.02, -1.0); m.add(wrap(d, b, .008, (-sx, 0, 0)), Paint("8f98b8", .95))
    for i in range(4): m.add(plate([(.35, .30), (1.15, .22), (1.40, .85), (.95, .85)], .05, .012).rot(z=45 + 90 * i), Paint("ff2f8a", .85))
    m.add(torus(.375, .03, 18, 6).move(0, 0, .45), Paint("fff3d6", .6)); m.add(lathe([(.20, 1.15), (.0, .95)], 14, cap=False), Paint("fff2b0", .2, glow=1.0)); return m

def arch():
    """a hoop of light over the tunnel road: 36 wide, 13 high"""
    m = Model("arch"); W = Paint("ffffff", .5, glow=1.0); P = [(-17.4, 0, 0), (-17.4, 9.6, 0), (-13.6, 13, 0), (13.6, 13, 0), (17.4, 9.6, 0), (17.4, 0, 0)]
    m.add(tube(P, .20, 6), W); Q = [(x * 1.03, y * 1.045, .35) for x, y, _ in P]; m.add(tube(Q, .34, 6), Paint("2b1a4a", .6)); m.add(tube([(x * .955, y * .93, 0) for x, y, _ in P], .07, 5), W)
    for x in (-17.6, 17.6): m.add(box(1.3, 1.4, 1.6, .12).move(x, .7, .2), Paint("3a2870", .6))
    return m

def arrow():
    m = Model("arrow"); G = Paint("ffcf40", .5, glow=1.0); m.add(box(8.4, 7.2, .3, .10).move(0, 0, .25), Paint("1d1238", .5))
    for x in (-1.9, 1.1): m.add(plate([(x - .9, 2.7), (x + .5, 2.7), (x + 2.3, 0), (x + .5, -2.7), (x - .9, -2.7), (x + .9, 0)], .12, 0, 1, "z").move(0, 0, 0), G)
    return m

def gate():
    """one side of the tunnel mouth: a pylon like a rocket fin"""
    m = Model("gate"); D = Paint("2b1a56", .7)
    m.add(loft([ring(5.2, 7.5, 0, 0, p=5), ring(4.2, 6.2, 12, 0, p=5), ring(2.6, 4.0, 24, 0, p=5), ring(.9, 1.4, 33, 0, p=5)]).rot(x=-90), D)
    for z in (-1, 1): m.add(tube([(-2.4, .2, z * 3.3), (-1.95, 12, z * 2.7), (-1.15, 24, z * 1.7), (-.3, 33, z * .4)], .16, 6), NEON)
    for y, w in ((4, 2.45), (8, 2.32), (12, 2.15), (16, 1.85), (20, 1.55)): m.add(tube([(-w - .06, y, -2.2 * w / 2.4), (-w - .06, y, 2.2 * w / 2.4)], .12, 5), NPINK)
    m.add(ball(.9, 14, 9).move(0, 33.6, 0), NEON); return m

def beam():
    m = Model("gatebeam"); m.add(box(37, 2.6, 2.0, .3), Paint("2b1a56", .7)); m.add(tube([(-18.4, 1.5, -.7), (18.4, 1.5, -.7)], .15, 6), NEON); m.add(tube([(-18.4, -1.5, -.7), (18.4, -1.5, -.7)], .15, 6), NPINK); return m

def tower_block(name, steps, crown):
    """unit skyline buildings: 1 wide, 1 deep, 1 tall. The windows are drawn by the shader"""
    m = Model(name); D = Paint("ffffff", .3); y = 0
    for w, h in steps: m.add(box(w, h, w * .8, 0).move(0, y + h / 2, 0), D); y += h
    if crown == "spire": m.add(cyl(.05, .004, .22, 6, 0, "y").move(0, y + .11, 0), NPINK)
    if crown == "tank": m.add(cyl(.10, .10, .07, 10, 0, "y").move(.12, y + .075, 0), D); m.add(cyl(.11, .0, .04, 10, 0, "y").move(.12, y + .13, 0), D)
    if crown == "fin": m.add(box(.40, .05, .34, 0).move(0, y + .025, 0), D); m.add(cyl(.012, .012, .20, 5, 0, "y").move(-.12, y + .15, 0), D); m.add(cyl(.018, .018, .02, 5, 0, "y").move(-.12, y + .25, 0), NPINK)
    return m

def board():
    """a roadside hoarding, 30 by 15. The advert goes on the face"""
    m = Model("board"); n = 1; v = [(-15, 7.5, 0), (15, 7.5, 0), (15, -7.5, 0), (-15, -7.5, 0)]
    m.add(Shape([(p[0], p[1] + 14, .0) for p in v], [[3, 2, 1, 0]], 5, [[(1, 1), (0, 1), (0, 0), (1, 0)]]), Paint("ffffff", .4, glow=.9))
    m.add(box(31.4, 16.4, .8, .2).move(0, 14, .5), Paint("2b1a56", .7)); 
    for x in (-10, 10): m.add(box(.9, 16, .9, .1).move(x, 2, 1.2), Paint("3a2870", .6))
    P = [(-15.7, 5.8, -.1), (-15.7, 22.2, -.1), (15.7, 22.2, -.1), (15.7, 5.8, -.1), (-15.7, 5.8, -.1)]; m.add(tube(P, .22, 6), NPINK); return m

def blockade():
    """eight metres of The Backfires' wall, for the opening scene: scrap plate, spikes and bad manners"""
    m = Model("blockade"); D = Paint("4a3560", .7); rng = np.random.default_rng(5)
    for i, (x, w, h, c) in enumerate(((-3.0, 2.1, 6.2, "5a3a6e"), (-1.05, 1.9, 6.8, "7a2f4a"), (1.0, 2.1, 6.4, "4a3c78"), (3.05, 2.0, 6.9, "8a3a3a"))): m.add(box(w, h, .55, .07, 1).rot(z=rng.uniform(-1.4, 1.4)).move(x, h / 2, rng.uniform(-.08, .08)), Paint(c, .7))
    for y in (1.0, 5.2): m.add(box(8.1, .42, .85, .06, 1).move(0, y, 0), IRON)
    for z in (-.44, .44): d = decal("hazard", 8.0, .95).rot(y=90 if z < 0 else -90); d.v[:, 2] = z; m.add(d.move(0, 3.0, 0), Paint("ff7a1f", .5))
    m.add(box(8.05, 1.05, .80, .05, 1).move(0, 3.0, 0), INK)
    for z in (-.36, .36): d = decal("gang", 1.9, 1.9).rot(y=90 if z < 0 else -90); d.v[:, 2] = z * 1.24; m.add(d.move(0, 4.2 if z > 0 else 4.2, 0), Paint("7a2f4a", .7))
    for i in range(9): m.add(cyl(.17, .01, 1.2, 7, 0, "y").rot(z=rng.uniform(-9, 9)).move(-3.7 + i * .92, 7.15 + .25 * (i % 2), 0), STEEL)
    for x in (-3.8, 0, 3.8): m.add(box(.35, 6.6, 1.1, .05, 1).move(x, 3.3, 0), D); m.add(ball(.24, 10, 7).move(x, 6.75, -.5), Paint("ff3b30", .5, glow=1.0))
    for i in range(10): m.add(ball(.08, 6, 4).move(-3.6 + (i % 5) * 1.8, 1.0 if i < 5 else 5.2, .46), STEEL); m.add(ball(.08, 6, 4).move(-3.6 + (i % 5) * 1.8, 1.0 if i < 5 else 5.2, -.46), STEEL)
    return m

if __name__ == "__main__":
    solid = [post(), rock("rock_a", 3), rock("rock_b", 8), rock("rock_c", 21), ramp("ramp_s", 15, 7, 3.8), ramp("ramp_l", 27, 10, 7.5), hurdle(), drums(), mine(), tower(), blockade()]
    res = [m.build(ao=24, reach=2.0) for m in solid] + [m.build(ao=0) for m in (crystal(), arch(), arrow(), beam())] + [gate().build(ao=16, reach=3.0), rocket("rocket", False).build(ao=16, floor=None), rocket("missile", True).build(ao=0)]
    res += [m.build(ao=0) for m in (tower_block("block_a", [(1, .72), (.82, .18), (.6, .10)], "spire"), tower_block("block_b", [(1, 1)], "tank"), tower_block("block_c", [(1, .55), (.72, .45)], "fin"), board())]
    write_glb(OUT, res)
