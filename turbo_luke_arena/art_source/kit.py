"""Model-making tools: shapes with proper bevels, a paint job stored on the model itself, soft shading baked in,
and a small writer for .glb files that Godot and Blender both open.

Directions match the game: x is right, y is up, -z is forwards. Sizes are metres.
"""
import json, math, struct
import numpy as np
import bpy, bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

def rgb(h):
    if not isinstance(h, str):
        return np.array(h, float)
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])

class Paint:
    """colour, gloss (0 matte, 1 glossy, 2 chrome), glow (0-1), heat (0-1), warn (0-1), part (see paint.gdshaderinc)"""
    def __init__(s, c, gloss=0.35, glow=0.0, heat=0.0, warn=None, part=0, uv=None):
        s.c, s.gloss, s.glow, s.heat, s.warn, s.part, s.uv = rgb(c), gloss, glow, heat, warn, part, uv
    def but(s, **k):
        d = dict(c=s.c, gloss=s.gloss, glow=s.glow, heat=s.heat, warn=s.warn, part=s.part, uv=s.uv); d.update(k)
        return Paint(**d)
    def code(s, p=None):
        e = s.glow
        if callable(s.heat): return s.gloss + 4 * s.part, 1 + max(0.01, min(1.0, float(s.heat(p)) if p is not None else 0.5))
        if s.heat > 0: e = 1 + s.heat
        if s.warn is not None: e = 2 + s.warn
        return s.gloss + 4 * s.part, e

class Shape:
    def __init__(s, v, f, smooth=35.0, fuv=None):
        s.v = np.asarray(v, float).reshape(-1, 3); s.f = [list(q) for q in f]; s.smooth = smooth; s.fuv = fuv
    def copy(s): return Shape(s.v.copy(), s.f, s.smooth, s.fuv)
    def move(s, x=0, y=0, z=0): s.v = s.v + np.array([x, y, z], float); return s
    def scale(s, x=1, y=None, z=None):
        y = x if y is None else y; z = x if z is None else z
        s.v = s.v * np.array([x, y, z], float)
        if x * y * z < 0: s.f = [q[::-1] for q in s.f]
        return s
    def rot(s, x=0, y=0, z=0):
        for ang, ax in ((x, "X"), (y, "Y"), (z, "Z")):
            if ang: s.v = s.v @ np.array(Matrix.Rotation(math.radians(ang), 3, ax)).T
        return s
    def mirror(s): return s.copy().scale(-1, 1, 1)
    def bend(s, fn): s.v = np.array([fn(*p) for p in s.v], float); return s
    def __add__(s, o):
        n = len(s.v); return Shape(np.vstack([s.v, o.v]), s.f + [[i + n for i in q] for q in o.f], s.smooth)

# ---------------------------------------------------------------- shapes

def _from_bm(bm, smooth=35.0):
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    r = Shape([v.co[:] for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], smooth)
    bm.free(); return r

def bevel(sh, w, seg=2, angle=25.0, prof=0.65):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in sh.v]
    for q in sh.f: bm.faces.new([vs[i] for i in q])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angle)]
    bmesh.ops.bevel(bm, geom=es, offset=w, segments=seg, profile=prof, affect="EDGES", clamp_overlap=True)
    return _from_bm(bm, sh.smooth)

def box(x, y, z, b=0.04, seg=2, taper=None):
    """taper=(x,y) scales the front end (-z)"""
    v = [(sx * x / 2, sy * y / 2, sz * z / 2) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    if taper: v = [(p[0] * (taper[0] if p[2] < 0 else 1), p[1] * (taper[1] if p[2] < 0 else 1), p[2]) for p in v]
    s = Shape(v, [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]])
    return bevel(s, b, seg) if b > 0 else s

