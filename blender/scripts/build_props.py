"""Tools, equipment and interactive items for TRACES.
Convention: tools point forward along Blender +Y (-> Godot -Z); displays face -Y (toward the player).
Each prop is exported to game/assets/models/props/<name>.glb; all are kept in blender/source/props.blend.
Run: python3 blender/scripts/build_props.py
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib_model import *
import bpy, bmesh
from mathutils import Vector, Matrix

OUT = os.path.join(ROOT, "game", "assets", "models", "props")
PROPS = {}


def prop(fn):
    PROPS[fn.__name__] = fn
    return fn


def noise_deform(ob, amp, seed=0, freq=12.0):
    import random
    rnd = random.Random(seed)
    ph = [rnd.random() * 10 for _ in range(6)]
    for v in ob.data.vertices:
        c = v.co
        v.co += Vector((math.sin(c.y * freq + ph[0]) * math.cos(c.z * freq + ph[1]),
                        math.sin(c.z * freq + ph[2]) * math.cos(c.x * freq + ph[3]),
                        math.sin(c.x * freq + ph[4]) * math.cos(c.y * freq + ph[5]))) * amp


def subdivide(ob, levels=2, apply=True):
    md = ob.modifiers.new("Sub", "SUBSURF"); md.levels = levels; md.render_levels = levels
    if apply:
        with bpy.context.temp_override(object=ob, active_object=ob):
            bpy.ops.object.modifier_apply(modifier="Sub")


# ------------------------------------------------------------------ cleaning tools
@prop
def spray_bottle():
    plastic = mat("SprayBody", color=(0.92, 0.93, 0.95, 1), rough=0.35)
    head = mat("SprayHead", color=(0.08, 0.25, 0.65, 1), rough=0.4)
    label = mat("Label", tex="paper", color=(0.95, 0.95, 0.95, 1), rough=0.6)
    liquid = mat("Liquid", color=(0.6, 0.75, 0.9, 1), rough=0.1, alpha=0.6)
    root = empty("spray_bottle")
    lathe("Body", [(0.0, 0.0), (0.042, 0.0), (0.046, 0.01), (0.046, 0.15), (0.04, 0.175), (0.016, 0.19), (0.016, 0.205), (0.0, 0.205)],
          (0, 0, 0), plastic, root)
    lathe("LabelBand", [(0.0472, 0.035), (0.0472, 0.12)], (0, 0, 0), label, root, segs=32)
    cyl("Cap", 0.019, 0.025, (0, 0, 0.215), head, root)
    box("HeadBlock", (-0.018, -0.02, 0.225), (0.018, 0.075, 0.262), head, root, bevel=0.006)
    cyl("Nozzle", 0.007, 0.022, (0, 0.085, 0.25), head, root, axis="y")
    box("Trigger", (-0.008, 0.035, 0.175), (0.008, 0.048, 0.228), head, root, bevel=0.003, origin=(0, 0.04, 0.226))
    empty("NozzleTip", (0, 0.098, 0.25), parent=root, size=0.02)
    return root


@prop
def rag():
    cloth = mat("Rag", tex="fabric_rag", rough=0.95)
    root = empty("rag")
    ob = box("Cloth", (-0.09, -0.065, 0), (0.09, 0.065, 0.035), cloth, root, bevel=0.012)
    subdivide(ob, 2)
    noise_deform(ob, 0.006, 3, 40)
    return root


@prop
def mop():
    alu = mat("MopAlu", color=(0.75, 0.76, 0.78, 1), rough=0.3, metal=0.9)
    pad = mat("MopPad", tex="fabric_rag", color=(0.85, 0.85, 0.85, 1), rough=0.95)
    blk = mat("MopBlack", color=(0.05, 0.05, 0.05, 1), rough=0.5)
    root = empty("mop")
    box("Head", (-0.22, -0.055, 0.012), (0.22, 0.055, 0.03), alu, root, bevel=0.004)
    pd = box("Pad", (-0.23, -0.06, 0.0), (0.23, 0.06, 0.014), pad, root, bevel=0.005)
    cyl("Joint", 0.015, 0.04, (0, 0, 0.045), blk, root)
    cyl("Handle", 0.011, 1.35, (0, 0, 0.065 + 0.675), alu, root)
    cyl("Grip", 0.014, 0.18, (0, 0, 1.3), blk, root)
    return root


@prop
def bucket():
    yel = mat("BucketYellow", tex="metal_yellow", color=(1, 1, 1, 1), rough=0.45)
    water = mat("Water", color=(0.42, 0.46, 0.44, 1), rough=0.05, alpha=0.85)
    root = empty("bucket")
    # open-top tub with walls (inner offset)
    o = box("Outer", (-0.2, -0.15, 0.0), (0.2, 0.15, 0.3), yel, root, bevel=0.02)
    bm = bmesh.new(); bm.from_mesh(o.data)
    top = [f for f in bm.faces if f.normal.z > 0.9 and min(v.co.z for v in f.verts) > 0.28 - o.location.z]
    bmesh.ops.inset_region(bm, faces=top, thickness=0.015)
    bmesh.ops.translate(bm, verts=list({v for f in top for v in f.verts}), vec=(0, 0, -0.26))
    bm.to_mesh(o.data); bm.free()
    box("Water", (-0.18, -0.13, 0.17), (0.18, 0.13, 0.172), water, root)
    cyl("Wheel1", 0.025, 0.02, (-0.17, -0.12, 0.0), mat("Wheel", color=(0.1, 0.1, 0.1, 1)), root, axis="x")
    cyl("Wheel2", 0.025, 0.02, (0.17, -0.12, 0.0), mat("Wheel"), root, axis="x")
    lathe("HandleBar", [(0.006, -0.2), (0.006, 0.2)], (0, 0, 0.36), mat("MopAlu", color=(0.75, 0.76, 0.78, 1), rough=0.3, metal=0.9), root, segs=8, axis="x")
    return root


# ------------------------------------------------------------------ investigation tools
@prop
def uv_flashlight():
    body = mat("FlashBody", tex="metal_black", rough=0.45, metal=0.6)
    lens = mat("UVLens", color=(0.35, 0.1, 0.9, 1), rough=0.05, emission=(0.45, 0.1, 1.0, 0.0))
    root = empty("uv_flashlight")
    lathe("Body", [(0.0, -0.08), (0.016, -0.08), (0.017, -0.075), (0.017, 0.03), (0.024, 0.06), (0.024, 0.09), (0.0215, 0.092)],
          (0, 0, 0), body, root, axis="y")
    lathe("Lens", [(0.0, 0.0905), (0.0215, 0.0905)], (0, 0, 0), lens, root, axis="y")
    box("Switch", (-0.005, -0.01, 0.015), (0.005, 0.01, 0.021), mat("Rubber", color=(0.02, 0.02, 0.02, 1), rough=0.9), root, bevel=0.002)
    empty("Tip", (0, 0.095, 0), parent=root, size=0.02)
    return root


@prop
def thermometer():
    orange = mat("ThermoOrange", tex="metal_orange", rough=0.5)
    black = mat("ThermoBlack", color=(0.03, 0.03, 0.03, 1), rough=0.6)
    screen = mat("Screen", color=(0.05, 0.1, 0.08, 1), rough=0.2, emission=(0.4, 0.8, 0.6, 0.0))
    root = empty("thermometer")
    box("Body", (-0.025, -0.06, 0.0), (0.025, 0.11, 0.06), orange, root, bevel=0.012)
    box("Grip", (-0.021, -0.045, -0.11), (0.021, 0.0, 0.01), black, root, bevel=0.01, origin=(0, -0.02, 0))
    box("Trigger", (-0.007, 0.005, -0.03), (0.007, 0.02, 0.0), black, root, bevel=0.003, origin=(0, 0.012, 0.0))
    cyl("Lens", 0.014, 0.01, (0, 0.113, 0.034), black, root, axis="y")
    box("ScreenBezel", (-0.022, -0.064, 0.012), (0.022, -0.058, 0.052), black, root, bevel=0.002)
    plane("Screen", 0.036, 0.03, (0, -0.0645, 0.033), (0, 0, 0), screen, root, uv01=True)
    empty("Tip", (0, 0.12, 0.034), parent=root, size=0.02)
    return root


@prop
def analyzer():
    black = mat("AnaBody", tex="metal_black", rough=0.55, metal=0.3)
    rub = mat("AnaRubber", color=(0.05, 0.06, 0.08, 1), rough=0.85)
    screen = mat("Screen", color=(0.05, 0.1, 0.25, 1), rough=0.2, emission=(0.2, 0.5, 1.0, 0.0))
    led = mat("LED", color=(0.2, 0.05, 0.05, 1), emission=(1, 0.1, 0.1, 0.0))
    root = empty("analyzer")
    box("Body", (-0.036, -0.016, -0.08), (0.036, 0.016, 0.08), rub, root, bevel=0.01)
    box("Face", (-0.031, -0.0175, -0.075), (0.031, -0.012, 0.075), black, root, bevel=0.003)
    plane("Screen", 0.052, 0.05, (0, -0.0177, 0.038), (0, 0, 0), screen, root, uv01=True)
    cyl("Sensor", 0.012, 0.02, (0, 0, 0.088), rub, root)
    for i in range(3):
        cyl(f"Btn{i}", 0.0055, 0.004, (-0.016 + i * 0.016, -0.019, -0.035), mat("Btn", color=(0.15, 0.15, 0.17, 1)), root, axis="y")
    cyl("LED", 0.003, 0.003, (0.024, -0.019, 0.068), led, root, axis="y")
    return root


@prop
def camera():
    black = mat("CamBody", tex="metal_black", rough=0.4, metal=0.4)
    silver = mat("CamSilver", color=(0.7, 0.7, 0.72, 1), rough=0.25, metal=1.0)
    glass = mat("CamGlass", color=(0.02, 0.03, 0.05, 1), rough=0.02)
    screen = mat("Screen", color=(0.03, 0.03, 0.03, 1), rough=0.15, emission=(1, 1, 1, 0.0))
    root = empty("camera")
    box("Body", (-0.05, -0.014, -0.031), (0.05, 0.014, 0.031), black, root, bevel=0.006)
    lathe("LensBarrel", [(0.0, 0.014), (0.019, 0.014), (0.019, 0.022), (0.016, 0.028), (0.0, 0.028)], (0.012, 0, 0), silver, root, axis="y")
    lathe("LensGlass", [(0.0, 0.0285), (0.012, 0.0285)], (0.012, 0, 0), glass, root, axis="y")
    box("Shutter", (-0.04, -0.006, 0.031), (-0.028, 0.006, 0.036), silver, root, bevel=0.002)
    box("Flash", (-0.045, 0.0141, 0.012), (-0.03, 0.016, 0.024), mat("Flash", color=(0.9, 0.9, 0.85, 1), rough=0.2), root)
    plane("Screen", 0.062, 0.046, (-0.008, -0.0145, 0.0), (0, 0, 0), screen, root, uv01=True)
    return root


@prop
def recorder():
    black = mat("RecBody", tex="metal_black", rough=0.5, metal=0.3)
    screen = mat("Screen", color=(0.05, 0.08, 0.1, 1), rough=0.2, emission=(0.6, 0.8, 1.0, 0.0))
    red = mat("RecRed", color=(0.7, 0.05, 0.05, 1), rough=0.4)
    root = empty("recorder")
    box("Body", (-0.021, -0.009, -0.055), (0.021, 0.009, 0.055), black, root, bevel=0.006)
    plane("Screen", 0.032, 0.024, (0, -0.0095, 0.03), (0, 0, 0), screen, root, uv01=True)
    cyl("RecBtn", 0.006, 0.003, (-0.009, -0.0105, -0.005), red, root, axis="y")
    cyl("PlayBtn", 0.006, 0.003, (0.009, -0.0105, -0.005), mat("Btn", color=(0.15, 0.15, 0.17, 1)), root, axis="y")
    for i in range(4):
        cyl(f"Mic{i}", 0.0015, 0.002, (-0.006 + i * 0.004, 0.0, 0.0555), mat("Hole", color=(0, 0, 0, 1)), root)
    return root


@prop
def scraper():
    wood = mat("ScraperWood", tex="wood_light", rough=0.6)
    steel = mat("Steel", color=(0.72, 0.73, 0.75, 1), rough=0.25, metal=1.0)
    root = empty("scraper")
    lathe("Handle", [(0.0, -0.12), (0.014, -0.12), (0.017, -0.08), (0.016, -0.01), (0.012, 0.0), (0.0, 0.0)], (0, 0, 0), wood, root, axis="y")
    box("Ferrule", (-0.012, -0.004, -0.006), (0.012, 0.02, 0.006), steel, root, bevel=0.002)
    bl = box("Blade", (-0.04, 0.02, -0.0008), (0.04, 0.085, 0.0008), steel, root)
    for v in bl.data.vertices:   # taper toward handle
        k = (v.co.y + 0.0325) / 0.065
        v.co.x *= 0.55 + 0.45 * k
    empty("Edge", (0, 0.085, 0), parent=root, size=0.02)
    return root


@prop
def cover_cloth():
    cloth = mat("BlackCloth", tex="fabric_cloth_black", rough=0.95)
    root = empty("cover_cloth")
    ob = box("Folded", (-0.12, -0.09, 0), (0.12, 0.09, 0.04), cloth, root, bevel=0.012)
    subdivide(ob, 2); noise_deform(ob, 0.004, 5, 30)
    return root


@prop
def cover_cloth_draped():
    """Cloth as it hangs over the vanity mirror (frame ~0.32 x 0.45). Origin = mirror pivot (stand base)."""
    cloth = mat("BlackCloth", tex="fabric_cloth_black", rough=0.95)
    root = empty("cover_cloth_draped")
    bm = bmesh.new()
    N = 28
    grid = []
    for i in range(N + 1):
        row = []
        for j in range(N + 1):
            u = i / N * 2 - 1; v = j / N * 2 - 1
            x, y = u * 0.34, v * 0.2
            # draped over an oval body centred at z=0.32, falling to z~0.02 at the edges
            r = math.sqrt((u * 1.0) ** 2 + (v * 1.6) ** 2)
            z = 0.62 - max(0, r - 0.38) * 0.75
            # pull toward the mirror outline at the sides
            sx = 0.2 if r > 0.4 else 1.0
            x *= 0.6 + 0.4 * min(1, r)
            y *= 0.55 + 0.45 * min(1, r)
            z = max(0.02, z) + 0.008 * math.sin(i * 1.7) * math.cos(j * 2.3)
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for i in range(N):
        for j in range(N):
            bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
    me = bpy.data.meshes.new("Drape"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("Drape", me); link(ob, root); me.materials.append(cloth)
    world_uv(me, 3.0)
    for p in me.polygons: p.use_smooth = True
    sol = ob.modifiers.new("S", "SOLIDIFY"); sol.thickness = 0.003
    return root


@prop
def toolbag():
    case = mat("CaseBlack", tex="metal_black", rough=0.6)
    red = mat("CaseRed", color=(0.6, 0.05, 0.04, 1), rough=0.5)
    canvas = mat("Canvas", tex="fabric_green", color=(0.7, 0.7, 0.7, 1), rough=0.95)
    root = empty("toolbag")
    box("Base", (-0.3, -0.18, 0.0), (0.3, 0.18, 0.24), canvas, root, bevel=0.03)
    box("Rim", (-0.305, -0.185, 0.22), (0.305, 0.185, 0.25), case, root, bevel=0.01)
    for sx in (-1, 1):
        box(f"Strap{sx}", (sx * 0.12 - 0.015, -0.19, 0.0), (sx * 0.12 + 0.015, 0.19, 0.252), case, root)
    lathe("Handle", [(0.008, -0.13), (0.008, 0.13)], (0, 0, 0.33), case, root, segs=8, axis="x")
    for sx in (-1, 1):
        cyl(f"HPost{sx}", 0.008, 0.09, (sx * 0.13, 0, 0.29), case, root)
    box("Tag", (0.18, -0.186, 0.12), (0.26, -0.184, 0.17), red, root)
    return root


@prop
def containment_box():
    """Seal container (hard case). Lid pivots on the back hinge (+Y side); latches on the front (-Y)."""
    shell = mat("SealShell", tex="metal_black", color=(0.55, 0.55, 0.58, 1), rough=0.55)
    steel = mat("Steel", color=(0.72, 0.73, 0.75, 1), rough=0.25, metal=1.0)
    foam = mat("Foam", color=(0.05, 0.05, 0.05, 1), rough=1.0)
    plate = mat("LabelPlate", tex="paper", rough=0.7)
    warn = mat("Warn", color=(0.8, 0.55, 0.05, 1), rough=0.5)
    root = empty("containment_box")
    base = box("Base", (-0.25, -0.17, 0.0), (0.25, 0.17, 0.2), shell, root, bevel=0.015)
    bm = bmesh.new(); bm.from_mesh(base.data)
    top = [f for f in bm.faces if f.normal.z > 0.9 and f.calc_center_median().z > 0.09]
    bmesh.ops.inset_region(bm, faces=top, thickness=0.018)
    bmesh.ops.translate(bm, verts=list({v for f in top for v in f.verts}), vec=(0, 0, -0.17))
    bm.to_mesh(base.data); bm.free()
    box("FoamBed", (-0.225, -0.145, 0.03), (0.225, 0.145, 0.045), foam, root)
    lid = box("Lid", (-0.25, -0.17, 0.2), (0.25, 0.17, 0.27), shell, root, bevel=0.015, origin=(0, 0.17, 0.2))
    box("LidFoam", (-0.225, -0.145, -0.012), (0.225, 0.145, 0.0), foam, lid)
    lid.children[0].location = (0, -0.17, 0.0)
    box("WarnStripe", (-0.25, -0.172, 0.215), (0.25, -0.171, 0.235), warn, lid)
    lid.children[1].location = (0, -0.341, 0.025)
    for i, sx in enumerate((-0.14, 0.14)):
        l = box("LatchL" if i == 0 else "LatchR", (sx - 0.025, -0.195, 0.16), (sx + 0.025, -0.172, 0.235), steel, root, bevel=0.004,
                origin=(sx, -0.18, 0.16))
        box(f"LatchKeeper{i}", (sx - 0.02, -0.178, 0.23), (sx + 0.02, -0.168, 0.25), steel, root)
    plane("LabelPlate", 0.16, 0.06, (0, -0.1715, 0.09), (0, 0, 0), plate, root, uv01=True)
    empty("ItemSlot", (0, 0, 0.05), parent=root, size=0.05)
    return root


# ------------------------------------------------------------------ chapter 1 candidate items
@prop
def old_mirror():
    """Antique vanity mirror on a stand (cause object, chapter 1)."""
    wood = mat("MirrorWood", tex="lacquer", color=(1, 0.95, 0.9, 1), rough=0.35)
    glass = mat("MirrorGlass", color=(0.75, 0.77, 0.78, 1), rough=0.03, metal=1.0)
    brass = mat("Brass", color=(0.65, 0.5, 0.25, 1), rough=0.35, metal=1.0)
    root = empty("old_mirror")
    # oval frame: torus-like ring
    bm = bmesh.new()
    seg, rs = 48, 10
    ring = []
    a, b, t = 0.15, 0.21, 0.018
    for i in range(seg):
        th = 2 * math.pi * i / seg
        cx, cz = a * math.cos(th), b * math.sin(th)
        nx, nz = math.cos(th) / a, math.sin(th) / b
        ln = math.hypot(nx, nz); nx /= ln; nz /= ln
        r = []
        for k in range(rs):
            ph = 2 * math.pi * k / rs
            r.append(bm.verts.new((cx + nx * t * math.cos(ph), t * 0.9 * math.sin(ph), cz + nz * t * math.cos(ph))))
        ring.append(r)
    for i in range(seg):
        for k in range(rs):
            bm.faces.new((ring[i][k], ring[(i + 1) % seg][k], ring[(i + 1) % seg][(k + 1) % rs], ring[i][(k + 1) % rs]))
    me = bpy.data.meshes.new("Frame"); bm.to_mesh(me); bm.free()
    fr = bpy.data.objects.new("Frame", me); fr.location = (0, 0, 0.3); link(fr, root); me.materials.append(wood)
    world_uv(me, 4.0)
    for p in me.polygons: p.use_smooth = True
    # glass (oval disc) + wooden back
    for nm, y, m_, flip in (("MirrorGlass", -0.003, glass, False), ("Back", 0.006, wood, True)):
        bm = bmesh.new()
        c = bm.verts.new((0, y, 0))
        rv = [bm.verts.new((a * 0.98 * math.cos(2 * math.pi * i / seg), y, b * 0.98 * math.sin(2 * math.pi * i / seg))) for i in range(seg)]
        for i in range(seg):
            f = bm.faces.new((c, rv[i], rv[(i + 1) % seg]) if not flip else (c, rv[(i + 1) % seg], rv[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces) if False else None
        me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(nm, me); ob.location = (0, 0, 0.3); link(ob, root); me.materials.append(m_)
        uv = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for li in p.loop_indices:
                co = me.vertices[me.loops[li].vertex_index].co
                uv.data[li].uv = (co.x / (2 * a) + 0.5, co.z / (2 * b) + 0.5)
    # face orientation: glass must face -Y (toward viewer)
    g = [o for o in root.children if o.name.startswith("MirrorGlass")][0]
    if g.data.polygons[0].normal.y > 0:
        for p in g.data.polygons: p.flip()
    bk = [o for o in root.children if o.name.startswith("Back")][0]
    if bk.data.polygons[0].normal.y < 0:
        for p in bk.data.polygons: p.flip()
    box("Base", (-0.13, -0.08, 0.0), (0.13, 0.08, 0.035), wood, root, bevel=0.008, uvscale=4.0)
    for sx in (-1, 1):
        box(f"Post{sx}", (sx * 0.17 - 0.01, -0.01, 0.03), (sx * 0.17 + 0.01, 0.01, 0.34), wood, root, bevel=0.004, uvscale=4.0)
        cyl(f"Pin{sx}", 0.006, 0.02, (sx * 0.163, 0, 0.3), brass, root, axis="x")
    box("Drawer", (-0.08, -0.081, 0.006), (0.08, -0.079, 0.028), mat("MirrorWood"), root)
    cyl("Knob", 0.005, 0.008, (0, -0.085, 0.017), brass, root, axis="y")
    return root


@prop
def cassette_recorder():
    body = mat("CassBody", color=(0.12, 0.12, 0.13, 1), rough=0.45)
    silver = mat("CassSilver", color=(0.62, 0.62, 0.64, 1), rough=0.35, metal=0.8)
    grille = mat("Grille", color=(0.04, 0.04, 0.04, 1), rough=0.8)
    win = mat("CassWindow", color=(0.15, 0.13, 0.1, 1), rough=0.05, alpha=0.7)
    root = empty("cassette_recorder")
    box("Body", (-0.14, -0.045, 0.0), (0.14, 0.045, 0.15), body, root, bevel=0.012)
    box("TopPlate", (-0.13, -0.04, 0.148), (0.13, 0.04, 0.152), silver, root)
    cyl("Speaker", 0.045, 0.006, (-0.07, -0.046, 0.075), grille, root, axis="y")
    box("Deck", (0.0, -0.0465, 0.035), (0.11, -0.044, 0.115), win, root)
    for i in range(5):
        box(f"Key{i}", (-0.12 + i * 0.03, -0.02, 0.15), (-0.098 + i * 0.03, 0.02, 0.16), silver if i != 0 else mat("CassRed", color=(0.6, 0.05, 0.05, 1)), root, bevel=0.002)
    lathe("Handle", [(0.007, -0.12), (0.007, 0.12)], (0, 0, 0.2), silver, root, segs=8, axis="x")
    for sx in (-1, 1):
        cyl(f"HPost{sx}", 0.007, 0.05, (sx * 0.12, 0, 0.175), silver, root)
    cyl("Dial", 0.012, 0.01, (0.125, -0.046, 0.13), silver, root, axis="y")
    return root


@prop
def old_doll():
    """Worn cloth doll (~38 cm)."""
    skin = mat("DollFabric", tex="fabric_doll", rough=0.95)
    dress = mat("DollDress", tex="fabric_curtain", color=(0.55, 0.3, 0.3, 1), rough=0.95)
    hair = mat("DollHair", color=(0.12, 0.08, 0.05, 1), rough=0.9)
    eye = mat("Button", color=(0.02, 0.02, 0.02, 1), rough=0.2)
    root = empty("old_doll")
    sphere("Head", 0.06, (0, 0, 0.3), skin, root, scale=(1, 0.95, 1.08))
    hd = sphere("Hair", 0.063, (0, 0.006, 0.312), hair, root, scale=(1.02, 1.0, 1.0))
    bm = bmesh.new(); bm.from_mesh(hd.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < -0.02 and v.co.z < 0.03], context="VERTS")
    bm.to_mesh(hd.data); bm.free()
    for sx in (-1, 1):
        cyl(f"Eye{sx}", 0.009, 0.004, (sx * 0.022, -0.057, 0.31), eye, root, axis="y")
    lathe("Dress", [(0.0, 0.0), (0.085, 0.0), (0.075, 0.08), (0.05, 0.17), (0.035, 0.235), (0.0, 0.24)], (0, 0, 0.0), dress, root)
    for sx in (-1, 1):
        a = cyl(f"Arm{sx}", 0.016, 0.12, (sx * 0.055, 0, 0.17), skin, root, rot=(0, sx * 25, 0))
        sphere(f"Hand{sx}", 0.018, (sx * 0.083, 0, 0.115), skin, root)
        cyl(f"Leg{sx}", 0.018, 0.06, (sx * 0.03, -0.03, 0.01), skin, root, axis="y")
    cyl("Stitch", 0.0012, 0.03, (0.0, -0.06, 0.285), mat("Thread", color=(0.3, 0.05, 0.05, 1)), root, axis="x")
    return root


# ------------------------------------------------------------------ prologue / misc
@prop
def practice_mug():
    cer = mat("Ceramic", color=(0.85, 0.85, 0.8, 1), rough=0.2)
    root = empty("practice_mug")
    lathe("Cup", [(0.0, 0.0), (0.038, 0.0), (0.042, 0.01), (0.042, 0.095), (0.038, 0.095), (0.036, 0.012), (0.0, 0.012)], (0, 0, 0), cer, root)
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, segments=16, radius=0.025)
    me = bpy.data.meshes.new("H"); bm.to_mesh(me); bm.free()
    h = lathe("Handle", [(0.005, 0.0), (0.005, 0.001)], (0, 0, 0), cer, root, segs=6)
    bpy.data.objects.remove(h)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=8, radius1=0.006, radius2=0.006, depth=0.001)
    bm.free()
    # C-shaped handle from a torus segment
    bm = bmesh.new(); seg = 12; ring = []
    for i in range(seg + 1):
        th = -math.pi / 2 + math.pi * i / seg
        cx, cz = 0.042 + 0.022 * math.cos(th), 0.052 + 0.026 * math.sin(th)
        r = []
        for k in range(8):
            ph = 2 * math.pi * k / 8
            r.append(bm.verts.new((cx + 0.006 * math.cos(ph) * math.cos(th), 0.006 * math.sin(ph), cz + 0.006 * math.cos(ph) * math.sin(th))))
        ring.append(r)
    for i in range(seg):
        for k in range(8):
            bm.faces.new((ring[i][k], ring[i + 1][k], ring[i + 1][(k + 1) % 8], ring[i][(k + 1) % 8]))
    me = bpy.data.meshes.new("Handle"); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new("Handle", me); link(ob, root); me.materials.append(cer)
    for pp in me.polygons: pp.use_smooth = True
    return root


@prop
def sample_jar():
    glass = mat("JarGlass", color=(0.8, 0.85, 0.85, 1), rough=0.05, alpha=0.35)
    lid = mat("JarLid", tex="metal_grey", rough=0.4, metal=0.8)
    murk = mat("Murk", color=(0.08, 0.07, 0.06, 1), rough=0.6)
    tag = mat("JarTag", tex="paper", rough=0.7)
    root = empty("sample_jar")
    lathe("Glass", [(0.0, 0.0), (0.045, 0.0), (0.05, 0.01), (0.05, 0.13), (0.042, 0.145), (0.0, 0.145)], (0, 0, 0), glass, root)
    cyl("Lid", 0.044, 0.02, (0, 0, 0.152), lid, root)
    sphere("Contents", 0.03, (0, 0, 0.035), murk, root, scale=(1.2, 1, 0.8))
    plane("Tag", 0.05, 0.03, (0, -0.0505, 0.07), (0, 0, 0), tag, root, uv01=True)
    return root


@prop
def notebook():
    cover = mat("NoteCover", color=(0.17, 0.25, 0.2, 1), rough=0.8)
    pages = mat("Pages", tex="paper", rough=0.9)
    root = empty("notebook")
    box("Pages", (-0.072, -0.1, 0.002), (0.074, 0.1, 0.016), pages, root)
    box("Cover", (-0.075, -0.103, 0.0), (0.075, 0.103, 0.002), cover, root)
    box("CoverTop", (-0.075, -0.103, 0.016), (0.075, 0.103, 0.018), cover, root)
    box("Spine", (-0.077, -0.103, 0.0), (-0.072, 0.103, 0.018), cover, root)
    return root


@prop
def wallpaper_scrap():
    wp = mat("WallpaperScrap", tex="wallpaper", rough=0.85)
    root = empty("wallpaper_scrap")
    ob = plane("Scrap", 0.9, 0.5, (0, 0, 0.06), (90, 0, 0), wp, root, subdiv=12, uvscale=1.0)
    for v in ob.data.vertices:
        v.co.y += 0.08 * math.sin(v.co.x * 9) * math.cos(v.co.z * 7) + 0.05 * math.sin(v.co.z * 13)
    sol = ob.modifiers.new("S", "SOLIDIFY"); sol.thickness = 0.002
    return root


@prop
def desk_phone():
    pl = mat("PhonePlastic", color=(0.85, 0.82, 0.74, 1), rough=0.4)
    root = empty("desk_phone")
    box("Base", (-0.1, -0.11, 0), (0.1, 0.11, 0.06), pl, root, bevel=0.01)
    box("Handset", (-0.11, 0.02, 0.06), (0.11, 0.07, 0.095), pl, root, bevel=0.015)
    for i in range(12):
        box(f"Key{i}", (-0.05 + (i % 3) * 0.035, -0.09 + (i // 3) * 0.025, 0.06), (-0.025 + (i % 3) * 0.035, -0.072 + (i // 3) * 0.025, 0.066),
            mat("PhoneKey", color=(0.3, 0.3, 0.3, 1)), root)
    return root


def build_all(names=None):
    for name, fn in PROPS.items():
        if names and name not in names:
            continue
        reset()
        root = fn()
        bpy.context.view_layer.update()
        export_glb(os.path.join(OUT, name + ".glb"))
        save_blend(os.path.join(ROOT, "blender", "source", "props", name + ".blend"))
        print("PROP", name)


if __name__ == "__main__":
    build_all(sys.argv[1:] or None)
