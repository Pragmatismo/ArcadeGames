"""A photo studio for the character portraits: skin, eyes, lashes, hair and neon lights, rendered with Cycles.
Shapes come in with the game's directions (y up, facing -z) and are turned round for Blender."""
import math, os
import numpy as np
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
import people as pp
from kit import rgb

def B(p):  # game directions to Blender's
    p = np.asarray(p, float); return np.stack([-p[..., 0], p[..., 2], p[..., 1]], -1)
def lin(h): c = rgb(h); return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)) + (1.0,)

def reset(w, h, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = samples; s.cycles.use_denoising = True
    try: s.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception: pass
    s.cycles.max_bounces = 6; s.cycles.transparent_max_bounces = 24; s.cycles.use_adaptive_sampling = True; s.cycles.adaptive_threshold = .03
    s.render.resolution_x, s.render.resolution_y = w, h; s.render.film_transparent = True; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGBA"; s.render.image_settings.color_depth = "16"
    s.view_settings.view_transform = "Standard"; s.render.threads_mode = "AUTO"
    wd = bpy.data.worlds.new("w"); s.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (.05, .03, .09, 1); wd.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    # shiny things need something to reflect: the same brochure sky as the game's chrome
    t = wd.node_tree; N, L = t.nodes, t.links; bg = N["Background"]; lp, tc, sep, cr, mx = N.new("ShaderNodeLightPath"), N.new("ShaderNodeTexCoord"), N.new("ShaderNodeSeparateXYZ"), N.new("ShaderNodeValToRGB"), N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    mr = N.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -1; mr.inputs[2].default_value = 1; L.new(tc.outputs["Generated"], sep.inputs[0]); L.new(sep.outputs[2], mr.inputs[0]); L.new(mr.outputs[0], cr.inputs[0]); e = cr.color_ramp.elements
    stops = [(0, "1a0a2e"), (.30, "6a1a5a"), (.485, "2a0f3a"), (.50, "ffe0d0"), (.60, "ff9ac0"), (.74, "8fd8ff"), (.88, "ffffff"), (1, "c8e8ff")]; e[0].position, e[0].color = stops[0][0], lin(stops[0][1]); e[1].position, e[1].color = stops[-1][0], lin(stops[-1][1])
    for p_, c_ in stops[1:-1]: q = e.new(p_); q.color = lin(c_)
    L.new(lp.outputs["Is Glossy Ray"], mx.inputs[0]); mx.inputs[6].default_value = (.05, .03, .09, 1); L.new(cr.outputs[0], mx.inputs[7]); L.new(mx.outputs[2], bg.inputs[0]); return s

def camera(at, look, fov, roll=0.0):
    c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); bpy.context.scene.collection.objects.link(o); c.angle = math.radians(fov); c.sensor_fit = "VERTICAL"
    a, l = Vector(B(at)), Vector(B(look)); o.location = a; o.rotation_euler = ((l - a).to_track_quat("-Z", "Y") @ Matrix.Rotation(math.radians(roll), 3, "Z").to_quaternion()).to_euler(); bpy.context.scene.camera = o; return o

def light(at, look, size, power, col, spread=180):
    l = bpy.data.lights.new("l", "AREA"); l.shape = "DISK"; l.size = size; l.energy = power; l.color = lin(col)[:3]; l.spread = math.radians(spread); o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o)
    a, k = Vector(B(at)), Vector(B(look)); o.location = a; o.rotation_euler = (k - a).to_track_quat("-Z", "Y").to_euler(); o.visible_camera = False; return o

