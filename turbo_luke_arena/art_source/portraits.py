#!/usr/bin/env python3
"""Shoots the four character portraits -> art/faces/*.png, then paints over them (see paintover.py).
usage: portraits.py stella [test]      frames: rest, mid, open (talking) and blink"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *
from hair import *
from kit import torus, tube, curve, ball, cyl, lathe, box, plate, loft, ring, bevel, Shape
CC = "expression/units/caucasian/"
RAW = os.environ.get("RAW", "/tmp/raw")

def cloth(f, mask, off, m, cut=None, rounds=3, sub=2, clear=.004):
    """a garment over some of the body. cut: a value per vertex of the resting body; cloth stops where it crosses zero"""
    sh = pp.shell(f.b, f.v, [f.F[i] for i in np.where(mask)[0]], off, rounds, 0)
    for i, p in enumerate(sh.v):  # smoothing pulls cloth inwards; push it back out of the skin
        h = f.tree.find_nearest(Vector(p)); q, n = np.array(h[0]), np.array(h[1]); d = (p - q) @ n
        if d < clear: sh.v[i] = p + n * (clear - d)
    sh.v = pp.smooth(sh.v, sh.f, 2, .4); return solid(sh, m, sub, np.ones(len(sh.v)) if cut is None else cut[sh.src])
def trim(f, pts, lift, r, m, flat=1.0, n=60, taper=False):
    """piping, zips and hems: a tube laid along the body. pts: (x, y) seen from the front"""
    P = np.array([f.surface((x, y, -.6), (0, 0, 1), lift)[0] for x, y in curve([(a, b, 0) for a, b in pts], n)[:, :2]]); R = np.full(n, r) if not taper else np.interp(np.linspace(0, 1, n), [0, .1, .9, 1], [.2, 1, 1, .2]) * r; solid(tube(P, R, 10, flat=flat), m); return P
def setup(f):
    fa = np.array([q[:4] for q in f.F]); r = f.b.rule; f.fm = lambda a: a[fa].mean(1); f.arm = r(["upperarm*", "lowerarm*"]); f.hand = r(["wrist*", "metacarpal*", "finger*"]); f.torso = r(["spine*", "clavicle*", "shoulder*", "breast*"]); f.neck = r(["neck*"]); f.headw = r(["head", "jaw", "special*"]); f.hip = r(["root", "pelvis*"]); f.fx, f.fy, f.fz = (f.fm(f.rest[:, i]) for i in range(3)); return f
def near(f, p):
    h = f.tree.find_nearest(Vector(p)); return np.array(h[0]), np.array(h[1])
def onhead(f, sh): sh.v = f.to(sh.v); return sh
def teeth(f, drop=0.0, tuck=0.0, glow=0.0):
    """drop: lets the top row show below the lip in a grin"""
    m = mat("teeth", "fff8f0", .22, coat=.4, emit=glow); g = f.b.g
    for n, by in (("helper-upper-teeth", -drop), ("helper-lower-teeth", -tuck)):
        if n in g and not (drop and "lower" in n): mesh(n, f.v + np.array([0, by, 0]) @ f.R.T, [q for q, _ in g[n]], m, True, 1)
    if "helper-tongue" in g: mesh("tongue", f.v, [q for q, _ in g["helper-tongue"]], mat("tongue", "b84a50", .35), True, 1)

def neon_lights(eye, key=20, left="ff2f9a", right="2ff0ff", power=30, fill=7, warm="fff0e0", k=1.0):
    light(eye + np.array([-.7, .75, -1.1]) * k, eye, .75 * k, key * k * k, warm); light(eye + np.array([.9, .0, -1.0]) * k, eye, 1.3 * k, fill * k * k, "cdbcff")
    light(eye + np.array([-.80, .45, 1.0]) * k, eye, .5 * k, power * k * k, left); light(eye + np.array([.98, .42, .70]) * k, eye, .5 * k, power * .95 * k * k, right)

def headset(f, ear=.120, high=.128, glow="35fff0", shell="f4f1ff", boom=1):
    e = f.sc.e; z = e[2] + .080; W, G, D = mat("set", shell, .22, coat=.8), mat("ring", glow, .3, emit=5.0), mat("pad", "2a1a4a", .55)
    P = [((ear + .004) * math.sin(t), e[1] - .012 + (high + .012) * math.cos(t) * 1.05, z + .004) for t in np.linspace(-1.55, 1.55, 40)]
    solid(onhead(f, tube(P, np.interp(np.abs(np.linspace(-1, 1, 40)), [0, .6, 1], [.0125, .0105, .0085]), 14, flat=.48, up=(0, 0, 1))), W); solid(onhead(f, tube([(x * 1.012, y + .0065 * (1 if y > e[1] else 0), zz) for x, y, zz in P], .0022, 6)), G)
    for sx in (-1, 1):
        prof = [(.0, .020), (.020, .0195), (.026, .017), (.028, .012), (.034, .010), (.038, .003), (.038, -.010), (.034, -.014)]
        c = lathe([(r, a) for r, a in prof], 40, "x"); c.v[:, 0] *= sx; c.smooth = 50; solid(onhead(f, c.move(sx * (ear + .006), e[1] - .018, z)), W)
        solid(onhead(f, torus(.0315, .0022, 40, 8, "x").move(sx * (ear + .0175), e[1] - .018, z)), G); solid(onhead(f, torus(.030, .012, 36, 12, "x").move(sx * (ear - .012), e[1] - .018, z)), D)
        solid(onhead(f, plate([(z - .006, e[1] + .010), (z + .006, e[1] + .010), (z + .005, e[1] + .050), (z - .005, e[1] + .050)], .006, .002).move(sx * (ear + .004))), W)
    b = boom; Q = curve([(b * (ear + .010), e[1] - .035, z - .020), (b * (ear + .006), e[1] - .075, z - .075), (b * .082, e[1] - .102, e[2] + .000), (b * .040, e[1] - .098, e[2] - .038)], 24); solid(onhead(f, tube(Q, .0026, 8)), W); solid(onhead(f, ball(1, 20, 12, .0125, .0095, .0095).move(b * .034, e[1] - .098, e[2] - .041)), D); solid(onhead(f, torus(.0095, .0016, 20, 6, "x").move(b * .044, e[1] - .0985, e[2] - .036)), G)

def fur_collar(f, path, r, col="efe2d2", n=16000, long=.019, drop=(0, -.45, 0), felt="b8a294"):
    P = curve(path, 60); T = tube(P, np.interp(np.linspace(0, 1, 60), [0, .2, .5, .8, 1], [r * .6, r * 1.05, r, r * 1.05, r * .6]), 22, flat=.72); solid(T, mat("felt", felt, .95))
    from kit import Shape as _; N = pp.normals(T.v, [q for q in T.f if len(q) == 4]); hairs(fur(T.v, N, T.f, long, n, comb=drop), (.00034, .00012), hair_mat(.02, .2, .55, col, .15), "fur")

# ---------------------------------------------------------------- who they are
def stella(mouth, blink):
    def pose(b):
        for k, x, y, z in (("spine02", 0, 6, 0), ("spine01", 2, 6, 2), ("neck01", 0, 5, 0), ("neck02", 0, 4, -2), ("head", 3, 7, -8)): b.turn(k, x=x, y=y, z=z)
        b.frames(); e = (b.where("eye.L") + b.where("eye.R")) / 2
        b.reach("upperarm01.R", "lowerarm01.R", "wrist.R", e + np.array([.175, -.135, .02]), e + np.array([.62, -.62, -.25])); b.point("wrist.R", (-.18, .97, .10), "finger3-1.R")
        for q, c in (("2", 16), ("3", 24), ("4", 38), ("5", 46)):
            for j, a in zip("123", (.8, 1.0, .7)): b.turn(f"finger{q}-{j}.R", z=c * a * .9, x=c * a * .25)
        b.reach("upperarm01.L", "lowerarm01.L", "wrist.L", b.where("upperarm01.L") + np.array([-.05, -.44, -.10]), b.where("upperarm01.L") + np.array([-.6, -.4, .5]))
    more = {"head/head-oval": .5, "cheek/l-cheek-bones-incr": .6, "cheek/r-cheek-bones-incr": .6, "eyes/l-eye-scale-incr": .95, "eyes/r-eye-scale-incr": .95, "nose/nose-scale-horiz-decr": .5, "nose/nose-point-width-decr": .5, "nose/nose-point-up": .35,
            "chin/chin-width-decr": .6, "chin/chin-height-decr": .3, "head/head-triangular": .15, "neck/neck-scale-horiz-decr": .75, "neck/neck-scale-depth-decr": .5, "mouth/mouth-lowerlip-volume-incr": .35, "mouth/mouth-dimples-in": .5, "eyes/l-eye-corner2-up": .6, "eyes/r-eye-corner2-up": .6, "eyes/l-eye-height2-incr": .6, "eyes/r-eye-height2-incr": .6, CC + "eye-left-opened-up": .30 * (1 - blink), CC + "eye-right-opened-up": .30 * (1 - blink), CC + "mouth-corner-puller": .98 - .35 * mouth, CC + "mouth-open": mouth, CC + "eyebrows-left-up": .25 + .25 * mouth, CC + "eyebrows-right-up": .25 + .25 * mouth,
            CC + "eye-left-closure": blink, CC + "eye-right-closure": blink}
    f = setup(Head(pose, female=1, muscle=.5, weight=.42, height=.55, shape=1.0, old=.03, race=(.5, .2, .3), cup=.45, firm=.6, more=more)); f.sc = Scalp(f, -.009)
    f.body(skin("b87450", "c0142f", "4a2468", "d0503c", gloss=.44)); teeth(f); eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([.12, .02, -2.6])
    if blink < .5: f.eyes(cam + np.array([0, .02, 0]), "9a6026", .58)
    f.lashes(mat("lash", "08040a", .4), 1.55 if blink < .5 else 1.2, .30, 170, .00017); f.brows(mat("brow", "3a1e18", .6), arch=.0045, thick=.72, n=170, lift=.0008, hair=.00014); f.liner(mat("kohl", "0a0610", .35), .0015, .010)
    W = waves(f.sc, n=NH, n_guides=460, vol=.034, wave=.016, long=.42, messy=.0013, dip=-1.7, part=.030, lift=.85); chin = eye[1] - .085; W = [w for w in W if not np.any((w[:, 1] < chin) & (np.abs(w[:, 0] - eye[0]) < .062) & (w[:, 2] < eye[2] + .16))]; hairs(W, (.00026, .00010), hair_mat(.80, .4)); headset(f)
    # flight jacket, open over a satin top
    rx, ry, rz = f.rest.T; y, x, z = f.fy, f.fx, f.fz; top = f.b.h["upperarm01.L"][1]; body = (f.fm(f.torso + f.arm) > .4) & (f.fm(f.hand) < .5) & (f.fm(f.headw) < .3)
    half = lambda yy: .036 + np.clip(top + .05 - yy, 0, .16) * .10 + np.clip(top - .11 - yy, 0, 1) * .22
    ahead = rz < f.b.h["neck01"][2] - .01; neckline = top + .058 - 1.1 * np.maximum(.085 - np.sqrt(rx ** 2 + (rz - f.b.h["neck01"][2]) ** 2), 0)
    cut = np.minimum(np.where(ahead, np.abs(rx) - half(ry), 1.0), (neckline - ry) * 3)
    o = np.full(len(f.v), .017); o += .016 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"]) + .010 * np.clip((top - .10 - ry) / .1, 0, 1)
    cloth(f, body & (y > top - .62), o, fabric("satin", "0f9f98", .40, .6, .08, .55, 6.5), cut, 20, 2, .019)
    bust = top - .060; sweet = bust - .020 * np.exp(-(rx / .020) ** 2) + .014 * np.exp(-((np.abs(rx) - .070) / .035) ** 2) - ry
    cloth(f, (f.fm(f.torso + f.hip) > .5) & (y < top + .02) & (y > top - .55) & (np.abs(x) < .19), .0055, fabric("top", "ff2f8a", .30, .35, .35, .22, 11), np.where(rz < f.b.h["neck01"][2] + .02, sweet, 1.0), 2)
    gold = mat("gold", "ffc22e", .22, 1.0)
    for sx in (-1, 1): trim(f, [(sx * half(yy), yy) for yy in np.linspace(top - .055, top - .52, 12)], .021, .0034, gold, .6)
    trim(f, [(xx, bust - .020 * math.exp(-(xx / .020) ** 2) + .014 * math.exp(-((abs(xx) - .070) / .035) ** 2)) for xx in np.linspace(-.115, .115, 25)], .0065, .0022, mat("hem", "ffd0e4", .35, coat=.5))
    # shearling collar: over the shoulders and down both sides of the opening
    nz = f.b.h["neck01"][2]; P = [f.surface((sx * xx, yy, -.6), (0, 0, 1), .030)[0] for sx, xx, yy in ((-1, half(top - .21) + .012, top - .210), (-1, half(top - .13) + .024, top - .130), (-1, .066, top - .060), (-1, .088, top - .005))]
    P += [f.surface((.096 * math.sin(a), top + .11, nz + .006 + .088 * math.cos(a)), (0, -1, 0), .030)[0] for a in np.radians([-78, -45, -15, 15, 45, 78])]
    P += [f.surface((sx * xx, yy, -.6), (0, 0, 1), .030)[0] for sx, xx, yy in ((1, .088, top - .005), (1, .066, top - .060), (1, half(top - .13) + .024, top - .130), (1, half(top - .21) + .012, top - .210))]
    fur_collar(f, P, .027, n=NF)
    q, nn = f.surface((-.120, top - .115, -.6), (0, 0, 1), .030); s = plate([(.021 * math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else .42), .021 * math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else .42)) for i in range(10)], .005, .0015, 2, "z"); r = np.array(Vector((0, 0, -1)).rotation_difference(Vector(nn)).to_matrix()); s.v = s.v @ r.T + q; solid(s, gold)
    neon_lights(eye, 47, power=26, fill=9, k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([.058, -.118, 0]), fov=17.4, face=(.40, .73, .47, .86))

def _face(f, tone, lips, lids, blush, iris, look, brow="1a0c0c", arch=.0, thick=1.0, lash=1.0, liner=False, blink=0, big=.55, gloss=.44, lift=.0, long=1.0, hairs_=230, stubble=0.0, drop=0.0, tuck=0.0, scalp="1a0c10"):
    f.body(skin(tone, lips, lids, blush, scalp, gloss=gloss), blush=1.0 if liner else .35, lids=1.0 if liner else 0.0, stubble=stubble); teeth(f, drop, tuck, .22 if drop else 0.0)
    if blink < .5: f.eyes(look, iris, big)
    f.lashes(mat("lash", "08040a", .4), lash, lash * .4 if liner else .04, int(60 + 90 * lash), .00012 + .00005 * lash); f.brows(mat("brow", brow, .55), arch=arch, thick=thick, lift=lift, long=long, n=hairs_)
    if liner: f.liner(mat("kohl", "0a0610", .35), .0014, .010)
def _talk(mouth, blink, smile): return {CC + "mouth-corner-puller": smile - .3 * mouth, CC + "mouth-open": mouth, CC + "eyebrows-left-up": .2 * mouth, CC + "eyebrows-right-up": .2 * mouth, CC + "eye-left-closure": blink, CC + "eye-right-closure": blink}
GRIN = {CC + "mouth-corner-puller": .80, CC + "mouth-upward-retraction": .30, CC + "mouth-retraction": .22, CC + "mouth-part-later": .22, CC + "mouth-open": .055}
def cowl(c, R, r, seed=1, sag=.03, folds=(4, 9), depth=(.20, .10), tilt=0.0, n=160, k=36, wide=(1.0, 1.0)):
    """cloth wound loosely round a neck: a fat ring with folds running round it on the slant"""
    g = np.random.default_rng(seed); p = g.uniform(0, 6.28, 6); V = []
    for i in range(n):
        a = 2 * math.pi * i / n; front = max(math.cos(a), 0) ** 1.5
        for j in range(k):
            t = 2 * math.pi * j / k; f = 1 + depth[0] * math.sin(folds[0] * t + 2.0 * a + p[0] + .8 * math.sin(a * 2 + p[1])) + depth[1] * math.sin(folds[1] * t - 3 * a + p[2]) + .10 * math.sin(3 * a + p[3]); rr = r * f * (1 + .22 * front); q = R * (1 + .05 * math.sin(2 * a + p[4]) + .10 * front) + rr * math.cos(t) * .85
            V.append(c + np.array([q * math.sin(a) * wide[0], rr * math.sin(t) * 1.15 - sag * front + tilt * math.sin(a), -q * math.cos(a) * wide[1]]))
    return Shape(np.array(V), [[i * k + j, i * k + (j + 1) % k, ((i + 1) % n) * k + (j + 1) % k, ((i + 1) % n) * k + j] for i in range(n) for j in range(k)], 80)
def _pair(**k): return {f"{a.split('__')[0]}/{s}-{a.split('__')[1].replace('_', '-')}": v for a, v in k.items() for s in "lr"}

def luke(mouth, blink, goggles="up"):
    """the heartthrob: silver helmet, gold goggles pushed up, that grin"""
    def pose(b):
        for k, x, y, z in (("spine01", 2, -10, 0), ("neck01", 0, -5, 0), ("neck02", 2, -4, 2), ("head", 4, -8, 7)): b.turn(k, x=x, y=y, z=z)
        for sd, sx in (("L", -1), ("R", 1)): b.frames(); q = b.where("upperarm01." + sd); b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, q + np.array([sx * .06, -.50, -.12]), q + np.array([sx * .6, -.4, .5]))
    more = {"head/head-square": .50, "head/head-rectangular": .08, "chin/chin-width-incr": .40, "chin/chin-prominent-incr": .75, "chin/chin-cleft-incr": 1.0, "chin/chin-bones-incr": .9, "chin/chin-height-decr": .15, "nose/nose-greek-incr": .4, "nose/nose-width2-decr": .35, "mouth/mouth-dimples-in": .45, "mouth/mouth-lowerlip-volume-decr": .35, "mouth/mouth-trans-up": .25, "neck/neck-scale-horiz-incr": .4,
            **_pair(cheek__cheek_bones_incr=.8, cheek__cheek_volume_decr=.35, eyes__eye_scale_incr=.75, eyes__eye_height2_incr=.15), **_talk(mouth, blink, 1.0), **GRIN, "eyebrows/eyebrows-trans-down": .5}
    if mouth: more[CC + "mouth-open"] = mouth
    f = setup(Head(pose, female=0, muscle=.85, weight=.42, height=.6, shape=1.0, old=.06, race=(.08, .12, .80), more=more)); f.sc = Scalp(f, .0, crown=(.080, .098, .103)); eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([-.10, -.10, -2.6]); e = f.sc.e
    _face(f, "d9956e", "bc6c56", "9a6a52", "d06850", "2f9fb8", cam, "4a2814", thick=1.6, lash=.35, blink=blink, lift=-.0050, arch=-.0030, hairs_=420, stubble=.42, gloss=.50, drop=.0055, tuck=.004); f.liner(mat("kohl", "1a0c0a", .5), .00060, .002)
    side = [w for w in waves(f.sc, n=NH // 2, n_guides=260, vol=.010, wave=.004, long=.085, part=.0, lift=.2, messy=.002, tight=.6, curl=.012)]; hairs(side, (.00026, .00010), hair_mat(.62, .5))
    # helmet
    c = np.array([0, e[1] + .040, e[2] + .090]); M = mat("silver", "e4e2f4", .16, 1.0, coat=.5); G = mat("gold", "f2b01e", .18, 1.0); hel = ball(1, 64, 48, .101, .112, .122); low = lambda z: -.004 + .030 * np.clip(-z / .12, 0, 1) - .062 * np.clip(z / .12, 0, 1)
    keep = [q for q in hel.f if (hel.v[q][:, 1] > low(hel.v[q][:, 2]) - .004).all()]; h2 = Shape(hel.v, keep, 60); solid(onhead(f, h2.copy().move(*c)), M, 1)
    rim = [(.1025 * math.sin(t), low(-.122 * math.cos(t)) - .002, -.1235 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 73)]; solid(onhead(f, tube(rim, .0052, 12, cap=False).move(*c)), G)
    cr = [(0, .1130 * math.cos(t) + .003, -.1225 * math.sin(t)) for t in np.linspace(-1.55, 1.18, 40)]; solid(onhead(f, tube(cr, np.interp(np.linspace(0, 1, 40), [0, .5, 1], [.005, .011, .005]), 14, flat=1.0).move(*c)), M)
    for sx in (-1, 1):
        for t in np.linspace(-1.0, 1.0, 7): solid(onhead(f, ball(.0030, 10, 6).move(c[0] + sx * .016, c[1] + .1115 * math.cos(t), c[2] - .1215 * math.sin(t))), G)
        solid(onhead(f, loft([ring(.012, .050, 0, 0, p=3), ring(.010, .062, .035, -.004, p=3), ring(.008, .040, .058, -.008, p=3)]).rot(y=90).scale(sx, 1, 1).move(sx * .070, 0, 0).bend(lambda x, y, z: (sx * (.092 + .004 * math.cos(y * 40)), y * 1.15 - .030, z + abs(x) * 0 + .010)).move(c[0], c[1], c[2])), M, 1) if False else None
        solid(onhead(f, ball(1, 28, 18, .013, .044, .032).move(sx * .0935, c[1] - .034, c[2] + .008)), M); solid(onhead(f, cyl(.013, .013, .010, 24, .003, "x").move(sx * .108, c[1] - .030, c[2] + .008)), G)
    gy, gz = (.060, -.013) if goggles == "up" else (.001, -.006); A = mat("amber", "ff9a1e", .06, .0, coat=1.0, emit=.35)
    for sx in (-1, 1):
        g = lathe([(.0245, -.012), (.0310, -.013), (.0355, -.009), (.0360, .000), (.0340, .010), (.0300, .016)], 48, cap=False); g.smooth = 60; tilt = -26 if goggles == "up" else 0; solid(onhead(f, g.scale(1.0, .84, 1).rot(x=tilt, y=-15 * sx).move(.0345 * sx, e[1] + gy, e[2] + gz - .016)), G); solid(onhead(f, ball(1, 32, 16, .0285, .0245, .0095).rot(x=tilt, y=-15 * sx).move(.0345 * sx, e[1] + gy, e[2] + gz - .019)), A)
    solid(onhead(f, box(.016, .010, .008, .003).rot(x=-26 if goggles == "up" else 0).move(0, e[1] + gy + .003, e[2] + gz - .030)), G); solid(onhead(f, tube([(.1045 * math.sin(t), -.012 * abs(math.sin(t)) + .010, -.1265 * math.cos(t)) for t in np.linspace(.56, 2 * math.pi - .56, 60)], .0085, 10, flat=.26).move(0, e[1] + gy - .006 + (.0 if goggles == "up" else .010), c[2])), fabric("strap", "4a2c1c", .6, .3, 0, .1))
    # white leather jacket, teal scarf
    rx, ry, rz = f.rest.T; top = f.b.h["upperarm01.L"][1]; nz = f.b.h["neck01"][2]; bod = (f.fm(f.torso + f.arm) > .4) & (f.fm(f.hand) < .5) & (f.fm(f.headw) < .3); o = np.full(len(f.v), .014) + .004 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"])
    yoke = np.abs(rx) - .142 - (top + .03 - ry) * .22; cloth(f, bod & (f.fy > top - .62), o, fabric("leather", "f2eee8", .30, .1, .35, .55, 8.0, .10), (top + .050 - ry) * 1.0 + .5 * np.maximum(np.sqrt(rx ** 2 + (rz - nz) ** 2) - .085, 0), 5, 2, .013)
    cloth(f, bod & (f.fy > top - .5), o + .0035, fabric("yoke", "12a8a0", .32, .1, .35, .50, 8.0, .10), np.minimum(yoke, (top + .050 - ry) * 1.0 + .5 * np.maximum(np.sqrt(rx ** 2 + (rz - nz) ** 2) - .085, 0)), 5, 2, .0165); gold = mat("zip", "f2b01e", .22, 1.0)
    [trim(f, [(sx * (.142 + (top + .03 - y_) * .22), y_) for y_ in np.linspace(top + .028, top - .16, 14)], .0185, .0030, gold, .7) for sx in (-1, 1)]; trim(f, [(0, y_) for y_ in np.linspace(top - .0, top - .5, 10)], .0175, .0040, gold, .7)
    T = fabric("scarf", "0fb8ae", .62, .8, 0, .30, 14, .15); nk = f.b.h["neck02"]; rng = np.random.default_rng(5)
    nb = f.on_rest((0, nk[1] - .022, nk[2] - .004)); solid(cowl(nb + np.array([0, -.014, 0]), .094, .040, 3, .030, tilt=.006, wide=(1.10, 1.04)), T, 1); solid(cowl(nb + np.array([0, .026, .004]), .083, .030, 8, .016, (3, 8), (.22, .11), -.008, wide=(1.08, 1.04)), T, 1)
    # and streaming off behind him
    base = f.on_rest((-.06, nk[1] + .015, nk[2] + .085)); n = 60; V = []
    for i in range(n):
        u = i / (n - 1); ctr = base + np.array([-.50 * u - .03 * math.sin(u * 6), .10 * u + .055 * math.sin(u * 7.5 + .4) * (.3 + u), .20 * u]); hw = .030 + .085 * min(u * 1.8, 1); tw = .9 * math.sin(u * 6.5) * .6
        for j in range(13): v = j / 12 * 2 - 1; V.append(ctr + np.array([.12 * v * hw * math.sin(tw), v * hw * math.cos(tw), v * hw * math.sin(tw) + .016 * math.sin(v * 7 + u * 5)]))
    solid(Shape(V, [[i * 13 + j, i * 13 + j + 1, (i + 1) * 13 + j + 1, (i + 1) * 13 + j] for i in range(n - 1) for j in range(12)], 80), T, 1)
    neon_lights(eye, 52, left="ff4aa0", right="55c4ff", power=30, fill=6, k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([-.030, -.050, 0]), fov=13.6, face=(.26, .74, .30, .91))

def gemma(mouth, blink):
    """leader of The Backfires: big red waves, round shades down her nose, all charm and petrol"""
    def pose(b):
        for k, x, y, z in (("spine01", 2, -8, -3), ("neck01", 0, -6, 0), ("neck02", -2, -5, 3), ("head", -6, -10, 9)): b.turn(k, x=x, y=y, z=z)
        for sd, sx in (("L", -1), ("R", 1)): b.frames(); q = b.where("upperarm01." + sd); b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, q + np.array([sx * .08, -.44, -.06]), q + np.array([sx * .6, -.4, .5]))
    more = {"head/head-triangular": .35, "nose/nose-scale-horiz-decr": .5, "nose/nose-point-up": .2, "nose/nose-width3-decr": .4, "chin/chin-width-decr": .45, "chin/chin-prominent-incr": .3, "mouth/mouth-lowerlip-volume-incr": .5, "mouth/mouth-cupidsbow-incr": .6, **_pair(cheek__cheek_bones_incr=.9, eyes__eye_scale_incr=.8, eyes__eye_corner2_up=.9, eyes__eye_height2_incr=.3), **_talk(mouth, blink, .55), CC + "eyebrows-left-extern-up": .7, CC + "eyebrows-right-extern-up": .3}
    f = setup(Head(pose, female=1, muscle=.5, weight=.42, height=.58, shape=1.0, old=.08, race=(.05, .20, .75), cup=.45, firm=.6, more=more)); f.sc = Scalp(f, -.004); e = f.sc.e; eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([-.10, -.06, -2.6])
    _face(f, "f0b898", "c00f28", "3a1020", "d0503c", "3f9a5a", cam, "4a160c", arch=.006, lash=1.3, liner=True, blink=blink, scalp="6a1206")
    red = hair_mat(0, 0, .24, "c8200a", .22); W = waves(f.sc, n=int(NH * 1.05), n_guides=480, vol=.040, wave=.021, pitch=.092, long=.46, messy=.0014, dip=0, part=-.004, lift=.60, seed=11); chin = eye[1] - .085; back = lambda p: (p - f.t) @ f.R - f.sc.c
    W = [w for w in W if not np.any((w[:, 1] < chin) & (np.abs(w[:, 0] - eye[0]) < .058) & (w[:, 2] < eye[2] + .16)) and back(w)[:, 1].max() < .150 and not (back(w[:1])[0, 2] < -.040 and back(w[:1])[0, 1] > .030) and not np.any((back(w)[:, 2] < -.062) & (back(w)[:, 1] > -.060) & (np.abs(back(w)[:, 0]) < .060))]; hairs(W, (.00026, .00010), red)
    # two victory rolls, like a little pair of horns
    for sx in (-1, 1):
        def start(u, g):
            z = f.sc.c[2] - .092 + .070 * u + g.uniform(-.004, .012); x = g.uniform(.002, .020) if g.random() < .5 else g.uniform(.020, .052); p = dome(f.sc, x, z)
            if p[1] < e[1] + .064 - .5 * max(x - .045, 0): p = dome(f.sc, x, z + .012)
            return p + np.array([0, .001, 0])
        hairs(roll(f.sc, (.037, e[1] + .131, e[2] - .010), (.060, e[1] + .126, e[2] + .078), .0265, 1.9, int(NH * .42), 5 + sx, .16, start, .30, sx, 1, .30, .0009), (.00026, .00012), red)
        def temple(u, g): p = f.sc.c + f.sc.rad * np.array([math.cos(.05 + .9 * g.random()) * .99, 0, 0]); y = e[1] + g.uniform(.040, .085); z = e[2] + .012 + u * .070 + g.uniform(-.004, .010); q = 1 - ((y - f.sc.c[1]) / f.sc.rad[1]) ** 2 - ((z - f.sc.c[2]) / f.sc.rad[2]) ** 2; return np.array([f.sc.rad[0] * math.sqrt(max(q, 0)) + .001, y, z])
        hairs(roll(f.sc, (.037, e[1] + .131, e[2] - .006), (.060, e[1] + .126, e[2] + .078), .0275, 1.2, int(NH * .30), 15 + sx, .16, temple, .22, sx, -1, .55, .0009), (.00026, .00012), red)
    # round shades, pushed down so she can look over them
    D, G = mat("lens", "2a0610", .04, 0, coat=1.0), mat("gold", "f2b01e", .18, 1.0); yy, zz = e[1] - .024, e[2] - .034
    for sx in (-1, 1): solid(onhead(f, cyl(.0215, .0215, .0016, 48, .0004).rot(y=-9 * sx, x=-8).move(.031 * sx, yy, zz)), D); solid(onhead(f, torus(.0222, .0014, 56, 10).rot(y=-9 * sx, x=-8).move(.031 * sx, yy, zz)), G); solid(onhead(f, tube(curve([(.053 * sx, yy + .003, zz + .004), (.070 * sx, yy + .010, zz + .045), (.079 * sx, yy + .022, zz + .100)], 20), .0011, 8)), G)
    solid(onhead(f, tube(curve([(-.010, yy + .004, zz - .003), (0, yy + .008, zz - .006), (.010, yy + .004, zz - .003)], 12), .0013, 8)), G)
    for sx in (-1, 1): solid(onhead(f, torus(.019, .0022, 40, 10, "x").move(sx * .082, e[1] - .070, e[2] + .090)), G)
    # black leather, collar up, spikes on the shoulder
    rx, ry, rz = f.rest.T; top = f.b.h["upperarm01.L"][1]; nz = f.b.h["neck01"][2]; bod = (f.fm(f.torso + f.arm) > .4) & (f.fm(f.hand) < .5) & (f.fm(f.headw) < .3); ahead = rz < nz - .01; half = lambda q: .030 + np.clip(top + .05 - q, 0, 1) * .30
    o = np.full(len(f.v), .015) + .012 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"]); cut = np.minimum(np.where(ahead, np.abs(rx) - half(ry), 1.0), (top + .052 - 1.1 * np.maximum(.085 - np.sqrt(rx ** 2 + (rz - nz) ** 2), 0) - ry) * 3)
    leather = fabric("leather", "1c1018", .22, .05, .7, .60, 9.0, .12); cloth(f, bod & (f.fy > top - .62), o, leather, cut, 14, 2, .015); red = fabric("top", "c81428", .28, .4, .4, .25, 11); bust = top - .066; cloth(f, (f.fm(f.torso + f.hip) > .5) & (f.fy < top + .02) & (f.fy > top - .55) & (np.abs(f.fx) < .19), .0055, red, np.where(rz < nz + .02, bust + .012 * np.exp(-((np.abs(rx) - .065) / .035) ** 2) - ry, 1.0), 2)
    ch = mat("chrome", "f0eef8", .10, 1.0)
    for sx in (-1, 1):
        trim(f, [(sx * half(q), q) for q in np.linspace(top - .03, top - .5, 14)], .019, .0036, ch, .6); L = []
        for t in np.linspace(0, 1, 9): q = top + .050 - t * .150; L.append((sx * (half(q) + .004), q, sx * (half(q) + .030 + .075 * math.sin(math.pi * min(t * 1.15, 1)) + .012), q + .010))
        V = [];  # broad lapels
        for a, b_, c_, d_ in L: V += [f.surface((a, b_, -.6), (0, 0, 1), .021)[0], f.surface(((a + c_) / 2, (b_ + d_) / 2, -.6), (0, 0, 1), .031)[0], f.surface((c_, d_, -.6), (0, 0, 1), .026)[0]]
        solid(Shape(V, [[i * 3 + j, i * 3 + j + 1, (i + 1) * 3 + j + 1, (i + 1) * 3 + j] for i in range(8) for j in range(2)], 80), leather, 2)
        for i in range(9): u = (i - 4) / 4; p, nn = f.surface((sx * (.150 + .012 * (i % 2)), top + .5, nz + u * .070), (0, -1, 0), .024); q_ = np.array(Vector((0, 0, 1)).rotation_difference(Vector(nn)).to_matrix()); s_ = cyl(.0080, .0004, .034, 20, .0006).move(0, 0, .015); s_.v = s_.v @ q_.T + p; solid(s_, ch)
    neon_lights(eye, 44, left="ff5a1f", right="ff2f7a", power=34, fill=8, warm="ffe6cc", k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([-.01, -.072, 0]), fov=17.6, face=(.30, .72, .36, .78))

def charlie(mouth, blink):
    """Carburetor Charlie: ninety per cent quiff"""
    def pose(b):
        for k, x, y, z in (("spine01", 0, 8, 0), ("neck01", 2, 5, 0), ("head", 5, 9, -5)): b.turn(k, x=x, y=y, z=z)
        for sd, sx in (("L", -1), ("R", 1)): b.frames(); q = b.where("upperarm01." + sd); b.reach("upperarm01." + sd, "lowerarm01." + sd, "wrist." + sd, q + np.array([sx * .10, -.50, -.06]), q + np.array([sx * .6, -.4, .5]))
    more = {"head/head-square": .8, "head/head-fat-incr": .25, "chin/chin-width-incr": .8, "chin/chin-prominent-incr": .7, "chin/chin-cleft-incr": 1.0, "chin/chin-bones-incr": .7, "nose/nose-hump-incr": .5, "nose/nose-width2-incr": .4, "nose/nose-volume-incr": .3, "mouth/mouth-scale-horiz-incr": .5, **_talk(mouth, blink, 1.0), CC + "eyebrows-left-extern-up": .8}
    f = setup(Head(pose, female=0, muscle=.95, weight=.72, height=.5, shape=.5, old=.22, race=(.05, .10, .85), more={**more, CC + "mouth-upward-retraction": .30, CC + "mouth-retraction": .25, CC + "mouth-part-later": .2, CC + "mouth-corner-puller": .85 - .3 * mouth, CC + "mouth-open": max(mouth, .07)})); f.sc = Scalp(f, .0); e = f.sc.e; c = f.sc.c; eye = (f.eye["L"][0] + f.eye["R"][0]) / 2; cam = eye + np.array([.10, -.10, -2.6])
    _face(f, "e6a27e", "a85448", "a06a50", "d0604a", "4a2a16", cam, "1c0e12", thick=1.7, lash=.3, blink=blink, lift=-.004, arch=-.001, hairs_=360, stubble=.75, drop=.0065, tuck=.004)
    # sides combed back flat, then the quiff itself: a great elephant's trunk of hair rolling over the brow
    g = np.random.default_rng(4); G = f.sc.roots(420, 6, lambda d: not (d[1] > .055 and d[2] < .03)); paths = []; ink = hair_mat(.93, .35, .15)
    for r in G:
        K = 40; q = r - c; P = np.array([q + (np.array([math.copysign(.004, q[0]), -.010 - .2 * max(-q[1], 0) + .10 * (1 - t_) * max(q[1], 0), .095]) * t_) for t_ in np.linspace(0, 1, K)]); n_ = P / np.array([.084, .103, .108]); P = P / np.linalg.norm(n_, axis=1)[:, None] * (1.02 + .03 * g.random()); paths.append(f.to(P + c))
    hairs(fill(f.sc, G, np.array(paths), NH // 2, 8, .75, .0009, lambda d: not (d[1] > .060 and d[2] < .03)), (.00028, .00012), ink)
    def crown(u, g): x = (u - .5) * .118; return dome(f.sc, x, c[2] + g.uniform(-.055, .045), .001)
    def brow(u, g): x = (u - .5) * .112; z = c[2] - math.sqrt(max(1 - (x / .081) ** 2 - ((e[1] + .068 - c[1]) / .100) ** 2, 0)) * .103; return dome(f.sc, x * .98, z + g.uniform(.006, .034), .001)
    for a_, b_, r_, tn, k_, st, wd_, ln in (((-.052, e[1] + .132, e[2] - .026), (.052, e[1] + .132, e[2] - .026), .037, 1.7, .62, crown, 1, .62), ((-.056, e[1] + .126, e[2] + .012), (.056, e[1] + .126, e[2] + .012), .034, 1.15, .40, brow, -1, .40)): hairs(roll(f.sc, a_, b_, r_, tn, int(NH * k_), 5, .42, st, .30, 1, wd_, ln, .0010), (.00028, .00013), ink)
    for sx in (-1, 1):  # sideburns
        S = []
        for _ in range(1500): y_ = g.uniform(-.052, .040); z_ = e[2] + .068 + g.uniform(-.013 - .004 * (y_ < -.03), .012) + .10 * max(y_, 0); p, nn = f.surface((sx * .3, e[1] + y_, z_), (-sx, 0, 0), .0004); S.append(np.array([p, p + np.array([0, -.005, .0015]) + nn * .0008, p + np.array([0, -.010, .003]) + nn * .0012]))
        hairs(S, (.00022, .00010), ink)
    D, Gd = mat("lens", "0c0610", .04, 0, coat=1.0), mat("gold", "f2b01e", .18, 1.0)
    for sx in (-1, 1):
        o = [(.0215 * math.copysign(abs(math.cos(t)) ** .75, math.cos(t)) * (1.0 + .10 * math.sin(t)), .0165 * math.copysign(abs(math.sin(t)) ** .8, math.sin(t))) for t in np.linspace(0, 2 * math.pi, 40, endpoint=False)]; solid(onhead(f, plate(o, .0022, .0005, 2, "z").rot(y=-10 * sx).move(.0325 * sx, e[1] - .002, e[2] - .0245)), D); solid(onhead(f, tube([(x * 1.04, y * 1.05, 0) for x, y in o] + [(o[0][0] * 1.04, o[0][1] * 1.05, 0)], .0024, 8, cap=False).rot(y=-10 * sx).move(.0325 * sx, e[1] - .002, e[2] - .0245)), D); solid(onhead(f, tube([(.056 * sx, e[1] + .006, e[2] - .017), (.080 * sx, e[1] + .010, e[2] + .080)], .0028, 8)), D)
    solid(onhead(f, tube([(-.011, e[1] + .004, e[2] - .027), (.011, e[1] + .004, e[2] - .027)], .0026, 8)), D)
    rx, ry, rz = f.rest.T; top = f.b.h["upperarm01.L"][1]; nz = f.b.h["neck01"][2]; bod = (f.fm(f.torso + f.arm) > .4) & (f.fm(f.hand) < .5) & (f.fm(f.headw) < .3); ahead = rz < nz - .01; half = lambda q: .045 + np.clip(top + .05 - q, 0, 1) * .28; o = np.full(len(f.v), .022) + .036 * f.b.rule(["shoulder01*", "upperarm*", "lowerarm*"])
    cut = np.minimum(np.where(ahead, np.abs(rx) - half(ry), 1.0), (top + .070 - 1.1 * np.maximum(.10 - np.sqrt(rx ** 2 + (rz - nz) ** 2), 0) - ry) * 3); leather = fabric("leather", "2a1014", .24, .05, .65, .60, 9.0, .12); cloth(f, bod & (f.fy > top - .62), o, leather, cut, 8, 2, .024); cloth(f, (f.fm(f.torso) > .5) & (f.fy < top + .06) & (f.fy > top - .5) & (np.abs(f.fx) < .2), .006, fabric("tee", "f4efe6", .8, .5, 0, .35, 10), (top + .010 - ry) * 1.0 + .10 * np.abs(rx), 2)
    ch = mat("chrome", "f0eef8", .10, 1.0)
    for sx in (-1, 1):
        trim(f, [(sx * half(q), q) for q in np.linspace(top - .02, top - .5, 14)], .026, .0042, ch, .6); L = []
        for t in np.linspace(0, 1, 9): q = top + .062 - t * .17; L.append((sx * (half(q) + .004), q, sx * (half(q) + .034 + .080 * math.sin(math.pi * min(t * 1.15, 1)) + .012), q + .012))
        V = []
        for a, b_, c_, d_ in L: V += [f.surface((a, b_, -.6), (0, 0, 1), .028)[0], f.surface(((a + c_) / 2, (b_ + d_) / 2, -.6), (0, 0, 1), .040)[0], f.surface((c_, d_, -.6), (0, 0, 1), .034)[0]]
        solid(Shape(V, [[i * 3 + j, i * 3 + j + 1, (i + 1) * 3 + j + 1, (i + 1) * 3 + j] for i in range(8) for j in range(2)], 80), leather, 2)
    chain = trim(f, [(.075 * math.sin(t), top + .010 - .085 * max(math.cos(t * .5), 0) ** 1.2) for t in np.linspace(-2.2, 2.2, 40)], .012, .0024, Gd, 1.0); p, nn = f.surface((0, top - .085, -.6), (0, 0, 1), .014); solid(cyl(.015, .015, .004, 40, .001).move(*p), Gd)
    light(eye + np.array([.0, 1.0, -.9]), eye + np.array([0, .14, 0]), .35, 5, "fff0e0", 60); neon_lights(eye, 24, left="ff6a1f", right="ff3a4a", power=36, fill=5, warm="ffd8b8", k=1.5); return dict(eye=eye, cam=cam, look=eye + np.array([.0, .000, 0]), fov=16.6, face=(.28, .72, .28, .68))

SIZE = dict(stella=(1360, 1160), luke=(1240, 1080), gemma=(900, 1040), charlie=(900, 1040))
if __name__ == "__main__":
    who = sys.argv[1]; test = "test" in sys.argv; frames = dict(rest=(0, 0), mid=(.19, 0), open=(.40, 0), blink=(0, 1.0)); frames.update(down=(.0, 0, "down"), downmid=(.19, 0, "down"), downopen=(.40, 0, "down")) if who == "luke" else None; only = [a for a in sys.argv[2:] if a in frames] or (["rest"] if test else list(frames)); W, H = SIZE[who]; zoom = "zoom" in sys.argv; k = .5 if test and not zoom else 1.0
    NH, NF = (9000, 26000) if test else (19000, 60000); os.makedirs(RAW, exist_ok=True)
    for fr in only:
        t = time.time(); s = reset(int(W * k), int(H * k), 28 if test else 44); shot = globals()[who](*frames[fr]); camera(shot["cam"], shot["look"], shot["fov"])
        if fr != "rest" or zoom: s.render.use_border = True; s.render.use_crop_to_border = False; s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = shot["face"]
        render(f"{RAW}/{who}_{fr}.png"); print("SHOT", who, fr, f"{time.time() - t:.0f}s", flush=True)
