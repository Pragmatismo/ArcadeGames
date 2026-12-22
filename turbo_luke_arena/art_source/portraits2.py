#!/usr/bin/env python3
"""The rest of the cast: the Sparkplug Twins, Big Bertha's Mother and Commander Redline. Works just like portraits.py:
usage: portraits2.py zip [test]"""
from portraits import *
import portraits as A
NH = 19000

def zapped(f, n=NH, clumps=95, long=.15, seed=2, m=None, tips=None, up=.22):
    """hair that has just had two thousand volts through it: bolts of it, standing straight out"""
    g = np.random.default_rng(seed); c = f.sc.c; G = f.sc.roots(clumps * 6, seed); keep = [G[0]]
    for r in G[1:]:
        if min(np.linalg.norm(r - k) for k in keep) > .0125: keep.append(r)
    G = np.array(keep); T = np.linspace(0, 1, 26); paths = []
    for r in G:
        d = (r - c) / f.sc.rad; d = d / np.linalg.norm(d); d = d + np.array([0, up, .10]) + g.normal(0, .12, 3); d[2] = max(d[2], -.55 if d[1] > .6 else -.1); d /= np.linalg.norm(d); k = np.cross(d, g.normal(0, 1, 3)); k /= np.linalg.norm(k); L = long * g.uniform(.6, 1.3); w = g.uniform(.008, .015)
        z = np.interp(T, [0, .22, .36, .52, .66, .82, 1], [0, 1, -.7, .9, -.8, .6, 0]) * w; paths.append(r + np.outer(T, d) * L + np.outer(z, k))
    paths = np.array(paths); from scipy.spatial import cKDTree
    r = f.sc.roots(n, seed + 3); _, idx = cKDTree(G).query(r); out, tip = [], []
    for i in range(n):
        p = paths[idx[i]]; k = (1 - T[:, None]) ** .9 * .75 + .05; j = g.normal(0, .0011, 3); P = p + (r[i] - G[idx[i]]) * k + np.outer(T * (1 - T * .5), j * 2.2); q = f.to(P[: int(26 * g.uniform(.75, 1))]); (tip if g.random() < .28 else out).append(q)
    hairs(out, (.00034, .00014), m); hairs(tip, (.00034, .00014), tips or m)
def slick(f, m, n=NH // 2, tight=.02, back=.095, seed=6, where=None):
    """combed flat, straight back"""
    g = np.random.default_rng(seed); c = f.sc.c; G = f.sc.roots(420, seed, where); paths = []
    for r in G:
        q = r - c; P = np.array([q + (np.array([math.copysign(.004, q[0]), -.010 - .2 * max(-q[1], 0) + .10 * (1 - t_) * max(q[1], 0), back]) * t_) for t_ in np.linspace(0, 1, 40)]); n_ = P / np.array([.084, .103, .108]); P = P / np.linalg.norm(n_, axis=1)[:, None] * (1.02 + .03 * g.random()); paths.append(f.to(P + c))
    hairs(fill(f.sc, G, np.array(paths), n, seed + 2, .75, .0009, where), (.00030, .00013), m)
def body_of(f): return f.rest.T, f.b.h["upperarm01.L"][1], f.b.h["neck01"][2], (f.fm(f.torso + f.arm) > .4) & (f.fm(f.hand) < .5) & (f.fm(f.headw) < .3)
def arms(b, w=.08):
    for sd, sx in (("L", -1), ("R", 1)): b.frames(); q = b.where("upperarm01." + sd); b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, q + np.array([sx * w, -.48, -.06]), q + np.array([sx * .6, -.4, .5]))

