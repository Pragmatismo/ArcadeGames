#!/usr/bin/env python3
"""The other bosses -> art/bosses.glb
  twin_zip, twin_zap        the Sparkplug Twins' bikes       r_zip, r_zap   the Twins
  truck, plate_l, plate_r, plate_front, plate_back, rack     Big Bertha's Mother's truck and what comes off it     r_mother
  gemma_bike, r_gemma       Gasoline Gemma, on a bike that looks oddly like Luke's
  jug, core, hatch, trooper, r_trooper, a_trooper                   Commander Redline's Juggernaut, its power cores, and his troops
usage: bosses.py [names...]   (no names: everything)"""
import os, sys, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from figure import *
from raiders import wheel, spike_row, sit, rider, vtwin, bars, pipe, ribbon, SKINS, RED, LEATHER, STUD
import luke as LK
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "bosses.glb"); STORE = "/tmp/bosses.pkl"
WHITE = Paint("f4f1ff", .95); CERAMIC = Paint("fff6ea", 1.0); COPPER = Paint("ff8a4a", 1.7)
skin = lambda k: Paint(SKINS[k], .5)

# ---------------------------------------------------------------- the Sparkplug Twins
def plug(m, x, y, z, k, L, lean=0.0, both=False):
    """a spark plug, standing up"""
    t = Model("t"); t.add(cyl(.20, .20, .55, 14, .03, "y").move(0, .2, 0), CHROME); t.add(cyl(.40, .40, .34, 6, .04, "y").move(0, .62, 0), STEEL)
    t.add(lathe([(.30, .78), (.32, 1.0), (.24, 1.12), (.27, 1.30), (.21, 1.42), (.24, 1.60), (.17, 1.74), (.17, 2.05), (.10, 2.12)], 16, "y"), CERAMIC); t.add(cyl(.10, .10, .22, 10, .03, "y").move(0, 2.20, 0), CHROME); t.add(ball(.17, 12, 8).move(0, 2.38, 0), L)
    for sh, p in t.bits:
        for sx in ((1, -1) if both else (1,)): m.add(sh.copy().scale(k).rot(x=lean).move(x * sx, y, z), p)
def coil(m, x, y, z, r, h, L, n=9, both=False):
    t = Model("t"); t.add(cyl(r * .8, r * .8, h, 14, .03, "y").move(0, h / 2, 0), INK)
    P = [(math.cos(a) * r, h * (.06 + .88 * u), math.sin(a) * r) for u, a in ((i / (n * 10), i / 10 * 2 * math.pi) for i in range(n * 10 + 1))]; t.add(tube(P, h / n * .30, 5), COPPER); t.add(cyl(r * 1.15, r * 1.15, .10, 16, .03, "y"), CHROME); t.add(torus(r * 1.35, r * .34, 20, 8, "y").move(0, h + r * .1, 0), CHROME); t.add(ball(r * .62, 14, 9).move(0, h + r * .5, 0), L)
    for sh, p in t.bits:
        for sx in ((1, -1) if both else (1,)): m.add(sh.copy().move(x * sx, y, z), p)
def twin(name, hull, lamp, trim):
    H = Paint(hull, .95); L = Paint(lamp, .5, glow=1.0); T = Paint(trim, .9); m = Model(name)
    wheel(m, 1.05, .70, -3.2, 1, L, 11); wheel(m, 1.25, 1.35, 2.5, 2, L, 12)
    b = loft([ring(w, h, z, y, p=2.2, n=22, top=.78) for w, h, z, y in ((.14, .10, -4.75, 1.35), (.80, .50, -4.0, 1.62), (1.12, .86, -3.0, 2.12), (1.18, 1.10, -1.9, 2.05), (1.10, 1.10, -.8, 1.86), (.90, .90, .2, 1.72), (.70, .56, 1.0, 1.95), (.44, .34, 1.8, 2.25))])
    m.add(b, lambda sh: [H if math.floor((sh.v[q].mean(0)[2] + sh.v[q].mean(0)[1] * .9) / .62) % 2 else T for q in sh.f])
    for sx in (-1, 1):
        m.add(ball(1, 14, 8, .24, .30, .12).move(.30 * sx, 2.02, -3.88), L); m.add(torus(.29, .05, 16, 6).move(.30 * sx, 2.02, -3.84), CHROME)
        m.add(tube(curve([(.50 * sx, 1.05, -3.2), (.56 * sx, 1.6, -2.7), (.42 * sx, 2.0, -2.1)], 8), .09, 8), CHROME); m.add(tube(curve([(.85 * sx, 1.25, 2.5), (.70 * sx, 1.25, 1.4), (.45 * sx, 1.35, .3)], 8), .10, 8), CHROME)
        pipe(m, [(.36 * sx, 1.25, .1), (.86 * sx, 1.10, .6), (1.05 * sx, 1.3, 1.6), (1.10 * sx, 1.75, 3.2)], .15, L, 0, 3.0, both=False)
    m.add(cyl(.11, .11, 1.3, 10, .02, "x").move(0, 1.05, -3.2), CHROME); m.add(cyl(.12, .12, 1.8, 10, .02, "x").move(0, 1.25, 2.5), CHROME)
    vtwin(m, .95, -.2, .85, H); bars(m, .85, 2.90, -1.10); m.add(tube([(0, 2.45, -2.0), (0, 2.55, -1.95)], .08, 8), CHROME)
    m.add(loft([ring(.46, .18, .15, 2.10), ring(.72, .24, .6, 2.02), ring(.76, .26, 1.1, 2.08), ring(.5, .32, 1.45, 2.32)]), LEATHER)
    m.add(ribbon([(0, 1.8, 1.0), (0, 2.5, 1.6), (0, 2.72, 2.5), (0, 2.40, 3.4), (0, 1.75, 3.85)], 1.36), H)
    coil(m, .62, 2.55, 2.65, .30, 1.55, L, both=True); plug(m, .98, 1.95, -.6, .62, L, 24, True); plug(m, 0, 2.62, -2.55, .50, L, -30)
    for i in range(3): m.add(box(.9 - i * .2, .05, .10, .01, 1).rot(x=20).move(0, 1.25 - i * .16, -4.35 + i * .1), CHROME)
    m.add(cyl(.18, .18, .1, 14, .03).move(.44, 2.05, 3.74), RED, both=True); return m
