"""Level geometry for TRACES: Saebyeok Environment office (prologue) and apartment 304 (chapter 1).
Naming conventions read by Godot (scripts/world/level_builder.gd):
  *-col                 static collision (trimesh) generated on import
  DOOR_<id>             hinged door, origin = hinge
  WDOOR_<id>            wardrobe door, origin = hinge
  STAIN_<kind>_<id>     plane -> replaced by a StainSurface (kind: hand, grime, coffee)
  WP_<id>               removable wallpaper panel (plane)
  BEHIND_<id>           what is revealed behind a wallpaper panel
  UVT_<id>              UV-only trace decal (plane)
  M_<id>                empties: spawn points, item slots, photo zones, light positions (L_*)
Blender coordinates: X east, Y north, Z up (Godot: X, Z->Y, Y->-Z).
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from lib_model import *
import bpy, bmesh
from mathutils import Vector

OUT = os.path.join(ROOT, "game", "assets", "models", "levels")
H = 2.35  # apartment ceiling height

# ------------------------------------------------------------------ materials
def M():
    return dict(
        wp=mat("Wallpaper", tex="wallpaper", rough=0.85),
        jp=mat("Jangpan", tex="jangpan", rough=0.5),
        ceil=mat("Ceiling", tex="ceiling", rough=0.9),
        btile=mat("BathWall", tex="bath_wall", rough=0.2),
        bfloor=mat("BathFloor", tex="bath_floor", rough=0.6),
        ktile=mat("KitchenTile", tex="kitchen_tile", rough=0.25),
        conc=mat("Concrete", tex="concrete", rough=0.9),
        cwall=mat("CorridorWall", tex="corridor_wall", rough=0.85),
        lac=mat("Lacquer", tex="lacquer", rough=0.25),
        door=mat("WoodDoor", tex="wood_door", rough=0.55),
        light=mat("WoodLight", tex="wood_light", rough=0.6),
        mdoor=mat("MetalDoor", tex="metal_door", rough=0.5, metal=0.3),
        pvc=mat("PVCBrown", color=(0.28, 0.18, 0.12, 1), rough=0.45),
        glass=mat("Glass", color=(0.55, 0.62, 0.66, 1), rough=0.05, alpha=0.18),
        white=mat("WhiteLaminate", color=(0.86, 0.85, 0.82, 1), rough=0.45),
        steel=mat("Steel", color=(0.72, 0.73, 0.75, 1), rough=0.25, metal=1.0),
        brass=mat("Brass", color=(0.65, 0.5, 0.25, 1), rough=0.35, metal=1.0),
        black=mat("BlackPlastic", color=(0.04, 0.04, 0.04, 1), rough=0.5),
        mattress=mat("Mattress", tex="fabric_mattress", rough=0.95),
        curtain=mat("Curtain", tex="fabric_curtain", rough=0.95),
        cardboard=mat("Cardboard", color=(0.55, 0.42, 0.28, 1), rough=0.9),
        porcelain=mat("Porcelain", color=(0.92, 0.92, 0.9, 1), rough=0.12),
        lamp=mat("LampDiffuser", color=(0.95, 0.94, 0.9, 1), rough=0.3, emission=(1.0, 0.95, 0.85, 0.0)),
        night=mat("NightSky", color=(0.01, 0.012, 0.02, 1), rough=1.0, emission=(0.02, 0.025, 0.04, 1.0)),
        plaster=mat("Plaster", tex="plaster", rough=0.9),
        ofloor=mat("OfficeFloor", tex="office_floor", rough=0.6),
        mgreen=mat("MetalGreen", tex="metal_green", rough=0.5, metal=0.4),
        mgrey=mat("MetalGrey", tex="metal_grey", rough=0.45, metal=0.5),
        mblack=mat("MetalBlack", tex="metal_black", rough=0.5, metal=0.4),
        leather=mat("Leather", tex="leather", rough=0.55),
        desk=mat("DeskWood", tex="wood_desk", rough=0.5),
        green=mat("GreenVinyl", tex="fabric_green", rough=0.7),
        paper=mat("Paper", tex="paper", rough=0.9),
        screen=mat("Screen", color=(0.02, 0.03, 0.03, 1), rough=0.1, emission=(0.6, 0.7, 0.7, 0.0)),
        tube=mat("Tube", color=(0.95, 0.97, 1.0, 1), rough=0.2, emission=(0.9, 0.95, 1.0, 0.0)),
        red=mat("RedPaint", color=(0.6, 0.06, 0.05, 1), rough=0.5),
        yellow=mat("YellowPlastic", tex="metal_yellow", rough=0.45),
        blue=mat("BluePlastic", color=(0.1, 0.25, 0.6, 1), rough=0.4),
        orange=mat("OrangePlastic", color=(0.85, 0.4, 0.06, 1), rough=0.4),
        marker=mat("Marker", color=(1, 0, 1, 1)),
    )


def door_slab(name, hinge, width, height, thick, m, handle_m, opens="+", facing_y=True, handle_side=1, steel=False):
    """Door whose origin is at the hinge. Slab extends along +X (local) from hinge."""
    root = empty(name, hinge, size=0.1)
    box(name + "_slab", (0, -thick / 2, 0), (width, thick / 2, height), m, root, bevel=0.004)
    hx = width - 0.07
    for sgn in (-1, 1):
        cyl(name + f"_knob{sgn}", 0.025 if not steel else 0.02, 0.05, (hx, sgn * (thick / 2 + 0.025), 0.98), handle_m, root, axis="y")
        if steel:
            box(name + f"_lever{sgn}", (hx - 0.11, sgn * (thick / 2 + 0.045) - 0.008, 0.97), (hx + 0.01, sgn * (thick / 2 + 0.045) + 0.008, 0.99), handle_m, root, bevel=0.003)
    return root


def frame(name, x0, x1, y, z1, thick, m, axis="x"):
    """Door casing around an opening on a wall running along `axis`."""
    t = 0.05
    if axis == "x":
        box(name + "_l-col", (x0 - t, y - thick, 0), (x0, y + thick, z1), m)
        box(name + "_r-col", (x1, y - thick, 0), (x1 + t, y + thick, z1), m)
        box(name + "_t", (x0 - t, y - thick, z1), (x1 + t, y + thick, z1 + t), m)
    else:
        box(name + "_l-col", (y - thick, x0 - t, 0), (y + thick, x0, z1), m)
        box(name + "_r-col", (y - thick, x1, 0), (y + thick, x1 + t, z1), m)
        box(name + "_t", (y - thick, x0 - t, z1), (y + thick, x1 + t, z1 + t), m)


def window(name, x0, x1, y, z0, z1, m, glass, axis="x", t=0.06, panes=2):
    if axis == "x":
        mk = lambda a, b, c, d, e, f, nm, mm: box(nm, (a, c, e), (b, d, f), mm)
        box(name + "_sill", (x0, y - t, z0), (x1, y + t, z0 + 0.05), m)
        box(name + "_head", (x0, y - t, z1 - 0.05), (x1, y + t, z1), m)
        box(name + "_jl", (x0, y - t, z0), (x0 + 0.05, y + t, z1), m)
        box(name + "_jr", (x1 - 0.05, y - t, z0), (x1, y + t, z1), m)
        w = (x1 - x0) / panes
        for i in range(panes):
            off = 0.015 if i % 2 else -0.015
            box(name + f"_mul{i}", (x0 + i * w, y + off - 0.012, z0), (x0 + i * w + 0.04, y + off + 0.012, z1), m)
            box(name + f"_mur{i}", (x0 + (i + 1) * w - 0.04, y + off - 0.012, z0), (x0 + (i + 1) * w, y + off + 0.012, z1), m)
            box(name + f"_g{i}", (x0 + i * w + 0.04, y + off - 0.003, z0 + 0.05), (x0 + (i + 1) * w - 0.04, y + off + 0.003, z1 - 0.05), glass)
    else:
        box(name + "_sill", (y - t, x0, z0), (y + t, x1, z0 + 0.05), m)
        box(name + "_head", (y - t, x0, z1 - 0.05), (y + t, x1, z1), m)
        box(name + "_jl", (y - t, x0, z0), (y + t, x0 + 0.05, z1), m)
        box(name + "_jr", (y - t, x1 - 0.05, z0), (y + t, x1, z1), m)
        w = (x1 - x0) / panes
        for i in range(panes):
            off = 0.015 if i % 2 else -0.015
            box(name + f"_g{i}", (y + off - 0.003, x0 + i * w + 0.04, z0 + 0.05), (y + off + 0.003, x0 + (i + 1) * w - 0.04, z1 - 0.05), glass)
            box(name + f"_mu{i}", (y + off - 0.012, x0 + i * w, z0), (y + off + 0.012, x0 + i * w + 0.04, z1), m)


def stain_plane(name, center, w, h, normal):
    """Placement plane for gameplay surfaces. normal: '+x','-x','+y','-y','+z'. Plane local X = width, local Z = height
    when vertical; for floors local X = x, local Z = y."""
    # plane() faces -Y locally; rotate so that it faces `normal` (verified: Rz(+90) maps -Y to +X)
    rot = {"+x": (0, 0, 90), "-x": (0, 0, -90), "+y": (0, 0, 180), "-y": (0, 0, 0), "+z": (-90, 0, 0)}[normal]
    ob = plane(name, w, h, center, rot, M_["marker"], uv01=True)
    return ob


def ceiling_lamp_square(name, x, y, z, Mt, size=0.6):
    # Korean square ceiling lamp: wooden rim + frosted acrylic box
    r = 0.025
    s2 = size / 2
    box(name + "_rimN", (x - s2, y + s2 - r, z - 0.1), (x + s2, y + s2, z - 0.005), Mt["door"])
    box(name + "_rimS", (x - s2, y - s2, z - 0.1), (x + s2, y - s2 + r, z - 0.005), Mt["door"])
    box(name + "_rimW", (x - s2, y - s2 + r, z - 0.1), (x - s2 + r, y + s2 - r, z - 0.005), Mt["door"])
    box(name + "_rimE", (x + s2 - r, y - s2 + r, z - 0.1), (x + s2, y + s2 - r, z - 0.005), Mt["door"])
    box(name + "_diff", (x - s2 + r, y - s2 + r, z - 0.09), (x + s2 - r, y + s2 - r, z - 0.005), Mt["lamp"])
    empty("M_L_" + name, (x, y, z - 0.15))


def fluorescent(name, x, y, z, Mt, hang=0.35, rot90=False):
    L, W = (1.25, 0.18)
    if rot90:
        box(name + "_body", (x - W / 2, y - L / 2, z - hang - 0.05), (x + W / 2, y + L / 2, z - hang), Mt["mgrey"])
        for dx in (-0.04, 0.04):
            cyl(name + f"_tube{dx}", 0.013, L - 0.06, (x + dx, y, z - hang - 0.065), Mt["tube"], axis="y")
    else:
        box(name + "_body", (x - L / 2, y - W / 2, z - hang - 0.05), (x + L / 2, y + W / 2, z - hang), Mt["mgrey"])
        for dy in (-0.04, 0.04):
            cyl(name + f"_tube{dy}", 0.013, L - 0.06, (x, y + dy, z - hang - 0.065), Mt["tube"], axis="x")
    for s in (-1, 1):
        off = (s * L * 0.35, 0) if not rot90 else (0, s * L * 0.35)
        cyl(name + f"_wire{s}", 0.002, hang, (x + off[0], y + off[1], z - hang / 2), Mt["black"])
    empty("M_L_" + name, (x, y, z - hang - 0.1))


# ================================================================== APARTMENT 304
def apartment():
    global M_
    reset(); Mt = M(); M_ = Mt
    T, TI = 0.2, 0.12
    # ---- floors
    floor_rect("F_master", -5, 3.2, -1.5, 7.5, 0, Mt["jp"])
    floor_rect("F_living", -1.5, 1.2, 2, 7.5, 0, Mt["jp"])
    floor_rect("F_entry", -1.5, 0, 2, 1.2, 0, Mt["bfloor"], uvscale=1.0)
    floor_rect("F_small", 2, 4.2, 5, 7.5, 0, Mt["jp"])
    floor_rect("F_kitchen", 2, 0, 5, 4.2, 0, Mt["jp"])
    floor_rect("F_bath", -5, 0, -1.5, 3.2, 0, Mt["bfloor"])
    floor_rect("F_veranda", -5, 7.5, 5, 9, 0, Mt["bfloor"])
    floor_rect("F_corridor", -7, -2.2, 7, 0, 0, Mt["conc"])
    box("EntryStrip", (-1.5, 1.18, 0), (2, 1.22, 0.012), Mt["steel"])
    # ---- ceilings (face down)
    for nm, a in (("master", (-5, 3.2, -1.5, 7.5)), ("living", (-1.5, 0, 2, 7.5)), ("small", (2, 4.2, 5, 7.5)),
                  ("kitchen", (2, 0, 5, 4.2)), ("bath", (-5, 0, -1.5, 3.2))):
        floor_rect("C_" + nm, *a, H, Mt["ceil"], up=False, col=True)
    floor_rect("C_veranda", -5, 7.5, 5, 9, H, Mt["conc"], up=False, col=False)
    floor_rect("C_corridor", -7, -2.2, 7, 0, H, Mt["cwall"], up=False, col=False)
    # ---- exterior walls
    wall("W_s_bath", (-5, 0), (-1.5, 0), 0, H, T, Mt["btile"], Mt["cwall"])
    wall("W_s_hall", (-1.5, 0), (2, 0), 0, H, T, Mt["wp"], Mt["cwall"], openings=[(1.6, 0.92, 0, 2.05)])
    wall("W_s_kit", (2, 0), (5, 0), 0, H, T, Mt["ktile"], Mt["cwall"])
    wall("W_n", (-5, 9), (5, 9), 0, H, T, Mt["night"], Mt["conc"], openings=[(0.4, 2.9, 0.95, 2.15), (3.55, 2.9, 0.95, 2.15), (6.7, 2.9, 0.95, 2.15)])
    wall("W_w_bath", (-5, 0), (-5, 3.2), 0, H, T, Mt["cwall"], Mt["btile"])
    wall("W_w_master", (-5, 3.2), (-5, 7.5), 0, H, T, Mt["cwall"], Mt["wp"])
    wall("W_w_ver", (-5, 7.5), (-5, 9), 0, H, T, Mt["cwall"], Mt["conc"])
    wall("W_e_ver", (5, 9), (5, 7.5), 0, H, T, Mt["cwall"], Mt["conc"])
    wall("W_e_small", (5, 7.5), (5, 4.2), 0, H, T, Mt["cwall"], Mt["wp"])
    wall("W_e_kit", (5, 4.2), (5, 0), 0, H, T, Mt["night"], Mt["ktile"], openings=[(1.8, 1.4, 1.0, 2.0)])
    # ---- interior walls
    wall("W_ver_master", (-5, 7.5), (-1.5, 7.5), 0, H, TI, Mt["conc"], Mt["wp"], openings=[(0.25, 1.0, 0.9, 2.1)])
    wall("W_ver_living", (-1.5, 7.5), (2, 7.5), 0, H, TI, Mt["conc"], Mt["wp"], openings=[(0.3, 2.9, 0.0, 2.1)])
    wall("W_ver_small", (2, 7.5), (5, 7.5), 0, H, TI, Mt["conc"], Mt["wp"], openings=[(0.6, 1.8, 0.9, 2.1)])
    wall("W_x15_bath", (-1.5, 0), (-1.5, 3.2), 0, H, TI, Mt["btile"], Mt["wp"], openings=[(1.4, 0.85, 0, 2.02)])
    wall("W_x15_master", (-1.5, 3.2), (-1.5, 7.5), 0, H, TI, Mt["wp"], Mt["wp"], openings=[(0.3, 0.9, 0, 2.05)])
    wall("W_y32", (-5, 3.2), (-1.5, 3.2), 0, H, TI, Mt["wp"], Mt["btile"])
    wall("W_x2", (2, 0), (2, 7.5), 0, H, TI, Mt["wp"], Mt["wp"], openings=[(1.0, 1.6, 0, 2.1), (5.0, 0.9, 0, 2.05)])
    wall("W_y42", (2, 4.2), (5, 4.2), 0, H, TI, Mt["wp"], Mt["wp"])
    # corridor walls
    wall("W_corr_s", (7, -2.2), (-7, -2.2), 0, H, T, Mt["cwall"], Mt["conc"], openings=[(1.0, 2.2, 1.0, 1.9), (10.8, 2.2, 1.0, 1.9)])
    wall("W_corr_w", (-7, 0), (-7, -2.2), 0, H, T, Mt["cwall"], Mt["conc"])
    wall("W_corr_e", (7, -2.2), (7, 0), 0, H, T, Mt["cwall"], Mt["conc"])
    wall("W_corr_n_w", (-7, 0), (-5, 0), 0, H, T, Mt["conc"], Mt["cwall"])
    wall("W_corr_n_e", (5, 0), (7, 0), 0, H, T, Mt["conc"], Mt["cwall"])
    for i, x in enumerate((-6.0 + 1.1, 4.0 + 1.1)):
        window(f"CorrWin{i}", x - 1.1 + 0.05, x + 1.1 - 0.05, -2.2, 1.0, 1.9, Mt["mgrey"], Mt["glass"], panes=2)
    floor_rect("CorrNight", -7, -3.0, 7, -2.6, 0, Mt["night"], col=False)
    # night backdrop beyond the windows (vertical planes)
    plane("NightN", 12, 4, (0, 9.6, 1.2), (0, 0, 180), Mt["night"])
    plane("NightE", 4, 4, (5.6, 1.7, 1.2), (0, 0, 90), Mt["night"])
    plane("NightS", 16, 4, (0, -2.7, 1.2), (0, 0, 0), Mt["night"])
    # skirting (wood) in rooms
    for nm, a, b in (("sk_l_w", (-1.44, 3.3), (-1.44, 7.44)), ("sk_m_e", (-1.56, 4.45), (-1.56, 7.44))):
        pass
    # ---- door frames + doors
    frame("FR_front", 0.1, 1.02, 0.0, 2.05, 0.11, Mt["mdoor"])
    door_slab("DOOR_front", (0.1, 0.0, 0.0), 0.92, 2.05, 0.05, Mt["mdoor"], Mt["steel"], steel=True)
    box("Num304", (0.62, -0.115, 1.62), (0.86, -0.105, 1.74), Mt["brass"])
    frame("FR_bath", 1.4, 2.25, -1.5, 2.02, 0.07, Mt["door"], axis="y")
    d = door_slab("DOOR_bath", (-1.5, 1.4, 0.0), 0.85, 2.02, 0.035, Mt["white"], Mt["steel"])
    d.rotation_euler = (0, 0, math.radians(90))
    frame("FR_master", 3.5, 4.4, -1.5, 2.05, 0.07, Mt["door"], axis="y")
    d = door_slab("DOOR_master", (-1.5, 3.5, 0.0), 0.9, 2.05, 0.035, Mt["door"], Mt["brass"])
    d.rotation_euler = (0, 0, math.radians(90))
    frame("FR_small", 5.0, 5.9, 2.0, 2.05, 0.07, Mt["door"], axis="y")
    d = door_slab("DOOR_small", (2.0, 5.0, 0.0), 0.9, 2.05, 0.035, Mt["door"], Mt["brass"])
    d.rotation_euler = (0, 0, math.radians(90))
    # fake neighbour doors in the corridor
    for nm, x in (("303", -4.0), ("305", 4.2)):
        frame("FR_" + nm, x, x + 0.92, 0.0, 2.05, 0.11, Mt["mdoor"])
        door_slab("FAKE_" + nm, (x, -0.02, 0.0), 0.92, 2.05, 0.05, Mt["mdoor"], Mt["steel"], steel=True)
        box("Num" + nm, (x + 0.52, -0.135, 1.62), (x + 0.76, -0.125, 1.74), Mt["brass"])
    # ---- windows
    window("Win_master", -4.75, -3.75, 7.5, 0.9, 2.1, Mt["pvc"], Mt["glass"])
    window("Win_small", 2.6, 4.4, 7.5, 0.9, 2.1, Mt["pvc"], Mt["glass"])
    window("Win_kit", 1.0, 2.4, 5.0, 1.0, 2.0, Mt["pvc"], Mt["glass"], axis="y")
    for i, x0 in enumerate((-4.6, -1.45, 1.7)):
        window(f"Win_ver{i}", x0, x0 + 2.9, 9.0, 0.95, 2.15, Mt["pvc"], Mt["glass"], t=0.1)
    # veranda sliding door: frame + one open glass panel
    box("VD_head", (-1.2, 7.44, 2.05), (1.7, 7.56, 2.1), Mt["pvc"])
    box("VD_l", (-1.2, 7.44, 0), (-1.15, 7.56, 2.1), Mt["pvc"])
    box("VD_r", (1.65, 7.44, 0), (1.7, 7.56, 2.1), Mt["pvc"])
    box("VD_rail-col", (-1.2, 7.44, 0), (1.7, 7.56, 0.03), Mt["pvc"])
    for i, (a, b, yo) in enumerate(((0.25, 1.65, 7.47), (0.2, 1.6, 7.53))):
        for nm, mn, mx in (("l", (a, yo - 0.015, 0.03), (a + 0.05, yo + 0.015, 2.05)), ("r", (b - 0.05, yo - 0.015, 0.03), (b, yo + 0.015, 2.05)),
                           ("t", (a, yo - 0.015, 2.0), (b, yo + 0.015, 2.05)), ("b", (a, yo - 0.015, 0.03), (b, yo + 0.015, 0.09))):
            box(f"VD_pf{i}{nm}", mn, mx, Mt["pvc"])
        box(f"VD_pg{i}-col", (a + 0.05, yo - 0.003, 0.09), (b - 0.05, yo + 0.003, 2.0), Mt["glass"])
    # curtain bunched at left
    for i in range(6):
        cyl(f"Curtain{i}", 0.07, 2.0, (-1.05 + i * 0.07, 7.36 - (i % 2) * 0.04, 1.06), Mt["curtain"], verts=10)
    cyl("CurtainRod", 0.012, 3.2, (0.25, 7.36, 2.15), Mt["steel"], axis="x")
    # ---- entrance: shoe cabinet, breaker box
    box("ShoeCab-col", (-1.44, 0.1, 0.0), (-1.06, 1.25, 1.05), Mt["white"], bevel=0.005)
    for i in range(2):
        box(f"ShoeCabDoor{i}", (-1.06, 0.12 + i * 0.57, 0.08), (-1.05, 0.67 + i * 0.57, 1.0), Mt["white"], bevel=0.003)
    box("Breaker", (1.86, 0.35, 1.6), (1.94, 0.75, 2.0), Mt["mgrey"], bevel=0.005)
    box("BREAKER_lever", (1.84, 0.53, 1.78), (1.86, 0.57, 1.86), Mt["black"])
    empty("M_breaker", (1.84, 0.55, 1.8), (0, 0, 0))
    # ---- living room: TV cabinet, boxes, wall clock, calendar
    box("TVCab-col", (1.45, 5.95, 0), (1.93, 7.35, 0.45), Mt["light"], bevel=0.006)
    for i in range(2):
        box(f"TVCabDoor{i}", (1.44, 6.0 + i * 0.68, 0.05), (1.45, 6.65 + i * 0.68, 0.4), Mt["door"])
    box("Box1-col", (0.6, 6.7, 0), (1.15, 7.3, 0.45), Mt["cardboard"], bevel=0.01)
    box("Box2", (0.7, 6.8, 0.45), (1.1, 7.2, 0.75), Mt["cardboard"], bevel=0.01)
    box("Box3-col", (3.2, 6.9, 0), (3.7, 7.35, 0.4), Mt["cardboard"], bevel=0.01)
    lathe("Clock", [(0.0, 0.0), (0.16, 0.0), (0.16, 0.04), (0.0, 0.04)], (0.25, 7.42, 1.95), Mt["light"], axis="y")
    cyl("ClockFace", 0.14, 0.004, (0.25, 7.395, 1.95), Mt["paper"], axis="y", verts=32)
    box("ClockHandH", (0.245, 7.39, 1.95), (0.255, 7.392, 2.03), Mt["black"])
    box("ClockHandM", (0.25, 7.388, 1.945), (0.35, 7.39, 1.955), Mt["black"])
    plane("Calendar", 0.3, 0.45, (1.93, 2.2, 1.45), (0, 0, 90), Mt["paper"], uv01=True)
    ceiling_lamp_square("living", 0.25, 5.35, H, Mt, 0.62)
    ceiling_lamp_square("master", -3.25, 5.35, H, Mt, 0.55)
    ceiling_lamp_square("hall", 0.25, 1.6, H, Mt, 0.35)
    ceiling_lamp_square("small", 3.5, 5.85, H, Mt, 0.45)
    ceiling_lamp_square("kitchen", 3.4, 2.1, H, Mt, 0.45)
    ceiling_lamp_square("bath", -3.25, 1.6, H, Mt, 0.35)
    for i, x in enumerate((-3.5, 3.5)):
        fluorescent(f"corr{i}", x, -1.1, H, Mt, hang=0.02)
    empty("M_L_veranda", (0.0, 8.25, 2.2))
    # ---- master bedroom: bed, wardrobe (cause items inside)
    box("BedFrame-col", (-4.92, 4.4, 0), (-3.42, 6.45, 0.32), Mt["light"], bevel=0.01)
    box("Headboard-col", (-4.95, 4.35, 0), (-3.39, 4.43, 0.95), Mt["light"], bevel=0.01)
    mt = box("Mattress", (-4.88, 4.45, 0.32), (-3.46, 6.4, 0.5), Mt["mattress"], bevel=0.04)
    # wardrobe: carcass with an open centre compartment and 4 doors (2 centre doors open)
    wx0, wx1, wy0, wy1, wz = -3.7, -1.66, 6.88, 7.42, 2.1
    box("Ward_back-col", (wx0, wy1 - 0.02, 0), (wx1, wy1, wz), Mt["lac"])
    box("Ward_side_l-col", (wx0, wy0, 0), (wx0 + 0.03, wy1, wz), Mt["lac"])
    box("Ward_side_r-col", (wx1 - 0.03, wy0, 0), (wx1, wy1, wz), Mt["lac"])
    box("Ward_bottom-col", (wx0, wy0, 0), (wx1, wy1, 0.12), Mt["lac"])
    box("Ward_top", (wx0 - 0.02, wy0 - 0.02, wz), (wx1 + 0.02, wy1, wz + 0.06), Mt["lac"], bevel=0.008)
    cw = (wx1 - wx0) / 4
    for i in range(1, 4):
        box(f"Ward_div{i}-col", (wx0 + i * cw - 0.012, wy0, 0.12), (wx0 + i * cw + 0.012, wy1, wz), Mt["lac"])
    for zz in (0.95, 1.55):
        box(f"Ward_shelf{zz}-col", (wx0 + cw, wy0 + 0.02, zz - 0.015), (wx0 + 3 * cw, wy1 - 0.02, zz + 0.015), Mt["lac"])
    for i in range(4):
        x0 = wx0 + i * cw + 0.005; x1 = wx0 + (i + 1) * cw - 0.005
        if i in (1, 2):
            hinge_x = x0 if i == 1 else x1
            dr = empty(f"WDOOR_{'L' if i == 1 else 'R'}", (hinge_x, wy0 - 0.012, 0.13), size=0.1)
            w = x1 - x0
            sx = 1 if i == 1 else -1
            box(f"WDOOR_{i}_slab", (min(0, sx * w), -0.012, 0), (max(0, sx * w), 0.012, wz - 0.15), Mt["lac"], dr, bevel=0.004)
            cyl(f"WDOOR_{i}_ring", 0.022, 0.006, (sx * (w - 0.05), -0.02, 0.95), Mt["brass"], dr, axis="y")
            # mother-of-pearl like inlay panel
            box(f"WDOOR_{i}_inlay", (min(0, sx * w) + 0.06 * (1 if sx > 0 else 1), -0.0135, 0.25), (max(0, sx * w) - 0.06, -0.0125, wz - 0.4),
                mat("Inlay", color=(0.75, 0.72, 0.68, 1), rough=0.15, metal=0.3), dr)
        else:
            box(f"Ward_door{i}-col", (x0, wy0 - 0.024, 0.13), (x1, wy0, wz - 0.02), Mt["lac"], bevel=0.004)
            cyl(f"Ward_ring{i}", 0.022, 0.006, ((x0 + x1) / 2 + (0.2 if i == 0 else -0.2), wy0 - 0.03, 0.95), Mt["brass"], axis="y")
    empty("M_item_mirror", (-2.95, 7.18, 0.965))
    empty("M_item_recorder", (-2.25, 7.15, 0.965))
    empty("M_item_doll", (-2.6, 7.15, 1.565))
    empty("M_ward_inside", (-2.68, 7.1, 1.2))
    # ---- small room: old desk + chair
    box("OldDesk-col", (4.2, 5.0, 0), (4.92, 6.2, 0.72), Mt["light"], bevel=0.006)
    box("Box4-col", (2.3, 4.3, 0), (2.9, 4.8, 0.5), Mt["cardboard"], bevel=0.01)
    # ---- kitchen
    box("KitCounter-col", (4.38, 0.25, 0), (4.94, 3.7, 0.85), Mt["white"], bevel=0.005)
    box("KitTop", (4.35, 0.23, 0.85), (4.95, 3.72, 0.88), mat("Countertop", color=(0.55, 0.5, 0.44, 1), rough=0.35))
    box("KitSink", (4.45, 1.3, 0.75), (4.85, 1.9, 0.881), Mt["steel"])
    for i in range(6):
        y0 = 0.25 + i * 0.575
        box(f"KitUpper{i}-col", (4.6, y0 + 0.003, 1.45), (4.94, y0 + 0.572, 2.15), Mt["white"], bevel=0.004)
        box(f"KitUpperH{i}", (4.585, y0 + (0.5 if i % 2 == 0 else 0.05), 1.5), (4.6, y0 + (0.52 if i % 2 == 0 else 0.07), 1.62), Mt["steel"])
    for i in range(6):
        y0 = 0.25 + i * 0.575
        box(f"KitLowerSeam{i}", (4.375, y0, 0.1), (4.38, y0 + 0.004, 0.83), Mt["black"])
        box(f"KitLowerH{i}", (4.36, y0 + 0.2, 0.74), (4.375, y0 + 0.38, 0.755), Mt["steel"])
    cyl("Faucet", 0.012, 0.25, (4.88, 1.6, 1.0), Mt["steel"])
    box("Fridge-col", (2.12, 3.45, 0), (2.82, 4.1, 1.72), mat("FridgeWhite", color=(0.82, 0.82, 0.78, 1), rough=0.35), bevel=0.02)
    box("FridgeSeam", (2.82, 3.46, 1.1), (2.825, 4.09, 1.11), Mt["black"])
    box("FridgeHandle", (2.8, 3.5, 1.0), (2.83, 3.53, 1.5), Mt["steel"])
    box("GasRange", (4.4, 2.6, 0.88), (4.92, 3.3, 0.95), Mt["black"], bevel=0.005)
    # ---- bathroom
    box("Tub-col", (-4.96, 0.06, 0), (-4.2, 1.7, 0.55), Mt["porcelain"], bevel=0.03)
    lathe("Toilet", [(0.0, 0.0), (0.12, 0.0), (0.18, 0.25), (0.2, 0.38), (0.0, 0.38)], (-2.05, 2.75, 0), Mt["porcelain"])
    box("ToiletTank", (-2.25, 2.95, 0.35), (-1.85, 3.12, 0.75), Mt["porcelain"], bevel=0.02)
    box("Basin-col", (-3.4, 2.85, 0.7), (-2.8, 3.14, 0.85), Mt["porcelain"], bevel=0.03)
    box("MirrorCab", (-3.42, 3.03, 1.15), (-2.78, 3.14, 1.75), Mt["white"], bevel=0.005)
    plane("BathMirror", 0.58, 0.54, (-3.1, 3.025, 1.45), (0, 0, 0), mat("MirrorSilver", color=(0.8, 0.8, 0.8, 1), rough=0.02, metal=1.0), uv01=True)
    # ---- corridor details
    box("Shoe_rack_303-col", (-3.2, -0.45, 0), (-2.6, -0.12, 0.6), Mt["mgrey"])
    box("Umbrella", (5.6, -0.3, 0), (5.75, -0.15, 0.6), Mt["blue"])
    box("FireExt", (6.6, -0.2, 0), (6.78, -0.12, 0.55), Mt["red"], bevel=0.02)

    # ================= gameplay placement (planes/empties)
    # living-room west wall (x=-1.5, inner face at x=-1.44) - handprints + wallpaper panels
    wx = -1.5 + TI / 2
    stain_plane("STAIN_hand_wall", (wx + 0.006, 4.78, 1.25), 0.42, 1.5, "+x")
    stain_plane("WP_1", (wx + 0.003, 5.45, 1.15), 0.9, 2.2, "+x")
    stain_plane("WP_2", (wx + 0.003, 6.55, 1.15), 0.9, 2.2, "+x")
    stain_plane("BEHIND_1", (wx + 0.0015, 5.45, 1.15), 0.9, 2.2, "+x")
    stain_plane("BEHIND_2", (wx + 0.0015, 6.55, 1.15), 0.9, 2.2, "+x")
    # floor grime
    stain_plane("STAIN_grime_living", (0.25, 5.3, 0.004), 3.3, 4.0, "+z")
    stain_plane("STAIN_grime_hall", (0.25, 2.1, 0.004), 3.3, 1.7, "+z")
    stain_plane("STAIN_grime_master", (-2.6, 4.9, 0.004), 1.9, 2.8, "+z")
    # UV trail: wall -> living floor -> master door -> master floor -> wardrobe door
    stain_plane("UVT_1", (-1.05, 5.1, 0.005), 0.5, 1.1, "+z")
    stain_plane("UVT_2", (-1.45, 3.95, 0.005), 0.5, 1.0, "+z")
    stain_plane("UVT_3", (-2.4, 5.4, 0.005), 0.5, 2.2, "+z")
    stain_plane("UVT_4", (-2.68, 6.85, 1.1), 0.6, 1.4, "-y")
    # spawn, designated areas, photo zones, residual check points
    empty("M_spawn", (0.55, -1.3, 0), (0, 0, 0))
    empty("M_toolbag", (0.6, 2.45, 0))
    empty("M_bucket", (1.2, 2.5, 0))
    empty("M_container", (0.0, 2.55, 0))
    empty("M_ppe", (0.55, 0.55, 0))
    empty("M_pz_wall", (-1.44, 5.6, 1.2))
    empty("M_pz_master", (-2.68, 6.9, 1.1))
    empty("M_pz_floor", (0.3, 5.0, 0.0))
    empty("M_rc_wall", (-1.2, 5.6, 1.2))
    empty("M_rc_master", (-3.0, 5.4, 1.2))
    empty("M_rc_ward", (-2.68, 6.7, 1.1))
    empty("M_entity_ceiling", (-2.9, 5.9, H))
    empty("M_footsteps", (0.0, 4.0, 0))
    empty("M_hint_wardrobe", (-2.68, 6.8, 1.2))
    finish("apt304")


# ================================================================== OFFICE
def office():
    global M_
    reset(); Mt = M(); M_ = Mt
    OH = 2.8
    floor_rect("F_office", 0, 0, 10, 7, 0, Mt["ofloor"])
    floor_rect("C_office", 0, 0, 10, 7, OH, Mt["ceil"], up=False, col=False)
    floor_rect("F_outside", 3.8, -3, 6.2, 0, 0, Mt["conc"])
    floor_rect("F_stair_top", 7.4, 0, 10, 2.7, 0, Mt["conc"])
    wall("OW_s", (0, 0), (10, 0), 0, OH, 0.25, Mt["plaster"], Mt["conc"], openings=[(4.5, 1.0, 0, 2.1)])
    wall("OW_n", (10, 7), (0, 7), 0, OH, 0.25, Mt["plaster"], Mt["conc"], openings=[(1.2, 1.4, 2.0, 2.55), (6.0, 1.4, 2.0, 2.55)])
    wall("OW_w", (0, 7), (0, 0), 0, OH, 0.25, Mt["plaster"], Mt["conc"])
    wall("OW_e", (10, 0), (10, 7), 0, OH, 0.25, Mt["plaster"], Mt["conc"])
    wall("OW_equip_x", (7, 7), (7, 4.3), 0, OH, 0.14, Mt["plaster"], Mt["plaster"], openings=[(1.0, 1.0, 0, 2.1)])
    wall("OW_equip_y", (7, 4.3), (10, 4.3), 0, OH, 0.14, Mt["plaster"], Mt["plaster"])
    wall("OW_base_x", (7.4, 0), (7.4, 2.7), 0, OH, 0.18, Mt["plaster"], Mt["conc"], openings=[(1.0, 1.0, 0, 2.1)])
    wall("OW_base_y", (7.4, 2.7), (10, 2.7), 0, OH, 0.18, Mt["plaster"], Mt["conc"])
    window("OWin1", 1.2, 2.6, 7.0, 2.0, 2.55, Mt["mgrey"], Mt["glass"], t=0.13)
    window("OWin2", 2.4, 3.8, 7.0, 2.0, 2.55, Mt["mgrey"], Mt["glass"], t=0.13) if False else None
    window("OWin3", 2.4 + 0.0, 2.4 + 1.4, 7.0, 2.0, 2.55, Mt["mgrey"], Mt["glass"], t=0.13) if False else None
    window("OWin2", 2.6 + 2.6, 2.6 + 4.0, 7.0, 2.0, 2.55, Mt["mgrey"], Mt["glass"], t=0.13) if False else None
    window("OWinB", 4.0 - 0.0 + 0.0 + 2.0, 4.0 + 3.4, 7.0, 2.0, 2.55, Mt["mgrey"], Mt["glass"], t=0.13) if False else None
    plane("ONight", 12, 3, (5, 7.6, 2.0), (0, 0, 180), Mt["night"])
    plane("OStreet", 6, 4, (5, -3.1, 1.5), (0, 0, 0), Mt["night"])
    # doors
    frame("OFR_exit", 4.5, 5.5, 0.0, 2.1, 0.14, Mt["mgrey"])
    door_slab("DOOR_exit", (4.5, 0.0, 0.0), 1.0, 2.1, 0.05, Mt["mdoor"], Mt["steel"], steel=True)
    frame("OFR_base", 1.0, 2.0, 7.4, 2.1, 0.1, Mt["mgrey"], axis="y")
    d = door_slab("DOOR_basement", (7.4, 1.0, 0.0), 1.0, 2.1, 0.06, Mt["mdoor"], Mt["steel"], steel=True)
    d.rotation_euler = (0, 0, math.radians(90))
    box("BaseSign", (7.28, 1.3, 2.15), (7.3, 1.7, 2.35), Mt["red"])
    box("Padlock", (7.29, 1.86, 1.0), (7.3, 1.92, 1.08), Mt["brass"])
    # stair opening beyond the basement door (dark)
    floor_rect("StairHole", 7.6, 0.3, 9.6, 2.4, 0.001, mat("Void", color=(0, 0, 0, 1), rough=1.0), col=False)
    for i in range(6):
        box(f"Stair{i}", (7.6, 2.4 - (i + 1) * 0.3, -0.18 * (i + 1)), (9.6, 2.4 - i * 0.3, -0.18 * i), Mt["conc"])
    box("StairRail", (9.6, 0.3, 0.0), (9.65, 2.4, 0.9), Mt["mgrey"])
    # CEO area
    box("CEODesk-col", (0.95, 5.45, 0), (2.65, 6.3, 0.76), Mt["desk"], bevel=0.008)
    box("CEODeskTop", (0.93, 5.43, 0.76), (2.67, 6.32, 0.79), Mt["desk"], bevel=0.004)
    box("CEOChairSeat", (1.55, 6.45, 0.42), (2.05, 6.95, 0.5), Mt["leather"], bevel=0.03)
    box("CEOChairBack", (1.55, 6.85, 0.5), (2.05, 6.95, 1.15), Mt["leather"], bevel=0.03)
    cyl("CEOChairPost", 0.025, 0.4, (1.8, 6.7, 0.2), Mt["mblack"])
    box("FileCab1-col", (0.1, 6.35, 0), (0.6, 6.9, 1.32), Mt["mgreen"], bevel=0.006)
    box("FileCab2-col", (0.1, 5.75, 0), (0.6, 6.3, 1.32), Mt["mgreen"], bevel=0.006)
    for c, y in ((1, 6.35), (2, 5.75)):
        for k in range(4):
            box(f"FCD{c}{k}", (0.6, y + 0.03, 0.05 + k * 0.32), (0.605, y + 0.52, 0.33 + k * 0.32), Mt["mgreen"])
            box(f"FCH{c}{k}", (0.605, y + 0.22, 0.25 + k * 0.32), (0.62, y + 0.33, 0.27 + k * 0.32), Mt["steel"])
    box("Drawers-col", (2.9, 6.5, 0), (3.6, 6.95, 0.85), Mt["door"], bevel=0.006)
    lathe("DeskLamp", [(0.0, 0.0), (0.07, 0.0), (0.07, 0.02), (0.012, 0.03), (0.012, 0.35), (0.0, 0.35)], (2.35, 6.05, 0.79), Mt["mblack"])
    box("LampShade", (2.25, 5.88, 1.1), (2.45, 6.05, 1.16), mat("GreenGlass", color=(0.1, 0.4, 0.15, 1), rough=0.15), bevel=0.02)
    empty("M_L_desklamp", (2.35, 5.96, 1.05))
    box("CEOPapers", (1.1, 5.6, 0.79), (1.45, 5.88, 0.81), Mt["paper"])
    empty("M_phone_ceo", (2.1, 5.65, 0.79), (0, 0, 15))
    # staff desk with computer + CCTV monitor
    box("StaffDesk-col", (4.1, 5.45, 0), (6.1, 6.25, 0.74), Mt["desk"], bevel=0.008)
    box("StaffDeskTop", (4.08, 5.43, 0.74), (6.12, 6.27, 0.77), Mt["desk"], bevel=0.004)
    for i, x in enumerate((4.6, 5.5)):
        box(f"Monitor{i}", (x - 0.26, 6.05, 0.92), (x + 0.26, 6.1, 1.24), Mt["black"], bevel=0.008)
        plane(f"MonScreen{i}", 0.48, 0.28, (x, 6.045, 1.08), (0, 0, 0), Mt["screen"], uv01=True)
        box(f"MonStand{i}", (x - 0.03, 6.08, 0.77), (x + 0.03, 6.12, 0.93), Mt["black"])
        box(f"MonBase{i}", (x - 0.11, 6.0, 0.77), (x + 0.11, 6.16, 0.785), Mt["black"])
    box("Keyboard", (4.4, 5.6, 0.77), (4.85, 5.75, 0.79), Mt["black"], bevel=0.004)
    box("StaffChairSeat", (4.65, 4.85, 0.44), (5.1, 5.3, 0.5), Mt["green"], bevel=0.03)
    box("StaffChairBack", (4.65, 4.8, 0.5), (5.1, 4.86, 0.95), Mt["green"], bevel=0.02)
    cyl("StaffChairPost", 0.025, 0.42, (4.87, 5.07, 0.21), Mt["mgrey"])
    empty("M_notebook", (5.75, 5.65, 0.77), (0, 0, -12))
    empty("M_request_doc", (5.3, 5.62, 0.77), (0, 0, 8))
    empty("M_cctv_screen", (5.5, 6.04, 1.08))
    # waiting sofa + table + green chairs
    box("SofaBase-col", (0.15, 1.6, 0), (0.95, 3.6, 0.42), Mt["leather"], bevel=0.04)
    box("SofaBack-col", (0.12, 1.6, 0.42), (0.35, 3.6, 0.9), Mt["leather"], bevel=0.05)
    box("SofaArm1-col", (0.15, 1.5, 0.0), (0.95, 1.72, 0.62), Mt["leather"], bevel=0.05)
    box("SofaArm2-col", (0.15, 3.48, 0.0), (0.95, 3.7, 0.62), Mt["leather"], bevel=0.05)
    for i in range(2):
        box(f"SofaCushion{i}", (0.35, 1.75 + i * 0.88, 0.42), (0.93, 2.6 + i * 0.88, 0.52), Mt["leather"], bevel=0.04)
    box("CoffeeTable-col", (1.25, 2.1, 0), (2.05, 3.1, 0.45), Mt["desk"], bevel=0.008)
    for i, y in enumerate((0.6, 1.1)):
        box(f"GChairSeat{i}", (0.2, y - 0.2, 0.44), (0.6, y + 0.2, 0.5), Mt["green"], bevel=0.02)
        box(f"GChairBack{i}", (0.15, y - 0.2, 0.5), (0.2, y + 0.2, 0.95), Mt["green"], bevel=0.02)
        for dx in (0.22, 0.58):
            for dy in (-0.18, 0.18):
                cyl(f"GChairLeg{i}{dx}{dy}", 0.01, 0.44, (dx, y + dy, 0.22), Mt["steel"])
    box("Whiteboard", (3.0, 6.93, 1.0), (4.0, 6.95, 1.8), Mt["white"])
    plane("Schedule", 0.9, 0.65, (3.5, 6.925, 1.4), (0, 0, 0), Mt["paper"], uv01=True)
    lathe("OClock", [(0.0, 0.0), (0.15, 0.0), (0.15, 0.04), (0.0, 0.04)], (5.0, 6.87, 2.2), Mt["light"], axis="y")
    cyl("OClockFace", 0.13, 0.004, (5.0, 6.865, 2.2), Mt["paper"], axis="y", verts=32)
    # locker (work clothes / PPE)
    box("Locker-col", (7.6, 3.75, 0), (8.6, 4.22, 1.85), Mt["mgrey"], bevel=0.006)
    for i in range(2):
        box(f"LockerDoor{i}", (7.62 + i * 0.5, 3.73, 0.05), (8.08 + i * 0.5, 3.75, 1.8), Mt["mgrey"])
        for k in range(4):
            box(f"LockerVent{i}{k}", (7.72 + i * 0.5, 3.725, 1.5 + k * 0.05), (7.98 + i * 0.5, 3.73, 1.52 + k * 0.05), Mt["black"])
    empty("M_locker", (8.1, 3.6, 1.0))
    # equipment room: shelves with chemicals, bucket cart, workbench, practice items
    for j, (x0, y0, x1, y1) in enumerate(((7.2, 6.45, 9.9, 6.9), (9.45, 4.5, 9.9, 6.4))):
        for k, z in enumerate((0.05, 0.55, 1.05, 1.55)):
            box(f"Shelf{j}_{k}-col", (x0, y0, z), (x1, y1, z + 0.03), Mt["mblack"])
        for cx in (x0, x1 - 0.03):
            for cy in (y0, y1 - 0.03):
                box(f"ShelfPost{j}{cx}{cy}-col", (cx, cy, 0), (cx + 0.03, cy + 0.03, 1.9), Mt["mblack"])
    import random
    rnd = random.Random(7)
    for k, z in enumerate((0.58, 1.08, 1.58)):
        x = 7.3
        while x < 9.6:
            col = rnd.choice(["blue", "red", "yellow", "white", "orange"])
            h = rnd.uniform(0.22, 0.34)
            box(f"Jug{k}_{x:.2f}", (x, 6.55, z), (x + 0.16, 6.75, z + h), Mt[col], bevel=0.02)
            x += 0.21
    for k, z in enumerate((0.08, 0.58)):
        for i in range(3):
            box(f"CBox{k}{i}", (9.5, 4.6 + i * 0.6, z), (9.85, 5.1 + i * 0.6, z + 0.4), Mt["cardboard"], bevel=0.01)
    box("Workbench-col", (7.25, 4.45, 0), (8.6, 5.15, 0.85), Mt["desk"], bevel=0.008)
    empty("M_practice_box", (7.75, 4.8, 0.85), (0, 0, 0))
    empty("M_practice_mug", (8.35, 4.75, 0.85))
    empty("M_sample_jar", (8.0, 6.65, 1.08))
    empty("M_equip_shelf", (8.3, 6.4, 1.1))
    box("MopCart-col", (9.0, 5.3, 0), (9.4, 5.9, 0.9), Mt["yellow"], bevel=0.02)
    fluorescent("off1", 2.0, 3.5, OH, Mt, rot90=False)
    fluorescent("off2", 5.0, 3.5, OH, Mt, rot90=False)
    fluorescent("off3", 2.0, 5.6, OH, Mt, rot90=False)
    fluorescent("off4", 5.0, 5.6, OH, Mt, rot90=False)
    fluorescent("equip", 8.5, 5.6, OH, Mt, hang=0.15, rot90=True)
    fluorescent("base", 8.7, 1.4, OH, Mt, hang=0.15, rot90=True)
    empty("M_L_outside", (5.0, -1.5, 2.6))
    # gameplay
    stain_plane("STAIN_coffee_practice", (2.6, 2.4, 0.004), 0.9, 0.9, "+z")
    stain_plane("UVT_practice", (8.4, 4.37, 1.4), 0.5, 0.5, "+y")
    empty("M_spawn", (5.0, 1.0, 0), (0, 0, 0))
    empty("M_npc_kang", (3.05, 5.35, 0), (0, 0, -150))
    empty("M_exit", (5.0, 0.3, 1.0))
    empty("M_toolbag_office", (8.3, 4.6, 0.85))
    finish("office")


def finish(name):
    # remove the debug marker material from gameplay planes (Godot replaces them)
    path = os.path.join(OUT, name + ".glb")
    export_glb(path)
    save_blend(os.path.join(ROOT, "blender", "source", "levels", name + ".blend"))
    print("LEVEL", name)


if __name__ == "__main__":
    which = sys.argv[1:] or ["apartment", "office"]
    if "apartment" in which: apartment()
    if "office" in which: office()
