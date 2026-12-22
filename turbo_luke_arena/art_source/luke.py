#!/usr/bin/env python3
"""Turbo Luke and the Redline jetbike -> art/luke.glb"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import people as pp
from decals import uv
from parts import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "turbo_luke", "art", "luke.glb")

WHITE = Paint("f4f1ff", 0.95); PEARL = Paint("dcd6f5", 0.9); TEAL = Paint("22cfc4", 0.9); GOLD = Paint("ffc22e", 1.0)
CHROME = Paint("ffffff", 2.0); STEEL = Paint("b9b4d6", 2.0); INK = Paint("241a44", 0.5); PINK = Paint("ff2f8a", 0.8)
NEON_T = Paint("35ffe9", 0.5, glow=1.0); NEON_P = Paint("ff4a9c", 0.5, glow=1.0)

def bike():
    m = Model("bike")
    # ---- body: a needle nose swelling to a tank, a narrow waist, then a kicked-up tail
    R = [(.05, .05, -4.35, .78), (.34, .28, -3.7, .82), (.66, .52, -2.9, .89), (.92, .74, -2.1, .97), (1.04, .92, -1.35, 1.05), (.98, .96, -.75, 1.09),
         (.74, .74, -.15, 1.03), (.62, .60, .45, 1.02), (.70, .58, 1.05, 1.10), (.66, .48, 1.65, 1.24), (.44, .32, 2.2, 1.36), (.12, .10, 2.62, 1.44)]
    P = curve([(w, h, z, y)[:3] for w, h, z, y in R], 34); Y = np.interp(P[:, 2], [r[2] for r in R], [r[3] for r in R])
    hull = loft([ring(w, h, z, y, p=2.3, n=24, top=.80) for (w, h, z), y in zip(P, Y)])
    def skin(sh):
        out = []
        for q in sh.f:
            c = sh.v[q].mean(0); y0 = np.interp(c[2], [r[2] for r in R], [r[3] for r in R]); hh = np.interp(c[2], [r[2] for r in R], [r[1] for r in R])
            k = (c[1] - y0) / hh
            out.append(TEAL if k < -.16 else WHITE)
        return out
    m.add(hull, skin)
    # chrome spear down each side, thickest at the front like an old rocket car
    spear = curve([(.10, .80, -4.0), (.36, .83, -3.1), (.485, .90, -2.1), (.535, .97, -1.3), (.43, .97, -.35), (.345, .97, .5), (.36, 1.06, 1.3), (.24, 1.27, 2.05)], 26)
    m.add(tube(spear, np.interp(np.linspace(0, 1, 26), [0, .15, .5, 1], [.012, .05, .036, .010]), 8), CHROME, both=True)
    m.add(tube(spear + np.array([.004, .075, 0]), .013, 6), Paint("ff2f8a", .4, glow=.85), both=True)
    m.add(lathe([(.0, -4.62), (.035, -4.45), (.075, -4.2), (.10, -4.0)], 14).move(0, .795, 0), CHROME)
    # headlight slits
    m.add(ball(.13, 14, 8, 1.0, .55, 2.0).move(.30, .98, -3.05), NEON_T, both=True)
    # air scoop and tank cap
    m.add(cyl(.10, .10, .05, 16, .015, "y").move(0, 1.575, -.95), CHROME)
    m.add(loft([ring(.34, .10, -2.5, 1.27), ring(.46, .20, -2.1, 1.36), ring(.40, .16, -1.6, 1.48), ring(.1, .04, -1.2, 1.55)]), TEAL)
    m.add(box(.30, .11, .05, .01).move(0, 1.34, -2.52), INK)
    # windscreen
    g = []
    for z, w, h in ((-2.02, .16, .02), (-1.86, .52, .28), (-1.62, .70, .47), (-1.42, .74, .55)):
        g.append([(w / 2 * math.sin(t), 1.42 + h * math.cos(t) * .92, z + .16 * (1 - math.cos(t))) for t in np.linspace(-1.45, 1.45, 13)])
    v = [p for r in g for p in r]; f = [[i * 13 + j, i * 13 + j + 1, (i + 1) * 13 + j + 1, (i + 1) * 13 + j] for i in range(3) for j in range(12)]
    m.add(Shape(v, f, 60), Paint("5ff5ea", 1.0, glow=.25)); m.add(tube(g[-1], .018, 6), CHROME)
    # bars, mirrors, dials
    m.add(tube(curve([(0, 1.60, -1.05), (.24, 1.66, -1.02), (.44, 1.72, -.86), (.66, 1.68, -.64)], 14), .032, 8), CHROME, both=True)
    m.add(tube([(.50, 1.71, -.80), (.68, 1.675, -.62)], .052, 10), INK, both=True)
    m.add(cyl(.10, .10, .04, 18, .01).rot(x=-48).move(.0, 1.70, -1.12), CHROME)
    # seat with piping
    seat = loft([ring(.44, .16, -.42, 1.44), ring(.56, .20, -.05, 1.39), ring(.60, .20, .45, 1.38), ring(.56, .20, .95, 1.47), ring(.44, .20, 1.22, 1.62), ring(.28, .10, 1.36, 1.72)])
    m.add(seat, Paint("2b2058", .45)); m.add(tube(curve([(.25, 1.43, -.35), (.31, 1.38, .1), (.32, 1.39, .6), (.27, 1.52, 1.1), (.14, 1.70, 1.34)], 14), .018, 6), GOLD, both=True)
    # tail fins off a 1959 Cadillac, with bullet lights
    fin = [(.95, 1.22), (1.45, 1.38), (1.95, 1.56), (2.42, 1.70), (2.74, 1.72), (2.68, 1.58), (2.42, 1.42), (2.10, 1.28), (1.5, 1.16)]
    m.add(plate(fin, .075, .022, 2).rot(z=-24).move(.0, .07, 0).move(-.02), WHITE, both=True)
    m.add(lathe([(.0, 2.98), (.055, 2.86), (.075, 2.70), (.06, 2.55)], 14, cap=False).move(.66, 1.45, -.08), Paint("ff3d7f", 1.0, glow=1.0), both=True)
    m.add(torus(.075, .018, 18, 8).move(.66, 1.45, 2.60), CHROME, both=True)
    m.add(lathe([(.02, 1.9), (.06, 2.2), (.085, 2.6), (.07, 2.72)], 14).move(.66, 1.45, -.08), CHROME, both=True)
    # little third jet under the tail
    m.add(lathe([(.20, 1.55), (.25, 1.8), (.24, 2.2), (.20, 2.34)], 18, cap=False).move(0, .96, 0), STEEL.but(heat=.35))
    m.add(lathe([(.20, 2.34), (.15, 2.1), (.0, 1.95)], 18, cap=False).move(0, .96, 0), Paint("ff9a3c", .3, glow=1.0))
    # ---- turbines
    for sx in (1, -1):
        T = Model("t"); X = 1.20; Yt = .72; Z = .80  # Z shrinks the whole turbine
        T.add(lathe([(.62, -1.42), (.70, -1.50), (.78, -1.42), (.80, -1.28), (.76, -1.18)], 36, cap=False), GOLD)
        T.add(lathe([(.62, -1.42), (.60, -1.1), (.58, -.75)], 32, cap=False), Paint("7d74a8", .8))
        T.add(lathe([(.585, -.80), (.0, -.78)], 32, cap=False), Paint("1a1236", .2))
        T.add(lathe([(.785, -1.24), (.845, -.95), (.865, -.55)], 36, cap=False), WHITE)
        band = lathe([(.872, -.55), (.872, -.18), (.862, .10)], 36, cap=False)
        fuv = []
        for q in band.f:
            r = []
            a0 = math.atan2(*band.v[q].mean(0)[:2])
            for i in q:
                p = band.v[i]; a = math.atan2(p[0], p[1])
                if a - a0 > math.pi: a -= 2 * math.pi
                if a - a0 < -math.pi: a += 2 * math.pi
                k = (a - a0) + (a0 % (math.pi / 4)); r.append(uv("blue", min(max(k / (math.pi / 4) * .5, 0), 1) * .999, (p[2] + .56) / .67 * .25))
            fuv.append(r)
        band.fuv = fuv
        T.add(band, Paint("ffc22e", .85))
        T.add(lathe([(.868, .10), (.885, .13), (.885, .22), (.860, .25)], 36, cap=False), TEAL)
        # hot end: overlapping petals that redden with heat
        n = 48
        def petal(r, z0, z1, k): return lathe([(r, z0), (r * k, z1)], n, cap=False)
        prof = [(.855, .25), (.83, .70), (.77, 1.25), (.69, 1.85), (.62, 2.30)]
        hot = lathe(prof, n, cap=False)
        ang = np.arctan2(hot.v[:, 1], hot.v[:, 0]); k = np.round((ang / (2 * math.pi) % 1) * n).astype(int) % 4
        hot.v[:, :2] *= np.where(k == 0, .955, 1.0)[:, None]; hot.smooth = 20
        T.add(hot, Paint("a59fc4", 1.7, heat=lambda p: np.interp(p[2], [.24, .9, 2.2], [.05, .62, 1.0])))
        for z, r in ((.72, .845), (1.28, .785), (1.86, .705)): T.add(torus(r, .020, 36, 6).move(0, 0, z), STEEL.but(heat=.7))
        T.add(lathe([(.62, 2.30), (.60, 2.35), (.555, 2.30), (.50, 1.9), (.44, 1.5)], 32, cap=False), Paint("8a80aa", 1.2, heat=1.0))
        T.add(lathe([(.46, 1.62), (.0, 1.60)], 28, cap=False), Paint("ffb14a", .2, glow=1.0))
        T.add(lathe([(.20, 1.5), (.16, 1.75), (.0, 2.12)], 18, cap=False), Paint("7a7098", 1.2, heat=1.0))
        # fan
        F = Model("f")
        for i in range(16):
            b = loft([[(.10, y0, z) for y0, z in ((-.045, .0), (.045, .06))] + [(.10, .05, .075), (.10, -.04, .015)],
                      [(.58, y0, z) for y0, z in ((-.11, -.02), (.09, .16))] + [(.58, .10, .175), (.58, -.10, -.005)]]).move(0, 0, -1.12)
            F.add(b.rot(z=360 * i / 16), CHROME if i % 2 else STEEL)
        F.add(lathe([(.0, -1.50), (.07, -1.40), (.13, -1.22), (.15, -1.02)], 20, cap=False), GOLD)
        for sh, pt in F.bits: T.add(sh, pt.but(part=3, uv=(X * sx / 4, Yt / 4)))
        # glowing hover strip underneath
        T.add(loft([ring(.10, .05, -.9, -.86), ring(.20, .06, -.3, -.885), ring(.20, .06, .3, -.88), ring(.10, .05, .7, -.84)]), NEON_T)
        # stub wing to the body
        w = loft([[(x, y0 + dy, z) for z, dy in ((z0, 0), (z0 + .25, .06), (z1 - .2, .045), (z1, 0), (z1 - .2, -.03), (z0 + .25, -.045))] for x, y0, z0, z1 in ((-1.22, .34, -.62, .80), (-.95, .22, -.62, .80), (-.70, .12, -.58, .78))])
        T.add(w if sx > 0 else w.mirror(), TEAL)
        for sh, pt in T.bits:
            m.add(sh.scale(Z, Z, .98).move(X * sx, Yt, 0), pt)
    # ---- pictures: script on the nose, number on the fins, nose art on the tank
    for sx in (1, -1):
        d = decal("redline", 1.36, .34, sx < 0).rot(x=-6).move(1.0 * sx, 1.13, -2.12); m.add(wrap(d, hull, .010, (-sx, 0, 0)), WHITE)
        d = decal("girl", .44, .44, sx < 0).move(1.0 * sx, 1.30, -1.02); m.add(wrap(d, hull, .010, (-sx, -.35, 0)), WHITE)
    f = plate(fin, .075, 0).rot(z=-24).move(-.02, .07, 0)
    for sx in (1, -1):
        d = decal("seven", .40, .20, sx < 0).move(1.0 * sx, 1.40, 1.98)
        t = f if f.v[:, 0].mean() * sx > 0 else f.mirror()
        m.add(wrap(d, t, .008, (-sx, 0, 0)), WHITE)
    return m

def rider():
    S = 1.46
    b = pp.Body(female=0, muscle=.80, weight=.45, height=.62, shape=.95, old=.03, race=(.10, .15, .75), scale=S, bighead=1.12,
                more={"expression/units/caucasian/mouth-corner-puller": .8, "chin/chin-jaw-drop-decr": .3, "chin/chin-prominent-incr": .4})
    b.turn("root", x=-16)
    for k, a in (("spine05", -5), ("spine04", -6), ("spine03", -6), ("spine02", -5), ("spine01", -3), ("neck01", 6), ("neck02", 6), ("neck03", 6), ("head", 13)): b.turn(k, x=a)
    b.off = np.array([0, 1.58, .52]) - b.h["root"]
    for s, sx in (("L", -1), ("R", 1)):
        b.reach("upperarm01." + s, "lowerarm01." + s, "wrist." + s, (sx * .60, 1.80, -.54), (sx * 1.35, 1.60, .10))
        b.point("wrist." + s, (sx * -.05, -.25, -1), "finger3-1." + s); b.grip(s, 58)
        b.reach("upperleg01." + s, "lowerleg01." + s, "foot." + s, (sx * .46, .90, .92), (sx * .85, 2.0, -1.6))
        b.point("foot." + s, (sx * .10, -.30, -1), "toe1-1." + s)
    v = b.posed(); F = b.faces(); rule = b.rule
    arm = rule(["upperarm*", "lowerarm*"]); hand = rule(["wrist*", "metacarpal*", "finger*"]); leg = rule(["upperleg*", "lowerleg*"]); foot = rule(["foot*", "toe*"])
    head = rule(["head", "jaw", "special*", "oris*", "levator*", "orbic*", "ocul*", "tempor*", "risor*", "tongue*", "eye*", "neck03"]); neck = rule(["neck*"])
    torso = rule(["spine*", "clavicle*", "shoulder*", "breast*"]); hip = rule(["root", "pelvis*"])
    fa = np.array([q[:4] for q in F]); fm = lambda a: a[fa].mean(1)
    rest = b.v / S
    m = Model("rider"); m.body = b
    # jacket: loose at the waist, big at the shoulders
    low = fm(rest[:, 1]); isarm = fm(arm + rule(["shoulder01*"])) > .5
    jk = [F[i] for i in np.where((fm(torso + arm + hip) > .55) & (fm(hand) < .55) & (fm(neck + head) < .5) & (isarm | (low > .985)))[0]]
    o = np.full(len(v), .052); o += .035 * np.exp(-((rest[:, 1] - 1.03) / .05) ** 2) * (arm < .3); o += .03 * rule(["shoulder01*", "upperarm01*"])
    jacket = decimate(pp.shell(b, v, jk, o, 5, .03), .42)
    src = pp.nearest
    def cloth(sh):
        c = np.array([sh.v[q].mean(0) for q in sh.f]); j = src(c, v); r = rest[j]; out = []
        for i in range(len(sh.f)):
            x, y, z = r[j[i] * 0 + i] if False else rest[j[i]]
            if arm[j[i]] > .5:
                e = np.linalg.norm(rest[j[i]] - b.h["upperarm01.L" if x < 0 else "upperarm01.R"] / S)
                out.append(TEAL.but(gloss=.55) if e < .13 else (GOLD.but(gloss=.6) if e < .155 else (GOLD.but(gloss=.6) if e > .505 else Paint("f6f1ff", .55))))
            else: out.append(TEAL.but(gloss=.55) if y > 1.475 else (PINK.but(gloss=.5) if y < 1.05 else Paint("f6f1ff", .55)))
        return out
    m.add(jacket, cloth)
    hoop = lambda *a, **k: band(b, S, *a, **k)
    m.add(hoop("spine05", 1.012, .172, .138, .040, .012), PINK.but(gloss=.6)); m.add(hoop("spine05", 1.040, .178, .142, .014, .012), GOLD)
    # winged bolt across the back
    t = BVHTree.FromPolygons([Vector(p) for p in jacket.v], jacket.f)
    r, tt = b.G["spine01"]; mid = r @ (np.array([0, 1.335, .10]) * S) + tt; ax, up, back = r @ [1, 0, 0], r @ [0, 1, 0], r @ [0, 0, 1]
    d = decal("luke", .66, .66).rot(y=-90)
    for i, p in enumerate(d.v):
        q = mid + ax * p[0] + up * p[1] + back * .6; h = t.ray_cast(Vector(q), Vector(-back), 2.0)
        d.v[i] = np.array(h[0]) + back * .012 if h[0] is not None else q - back * .6
    m.add(d, WHITE.but(gloss=.5))
    # trousers and boots
    tr = [F[i] for i in np.where((fm(leg + hip + torso) > .5) & (low < 1.03) & (low > .30) & ~isarm)[0]]
    trousers = decimate(pp.shell(b, v, tr, .022, 3, .02), .34)
    side = lambda c, j: abs(rest[j][2]) < .035 and abs(rest[j][0]) > .13 and rest[j][1] < .95
    m.add(trousers, lambda sh: [(TEAL.but(gloss=.5) if side(c, k) else Paint("2c2468", .5)) for c, k in ((sh.v[q].mean(0), src(sh.v[q].mean(0), v)) for q in sh.f)])
    bt = [F[i] for i in np.where((fm(leg + foot) > .5) & (low < .40))[0]]
    o = np.full(len(v), .034); o += .03 * np.exp(-((rest[:, 1] - .39) / .03) ** 2)
    boots = decimate(pp.shell(b, v, bt, o, 9, .03), .26)
    m.add(boots, lambda sh: [(INK if rest[k][1] < .022 else Paint("f4f1ff", .85)) for k in (src(sh.v[q].mean(0), v) for q in sh.f)])
    for sd, sx in (("L", -1), ("R", 1)):
        k0, a0 = b.h["lowerleg01." + sd] / S, b.h["foot." + sd] / S; c = k0 + (a0 - k0) * .30
        m.add(hoop("lowerleg02." + sd, c[1], .064, .068, .024, c[2] + .012, c[0]), GOLD.but(gloss=.7))
    gl = [F[i] for i in np.where(fm(hand) > .5)[0]]
    m.add(decimate(pp.shell(b, v, gl, .012, 1, 0), .30), Paint("8a5a34", .55))
    for s, sx in (("L", -1), ("R", 1)):
        w, e = b.where("wrist." + s), b.where("lowerarm01." + s); u = (e - w) / np.linalg.norm(e - w)
        m.add(tube([w - u * .02, w + u * .06, w + u * .16], [.075, .088, .118], 14, cap=False), Paint("8a5a34", .55))
    # head
    hd = [F[i] for i in np.where(fm(head + neck) > .5)[0]]
    face = decimate(pp.shell(b, v, hd, .0, 0, 0), .40)
    R, tt = b.G["head"]; H = lambda x, y, z: R @ (np.array([x, y, z]) * S) + tt
    eye = (b.where("eye.L") + b.where("eye.R")) / 2; ey = (np.linalg.inv(R) @ (eye - tt)) / S
    m.eye = ey
    lipc = rest[np.unique([i for q in F for i in q])]
    m.add(face, lambda sh: [(Paint("c8604e", .5) if (abs(rest[k][0]) < .026 and abs(rest[k][1] - (ey[1] - .073)) < .010 and rest[k][2] < ey[2] + .012) else Paint("f0b088", .45)) for k in (src(sh.v[q].mean(0), v) for q in sh.f)])
    def local(sh):
        sh.v = (sh.v * S) @ R.T + tt; return sh
    c = np.array([0, ey[1] + .032, ey[2] + .088])
    # silver helmet with a crest, ear flaps and a rolled edge
    hel = ball(1, 28, 18, .104, .118, .124)
    keep = [q for q in hel.f if hel.v[q].mean(0)[1] > -.028 + .062 * max(0, -hel.v[q].mean(0)[2] / .124) - .055 * max(0, hel.v[q].mean(0)[2] / .124)]
    hel = clean(Shape(hel.v, keep, 60)); m.add(local(hel.copy().move(*c)), Paint("e6e2ff", 2.0))
    rim = [(.106 * math.sin(t), -.028 + .062 * max(0, math.cos(t)) - .055 * max(0, -math.cos(t)), -.126 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 33)]
    m.add(local(tube(rim, .0065, 7, cap=False).move(*c)), GOLD)
    crest = [(.0, .120 * math.cos(t) + .004, -.126 * math.sin(t)) for t in np.linspace(-1.35, 1.05, 18)]
    m.add(local(tube(crest, np.interp(np.linspace(0, 1, 18), [0, .5, 1], [.006, .013, .006]), 8).move(*c)), TEAL)
    for sx in (1, -1): m.add(local(ball(1, 14, 8, .018, .040, .032).move(c[0] + .098 * sx, c[1] - .050, c[2] + .010)), Paint("e6e2ff", 2.0)); m.add(local(cyl(.017, .017, .012, 14, .003, "x").move(c[0] + .116 * sx, c[1] - .046, c[2] + .010)), TEAL)
    # goggles: down over his eyes, he's working
    for sx in (1, -1):
        g = lathe([(.026, -.020), (.034, -.016), (.036, -.004), (.034, .012)], 20, cap=False).scale(1.0, .86, 1).rot(y=-14 * sx).move(.034 * sx, ey[1] + .001, ey[2] - .024)
        m.add(local(g), GOLD); m.add(local(ball(1, 16, 8, .029, .025, .012).rot(y=-14 * sx).move(.034 * sx, ey[1] + .001, ey[2] - .040)), Paint("ffb347", 1.0, glow=.35))
    m.add(local(box(.022, .010, .012, .003).move(0, ey[1] + .003, ey[2] - .040)), GOLD)
    st = [(.1115 * math.sin(t), .0 - .012 * abs(math.sin(t)), -.128 * math.cos(t) + .000) for t in np.linspace(.62, 2 * math.pi - .62, 24)]
    m.add(local(tube(st, .0115, 6, flat=.35).move(0, ey[1] + .004, c[2])), Paint("5a3a22", .5))
    # brown hair escaping at the back
    rng = np.random.default_rng(4)
    for i in range(9):
        a = (i - 4) * .30; p0 = np.array([.088 * math.sin(a), -.070, .100 * math.cos(a)]) + c
        p = curve([p0, p0 + [.010 * math.sin(a), -.030, .016], p0 + [.02 * math.sin(a) + rng.uniform(-.006, .006), -.058 - rng.uniform(0, .012), .036]], 5)
        m.add(local(tube(p, [.017, .018, .014, .009, .002], 6)), Paint("5a3018", .6))
    # the scarf's knot; the tail is cloth, moved by the game
    n0 = b.where("neck01"); n1 = b.where("neck03"); u = (n1 - n0) / np.linalg.norm(n1 - n0)
    k = Matrix.Rotation(0, 3, "X"); q = Vector((0, 1, 0)).rotation_difference(Vector(u)).to_matrix()
    for h, r0, r1, tw in ((.01, .125, .050, 0), (.055, .115, .048, 1.2), (.098, .100, .036, 2.0)):
        t = torus(r0, r1, 26, 8, "y"); a = np.arctan2(t.v[:, 2], t.v[:, 0]); t.v[:, 1] += .014 * np.sin(2 * a + tw)
        t.v = (t.v * np.array([1, 1, 1.08])) @ np.array(q).T + n0 + u * h; m.add(t, Paint("1fd8cc", .5))
    m.neck = n0 + u * .05
    return m

def jet():
    """the flame's shape: 1 long, 1 wide at the nozzle. jet.gdshader does the burning"""
    s = lathe([(.86, .0), (1.0, .06), (1.02, .16), (.90, .34), (.66, .58), (.36, .82), (.03, 1.0)], 18, cap=False)
    s.fuv = [[((math.atan2(s.v[i][1], s.v[i][0]) / (2 * math.pi)) % 1, s.v[i][2]) for i in q] for q in s.f]
    m = Model("jet"); m.add(s, WHITE); return m

if __name__ == "__main__":
    a, r = bike(), rider()
    print("bike", a.tris(), "rider", r.tris(), "scarf from", np.round(r.neck, 2))
    ex = [s for s, _ in a.bits]; er = [s for s, _ in r.bits]
    write_glb(OUT, [a.build(ao=32, extra=er), r.build(ao=32, extra=ex), jet().build(ao=0)])
