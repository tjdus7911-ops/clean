"""Builds rigged, clothed, animated human characters from the CC0 MakeHuman base assets.

Run:  python3 blender/scripts/build_human.py <mh_data_dir> <out_dir>
Source assets: https://github.com/makehumancommunity/makehuman (data/ - CC0 1.0)
Produces <name>.blend (source) + <name>.glb (Godot) for:
  kang_taesik      - company CEO NPC (56, male)
  entity_residual  - Chapter 1 anomaly (humanoid, elongated fingers/limbs)
"""
import bpy, bmesh, json, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Euler

MH = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mh/makehuman/data"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/clean/game/assets/characters"
SRC = os.path.join(os.path.dirname(__file__), "..", "source")
TEX = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)

# ------------------------------------------------------------------ loading
def load_obj(path):
    V, VT, F = [], [], []
    group = None
    with open(path) as fh:
        for line in fh:
            if line.startswith("v "):
                V.append([float(x) for x in line.split()[1:4]])
            elif line.startswith("vt "):
                VT.append([float(x) for x in line.split()[1:3]])
            elif line.startswith("g "):
                group = line.split()[1]
            elif line.startswith("f "):
                vs, ts = [], []
                for tok in line.split()[1:]:
                    p = tok.split("/")
                    vs.append(int(p[0]) - 1)
                    ts.append(int(p[1]) - 1 if len(p) > 1 and p[1] else -1)
                F.append((vs, ts, group))
    return np.array(V, np.float64), np.array(VT, np.float64), F

BASE_V, BASE_VT, BASE_F = load_obj(f"{MH}/3dobjs/base.obj")
SKEL = json.load(open(f"{MH}/rigs/default.mhskel"))
WEIGHTS = json.load(open(f"{MH}/rigs/default_weights.mhw"))["weights"]

def load_target(rel):
    idx, d = [], []
    with open(f"{MH}/targets/{rel}") as fh:
        for line in fh:
            if line[0] in "#\n":
                continue
            p = line.split()
            idx.append(int(p[0])); d.append([float(p[1]), float(p[2]), float(p[3])])
    return np.array(idx, dtype=np.int64), np.array(d, dtype=np.float64).reshape(-1, 3)

def apply_targets(V, targets):
    V = V.copy()
    for rel, w in targets:
        if w <= 0:
            continue
        i, d = load_target(rel)
        V[i] += d * w
    return V

def macro_targets(gender="male", age=25, race="asian", muscle=0.5, weight=0.5, height=0.5):
    """Mimics MakeHuman's macro modifier weighting (simplified)."""
    t = []
    # age: 25 -> young, 90 -> old
    if age >= 25:
        wy = 1 - (age - 25) / 65.0; wo = 1 - wy
        ages = [("young", wy), ("old", wo)]
    else:
        ages = [("young", 1.0)]
    mus = [("averagemuscle", 1 - abs(muscle - 0.5) * 2), ("maxmuscle" if muscle > 0.5 else "minmuscle", abs(muscle - 0.5) * 2)]
    wei = [("averageweight", 1 - abs(weight - 0.5) * 2), ("maxweight" if weight > 0.5 else "minweight", abs(weight - 0.5) * 2)]
    for a, wa in ages:
        if wa <= 0: continue
        t.append((f"macrodetails/{race}-{gender}-{a}.target", wa))
        for m, wm in mus:
            for w_, ww in wei:
                if wm * ww * wa <= 0: continue
                t.append((f"macrodetails/universal-{gender}-{a}-{m}-{w_}.target", wa * wm * ww))
                hk = "maxheight" if height > 0.5 else "minheight"
                hw = abs(height - 0.5) * 2
                if hw > 0:
                    t.append((f"macrodetails/height/{gender}-{a}-{m}-{w_}-{hk}.target", wa * wm * ww * hw))
    return t

def to_blender(V):
    """MakeHuman (dm, Y-up, +Z front) -> Blender (m, Z-up, -Y front)."""
    return np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1) * 0.1

# ------------------------------------------------------------------ helpers
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def img(name):
    p = os.path.abspath(f"{TEX}/{name}.png")
    if not os.path.exists(p):
        return None
    im = bpy.data.images.load(p, check_existing=True)
    return im