def twin(mouth, blink, fem, sx_, tone, lips, hair, tips, suit, trim_, lens, lp, seed):
    """mad as a box of fuses. Odd goggles, enormous grin, hair by lightning"""
    def pose(b):
        for k, x, y, z in (("spine01", 2, 7 * sx_, 3 * sx_), ("neck01", 0, 5 * sx_, 4 * sx_), ("head", 7, 8 * sx_, 11 * sx_)): b.turn(k, x=x, y=y, z=z)
        arms(b)
    more = {"head/head-oval": .5, "head/head-triangular": .45, "chin/chin-width-decr": .5, "nose/nose-point-up": .7, "nose/nose-scale-horiz-decr": .3, "mouth/mouth-scale-horiz-incr": .75, "mouth/mouth-dimples-in": .6, **_pair(cheek__cheek_bones_incr=.8, eyes__eye_scale_incr=1.0, eyes__eye_height2_incr=1.0, eyes__eye_height1_incr=.6, cheek__cheek_volume_decr=.5, ears__ear_scale_incr=.4) , **_talk(mouth, blink, 1.0),
            CC + "mouth-corner-puller": 1.0 - .3 * mouth, CC + "mouth-upward-retraction": .42, CC + "mouth-retraction": .34, CC + "mouth-part-later": .3, CC + "mouth-open": max(mouth, .12), CC + "eyebrows-left-up": .9, CC + "eyebrows-right-up": .5}
    more = {k: v for k, v in more.items() if not k.startswith("ears/")}
    f = setup(Head(pose, female=fem, muscle=.45, weight=.30, height=.6, shape=.8, old=.05, race=(.08, .22, .70), cup=.3, firm=.6, more=more)); f.sc = Scalp(f, -.004); e = f.sc.e; eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([.10 * sx_, -.04, -2.6])
    A._face(f, tone, lips, "6a4a9a" if fem else "a0684a", "e0503c", "50d8e0" if fem else "8ad030", cam, "6a5a20" if fem else "2a4a7a", arch=.005, thick=1.0, lash=1.1 if fem else .4, liner=bool(fem), blink=blink, big=.34, drop=.006, tuck=.004, scalp="b0a060" if fem else "3a5a80")
    zapped(f, seed=seed, m=hair_mat(0, 0, .3, hair, .25), tips=hair_mat(0, 0, .3, tips, .1))
    # goggles that don't match, pushed up just enough to show both mad eyes
    G, B, D = mat("brass", "d8a040", .22, 1.0), mat("strap", "2a1a4a", .5), mat("rub", "1a1030", .4); gy, gz = e[1] + .062, e[2] - .008
    for sx, k in ((-1, 1.32), (1, .92)):
        g = lathe([(.0245, -.014), (.0310, -.015), (.0355, -.010), (.0360, .002), (.0340, .012), (.0300, .018)], 48, cap=False); g.smooth = 60; solid(onhead(f, g.scale(k, k, 1).rot(x=-26, y=-14 * sx).move(.037 * sx, gy, gz - .018)), G if sx < 0 else mat("steel", "c8d0f0", .2, 1.0)); solid(onhead(f, ball(1, 32, 16, .0265 * k, .0265 * k, .008).rot(x=-26, y=-14 * sx).move(.037 * sx, gy, gz - .026)), mat("lens", lens, .06, 0, coat=1.0, emit=1.1))
        for i in range(6): a = i * math.pi / 3; solid(onhead(f, ball(.0030, 10, 6).move(.0335 * k * math.cos(a), .0335 * k * math.sin(a), -.014).rot(x=-26, y=-14 * sx).move(.037 * sx, gy, gz - .018)), D)
    solid(onhead(f, tube([(.1060 * math.sin(t), -.010 * abs(math.sin(t)), -.1285 * math.cos(t)) for t in np.linspace(.6, 2 * math.pi - .6, 60)], .0095, 10, flat=.26).move(0, gy - .004, e[2] + .092)), B)
    # rubber suit with a ribbed collar, insulators for epaulettes, a scorch or two
    (rx, ry, rz), top, nz, bod = body_of(f); o = np.full(len(f.v), .013) + .008 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"]); neck = (top + .062 - ry) + .5 * np.maximum(np.sqrt(rx ** 2 + (rz - nz) ** 2) - .085, 0)
    cloth(f, bod & (f.fy > top - .62), o, fabric("rubber", suit, .22, .05, .8, .40, 8.0), neck, 6, 2, .012); tr = mat("trim", trim_, .3, coat=.8)
    nb = f.on_rest((0, f.b.h["neck02"][1] - .020, f.b.h["neck02"][2] - .004))
    for i, (r, y) in enumerate(((.086, -.022), (.080, -.002), (.074, .017))): solid(torus(r, .0125, 56, 14, "y").move(*(nb + np.array([0, y, .003 * i]))), tr if i != 1 else mat("rib", suit, .25, coat=.8))
    W = mat("ceramic", "fff4e4", .12, coat=1.0); C = mat("copper", "e07a3a", .2, 1.0)
    for sx in (-1, 1):
        p, nn = f.surface((sx * .165, top + .5, nz), (0, -1, 0), .018); q = np.array(Vector((0, 1, 0)).rotation_difference(Vector(nn)).to_matrix())
        for r, y in ((.036, .0), (.029, .016), (.023, .031)): s_ = lathe([(r * .55, -.008), (r, -.006), (r, .002), (r * .6, .009)], 40, "y"); s_.smooth = 60; s_.v = s_.v @ q.T + p + nn * y; solid(s_, W)
        s_ = ball(.012, 24, 14); s_.v = s_.v + p + nn * .052; solid(s_, mat("spark", lens, .2, emit=5.0)); s_ = tube([(math.cos(a) * .040, -.012 + .0022 * a, math.sin(a) * .040) for a in np.linspace(0, 4 * math.pi, 60)], .0026, 8); s_.v = s_.v @ q.T + p; solid(s_, C)
    neon_lights(eye, 46, left=lp[0], right=lp[1], power=36, fill=8, warm="fff0dc", k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([0, -.012, 0]), fov=18.2, face=(.30, .70, .22, .66))