def shock(f, m, paint, tips, seed, n=30, long=.21):
    """hair, after touching something it shouldn't"""
    c = f.cap(m, paint, 1.04); g = np.random.default_rng(seed)
    for i in range(n):
        u = (i + .5) / n; ph = i * 2.39996; el = math.acos(1 - .92 * u); d = np.array([math.sin(el) * math.cos(ph), math.cos(el), math.sin(el) * math.sin(ph) + .20])
        if d[2] < -.35 and d[1] < .55: continue
        d /= np.linalg.norm(d); p0 = c + d * np.array([.078, .094, .097]); L = long * g.uniform(.7, 1.25); k = np.cross(d, [.3, .1, 1]); k /= np.linalg.norm(k); w = g.uniform(.012, .026)
        P = [p0 + d * L * t + k * w * s for t, s in ((0, 0), (.32, 1), (.50, -1), (.74, .8), (1, 0))]; m.add(f.onhead(tube(P, [.017, .014, .011, .007, .0015], 5)), paint if i % 3 else tips)
def twins():
    body = dict(muscle=.45, weight=.30, height=.62, old=.05, race=(.1, .2, .7), more={"expression/units/caucasian/mouth-corner-puller": 1.0, "expression/units/caucasian/mouth-open": .35}); out = []
    for who, fem, hair, tip, suit, trim, lens, sk in (("zip", 1, "fff27a", "ffffff", "2a2a5c", "d8ff3d", "d8ff3d", "pale"), ("zap", 0, "7ac8ff", "ffffff", "5c2a4a", "6ab8ff", "6ab8ff", "pale")):
        f = sit(Figure(2.10, bighead=1.26, female=fem, shape=.7, **body), seat=(0, 2.12, .80), lean=-12, grip=(.82, 2.92, -1.05), peg=(.72, 1.10, .1))
        def extras(f, m, hair=hair, tip=tip, lens=lens, trim=trim):
            shock(f, m, Paint(hair, .8, glow=.15), Paint(tip, .6, glow=.6), 4 if who == "zip" else 9)
            for sx, k in ((1, 1.30), (-1, .85)):  # goggles that don't match
                gg = lathe([(.030, -.022), (.038, -.016), (.040, .0), (.036, .014)], 16, cap=False).scale(k, k * .95, 1).rot(y=-14 * sx).move(.036 * sx, f.ey[1] + .002, f.ey[2] - .024); m.add(f.onhead(gg), CHROME); m.add(f.onhead(ball(1, 12, 7, .032 * k, .030 * k, .012).rot(y=-14 * sx).move(.036 * sx, f.ey[1] + .002, f.ey[2] - .040)), Paint(lens, 1.0, glow=.7))
            c = f.ey[2] + .088; m.add(f.onhead(tube([(.093 * math.sin(t), -.010 * abs(math.sin(t)), -.112 * math.cos(t)) for t in np.linspace(.6, 2 * math.pi - .6, 20)], .011, 6, flat=.35).move(0, f.ey[1] + .004, c)), INK)
            for bn in ("shoulder01.L", "shoulder01.R"):  # insulators for epaulettes
                sx = -1 if bn.endswith("L") else 1; r, t = f.b.G[bn]; q = f.b.h["upperarm01." + bn[-1]] / f.S + np.array([0, .06, 0])
                for i, rr in enumerate((.085, .066, .048)): m.add(self_place(cyl(rr * f.S, rr * f.S * .8, .035 * f.S, 14, .01, "y").move(0, i * .045 * f.S, 0), r, r @ (q * f.S) + t), CERAMIC if i % 2 == 0 else Paint(trim, .9))
        out += rider(who, f, dict(top=Paint(suit, .6), pants=Paint(trim, .7), boots=Paint("20183a", .9), gloves=Paint("ff7a3d", .9), flesh=skin(sk), collar=Paint(trim, .7), belt=trim, lips="d02a5a"), extras)
    return out

