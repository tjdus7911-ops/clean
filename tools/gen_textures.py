"""Procedural texture generator for TRACES.
All textures are generated from scratch (no external images) -> CC0, owned by the project.
Outputs albedo (_a), normal (_n) and roughness (_r) PNGs into game/assets/textures.
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1234)


def fbm(size, octaves=5, base=4, seed=0, tile=True):
    """Tileable value-noise fBm in [0,1]."""
    r = np.random.default_rng(seed)
    acc = np.zeros((size, size), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = base * (2 ** o)
        g = r.random((n, n)).astype(np.float32)
        # tileable bicubic-ish upscale using wrap
        z = ndimage.zoom(np.pad(g, 2, mode="wrap"), size / n, order=3)
        off = int(2 * size / n)
        z = z[off:off + size, off:off + size]
        acc += z * amp
        tot += amp
        amp *= 0.5
    acc /= tot
    acc = (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)
    return acc


def normal_from_height(h, strength=2.0):
    gx = ndimage.sobel(h, axis=1, mode="wrap")
    gy = ndimage.sobel(h, axis=0, mode="wrap")
    nx, ny = -gx * strength, gy * strength
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / l, ny / l, nz / l], -1)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(name, albedo, height=None, rough=None, nstrength=2.0):
    a = np.clip(albedo, 0, 1)
    if a.ndim == 3 and a.shape[2] == 4:
        Image.fromarray((a * 255).astype(np.uint8), "RGBA").save(f"{OUT}/{name}_a.png")
    else:
        Image.fromarray((a * 255).astype(np.uint8), "RGB").save(f"{OUT}/{name}_a.png")
    if height is not None:
        Image.fromarray(normal_from_height(height, nstrength), "RGB").save(f"{OUT}/{name}_n.png")
    if rough is not None:
        Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8), "L").save(f"{OUT}/{name}_r.png")
    print("wrote", name)


def col(c):
    return np.array(c, np.float32)


def lerp3(a, b, t):
    return a[None, None, :] * (1 - t[..., None]) + b[None, None, :] * t[..., None]

S = 1024

# ---------------------------------------------------------------- wallpaper (old Korean apt, beige damask)
def wallpaper():
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    # damask-like motif repeating 4x per tile
    u, v = (x * 4) % 1.0, (y * 4) % 1.0
    du, dv = u - 0.5, v - 0.5
    r = np.sqrt(du ** 2 + dv ** 2)
    ang = np.arctan2(dv, du)
    petal = (np.cos(ang * 6) * 0.08 + 0.22)
    motif = np.exp(-((r - petal) ** 2) / 0.0012)
    motif += np.exp(-((r) ** 2) / 0.003) * 0.8
    # offset diamond lattice
    u2, v2 = ((x * 4) + 0.5) % 1.0, ((y * 4) + 0.5) % 1.0
    lat = np.exp(-((np.abs(u2 - 0.5) + np.abs(v2 - 0.5) - 0.12) ** 2) / 0.0006) * 0.5
    motif = np.clip(motif + lat, 0, 1)
    paper = fbm(S, 6, 8, 11)
    fiber = fbm(S, 3, 64, 12)
    base = col([0.80, 0.75, 0.64])
    ink = col([0.70, 0.64, 0.53])
    alb = lerp3(base, ink, motif * 0.22)
    alb *= (0.93 + 0.07 * paper[..., None]) * (0.97 + 0.03 * fiber[..., None])
    # yellowing blotches
    yel = np.clip(fbm(S, 4, 3, 13) - 0.55, 0, 1) * 1.6
    alb = alb * (1 - yel[..., None] * 0.18) + col([0.62, 0.52, 0.33]) * yel[..., None] * 0.18
    h = motif * 0.15 + fiber * 0.45 + paper * 0.4
    save("wallpaper", alb, h, 0.85 - motif * 0.05, 0.9)

# ---------------------------------------------------------------- jangpan (yellow vinyl floor, faux wood planks)
def jangpan():
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    plank = np.floor(y * 6)
    off = (plank * 0.37) % 1.0
    grain_n = fbm(S, 5, 4, 21)
    grain = np.sin((x * 40 + grain_n * 6 + plank * 3.1) * math.pi) * 0.5 + 0.5
    grain = grain ** 3
    seam = (np.abs(((y * 6) % 1.0) - 0.0) < 0.006) | (np.abs(((x + off) * 1.0) % 1.0) < 0.003)
    base = col([0.78, 0.62, 0.36])
    dark = col([0.62, 0.45, 0.24])
    t = grain * 0.5 + fbm(S, 3, 6, 22) * 0.35 + (np.sin(plank * 12.9898) * 43758.5 % 1) * 0.15
    alb = lerp3(base, dark, np.clip(t, 0, 1))
    alb[seam] *= 0.55
    scuff = np.clip(fbm(S, 6, 8, 23) - 0.62, 0, 1) * 2.5
    alb = alb * (1 - scuff[..., None] * 0.25)
    h = grain * 0.2 + seam.astype(np.float32) * -0.6 + scuff * 0.1
    rough = 0.45 + scuff * 0.35 + grain * 0.05
    save("jangpan", alb, h, rough, 2.0)

# ---------------------------------------------------------------- ceiling paper
def ceiling():
    n = fbm(S, 6, 8, 31)
    f = fbm(S, 3, 96, 32)
    alb = np.ones((S, S, 3), np.float32) * col([0.86, 0.85, 0.80])
    alb *= (0.95 + 0.05 * n[..., None]) * (0.97 + 0.03 * f[..., None])
    save("ceiling", alb, n * 0.5 + f * 0.5, np.full((S, S), 0.9), 0.25)

# ---------------------------------------------------------------- tiles
def tiles(name, count, base_c, grout_c, seed, glossy=True, dirt=0.4):
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    u, v = (x * count) % 1.0, (y * count) % 1.0
    g = 0.035
    grout = (u < g) | (v < g)
    edge = np.minimum(np.minimum(u - g, 1 - u), np.minimum(v - g, 1 - v))
    bevel = np.clip(edge / 0.05, 0, 1)
    ti = np.floor(x * count) + np.floor(y * count) * 31
    var = (np.sin(ti * 12.9898) * 43758.5453) % 1.0
    n = fbm(S, 5, 8, seed)
    alb = np.ones((S, S, 3), np.float32) * col(base_c)
    alb *= (0.94 + 0.06 * var[..., None]) * (0.96 + 0.04 * n[..., None])
    dn = np.clip(fbm(S, 5, 4, seed + 1) - (1 - dirt), 0, 1) / max(dirt, 0.01)
    gc = col(grout_c) * (1 - dn[..., None] * 0.5)
    alb[grout] = gc[grout]
    alb = alb * (1 - dn[..., None] * 0.15)
    h = bevel * 0.8 + n * 0.05
    rough = np.where(grout, 0.95, (0.18 if glossy else 0.6) + dn * 0.4)
    save(name, alb, h, rough, 3.0)

# ---------------------------------------------------------------- lacquer wood (red-brown, Korean wardrobe)
def lacquer():
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    n = fbm(S, 5, 3, 41)
    grain = np.sin((y * 30 + n * 8 + np.sin(x * 9) * 0.6) * math.pi) * 0.5 + 0.5
    base = col([0.34, 0.09, 0.05])
    dark = col([0.20, 0.05, 0.03])
    alb = lerp3(base, dark, grain ** 2 * 0.7 + n * 0.3)
    save("lacquer", alb, grain * 0.1, 0.22 + n * 0.1, 0.8)

def veneer(name, c1, c2, seed, rough=0.55):
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    n = fbm(S, 5, 3, seed)
    grain = np.sin((y * 22 + n * 10) * math.pi) * 0.5 + 0.5
    fine = fbm(S, 3, 128, seed + 5)
    alb = lerp3(col(c1), col(c2), np.clip(grain ** 2 * 0.6 + n * 0.3 + fine * 0.1, 0, 1))
    save(name, alb, grain * 0.2 + fine * 0.2, rough + n * 0.1, 1.2)

# ---------------------------------------------------------------- concrete / plaster
def concrete(name, c, seed, stain=0.5, rough=0.9):
    n = fbm(S, 7, 4, seed)
    p = fbm(S, 3, 128, seed + 1)
    alb = np.ones((S, S, 3), np.float32) * col(c)
    alb *= (0.85 + 0.15 * n[..., None]) * (0.95 + 0.05 * p[..., None])
    s = np.clip(fbm(S, 5, 2, seed + 2) - (1 - stain), 0, 1) / max(stain, 0.01)
    alb *= 1 - s[..., None] * 0.25
    save(name, alb, n * 0.5 + p * 0.5, np.full((S, S), rough) - p * 0.05, 1.5)

def peeling_plaster():
    """Office wall: grey painted plaster with peeling paint patches (reference photo)."""
    n = fbm(S, 7, 4, 51)
    patches = fbm(S, 6, 2, 52) * 0.7 + fbm(S, 4, 12, 55) * 0.3
    mask = patches > 0.66
    edge = ndimage.binary_dilation(mask, iterations=3) & ~mask
    paint = col([0.72, 0.73, 0.70])
    raw = col([0.63, 0.61, 0.57])
    alb = np.ones((S, S, 3), np.float32) * paint
    alb *= (0.92 + 0.08 * n[..., None])
    rawt = raw * (0.85 + 0.3 * fbm(S, 4, 32, 53)[..., None])
    alb[mask] = rawt[mask]
    alb[edge] = col([0.82, 0.82, 0.78])
    # vertical grime streaks
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    streak = np.clip(fbm(S, 4, 16, 54)[0:1, :].repeat(S, 0) - 0.6, 0, 1) * 2 * (y ** 2)
    alb *= 1 - streak[..., None] * 0.35
    h = np.where(mask, 0.0, 0.6) + n * 0.2 + edge * 0.4
    save("plaster", alb, h.astype(np.float32), 0.85 + mask * 0.1, 3.0)

def painted_metal(name, c, seed, rust=0.3):
    n = fbm(S, 5, 4, seed)
    alb = np.ones((S, S, 3), np.float32) * col(c) * (0.92 + 0.08 * n[..., None])
    r = np.clip(fbm(S, 6, 6, seed + 1) - (1 - rust * 0.5), 0, 1) * 3
    alb = alb * (1 - r[..., None]) + col([0.35, 0.2, 0.1]) * r[..., None]
    save(name, alb, n * 0.2 + r * 0.4, 0.45 + r * 0.4, 0.8)

def leather():
    n = fbm(S, 4, 4, 61)
    cells = fbm(S, 2, 128, 62)
    alb = np.ones((S, S, 3), np.float32) * col([0.30, 0.16, 0.09])
    alb *= (0.8 + 0.25 * n[..., None]) * (0.92 + 0.08 * cells[..., None])
    wear = np.clip(fbm(S, 5, 3, 63) - 0.6, 0, 1) * 2.5
    alb = alb * (1 - wear[..., None]) + col([0.45, 0.30, 0.20]) * wear[..., None]
    save("leather", alb, cells, 0.5 + wear * 0.3, 1.5)

def fabric(name, c, seed, weave=192):
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
    w = (np.sin(x * weave * math.pi) * np.sin(y * weave * math.pi)) * 0.5 + 0.5
    n = fbm(S, 5, 4, seed)
    alb = np.ones((S, S, 3), np.float32) * col(c) * (0.85 + 0.1 * w[..., None] + 0.08 * n[..., None])
    save(name, alb, w * 0.6 + n * 0.4, np.full((S, S), 0.95), 1.0)

def linoleum_office():
    tiles("office_floor", 4, [0.42, 0.45, 0.40], [0.25, 0.25, 0.22], 71, glossy=False, dirt=0.6)

# ---------------------------------------------------------------- stains (RGBA, alpha = stain coverage)
def handprint(draw_alpha, cx, cy, scale, rot, long_fingers=False, rnd=None):
    """Organic handprint: palm + attached fingers + pressure variation. Returns float alpha (H,W)."""
    H, W = draw_alpha.shape
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    s = scale
    ca, sa = math.cos(rot), math.sin(rot)
    def tr(px, py):
        return (cx + (px * ca - py * sa) * s, cy + (px * sa + py * ca) * s)
    # palm: rounded, wider at the top (knuckles), narrower heel
    pts = []
    for t in np.linspace(0, 2 * math.pi, 48):
        px = math.cos(t) * (0.36 + 0.06 * math.sin(t))
        py = math.sin(t) * 0.42 + 0.18
        pts.append(tr(px, py))
    d.polygon(pts, fill=220)
    fl = 1.75 if long_fingers else 1.0
    # (base x, base y, length, angle, width)
    fingers = [(-0.27, -0.12, 0.42, -0.20, 0.085), (-0.09, -0.20, 0.50, -0.05, 0.09),
               (0.09, -0.21, 0.52, 0.04, 0.09), (0.25, -0.15, 0.44, 0.16, 0.08),
               (0.36, 0.22, 0.38, 1.0, 0.095)]
    for fx, fy, ln, ang, wd in fingers:
        ln *= fl if ang < 0.6 else 1.1
        steps = 22
        for k in np.linspace(0, 1, steps):
            bend = (0.08 if long_fingers else 0.02) * k * k
            px = fx + math.sin(ang + bend) * ln * k
            py = fy - math.cos(ang + bend) * ln * k
            rr = wd * (1 - 0.18 * k)
            # knuckle creases: gaps at 1/3 and 2/3 of the finger
            val = 255 if (abs(k - 0.4) > 0.04 and abs(k - 0.72) > 0.035) else 120
            cxx, cyy = tr(px, py)
            d.ellipse([cxx - rr * s, cyy - rr * s, cxx + rr * s, cyy + rr * s], fill=val)
    a = np.asarray(img).astype(np.float32) / 255
    a = ndimage.gaussian_filter(a, 1.6)
    # pressure: palm center lighter, finger pads/edges darker
    pr = fbm(W, 5, 24, int(cx * 7 + cy) % 999)[:H, :W]
    a = a * np.clip(0.25 + 1.1 * pr, 0, 1)
    return a

def stains():
    R = 1024
    # 1) soot handprints atlas (normal visible) - 4 variants in 2x2
    atlas = np.zeros((R, R), np.float32)
    rr = np.random.default_rng(81)
    for i in range(4):
        cx = (i % 2) * R / 2 + R / 4
        cy = (i // 2) * R / 2 + R / 4
        atlas = np.maximum(atlas, handprint(atlas, cx, cy, 250 + rr.random() * 25, rr.uniform(-0.4, 0.4)))
    grit = fbm(R, 5, 16, 82)
    alpha = np.clip(atlas * (0.65 + 0.5 * grit), 0, 1) ** 0.8
    rgb = np.ones((R, R, 3), np.float32) * col([0.06, 0.05, 0.045])
    save("stain_hand", np.concatenate([rgb, alpha[..., None]], -1))
    # 2) abnormal long-finger handprints (behind wallpaper, ceiling)
    atlas = np.zeros((R, R), np.float32)
    for i in range(4):
        cx = (i % 2) * R / 2 + R / 4
        cy = (i // 2) * R / 2 + R / 4 + 60
        atlas = np.maximum(atlas, handprint(atlas, cx, cy, 190, rr.uniform(-0.5, 0.5), long_fingers=True))
    alpha = np.clip(atlas * (0.6 + 0.5 * fbm(R, 5, 16, 83)), 0, 1)
    rgb = np.ones((R, R, 3), np.float32) * col([0.05, 0.04, 0.04])
    save("stain_hand_long", np.concatenate([rgb, alpha[..., None]], -1))
    # 3) floor grime: grey-brown dust film, dried mud scuffs and shoe prints (not soot)
    n = fbm(R, 6, 6, 84)
    dust = np.clip((n - 0.35) * 1.8, 0, 1) * 0.45
    fine = fbm(R, 3, 96, 88)
    a = dust * (0.6 + 0.6 * fine)
    img = Image.new("L", (R, R), 0); dd = ImageDraw.Draw(img)
    rr2 = np.random.default_rng(89)
    for k in range(14):   # shoe prints
        x, y = rr2.uniform(60, R - 60), rr2.uniform(60, R - 60); ang = rr2.uniform(0, 6.28)
        for j, (ox, oy, w, h) in enumerate(((0, -22, 26, 38), (0, 24, 22, 24))):
            cx, cy = x + ox * np.cos(ang) - oy * np.sin(ang), y + ox * np.sin(ang) + oy * np.cos(ang)
            dd.ellipse([cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2], fill=120)
    prints = ndimage.gaussian_filter(np.asarray(img).astype(np.float32) / 255, 1.5) * (0.5 + 0.5 * fine)
    a = np.clip(a + prints * 0.8, 0, 0.85)
    rgb = np.ones((R, R, 3), np.float32) * col([0.36, 0.31, 0.25])
    rgb *= (0.8 + 0.3 * fbm(R, 4, 32, 85)[..., None])
    save("stain_grime", np.concatenate([rgb, a[..., None]], -1))
    # 4) coffee ring / spill
    img = np.zeros((R, R), np.float32)
    y, x = np.mgrid[0:R, 0:R].astype(np.float32)
    d = np.sqrt((x - R / 2) ** 2 + (y - R / 2) ** 2) / (R / 2)
    w = fbm(R, 4, 4, 86) * 0.25
    spill = np.clip(1 - (d + w) / 0.85, 0, 1)
    ring = np.exp(-((d + w - 0.78) ** 2) / 0.002)
    a = np.clip(spill * 0.5 + ring * 0.7, 0, 1)
    rgb = np.ones((R, R, 3), np.float32) * col([0.25, 0.13, 0.05])
    save("stain_coffee", np.concatenate([rgb, a[..., None]], -1))
    # 5) UV trace (drag smear + finger trails), stored as white with alpha
    img = Image.new("L", (R, R), 0)
    dd = ImageDraw.Draw(img)
    for k in range(4):
        x0 = R * 0.2 + k * 60
        pts = [(x0 + math.sin(t * 3 + k) * 30, R * 0.95 - t * R * 0.9) for t in np.linspace(0, 1, 40)]
        dd.line(pts, fill=255, width=18 - k * 2)
    a = np.asarray(img).astype(np.float32) / 255
    a = ndimage.gaussian_filter(a, 4) * (0.5 + 0.7 * fbm(R, 5, 8, 87))
    rgb = np.ones((R, R, 3), np.float32)
    save("uv_trace", np.concatenate([rgb, np.clip(a, 0, 1)[..., None]], -1))
    # 6) practice mark for UV training (arrow + text-free symbol)
    img = Image.new("L", (512, 512), 0)
    dd = ImageDraw.Draw(img)
    dd.polygon([(256, 60), (420, 260), (320, 260), (320, 450), (192, 450), (192, 260), (92, 260)], fill=255)
    a = ndimage.gaussian_filter(np.asarray(img).astype(np.float32) / 255, 2)
    save("uv_practice", np.concatenate([np.ones((512, 512, 3), np.float32), a[..., None]], -1))

# ---------------------------------------------------------------- skin
def skin(name, c, seed, blotch=0.25):
    n = fbm(S, 6, 8, seed)
    pores = fbm(S, 2, 256, seed + 1)
    alb = np.ones((S, S, 3), np.float32) * col(c)
    alb *= (0.93 + 0.08 * n[..., None])
    red = np.clip(fbm(S, 4, 4, seed + 2) - 0.6, 0, 1) * blotch * 3
    alb[..., 0] += red * 0.06
    save(name, alb, pores * 0.5 + n * 0.5, 0.55 + pores * 0.1, 0.6)

def hair(name, c, seed):
    y, x = np.mgrid[0:512, 0:512].astype(np.float32) / 512
    strands = fbm(512, 2, 256, seed)
    st = ndimage.gaussian_filter1d(np.random.default_rng(seed).random((512, 512)).astype(np.float32), 30, axis=0)
    st = (st - st.min()) / (st.max() - st.min())
    alb = np.ones((512, 512, 3), np.float32) * col(c) * (0.6 + 0.6 * st[..., None])
    save(name, alb, st, np.full((512, 512), 0.6), 2.0)

def paper(name, c, seed):
    n = fbm(512, 5, 8, seed)
    alb = np.ones((512, 512, 3), np.float32) * col(c) * (0.95 + 0.05 * n[..., None])
    save(name, alb, None, None)

if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "fix2":
    wallpaper(); ceiling(); stains(); sys.exit(0)
if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "plaster":
    peeling_plaster(); sys.exit(0)
if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "stains":
    stains(); sys.exit(0)
if __name__ == "__main__":
    wallpaper(); jangpan(); ceiling()
    tiles("bath_wall", 5, [0.88, 0.89, 0.87], [0.55, 0.53, 0.48], 91, True, 0.5)
    tiles("bath_floor", 8, [0.50, 0.52, 0.53], [0.30, 0.29, 0.27], 92, False, 0.7)
    tiles("kitchen_tile", 6, [0.85, 0.83, 0.76], [0.6, 0.58, 0.5], 93, True, 0.4)
    lacquer()
    veneer("wood_door", [0.42, 0.27, 0.15], [0.30, 0.18, 0.10], 101)
    veneer("wood_desk", [0.45, 0.31, 0.18], [0.33, 0.21, 0.11], 102, 0.5)
    veneer("wood_light", [0.70, 0.55, 0.36], [0.55, 0.40, 0.24], 103, 0.6)
    concrete("concrete", [0.55, 0.54, 0.51], 111, 0.6)
    concrete("corridor_wall", [0.78, 0.77, 0.72], 112, 0.4, 0.85)
    peeling_plaster(); linoleum_office()
    painted_metal("metal_green", [0.40, 0.46, 0.42], 121, 0.4)
    painted_metal("metal_grey", [0.55, 0.56, 0.55], 122, 0.2)
    painted_metal("metal_door", [0.42, 0.48, 0.47], 123, 0.5)
    painted_metal("metal_black", [0.07, 0.07, 0.075], 124, 0.0)
    painted_metal("metal_orange", [0.85, 0.38, 0.06], 125, 0.0)
    painted_metal("metal_yellow", [0.92, 0.72, 0.08], 126, 0.0)
    leather()
    fabric("fabric_curtain", [0.78, 0.70, 0.55], 131)
    fabric("fabric_mattress", [0.70, 0.66, 0.60], 132, 96)
    fabric("fabric_coverall", [0.25, 0.30, 0.34], 133, 256)
    fabric("fabric_shirt", [0.82, 0.83, 0.85], 134, 300)
    fabric("fabric_suit", [0.22, 0.22, 0.24], 135, 320)
    fabric("fabric_doll", [0.75, 0.62, 0.55], 136, 64)
    fabric("fabric_cloth_black", [0.06, 0.06, 0.065], 137, 160)
    fabric("fabric_rag", [0.75, 0.75, 0.70], 138, 64)
    fabric("fabric_green", [0.20, 0.36, 0.30], 139, 128)
    stains()
    skin("skin_man", [0.74, 0.56, 0.44], 141)
    skin("skin_entity", [0.48, 0.47, 0.45], 142, 0.0)
    hair("hair_grey", [0.38, 0.37, 0.36], 151)
    paper("paper", [0.93, 0.91, 0.85], 161)
