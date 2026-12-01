"""Shared Blender modelling helpers for TRACES (run with the bpy module)."""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "game", "assets", "textures")
_MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MATS.clear()


def _img(name, noncolor=False):
    p = os.path.join(TEX, name + ".png")
    if not os.path.exists(p):
        return None
    im = bpy.data.images.load(p, check_existing=True)
    if noncolor:
        im.colorspace_settings.name = "Non-Color"
    return im


def mat(name, tex=None, color=(0.8, 0.8, 0.8, 1.0), rough=0.7, metal=0.0, emission=None, alpha=None, normal=True):
    """tex = base name in textures/ (uses <tex>_a/_n/_r). World-space UVs are generated per mesh, so
    textures are authored at 1 tile = 1 metre unless the mesh helper says otherwise."""
    key = name
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if tex:
        a = _img(tex + "_a")
        if a:
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = a
            if color != (0.8, 0.8, 0.8, 1.0):
                mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 1.0
                nt.links.new(t.outputs["Color"], mix.inputs[6]); mix.inputs[7].default_value = color
                nt.links.new(mix.outputs[2], b.inputs["Base Color"])
            else:
                nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
            if alpha == "tex":
                nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
        r = _img(tex + "_r", True)
        if r:
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = r
            nt.links.new(t.outputs["Color"], b.inputs["Roughness"])
        n = _img(tex + "_n", True) if normal else None
        if n:
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = n
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(t.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if emission:
        b.inputs["Emission Color"].default_value = emission[:3] + (1,)
        b.inputs["Emission Strength"].default_value = emission[3] if len(emission) > 3 else 1.0
    if isinstance(alpha, float):
        b.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    _MATS[key] = m
    return m


def link(ob, parent=None):
    bpy.context.scene.collection.objects.link(ob)
    if parent:
        ob.parent = parent
    return ob


def empty(name, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, size=0.2):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = size
    e.location = loc
    e.rotation_euler = [math.radians(a) for a in rot]
    return link(e, parent)


def world_uv(me, scale=1.0, mw=None):
    """Box-projection UVs in world metres (1 texture tile = 1/scale m)."""
    mw = mw or Matrix.Identity(4)
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        n = (mw.to_3x3() @ p.normal)
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            co = mw @ me.vertices[me.loops[li].vertex_index].co
            if ax == 0:
                u, v = co.y * (1 if n.x > 0 else -1), co.z
            elif ax == 1:
                u, v = co.x * (-1 if n.y > 0 else 1), co.z
            else:
                u, v = co.x, co.y * (1 if n.z > 0 else -1)
            uv.data[li].uv = (u * scale, v * scale)


def _finish(me, name, m, loc, parent, uvscale, smooth=False, rot=(0, 0, 0)):
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = [math.radians(a) for a in rot]
    link(ob, parent)
    if isinstance(m, (list, tuple)):
        for mm in m:
            me.materials.append(mm)
    elif m:
        me.materials.append(m)
    bpy.context.view_layer.update()
    world_uv(me, uvscale, ob.matrix_world if parent is None else Matrix.Identity(4) if False else ob.matrix_world)
    for p in me.polygons:
        p.use_smooth = smooth
    return ob


def box(name, mn, mx, m=None, parent=None, uvscale=1.0, bevel=0.0, origin=None, faces_mat=None):
    """Axis-aligned box from min/max corners (world, or parent-local if parent). origin: pivot point."""
    mn, mx = Vector(mn), Vector(mx)
    org = Vector(origin) if origin is not None else (mn + mx) / 2
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    s = mx - mn
    for v in bm.verts:
        v.co = Vector((v.co.x * s.x, v.co.y * s.y, v.co.z * s.z)) + (mn + mx) / 2 - org
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.5)
    if faces_mat:
        for f in bm.faces:
            n = f.normal
            for key, idx in faces_mat.items():
                if (key == "+x" and n.x > 0.9) or (key == "-x" and n.x < -0.9) or (key == "+y" and n.y > 0.9) or \
                   (key == "-y" and n.y < -0.9) or (key == "+z" and n.z > 0.9) or (key == "-z" and n.z < -0.9):
                    f.material_index = idx
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    return _finish(me, name, m, org, parent, uvscale, smooth=False)


def cyl(name, r, h, loc, m=None, parent=None, axis="z", verts=24, r2=None, cap=True, rot=None, uvscale=1.0, smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=h)
    if axis == "x":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "Y"))
    elif axis == "y":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "X"))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = _finish(me, name, m, loc, parent, uvscale, smooth=smooth, rot=rot or (0, 0, 0))
    _auto_smooth(ob)
    return ob


def sphere(name, r, loc, m=None, parent=None, scale=(1, 1, 1), segs=24, rings=16, uvscale=1.0):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    return _finish(me, name, m, loc, parent, uvscale, smooth=True)


