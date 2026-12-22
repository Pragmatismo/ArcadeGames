"""A dressed rider: a posed body plus clothes, boots, hair and whatever is on the head."""
from parts import *
import people as pp

HEAD = ["head", "jaw", "special*", "oris*", "levator*", "orbic*", "ocul*", "tempor*", "risor*", "tongue*", "eye*"]

class Figure:
    def __init__(s, S, **body):
        s.S = S; s.b = pp.Body(scale=S, **body); s.F = s.b.faces(); s.fa = np.array([q[:4] for q in s.F]); s.rest = s.b.v / S
    def pose(s):
        b = s.b; s.v = b.posed(); r = b.rule
        s.arm = r(["upperarm*", "lowerarm*"]); s.hand = r(["wrist*", "metacarpal*", "finger*"]); s.leg = r(["upperleg*", "lowerleg*"]); s.foot = r(["foot*", "toe*"])
        s.head = r(HEAD); s.neck = r(["neck*"]); s.torso = r(["spine*", "clavicle*", "shoulder*", "breast*"]); s.hip = r(["root", "pelvis*"]); s.sh = r(["shoulder01*"])
        R, t = b.G["head"]; s.HR, s.Ht = R, t
        s.ey = (np.linalg.inv(R) @ ((b.where("eye.L") + b.where("eye.R")) / 2 - t)) / s.S
        top = s.rest[np.where(s.head > .9)[0]]; s.crown = top[:, 1].max(); s.back = top[:, 2].max(); s.wide = top[:, 0].max()
        return s
    def fm(s, a): return a[s.fa].mean(1)
    def pick(s, mask): return [s.F[i] for i in np.where(mask)[0]]
    def wear(s, faces, off, ratio, rounds=3, lip=.02): return decimate(pp.shell(s.b, s.v, faces, off, rounds, lip), ratio)
    def by_rest(s, fn):
        """a paint job decided by where each face sits on the resting body: fn(x, y, z, nearest vertex)"""
        return lambda sh: [fn(*s.rest[k], k) for k in (pp.nearest(sh.v[q].mean(0), s.v) for q in sh.f)]
    def onhead(s, sh):
        """head space: metres before scaling, same axes as the resting head"""
        sh.v = (sh.v * s.S) @ s.HR.T + s.Ht; return sh
    def band(s, *a, **k): return band(s.b, s.S, *a, **k)

    # ---- outfit
    def dress(s, m, top, pants, boots, gloves, flesh, sleeves=True, collar=None, belt="d9a441", detail=1.0, skip=None, midriff=False, shorts=False, lips="b8443c"):
        """skip: 'R' leaves the right arm out, so it can swing on its own"""
        fm = s.fm; y = fm(s.rest[:, 1]); x = fm(s.rest[:, 0]); isarm = fm(s.arm + s.sh) > .5
        gone = (fm(s.arm + s.hand) > .5) & (x > 0) if skip == "R" else np.zeros(len(y), bool)
        hem = 1.10 if midriff else .985
        body = (fm(s.torso + s.arm + s.hip) > .55) & (fm(s.hand) < .55) & (fm(s.neck + s.head) < .5) & ~gone
        shell = body & ((isarm & sleeves) | (~isarm & (y > hem)))
        o = np.full(len(s.v), .050 * s.S / 1.46); o += .02 * s.S * s.sh
        m.add(s.wear(s.pick(shell), o, .30 * detail, 5, .03), top)
        bare = body & ~shell & (y > .93)
        if bare.any(): m.add(s.wear(s.pick(bare), .004, .30 * detail, 0, 0), flesh)
        legs = (fm(s.leg + s.hip + s.torso) > .5) & (y < 1.03) & (y > .30) & ~isarm
        if shorts:
            m.add(s.wear(s.pick(legs & (y > .80)), .022 * s.S, .34 * detail, 2, .02), pants); m.add(s.wear(s.pick(legs & (y <= .82)), .006, .30 * detail, 0, 0), flesh)
        else: m.add(s.wear(s.pick(legs), .018 * s.S, .26 * detail, 3, .02), pants)
        m.add(s.band("spine05", 1.005, .172, .140, .022 * s.S, .012), belt if isinstance(belt, Paint) else Paint(belt, .9))
        m.add(s.wear(s.pick((fm(s.leg + s.foot) > .5) & (y < .42)), .024 * s.S, .18 * detail, 9, .03), boots)
        for sd in "LR":
            k0, a0 = s.b.h["lowerleg01." + sd] / s.S, s.b.h["foot." + sd] / s.S; c = k0 + (a0 - k0) * .28
            m.add(s.band("lowerleg02." + sd, c[1], .066, .070, .016 * s.S, c[2] + .012, c[0], 16), STEEL)
        m.add(s.wear(s.pick((fm(s.hand) > .5) & ~gone), .008 * s.S, .20 * detail, 1, 0), gloves)
        face = s.wear(s.pick(fm(s.head + s.neck) > .5), .0, .26 * detail, 0, 0); ey = s.ey
        def f(px, py, pz, k): return Paint(lips, .6) if abs(px) < .027 and abs(py - (ey[1] - .072)) < .011 and pz < ey[2] + .012 else flesh
        m.add(face, s.by_rest(f))
        if collar is not None: m.add(s.band("spine01", 1.555, .085, .080, .030 * s.S, -.005, flat=.7), collar)
    def swinging_arm(s, sleeve, glove, flesh=None, detail=1.0):
        """the right arm by itself, measured from its shoulder"""
        fm = s.fm; x = fm(s.rest[:, 0]); a = Model("bat")
        a.add(s.wear(s.pick((fm(s.arm + s.sh) > .5) & (fm(s.hand) < .55) & (x > 0)), .030 * s.S if flesh is None else .006, .26 * detail, 4 if flesh is None else 0, .02), sleeve if flesh is None else flesh)
        a.add(s.wear(s.pick((fm(s.hand) > .5) & (x > 0)), .008 * s.S, .24 * detail, 1, 0), glove)
        return a
    def spikes(s, m, paint, n=4, bones=("shoulder01.L", "shoulder01.R"), long=.16):
        for bn in bones:
            sx = -1 if bn.endswith("L") else 1; r, t = s.b.G[bn]; c = s.b.h["upperarm01." + bn[-1]] / s.S + np.array([sx * -.01, .045, 0])
            m.add(self_place(ball(.075 * s.S, 14, 8, 1.15, .62, 1.0).rot(z=-sx * 32), r, r @ (c * s.S) + t), paint)
            for i in range(n):
                a = (i - (n - 1) / 2) * .62; d = np.array([sx * .52, .80, math.sin(a) * 1.0]); d /= np.linalg.norm(d); p = c + d * np.array([.075, .05, .075])
                q = Vector((0, 0, 1)).rotation_difference(Vector(r @ d)).to_matrix()
                sp = cyl(.022 * s.S, .001, long * s.S * .62, 8, 0).move(0, 0, long * s.S * .27); sp.v = sp.v @ np.array(q).T + r @ (p * s.S) + t; m.add(sp, STEEL)

    # ---- heads
    def cap(s, m, paint, grow=1.0, low=.0):
        """a close-fitting skull cap, the base for hair"""
        c = np.array([0, s.ey[1] + .034, s.ey[2] + .088]); h = ball(1, 22, 14, .083 * grow, .102 * grow, .105 * grow)
        keep = [q for q in h.f if h.v[q].mean(0)[1] > -.02 + .075 * max(0, -h.v[q].mean(0)[2] / .105) - (.07 + low) * max(0, h.v[q].mean(0)[2] / .105)]
        m.add(s.onhead(clean(Shape(h.v, keep, 60)).move(*c)), paint); return c
    def shades(s, m, paint, frame=None):
        for sx in (1, -1):
            m.add(s.onhead(ball(1, 14, 8, .031, .022, .010).rot(y=-13 * sx, z=-7 * sx).move(.033 * sx, s.ey[1] - .001, s.ey[2] - .027)), paint)
            m.add(s.onhead(tube([(.062 * sx, s.ey[1] + .006, s.ey[2] - .018), (.078 * sx, s.ey[1] + .010, s.ey[2] + .075)], .0035, 5)), frame or paint)
        m.add(s.onhead(tube([(-.012, s.ey[1] + .005, s.ey[2] - .034), (.012, s.ey[1] + .005, s.ey[2] - .034)], .004, 5)), frame or paint)
    def goggles(s, m, lens, frame, strap, up=0.0):
        for sx in (1, -1):
            g = lathe([(.026, -.018), (.034, -.014), (.035, .0), (.033, .012)], 16, cap=False).scale(1, .86, 1).rot(y=-14 * sx).move(.034 * sx, s.ey[1] + up, s.ey[2] - .022 + up * .12)
            m.add(s.onhead(g), frame); m.add(s.onhead(ball(1, 12, 7, .028, .024, .011).rot(y=-14 * sx).move(.034 * sx, s.ey[1] + up, s.ey[2] - .036 + up * .12)), lens)
        c = s.ey[2] + .088; m.add(s.onhead(tube([(.093 * math.sin(t), -.010 * abs(math.sin(t)), -.112 * math.cos(t)) for t in np.linspace(.6, 2 * math.pi - .6, 20)], .010, 6, flat=.35).move(0, s.ey[1] + up + .003, c)), strap)
    def locks(s, m, paint, n=16, long=.42, spread=1.0, lift=.05, wave=.03, r=.026, seed=1, low=-.05):
        """big hair, streaming back in the wind"""
        c = s.cap(m, paint, 1.05); g = np.random.default_rng(seed)
        for i in range(n):
            a = (i / (n - 1) - .5) * 2.7; top = i % 3
            p0 = c + np.array([math.sin(a) * .078, .072 * math.cos(a * .7) - .03 * top + low * abs(math.sin(a)), .012 + .045 * math.cos(a) + .02 * top]); L = long * g.uniform(.72, 1.1); w = g.uniform(0, 6.28); pts = []
            for k in range(8):
                u = k / 7; pts.append(p0 + np.array([math.sin(a) * spread * .09 * u + wave * math.sin(w + u * 7) * u, lift * math.sin(u * 2.4) - .10 * u * u + wave * .8 * math.cos(w + u * 6) * u, L * u]))
            m.add(s.onhead(tube(curve(pts, 11), np.interp(np.linspace(0, 1, 11), [0, .2, .65, 1], [r * .7, r * 1.15, r * .85, .002]), 7)), paint)
    def mohawk(s, m, paint, n=7, high=.13):
        c = np.array([0, s.ey[1] + .034, s.ey[2] + .088])
        for i in range(n):
            t = -.95 + i * 2.5 / (n - 1); p = np.array([0, .098 * math.cos(t), .100 * math.sin(t)]); d = np.array([0, math.cos(t), math.sin(t) + .35]); d /= np.linalg.norm(d); h = high * (1 - .10 * abs(i - 2.5))
            m.add(s.onhead(loft([ring(.018, .056, 0), ring(.013, .048, h * .5), ring(.002, .008, h)]).rot(x=0).bend(lambda x, y, z, p=p, d=d: tuple(c + p + d * z + np.array([x, 0, 0]) + np.array([0, -d[2], d[1]]) * y))), paint)
    def beard(s, m, paint, long=.13, n=9):
        for i in range(n):
            a = (i / (n - 1) - .5) * 2.6; p0 = np.array([math.sin(a) * .056, s.ey[1] - .092 + .03 * abs(math.sin(a)), s.ey[2] + .030 - .032 * math.cos(a)])
            m.add(s.onhead(tube(curve([p0, p0 + [math.sin(a) * .012, -long * .5, -.004 * math.cos(a)], p0 + [math.sin(a) * .006, -long * (1 - .35 * abs(math.sin(a))), .02]], 6), [.014, .021, .020, .015, .009, .002], 7)), paint)

def self_place(sh, R, t): sh.v = sh.v @ np.asarray(R).T + t; return sh