def make_mat(name, albedo=None, color=(0.8, 0.8, 0.8, 1), rough=0.6, normal=None, metal=0.0, alpha=False, uv_scale=1.0, vcol=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Base Color"].default_value = color
    uvn = None
    if uv_scale != 1.0:
        uvn = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (uv_scale, uv_scale, 1)
        nt.links.new(uvn.outputs["UV"], mp.inputs["Vector"])
        uvn = mp
    if albedo and img(albedo):
        tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img(albedo)
        if uvn: nt.links.new(uvn.outputs[0], tx.inputs["Vector"])
        nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
        if alpha:
            nt.links.new(tx.outputs["Alpha"], bsdf.inputs["Alpha"])
            m.blend_method = "HASHED" if hasattr(m, "blend_method") else None
    if normal and img(normal):
        tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img(normal)
        tx.image.colorspace_settings.name = "Non-Color"
        if uvn: nt.links.new(uvn.outputs[0], tx.inputs["Vector"])
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tx.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m

# ------------------------------------------------------------------ character construction
def joint_pos(VB, jname):
    return VB[SKEL["joints"][jname]].mean(0)

def build_character(name, targets, scale_to=None, mats=None, eyes="brown",
                    deform=None, eyebrow=True, vcolor="man"):
    reset()
    M = mats() if mats else {}
    body_mat = M.get("body"); outfit = M.get("outfit", ()); hair = M.get("hair")
    Vmh = apply_targets(BASE_V, targets)
    VB = to_blender(Vmh)
    # optional uniform scale to target height
    body_idx = sorted({i for vs, ts, g in BASE_F if g == "body" for i in vs})
    zmin, zmax = VB[body_idx, 2].min(), VB[body_idx, 2].max()
    s = 1.0
    if scale_to:
        s = scale_to / (zmax - zmin)
    VB = (VB - np.array([0, 0, zmin])) * s
    # ---- mesh with all verts (indices kept for weights/joints), faces only from 'body'
    me = bpy.data.meshes.new(name + "_body")
    faces = [vs for vs, ts, g in BASE_F if g == "body"]
    fuvs = [ts for vs, ts, g in BASE_F if g == "body"]
    me.from_pydata(VB.tolist(), [], faces)
    uvl = me.uv_layers.new(name="UVMap")
    li = 0
    for poly, ts in zip(me.polygons, fuvs):
        for k, lidx in enumerate(poly.loop_indices):
            uvl.data[lidx].uv = BASE_VT[ts[k]]
    me.validate(); me.update()
    for p in me.polygons:
        p.use_smooth = True
    body = bpy.data.objects.new(name + "_body", me)
    bpy.context.scene.collection.objects.link(body)
    # ---- vertex groups (weights)
    dominant = np.full(len(VB), "", dtype=object)
    domw = np.zeros(len(VB))
    for bone, lst in WEIGHTS.items():
        vg = body.vertex_groups.new(name=bone)
        by = {}
        for vi, w in lst:
            by.setdefault(w, []).append(vi)
            if w > domw[vi]:
                domw[vi] = w; dominant[vi] = bone
        for w, vis in by.items():
            vg.add(vis, w, "REPLACE")
    # ---- armature
    arm = bpy.data.armatures.new(name + "_rig")
    rig = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for bname, b in SKEL["bones"].items():
        e = arm.edit_bones.new(bname)
        e.head = Vector(joint_pos(VB, b["head"]))
        e.tail = Vector(joint_pos(VB, b["tail"]))
        if (e.tail - e.head).length < 1e-4:
            e.tail = e.head + Vector((0, 0, 0.01))
        eb[bname] = e
    for bname, b in SKEL["bones"].items():
        if b["parent"]:
            eb[bname].parent = eb[b["parent"]]
        pl = SKEL["planes"].get(b.get("rotation_plane") or "", None)
        if pl:
            p1, p2, p3 = [Vector(joint_pos(VB, j)) for j in pl]
            n = (p2 - p1).cross(p3 - p2)
            if n.length > 1e-6:
                eb[bname].align_roll(n.normalized())
    bpy.ops.object.mode_set(mode="OBJECT")
    body.parent = rig
    mod = body.modifiers.new("Armature", "ARMATURE"); mod.object = rig

    # ---- optional deformation (entity): pose-scale bones then apply as rest
    if deform:
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="POSE")
        for bname, sc in deform.items():
            if bname in rig.pose.bones:
                rig.pose.bones[bname].scale = Vector(sc)
        bpy.ops.object.mode_set(mode="OBJECT")
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.modifier_apply(modifier="Armature")
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode="POSE")
        bpy.ops.pose.armature_apply(selected=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        mod = body.modifiers.new("Armature", "ARMATURE"); mod.object = rig
        # refresh VB from deformed mesh
        VB = np.array([v.co[:] for v in body.data.vertices])

    # categorize vertices for clothing
    def cat(b):
        if b == "": return "none"
        if b.startswith(("finger", "metacarpal", "wrist")): return "hand"
        if b.startswith(("foot", "toe")): return "foot"
        if b.startswith(("upperleg", "lowerleg", "pelvis")) or b == "root": return "leg"
        if b.startswith(("lowerarm",)): return "forearm"
        if b.startswith(("upperarm", "shoulder", "clavicle", "spine", "breast")): return "torso"
        return "head"
    vcat = np.array([cat(b) for b in dominant])
    waist_z = joint_pos(VB, SKEL["bones"]["spine05"]["head"])[2] + 0.06 if "spine05" in SKEL["bones"] else 0.95 * s
    neck_z = joint_pos(VB, SKEL["bones"]["neck01"]["head"])[2]

    # ---- vertex colors (lips, cheeks, stubble, nails) for natural skin
    if vcolor:
        cl = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
        mouth = (joint_pos(VB, SKEL["bones"]["oris01"]["head"]) if "oris01" in SKEL["bones"] else VB.mean(0))
        eyeL = joint_pos(VB, SKEL["bones"]["eye.L"]["head"]); eyeR = joint_pos(VB, SKEL["bones"]["eye.R"]["head"])
        jaw = joint_pos(VB, SKEL["bones"]["jaw"]["tail"])
        rng = np.random.default_rng(5)
        cols = np.ones((len(VB), 4))
        for i, p in enumerate(VB):
            c = np.array([1.0, 1.0, 1.0])
            dm = np.linalg.norm((p - mouth) * np.array([1.0, 2.2, 2.6]))
            if vcolor == "man":
                if dm < 0.03 and vcat[i] == "head":
                    c = c * np.array([0.86, 0.70, 0.68])  # lips
                # stubble on jaw/chin/upper lip
                if vcat[i] == "head" and p[2] < mouth[2] + 0.02 and p[2] > jaw[2] - 0.03 and p[1] < mouth[1] + 0.06 and dm > 0.028:
                    c = c * 0.86
                for e in (eyeL, eyeR):
                    de = np.linalg.norm((p - e) * np.array([1, 1.5, 1.2]))
                    if de < 0.032:
                        c = c * (0.86 + 0.14 * de / 0.032)
                    # eyebrow: arched band above the eye, painted into vertex color
                    dx = (p[0] - e[0]) * (1 if e[0] > 0 else -1)
                    if p[1] < e[1] + 0.012 and abs(dx) < 0.03:
                        arch = e[2] + 0.021 + 0.006 * math.cos(dx / 0.03 * 1.4) - (0.004 if dx > 0.015 else 0)
                        thick = 0.0045 * (1.0 - 0.5 * max(0, dx) / 0.03) + 0.002
                        dd = abs(p[2] - arch)
                        if dd < thick * 1.6:
                            k = 1 - max(0.0, dd - thick) / (thick * 0.6)
                            c = c * (1 - 0.78 * max(0, min(1, k)))
            elif vcolor == "entity":
                for e in (eyeL, eyeR):
                    de = np.linalg.norm((p - e) * np.array([1, 0.8, 1.2]))
                    if de < 0.045:
                        c = c * (0.05 + 0.95 * (de / 0.045) ** 2.5)
                if dm < 0.03:
                    c = c * 0.6
                if vcat[i] == "hand":
                    c = c * 0.8
            cols[i, :3] = np.clip(c * (0.97 + 0.03 * rng.random()), 0, 1)
        for i in range(len(VB)):
            cl.data[i].color = cols[i]

    if body_mat:
        body.data.materials.append(body_mat)

    # ---- clothing shells from body surface
    covered = set()
    def shell(cname, pred, offset, mat, cuts=(), smooth=0, offset_fn=None):
        bm = bmesh.new(); bm.from_mesh(me)
        bm.verts.ensure_lookup_table()
        dele = [f for f in bm.faces if not pred(f)]
        bmesh.ops.delete(bm, geom=dele, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        for co, no in cuts:   # clean straight hems: remove geometry on +normal side
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(co), plane_no=Vector(no).normalized(), clear_outer=True)
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        for _ in range(smooth):
            inner = [v for v in bm.verts if not v.is_boundary]
            bmesh.ops.smooth_vert(bm, verts=inner, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        bm.normal_update()
        for v in bm.verts:
            o = offset_fn(v.co) if offset_fn else offset
            v.co += v.normal * o
        cm = bpy.data.meshes.new(cname)
        bm.to_mesh(cm); bm.free()
        for p in cm.polygons: p.use_smooth = True
        cm.materials.clear(); cm.materials.append(mat)
        if "Col" in cm.color_attributes:
            cm.color_attributes.remove(cm.color_attributes["Col"])
        ob = bpy.data.objects.new(cname, cm)
        bpy.context.scene.collection.objects.link(ob)
        return ob
    def finish(ob):
        for vg in body.vertex_groups:
            if vg.name not in ob.vertex_groups:
                ob.vertex_groups.new(name=vg.name)
        ob.parent = rig
        md = ob.modifiers.new("Armature", "ARMATURE"); md.object = rig
        return ob

    vz = VB[:, 2]
    def face_cats(f):
        return [vcat[v.index] for v in f.verts]
    def fz(f):
        return np.mean([vz[v.index] for v in f.verts])
    J = lambda b, end="head": Vector(joint_pos(VB, SKEL["bones"][b][end]))
    ankle_z = J("foot.L")[2]; knee_z = J("lowerleg01.L")[2]
    neck = J("neck01"); nz = neck[2]
    def wrist_cuts(back):
        out = []
        for sd in "LR":
            w = J(f"wrist.{sd}"); e = J(f"lowerarm01.{sd}")
            d = (w - e).normalized()
            out.append((w - d * back, d))
        return out
    parts = {}
    for item in outfit:
        kind, mat = item
        cats_upper = ("torso", "forearm", "leg", "head", "hand")
        if kind == "shirt":
            pred = lambda f: all(c in cats_upper for c in face_cats(f)) and fz(f) > waist_z - 0.12 and fz(f) < nz + 0.06
            cuts = [((0, neck[1], nz + 0.045), (0, -0.55, 1)), ((0, 0, waist_z - 0.08), (0, 0, -1))] + wrist_cuts(0.01)
            ob = shell(name + "_" + kind, pred, 0.004, mat, cuts, smooth=3)
        elif kind == "jacket":
            pred = lambda f: all(c in cats_upper for c in face_cats(f)) and fz(f) > waist_z - 0.2 and fz(f) < nz + 0.06
            cuts = [((0, neck[1], nz + 0.012), (0, -0.7, 1)), ((0, 0, waist_z - 0.17), (0, 0, -1))] + wrist_cuts(0.035)
            ob = shell(name + "_" + kind, pred, 0.013, mat, cuts, smooth=6)
        elif kind == "pants":
            pred = lambda f: all(c in ("leg", "torso", "foot") for c in face_cats(f)) and fz(f) < waist_z + 0.1
            cuts = [((0, 0, waist_z + 0.03), (0, 0, 1)), ((0, 0, ankle_z + 0.035), (0, 0, -1))]
            def poff(co):
                k = max(0.0, min(1.0, (knee_z - co.z) / max(0.01, knee_z - ankle_z)))
                return 0.009 + 0.014 * k
            ob = shell(name + "_" + kind, pred, 0.009, mat, cuts, smooth=8, offset_fn=poff)
        elif kind == "shoes":
            pred = lambda f: all(c in ("foot", "leg") for c in face_cats(f)) and fz(f) < ankle_z + 0.08
            cuts = [((0, 0, ankle_z + 0.05), (0, 0, 1))]
            ob = shell(name + "_" + kind, pred, 0.011, mat, cuts, smooth=14)
        else:
            continue
        sol = ob.modifiers.new("Solid", "SOLIDIFY"); sol.thickness = 0.003; sol.offset = -1
        finish(ob)
        parts[kind] = ob

    # ---- hair shell (scalp)
    if hair:
        eyeL = joint_pos(VB, SKEL["bones"]["eye.L"]["head"])
        top = VB[body_idx, 2].max() if not deform else vz.max()
        brow_z = eyeL[2] + 0.035
        front_y = eyeL[1]
        def hpred(f):
            cs = face_cats(f)
            if not all(c == "head" for c in cs): return False
            c = np.mean([VB[v.index] for v in f.verts], 0)
            return c[2] > eyeL[2] - 0.07
        ey, ez = eyeL[1], eyeL[2]
        hcuts = [((0, ey + 0.012, ez + 0.05), (0, -1, -0.55)),          # forehead hairline
                 ((0, 0, ez - 0.065), (0, 0, -1)),                       # nape
                 ((0.068, ey + 0.035, ez + 0.012), (1, -0.6, -1.1)),     # left temple/ear
                 ((-0.068, ey + 0.035, ez + 0.012), (-1, -0.6, -1.1)),  # right temple/ear
                 ((0.074, ey + 0.09, ez - 0.03), (1, -0.2, -0.8)),       # behind left ear
                 ((-0.074, ey + 0.09, ez - 0.03), (-1, -0.2, -0.8))]
        ob = shell(name + "_hair", hpred, 0.006, hair, hcuts, smooth=2)
        bm = bmesh.new(); bm.from_mesh(ob.data)
        rr = np.random.default_rng(3)
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * (0.002 + 0.003 * rr.random())
        bm.to_mesh(ob.data); bm.free()
        sol = ob.modifiers.new("Solid", "SOLIDIFY"); sol.thickness = 0.006; sol.offset = -1
        finish(ob)

    # ---- eyebrows
    if False and eyebrow and hair:
        browmat = make_mat("Brow", color=(0.05, 0.045, 0.04, 1), rough=0.8)
        eyeL = joint_pos(VB, SKEL["bones"]["eye.L"]["head"]); eyeR = joint_pos(VB, SKEL["bones"]["eye.R"]["head"])
        def bpred(f):
            c = np.mean([VB[v.index] for v in f.verts], 0)
            for e in (eyeL, eyeR):
                dx = c[0] - e[0]
                if abs(dx) < 0.026 and (e[2] + 0.017 + abs(dx) * 0.15) < c[2] < (e[2] + 0.027 + abs(dx) * 0.05) and c[1] < e[1] + 0.005:
                    return True
            return False
        finish(shell(name + "_brows", bpred, 0.0015, browmat))

    # hide body faces completely covered by clothes (prevents poke-through)
    if parts:
        bm = bmesh.new(); bm.from_mesh(me)
        rem = []
        for f in bm.faces:
            cs = face_cats(f); z = fz(f)
            cov = False
            if "shirt" in parts and all(c in ("torso", "forearm") for c in cs) and z > waist_z - 0.03 and z < neck_z - 0.03:
                cov = True
            if "pants" in parts and all(c in ("leg", "torso") for c in cs) and z < waist_z - 0.0:
                ankle = joint_pos(VB, SKEL["bones"]["foot.L"]["head"])[2]
                if z > ankle + 0.07: cov = True
            if "shoes" in parts and all(c == "foot" for c in cs):
                cov = True
            if cov: rem.append(f)
        bmesh.ops.delete(bm, geom=rem, context="FACES")
        bm.to_mesh(me); bm.free()

    # remove verts not used by any face (helpers/joints)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me); bm.free()

    # ---- eyes (fitted with mhclo)
    if eyes:
        eobj = fit_proxy(f"{MH}/eyes/high-poly/high-poly.mhclo", f"{MH}/eyes/high-poly/high-poly.obj", Vmh, s, zmin, name + "_eyes")
        if eyes == "black":
            em = make_mat("EyeBlack", color=(0.01, 0.01, 0.01, 1), rough=0.05)
        else:
            em = make_mat("Eye", albedo=None, rough=0.08)
            tx = em.node_tree.nodes.new("ShaderNodeTexImage")
            tx.image = bpy.data.images.load(os.path.abspath(os.path.join(OUT, "eye_darkbrown.png")))
            em.node_tree.links.new(tx.outputs["Color"], em.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
            em.node_tree.links.new(tx.outputs["Alpha"], em.node_tree.nodes["Principled BSDF"].inputs["Alpha"])
            try:
                em.surface_render_method = "BLENDED"
            except Exception:
                em.blend_method = "BLEND"
        eobj.data.materials.append(em)
        # weights: eyes follow eye bones (or head)
        vg = eobj.vertex_groups.new(name="eye.L"); vg2 = eobj.vertex_groups.new(name="eye.R")
        for v in eobj.data.vertices:
            (vg if v.co.x > 0 else vg2).add([v.index], 1.0, "REPLACE")
        if deform:
            # entity: eyes deform via pose application -> place relative to head bone
            pass
        finish(eobj)
    return rig, body

def fit_proxy(mhclo, objp, Vmh, s, zmin, oname):
    V, VT, F = load_obj(objp)
    refs, scales = [], {}
    with open(mhclo) as fh:
        inv = False
        for line in fh:
            p = line.split()
            if not p: continue
            if p[0] in ("x_scale", "y_scale", "z_scale"):
                scales[p[0][0]] = (int(p[1]), int(p[2]), float(p[3]))
            elif p[0] == "verts":
                inv = True; continue
            elif inv and len(p) == 9:
                refs.append(p)
            elif inv and p[0] in ("delete_verts", "weights", "material"):
                inv = False
    def sc(ax, k):
        a, b, d = scales[ax]
        return abs(Vmh[a][k] - Vmh[b][k]) / d
    sx, sy, sz = sc("x", 0), sc("y", 1), sc("z", 2)
    out = []
    for r in refs:
        v1, v2, v3 = int(r[0]), int(r[1]), int(r[2])
        w = [float(x) for x in r[3:6]]; o = [float(x) for x in r[6:9]]
        c = Vmh[v1] * w[0] + Vmh[v2] * w[1] + Vmh[v3] * w[2] + np.array([o[0] * sx, o[1] * sy, o[2] * sz])
        out.append(c)
    out = to_blender(np.array(out))
    out = (out - np.array([0, 0, zmin])) * s
    me = bpy.data.meshes.new(oname)
    me.from_pydata(out.tolist(), [], [vs for vs, ts, g in F])
    uvl = me.uv_layers.new(name="UVMap")
    for poly, (vs, ts, g) in zip(me.polygons, F):
        for k, lidx in enumerate(poly.loop_indices):
            if ts[k] >= 0: uvl.data[lidx].uv = VT[ts[k]]
        poly.use_smooth = True
    ob = bpy.data.objects.new(oname, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob

# ------------------------------------------------------------------ animation
def key_pose(rig, frame, pose):
    """pose: bone -> (rx, ry, rz) degrees in bone local space."""
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
    for bname, rot in pose.items():
        pb = rig.pose.bones.get(bname)
        if not pb: continue
        pb.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
        pb.keyframe_insert("rotation_euler", frame=frame)

def key_loc(rig, frame, bname, loc):
    pb = rig.pose.bones[bname]
    pb.location = Vector(loc)
    pb.keyframe_insert("location", frame=frame)

def new_action(rig, name):
    if rig.animation_data is None:
        rig.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    # reset pose
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)
    return act

def push_nla(rig, act):
    tr = rig.animation_data.nla_tracks.new(); tr.name = act.name
    tr.strips.new(act.name, int(act.frame_range[0]), act)
    rig.animation_data.action = None

# Bone-local rotation conventions for the MakeHuman default rig (measured, see docs/CHARACTERS.md):
#  upperarm01.L: X- lowers arm toward body, Z+ moves it backward      (R: X mirrored, Z same)
#  lowerarm01  : Z- flexes elbow forward
#  neck01/head : Z- nods forward, Y turns, X tilts sideways
#  spine03     : Z- bends forward, X side-bend, Y twist
#  upperleg01  : Z+ hip flexion (leg forward), X+ adducts L (mirror for R)
#  lowerleg01  : Z- bends knee (foot back)
def arm(side, down, back=0.0, twist=0.0):
    return ((-down if side == "L" else down), twist, back)

def anim_human(rig, _unused=None):
    base = {"upperarm01.L": arm("L", 50, 26), "upperarm01.R": arm("R", 50, 26),
            "lowerarm01.L": (0, 0, -12), "lowerarm01.R": (0, 0, -12)}
    for sd in "LR":
        for fng in range(2, 6):
            base[f"finger{fng}-1.{sd}"] = (0, 0, -12); base[f"finger{fng}-2.{sd}"] = (0, 0, -18)
    act = new_action(rig, "Idle")
    for f, br in ((1, 0.0), (50, 1.0), (100, 0.0)):
        p = dict(base)
        p["spine03"] = (0, 0, -br * 1.2); p["spine05"] = (0, 0, br * 0.8)
        p["neck01"] = (0, br * 2.0, -br * 1.0); p["head"] = (br * 1.0, -br * 2.5, 0)
        p["upperarm01.L"] = arm("L", 50 - br, 26); p["upperarm01.R"] = arm("R", 50 - br, 26)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "Talk")
    for f, k, nod in ((1, 0, 0), (18, 1, 1), (36, 0.6, -0.5), (54, 1, 1), (72, 0.4, 0), (90, 0, 0)):
        p = dict(base)
        p["upperarm01.R"] = arm("R", 38 - 6 * k, 10)
        p["lowerarm01.R"] = (0, 15 * k, -12 - 70 * k)
        p["head"] = (0, 4 * k, -4 * nod)
        p["neck01"] = (0, 2 * k, -2 * nod)
        p["spine03"] = (0, -3 * k, -1.5 * k)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "Point")   # gestures toward something (e.g. the basement door)
    for f, k in ((1, 0), (25, 1), (70, 1), (95, 0)):
        p = dict(base)
        p["upperarm01.R"] = arm("R", 50 - 55 * k, -40 * k)
        p["lowerarm01.R"] = (0, 0, -12 - 10 * k)
        p["head"] = (0, -20 * k, 0)
        key_pose(rig, f, p)
    push_nla(rig, act)
    anim_sit(rig, base)

def sit_base(base):
    """Seated on an office chair: thighs horizontal, shins vertical, forearms resting on the desk.
    The pelvis drop is done in-game (NPC.seated offsets the model), so only rotations here."""
    p = dict(base)
    for sd in "LR":
        spread = 4 if sd == "L" else -4
        p[f"upperleg01.{sd}"] = (spread, 0, 88)
        p[f"lowerleg01.{sd}"] = (0, 0, -86)
        p[f"foot.{sd}"] = (0, 0, 4)
    p["spine03"] = (0, 0, -4); p["spine05"] = (0, 0, -2)
    p["upperarm01.L"] = arm("L", 70, -14); p["upperarm01.R"] = arm("R", 70, -14)
    p["lowerarm01.L"] = (0, -8, -40); p["lowerarm01.R"] = (0, 8, -40)
    return p

def anim_sit(rig, base):
    act = new_action(rig, "SitIdle")
    for f, br in ((1, 0.0), (55, 1.0), (110, 0.0)):
        p = sit_base(base)
        p["spine05"] = (0, 0, -2 + br * 0.8)
        p["neck01"] = (0, br * 2.0, -2 - br * 1.0); p["head"] = (br * 1.0, -br * 3.0, -3)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "SitTalk")
    for f, k, nod in ((1, 0, 0), (18, 1, 1), (36, 0.6, -0.5), (54, 1, 1), (72, 0.4, 0), (90, 0, 0)):
        p = sit_base(base)
        p["upperarm01.R"] = arm("R", 64 - 8 * k, -16 - 8 * k)
        p["lowerarm01.R"] = (0, 8 + 20 * k, -40 - 22 * k)
        p["head"] = (0, 4 * k, -3 - 4 * nod)
        p["neck01"] = (0, 2 * k, -2 - 2 * nod)
        p["spine03"] = (0, -3 * k, -4 - 1.5 * k)
        key_pose(rig, f, p)
    push_nla(rig, act)

