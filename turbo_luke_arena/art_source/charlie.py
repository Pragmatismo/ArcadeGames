#!/usr/bin/env python3
"""Carburetor Charlie and his hot rod -> art/charlie.glb (car, driver, carb)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figure import *
from raiders import wheel, spike_row, RED, LEATHER, STUD
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "charlie.glb")
CANDY = Paint("d4101f", 1.0); DARK = Paint("5a0a18", .9); L = Paint("ffcf40", .5, glow=1.0); AMBER = Paint("ffb02e", .5, glow=.9)

def car():
    m = Model("car")
    for sx in (-1, 1):
        wheel(m, 1.5, 1.25, -6.6, 1, L, 13, x=2.95 * sx); wheel(m, 2.5, 2.5, 4.2, 2, L, 17, x=3.75 * sx)
    m.add(tube([(-3.2, 1.5, -6.6), (3.2, 1.5, -6.6)], .17, 10), CHROME); m.add(tube([(-3.6, 2.5, 4.2), (3.6, 2.5, 4.2)], .30, 12), IRON); m.add(ball(.85, 18, 10).move(0, 2.4, 4.2), CHROME)
    for sx in (-1, 1):
        m.add(box(.42, .55, 15.0, .10).move(1.35 * sx, 1.55, -1.6), IRON); m.add(tube([(2.4 * sx, 1.45, -6.5), (1.75 * sx, 1.55, -1.2)], .11, 8), CHROME); m.add(tube([(2.4 * sx, 2.2, 4.0), (1.8 * sx, 1.7, -.6)], .13, 8), CHROME)
    # bonnet: long, low sides with the engine bursting out of the top
    hood = loft([ring(w, h, z, y, p=3.2, n=26, top=.84) for w, h, z, y in ((3.05, 2.5, -9.0, 2.35), (3.2, 2.7, -8.2, 2.42), (3.35, 2.75, -5.0, 2.45), (3.6, 2.8, -1.6, 2.48), (3.9, 2.9, -.4, 2.52))]); m.add(hood, CANDY)
    for sx in (1, -1): m.add(wrap(decal("flames", 7.4, 2.35, sx < 0, rev=sx > 0).move(sx * 2, 2.45, -5.2), hood, .02, (-sx, 0, 0)), CANDY)
    # radiator with a grin
    shell = [(-1.75, .75), (-1.85, 2.6), (-1.55, 3.75), (-.7, 4.25), (0, 4.38), (.7, 4.25), (1.55, 3.75), (1.85, 2.6), (1.75, .75), (.9, .45), (-.9, .45)]
    m.add(plate(shell, .75, .12, 2, "z").move(0, 0, -9.3), CHROME); m.add(plate([(x * .80, (y - 2.4) * .80 + 2.4) for x, y in shell], .80, .04, 1, "z").move(0, 0, -9.34), Paint("1a0d18", .3))
    for i in range(9): x = -1.2 + i * .3; h = 2.75 - abs(x) * .55; m.add(box(.13, h, .16, .03, 1).move(x, 2.35 + .12, -9.75), CHROME)
    for i in range(7):
        x = -1.05 + i * .35
        for s in (-1, 1): t = cyl(.19, .01, .62, 4, 0).rot(x=90 * s); m.add(t.move(x, 1.62 + (.36 if s > 0 else -.36) * -1 * -1 * (1 if s > 0 else 1), -9.86), Paint("fff3d6", .8)) if s > 0 else m.add(t.move(x + .175, 1.02, -9.86), Paint("fff3d6", .8))
    # headlamp eyes, under angry brows
    for sx in (-1, 1):
        m.add(lathe([(0, 1.35), (.38, 1.15), (.72, .60), (.86, .05), (.86, -.12), (.74, -.18)], 22, cap=False).move(2.25 * sx, 3.55, -8.75), CHROME); m.add(ball(1, 18, 9, .74, .74, .26).move(2.25 * sx, 3.55, -8.86), L); m.add(ball(.22, 12, 8, 1, 1, .5).move(2.12 * sx, 3.48, -9.10), INK)
        m.add(loft([ring(1.95, .34, z, y, p=3, n=12) for z, y in ((-.62, 0), (.75, .12))]).rot(z=-20 * sx).move(2.18 * sx, 4.22, -8.72), CANDY); m.add(tube([(1.5 * sx, 2.7, -8.6), (2.2 * sx, 2.9, -8.6)], .14, 8), CHROME)
    # engine: two banks of six
    m.add(box(2.2, 1.2, 7.2, .12).move(0, 3.45, -4.4), IRON)
    for sx in (-1, 1):
        m.add(loft([ring(.95, .85, z, 0, p=3, n=14) for z in (-3.5, 3.5)]).rot(z=-34 * sx).move(1.28 * sx, 3.85, -4.4), CHROME)
        for i in range(6): m.add(torus(.30, .07, 12, 6, "y").rot(z=-34 * sx).move(1.56 * sx, 4.22, -7.2 + i * 1.12), Paint("ff7a1f", .7, glow=.35)); m.add(cyl(.12, .12, .2, 8, .02, "y").rot(z=-34 * sx).move(1.58 * sx, 4.26, -7.2 + i * 1.12), INK)
    m.add(loft([ring(1.55, .80, z, 4.05, p=4, n=16) for z in (-7.8, -1.2)]), CHROME)
    for i in range(10): m.add(box(1.68, .10, .18, .03, 1).move(0, 4.18, -7.5 + i * .66), IRON)
    m.add(cyl(.75, .75, .35, 20, .05).move(0, 3.7, -8.25), CHROME); m.add(cyl(.42, .42, .40, 16, .05).move(0, 4.35, -8.25), CHROME); m.add(loft([ring(1.62, 1.75, z, 3.95, p=2, n=20) for z in (-8.35, -8.12)]), RUBBER)
    # pipes, four a side, swept out like wings: this is where the fire comes from
    for i in range(4):
        z = -5.6 + i * 1.35
        for sx in (-1, 1):
            P = curve([(1.5 * sx, 2.75, z), (2.3 * sx, 2.35, z + .15), (3.2 * sx, 2.75, z + .45), (4.15 * sx, 3.85, z + .75)], 12); R = [.27] * 9 + [.29, .34, .40]
            m.add(tube(P, R, 12, cap=False), Paint("e2daf0", 1.95, heat=lambda p: np.interp(abs(p[0]), [2.0, 4.1], [.02, .95])))
            d = P[-1] - P[-2]; d /= np.linalg.norm(d); q = np.array(Vector((0, 0, 1)).rotation_difference(Vector(d)).to_matrix()); c = lathe([(.36, 0), (0, -.25)], 12, cap=False); c.v = c.v @ q.T + P[-1] - d * .12; m.add(c, AMBER)
    # cab: a chopped roadster
    tub = loft([ring(w, h, z, y, p=3.0, n=26, top=.92) for w, h, z, y in ((3.95, 2.9, -.45, 2.55), (4.3, 3.1, .6, 2.70), (4.5, 3.2, 2.2, 2.78), (4.4, 3.1, 3.8, 2.85), (3.9, 2.6, 5.4, 2.95), (3.0, 1.7, 6.6, 2.95), (1.6, .8, 7.2, 2.9))]); m.add(tub, CANDY)
    for sx in (1, -1): m.add(wrap(decal("charlie", 4.2, 1.05, sx < 0).move(sx * 3, 3.05, 1.35), tub, .02, (-sx, 0, 0)), CANDY)
    m.add(plate([(x * 1.72, 2.35 + z * 1.55) for x, z in ((math.sin(t), math.cos(t)) for t in np.linspace(0, 2 * math.pi, 20, endpoint=False))], .16, .04, 1, "y").move(0, 4.32, 0), Paint("2a0a14", .5)); m.add(tube([(1.78 * math.sin(t), 4.36, 2.35 + 1.62 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 29)], .13, 8, cap=False), CHROME)
    for sx in (-1, 1): m.add(tube(curve([(1.75 * sx, 3.95, -.55), (2.1 * sx, 3.75, 1.0), (2.18 * sx, 3.75, 3.0), (1.85 * sx, 3.65, 5.2), (.9 * sx, 3.35, 6.9)], 16), .05, 6), AMBER)
    ws = [(1.75 * math.sin(t), 4.3 + 1.05 * abs(math.cos(t)) ** .6, .35 - .5 * math.cos(t)) for t in np.linspace(-1.45, 1.45, 15)]; v = [p for a in ws for p in ((a[0], 4.3, a[2] - .25), a)]; m.add(Shape(v, [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(14)], 60), Paint("ffb878", 1.0, glow=.15)); m.add(tube(ws, .08, 7), CHROME)
    st = torus(.92, .10, 24, 8).rot(x=-58).move(0, 6.35, .72); m.add(st, INK); m.add(tube([(0, 6.3, .66), (0, 4.4, -.2)], .10, 8), CHROME)
    m.add(loft([ring(2.6, .7, z, y, p=3, n=14) for z, y in ((3.7, 4.2), (3.95, 4.8), (4.05, 5.4), (4.08, 5.7))]), LEATHER)
    # back end
    for sx in (-1, 1):
        m.add(cyl(.42, .42, .22, 20, .05).move(1.35 * sx, 3.1, 6.75), RED); m.add(torus(.44, .08, 20, 8).move(1.35 * sx, 3.1, 6.82), CHROME)
        m.add(plate([(2.2, 4.1), (4.4, 4.5), (6.6, 5.4), (7.0, 5.35), (6.4, 4.1), (5.0, 3.4)], .16, .05, 2).rot(z=-10 * sx).move(1.55 * sx, .12, 0), CANDY); m.add(ball(1, 12, 7, .16, .16, .38).move(2.35 * sx, 5.30, 7.0), RED)
        m.add(tube([(1.0 * sx, 1.5, 5.6), (1.0 * sx, .75, 8.2)], .10, 8), CHROME); m.add(cyl(.34, .34, .22, 14, .04, "x").move(1.0 * sx, .5, 8.2), RUBBER)
    m.add(tube([(-2.3, 2.0, 7.0), (0, 2.0, 7.55), (2.3, 2.0, 7.0)], .20, 10), CHROME); d = decal("gang", 1.7, 1.7).rot(y=-90).move(0, 3.55, 7.0); m.add(wrap(d, tub, .02, (0, -.1, -1)), CANDY)
    m.add(tube([(-2.6, 1.0, -9.9), (0, .95, -10.3), (2.6, 1.0, -9.9)], .24, 12), CHROME); spike_row(m, [(x, 1.0, -10.2 + abs(x) * .14) for x in (-2.2, -1.1, 0, 1.1, 2.2)], (0, .1, -1), .20, 1.0)
    return m

def carb():
    """one of three. Comes off when he's lost a third of his health"""
    m = Model("carb"); B = Paint("ffc22e", 1.0)
    m.add(box(2.1, .55, 1.75, .10).move(0, .30, 0), IRON); m.add(loft([ring(2.0, .75, z, .85, p=3.5, n=16) for z in (-.85, .85)]), B)
    for sx in (-1, 1):
        m.add(lathe([(.42, 1.1), (.44, 1.5), (.62, 1.95), (.78, 2.25), (.80, 2.38), (.72, 2.42), (.58, 2.15), (.36, 1.6)], 20, "y", cap=False).move(.60 * sx, 0, 0), CHROME); m.add(cyl(.37, .37, .05, 16, 0, "y").move(.60 * sx, 1.62, 0), Paint("ff5a1f", .4, glow=.9)); m.add(box(.70, .04, .12, 0).move(.60 * sx, 1.72, 0), INK)
        m.add(cyl(.13, .13, .5, 10, .03, "x").move(1.12 * sx, .75, 0), CHROME)
    m.add(tube(curve([(-1.0, .9, -.9), (-.3, 1.15, -1.1), (.3, 1.15, -1.1), (1.0, .9, -.9)], 10), .07, 7), Paint("ff2f4a", .8)); return m