def lathe(prof, n=24, axis="z", cap=True, arc=360.0, smooth=35.0):
    """prof: [(radius, along)], spun round an axis"""
    v, f = [], []
    full = arc >= 359.9; m = n if full else n + 1
    for r, a in prof:
        for i in range(m):
            t = math.radians(arc) * i / n
            c, s = math.cos(t) * r, math.sin(t) * r
            v.append((c, s, a) if axis == "z" else ((c, a, -s) if axis == "y" else (a, c, s)))
    for j in range(len(prof) - 1):
        for i in range(n):
            k = (i + 1) % m
            f.append([j * m + i, j * m + k, (j + 1) * m + k, (j + 1) * m + i])
    if cap and full:
        if prof[0][0] > 1e-6: f.append([i for i in range(m)][::-1])
        if prof[-1][0] > 1e-6: f.append([(len(prof) - 1) * m + i for i in range(m)])
    return clean(Shape(v, f, smooth))

def cyl(r0, r1, h, n=20, b=0.03, axis="z"):
    """r0 at the front/bottom (negative end), r1 at the other"""
    b = min(b, max(r0, r1) * 0.45, h * 0.45)
    p = []
    if r0 > b: p += [(r0 - b, -h / 2), (r0, -h / 2 + b)]
    else: p += [(r0, -h / 2)]
    if r1 > b: p += [(r1, h / 2 - b), (r1 - b, h / 2)]
    else: p += [(r1, h / 2)]
    return lathe(p, n, axis)

def ball(r=1.0, n=20, m=12, sx=1, sy=1, sz=1):
    p = [(max(math.sin(math.pi * j / m), 0) * r, -math.cos(math.pi * j / m) * r) for j in range(m + 1)]
    return lathe(p, n, "y").scale(sx, sy, sz)

def torus(R, r, n=32, m=10, axis="z", arc=360.0):
    p = [(R + r * math.cos(2 * math.pi * j / m), r * math.sin(2 * math.pi * j / m)) for j in range(m + 1)]
    return lathe(p, n, axis, cap=False, arc=arc)

def tube(path, rad, n=10, cap=True, flat=1.0, up=(0, 1, 0), twist=0.0):
    """a round (or flattened) pipe along points; rad may be one number or one per point"""
    P = np.asarray(path, float); k = len(P)
    R = np.full(k, rad, float) if np.isscalar(rad) else np.asarray(rad, float)
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    u = np.asarray(up, float)
    if abs(u @ T[0]) > 0.95: u = np.array([1.0, 0, 0])
    N = np.cross(T[0], u); N /= np.linalg.norm(N)
    v, f = [], []
    for i in range(k):
        N = N - (N @ T[i]) * T[i]; N /= np.linalg.norm(N) + 1e-9
        B = np.cross(T[i], N)
        for j in range(n):
            a = 2 * math.pi * j / n + twist * i / k
            v.append(P[i] + R[i] * (N * math.cos(a) + B * math.sin(a) * flat))
    for i in range(k - 1):
        for j in range(n):
            q = (j + 1) % n; f.append([i * n + j, i * n + q, (i + 1) * n + q, (i + 1) * n + j])
    if cap: f += [[j for j in range(n)][::-1], [(k - 1) * n + j for j in range(n)]]
    return clean(Shape(v, f))

def curve(pts, n=24):
    """smooth line through points (Catmull-Rom)"""
    P = np.asarray(pts, float); P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    segs = len(P) - 3
    for i in range(n):
        t = i / (n - 1) * segs; k = min(int(t), segs - 1); t -= k
        a, b, c, d = P[k:k + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)

def ring(w, h, z, y=0.0, x=0.0, p=2.4, n=20, top=1.0, flat=0.0):
    """one cross-section for loft(): a rounded box, w wide and h tall. top<1 narrows the top"""
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n; c, s = math.cos(t), math.sin(t)
        px = math.copysign(abs(c) ** (2 / p), c) * w / 2; py = math.copysign(abs(s) ** (2 / p), s) * h / 2
        if s > 0: px *= 1 + (top - 1) * s
        if s < 0 and flat: py *= 1 - flat
        out.append((x + px, y + py, z))
    return out

def loft(rings, cap=True, smooth=40.0):
    n = len(rings[0]); v = [p for r in rings for p in r]; f = []
    for i in range(len(rings) - 1):
        for j in range(n):
            q = (j + 1) % n; f.append([i * n + j, i * n + q, (i + 1) * n + q, (i + 1) * n + j])
    if cap: f += [[j for j in range(n)][::-1], [(len(rings) - 1) * n + j for j in range(n)]]
    return clean(Shape(v, f, smooth))