def mat(name, col, rough=.5, metal=0.0, coat=0.0, emit=0.0, sss=0.0, sheen=0.0, spec=.5, trans=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; p = m.node_tree.nodes["Principled BSDF"].inputs
    p["Base Color"].default_value = lin(col); p["Roughness"].default_value = rough; p["Metallic"].default_value = metal; p["Coat Weight"].default_value = coat; p["Coat Roughness"].default_value = .08; p["Specular IOR Level"].default_value = spec
    if emit: p["Emission Color"].default_value = lin(col); p["Emission Strength"].default_value = emit
    if sss: p["Subsurface Weight"].default_value = sss; p["Subsurface Radius"].default_value = (1.0, .35, .2); p["Subsurface Scale"].default_value = .012
    if sheen: p["Sheen Weight"].default_value = sheen
    if trans: p["Transmission Weight"].default_value = trans; p["IOR"].default_value = 1.376
    return m

def mesh(name, v, faces, m, smooth=True, sub=0, uv=None, col=None, game=True, cut=None):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in (B(v) if game else v)], [], [list(q) for q in faces]); me.update()
    if uv is not None:
        l = me.uv_layers.new(name="uv"); i = 0
        for q in uv:
            for k in q: l.data[i].uv = k; i += 1
    if col is not None:
        a = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.column_stack([col, np.ones(len(col))]).ravel())
    a = me.attributes.new("cut", "FLOAT", "POINT"); a.data.foreach_set("value", np.ones(len(v), np.float32) if cut is None else np.asarray(cut, np.float32))
    if smooth: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
    if sub: s = o.modifiers.new("s", "SUBSURF"); s.levels = s.render_levels = sub
    return o

def solid(sh, m, sub=0, cut=None): return mesh("s", sh.v, sh.f, m, sh.smooth > 45, sub, cut=cut) if sh.smooth > 45 else _auto(sh, m, sub)
def _auto(sh, m, sub):
    o = mesh("s", sh.v, sh.f, m, True, sub); g = o.modifiers.new("e", "EDGE_SPLIT"); g.split_angle = math.radians(sh.smooth); return o

def hairs(curves, radii, m, name="hair"):
    """curves: list of (n,3) arrays; radii: root and tip thickness"""
    n = [len(c) for c in curves]; cu = bpy.data.hair_curves.new(name); cu.add_curves(n)
    P = B(np.vstack(curves)).astype(np.float32); cu.attributes["position"].data.foreach_set("vector", P.ravel())
    r = np.concatenate([np.interp(np.linspace(0, 1, k), [0, .7, 1], [radii[0], (radii[0] + radii[1]) * .6, radii[1]]) for k in n]).astype(np.float32)
    a = cu.attributes.get("radius") or cu.attributes.new("radius", "FLOAT", "POINT"); a.data.foreach_set("value", r)
    o = bpy.data.objects.new(name, cu); bpy.context.scene.collection.objects.link(o); cu.materials.append(m); return o

def hair_mat(melanin, red, rough=.28, tint=None, wild=.35):
    m = bpy.data.materials.new("hair"); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); o = t.nodes.new("ShaderNodeOutputMaterial"); h = t.nodes.new("ShaderNodeBsdfHairPrincipled")
    if tint: h.parametrization = "COLOR"; h.inputs["Color"].default_value = lin(tint)
    else: h.parametrization = "MELANIN"; h.inputs["Melanin"].default_value = melanin; h.inputs["Melanin Redness"].default_value = red
    h.inputs["Roughness"].default_value = rough; h.inputs["Radial Roughness"].default_value = .35; h.inputs["Coat"].default_value = .25
    for k in ("Random Color", "Random Roughness"):
        if k in h.inputs: h.inputs[k].default_value = wild
    i = t.nodes.new("ShaderNodeHairInfo"); t.links.new(i.outputs["Random"], h.inputs["Random"]); t.links.new(h.outputs[0], o.inputs[0]); return m