def anim_entity(rig, _unused=None):
    """Poses are authored standing; in-game the node is rotated so the belly faces the surface
    (prone on wall/ceiling). The head is bent back so it looks at the player."""
    def fingers(p, curl):
        for sd in "LR":
            for fng in range(1, 6):
                for fi in range(1, 4):
                    p[f"finger{fng}-{fi}.{sd}"] = (0, 0, curl * (1.3 if fi == 1 else 0.8))
    act = new_action(rig, "Cling")
    for f, k in ((1, 0), (35, 1), (60, 0.25), (90, 0)):
        p = {"upperarm01.L": arm("L", -95 - 4 * k, -55), "upperarm01.R": arm("R", -95 + 3 * k, -55),
             "lowerarm01.L": (0, 0, -35), "lowerarm01.R": (0, 0, -35),
             "upperleg01.L": (-22, 0, 35), "upperleg01.R": (22, 0, 35),
             "lowerleg01.L": (0, 0, -95), "lowerleg01.R": (0, 0, -95),
             "neck01": (0, 0, 45 + 5 * k), "head": (6 * k, 10 * k, 35),
             "spine03": (0, 0, 4 * k), "spine05": (0, 0, -3 * k)}
        fingers(p, 10 + 6 * k)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "Crawl")
    for f in range(1, 42, 4):
        t = (f - 1) / 40.0 * 2 * math.pi
        a, b = math.sin(t), math.sin(t + math.pi)
        p = {"upperarm01.L": arm("L", -95 - 25 * a, -55 + 20 * a), "upperarm01.R": arm("R", -95 - 25 * b, -55 + 20 * b),
             "lowerarm01.L": (0, 0, -30 - 25 * max(0, a)), "lowerarm01.R": (0, 0, -30 - 25 * max(0, b)),
             "upperleg01.L": (-22, 0, 35 + 20 * b), "upperleg01.R": (22, 0, 35 + 20 * a),
             "lowerleg01.L": (0, 0, -95 + 20 * b), "lowerleg01.R": (0, 0, -95 + 20 * a),
             "neck01": (0, 6 * a, 48), "head": (0, -10 * a, 34),
             "spine03": (6 * a, 0, 0), "spine05": (-6 * a, 0, 0)}
        fingers(p, 12)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "Reach")   # standing pose, slow reach of an elongated hand
    for f, k in ((1, 0), (45, 1), (70, 1)):
        p = {"upperarm01.R": arm("R", 50 - 120 * k, -50 * k), "lowerarm01.R": (0, 0, -15 * (1 - k)),
             "upperarm01.L": arm("L", 50, 20), "lowerarm01.L": (0, 0, -20),
             "head": (12 * k, 0, -10 * k), "neck01": (8 * k, 0, -15 * k), "spine03": (0, 0, -10 * k)}
        fingers(p, -5 * k)
        key_pose(rig, f, p)
    push_nla(rig, act)
    act = new_action(rig, "Stand")   # motionless, head tilted (reflections / doorway)
    for f, k in ((1, 0), (60, 1), (120, 0)):
        p = {"upperarm01.L": arm("L", 58, 10), "upperarm01.R": arm("R", 58, 10),
             "lowerarm01.L": (0, 0, -5), "lowerarm01.R": (0, 0, -5),
             "neck01": (18 + 2 * k, 0, -8), "head": (14, 3 * k, -6)}
        fingers(p, 4)
        key_pose(rig, f, p)
    push_nla(rig, act)