def plate(outline, thick, b=0.02, seg=1, axis="x"):
    """a flat cut-out shape given as 2D points, with thickness. axis x: points are (z, y)"""
    n = len(outline)
    a = [(p[0], p[1]) for p in outline]
    if sum(a[i][0] * a[(i + 1) % n][1] - a[(i + 1) % n][0] * a[i][1] for i in range(n)) < 0: a = a[::-1]
    v = [(p[0], p[1], -thick / 2) for p in a] + [(p[0], p[1], thick / 2) for p in a]
    f = [list(range(n))[::-1], [i + n for i in range(n)]] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    s = Shape(v, f)
    if b: s = bevel(s, b, seg)
    if axis == "x": s.v = s.v[:, [2, 1, 0]]; s.f = [q[::-1] for q in s.f]
    if axis == "y": s.v = s.v[:, [0, 2, 1]]; s.f = [q[::-1] for q in s.f]
    return s

def clean(s, d=1e-5):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in s.v]
    for q in s.f:
        try: bm.faces.new([vs[i] for i in q])
        except ValueError: pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=d)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=d)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _from_bm(bm, s.smooth)

def subdivide(s, levels=1):
    me = bpy.data.meshes.new("t"); me.from_pydata([tuple(p) for p in s.v], [], s.f); me.update()
    ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("s", "SUBSURF"); m.levels = levels
    return _eval(ob, s.smooth)

def decimate(s, ratio):
    me = bpy.data.meshes.new("t"); me.from_pydata([tuple(p) for p in s.v], [], s.f); me.update()
    ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE"); m.ratio = ratio
    return _eval(ob, s.smooth)

def _eval(ob, smooth):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    e = ob.evaluated_get(dg); me = e.to_mesh()
    r = Shape([v.co[:] for v in me.vertices], [list(p.vertices) for p in me.polygons], smooth)
    e.to_mesh_clear(); d = ob.data; bpy.data.objects.remove(ob); bpy.data.meshes.remove(d)
    return r

# ---------------------------------------------------------------- putting a model together

