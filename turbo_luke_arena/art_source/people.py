"""Bodies for the riders and portraits, shaped and posed from the MakeHuman base mesh (its data is CC0).

Get the data with:  git clone https://github.com/makehumancommunity/mpfb2
and point MH at mpfb2/src/mpfb/data if it isn't in the usual place.
"""
import gzip, json, math, os
import numpy as np
import bpy  # noqa: F401  (mathutils comes with it)
from mathutils import Matrix, Vector

MH = os.environ.get("MH", "/home/claude/makehumancommunity/mpfb2/src/mpfb/data")
_base = None

def _load():
    global _base
    if _base: return _base
    v, uv, groups, cur = [], [], {}, None
    for l in open(f"{MH}/3dobjs/base.obj"):
        p = l.split()
        if not p: continue
        if p[0] == "v": v.append([float(x) for x in p[1:4]])
        elif p[0] == "vt": uv.append([float(x) for x in p[1:3]])
        elif p[0] == "g": cur = p[1]
        elif p[0] == "f":
            q = [x.split("/") for x in p[1:]]
            groups.setdefault(cur, []).append(([int(x[0]) - 1 for x in q], [int(x[1]) - 1 for x in q]))
    _base = dict(v=np.array(v), uv=np.array(uv), g=groups, rig=json.load(open(f"{MH}/rigs/standard/rig.default.json")),
                 w=json.load(open(f"{MH}/rigs/standard/weights.default.json"))["weights"])
    return _base

def target(path):
    """a shape change: (vertex numbers, offsets)"""
    f = f"{MH}/targets/{path}.target.gz"
    d = np.array([[float(x) for x in l.split()] for l in gzip.open(f, "rt") if l.strip() and l[0] != "#"]).reshape(-1, 4)
    return d[:, 0].astype(int), d[:, 1:4]

def _mix(x, lo, mid, hi):
    x = min(max(x, 0), 1)
    return [(lo, 1 - 2 * x), (mid, 2 * x)] if x < 0.5 else [(mid, 2 - 2 * x), (hi, 2 * x - 1)]

