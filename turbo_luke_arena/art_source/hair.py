"""Grows hairstyles strand by strand. A few hundred guide locks follow the skull and then fall; thousands of
strands gather round them, so it combs into glossy waves the way an airbrush artist would paint it."""
import math
import numpy as np
from mathutils import Vector

LINE_A = [0, .45, .80, 1.05, 1.30, 1.50, 1.75, 2.05, 2.6, math.pi]
LINE_Y = [.068, .066, .054, .034, .000, .014, .012, -.020, -.046, -.052]

class Scalp:
    def __init__(s, head, line=0.0, crown=(.081, .100, .103), centre=(.034, .088)):
        s.h = head; e = (head.e0["L"] + head.e0["R"]) / 2; s.e = e; s.c = np.array([0, e[1] + centre[0], e[2] + centre[1]]); s.rad = np.array(crown); s.line = line
        v = head.rest; w = head.b.rule(["head", "neck03", "special*", "tempor*", "ocul*"]); s.f = [q for q in head.F if w[q].min() > .3 and v[q][:, 1].min() > e[1] - .07]
        a = np.array([np.linalg.norm(np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])) for q in s.f]); s.p = a / a.sum()
    def grows(s, p):
        a = math.atan2(abs(p[0]), -(p[2] - s.c[2])); return p[1] - s.e[1] > np.interp(a, LINE_A, LINE_Y) + s.line
    def roots(s, n, seed=1, where=None):
        g = np.random.default_rng(seed); v = s.h.rest; out = []
        while len(out) < n:
            q = s.f[g.choice(len(s.f), p=s.p)]; a, b = g.random(2); p = (v[q[0]] * (1 - a) + v[q[1]] * a) * (1 - b) + (v[q[3 % len(q)]] * (1 - a) + v[q[2]] * a) * b
            if s.grows(p) and (where is None or where(p - s.c)): out.append(p)
        return np.array(out)

