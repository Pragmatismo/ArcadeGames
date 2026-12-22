#!/usr/bin/env python3
"""The Backfires: six kinds of machine and the people on them -> art/raiders.glb

Machines are built at the size of an ordinary bruiser; the game makes skimmers smaller and berthas bigger.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figure import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "raiders.glb")
RED = Paint("ff2a2a", .6, glow=1.0); LEATHER = Paint("3a1d20", .62); STUD = Paint("d9cfe6", 2.0)

def wheel(m, R, W, z, part, lamp, lugs=13, hub=CHROME, x=0.0):
    """tyre with chunky tread, a dashed glowing stripe so you can see it turn, and a spoked hub"""
    p = lambda q: q.but(part=part)
    h = W / 2
    m.add(lathe([(R * .60, -h * .72), (R * .80, -h), (R * .94, -h * .93), (R * .985, -h * .62), (R * .985, h * .62), (R * .94, h * .93), (R * .80, h), (R * .60, h * .72)], 22, "x", cap=False).move(x, R, z), p(RUBBER))
    for i in range(lugs):
        for s in (-1, 1):
            b = box(W * .46, .085 * R, .20 * R, 0).rot(y=16 * s).move(W * .235 * s, R * 1.0, 0).rot(x=360 * (i + (.5 if s > 0 else 0)) / lugs)
            m.add(b.move(x, R, z), p(Paint("3a2f58", .2)))
    for s in (-1, 1):
        for i in range(4): m.add(torus(R * .795, .028 * R ** .5, 7, 5, "x", arc=62).rot(x=90 * i).move(x + s * h * 1.0, R, z), p(lamp))
        m.add(lathe([(0, .10), (R * .16, .09), (R * .20, .02), (R * .52, -.05), (R * .62, .04), (R * .64, -.02)], 16, "x", cap=False).scale(s, 1, 1).move(x + s * h * .74, R, z), p(hub))
        for i in range(5): m.add(box(.05, R * .42, R * .13, 0).move(0, R * .38, 0).rot(x=72 * i).move(x + s * (h * .74 + .03), R, z), p(IRON))

def spike_row(m, pts, d, r=.085, l=.55, paint=STUD):
    q = np.array(Vector((0, 0, 1)).rotation_difference(Vector(d)).to_matrix())
    for p in pts: s = cyl(r, .002, l, 8, 0).move(0, 0, l / 2); s.v = s.v @ q.T + np.array(p); m.add(s, paint)

def vtwin(m, y=1.0, z=-.35, k=1.0, paint=CHROME):
    m.add(cyl(.42 * k, .42 * k, .92 * k, 20, .05, "x").move(0, y, z), IRON); m.add(cyl(.27 * k, .27 * k, 1.04 * k, 18, .03, "x").move(0, y, z), CHROME)
    for s in (-1, 1):
        for i in range(6): m.add(box(.62 * k, .058 * k, .50 * k, .012, 1).move(0, (.42 + i * .105) * k, 0).rot(x=25 * s).move(0, y, z), paint if i % 2 else IRON)
        m.add(box(.50 * k, .16 * k, .42 * k, .05, 2).move(0, 1.10 * k, 0).rot(x=25 * s).move(0, y, z), CHROME)
        m.add(tube([(.16 * k, y + .3 * k, z + s * .55 * k), (.16 * k, y + .85 * k, z + s * .62 * k)], .03 * k, 6), CHROME)
    m.add(cyl(.25 * k, .25 * k, .13 * k, 20, .03, "x").move(.46 * k, y + .55 * k, z), CHROME); m.add(cyl(.25 * k, .25 * k, .13 * k, 20, .03, "x").move(-.46 * k, y + .55 * k, z), CHROME)

def pipe(m, pts, r, glow, z0, z1, flare=1.35, both=True):
    P = curve(pts, 16); R = np.full(16, r); R[-3:] = [r * 1.02, r * 1.2, r * flare]
    m.add(tube(P, R, 10, cap=False), Paint("cfc6e0", 1.9, heat=lambda p: np.interp(p[2], [z0, z1], [.02, .95])), both=both)
    d = (P[-1] - P[-2]) / np.linalg.norm(P[-1] - P[-2]); q = np.array(Vector((0, 0, 1)).rotation_difference(Vector(d)).to_matrix())
    c = lathe([(r * flare * .86, 0), (0, -r * .5)], 10, cap=False); c.v = c.v @ q.T + P[-1] - d * r * .35; m.add(c, glow, both=both)

def lamps(m, lamp, x=.42, y=2.12, z=-2.72, r=.30, n=2):
    for sx in ((-1, 1) if n == 2 else (0,)):
        m.add(lathe([(0, .62), (r * .45, .52), (r * .85, .28), (r * 1.06, .02), (r * 1.06, -.06), (r * .92, -.09)], 18, cap=False).move(sx * x, y, z), CHROME)
        m.add(ball(1, 16, 8, r * .92, r * .92, .13).move(sx * x, y, z - .05), lamp)

def bars(m, w=.90, y=2.95, z=-.95, col=INK, both=True):
    m.add(tube(curve([(0, 2.30, -1.98), (.30, 2.42, -1.92), (.62, y - .02, -1.42), (w, y, z)], 12), .055, 8), CHROME, both=True)
    m.add(tube([(w - .06, y, z - .16), (w + .02, y - .01, z + .16)], .085, 10), col, both=True)

def ribbon(pts, w, thick=.06, n=18): return tube(curve(pts, n), w / 2, 10, flat=thick / w * 2)

def bruiser(name, hull, lamp, trim="ffb347", flames=True, tank=True, ram=True, armour=True):
    m = Model(name)
    wheel(m, 1.0, .80, -3.0, 1, lamp); wheel(m, 1.2, 1.65, 2.5, 2, lamp)
    # frame
    m.add(tube(curve([(.18, 2.20, -2.0), (.40, 1.35, -1.75), (.46, .66, -1.1), (.50, .62, .5), (.72, 1.0, 1.7), (.95, 1.2, 2.5)], 18), .085, 8), IRON, both=True)
    m.add(tube(curve([(.16, 2.12, -1.9), (.24, 1.95, -.2), (.30, 1.75, 1.0), (.62, 1.45, 2.0), (.95, 1.22, 2.5)], 14), .075, 8), IRON, both=True)
    for y0, r in ((0, .095), (.0, .06)): m.add(tube([(.52, 1.0, -3.05 + y0), (.30, 1.72, -2.52), (.24, 2.32, -2.08)], [r, r * .92, r * .8], 10), CHROME, both=True)
    m.add(cyl(.11, .11, 1.25, 10, .02, "x").move(0, 1.0, -3.0), CHROME); m.add(cyl(.12, .12, 2.15, 10, .02, "x").move(0, 1.2, 2.5), CHROME)
    m.add(ribbon([(0, 1.30, -4.05), (0, 1.92, -3.72), (0, 2.18, -3.05), (0, 1.98, -2.35)], .86), hull)
    vtwin(m); lamps(m, lamp); bars(m)
    if tank:
        t = loft([ring(w, h, z, y, p=2.2, n=22, top=.86) for w, h, z, y in ((.16, .20, -1.98, 2.10), (.74, .56, -1.70, 2.10), (1.12, .86, -1.10, 2.10), (1.10, .84, -.55, 2.05), (.78, .60, .0, 1.97), (.40, .30, .34, 1.92))])
        m.add(t, hull); m.add(cyl(.12, .12, .07, 14, .02, "y").move(0, 2.54, -1.15), CHROME)
        m.add(tube(curve([(.10, 2.10, -1.99), (.40, 2.10, -1.70), (.575, 2.10, -1.10), (.565, 2.05, -.55), (.41, 1.97, 0), (.21, 1.92, .33)], 14), .022, 6), Paint(trim, .5, glow=.9), both=True)
        if flames:
            for sx in (1, -1): m.add(wrap(decal("flames", 1.55, .62, sx < 0, rev=sx > 0).move(sx, 2.20, -1.0), t, .012, (-sx, -.15, 0)), hull)
    m.add(loft([ring(.46, .20, .15, 1.98), ring(.74, .26, .55, 1.92), ring(.82, .28, 1.05, 1.96), ring(.66, .34, 1.45, 2.12), ring(.44, .22, 1.66, 2.36)]), LEATHER)
    m.add(tube(curve([(.36, 1.75, 1.45), (.36, 2.55, 1.80), (.26, 3.18, 2.02), (0, 3.36, 2.08)], 12), .045, 8), CHROME, both=True)
    m.add(ribbon([(0, 1.75, 1.05), (0, 2.42, 1.62), (0, 2.66, 2.55), (0, 2.36, 3.42), (0, 1.70, 3.86)], 1.62), hull)
    m.add(ribbon([(0, 1.79, 1.03), (0, 2.46, 1.60), (0, 2.70, 2.55), (0, 2.40, 3.44), (0, 1.74, 3.90)], .22, .04), Paint(trim, .5, glow=.9))
    m.add(cyl(.17, .17, .10, 16, .03).move(.44, 2.02, 3.74), RED, both=True); m.add(torus(.18, .035, 18, 8).move(.44, 2.02, 3.78), CHROME, both=True)
    pipe(m, [(.34, 1.32, -.75), (.86, 1.02, -.55), (1.10, .98, .5), (1.20, 1.18, 1.9), (1.26, 1.72, 3.15)], .135, lamp, -.6, 2.9)
    pipe(m, [(.34, 1.34, .10), (.84, 1.30, .25), (1.10, 1.30, .9), (1.22, 1.54, 1.9), (1.30, 2.12, 2.95)], .125, lamp, -.1, 2.7)
    if armour:
        a = plate([(-1.72, 1.02), (-1.30, 1.72), (.10, 1.66), (.58, 1.30), (.34, .74), (-1.05, .62)], .10, .035, 2).move(.72)
        m.add(a, hull, both=True)
        m.add(tube([(.80, .66, -1.02), (.80, .775, .30)], .038, 6), lamp, both=True); m.add(tube([(.80, 1.72, -1.24), (.80, 1.665, .06)], .026, 6), Paint(trim, .5, glow=.9), both=True)
        for z, y in ((-1.5, 1.05), (-1.18, 1.56), (.02, 1.50), (.36, 1.26), (.18, .86), (-.95, .76)): m.add(ball(.045, 8, 5).move(.785, y, z), STUD, both=True)
    if ram:
        m.add(box(2.30, .52, .20, .06).move(0, 1.10, -4.22).rot(x=0), IRON)
        d = decal("hazard", 2.2, .44).rot(y=90).move(0, 1.10, -4.335); m.add(d, Paint("ff7a1f", .5))
        spike_row(m, [(x, 1.10, -4.32) for x in (-.98, -.5, 0, .5, .98)], (0, .10, -1))
        m.add(tube([(.55, 1.10, -4.15), (.50, 1.15, -3.55), (.46, 1.3, -2.9)], .06, 8), IRON, both=True)
    return m

def rocketeer():
    m = bruiser("rocketeer", Paint("6a3fd0", .95), Paint("ffc93c", .5, glow=1.0), "ff4fa8")
    for sx in (1, -1):
        m.add(lathe([(.36, -1.72), (.47, -1.74), (.49, -1.60), (.44, -1.45), (.44, 1.35), (.50, 1.50), (.50, 1.66), (.38, 1.62)], 20, cap=False).move(1.52 * sx, 2.86, .55), Paint("5a34b8", .95))
        for z in (-1.0, .2, 1.2): m.add(torus(.45, .035, 20, 6).move(1.52 * sx, 2.86, .55 + z), CHROME)
        m.add(lathe([(.0, -2.22), (.12, -2.08), (.27, -1.70), (.33, -1.25), (.33, -1.0)], 18, cap=False).move(1.52 * sx, 2.86, .55), Paint("ff3d8f", .8, glow=.55))
        m.add(lathe([(.38, 1.62), (.0, 1.40)], 18, cap=False).move(1.52 * sx, 2.86, .55), Paint("1a1236", .2))
        m.add(tube([(.55 * sx, 2.0, .9), (1.52 * sx, 2.46, .55)], .075, 8), CHROME); m.add(tube([(.45 * sx, 1.9, -.2), (1.52 * sx, 2.46, -.4)], .06, 8), CHROME)
        m.add(plate([(.9, 3.28), (2.1, 3.28), (2.25, 3.85), (1.75, 3.80)], .05, .015).move(1.52 * sx), Paint("ff4fa8", .8))
    return m

def skimmer():
    H = Paint("4ed01e", .95); L = Paint("c8ff3d", .5, glow=1.0); m = Model("skimmer")
    wheel(m, .95, .46, -3.15, 1, L, 12); wheel(m, 1.10, .95, 2.45, 2, L, 13)
    b = loft([ring(w, h, z, y, p=2.1, n=20, top=.72) for w, h, z, y in ((.10, .06, -4.7, 1.10), (.62, .34, -3.9, 1.42), (.80, .62, -3.0, 1.95), (.86, .86, -2.0, 1.86), (.96, 1.0, -1.0, 1.70), (.84, .92, .0, 1.62), (.66, .60, .8, 1.78), (.46, .34, 1.6, 2.06), (.12, .10, 2.3, 2.30))])
    m.add(b, lambda sh: [H if sh.v[q].mean(0)[1] > 1.55 - .06 * abs(sh.v[q].mean(0)[2]) else Paint("1d2a24", .6) for q in sh.f])
    for sx in (1, -1): m.add(wrap(decal("zigzag", 1.9, .60, sx < 0).move(sx, 1.72, -1.0), b, .012, (-sx, 0, 0)), H)
    m.add(ball(1, 14, 8, .15, .10, .42).move(.24, 1.68, -3.62), L, both=True)
    m.add(tube(curve([(.42, .95, -3.15), (.44, 1.42, -2.6), (.36, 1.75, -2.0)], 8), .075, 8), CHROME, both=True); m.add(tube(curve([(.62, 1.10, 2.45), (.52, 1.12, 1.4), (.36, 1.25, .4)], 8), .08, 8), CHROME, both=True)
    m.add(cyl(.09, .09, 1.05, 10, .02, "x").move(0, .95, -3.15), CHROME); m.add(cyl(.10, .10, 1.45, 10, .02, "x").move(0, 1.10, 2.45), CHROME)
    vtwin(m, .82, -.15, .72); bars(m, .78, 2.55, -1.25)
    m.add(tube([(0, 2.1, -2.0), (0, 2.32, -1.98)], .07, 8), CHROME)
    m.add(loft([ring(.40, .16, .05, 2.06), ring(.62, .20, .5, 1.98), ring(.66, .22, 1.0, 2.06), ring(.44, .30, 1.35, 2.30)]), LEATHER)
    # a wing borrowed from something much faster
    w = loft([[(x, 3.12 + y + abs(x) * .06, 2.35 + z) for z, y in ((-.42, .02), (-.2, .10), (.15, .07), (.42, -.03), (.1, -.02), (-.25, -.04))] for x in (-1.75, -.6, .6, 1.75)]); m.add(w, H)
    m.add(tube([(-1.75, 3.21, 2.79), (0, 3.10, 2.79), (1.75, 3.21, 2.79)], .035, 6), L)
    m.add(plate([(1.75, 2.75), (2.95, 2.90), (3.05, 3.62), (2.05, 3.52)], .06, .02).move(1.77), Paint("1d2a24", .6), both=True); m.add(tube([(1.83, 2.94, 2.95), (1.83, 3.58, 3.02)], .03, 6), L, both=True)
    m.add(tube([(.30, 2.0, 1.75), (.62, 3.10, 2.30)], .055, 8), CHROME, both=True)
    m.add(plate([(-3.6, 1.36), (-2.4, 1.46), (-2.3, 1.38), (-3.5, 1.28)], 2.9, .02, 1).scale(1), H)
    m.add(tube([(1.46, 1.34, -3.55), (1.46, 1.44, -2.36)], .03, 6), L, both=True)
    pipe(m, [(.30, 1.15, .0), (.60, 1.10, .5), (.62, 1.42, 1.5), (.56, 1.92, 2.6), (.54, 2.12, 3.25)], .125, L, 0, 3.0)
    m.add(cyl(.12, .12, .08, 14, .02).move(.0, 2.36, 2.36), RED)
    m.add(tube(curve([(-.5, 1.9, 1.7), (-.72, 3.4, 2.5), (-.85, 4.9, 3.7)], 10), [.03] * 5 + [.022] * 5, 5), CHROME); m.add(plate([(3.35, 4.45), (4.6, 4.95), (3.72, 4.98)], .02, 0).move(-.84), L)
    return m

def bertha():
    H = Paint("b0184f", .95); L = Paint("ff4d74", .5, glow=1.0); m = Model("bertha")
    for sx in (-1, 1): wheel(m, .95, .62, -2.75, 1, L, 11, x=sx * 1.0)
    wheel(m, 1.32, .95, 2.35, 2, L, 11, x=1.42); wheel(m, 1.32, .95, 2.35, 2, L, 11, x=-1.42)
    # a boiler with a grudge
    b = loft([ring(w, h, z, y, p=2.6, n=24, top=.9) for w, h, z, y in ((1.0, .8, -3.35, 1.72), (1.62, 1.35, -3.15, 1.78), (1.84, 1.55, -2.5, 1.80), (1.84, 1.55, -1.0, 1.78), (1.50, 1.10, -.4, 1.62), (1.20, .80, .3, 1.55))]); m.add(b, H)
    for z in (-2.9, -2.1, -1.3): m.add(tube([(p[0] * 1.02, 1.79 + (p[1] - 1.79) * 1.02, z) for p in ring(1.88, 1.60, 0, 1.79, p=2.6, n=24, top=.9) + ring(1.88, 1.60, 0, 1.79, p=2.6, n=24, top=.9)[:1]], .05, 6, cap=False), GOLD)
    for sx in (1, -1): m.add(wrap(decal("flames", 2.3, .95, sx < 0, rev=sx > 0).move(sx * 1.2, 1.92, -1.95), b, .014, (-sx, 0, 0)), H)
    lamps(m, L, .62, 2.05, -3.42, .34)
    m.add(torus(.36, .06, 20, 8).move(0, 1.52, -3.42), CHROME)
    for i in range(5): m.add(box(.05, .62, .08, .01, 1).move(-.22 + i * .11, 1.52, -3.44), CHROME)
    # ram: a snow plough with teeth
    pl = loft([[(x, y, z - abs(x) * -.30) for y, z in ((.32, -4.62), (.85, -4.45), (1.45, -4.62), (1.42, -4.48), (.85, -4.30), (.34, -4.44))] for x in (-2.0, -1.0, 0, 1.0, 2.0)]); m.add(pl, IRON)
    t = BVHTree.FromPolygons([Vector(p) for p in pl.v], pl.f)
    d = decal("hazard", 3.6, .62).rot(y=90)
    for i, p in enumerate(d.v):
        h = t.ray_cast(Vector((p[0], p[1] + .95, -8)), Vector((0, 0, 1)), 9)
        if h[0] is not None: d.v[i] = np.array(h[0]) + [0, 0, -.02]
    m.add(d, Paint("ff7a1f", .5))
    spike_row(m, [(x, .55 + .35 * (i % 2), -4.55 + abs(x) * .30) for i, x in enumerate((-1.75, -1.2, -.6, 0, .6, 1.2, 1.75))], (0, .05, -1), .13, .78)
    m.add(tube([(.8, 1.0, -4.3), (.8, 1.4, -3.2)], .12, 8), IRON, both=True)
    # stacks
    for i, z in enumerate((-2.35, -1.55)):
        P = [(1.02, 1.9, z), (1.26, 2.5, z + .05), (1.32, 3.6, z + .25)]
        m.add(tube(curve(P, 10), [.17] * 8 + [.20, .24], 12, cap=False), Paint("cfc6e0", 1.9, heat=lambda p: np.interp(p[1], [2.0, 3.5], [.05, .95])), both=True); m.add(cyl(.17, .17, .03, 12, .005, "y").move(1.31, 3.50, z + .23), L, both=True)
    m.add(ribbon([(1.42, 1.4, .85), (1.42, 2.45, 1.35), (1.42, 2.85, 2.35), (1.42, 2.50, 3.35), (1.42, 1.6, 3.85)], 1.12, .08), H, both=True); m.add(ribbon([(1.42, 1.45, .83), (1.42, 2.50, 1.33), (1.42, 2.90, 2.35), (1.42, 2.55, 3.37), (1.42, 1.65, 3.88)], .16, .05), Paint("ffb347", .5, glow=.9), both=True)
    m.add(box(1.7, .5, 2.6, .10).move(0, 1.25, 1.9), IRON); m.add(box(1.5, .75, 1.0, .12).move(0, 1.75, 2.9), H)
    m.add(cyl(.20, .20, .10, 16, .03).move(.42, 1.85, 3.42), RED, both=True)
    m.add(loft([ring(.9, .26, .1, 1.98), ring(1.15, .32, .7, 1.95), ring(1.15, .34, 1.4, 2.02), ring(.95, .9, 1.75, 2.45), ring(.8, .8, 1.95, 2.7)]), LEATHER)
    bars(m, .92, 2.95, -.85); m.add(tube([(0, 2.35, -1.6), (0, 2.45, -2.0)], .10, 8), CHROME)
    g = decal("gang", .85, .85).rot(y=-90).move(0, 2.62, 2.42); m.add(g, LEATHER)
    return m

def hornet():
    Y = Paint("ffc400", .95); B = Paint("1d1626", .8); L = Paint("fff04d", .5, glow=1.0)
    m = bruiser("hornet", Y, L, "ffffff", flames=False, tank=False, ram=False, armour=False)
    striped = lambda k, o=0.0: (lambda sh: [Y if math.floor((sh.v[q].mean(0)[2] + o) / k) % 2 else B for q in sh.f])
    def fine(rows): return loft([ring(w, h, z, y, p=2.2, n=22, top=.86) for w, h, z, y in rows])
    zs = np.linspace(-1.95, .30, 13); g = lambda xs, ys: np.interp(zs, xs, ys)
    m.add(fine(list(zip(g([-1.95, -1.3, -.6, .3], [.2, 1.10, 1.12, .4]), g([-1.95, -1.3, -.6, .3], [.24, .86, .84, .3]), zs, g([-1.95, 0, .3], [2.12, 1.98, 1.92])))), striped(.375))
    # sting in the tail
    zs = np.linspace(2.0, 5.0, 15); m.add(fine(list(zip(np.interp(zs, [2, 2.8, 3.6, 5], [.5, 1.25, 1.0, .04]), np.interp(zs, [2, 2.8, 3.6, 5], [.4, .95, .8, .04]), zs, np.interp(zs, [2, 3.4, 5], [2.75, 2.95, 2.55])))), striped(.40, .1))
    m.add(cyl(.05, .001, .55, 8, 0).rot(x=-14).move(0, 2.49, 5.15), STUD)
    a = plate([(-1.72, 1.02), (-1.30, 1.72), (.10, 1.66), (.58, 1.30), (.34, .74), (-1.05, .62)], .10, .035, 2).move(.72); m.add(a, Y, both=True)
    for sx in (1, -1): m.add(wrap(decal("hazard", 2.2, 1.0, sx < 0).move(sx * 1.2, 1.18, -.6), a if sx > 0 else a.mirror(), .012, (-sx, 0, 0)), Y)
    m.add(tube([(.80, .66, -1.02), (.80, .775, .30)], .038, 6), L, both=True)
    # six barrels over his shoulders
    bx = loft([ring(2.7, 1.55, z, 0, p=5, n=20) for z in (-.95, .95)]).rot(x=9).move(0, 3.85, 2.05); m.add(bevel(bx, .05, 1, 50), B)
    m.add(tube([(p[0] * 1.02, p[1] * 1.03, 0) for p in ring(2.7, 1.55, 0, 0, p=5, n=20) + ring(2.7, 1.55, 0, 0, p=5, n=20)[:1]], .05, 6, cap=False).rot(x=9).move(0, 3.95, 1.45), Y)
    for i in range(6):
        c = np.array([-.82 + (i % 3) * .82, -.36 + (i // 3) * .72, -.97])
        t = Model("t"); t.add(torus(.29, .055, 18, 7), CHROME); t.add(lathe([(.27, .0), (.25, .35)], 16, cap=False), Paint("120c1c", .2)); t.add(lathe([(0, -.16), (.10, -.05), (.20, .16), (.22, .34)], 14, cap=False), Paint("ff3d8f", .6, glow=.8))
        for sh, p in t.bits: m.add(sh.move(*c).rot(x=9).move(0, 3.85, 2.05), p)
    m.add(tube([(.75, 2.2, 1.9), (1.0, 3.2, 2.0)], .08, 8), CHROME, both=True)
    return m

def miner():
    H = Paint("3f7f9e", .9); L = Paint("ff3b30", .5, glow=1.0); m = bruiser("miner", H, L, "ffc93c", flames=False, ram=False)
    # a drill on the front
    m.add(lathe([(.62, .0), (.66, .12), (.58, .34)], 20, cap=False).move(0, 1.10, -4.32), GOLD)
    dr = Model("d"); dr.add(lathe([(.0, -1.35), (.60, .02)], 18, cap=False), IRON)
    for k in range(2):
        P = [(math.cos(a + k * math.pi) * (.03 + .60 * u), math.sin(a + k * math.pi) * (.03 + .60 * u), -1.33 + 1.33 * u) for u, a in ((i / 30, i / 30 * 11) for i in range(31))]; dr.add(tube(P, np.linspace(.03, .085, 31), 5), CHROME)
    for sh, p in dr.bits: m.add(sh.move(0, 1.10, -4.30), p.but(part=3, uv=(0, 1.10 / 4)))
    m.add(tube([(.45, 1.10, -4.1), (.50, 1.15, -3.55), (.46, 1.3, -2.9)], .08, 8), IRON, both=True)
    # the rack of mines
    m.add(plate([(2.3, 2.5), (4.6, 2.2), (4.6, 2.05), (2.3, 2.3)], 2.3, .03), IRON)
    for sx in (-1, 1): m.add(tube([(1.15 * sx, 2.45, 2.3), (1.15 * sx, 3.0, 2.4), (1.15 * sx, 2.72, 4.55), (1.15 * sx, 2.15, 4.6)], .06, 8), Paint("ffc93c", .8))
    for x, z in ((-.58, 2.95), (.58, 2.95), (-.58, 4.0), (.58, 4.0)):
        y = 2.92 - (z - 2.95) * .13; m.add(ball(.44, 16, 10).move(x, y, z), Paint("2b2438", .9)); m.add(torus(.445, .035, 20, 6, "y").move(x, y, z), L); m.add(ball(.13, 10, 6).move(x, y + .42, z), L)
        for i in range(6): a = i * math.pi / 3; spike_row(m, [(x + .38 * math.cos(a), y + .10, z + .38 * math.sin(a))], (math.cos(a), .3, math.sin(a)), .055, .22)
    return m

# ---------------------------------------------------------------- people
SKINS = dict(tan="d9925f", pale="f3bb96", brown="9a5f3c", deep="6e4028")
def sit(f, seat=(0, 2.06, .86), lean=-6, grip=(.90, 2.98, -.95), peg=(.62, 1.02, -1.05), arms="LR", bat=False):
    """in the saddle, feet forward, hands on high bars. bat=True holds the right arm straight out ahead"""
    b, S = f.b, f.S
    b.turn("root", x=lean)
    for k in ("spine05", "spine04", "spine03", "spine02", "spine01"): b.turn(k, x=lean * .5)
    for k in ("neck01", "neck02", "neck03", "head"): b.turn(k, x=-lean * .8)
    b.off = np.array(seat) - b.h["root"]
    for sd, sx in (("L", -1), ("R", 1)):
        if bat and sd == "R":
            b.frames(); a = b.where("upperarm01.R"); r = np.linalg.norm(b.h["wrist.R"] - b.h["upperarm01.R"]) * .97
            b.reach("upperarm01.R", "lowerarm01.R", "wrist.R", a + np.array([.02, .0, -r]), a + np.array([.4, -.5, -.4])); b.point("wrist.R", (0, -.05, -1), "finger3-1.R")
        else:
            b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, (sx * grip[0], grip[1] + .03, grip[2] + .06 * S), (sx * 2.2, 1.6, .6)); b.point("wrist." + sd, (sx * -.10, -.15, -1), "finger3-1." + sd)
        b.grip(sd, 60)
        b.reach("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, (sx * peg[0], peg[1], peg[2]), (sx * 1.5, 3.2, -2.0)); b.point("foot." + sd, (sx * .12, .12, -1), "toe1-1." + sd)
    return f.pose()

def weapon(kind, r):
    """held at (0, 0, -r), pointing forwards. Lights up as it swings"""
    a = Model("w"); WOOD = Paint("c98a4b", .7, warn=0); METAL = Paint("d8d0ea", 1.8, warn=0)
    if kind == "bat":
        a.add(lathe([(.0, -3.72), (.20, -3.70), (.275, -3.45), (.27, -2.9), (.18, -1.9), (.105, -1.0), (.095, -.1), (.15, .02), (.15, .08), (0, .10)], 14), WOOD)
        for i in range(12): t = i * 2.4; spike_row(a, [(.24 * math.cos(t), .24 * math.sin(t), -3.55 + i * .085)], (math.cos(t), math.sin(t), -.1), .028, .26, METAL)
        a.add(tube([(0, 0, -.72), (0, 0, .0)], .125, 10), LEATHER)
    elif kind == "pipe":
        a.add(lathe([(.10, -3.4), (.115, -3.38), (.115, .10), (.10, .12)], 12), METAL); a.add(cyl(.19, .19, .34, 12, .03).move(0, 0, -3.35), METAL); a.add(lathe([(.21, -.30), (.24, -.27), (.24, .27), (.21, .30)], 12, "x").move(0, 0, -3.62), METAL); a.add(tube([(0, 0, -.60), (0, 0, .05)], .135, 10), Paint("e02a4a", .5))
    elif kind == "wrench":
        a.add(box(.30, .16, 2.6, .05).move(0, 0, -1.45), METAL)
        jaw = [(-.55, -2.6), (-.62, -3.3), (-.42, -3.75), (-.20, -3.72), (-.24, -3.25), (.24, -3.25), (.20, -3.72), (.42, -3.75), (.62, -3.3), (.55, -2.6), (.18, -2.45), (-.18, -2.45)]
        a.add(plate([(x, z) for x, z in jaw], .24, .04, 2, "y"), METAL); a.add(torus(.18, .07, 16, 8, "y").move(0, 0, .02), METAL)
    elif kind == "hammer":
        a.add(tube([(0, 0, -4.0), (0, 0, .4)], .125, 10), WOOD); a.add(box(1.75, 1.15, 1.05, .12, 2).move(0, 0, -4.35), METAL)
        for sx in (-1, 1): a.add(box(.24, 1.32, 1.22, .08).move(.80 * sx, 0, -4.35), Paint("ff3d6e", .8, warn=.3))
        a.add(tube([(0, 0, -.75), (0, 0, .35)], .16, 10), LEATHER)
    elif kind == "chainbar":
        a.add(tube([(0, 0, -3.0), (0, 0, .1)], .085, 10), METAL); a.add(plate([(-.30, -2.2), (-.36, -3.6), (0, -4.0), (.36, -3.6), (.30, -2.2)], .10, .02, 1, "y"), Paint("b6ff3d", .8, warn=.35)); a.add(tube([(0, 0, -.55), (0, 0, .05)], .11, 10), INK)
    for sh, _ in a.bits: sh.move(0, 0, -r)
    return a

def rider(name, f, dress, extras, armed=None):
    """returns the rider, and the swinging arm with its weapon if there is one"""
    m = Model("r_" + name); f.dress(m, skip="R" if armed else None, **dress); extras(f, m); out = [m]
    if armed:
        a = f.swinging_arm(dress["top"], dress["gloves"], dress["flesh"] if not dress.get("sleeves", True) else None); a.name = "a_" + name
        piv = f.b.where("upperarm01.R"); w = f.b.where("wrist.R"); k = f.b.where("finger3-1.R"); h = (w + k) / 2 + np.array([0, -.035 * f.S, 0]) - piv
        for sh, _ in a.bits: sh.move(*-piv)
        for sh, p in weapon(armed, 0).bits: a.add(sh.move(*h), p)
        a.at = piv; out.append(a)
    return out

def people():
    out = []; HOT = ["ff5a1f", "e0243f", "ffb02e"]
    black = Paint("33202e", .75); brown = Paint("7a3a1e", .65); rust = Paint("b0361c", .75); boots = Paint("241822", .7); glove = Paint("2a1a20", .55); denim = Paint("3b2f63", .3)
    male = dict(female=0, muscle=.9, weight=.62, height=.55, shape=.75, old=.12, race=(.2, .15, .65)); fem = dict(female=1, muscle=.62, weight=.44, height=.55, shape=.95, old=.04, race=(.2, .25, .55), cup=.55)
    skin = lambda k: Paint(SKINS[k], .5)
    f = sit(Figure(1.95, bighead=1.08, **male), bat=True)
    out += rider("mohawk", f, dict(top=black, pants=denim, boots=boots, gloves=glove, flesh=skin("tan"), sleeves=False, lips="a85a48"), lambda f, m: (f.mohawk(m, Paint("ff5a1f", .7)), f.shades(m, Paint("1a1020", 1.0)), f.spikes(m, black)), "bat")
    f = sit(Figure(1.88, bighead=1.10, **fem), bat=True)
    out += rider("red", f, dict(top=rust, pants=black, boots=boots, gloves=glove, flesh=skin("pale"), collar=Paint("ffb347", .6), lips="d0182f"), lambda f, m: (f.locks(m, Paint("c21f1a", .85), 17, .50, seed=3), f.shades(m, Paint("2a0f1c", 1.0), GOLD)), "pipe")
    f = sit(Figure(2.02, bighead=1.05, **dict(male, weight=.80, old=.30)), bat=True)
    out += rider("beard", f, dict(top=brown, pants=black, boots=boots, gloves=glove, flesh=skin("brown"), sleeves=False, lips="7a4030"), lambda f, m: (f.beard(m, Paint("2a1512", .5), .17), f.cap(m, Paint("d8262f", .6), 1.04, .02), f.goggles(m, Paint("ffb347", 1.0, glow=.3), CHROME, brown), f.spikes(m, brown, 3)), "wrench")
    f = sit(Figure(1.88, bighead=1.10, **dict(fem, race=(.45, .2, .35))), bat=True)
    out += rider("blonde", f, dict(top=black, pants=Paint("a02038", .7), boots=boots, gloves=glove, flesh=skin("brown"), sleeves=False, midriff=True, lips="c8203f"), lambda f, m: (f.locks(m, Paint("ffd35a", .85), 17, .46, wave=.045, seed=8), f.goggles(m, Paint("ff7a1f", 1.0, glow=.3), CHROME, black, .055), f.spikes(m, black, 3)), "bat")
    # skimmers: slight, quick, loud hair
    f = sit(Figure(1.92, bighead=1.12, **dict(fem, muscle=.5, weight=.36, race=(.1, .55, .35))), seat=(0, 2.12, .70), lean=-22, grip=(.78, 2.60, -1.20), peg=(.60, 1.05, .55), bat=True)
    out += rider("skimmer", f, dict(top=Paint("1d2a24", .7), pants=Paint("4ed01e", .8), boots=Paint("1d2a24", .7), gloves=Paint("c8ff3d", .6), flesh=skin("pale"), lips="d02050", belt="c8ff3d"), lambda f, m: (f.locks(m, Paint("8dff2e", .85, glow=.12), 9, .72, .35, .10, .05, .034, 5, .06), f.goggles(m, Paint("ff4fa8", 1.0, glow=.5), Paint("1d2a24", .7), Paint("1d2a24", .5))), "chainbar")
    # Big Bertha herself
    f = sit(Figure(1.62, bighead=1.0, female=1, muscle=.95, weight=.95, height=.62, shape=.5, old=.25, race=(.3, .2, .5), cup=.7), seat=(0, 2.16, .95), grip=(.92, 2.98, -.85), peg=(.95, 1.35, -.9), bat=True)
    def big(f, m):
        c = f.cap(m, Paint("ff4fa8", .8), 1.05); w = lathe([(.070, .035), (.094, .070), (.098, .125), (.085, .180), (.056, .218), (.0, .236)], 20, "y")
        a = np.arctan2(w.v[:, 2], w.v[:, 0]); w.v[:, [0, 2]] *= (1 + .06 * np.sin(a * 2 + w.v[:, 1] * 75))[:, None]; w.v[:, 2] += (w.v[:, 1] - .04) * .30; m.add(f.onhead(w.move(*c)), Paint("ff4fa8", .8))
        m.add(f.onhead(tube([(.094 * math.sin(t), .045 - .035 * (1 - math.cos(t)) / 2, -.104 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 25)], .024, 7, cap=False, flat=.45).move(*c)), Paint("e01a30", .6))
        for sx in (-1, 1): m.add(f.onhead(ball(1, 10, 6, .034, .020, .013).rot(z=35 * sx).move(c[0] + .036 * sx, c[1] + .060, c[2] - .108)), Paint("e01a30", .6)); m.add(f.onhead(torus(.020, .004, 14, 5, "x").move(sx * .080, f.ey[1] - .062, f.ey[2] + .088)), GOLD)
        f.shades(m, Paint("2a0f1c", 1.0), Paint("ff4fa8", .8))
    out += rider("bertha", f, dict(top=Paint("2a1a40", .7), pants=denim, boots=boots, gloves=glove, flesh=skin("pale"), sleeves=False, lips="d0182f", belt="ffc22e"), big, "hammer")
    # the two-handed ones
    f = sit(Figure(1.92, bighead=1.08, **male))
    out += rider("rocketeer", f, dict(top=Paint("3a2370", .8), pants=black, boots=boots, gloves=glove, flesh=skin("tan"), collar=Paint("ff4fa8", .6)), lambda f, m: (m.add(f.onhead(ball(1, 22, 14, .104, .116, .122).move(0, f.ey[1] + .034, f.ey[2] + .088)), Paint("6a3fd0", 1.0)), m.add(f.onhead(ball(1, 18, 10, .088, .046, .05).move(0, f.ey[1] + .0, f.ey[2] + .008)), Paint("ff4fa8", 1.0, glow=.35)), m.add(f.onhead(tube([(0, .118 * math.cos(t) + .004, -.124 * math.sin(t)) for t in np.linspace(-1.5, 1.0, 14)], .013, 6).move(0, f.ey[1] + .034, f.ey[2] + .088)), Paint("ffc93c", .6, glow=.6))))
    def wasp(f, m):
        c = (0, f.ey[1] + .034, f.ey[2] + .088); h = ball(1, 24, 16, .106, .118, .124); m.add(f.onhead(h.move(*c)), lambda sh: [Paint("ffc400", 1.0)] * len(sh.f))
        for sx in (-1, 1):
            m.add(f.onhead(ball(1, 14, 10, .046, .058, .040).rot(y=-22 * sx, z=-14 * sx).move(.052 * sx, f.ey[1] + .012, f.ey[2] - .012)), Paint("160f20", 1.0))
            m.add(f.onhead(tube(curve([(.03 * sx, c[1] + .10, c[2] - .06), (.055 * sx, c[1] + .19, c[2] - .10), (.09 * sx, c[1] + .22, c[2] - .19)], 8), .006, 5)), Paint("160f20", .8)); m.add(f.onhead(ball(.016, 10, 6).move(.09 * sx, c[1] + .22, c[2] - .19)), Paint("fff04d", .5, glow=1.0))
    f = sit(Figure(1.92, bighead=1.08, **male))
    out += rider("hornet", f, dict(top=Paint("ffc400", .8), pants=Paint("1d1626", .7), boots=boots, gloves=Paint("1d1626", .6), flesh=skin("tan"), collar=Paint("1d1626", .6), belt="1d1626"), wasp)
    def pit(f, m):
        c = (0, f.ey[1] + .040, f.ey[2] + .090); f.beard(m, Paint("cfc6d6", .5), .20, 11)
        m.add(f.onhead(lathe([(.128, -.016), (.130, -.008), (.106, .004), (.100, .045), (.076, .090), (.0, .112)], 22, "y").scale(.92, 1, 1.08).move(*c)), Paint("ffc93c", .9)); m.add(f.onhead(tube([(0, .114 * math.cos(t), -.122 * math.sin(t)) for t in np.linspace(-1.3, 1.3, 12)], .010, 6).move(*c)), Paint("ffc93c", .9))
        m.add(f.onhead(cyl(.034, .026, .04, 14, .006).move(c[0], c[1] + .040, c[2] - .118)), CHROME); m.add(f.onhead(ball(1, 12, 7, .029, .029, .012).move(c[0], c[1] + .040, c[2] - .138)), Paint("fff6c0", .4, glow=1.0)); f.goggles(m, Paint("ff3b30", 1.0, glow=.4), CHROME, INK)
    f = sit(Figure(1.90, bighead=1.08, **dict(male, weight=.75, old=.55)))
    out += rider("miner", f, dict(top=Paint("35586e", .55), pants=Paint("2a2140", .5), boots=boots, gloves=Paint("c98a4b", .5), flesh=skin("pale"), belt="ffc93c"), pit)
    return out

if __name__ == "__main__":
    H = Paint("d8401a", .95); L = Paint("ff8a2a", .5, glow=1.0)
    bikes = [bruiser("bruiser", H, L), rocketeer(), skimmer(), bertha(), hornet(), miner()]; folk = people()
    base = [s for s, _ in bikes[0].bits]; res = []
    for b in bikes: res.append(b.build(ao=20, reach=1.8))
    for p in folk:
        r = p.build(ao=16, reach=1.2, floor=None, extra=base if p.name[0] == "r" else None); r["at"] = getattr(p, "at", None); res.append(r)
    write_glb(OUT, res)