# ---------------------------------------------------------------- Big Bertha's Mother
PLUM = Paint("7a2a6a", .95); CREAM_ = Paint("fff0d0", .7); FURN = Paint("ff9a2a", .5, glow=1.0)
def truck():
    m = Model("truck"); L = Paint("ffd45a", .5, glow=1.0)
    for sx in (-1, 1):
        wheel(m, 2.5, 1.9, -7.6, 1, L, 14, x=4.0 * sx)
        for z in (4.4, 9.8): wheel(m, 2.6, 2.4, z, 2, L, 14, x=4.1 * sx)
        m.add(box(.8, .9, 22.5, .12).move(1.9 * sx, 2.6, 1.2), IRON)
    for z, r in ((-7.6, 2.5), (4.4, 2.6), (9.8, 2.6)): m.add(tube([(-4.4, r, z), (4.4, r, z)], .34, 12), IRON)
    # boiler nose with a grille like a cross mouth
    nose = loft([ring(w, h, z, y, p=3.0, n=30, top=.88) for w, h, z, y in ((4.4, 4.0, -12.2, 4.4), (5.3, 5.0, -11.6, 4.7), (5.7, 5.4, -9.0, 4.9), (6.0, 5.6, -5.4, 5.0), (6.2, 5.6, -4.8, 5.0))]); m.add(nose, PLUM)
    m.add(loft([ring(3.6, 2.2, z, 3.6, p=3.5, n=24) for z in (-12.55, -12.1)]), IRON)
    for i in range(9): x = -1.5 + i * .375; m.add(box(.17, 1.7 - abs(x) * .3, .2, .04, 1).move(x, 3.6, -12.6), CHROME)
    m.add(tube([(1.95 * math.sin(t), 3.6 + 1.15 * math.cos(t), -12.55) for t in np.linspace(0, 2 * math.pi, 33)], .16, 8, cap=False), CHROME)
    for sx in (-1, 1):
        m.add(lathe([(0, 1.5), (.55, 1.25), (.95, .7), (1.12, .05), (1.12, -.16), (.96, -.24)], 24, cap=False).move(2.45 * sx, 6.3, -11.4), CHROME); m.add(ball(1, 20, 10, .96, .96, .32).move(2.45 * sx, 6.3, -11.55), L); m.add(ball(.27, 12, 8, 1, 1, .5).move(2.25 * sx, 6.18, -11.86), INK)
        m.add(tube(curve([(1.35 * sx, 7.55, -11.3), (2.4 * sx, 7.75, -11.6), (3.5 * sx, 7.2, -11.2)], 10), .20, 8), PLUM)
        for z in (-10.2, -8.6, -7.0): m.add(torus(.30, .08, 14, 6, "y").move(1.55 * sx, 7.72, z), FURN); m.add(cyl(.34, .30, 1.7, 14, .06, "y").move(1.55 * sx, 8.4, z), Paint("cfc6e0", 1.9, heat=lambda p: np.interp(p[1], [7.6, 9.2], [.05, .9])))
    # a front bumper made of railings, very neat
    m.add(box(9.6, .5, .6, .1).move(0, 1.35, -13.6), CREAM_); m.add(box(9.6, .34, .4, .08).move(0, 2.65, -13.5), CREAM_)
    for i in range(13): x = -4.5 + i * .75; m.add(plate([(-.26, .7), (.26, .7), (.26, 3.3), (0, 3.75), (-.26, 3.3)], .22, .04, 1, "z").move(x, 0, -13.75), CREAM_)
    for sx in (-1, 1): m.add(tube([(2.0 * sx, 1.9, -13.4), (1.9 * sx, 2.6, -10.5)], .22, 8), CHROME)
    # the house bit: a cab with curtains, a chimney and a flower box
    cab = loft([ring(w, h, z, y, p=4.5, n=30, top=.94) for w, h, z, y in ((6.6, 5.4, -4.9, 6.2), (7.0, 6.2, -4.3, 6.5), (7.1, 6.4, -1.0, 6.6), (6.9, 6.2, .4, 6.5))]); m.add(cab, PLUM)
    m.add(loft([ring(7.9, .6, z, 9.85 - abs(z + 2.2) * .10, p=5, n=24) for z in np.linspace(-5.4, 1.0, 7)]), Paint("ffb52e", .9))
    for sx in (-1, 1):
        m.add(box(2.5, 1.9, .12, .05).move(1.55 * sx, 7.7, -5.0), Paint("ffe0a0", .9, glow=.8)); m.add(tube([(.3 * sx, 8.7, -5.1), (2.8 * sx, 8.7, -5.1), (2.8 * sx, 6.75, -5.1), (.3 * sx, 6.75, -5.1), (.3 * sx, 8.7, -5.1)], .13, 6), CREAM_)
        for k in range(5): m.add(ball(1, 10, 6, .28, .16, .10).move((.55 + k * .5) * sx, 8.5, -5.18), CREAM_)
        m.add(plate([(.32, 8.6), (1.25, 8.6), (.55, 7.4), (.36, 6.8)], .08, .02, 1, "z").scale(sx, 1, 1).move(0, 0, -5.16), Paint("ff8ab0", .5))
        m.add(box(2.7, .4, .55, .06).move(1.55 * sx, 6.45, -5.3), Paint("a0522d", .5))
        for k in range(6): m.add(ball(.17, 8, 6).move((.55 + k * .4) * sx, 6.82 + .08 * (k % 2), -5.35), Paint(["ff3d6e", "ffd23c", "ff8ad0"][k % 3], .6))
    ch = loft([ring(1.2, 1.2, 0, 0, p=6, n=16), ring(1.2, 1.2, 3.0, 0, p=6, n=16)]).rot(x=-90).move(2.4, 9.6, -2.0); m.add(ch, Paint("c0503a", .5)); m.add(cyl(.34, .30, .8, 12, .05, "y").move(2.4, 12.9, -2.0), Paint("e0784a", .5))
    # the back: a flat bed with an armchair on it, and the furnace the armour is there to hide
    m.add(box(7.4, .5, 13.2, .1).move(0, 5.3, 6.9), IRON)
    guts = loft([ring(5.6, 2.9, z, 3.9, p=4, n=28) for z in (.9, 13.2)]); m.add(guts, Paint("2a1a30", .4))
    for sx in (-1, 1):
        for z0 in (2.2, 9.0):
            m.add(box(.25, 2.3, 4.6, .08).move(2.75 * sx, 4.0, z0 + 1.0), Paint("ff7a1f", .5, glow=.95))
            for k in range(6): m.add(box(.34, 2.5, .22, .04, 1).move(2.86 * sx, 4.0, z0 - 1.1 + k * .84), IRON)
            m.add(tube(curve([(2.7 * sx, 5.0, z0 - 1.6), (3.3 * sx, 4.6, z0), (3.0 * sx, 3.4, z0 + 1.6), (2.7 * sx, 2.8, z0 + 3.0)], 12), .16, 7), COPPER)
    m.add(box(4.6, 2.2, .3, .08).move(0, 4.1, 13.2), Paint("ff7a1f", .5, glow=.95)); [m.add(box(.22, 2.5, .36, .04, 1).move(-2 + k * .8, 4.1, 13.3), IRON) for k in range(6)]
    m.add(box(3.2, 1.0, .3, .08).move(0, 2.0, -12.5), Paint("ff7a1f", .5, glow=.95))
    # a porch: rug, standard lamp and the pedestal her armchair turns on
    m.add(plate([(x * 3.1, z * 3.0 + 5.8) for x, z in ((math.sin(t), math.cos(t)) for t in np.linspace(0, 2 * math.pi, 26, endpoint=False))], .12, .03, 1, "y").move(0, 5.62, 0), Paint("35b0a0", .3)); m.add(plate([(x * 2.3, z * 2.2 + 5.8) for x, z in ((math.sin(t), math.cos(t)) for t in np.linspace(0, 2 * math.pi, 26, endpoint=False))], .16, .03, 1, "y").move(0, 5.64, 0), CREAM_)
    m.add(lathe([(1.5, 5.6), (1.2, 6.1), (.55, 6.5), (.5, 7.9), (1.2, 8.3), (1.3, 8.6)], 22, "y").move(0, 0, 5.8), GOLD)
    m.add(tube([(3.1, 5.6, 10.6), (3.1, 12.4, 10.6)], .12, 8), GOLD); m.add(lathe([(1.45, 0), (.72, 1.5)], 18, "y", cap=False).move(3.1, 12.0, 10.6), Paint("ffe08a", .6, glow=.85))
    m.add(tube([(-3.6, 6.1, 13.4), (3.6, 6.1, 13.4)], .14, 8), GOLD); [m.add(tube([(x, 5.5, 13.4), (x, 6.1, 13.4)], .09, 6), GOLD) for x in (-3.5, -1.75, 0, 1.75, 3.5)]
    for sx in (-1, 1): m.add(cyl(.5, .5, .25, 18, .05).move(3.0 * sx, 3.2, 13.5), RED)
    return m