def fabric(name, col, rough=.45, sheen=.5, coat=0.0, fold=.35, size=9.0, weave=0.0, metal=0.0, col2=None):
    """cloth with folds in it. Anywhere the mesh's 'cut' value is below zero is snipped away"""
    m = mat(name, col, rough, metal, coat, sheen=sheen); t = m.node_tree; N = t.nodes; L = t.links; p = N["Principled BSDF"]; c = N.new("ShaderNodeTexCoord")
    n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = size; n.inputs["Detail"].default_value = 2.5; n.inputs["Distortion"].default_value = 1.4; mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.0, 1.0, .45); L.new(c.outputs["Object"], mp.inputs[0]); L.new(mp.outputs[0], n.inputs[0])
    b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = fold; b.inputs["Distance"].default_value = .03; L.new(n.outputs[0], b.inputs["Height"]); last = b
    if weave: w = N.new("ShaderNodeTexNoise"); w.inputs["Scale"].default_value = 420; b2 = N.new("ShaderNodeBump"); b2.inputs["Strength"].default_value = weave; b2.inputs["Distance"].default_value = .002; L.new(c.outputs["Object"], w.inputs[0]); L.new(w.outputs[0], b2.inputs["Height"]); L.new(b.outputs[0], b2.inputs["Normal"]); last = b2
    L.new(last.outputs[0], p.inputs["Normal"])
    a = N.new("ShaderNodeAttribute"); a.attribute_name = "cut"; g = N.new("ShaderNodeMath"); g.operation = "GREATER_THAN"; g.inputs[1].default_value = 0.0; L.new(a.outputs["Fac"], g.inputs[0]); L.new(g.outputs[0], p.inputs["Alpha"]); return m

# ---------------------------------------------------------------- the face
def skin(tone, lips, lids, blush, scalp="1a0c10", gloss=.36):
    """tone etc are colours; the MakeHuman masks say where the makeup goes"""
    T = os.path.join(pp.MH, "textures"); m = bpy.data.materials.new("skin"); m.use_nodes = True; t = m.node_tree; N = t.nodes; L = t.links; p = N["Principled BSDF"]
    uv = N.new("ShaderNodeUVMap"); uv.uv_map = "uv"
    def mask(f): i = N.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(f"{T}/mpfb_{f}.jpg", check_existing=True); i.image.colorspace_settings.name = "Non-Color"; L.new(uv.outputs[0], i.inputs[0]); return i.outputs[0]
    a = N.new("ShaderNodeVertexColor"); a.layer_name = "paint"; sep = N.new("ShaderNodeSeparateColor"); L.new(a.outputs[0], sep.inputs[0])
    cur = N.new("ShaderNodeRGB"); cur.outputs[0].default_value = lin(tone); cur = cur.outputs[0]
    def over(fac, col, amt=1.0):
        nonlocal cur
        x = N.new("ShaderNodeMix"); x.data_type = "RGBA"; k = N.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = amt; L.new(fac, k.inputs[0]); L.new(k.outputs[0], x.inputs[0]); L.new(cur, x.inputs[6]); x.inputs[7].default_value = lin(col); cur = x.outputs[2]
    over(sep.outputs[0], blush, .55); over(sep.outputs[1], lids, .85); over(mask("lips"), lips, .93); over(sep.outputs[2], scalp, .92); over(mask("fingernails"), "ff2f7a", .95)
    L.new(cur, p.inputs["Base Color"])
    r = N.new("ShaderNodeMapRange"); L.new(mask("lips"), r.inputs[0]); r.inputs[3].default_value = gloss + .06; r.inputs[4].default_value = .16; L.new(r.outputs[0], p.inputs["Roughness"])
    p.inputs["Subsurface Weight"].default_value = .22; p.inputs["Subsurface Radius"].default_value = (1.0, .32, .16); p.inputs["Subsurface Scale"].default_value = .010; p.inputs["Specular IOR Level"].default_value = .42; p.inputs["Coat Weight"].default_value = .10; p.inputs["Coat Roughness"].default_value = .32
    return m