def ease(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def waves(sc, dip=0.0, part=.022, vol=.030, long=.40, wave=.014, pitch=.105, sweep=.0, n_guides=420, n=15000, seed=1, tuck=.0, curl=.03, blow=(0, 0, 0), top=.0, lift=.55, tight=.38, messy=.0022, shoulder=.018):
    """long loose waves from a side parting. All in the head's own resting space, then moved into place"""
    g = np.random.default_rng(seed); G = sc.roots(n_guides, seed); c, rad = sc.c, sc.rad; K = 46; ds = long / (K - 1); paths = []; body = sc.h.tree; R, t0 = sc.h.R, sc.h.t; Ri = R.T
    down = Ri @ np.array([0, -1.0, 0])
    for r in G:
        side = 1.0 if r[0] > part else -1.0; lay = g.uniform(.25, 1.0); u = (r - c) / rad; nrm = u / rad; nrm /= np.linalg.norm(nrm); far = min(abs(r[0] - part) / .05, 1)
        d = np.array([side * .85, lift * (1 - far * .7), .30 + sweep * (1 - far)]); d -= nrm * (d @ nrm) * .75; d /= np.linalg.norm(d); p = r.copy(); P = [p.copy()]; phase = g.normal(0, .20) + side * .4
        for i in range(1, K):
            q = (p - c) / rad; rr = np.linalg.norm(q); nrm = q / rad; nrm /= np.linalg.norm(nrm)
            free = ease(.004, -.050, p[1] - sc.e[1]); goal = down * 1.0 + np.array([side * .10, 0, .10]) + np.array(blow) * free
            if free < .98: goal = goal - nrm * (goal @ nrm) * (1 - free); goal[2] += .22 * (1 - free) * (1 if r[2] < c[2] else .3)
            goal /= np.linalg.norm(goal); k = .16 + .10 * free; d = d * (1 - k) + goal * k; d /= np.linalg.norm(d); p = p + d * ds
            q = (p - c) / rad; rr = np.linalg.norm(q); off = 1 + (vol * lay * ease(0, 7, i) + top * max(nrm[1], 0) * lay) / rad.mean()
            if p[1] > sc.e[1] - .055 and rr < off: p = c + q / rr * off * rad
            P.append(p.copy())
        P = np.array(P)
        if dip and r[2] < c[2] - .055 and side * dip > 0:  # the heavy side of the parting
            b_ = np.exp(-((np.arange(K) * ds - .058) / .036) ** 2) * abs(dip) * (1 - .55 * min(abs(r[0] - part) / .06, 1)); P = P + np.outer(b_, [side * .010, -.040, -.022])
        T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = (P - c) * np.array([1, .15, 1]); N /= np.linalg.norm(N, axis=1)[:, None]; S = np.cross(T, N); S /= np.linalg.norm(S, axis=1)[:, None] + 1e-9
        s_ = np.arange(K) * ds; w = ease(.05, .15, s_) * wave * (1 + .35 * ease(.2, .4, s_)); ph = 2 * math.pi * P[:, 1] / pitch + phase; P = P + S * (w * np.sin(ph) * side)[:, None] + N * (w * .85 * np.cos(ph))[:, None]
        e = ease(long * .80, long, s_); P = P + (-N * .6 * side * side) * (curl * e ** 2)[:, None] + np.array([0, 1, 0]) * (curl * .7 * e ** 3)[:, None]
        W = P @ R.T + t0
        for i in range(6, K):  # rests on the shoulders rather than sinking in
            near = body.find_nearest(Vector(W[i]))
            if near[0] is not None:
                dn = np.array(W[i]) - np.array(near[0]); nn = np.array(near[1]); m = shoulder * (.4 + lay) if W[i][1] < sc.h.eye["L"][0][1] - .16 else .003
                if dn @ nn < m: W[i] = np.array(near[0]) + nn * m
        for _ in range(2): W[2:-1] = W[2:-1] * .5 + (W[1:-2] + W[3:]) * .25
        paths.append(W)
    return fill(sc, G, np.array(paths), n, seed + 1, tight, messy, part=part)

def fill(sc, G, paths, n, seed, tight=.38, messy=.0022, where=None, spread=1.0, part=None):
    """strands round the guides: apart at the root, gathered at the tip"""
    from scipy.spatial import cKDTree
    g = np.random.default_rng(seed); r = sc.roots(n, seed, where); ap = (lambda q: q) if part is None else (lambda q: q + np.outer(np.sign(q[:, 0] - part), [1.0, 0, 0]))  # hair either side of a parting keeps to its own side
    if part is not None: r = np.vstack([r, sc.roots(n // 4, seed + 7, lambda d: d[2] < -.03 and abs(d[0] - part) < .045)]); n = len(r)
    dist, idx = cKDTree(ap(G)).query(ap(r), k=3); K = paths.shape[1]; u = np.linspace(0, 1, K)[:, None]; R = sc.h.R; out = []; keep = (1 - u) ** .8 * (1 - tight) + tight * (.55 + .45 * np.sin(u * 9 + 1) * u)
    for i in range(n):
        w = 1 / (dist[i] + .0012) ** 3; w /= w.sum(); w = w if g.random() < .72 else np.array([1.0, 0, 0]); base = sum(w[j] * paths[idx[i][j]] for j in range(3)); at = sum(w[j] * G[idx[i][j]] for j in range(3)); d = (r[i] - at) @ R.T
        j1, j2 = g.normal(0, 1, 3), g.normal(0, 1, 3); jit = messy * (np.outer(u[:, 0], j1) * .55 + np.outer(np.sin(u[:, 0] * 5 + j1[0] * 3) * u[:, 0], j2) * .55); cut = g.uniform(.86, 1.0) if g.random() < .8 else g.uniform(.6, .9); P = base + d * keep * spread + jit
        k = max(int(K * cut), 6); out.append(P[:k])
    return out

def roll(sc, a, b, radius, turns=1.6, n=2600, seed=3, bulge=.25, start=None, thick=.35, flip=1, wind=1, lean=.45, mess=.0012):
    """a victory roll: hair wound round a line from a to b (head space). start: where the strands grow from"""
    g = np.random.default_rng(seed); a, b = np.asarray(a, float), np.asarray(b, float); ax = b - a; L = np.linalg.norm(ax); ax /= L; up = np.array([0, 1.0, 0]); X = np.cross(ax, up); X /= np.linalg.norm(X); Y = np.cross(X, ax) * (1 if (np.cross(X, ax) @ up) > 0 else -1); X = X * wind; out = []
    for i in range(n):
        u = g.random(); r0 = radius * (1 + bulge * math.sin(math.pi * u)) * (1 - thick * g.random() ** 1.4); c = a + ax * L * u; t0 = g.uniform(-.25, .25); th = np.linspace(0, turns * 2 * math.pi, 40); rr = r0 * (1 - .52 * (th / th[-1]) ** 1.3); wob = g.normal(0, mess, 3)
        P = c + np.outer(np.cos(th + t0) * rr, X) + np.outer(np.sin(th + t0) * rr, Y) + np.outer(np.sin(th * .5) * .004 * (u - .5), ax) + np.outer(th / th[-1], wob)
        if start is not None:
            s = np.asarray(start(u, g), float); q = np.linspace(0, 1, 12)[:, None]; m = (s + P[0]) / 2 + (P[0] - c) * lean; P = np.vstack([(1 - q) ** 2 * s + 2 * q * (1 - q) * m + q ** 2 * P[0], P[1:]])
        P = P * np.array([flip, 1, 1]); out.append(sc.h.to(P))
    return out

def dome(sc, x, z, lift=0.0):
    """the top of the skull at a given spot, in head space"""
    q = 1 - ((x - sc.c[0]) / sc.rad[0]) ** 2 - ((z - sc.c[2]) / sc.rad[2]) ** 2; return np.array([x, sc.c[1] + sc.rad[1] * math.sqrt(max(q, 0)) + lift, z])

def fur(points, normals, faces, long=.022, n=9000, seed=5, comb=(0, -.3, 0)):
    g = np.random.default_rng(seed); out = []; faces = [q for q in faces if len(q) == 4]; m = len(faces); tuft = g.normal(0, .30, (m, 3))
    for i in range(n):
        k = g.integers(0, m); q = faces[k]; a, b = g.random(2); w = ((1 - a) * (1 - b), a * (1 - b), a * b, (1 - a) * b); p = sum(points[j] * u for j, u in zip(q, w)); d = sum(normals[j] * u for j, u in zip(q, w)) + tuft[k] + g.normal(0, .26, 3) + np.array(comb); d /= np.linalg.norm(d); L = long * g.uniform(.6, 1.15); b = g.normal(0, .35, 3); u = np.linspace(0, 1, 5)[:, None]; out.append(p + d * L * u + b * L * .35 * u ** 2)
    return out