def armour(name, w, h, both=1):
    """a slab of quilted iron. Stands facing +x, its middle at the origin"""
    m = Model(name); m.add(box(.42, h, w, .16, 2), Paint("9a3f86", .9)); m.add(tube([(.20, y, z) for y, z in ((h * .42, w * .44), (h * .42, -w * .44), (-h * .42, -w * .44), (-h * .42, w * .44), (h * .42, w * .44))], .11, 6), GOLD)
    n = max(int(w / 1.6), 2)
    for i in range(n):
        for j in range(2): m.add(ball(1, 10, 6, .14, .20, .20).move(.24, (j - .5) * h * .52, ((i + .5) / n - .5) * w * .80), GOLD)
    for i in range(n - 1): z = ((i + 1) / n - .5) * w * .80; m.add(tube([(.22, -h * .30, z - .5), (.22, h * .30, z + .5)], .05, 5), CREAM_); m.add(tube([(.22, h * .30, z - .5), (.22, -h * .30, z + .5)], .05, 5), CREAM_)
    return m
def rack():
    """an oven full of missiles"""
    m = Model("rack"); m.add(box(2.4, 1.9, 2.2, .14), CREAM_); m.add(box(2.0, 1.4, .1, .05).move(0, -.05, -1.1), INK); m.add(box(2.2, .12, .14, .03).move(0, .82, -1.2), CHROME)
    for i in range(6): x, y = -.62 + (i % 3) * .62, -.36 + (i // 3) * .66; m.add(torus(.24, .05, 14, 6).move(x, y, -1.16), CHROME); m.add(lathe([(0, -.24), (.12, -.08), (.20, .14)], 12, cap=False).move(x, y, -1.14), Paint("ff3d8f", .6, glow=.8))
    for i in range(4): m.add(cyl(.10, .10, .12, 10, .02).move(-.75 + i * .5, .70, -1.16), GOLD)
    return m
def mother():
    m = Model("r_mother"); rose = Paint("e05a7a", .5)  # sits on (0, 0, 0), facing -z
    m.add(box(4.0, 1.3, 3.6, .35, 3).move(0, .75, .1), rose); m.add(box(4.2, 3.3, 1.05, .45, 3).rot(x=8).move(0, 2.5, 1.9), rose)
    for sx in (-1, 1): m.add(box(1.05, 2.0, 3.7, .40, 3).move(2.25 * sx, 1.4, 0), rose); m.add(box(1.15, .12, 1.6, .03).move(2.25 * sx, 2.42, -.5), CREAM_)
    f = Figure(4.5, bighead=1.38, female=1, muscle=.5, weight=.98, height=.35, shape=.3, old=.78, race=(.05, .1, .85), cup=.8, more={"expression/units/caucasian/mouth-corner-puller": .4, "head/head-round": .6}); b = f.b
    b.turn("root", x=-4); b.off = np.array([0, 2.05, .25]) - b.h["root"]
    for sd, sx in (("L", -1), ("R", 1)):
        b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, (sx * .70, 3.35, -1.60), (sx * 3.8, 2.2, .9)); b.point("wrist." + sd, (sx * -.4, .25, -1), "finger3-1." + sd); b.grip(sd, 65); b.reach("upperleg01." + sd, "lowerleg01." + sd, "foot." + sd, (sx * .85, -.55, -3.1), (sx * 1.4, 4, -4))
    f.pose(); f.dress(m, Paint("8a5ac8", .5), Paint("3a2a5c", .5), Paint("d84a7a", .4), skin("pale"), skin("pale"), detail=.7, lips="d0182f", belt=Paint("8a5ac8", .5))
    c = f.cap(m, Paint("c8b8ff", .7), 1.05); H = Paint("b8a0ff", .8); C2 = Paint("ff6a9a", .7)
    for i in range(26):  # curlers
        u = (i + .5) / 26; ph = i * 2.39996; el = math.acos(1 - .80 * u); d = np.array([math.sin(el) * math.cos(ph), math.cos(el), math.sin(el) * math.sin(ph) + .22])
        if d[2] < -.45 and d[1] < .5: continue
        d /= np.linalg.norm(d); p = c + d * np.array([.092, .110, .112]); m.add(f.onhead(cyl(.022, .022, .058, 10, .005, "x").rot(z=float(np.degrees(np.arctan2(-d[0], d[1])))).move(*p)), H); m.add(f.onhead(tube([p + np.array([-.012, 0, 0]) + d * .012, p + d * .026, p + np.array([.012, 0, 0]) + d * .012], .006, 5)), C2)
    for sx in (1, -1):  # half-moon specs on a chain
        m.add(f.onhead(torus(.030, .0035, 18, 5).scale(1, .62, 1).rot(y=-12 * sx).move(.034 * sx, f.ey[1] - .020, f.ey[2] - .034)), GOLD); m.add(f.onhead(ball(1, 12, 6, .028, .017, .003).rot(y=-12 * sx).move(.034 * sx, f.ey[1] - .020, f.ey[2] - .034)), Paint("c8f0ff", 1.0, glow=.35)); m.add(f.onhead(tube(curve([(.062 * sx, f.ey[1] - .015, f.ey[2] - .02), (.092 * sx, f.ey[1] - .05, f.ey[2] + .05), (.075 * sx, f.ey[1] - .13, f.ey[2] + .09)], 10), .0035, 5)), GOLD); m.add(f.onhead(ball(.014, 10, 6).move(.084 * sx, f.ey[1] - .055, f.ey[2] + .082)), CERAMIC)
    # knitting, naturally
    for sx in (-1, 1): m.add(tube([(sx * .95, 2.7, -1.3), (sx * -.45, 4.0, -2.4)], [.07, .04], 7), CHROME); m.add(ball(.13, 8, 6).move(sx * 1.0, 2.65, -1.27), RED)
    m.add(loft([ring(w, h, z, y, p=2.6, n=22) for w, h, z, y in ((2.7, 1.5, .5, 1.95), (3.0, 1.5, -.6, 2.0), (3.1, 1.35, -1.6, 1.85), (2.9, 1.6, -2.25, 1.35), (2.6, 1.3, -2.45, .8))]), lambda sh: [Paint(["35b0a0", "fff0d0", "ff8ab0"][int((sh.v[q].mean(0)[2] + 9) * 1.9) % 3], .3) for q in sh.f])
    sc = [(0, 3.0 - 2.6 * t, -2.2 - 1.0 * math.sin(t * 2.4)) for t in np.linspace(0, 1, 11)]; m.add(tube(sc, .85, 8, flat=.12, up=(1, 0, 0)).scale(1), lambda sh: [Paint(["ff5a3a", "ffd23c", "35c0b0"][int(abs(sh.v[q].mean(0)[1]) * 2.4) % 3], .3) for q in sh.f])
    return m