def eye_mat(iris, ring="10101c"):
    m = bpy.data.materials.new("eye"); m.use_nodes = True; t = m.node_tree; N = t.nodes; L = t.links; p = N["Principled BSDF"]; a = N.new("ShaderNodeVertexColor"); a.layer_name = "paint"; L.new(a.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .25; p.inputs["Specular IOR Level"].default_value = .3; p.inputs["Emission Strength"].default_value = .10; L.new(a.outputs[0], p.inputs["Emission Color"]); return m

def eyeball(c, r, look, iris, big=.56, white="f3eef2"):
    """c centre, r radius, look: direction. The iris is painted straight onto a very fine ball"""
    n, k = 160, 120; th = np.linspace(0, math.pi, k + 1); ph = np.linspace(0, 2 * math.pi, n, endpoint=False)
    T, PH = np.meshgrid(th, ph, indexing="ij"); d = np.stack([np.sin(T) * np.cos(PH), np.sin(T) * np.sin(PH), -np.cos(T)], -1).reshape(-1, 3); T = T.ravel(); PH = PH.ravel()
    w = np.asarray(look, float); w /= np.linalg.norm(w); R = np.array(Vector((0, 0, -1)).rotation_difference(Vector(w)).to_matrix()); lim = math.asin(big); q = T / lim
    rng = np.random.default_rng(2); streak = sum(np.sin(PH * f + rng.uniform(0, 6.28)) * a for f, a in ((23, .5), (41, .35), (67, .3), (11, .4))); I, W = rgb(iris), rgb(white)
    col = np.where((q < 1)[:, None], I * (.70 + .50 * np.clip(1 - np.abs(q - .62) * 1.8, 0, 1) + .10 * streak)[:, None] + rgb("ffd98a") * (.28 * np.exp(-((q - .48) / .12) ** 2))[:, None], W)
    limb = np.clip(1 - np.abs(q - .97) / .13, 0, 1)[:, None]; col = col * (1 - .82 * limb); col = np.where((q < .43)[:, None], .008, col); red = np.clip((q - 1.35) / 1.2, 0, 1)[:, None]; col = col * (1 - red * np.array([.05, .20, .18]))
    dish = np.where(q < 1, -.035 * (1 - q ** 2), 0); v = (d * (r * (1 + dish))[:, None]) @ R.T + c; f = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(k) for j in range(n)]
    col = np.where(col <= .04045, col / 12.92, ((np.clip(col, 0, 1) + .055) / 1.055) ** 2.4); mesh("eye", v, f, eye_mat(iris), col=col)
    bump = np.where(q < 1.15, .055 * (1 - (q / 1.15) ** 2), 0); mesh("cornea", (d * (r * (1.012 + bump))[:, None]) @ R.T + c, f, mat("cornea", "ffffff", 0.0, trans=1.0))