def export(rig, name, animated=True):
    for o in bpy.data.objects:
        o.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f"{SRC}/{name}.blend"))
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(f"{OUT}/{name}.glb"), export_format="GLB",
                              export_animations=animated, export_animation_mode="NLA_TRACKS",
                              export_apply=True, export_skins=True, export_yup=True,
                              export_attributes=True)
    print("EXPORTED", name)

# ------------------------------------------------------------------ main
ARM_AXIS = (2, -1)   # determined by the pose test; see docs/CHARACTERS.md
if __name__ == "__main__":
    which = sys.argv[3] if len(sys.argv) > 3 else "all"
    if which in ("all", "kang"):
        def mk():
            return {
                "body": make_mat("Skin_Kang", albedo="skin_man_a", normal="skin_man_n", rough=0.55, uv_scale=6.0),
                "outfit": [("shirt", make_mat("Shirt", albedo="fabric_shirt_a", normal="fabric_shirt_n", rough=0.8, uv_scale=8.0)),
                           ("jacket", make_mat("Jacket", albedo="fabric_suit_a", normal="fabric_suit_n", rough=0.85, uv_scale=8.0)),
                           ("pants", make_mat("Pants", albedo="fabric_suit_a", normal="fabric_suit_n", rough=0.85, uv_scale=8.0)),
                           ("shoes", make_mat("Shoes", color=(0.04, 0.035, 0.03, 1), rough=0.35))],
                "hair": make_mat("Hair_Grey", albedo="hair_grey_a", normal="hair_grey_n", rough=0.6, uv_scale=10.0),
            }
        t = macro_targets("male", 56, "asian", muscle=0.45, weight=0.62, height=0.45)
        rig, body = build_character("kang_taesik", t, scale_to=1.71, mats=mk, vcolor="man")
        anim_human(rig, ARM_AXIS)
        export(rig, "kang_taesik")
    if which == "axistest":
        t = macro_targets("male", 30, "asian")
        rig, body = build_character("axistest", t, scale_to=1.7, eyes=None, eyebrow=False, vcolor=None)
        for i, nm in enumerate(("AX", "AY", "AZ")):
            act = new_action(rig, nm)
            r = [0, 0, 0]; r[i] = 45
            key_pose(rig, 1, {"upperarm01.L": tuple(r), "lowerarm01.L": tuple(r), "spine03": tuple(r)})
            push_nla(rig, act)
        export(rig, "axistest")
    if which in ("all", "entity"):
        mk = lambda: {"body": make_mat("Skin_Entity", albedo="skin_entity_a", normal="skin_entity_n", rough=0.42, uv_scale=6.0)}
        t = macro_targets("male", 40, "caucasian", muscle=0.3, weight=0.0, height=1.0)
        deform = {}
        for sd in "LR":
            for fng in range(2, 6):
                for fi in range(1, 4):
                    deform[f"finger{fng}-{fi}.{sd}"] = (1.0, 1.9, 1.0)
            deform[f"lowerarm01.{sd}"] = (0.9, 1.25, 0.9)
            deform[f"lowerarm02.{sd}"] = (0.85, 1.2, 0.85)
            deform[f"upperarm01.{sd}"] = (0.9, 1.15, 0.9)
            deform[f"metacarpal1.{sd}"] = (1, 1.4, 1)
            for m in range(2, 5):
                deform[f"metacarpal{m}.{sd}"] = (0.9, 1.4, 0.9)
        deform["neck01"] = (0.85, 1.35, 0.85)
        rig, body = build_character("entity_residual", t, scale_to=1.95, mats=mk, eyes="black",
                                    deform=deform, eyebrow=False, vcolor="entity")
        anim_entity(rig, ARM_AXIS)
        export(rig, "entity_residual")