# ---------------------------------------------------------------- Gasoline Gemma
def repaint(m, name, table):
    """the same machine in somebody else's colours"""
    key = lambda p: tuple(np.round(p.c * 255).astype(int)); T = {tuple(np.round(rgb(a) * 255).astype(int)): b for a, b in table.items()}
    def ch(p): c = T.get(key(p)); return p if c is None else (c if isinstance(c, Paint) else p.but(c=c))
    n = Model(name)
    for sh, p in m.bits: n.add(sh, ch(p) if isinstance(p, Paint) else (lambda s, p=p: [ch(q) for q in p(s)]))
    return n
def gemma_bike():
    b = LK.bike(); m = repaint(b, "gemma_bike", {"f4f1ff": "e0102a", "dcd6f5": "a00a22", "22cfc4": "1c1218", "ff2f8a": "ffb02e", "35ffe9": "ff7a1f", "ff4a9c": "ffc93c", "1fd8cc": "1c1218", "3ad8d0": "2a0a14", "f6f1ff": "e0102a"})
    m.bits = [x for x in m.bits if x[0].fuv is None]; hull = m.bits[0][0]
    for sx in (1, -1): m.add(wrap(decal("flames", 2.3, .62, sx < 0, rev=sx > 0).rot(x=-6).move(sx, 1.10, -2.1), hull, .010, (-sx, 0, 0)), Paint("e0102a", .95)); m.add(wrap(decal("gang", .46, .46, sx < 0).move(sx, 1.28, -.85), hull, .012, (-sx, -.35, 0)), Paint("e0102a", .95))
    for sx in (-1, 1):  # hot-rod extras: open pipes and spikes
        pipe(m, [(.42 * sx, 1.0, -.9), (.72 * sx, 1.32, -.4), (.92 * sx, 1.62, .9), (.98 * sx, 2.05, 2.7)], .12, Paint("ffc93c", .5, glow=1.0), -.6, 2.2, both=False); pipe(m, [(.42 * sx, 1.0, -.5), (.70 * sx, 1.55, .1), (.82 * sx, 1.95, 1.1), (.80 * sx, 2.45, 2.5)], .11, Paint("ffc93c", .5, glow=1.0), -.3, 2.1, both=False)
        spike_row(m, [(.30 * sx, 1.18 + .06 * i, -3.2 + .45 * i) for i in range(4)], (.55 * sx, .8, -.35), .055, .36)
    return m