class Body:
    """female 0..1, muscle/weight/height/shape 0..1, old 0 (25) to 1 (90), race: weights for african, asian, caucasian"""
    def __init__(s, female=1.0, muscle=0.5, weight=0.5, height=0.5, shape=0.7, old=0.05, race=(0.33, 0.33, 0.34), cup=0.5, firm=0.6, scale=1.0, bighead=1.0, more={}):
        b = _load(); v = b["v"].copy()
        def add(path, w):
            if abs(w) > 1e-4:
                i, d = target(path); v[i] += d * w
        for gd, gw in (("female", female), ("male", 1 - female)):
            for ag, aw in (("young", 1 - old), ("old", old)):
                for r, rw in zip(("african", "asian", "caucasian"), race): add(f"macrodetails/{r}-{gd}-{ag}", gw * aw * rw)
                for mu, mw in _mix(muscle, "minmuscle", "averagemuscle", "maxmuscle"):
                    for we, ww in _mix(weight, "minweight", "averageweight", "maxweight"):
                        w = gw * aw * mw * ww
                        if w < 1e-4: continue
                        add(f"macrodetails/universal-{gd}-{ag}-{mu}-{we}", w)
                        if abs(height - 0.5) > 0.01: add(f"macrodetails/height/{gd}-{ag}-{mu}-{we}-{'maxheight' if height > 0.5 else 'minheight'}", w * abs(height - 0.5) * 2)
                        if abs(shape - 0.5) > 0.01: add(f"macrodetails/proportions/{gd}-{ag}-{mu}-{we}-{'idealproportions' if shape > 0.5 else 'uncommonproportions'}", w * abs(shape - 0.5) * 2)
                        if gd == "female":
                            for cu, cw in _mix(cup, "mincup", "averagecup", "maxcup"):
                                for fi, fw in _mix(firm, "minfirmness", "averagefirmness", "maxfirmness"):
                                    p = f"breast/{gd}-{ag}-{mu}-{we}-{cu}-{fi}"
                                    if cw * fw > 1e-4 and os.path.exists(f"{MH}/targets/{p}.target.gz"): add(p, w * cw * fw)
        for k, w in more.items(): add(k, w)
        # metres, and facing the way everything in the game faces (-z)
        s.v = v * np.array([-0.1, 0.1, -0.1]) * scale; s.g = b["g"]; s.uv = b["uv"]
        body = np.unique([i for q, _ in s.g["body"] for i in q]); s.v[:, 1] -= s.v[body, 1].min()
        s._joints(); s.G = None
        if bighead != 1.0:  # a little caricature: heads read better at a distance
            w = s.rule(["head", "jaw", "special*", "oris*", "levator*", "orbic*", "ocul*", "tempor*", "risor*", "tongue*", "eye*"])
            for gname in ("helper-l-eye", "helper-r-eye"): w[np.unique([i for q, _ in s.g[gname] for i in q])] = 1
            c = s.h["head"].copy(); s.v = c + (s.v - c) * (1 + (bighead - 1) * w)[:, None]; s._joints()

    def _pt(s, e):
        if e["strategy"] == "CUBE": return s.v[np.unique([i for q, _ in s.g[e["cube_name"]] for i in q])].mean(0)
        if e["strategy"] == "VERTEX": return s.v[e["vertex_index"]]
        return s.v[e["vertex_indices"]].mean(0)

    def _joints(s):
        r = _base["rig"]; s.par = {k: b["parent"] for k, b in r.items()}
        s.h = {k: s._pt(b["head"]) for k, b in r.items()}; s.t = {k: s._pt(b["tail"]) for k, b in r.items()}
        s.order, seen = [], set()
        def go(k):
            if k in seen: return
            if s.par[k]: go(s.par[k])
            seen.add(k); s.order.append(k)
        for k in r: go(k)
        s.R = {k: np.eye(3) for k in r}; s.off = np.zeros(3)

    # ---- posing. Turns are about the world's own axes, starting from the resting body
    def turn(s, bone, x=0, y=0, z=0):
        for a, ax in ((x, "X"), (y, "Y"), (z, "Z")):
            if a: s.R[bone] = np.array(Matrix.Rotation(math.radians(a), 3, ax)) @ s.R[bone]
        return s
    def frames(s):
        s.G = {}
        for k in s.order:
            p = s.G[s.par[k]] if s.par[k] else (np.eye(3), s.off)
            r = p[0] @ s.R[k]; s.G[k] = (r, p[0] @ s.h[k] + p[1] - r @ s.h[k])
        return s.G
    def where(s, bone, end="h"):
        if s.G is None: s.frames()
        r, t = s.G[bone]; return r @ (s.h if end == "h" else s.t)[bone] + t
    def _swing(s, bone, d0, d1):
        p = s.G[s.par[bone]][0]
        q = Vector(d0).rotation_difference(Vector(p.T @ np.asarray(d1))); s.R[bone] = np.array(q.to_matrix())
    def reach(s, top, low, end, goal, pole):
        """bend a limb so that its end lands on goal, with the middle joint pushed towards pole"""
        s.frames(); A = s.where(top); goal = np.asarray(goal, float)
        l1 = np.linalg.norm(s.h[low] - s.h[top]); l2 = np.linalg.norm(s.h[end] - s.h[low])
        d = goal - A; L = min(np.linalg.norm(d), (l1 + l2) * 0.998); u = d / np.linalg.norm(d)
        a = (l1 * l1 - l2 * l2 + L * L) / (2 * L); hh = math.sqrt(max(l1 * l1 - a * a, 0))
        w = np.asarray(pole, float) - A; w -= (w @ u) * u; w /= np.linalg.norm(w)
        mid = A + u * a + w * hh
        s.R[top] = np.eye(3); s._swing(top, s.h[low] - s.h[top], mid - A); s.frames()
        s.R[low] = np.eye(3); s._swing(low, s.h[end] - s.h[low], A + u * L - mid); s.frames(); return s
    def point(s, bone, d, child=None):
        """aim a bone in a direction"""
        s.frames(); e = s.h[child] if child else s.t[bone]
        s.R[bone] = np.eye(3); s._swing(bone, e - s.h[bone], d); s.frames(); return s
    def grip(s, side, curl=62, thumb=28):
        """close a hand round something"""
        k = s.h["finger2-1." + side] - s.h["finger5-1." + side]; k /= np.linalg.norm(k)
        palm = np.cross(s.h["finger3-1." + side] - s.h["wrist." + side], k); sg = 1 if palm[1] < 0 else -1
        for f in "2345":
            for j, a in zip("123", (0.95, 1.25, 0.8)):
                s.R[f"finger{f}-{j}.{side}"] = np.array(Matrix.Rotation(math.radians(curl * a * sg), 3, Vector(k)))
        for j in "23": s.R[f"finger1-{j}.{side}"] = np.array(Matrix.Rotation(math.radians(thumb * sg), 3, Vector(k)))
        s.G = None; return s
    def posed(s):
        s.frames(); out = np.zeros_like(s.v); tot = np.zeros(len(s.v))
        for k, l in _base["w"].items():
            if not l or k not in s.G: continue
            a = np.array(l); i = a[:, 0].astype(int); w = a[:, 1]; r, t = s.G[k]
            out[i] += w[:, None] * (s.v[i] @ r.T + t); tot[i] += w
        r, t = s.G["head"]; m = tot < 1e-4
        out[m] = s.v[m] @ r.T + t; tot[m] = 1
        return out / tot[:, None]
    def rule(s, bones):
        """how much each vertex belongs to a set of bones, 0..1. Names may end in * """
        o = np.zeros(len(s.v))
        for k, l in _base["w"].items():
            if any(k == b or (b.endswith("*") and k.startswith(b[:-1])) for b in bones) and l:
                a = np.array(l); o[a[:, 0].astype(int)] += a[:, 1]
        return np.clip(o, 0, 1)
    def faces(s, group="body"): return [q for q, _ in s.g[group]]