class Model:
    def __init__(s, name): s.name = name; s.bits = []
    def add(s, shape, paint, both=False):
        """both=True adds a mirrored copy on the other side"""
        s.bits.append((shape, paint))
        if both: s.bits.append((shape.mirror(), paint))
        return s
    def tris(s): return sum(sum(len(q) - 2 for q in b[0].f) for b in s.bits)

    def build(s, ao=48, reach=1.6, floor=0.0, ao_min=0.22, extra=None):
        """returns arrays: position, normal, colour+shelter, uv, uv2, triangles. extra: shapes that cast shelter but aren't kept"""
        tv, tf = [], []; n = 0
        for sh, _ in list(s.bits) + [(e, None) for e in (extra or [])]:
            tv += [Vector(p) for p in sh.v]; tf += [[i + n for i in q] for q in sh.f]; n += len(sh.v)
        tree = BVHTree.FromPolygons(tv, tf) if ao else None
        rng = np.random.default_rng(3); k = max(ao, 1)
        u = (np.arange(k) + 0.5) / k; phi = np.arange(k) * 2.399963
        hemi = np.stack([np.sqrt(u) * np.cos(phi), np.sqrt(u) * np.sin(phi), np.sqrt(1 - u)], 1)
        P, N, C, U, W, I = [], [], [], [], [], []
        base = 0
        for sh, paint in s.bits:
            v = sh.v
            fn, area = [], []
            for q in sh.f:
                a = np.zeros(3)
                for i in range(1, len(q) - 1): a += np.cross(v[q[i]] - v[q[0]], v[q[i + 1]] - v[q[0]])
                l = np.linalg.norm(a); fn.append(a / l if l > 1e-12 else np.array([0, 1.0, 0])); area.append(l)
            at = [[] for _ in v]
            for i, q in enumerate(sh.f):
                for c in q: at[c].append(i)
            lim = math.cos(math.radians(sh.smooth)); seen = {}
            cols = paint(sh) if callable(paint) and not isinstance(paint, Paint) else None
            for i, q in enumerate(sh.f):
                corner = []
                pt = cols[i] if cols is not None else paint
                g, e = pt.code()
                for ci, c in enumerate(q):
                    nn = np.zeros(3)
                    for j in at[c]:
                        if fn[j] @ fn[i] >= lim: nn += fn[j] * area[j]
                    l = np.linalg.norm(nn); nn = nn / l if l > 1e-12 else fn[i]
                    if sh.fuv is not None: uv = sh.fuv[i][ci]
                    elif pt.uv is not None: uv = pt.uv(v[c]) if callable(pt.uv) else pt.uv
                    else: uv = (0.0, 0.0)
                    if callable(pt.heat): g, e = pt.code(v[c])
                    key = (c, tuple(np.round(nn, 3)), tuple(np.round(uv, 5)), g, round(e, 3), tuple(np.round(pt.c, 4)))
                    if key not in seen:
                        seen[key] = base + len(seen); P.append(v[c]); N.append(nn); C.append(pt.c); U.append(uv); W.append((g, e))
                    corner.append(seen[key])
                for j in range(1, len(corner) - 1): I += [corner[0], corner[j], corner[j + 1]]
            base += len(seen)
        P, N = np.array(P), np.array(N)
        A = np.ones(len(P))
        if ao:
            for i in range(len(P)):
                nn = N[i]; t = np.cross(nn, [0, 1, 0] if abs(nn[1]) < 0.9 else [1, 0, 0]); t /= np.linalg.norm(t); b = np.cross(nn, t)
                o = Vector(P[i] + nn * 0.012); open_ = 0.0
                d = hemi @ np.stack([t, b, nn])
                for r in d:
                    if floor is not None and r[1] < -0.05 and o.y > floor and (o.y - floor) / -r[1] < reach * 1.5:
                        open_ += 0.45 * min(1.0, (o.y - floor) / -r[1] / (reach * 1.5)); continue
                    h = tree.ray_cast(o, Vector(r), reach)
                    open_ += 1.0 if h[0] is None else 0.55 * (h[3] / reach)
                A[i] = max(ao_min, min(1.0, (open_ / k) ** 0.9 * 1.12))
        return dict(name=s.name, P=P, N=N, C=np.column_stack([np.array(C), A]), U=np.array(U), W=np.array(W), I=np.array(I))

def write_glb(path, meshes):
    """meshes: results of Model.build(); each becomes a named object in the file"""
    blob = bytearray(); views, accs, ms, nodes = [], [], [], []
    def put(a, target, kind, comp, norm=False, mm=False):
        while len(blob) % 4: blob.append(0)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob.extend(a.tobytes())
        d = dict(bufferView=len(views) - 1, componentType=comp, count=len(a), type=kind)
        if norm: d["normalized"] = True
        if mm: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(d); return len(accs) - 1
    for m in meshes:
        at = dict(POSITION=put(m["P"].astype("<f4"), 34962, "VEC3", 5126, mm=True), NORMAL=put(m["N"].astype("<f4"), 34962, "VEC3", 5126),
                  COLOR_0=put(np.clip(m["C"] * 255 + 0.5, 0, 255).astype("u1"), 34962, "VEC4", 5121, norm=True),
                  TEXCOORD_0=put(m["U"].astype("<f4"), 34962, "VEC2", 5126), TEXCOORD_1=put(m["W"].astype("<f4"), 34962, "VEC2", 5126))
        idx = put(m["I"].astype("<u4").reshape(-1), 34963, "SCALAR", 5125)
        ms.append(dict(name=m["name"], primitives=[dict(attributes=at, indices=idx, material=0)])); nodes.append(dict(name=m["name"], mesh=len(ms) - 1, **({"translation": [float(x) for x in m["at"]]} if m.get("at") is not None else {})))
    while len(blob) % 4: blob.append(0)
    js = dict(asset=dict(version="2.0", generator="Turbo Luke art_source"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=ms,
              accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blob))], materials=[dict(name="paint", doubleSided=True, pbrMetallicRoughness=dict(roughnessFactor=0.5, metallicFactor=0.0))])
    j = json.dumps(js, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print(f"{path.split('/')[-1]}: " + ", ".join(f"{m['name']} {len(m['I']) // 3}" for m in meshes))