def gemma():
    f = Figure(1.50, bighead=1.16, female=1, muscle=.58, weight=.40, height=.60, shape=1.0, old=.05, race=(.05, .12, .83), cup=.62, more={"expression/units/caucasian/mouth-corner-puller": .5}); b = f.b
    b.turn("root", x=-16)
    for k, a in (("spine05", -5), ("spine04", -6), ("spine03", -6), ("spine02", -5), ("spine01", -3), ("neck01", 6), ("neck02", 6), ("neck03", 6), ("head", 13)): b.turn(k, x=a)
    b.off = np.array([0, 1.58, .52]) - b.h["root"]
    for s, sx in (("L", -1), ("R", 1)):
        b.reach("upperarm01." + s, "lowerarm01." + s, "wrist." + s, (sx * .60, 1.80, -.54), (sx * 1.35, 1.60, .10)); b.point("wrist." + s, (sx * -.05, -.25, -1), "finger3-1." + s); b.grip(s, 58); b.reach("upperleg01." + s, "lowerleg01." + s, "foot." + s, (sx * .46, .90, .92), (sx * .85, 2.0, -1.6)); b.point("foot." + s, (sx * .10, -.30, -1), "toe1-1." + s)
    f.pose(); m = Model("r_gemma"); black = Paint("2c1c2a", .9); f.dress(m, black, Paint("c01830", .85), Paint("1c1218", .9), Paint("1c1218", .8), skin("pale"), collar=Paint("e01a34", .7), belt="ffc22e", lips="d0102a", detail=.75)
    HR = Paint("e0301a", .95); f.locks(m, HR, 20, .52, 1.0, .05, .035, .028, 12); c = np.array([0, f.ey[1] + .034, f.ey[2] + .088])
    for sx in (-1, 1):  # victory rolls
        t = np.linspace(0, 3.4 * math.pi, 34); m.add(f.onhead(tube([(sx * (.040 + (.030 - .0022 * a) * math.cos(a) * -1), .118 + (.030 - .0022 * a) * math.sin(a), -.070 + .006 * a) for a in t], np.linspace(.020, .012, 34), 7).move(*c)), HR)
        m.add(f.onhead(torus(.026, .004, 14, 5, "x").move(sx * .084, f.ey[1] - .070, f.ey[2] + .088)), GOLD)
    f.shades(m, Paint("2a0a14", 1.0), GOLD); f.spikes(m, black, 4); return m