def normals(v, faces):
    n = np.zeros_like(v)
    for q in faces:
        a = np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])
        if len(q) == 4: a = a + np.cross(v[q[2]] - v[q[0]], v[q[3]] - v[q[0]])
        for i in q: n[i] += a
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)

def smooth(v, faces, rounds=4, k=0.5, keep=None):
    """evens out lumps (toes under a boot, folds under a jacket)"""
    nb = {}
    for q in faces:
        for i in range(len(q)): nb.setdefault(q[i], set()).update((q[i - 1], q[(i + 1) % len(q)]))
    v = v.copy(); ids = np.array(list(nb)); L = [np.array(list(nb[i])) for i in ids]
    for _ in range(rounds):
        m = np.array([v[l].mean(0) for l in L]); w = k if keep is None else (k * (1 - keep[ids]))[:, None]
        v[ids] += (m - v[ids]) * w
    return v

def shell(body, v, faces, off, rounds=2, lip=0.02):
    """a piece of clothing: some of the body's faces, pushed outwards, with a turned-in edge. off: number or per-vertex array"""
    from kit import Shape
    n = normals(v, body.faces()); o = np.full(len(v), off, float) if np.isscalar(off) else off
    w = smooth(v, faces, rounds) if rounds else v
    w = w + n * o[:, None]
    ids = sorted({i for q in faces for i in q}); at = {k: j for j, k in enumerate(ids)}
    V = [w[i] for i in ids]; F = [[at[i] for i in q] for q in faces]
    if lip:
        cnt = {}
        for q in F:
            for i in range(len(q)):
                a, b = q[i], q[(i + 1) % len(q)]; cnt[(a, b)] = cnt.get((a, b), 0) + 1
        inner = {}
        for a, b in [e for e in cnt if (e[1], e[0]) not in cnt]:
            for i in (a, b):
                if i not in inner: inner[i] = len(V); V.append(v[ids[i]] - n[ids[i]] * lip)
            F.append([b, a, inner[a], inner[b]])
    s = Shape(np.array(V), F, 60.0); s.src = np.array(ids + [ids[i] for i in (inner if lip else {})]); return s

def nearest(points, cloud):
    from scipy.spatial import cKDTree
    return cKDTree(cloud).query(points)[1]