class Head:
    """a body from the neck up, ready to be made up and photographed"""
    def __init__(s, pose=None, **body):
        s.b = pp.Body(**body); (pose or (lambda b: None))(s.b); s.b.frames(); s.v = s.b.posed(); s.F = s.b.faces(); s.n = pp.normals(s.v, s.F); s.R, s.t = s.b.G["head"]; s.rest = s.b.v
        s.tree = BVHTree.FromPolygons([Vector(p) for p in s.v], s.F); s.e0 = {k: s.b.h["eye." + k] for k in "LR"}
        g = s.b.g; s.eye = {}
        for k, nme in (("L", "helper-l-eye"), ("R", "helper-r-eye")):
            i = np.unique([a for q, _ in g[nme] for a in q]); c = (s.v[i].min(0) + s.v[i].max(0)) / 2; s.eye[k] = (s.v[i].mean(0) * .0 + c, np.linalg.norm(s.v[i] - c, axis=1).max())
    def liner(s, m, thick=.00085, wing=.007):
        """a line of kohl along the upper lid, flicked out at the corner"""
        for k in "lr":
            fs = [q for q, _ in s.b.g[f"helper-{k}-eyelashes-2"]]; ids = np.unique([i for q in fs for i in q]); c = s.eye[k.upper()][0]; far = {i: np.linalg.norm(s.v[i] - c) for i in ids}; roots = set()
            for q in fs: roots |= set(sorted(q, key=lambda i: far[i])[:2])
            pr = sorted(roots, key=lambda i: s.rest[i][0] * (1 if k == "r" else -1)); P = s.v[pr]; out = (P[-1] - P[-3]); out /= np.linalg.norm(out); tip = P[-1] + (out + np.array([0, .75, .15]) @ s.R.T) * wing * .62
            from kit import tube, curve; path = curve(np.vstack([P[1:], [tip]]), 40); fr = np.array([0, 0, -1.0]) @ s.R.T; w = np.interp(np.linspace(0, 1, 40), [0, .3, .82, 1], [.25, .8, 1.35, .1]) * thick
            solid(tube(path + fr * .0006, w, 8), m)
    def on_rest(s, p):
        """carries a point near the resting body along with the pose"""
        d = np.linalg.norm(s.rest - np.asarray(p, float), axis=1); i = np.argsort(d)[:6]; w = 1 / (d[i] + 1e-4); w /= w.sum(); return np.asarray(p, float) + ((s.v[i] - s.rest[i]) * w[:, None]).sum(0)
    def surface(s, start, way, lift=0.0):
        """fires a line at the resting body; returns where it lands once posed, lifted off by a little"""
        if not hasattr(s, "rtree"): s.rtree = BVHTree.FromPolygons([Vector(p) for p in s.rest], s.F)
        h = s.rtree.ray_cast(Vector(start), Vector(way).normalized()); p = np.array(h[0]) if h[0] is not None else np.asarray(start, float); a = s.on_rest(p); n = s.tree.find_nearest(Vector(a)); return a + np.array(n[1]) * lift, np.array(n[1])
    def to(s, p): return np.asarray(p, float) @ s.R.T + s.t  # from resting head space to where it is now
    def body(s, m, sub=2, blush=1.0, lids=1.0, wing=1.0, stubble=0.0):
        r = s.rest; col = np.zeros((len(r), 3)); keep = [i for i in range(len(s.F))]
        for k in "LR":
            e = s.e0[k]; sx = -1 if k == "L" else 1; d = r - e; ox = d[:, 0] * sx; oy = d[:, 1]
            col[:, 0] = np.maximum(col[:, 0], blush * np.exp(-((ox - .012) / .022) ** 2 - ((oy + .034 - ox * .45) / .014) ** 2) * (r[:, 2] < e[2] + .06))
            up = np.exp(-((ox - .004) / .021) ** 2 - ((oy - .0125 - np.maximum(ox, 0) * .30) / .0085) ** 2) * (r[:, 2] < e[2] + .04); col[:, 1] = np.maximum(col[:, 1], lids * up)
        if stubble:  # shares the eyeshadow's channel
            e = (s.e0["L"] + s.e0["R"]) / 2; y_ = r[:, 1] - e[1]; jaw = np.clip((-.046 - y_) / .016, 0, 1) * np.clip((y_ + .150) / .03, 0, 1) * np.clip((e[2] + .105 - r[:, 2]) / .03, 0, 1); lip = np.exp(-(r[:, 0] / .034) ** 4 - ((y_ + .076) / .014) ** 4); tash = np.exp(-(r[:, 0] / .030) ** 4 - ((y_ + .058) / .008) ** 2); col[:, 1] = np.maximum(jaw * (1 - lip * .9), tash * .9) * stubble
        if hasattr(s, "sc"):  # the scalp is painted dark, so a parting reads as hair rather than skin
            from hair import LINE_A, LINE_Y
            a = np.arctan2(np.abs(r[:, 0]), -(r[:, 2] - s.sc.c[2])); over = r[:, 1] - s.sc.e[1] - np.interp(a, LINE_A, LINE_Y) - s.sc.line; col[:, 2] = np.clip((over + .001) / .010, 0, 1) * (np.linalg.norm((r - s.sc.c) / s.sc.rad, axis=1) < 1.35)
        uv = [[tuple(s.b.uv[i]) for i in q] for _, q in s.b.g["body"]]
        s.ob = mesh("body", s.v, s.F, m, True, sub, uv, col); return s.ob
    def eyes(s, look, iris, big=.56):
        for k in "LR": c, r = s.eye[k]; eyeball(c, r * .985, np.asarray(look, float) - c, iris, big)
    def lashes(s, m, upper=1.0, lower=.55, n=74, thick=.00016):
        out = []
        for k in "lr":
            for part, long in (("2", upper), ("1", lower)):
                fs = [q for q, _ in s.b.g.get(f"helper-{k}-eyelashes-{part}", [])]
                if not fs: continue
                # each strip has a root edge on the lid and a tip edge in the air
                ids = np.unique([i for q in fs for i in q]); c = s.eye[k.upper()][0]; far = {i: np.linalg.norm(s.v[i] - c) for i in ids}
                roots, tips = [], []
                for q in fs:
                    q2 = sorted(q, key=lambda i: far[i]); roots += [tuple(sorted(q2[:2]))]; tips += [tuple(sorted(q2[2:]))]
                pr = sorted({i for e in roots for i in e}, key=lambda i: s.rest[i][0]); pt = sorted({i for e in tips for i in e}, key=lambda i: s.rest[i][0])
                A, T = s.v[pr], s.v[pt]; g = np.random.default_rng(3)
                for j in range(int(n * (1 if part == "2" else .7))):
                    u = (j + g.uniform(-.3, .3)) / n * (1 if part == "2" else 1 / .7); u = min(max(u, 0), 1); a = np.array([np.interp(u, np.linspace(0, 1, len(A)), A[:, i]) for i in range(3)]); b = np.array([np.interp(u, np.linspace(0, 1, len(T)), T[:, i]) for i in range(3)])
                    out_ = u if k == "r" else 1 - u; b = a + (b - a) * long * (.75 + .55 * out_) * g.uniform(.88, 1.1); w = np.linspace(0, 1, 7)[:, None]; sag = np.array([0, (.0022 if part == "2" else -.0008) * long, 0]) @ s.R.T
                    out.append(a + (b - a) * w + sag * (w ** 2.2) - sag * .5 * np.sin(w * math.pi))
        if out: hairs(out, (thick, thick * .18), m, "lashes")
    def on_face(s, x, y, lift=.0004):
        """the point on the skin in front of the face at a resting position"""
        o = s.to((x, y, -.30)); d = np.array([0, 0, 1.0]) @ s.R.T; h = s.tree.ray_cast(Vector(o), Vector(d)); return np.array(h[0]) + np.array(h[1]) * lift if h[0] is not None else o + d * .15
    def brows(s, m, arch=.0, thick=1.0, n=230, lift=.0, long=1.0, hair=.00017):
        g = np.random.default_rng(9); out = []
        for k in "LR":
            e = s.e0[k]; sx = -1 if k == "L" else 1
            for i in range(n):
                u = g.random(); x = -.017 + .043 * long * u; y = .0215 + lift + (.0075 + arch) * math.sin(min(u / .72, 1.4) * math.pi / 2) - .0105 * max(u - .66, 0) * 2.2; w = .0034 * thick * (1 - u) ** .45 * (1 if u < .75 else .8); off = g.uniform(-1, 1) * w
                p = np.array([x, y + off]); along = ((.0075 + arch) * math.cos(min(u / .72, 1.4) * math.pi / 2) * math.pi / 2 / .72 - .0231 * (u > .66)) / (.043 * long); t = np.array([1.0, along + max(thick - .8, 0) * .5 * (1 - u) + g.uniform(-.12, .12) - off * 60]); t /= np.linalg.norm(t); L = g.uniform(.0045, .0075) * (1 if u < .8 else .7); P = [s.on_face(e[0] + sx * (p[0] + t[0] * L * q), e[1] + p[1] + t[1] * L * q, .0003 + .0007 * q) for q in np.linspace(0, 1, 4)]; out.append(np.array(P))
        hairs(out, (hair, hair * .35), m, "brows")

def render(path): bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