# ---------------------------------------------------------------- Commander Redline
CM = Paint("e8ecf8", .95); NAVY = Paint("1a2a5a", .8); RL = Paint("ff2a3a", .5, glow=1.0); CY = Paint("8af0ff", .5, glow=.9)
def jug():
    m = Model("jug")
    # two enormous track units, each with a turbine on the end
    for sx in (-1, 1):
        x = 7.4 * sx; out = [(-16.5, 3.4), (-13.8, .5), (12.6, .5), (15.2, 3.0), (13.6, 6.0), (-13.2, 6.0)]
        tr = plate(out, 4.2, .5, 3).move(x); m.add(tr, Paint("2a2648", .5))
        P = curve([(0, y, z) for z, y in out + out[:1]], 90)
        for i in range(0, 89): p = P[i]; d = P[min(i + 1, 89)] - P[max(i - 1, 0)]; a = math.degrees(math.atan2(d[1], -d[2])); m.add(box(4.6, .42, .62, .06, 1).rot(x=a).move(x, p[1], p[2]), IRON if i % 2 else INK)
        for z in np.linspace(-11, 10.5, 6): m.add(cyl(1.7, 1.7, .5, 20, .10, "x").move(x + 2.15 * sx, 3.1, z), CM); m.add(cyl(.7, .7, .7, 14, .10, "x").move(x + 2.2 * sx, 3.1, z), RL)
        fd = loft([[(x + dx, y, z) for dx, y in ((-2.7, 6.1), (2.9 * 1, 6.1), (2.9, 6.9), (2.0, 7.7), (-2.0, 7.7), (-2.7, 6.9))] for z in (-14.5, -13, 0, 12, 13.5)]); m.add(fd, CM); m.add(box(.12, .35, 25, .05).move(x + 2.95 * sx, 6.6, -.5), RL)
        # turbine
        t = lathe([(2.3, -3.0), (2.75, -2.6), (2.9, -1.5), (2.9, 2.0), (2.4, 3.2), (2.0, 3.6)], 30, cap=False).move(x, 9.6, 9.5); m.add(t, CM); m.add(torus(2.62, .22, 30, 8).move(x, 9.6, 6.75), GOLD); m.add(ball(1, 16, 9, .8, .8, 1.2).move(x, 9.6, 7.6), RL); m.add(lathe([(2.0, 3.5), (0, 2.2)], 24, cap=False).move(x, 9.6, 9.5), Paint("ff5a2a", .5, glow=.95))
        for i in range(12): m.add(box(.20, 1.7, .5, .04, 1).rot(y=35).move(0, 1.7, 0).rot(z=30 * i).move(x, 9.6, 7.6), STEEL)
    # hull between them: a battleship's bow, a stepped keep and a bridge
    hull = loft([ring(w, h, z, y, p=3.4, n=32, top=.80) for w, h, z, y in ((1.0, 2.2, -20.5, 5.2), (5.0, 5.0, -17.5, 5.6), (8.6, 6.8, -12.0, 6.2), (10.4, 7.4, -4.0, 6.6), (10.4, 7.6, 6.0, 6.8), (9.0, 6.6, 14.5, 6.6), (6.0, 4.2, 16.2, 6.4))]); m.add(hull, lambda sh: [CM if sh.v[q].mean(0)[1] > 5.4 else NAVY for q in sh.f])
    for y, w in ((5.4, 1.02),): m.add(tube([(p[0] * w, y, p[2]) for p in curve([(-.6, 0, -20.4), (-3.4, 0, -16.0), (-5.0, 0, -8), (-5.3, 0, 2), (-4.9, 0, 11), (-3.2, 0, 16.2)], 24)], .16, 6), RL, both=True)
    k1 = loft([ring(w, 3.6, z, 11.2, p=4.5, n=28, top=.86) for w, z in ((6.0, -7.5), (8.0, -5.0), (8.4, 5.0), (7.0, 8.0))]); m.add(k1, CM); k2 = loft([ring(w, 3.2, z, 14.2, p=4.5, n=28, top=.86) for w, z in ((4.8, -5.2), (6.2, -3.4), (6.4, 3.0), (5.0, 5.0))]); m.add(k2, CM)
    m.add(loft([ring(w, .8, z, 13.0, p=4.5, n=28) for w, z in ((6.6, -6.6), (8.0, -4.6), (8.2, 4.4), (7.0, 6.8))]), NAVY); m.add(loft([ring(w, .9, z, 14.6, p=4.5, n=28) for w, z in ((5.2, -5.5), (6.35, -3.5), (6.5, 2.8), (5.3, 4.8))]), Paint("ff4a4a", .8, glow=.55))
    m.add(box(9.2, .35, 1.6, .08).move(0, 16.0, -2.0), NAVY); m.add(tube([(0, 15.6, 2.0), (0, 21.5, 2.6)], [.22, .08], 8), CHROME); m.add(lathe([(.1, 0), (1.5, .5), (1.9, 1.1)], 22, "y", cap=False).rot(x=60).move(0, 18.0, 1.6), CM); m.add(ball(.35, 12, 8).move(0, 21.6, 2.6), RL)
    # frame round the screen on the bow (the game puts his face in it)
    m.add(box(7.6, 5.6, .5, .20, 2).rot(x=18).move(0, 12.2, -8.4), NAVY)
    for s in (-1, 1): m.add(box(.35, 5.4, .75, .08).rot(x=18).move(3.65 * s, 12.2, -8.6), GOLD); m.add(box(7.4, .35, .75, .08).rot(x=18).move(0, 12.2 + 2.62 * s, -8.6 + .85 * s * -1 * -1 * (1 if s > 0 else 1)), GOLD)
    # cannons
    for sx in (-1, 1):
        m.add(ball(1.5, 18, 10, 1, .8, 1).move(4.1 * sx, 10.4, -11.0), CM); m.add(tube([(4.1 * sx, 10.7, -11.5), (4.1 * sx, 11.0, -16.5)], [.52, .42], 14), STEEL); m.add(torus(.50, .14, 16, 7).move(4.1 * sx, 11.0, -16.4), RL)
    spike = lathe([(0, -3.2), (.9, .0)], 16, cap=False).move(0, 5.2, -20.6); m.add(spike, GOLD)
    # sockets for the three cores: one each side, one at the back
    for sx in (-1, 1): m.add(cyl(1.75, 1.75, .8, 22, .12, "x").move(4.4 * sx, 11.3, 1.5), INK); m.add(torus(1.75, .28, 26, 8, "x").move(4.75 * sx, 11.3, 1.5), GOLD)
    m.add(cyl(1.75, 1.75, .8, 22, .12).move(0, 8.0, 15.6), INK); m.add(torus(1.75, .28, 26, 8).move(0, 8.0, 16.1), GOLD)
    return m
def core():
    """a power core: hundreds of Luke's crystals in a cage. Points along +x, out of its socket"""
    m = Model("core"); m.add(cyl(1.35, 1.35, 3.6, 8, .15, "x").move(1.6, 0, 0), Paint("5affea", .8, glow=.85))
    for i in range(6): a = i * math.pi / 3; m.add(tube([(-.1, 1.5 * math.cos(a), 1.5 * math.sin(a)), (3.5, 1.5 * math.cos(a), 1.5 * math.sin(a))], .13, 7), GOLD)
    for x in (0, 1.7, 3.5): m.add(torus(1.55, .20, 24, 7, "x").move(x, 0, 0), CHROME)
    m.add(torus(.75, .22, 18, 8, "z").move(4.4, 0, 0), RED); return m