def driver():
    S = 4.5
    f = Figure(S, female=0, muscle=.92, weight=.72, height=.5, shape=.6, old=.18, race=(.05, .10, .85), bighead=1.52, more={"expression/units/caucasian/mouth-corner-puller": 1.0, "chin/chin-width-incr": 1.0, "chin/chin-prominent-incr": 1.0, "chin/chin-cleft-incr": 1.0, "head/head-square": .6})
    b = f.b; b.turn("root", x=6)
    for k in ("spine05", "spine04", "spine03", "spine02", "spine01"): b.turn(k, x=-3)
    b.turn("head", x=-4); b.off = np.array([0, 4.55, 2.75]) - b.h["root"]
    for sd, sx in (("L", -1), ("R", 1)):
        b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, (sx * .86, 6.75, 1.05), (sx * 5.0, 5.4, 2.4)); b.point("wrist." + sd, (sx * -.25, .15, -1), "finger3-1." + sd); b.grip(sd, 62)
        b.reach("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, (sx * .8, 1.2, 1.2), (sx * 1.2, 5, -4))
    f.pose(); m = Model("driver"); low = f.fm(f.rest[:, 1])
    leather = Paint("3a1620", .85); flesh = Paint("f0ab82", .55)
    f.dress(m, leather, Paint("2b2048", .4), INK, Paint("241318", .6), flesh, detail=.8, lips="a8433c", belt="ffc22e")
    # shirt front, turned-up collar, medallion
    R1, t1 = b.G["spine01"]; W = lambda x, y, z: R1 @ (np.array([x, y, z]) * S) + t1
    for sx in (-1, 1): m.add(plate([(0, 0), (.13, .05), (.15, .15), (.02, .13)], .02, .004).scale(1, 1, 1).bend(lambda x, y, z, sx=sx: tuple(W(sx * (.055 + .055 * math.sin(z * 9) + y * .22) + x, 1.52 + y * .85, -.085 + z * 1.0))), leather)
    m.add(ball(1, 12, 7, .10 * 1, .10, .04).move(*W(0, 1.36, -.165)), GOLD); m.add(tube([W(.07 * math.sin(t), 1.47 - .10 * math.cos(t) if abs(t) < 1.6 else 1.47, -.135) for t in np.linspace(-1.5, 1.5, 11)], .035, 5), GOLD)
    # the quiff
    H = Paint("241026", 1.0); H2 = Paint("6a2a8c", 1.0); c = f.cap(m, H, 1.05); g = np.linspace(-1, 1, 7)
    for i, u in enumerate(g):
        x = u * .066; P = [(x * .95, .050 - .010 * u * u, -.088 + .016 * u * u), (x * 1.18, .112 - .016 * u * u, -.168 + .034 * u * u), (x * 1.10, .186 - .034 * u * u, -.128 + .018 * u * u), (x, .176 - .030 * u * u, -.028), (x * .95, .118 - .02 * u * u, .060), (x * .85, .020, .104)]
        m.add(f.onhead(tube(curve(P, 13), np.interp(np.linspace(0, 1, 13), [0, .22, .5, .8, 1], [.020, .034, .034, .026, .008]), 9).move(*c)), H if i % 3 else H2)
    for sx in (-1, 1): m.add(f.onhead(box(.012, .070, .026, .004).move(sx * .083, f.ey[1] - .022, f.ey[2] + .070)), H)
    f.shades(m, Paint("150a18", 1.0), GOLD)
    # a gold tooth in a very white grin
    y0 = f.ey[1] - .073
    for i in range(6): a = (i - 2.5) * .19; m.add(f.onhead(box(.0085, .0135, .005, .001, 1).move(.045 * math.sin(a), y0 + .006 * abs(a) ** 1.5, f.ey[2] + .012 - .040 * math.cos(a) - .008)), Paint("ffffff", .9) if i != 4 else GOLD)
    f.spikes(m, leather, 4); return m

if __name__ == "__main__":
    a, d = car(), driver(); ea = [s for s, _ in a.bits]; ed = [s for s, _ in d.bits]
    write_glb(OUT, [a.build(ao=24, reach=3.2, extra=ed), d.build(ao=20, reach=2.2, extra=ea, floor=None), carb().build(ao=20, reach=1.2, floor=None)])