_pair, _talk = A._pair, A._talk
def zip(mouth, blink): return twin(mouth, blink, 1, 1, "f2bfa0", "d81f5a", "f0d23c", "fffbd8", "20204e", "c8f02a", "d8ff3d", ("d8ff3d", "ff4fb0"), 4)
def zap(mouth, blink): return twin(mouth, blink, 0, -1, "eeb492", "b86050", "3a9af0", "e8f8ff", "4a1c3c", "4aa8ff", "6ab8ff", ("ff4fb0", "4ab0ff"), 12)

def mother(mouth, blink):
    """Big Bertha's Mother. She's not angry, she's disappointed"""
    def pose(b):
        for k, x, y, z in (("spine01", 4, -6, 0), ("neck01", 6, -4, 0), ("head", 7, -8, 4)): b.turn(k, x=x, y=y, z=z)
        arms(b, .12)
    more = {"head/head-round": .6, "head/head-fat-incr": .55, "head/head-age-incr": .45, "chin/chin-width-incr": .25, "nose/nose-volume-incr": .35, "nose/nose-hump-incr": .5, "nose/nose-point-down": .35, "mouth/mouth-angles-down": .65, "mouth/mouth-laugh-lines-in": .4, "mouth/mouth-scale-horiz-decr": .35, **A._pair(cheek__cheek_volume_incr=.6, eyes__eye_bag_incr=.45, eyes__eye_scale_incr=.45),
            CC + "mouth-open": mouth, CC + "eyebrows-left-inner-up": 0.0, CC + "eyebrows-left-down": .75, CC + "eyebrows-right-down": .35, CC + "eyebrows-right-up": .5, CC + "mouth-compression": .5 if not mouth else 0, CC + "eye-left-closure": max(blink, .14), CC + "eye-right-closure": max(blink, .10)}
    have = lambda k: os.path.exists(os.path.join(pp.MH, "targets", k + ".target.gz")) or os.path.exists(os.path.join(pp.MH, "targets", k + ".target")); more = {k: v for k, v in more.items() if have(k) or print("no shape", k)}
    f = setup(Head(pose, female=1, muscle=.45, weight=.88, height=.4, shape=.3, old=.80, race=(.05, .10, .85), cup=.7, more=more)); f.sc = Scalp(f, .004); e = f.sc.e; c = f.sc.c; eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([-.08, .0, -2.6])
    A._face(f, "e8ae92", "c8102c", "7a5ac0", "e05a5a", "6a86c8", cam, "7a6a9a", arch=.009, thick=.8, lash=.9, liner=True, blink=blink, scalp="8a7aa8", gloss=.42)
    lav = hair_mat(0, 0, .3, "a88ae0", .2); slick(f, lav, NH // 3); g = np.random.default_rng(3); PK, MT = mat("curler", "ff5f9a", .3, coat=.6), mat("curler2", "35c8b8", .3, coat=.6)
    # rows of curlers, hair wound round each one
    for r_, (el, cnt, wd) in enumerate(((.10, 1, .040), (.52, 3, .036), (.98, 5, .034), (1.42, 5, .030))):
        for i in range(cnt):
            a = 0 if cnt == 1 else (i / (cnt - 1) - .5) * (1.7 + .5 * r_) ; d = np.array([math.sin(el) * math.sin(a), math.cos(el), -math.sin(el) * math.cos(a)]); p = c + d * (f.sc.rad + .013)
            if p[1] < e[1] + .052: continue
            t = np.cross([0, 1, 0], d) if el > .2 else np.array([1.0, 0, 0]); t /= np.linalg.norm(t); u = np.cross(d, t); L = wd * .5; rr = .0150
            cu = cyl(rr, rr, wd * 1.30, 26, .002, "x"); cu.v = np.array([p + t * v[0] + u * v[1] + d * v[2] for v in cu.v]); solid(onhead(f, cu), PK if (i + r_) % 2 else MT)
            H = []
            for _ in range(1500): s_ = g.uniform(-L, L); q0 = g.uniform(0, 6.28); R_ = rr + g.uniform(.0008, .0055) * (1 - .4 * (s_ / L) ** 2); T = np.linspace(0, 5.2, 26); H.append(f.to(np.array([p + t * (s_ + .002 * math.sin(3 * x)) + u * R_ * math.cos(x + q0) + d * R_ * math.sin(x + q0) for x in T])))
            hairs(H, (.00030, .00022), lav)
    # half-moon spectacles on a pearl chain; she looks over them
    G, P = mat("gold", "f2b01e", .18, 1.0), mat("pearl", "fff2ea", .16, coat=1.0); yy, zz = e[1] - .021, e[2] - .036
    for sx in (-1, 1):
        o = [(.0225 * math.cos(t), .0135 * math.sin(t) if math.sin(t) < 0 else .0040 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 48, endpoint=False)]; solid(onhead(f, tube([(x, y, 0) for x, y in o] + [(o[0][0], o[0][1], 0)], .0013, 8, cap=False).rot(y=-10 * sx).move(.031 * sx, yy, zz)), G); solid(onhead(f, plate(o, .0008, 0, 1, "z").rot(y=-10 * sx).move(.031 * sx, yy, zz)), mat("glass", "e8f8ff", .03, 0, coat=1.0, trans=.95))
        solid(onhead(f, tube(curve([(.053 * sx, yy + .003, zz + .004), (.074 * sx, yy + .012, zz + .050), (.083 * sx, yy + .016, zz + .120)], 20), .0014, 8)), G)
        for t in np.linspace(0, 1, 15): solid(onhead(f, ball(.0034, 12, 8).move(sx * (.084 + .020 * math.sin(t * 3)), yy + .010 - .125 * t, zz + .105 - .045 * t)), P)
        solid(onhead(f, ball(.0085, 24, 14).move(sx * .085, e[1] - .062, e[2] + .076)), P)
    solid(onhead(f, tube(curve([(-.009, yy + .003, zz - .002), (0, yy + .008, zz - .006), (.009, yy + .003, zz - .002)], 12), .0014, 8)), G)
    # lilac cardigan, lace collar, pearls
    (rx, ry, rz), top, nz, bod = body_of(f); o = np.full(len(f.v), .018); ahead = rz < nz - .01; cut = np.minimum(np.where(ahead, np.abs(rx) - (.034 + np.clip(top + .02 - ry, 0, 1) * .16), 1.0), (top + .056 - 1.0 * np.maximum(.09 - np.sqrt(rx ** 2 + (rz - nz) ** 2), 0) - ry) * 3)
    cloth(f, bod & (f.fy > top - .62), .009, fabric("blouse", "ff8ab8", .5, .5, 0, .3, 9), (top + .058 - ry) + .4 * np.maximum(np.sqrt(rx ** 2 + (rz - nz) ** 2) - .09, 0), 3, 2, .008); cloth(f, bod & (f.fy > top - .62), o, fabric("wool", "7a5ac8", .85, .9, 0, .5, 9.0, .5), cut, 8, 2, .017)
    lace = mat("lace", "fff6ec", .6, sheen=.6); nb = f.on_rest((0, f.b.h["neck01"][1] + .020, nz - .004))
    for i in range(26): a = i / 26 * 2 * math.pi; solid(ball(1, 20, 12, .0165, .0060, .0165).rot(z=22 * math.sin(a), x=-22 * math.cos(a)).move(*(nb + np.array([.098 * math.sin(a), -.006 - .010 * math.cos(a), -.102 * math.cos(a)]))), lace)
    for i in range(34): a = i / 34 * 2 * math.pi; solid(ball(.0082, 20, 12).move(*(nb + np.array([.084 * math.sin(a), .012 - .016 * math.cos(a), -.089 * math.cos(a)]))), P)
    neon_lights(eye, 46, left="ffb04a", right="ff4fa8", power=32, fill=9, warm="ffe8d0", k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([-.005, -.030, 0]), fov=16.2, face=(.28, .72, .30, .76))

def redline(mouth, blink):
    """Commander Redline of Turbo Command. Silver, spotless, and not on anybody's side but his own"""
    def pose(b):
        for k, x, y, z in (("spine01", -3, 6, 0), ("neck01", -2, 5, 0), ("head", -4, 9, -3)): b.turn(k, x=x, y=y, z=z)
        arms(b)
    more = {"head/head-rectangular": .55, "head/head-angle-in": .3, "chin/chin-width-incr": .3, "chin/chin-prominent-incr": .6, "chin/chin-bones-incr": .7, "nose/nose-hump-incr": .55, "nose/nose-scale-vert-incr": .3, "nose/nose-width2-decr": .4, "mouth/mouth-scale-vert-decr": .4, "mouth/mouth-laugh-lines-in": .3, **A._pair(cheek__cheek_bones_incr=1.0, cheek__cheek_volume_decr=.8, eyes__eye_scale_incr=.35, eyes__eye_height2_decr=.2),
            CC + "mouth-open": mouth, CC + "mouth-corner-puller": .45 - .3 * mouth, CC + "eyebrows-left-up": .75, CC + "eyebrows-right-down": .5, CC + "eye-left-closure": max(blink, .08), CC + "eye-right-closure": max(blink, .16)}
    f = setup(Head(pose, female=0, muscle=.75, weight=.42, height=.7, shape=.9, old=.42, race=(.05, .12, .83), more=more)); f.sc = Scalp(f, .0); e = f.sc.e; c = f.sc.c; eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([.08, -.16, -2.6])
    A._face(f, "dfa283", "a86456", "9a6a5a", "c06a52", "8ac8f0", cam, "8a8a9a", thick=1.5, lash=.3, blink=blink, lift=-.004, arch=.004, hairs_=360, stubble=.10, gloss=.46); sil = hair_mat(0, 0, .24, "b8bcd0", .25); slick(f, sil, NH // 2)
    g = np.random.default_rng(4)
    for sx in (-1, 1):  # sideburns, and a moustache you could cut yourself on
        S = []
        for _ in range(900): y_ = g.uniform(-.030, .036); z_ = e[2] + .070 + g.uniform(-.009, .010); p, nn = f.surface((sx * .3, e[1] + y_, z_), (-sx, 0, 0), .0004); S.append(np.array([p, p + np.array([0, -.005, .0015]) + nn * .0008, p + np.array([0, -.010, .003]) + nn * .0010]))
        for _ in range(1700):
            u = g.random(); x_ = .0015 + .031 * u; y_ = -.0595 - .0100 * u ** 1.6 + g.uniform(-.0034, .0034) * (1 - .75 * u); p, nn = f.surface((sx * x_, e[1] + y_, -.6), (0, 0, 1), .0006); d = np.array([sx * .9, -.28 + .55 * u, 0]); S.append(np.array([p, p + d * .0045 + nn * .0016, p + d * .0100 + nn * .0014 + np.array([0, .0016 * u, 0])]))
        hairs(S, (.00026, .00009), sil)
    # the cap: white crown, navy band, one red line, black peak
    W, N, R, G, K = mat("capw", "f0f0fa", .5, sheen=.3), mat("navy", "101c4a", .5, sheen=.3), mat("line", "ff1e34", .3, emit=1.6), mat("gold", "f2b01e", .18, 1.0), mat("peak", "0a0814", .06, coat=1.0); cc = np.array([0, e[1] + .058, e[2] + .092])
    tilt = lambda sh: onhead(f, sh.rot(x=-7).move(*cc))
    band_ = lathe([(.100, .0), (.1015, .002), (.1035, .034), (.100, .038)], 72, "y", cap=False).scale(.93, 1, 1.12); band_.smooth = 50; solid(tilt(band_), N); solid(tilt(torus(.1035, .0032, 72, 10, "y").scale(.93, 1, 1.12).move(0, .019, 0)), R)
    cr = lathe([(.099, .034), (.120, .056), (.136, .072), (.134, .080), (.110, .087), (.060, .090), (0, .090)], 72, "y", cap=False); cr.v[:, 1] += np.maximum(-cr.v[:, 2], 0) * .30 * (cr.v[:, 1] > .05); cr.v[:, [0, 2]] *= (.95, 1.05); cr.smooth = 60; solid(tilt(cr), W, 1); solid(tilt(tube([(p[0] * .95 * .137, .073 + max(p[1] * .137, 0) * .30, -p[1] * 1.05 * .137) for p in ((math.sin(t), math.cos(t)) for t in np.linspace(0, 2 * math.pi, 73))], .0030, 8, cap=False)), N)
    V = []
    for i in range(41):
        a = (i / 40 - .5) * 2.35
        for j in range(8): u = j / 7; r = .100 + u * (.036 * max(math.cos(a * .78), 0) ** .8); V.append((math.sin(a) * r * .95, .004 - u * .032 * max(math.cos(a * .8), 0), -math.cos(a) * r * 1.10))
    sh = Shape(V, [[i * 8 + j, i * 8 + j + 1, (i + 1) * 8 + j + 1, (i + 1) * 8 + j] for i in range(40) for j in range(7)], 80); solid(tilt(sh), K, 1); solid(tilt(tube([V[i * 8 + 7] for i in range(41)], .0022, 8)), G)
    solid(tilt(tube(curve([(-.094, .010, -.040), (-.050, .010, -.105), (0, .008, -.118), (.050, .010, -.105), (.094, .010, -.040)], 40), .0034, 8)), G)
    solid(tilt(plate([(.017 * math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else .45), .017 * math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else .45)) for i in range(10)], .006, .0015, 2, "z").rot(x=20).move(0, .062, -.137)), G)
    for sx in (-1, 1): solid(tilt(plate([(sx * .016, -.004), (sx * .056, .012), (sx * .050, .004), (sx * .058, .002), (sx * .046, -.005), (sx * .050, -.010), (sx * .016, -.012)], .004, .001, 1, "z").rot(x=20, y=-20 * sx).move(0, .064, -.134)), G)
    # dress whites
    (rx, ry, rz), top, nz, bod = body_of(f); o = np.full(len(f.v), .017) + .012 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"]); cloth(f, bod & (f.fy > top - .62), o, fabric("tunic", "d8d6e6", .55, .3, .1, .30, 7.0, .2), (top + .090 - ry) + .5 * np.maximum(np.sqrt(rx ** 2 + (rz - nz) ** 2) - .085, 0), 9, 2, .015)
    nb = f.on_rest((0, f.b.h["neck02"][1] - .014, f.b.h["neck02"][2] - .002)); col = lathe([(.094, -.060), (.084, -.014), (.078, .020), (.0765, .024), (.074, .020)], 64, "y", cap=False).scale(1.0, 1, 1.05); col.smooth = 60; solid(col.move(*nb), N); solid(torus(.0785, .0024, 64, 8, "y").scale(1, 1, 1.05).move(*(nb + np.array([0, .021, 0]))), G); solid(torus(.0845, .0030, 64, 8, "y").scale(1, 1, 1.05).move(*(nb + np.array([0, -.022, 0]))), R)
    trim(f, [(.0, y_) for y_ in np.linspace(top - .030, top - .5, 10)], .0205, .0030, R, .7)
    for sx in (-1, 1):
        for k in range(4): p, nn = f.surface((sx * .048, top - .075 - k * .062, -.6), (0, 0, 1), .0215); solid(ball(1, 24, 12, .0085, .0085, .005).move(*p), G); q, _ = f.surface((sx * .010, top - .075 - k * .062, -.6), (0, 0, 1), .0215); solid(tube([p, (p + q) / 2 + np.array([0, 0, -.002]), q], .0026, 8), G)
        p, nn = f.surface((sx * .168, top + .5, nz), (0, -1, 0), .021); q_ = np.array(Vector((0, 1, 0)).rotation_difference(Vector(nn)).to_matrix()); s_ = box(.115, .012, .070, .005, 3).move(-sx * .030, 0, 0); s_.v = s_.v @ q_.T + p; solid(s_, N); s_ = cyl(.040, .040, .012, 36, .004, "y").move(sx * .030, .003, 0); s_.v = s_.v @ q_.T + p; solid(s_, G)
        for k in range(17): a = (k / 16 - .5) * 3.0; b0 = p + np.array(q_ @ np.array([sx * (.030 + .037 * math.cos(a)), .0, .037 * math.sin(a)])); solid(tube([b0, b0 + np.array([sx * .012, -.030, 0]), b0 + np.array([sx * .010, -.060, 0])], .0034, 7), G)
    light(eye + np.array([.05, -.45, -1.5]), eye, .5, 1.5, "cfe0ff", 60); neon_lights(eye, 25, left="ff2a3a", right="6ab8ff", power=42, fill=7, warm="fff4f0", k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([.0, -.004, 0]), fov=17.4, face=(.30, .70, .30, .72))

if __name__ == "__main__":
    who = sys.argv[1]; test = "test" in sys.argv; frames = dict(rest=(0, 0), mid=(.19, 0), open=(.40, 0), blink=(0, 1.0)); only = [a for a in sys.argv[2:] if a in frames] or (["rest"] if test else list(frames)); W, H = 900, 1040; k = .5 if test else 1.0
    NH, NF = (9000, 26000) if test else (19000, 60000); A.NH, A.NF = NH, NF; os.makedirs(RAW, exist_ok=True)
    for fr in only:
        t = time.time(); s = reset(int(W * k), int(H * k), 20 if test else 44); shot = globals()[who](*frames[fr]); camera(shot["cam"], shot["look"], shot["fov"])
        if fr != "rest": s.render.use_border = True; s.render.use_crop_to_border = False; s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = shot["face"]
        render(f"{RAW}/{who}_{fr}.png"); print("SHOT", who, fr, f"{time.time() - t:.0f}s", flush=True)