def lathe(name, profile, loc, m=None, parent=None, segs=32, uvscale=1.0, axis="z"):
    """profile: list of (radius, height). Spins around Z."""
    bm = bmesh.new()
    prev = None
    rings = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        ring = [bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for r, z in profile]
        rings.append(ring)
    for i in range(segs):
        r0, r1 = rings[i], rings[(i + 1) % segs]
        for k in range(len(profile) - 1):
            try:
                bm.faces.new((r0[k], r1[k], r1[k + 1], r0[k + 1]))
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if axis == "x":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "Y"))
    elif axis == "y":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-90), 3, "X"))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = _finish(me, name, m, loc, parent, uvscale, smooth=True)
    _auto_smooth(ob)
    return ob


def _auto_smooth(ob, angle=40):
    try:
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):
            bpy.ops.object.shade_auto_smooth(angle=math.radians(angle))
    except Exception:
        pass


def plane(name, w, h, loc, rot=(0, 0, 0), m=None, parent=None, uvscale=1.0, subdiv=0, uv01=False):
    """Plane in local XZ (facing -Y in local space, i.e. like a wall decal)."""
    bm = bmesh.new()
    nx, nz = max(1, subdiv), max(1, subdiv)
    verts = [[bm.verts.new((-w / 2 + w * i / nx, 0, -h / 2 + h * j / nz)) for j in range(nz + 1)] for i in range(nx + 1)]
    for i in range(nx):
        for j in range(nz):
            bm.faces.new((verts[i][j], verts[i + 1][j], verts[i + 1][j + 1], verts[i][j + 1]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = [math.radians(a) for a in rot]
    link(ob, parent)
    if m:
        me.materials.append(m)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if uv01:
                uv.data[li].uv = ((co.x + w / 2) / w, (co.z + h / 2) / h)
            else:
                uv.data[li].uv = (co.x * uvscale, co.z * uvscale)
    return ob


def wall(name, a, b, z0, z1, thick, ma, mb, openings=(), parent=None, medge=None):
    """Wall from 2D point a to b (x,y). ma = material on the left side (normal = left of a->b), mb = right.
    openings: list of (dist_from_a, width, bottom, top). Produces box segments with collision suffix."""
    a, b = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
    d = (b - a); L = d.length; d.normalize()
    n = Vector((-d.y, d.x, 0))
    segs = []
    cuts = sorted(openings)
    pos = 0.0
    for (o, w, bot, top) in cuts:
        if o > pos:
            segs.append((pos, o, z0, z1))
        if bot > z0:
            segs.append((o, o + w, z0, bot))
        if top < z1:
            segs.append((o, o + w, top, z1))
        pos = o + w
    if pos < L:
        segs.append((pos, L, z0, z1))
    obs = []
    for i, (s0, s1, zb, zt) in enumerate(segs):
        bm = bmesh.new()
        p0 = a + d * s0; p1 = a + d * s1
        h = thick / 2
        corners = [p0 + n * h, p1 + n * h, p1 - n * h, p0 - n * h]
        vb = [bm.verts.new((c.x, c.y, zb)) for c in corners]
        vt = [bm.verts.new((c.x, c.y, zt)) for c in corners]
        f = [bm.faces.new((vb[0], vb[1], vt[1], vt[0])),   # left side (+n)
             bm.faces.new((vb[2], vb[3], vt[3], vt[2])),   # right side (-n)
             bm.faces.new((vb[1], vb[2], vt[2], vt[1])),
             bm.faces.new((vb[3], vb[0], vt[0], vt[3])),
             bm.faces.new((vt[0], vt[1], vt[2], vt[3])),
             bm.faces.new((vb[3], vb[2], vb[1], vb[0]))]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for k, ff in enumerate(f):
            ff.material_index = 0 if k == 0 else 1 if k == 1 else 2
        me = bpy.data.meshes.new(f"{name}_{i}")
        bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(f"{name}_{i}-col", me)
        link(ob, parent)
        me.materials.append(ma); me.materials.append(mb); me.materials.append(medge or ma)
        world_uv(me, 1.0)
        obs.append(ob)
    return obs


def floor_rect(name, x0, y0, x1, y1, z, m, up=True, parent=None, col=True, uvscale=1.0):
    bm = bmesh.new()
    vs = [bm.verts.new(c) for c in ((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))]
    f = bm.faces.new(vs if up else list(reversed(vs)))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name + ("-col" if col else ""), me)
    link(ob, parent)
    me.materials.append(m)
    world_uv(me, uvscale)
    return ob


def join(objs, name):
    if not objs:
        return None
    with bpy.context.temp_override(active_object=objs[0], object=objs[0], selected_objects=objs, selected_editable_objects=objs):
        bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def export_glb(path, objects=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in (objects or bpy.context.scene.objects):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=objects is not None,
                              export_apply=True, export_yup=True, export_extras=True, export_lights=False,
                              export_cameras=False)


def save_blend(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=path)