def hatch():
    """the lid over a core. Hinged along its top edge, which is at the origin's height plus 2; swings up"""
    m = Model("hatch"); m.add(cyl(2.05, 2.05, .55, 26, .14, "x").move(4.85, 0, 0), CM); m.add(torus(1.55, .16, 26, 7, "x").move(5.15, 0, 0), RL); m.add(cyl(.55, .55, .5, 6, .08, "x").move(5.25, 0, 0), GOLD); m.add(lathe([(2.0, .2), (2.0, 4.8)], 26, "x", cap=False), NAVY)
    for i in range(6): a = i * math.pi / 3 + .3; m.add(ball(.16, 8, 5).move(5.12, 1.80 * math.cos(a), 1.80 * math.sin(a)), GOLD)
    return m
def trooper_bike():
    m = Model("trooper"); wheel(m, 1.0, .8, -3.0, 1, CY); wheel(m, 1.2, 1.3, 2.5, 2, CY)
    b = loft([ring(w, h, z, y, p=2.6, n=22, top=.8) for w, h, z, y in ((.5, .4, -4.5, 1.7), (1.3, 1.1, -3.6, 1.95), (1.5, 1.3, -2.3, 2.1), (1.35, 1.2, -.9, 1.85), (1.1, .9, .3, 1.7), (.9, .6, 1.2, 1.95), (1.3, .9, 2.4, 2.4), (.9, .5, 3.6, 2.4))]); m.add(b, lambda sh: [CM if sh.v[q].mean(0)[1] > 1.75 else NAVY for q in sh.f])
    m.add(box(1.05, .16, .12, .03).move(0, 2.15, -4.05), RL); m.add(tube(curve([(.68, 2.1, -3.2), (.76, 2.0, -1.6), (.56, 1.75, .2), (.62, 2.4, 2.4)], 14), .04, 6), RL, both=True); bars(m, .88, 2.95, -1.0); m.add(tube([(0, 2.4, -2.0), (0, 2.5, -1.95)], .08, 8), CHROME)
    m.add(tube(curve([(.42, 1.0, -3.0), (.5, 1.6, -2.5), (.4, 2.0, -2.0)], 8), .09, 8), CHROME, both=True); m.add(tube(curve([(.75, 1.2, 2.5), (.6, 1.2, 1.4), (.4, 1.3, .3)], 8), .10, 8), CHROME, both=True); vtwin(m, .9, -.2, .75, NAVY)
    m.add(loft([ring(.5, .2, .1, 2.02), ring(.8, .26, .6, 1.98), ring(.8, .28, 1.2, 2.05), ring(.5, .34, 1.5, 2.3)]), LEATHER); m.add(tube([(.75, 2.7, 3.0), (.75, 3.9, 3.3)], .05, 6), CHROME, both=True); m.add(ball(1, 12, 8, .22, .18, .22).move(.75, 3.95, 3.3), RL, both=True)
    pipe(m, [(.34, 1.2, .0), (.9, 1.1, .6), (1.0, 1.3, 1.8), (1.05, 1.6, 3.4)], .14, CY, 0, 3.1); return m
def trooper():
    f = sit(Figure(2.10, bighead=1.06, female=0, muscle=.8, weight=.5, height=.6, shape=.9, old=.1, race=(.2, .2, .6)), bat=True)
    def helm(f, m):
        c = (0, f.ey[1] + .034, f.ey[2] + .088); m.add(f.onhead(ball(1, 22, 14, .106, .118, .124).move(*c)), CM); m.add(f.onhead(ball(1, 18, 10, .090, .040, .05).move(0, f.ey[1] + .002, f.ey[2] + .008)), Paint("ff2a3a", 1.0, glow=.6)); m.add(f.onhead(tube([(0, .120 * math.cos(t) + .004, -.126 * math.sin(t)) for t in np.linspace(-1.5, 1.0, 14)], .012, 6).move(*c)), RL)
    return rider("trooper", f, dict(top=CM.but(gloss=.6), pants=NAVY, boots=CM.but(gloss=.8), gloves=NAVY, flesh=skin("tan"), collar=NAVY, belt="ff2a3a"), helm, "pipe")

if __name__ == "__main__":
    want = sys.argv[1:]; done = pickle.load(open(STORE, "rb")) if want and os.path.exists(STORE) else {}
    def pair(vehicle, folk, ao=20, reach=1.8, r2=1.2):
        base = [s for s, _ in vehicle.bits]; done[vehicle.name] = vehicle.build(ao=ao, reach=reach)
        for p in folk: r = p.build(ao=16, reach=r2, floor=None, extra=base if p.name[0] == "r" else None); r["at"] = getattr(p, "at", None); done[p.name] = r
    go = lambda n: not want or n in want
    if go("twins"): z = twins(); pair(twin("twin_zip", "e8ff2e", "f4ff9a", "2a2a5c"), z[:1]); pair(twin("twin_zap", "2e8cff", "a0dcff", "f4f0ff"), z[1:])
    if go("mother"):
        pair(truck(), [], 20, 4.0); done["r_mother"] = mother().build(ao=18, reach=2.2, floor=None)
        for a in (armour("plate_side", 6.0, 3.3), armour("plate_end", 6.4, 3.3), rack()): done[a.name] = a.build(ao=14, reach=1.2, floor=None)
    if go("gemma"): pair(gemma_bike(), [gemma()], 24, 1.6)
    if go("redline"): pair(jug(), [], 14, 6.0); done["core"] = core().build(ao=14, reach=1.5, floor=None); done["hatch"] = hatch().build(ao=12, reach=1.5, floor=None); pair(trooper_bike(), trooper())
    pickle.dump(done, open(STORE, "wb")); write_glb(OUT, list(done.values()))
