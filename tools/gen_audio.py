"""Procedural sound library for TRACES (all sounds synthesized here -> owned by the project, CC0).
Writes 16-bit mono WAVs to game/assets/audio. Variants are <name>_1.wav, <name>_2.wav ..."""
import os, numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(42)

def T(d): return np.arange(round(SR * d)) / SR
def noise(d): return R.standard_normal(round(SR * d))
def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band"); return signal.lfilter(b, a, x)
def lp(x, f, order=2):
    b, a = signal.butter(order, min(f / (SR / 2), 0.99), "low"); return signal.lfilter(b, a, x)
def hp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "high"); return signal.lfilter(b, a, x)
def env(n, a=0.005, d=0.2, s=0.0, total=None):
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / max(d, 1e-4))
    return e
def adsr(n, a, r):
    e = np.ones(n); ai = round(a * SR); ri = round(r * SR)
    if ai: e[:ai] = np.linspace(0, 1, ai)
    if ri: e[-ri:] *= np.linspace(1, 0, ri)
    return e
def modal(d, freqs, decays, amps):
    t = T(d); x = np.zeros_like(t)
    for f, dc, a in zip(freqs, decays, amps):
        x += a * np.sin(2 * np.pi * f * t) * np.exp(-t / dc)
    return x
def norm(x, peak=0.8):
    m = np.max(np.abs(x)) + 1e-9; return x / m * peak
def fade(x, fi=0.005, fo=0.02):
    n = len(x); a = round(fi * SR); b = round(fo * SR)
    if a: x[:a] *= np.linspace(0, 1, a)
    if b: x[-b:] *= np.linspace(1, 0, b)
    return x
def loopable(x, xf=0.3):
    n = round(xf * SR); y = x.copy()
    y[:n] = y[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return y[:-n]
def save(name, x, peak=0.8):
    x = norm(np.nan_to_num(x), peak)
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
def at(x, t0, n):
    y = np.zeros(n); i = round(t0 * SR); j = min(n, i + len(x)); y[i:j] = x[:j - i]; return y
def place(total, events):
    out = np.zeros(round(total * SR))
    for t0, x in events:
        i = round(t0 * SR); j = min(len(out), i + len(x)); out[i:j] += x[:j - i]
    return out

# ---------------------------------------------------------------- footsteps
def step(kind, seed):
    r = np.random.default_rng(seed)
    if kind == "jangpan":   # soft vinyl over concrete: low thump + sticky squeak
        th = modal(0.25, [85, 160, 300], [0.03, 0.02, 0.01], [1, 0.5, 0.2])
        sc = bp(r.standard_normal(round(SR * 0.12)), 1800, 4200) * env(round(SR * 0.12), 0.01, 0.03) * 0.25
        return fade(np.concatenate([th[:len(th)]]) + np.pad(sc, (round(0.02 * SR), len(th) - len(sc) - round(0.02 * SR))))
    if kind == "tile":
        cl = bp(r.standard_normal(round(SR * 0.2)), 1500, 6000) * env(round(SR * 0.2), 0.001, 0.02)
        th = modal(0.2, [120, 240], [0.02, 0.015], [0.6, 0.3])
        return fade(cl + th)
    # concrete
    g = bp(r.standard_normal(round(SR * 0.25)), 300, 3500) * env(round(SR * 0.25), 0.002, 0.04)
    th = modal(0.25, [70, 140], [0.03, 0.02], [0.7, 0.3])
    return fade(g * 0.7 + th)
for k in ["jangpan", "tile", "concrete"]:
    for i in range(1, 5):
        save(f"step_{k}_{i}", step(k, i * 13 + len(k)), 0.7)

# ---------------------------------------------------------------- tool / UI
save("flashlight_click", modal(0.08, [3200, 5200, 900], [0.004, 0.003, 0.01], [1, 0.6, 0.4]) + bp(noise(0.08), 2000, 8000) * env(round(SR * .08), .0005, .004) * 0.3)
save("tool_equip", bp(noise(0.25), 300, 3000) * env(round(SR * .25), .03, .06) * 0.6 + modal(0.25, [600, 1300], [0.02, 0.015], [0.3, 0.2]))
save("pickup", bp(noise(0.2), 200, 2500) * env(round(SR * .2), .01, .05) + modal(0.2, [220, 480], [0.04, 0.02], [0.4, 0.2]))
save("thud_small", modal(0.3, [110, 260, 520], [0.05, 0.03, 0.02], [1, 0.4, 0.2]) + lp(noise(0.3), 800) * env(round(SR * .3), .001, .03) * 0.4)
def wipe_loop(d=2.4):
    t = T(d); n = noise(d)
    body = bp(n, 400, 2600) * (0.55 + 0.45 * np.sin(2 * np.pi * 1.7 * t) ** 2)
    squeak = bp(noise(d), 2500, 5000) * 0.15 * (np.sin(2 * np.pi * 1.7 * t) > 0.6)
    return loopable(body + squeak)
save("wipe_loop", wipe_loop(), 0.6)
def mop_loop(d=2.4):
    t = T(d); x = bp(noise(d), 200, 1600) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.1 * t) ** 2)
    x += bp(noise(d), 1500, 3500) * 0.12
    return loopable(x)
save("mop_loop", mop_loop(), 0.55)
def spray_loop(d=1.6):
    x = bp(noise(d), 2500, 11000) * (0.8 + 0.2 * np.sin(2 * np.pi * 7 * T(d)))
    return loopable(x)
save("spray_loop", spray_loop(), 0.5)
save("bottle_swap", modal(0.25, [700, 1500, 2600], [0.04, 0.02, 0.01], [0.6, 0.4, 0.2]) + bp(noise(.25), 600, 3000) * env(round(SR * .25), .002, .05) * 0.3)
save("thermo_click", modal(0.06, [2400, 4100], [0.005, 0.003], [1, 0.5]))
def beep(f, d, n=1, gap=0.06):
    one = np.sin(2 * np.pi * f * T(d)) * adsr(round(SR * d), 0.003, 0.01)
    return np.concatenate(sum([[one, np.zeros(round(gap * SR))] for _ in range(n)], []))
save("thermo_beep", beep(3100, 0.07), 0.45)
save("device_beep1", beep(1900, 0.05), 0.4)
save("device_beep2", beep(2400, 0.06, 2), 0.4)
save("analyzer_tick", modal(0.05, [4200, 7000], [0.004, 0.002], [1, 0.4]) + hp(noise(.05), 3000) * env(round(SR * .05), .0005, .003) * .4, 0.5)
save("scraper_insert", bp(noise(0.3), 1500, 7000) * env(round(SR * .3), .005, .06) + modal(0.3, [1800, 3300], [0.03, 0.02], [0.3, 0.2]))
def tear_loop(d=2.0):
    t = T(d); x = bp(noise(d), 600, 6000)
    crack = (R.random(len(t)) < 0.004).astype(float); crack = lp(crack, 3000) * 30
    return loopable(x * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 3 * t))) + bp(crack, 800, 5000))
save("tear_loop", tear_loop(), 0.6)
save("paper_fall", bp(noise(0.8), 300, 4000) * env(round(SR * .8), .02, .25) + lp(noise(0.8), 300) * env(round(SR * .8), .3, .1) * 0.0)
save("rec_button", modal(0.05, [1600, 3800], [0.006, 0.003], [1, 0.4]))
def shutter():
    a = modal(0.2, [2500, 4800, 900], [0.006, 0.004, 0.02], [1, 0.6, 0.4])
    b = hp(noise(0.2), 2000) * env(round(SR * .2), .001, .01) * 0.5
    c = np.pad(modal(0.12, [2000, 4000], [0.006, 0.004], [0.8, 0.4]), (round(0.08 * SR), 0))[:len(a)]
    return a + b + c
save("shutter", shutter())
def scribble(d=0.9):
    t = T(d); x = bp(noise(d), 1500, 6000)
    am = np.clip(np.sin(2 * np.pi * 9 * t + np.sin(2 * np.pi * 2.3 * t) * 3), 0, 1) ** 2
    return fade(x * am)
save("pen_scribble", scribble(), 0.35)
save("ui_check", place(0.25, [(0, beep(880, 0.06) * 0.5), (0.08, beep(1320, 0.09))]), 0.35)
save("ui_error", beep(300, 0.12, 2, 0.05), 0.35)
save("ui_click", modal(0.04, [2000, 3500], [0.004, 0.002], [1, .4]), 0.3)

# ---------------------------------------------------------------- doors / furniture / container
def creak(d, f0=180, f1=260, seed=1):
    r = np.random.default_rng(seed); t = T(d)
    f = f0 + (f1 - f0) * (t / d) + r.normal(0, 8, len(t)).cumsum() * 0.002
    ph = 2 * np.pi * np.cumsum(f) / SR
    saw = signal.sawtooth(ph) * (0.6 + 0.4 * (r.random(len(t)) > 0.2))
    x = bp(saw, 400, 2800) + bp(saw, 900, 1400) * 0.6
    return fade(x * adsr(len(t), 0.05, 0.1))
save("door_open", creak(0.9, 150, 230) * 0.5 + np.pad(modal(0.2, [400, 900], [0.02, 0.01], [0.5, 0.3]), (0, round(0.7 * SR)))[:round(0.9 * SR)])
save("door_close", modal(0.6, [90, 180, 650, 1300], [0.08, 0.05, 0.02, 0.01], [1, 0.6, 0.4, 0.2]) + lp(noise(.6), 900) * env(round(SR * .6), .001, .05) * .5)
save("door_locked", place(0.5, [(0, modal(0.15, [800, 1900, 3200], [0.02, 0.01, 0.006], [1, .6, .3])), (0.18, modal(0.15, [760, 1800, 3000], [0.02, 0.01, 0.006], [1, .6, .3]))]))
save("door_slam", modal(1.2, [60, 120, 340, 900], [0.25, 0.12, 0.05, 0.02], [1, 0.8, 0.5, 0.3]) + lp(noise(1.2), 1500) * env(round(SR * 1.2), .001, .06), 0.95)
save("door_creak", creak(2.6, 120, 170, 5), 0.6)
save("wardrobe_open", creak(0.8, 210, 300, 7) * 0.6 + bp(noise(.8), 300, 2000) * env(round(SR * .8), .05, .2) * .2)
save("wardrobe_close", modal(0.5, [130, 300, 800], [0.06, 0.03, 0.01], [1, 0.5, 0.3]))
save("wardrobe_dust", bp(noise(1.5), 2000, 9000) * env(round(SR * 1.5), .2, .5) * 0.3 + lp(noise(1.5), 200) * env(round(SR * 1.5), .3, .6) * 0.3)
save("latch_click", modal(0.15, [1800, 3600, 5200], [0.015, 0.008, 0.005], [1, 0.6, 0.3]) + hp(noise(.15), 2500) * env(round(SR * .15), .0005, .006) * .5)
save("latch_rattle", place(0.4, [(0, modal(0.1, [1500, 3000], [0.01, 0.005], [1, .5])), (0.09, modal(0.1, [1450, 2900], [0.01, 0.005], [0.7, .4])), (0.2, modal(0.1, [1550, 3100], [0.01, 0.005], [0.5, .3]))]))
save("lid_open", creak(0.5, 300, 380, 9) * 0.3 + bp(noise(.5), 200, 1500) * env(round(SR * .5), .05, .15) * 0.4)
save("lid_close", modal(0.5, [110, 260, 700], [0.06, 0.03, 0.015], [1, 0.5, 0.3]) + lp(noise(.5), 700) * env(round(SR * .5), .001, .03) * .5)
save("item_place_foam", lp(noise(0.4), 600) * env(round(SR * .4), .01, .08) + modal(0.4, [180, 400], [0.04, 0.02], [0.3, 0.15]))
save("seal_hiss", hp(noise(1.2), 3000) * adsr(round(SR * 1.2), 0.05, 0.8) * 0.5)
save("cloth_rustle", bp(noise(0.9), 500, 5000) * (np.abs(np.sin(2 * np.pi * 4 * T(0.9))) ** 2) * adsr(round(SR * .9), .05, .3), 0.5)
save("box_knock", modal(0.45, [140, 330, 720], [0.07, 0.04, 0.02], [1, 0.6, 0.3]) + lp(noise(.45), 1200) * env(round(SR * .45), .001, .02) * .4, 0.95)
save("drawer_open", bp(noise(0.7), 200, 2500) * adsr(round(SR * .7), .05, .2) * 0.6 + modal(0.7, [300, 700], [0.05, 0.03], [0.3, 0.2]))
save("locker_open", creak(0.6, 350, 420, 11) * 0.3 + modal(0.6, [400, 900, 2100], [0.1, 0.06, 0.03], [0.8, 0.5, 0.3]))
save("bag_zip", bp(noise(0.9), 1200, 6000) * (0.5 + 0.5 * (np.sin(2 * np.pi * 45 * T(0.9)) > 0)) * adsr(round(SR * .9), .03, .1), 0.5)
save("gloves_snap", place(0.6, [(0, bp(noise(.15), 600, 5000) * env(round(SR * .15), .001, .02)), (0.3, bp(noise(.15), 700, 6000) * env(round(SR * .15), .001, .02))]), 0.6)
save("mask_on", bp(noise(0.8), 300, 3000) * adsr(round(SR * .8), .1, .3) * 0.4 + lp(noise(.8), 400) * adsr(round(SR * .8), .3, .3) * .3, 0.4)
save("paper_pick", bp(noise(0.4), 800, 7000) * env(round(SR * .4), .01, .1), 0.4)
save("notebook_open", bp(noise(0.5), 600, 6000) * env(round(SR * .5), .02, .12) + lp(noise(.5), 300) * env(round(SR * .5), .001, .04) * .5, 0.5)
save("notebook_close", lp(noise(0.3), 600) * env(round(SR * .3), .001, .04) + bp(noise(.3), 600, 5000) * env(round(SR * .3), .01, .05) * .4, 0.5)
save("page_flip", bp(noise(0.35), 1000, 8000) * env(round(SR * .35), .02, .08), 0.35)
save("bucket_splash", bp(noise(0.8), 300, 5000) * env(round(SR * .8), .005, .2) + modal(0.8, [520, 830, 1300], [0.08, 0.05, 0.03], [0.3, 0.2, 0.1]) * (R.random(round(SR * .8)) > 0.6), 0.7)
save("wring", bp(noise(1.0), 400, 3000) * adsr(round(SR * 1.0), .1, .3) * (0.6 + 0.4 * (R.random(int(SR)) > 0.95)) * 0.5 + bp(noise(1.0), 2000, 6000) * env(int(SR), .3, .4) * 0.2, 0.5)

# ---------------------------------------------------------------- electricity / lights
save("power_down", place(3.0, [(0, modal(0.6, [70, 140], [0.15, 0.08], [1, 0.5]) + bp(noise(.6), 200, 3000) * env(round(SR * .6), .001, .05)),
                               (0.0, np.sin(2 * np.pi * np.cumsum(np.linspace(120, 30, round(SR * 2.5))) / SR) * np.linspace(0.6, 0, round(SR * 2.5)))]), 0.9)
save("power_up", place(2.0, [(0, modal(0.4, [80, 160], [0.1, 0.05], [1, 0.4])), (0.2, np.sin(2 * np.pi * np.cumsum(np.linspace(40, 120, round(SR * 1.5))) / SR) * np.linspace(0, 0.4, round(SR * 1.5)))]), 0.7)
save("light_switch", modal(0.08, [1800, 3300, 600], [0.006, 0.004, 0.01], [1, 0.5, 0.3]), 0.5)
save("breaker_flip", modal(0.3, [700, 1600, 3100], [0.03, 0.015, 0.008], [1, 0.6, 0.3]) + lp(noise(.3), 1000) * env(round(SR * .3), .001, .02), 0.8)
def buzz(d):
    t = T(d); x = signal.square(2 * np.pi * 120 * t) * 0.3 + np.sin(2 * np.pi * 240 * t) * 0.3
    am = (R.random(len(t)) > 0.002).astype(float); am = lp(am, 30)
    return bp(x, 100, 4000) * am
save("light_buzz", fade(buzz(1.4)), 0.4)
def hum(d, f=120):
    t = T(d)
    x = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 2, 3, 4)) + bp(noise(d), 2000, 6000) * 0.05
    return loopable(x * (1 + 0.05 * np.sin(2 * np.pi * 0.3 * t)))
save("fluorescent_hum", hum(4.0, 120), 0.3)
def fridge(d=6.0):
    t = T(d); x = np.sin(2 * np.pi * 50 * t) + 0.5 * np.sin(2 * np.pi * 100 * t + 1) + lp(noise(d), 300) * 0.5
    return loopable(x * (0.9 + 0.1 * np.sin(2 * np.pi * 0.17 * t)))
save("fridge_hum", fridge(), 0.3)

# ---------------------------------------------------------------- ambiences (long loops)
def amb_apartment(d=24.0):
    x = lp(noise(d), 180) * 0.6 + bp(noise(d), 200, 600) * 0.12
    t = T(d)
    car = np.zeros_like(t)
    for c0 in (3.0, 14.0):
        w = np.exp(-((t - c0 - 2) ** 2) / 2.5)
        car += bp(noise(d), 100, 900) * w * 0.6
    return loopable(x + car, 1.0)
save("amb_apartment", amb_apartment(), 0.35)
def amb_office(d=20.0):
    t = T(d)
    x = lp(noise(d), 250) * 0.5 + hum(d + 0.3, 120)[:len(t)] * 0.2
    return loopable(x, 1.0)
save("amb_office", amb_office(), 0.3)
save("amb_tension", loopable(lp(noise(16), 90) + np.sin(2 * np.pi * 43 * T(16)) * 0.4 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.07 * T(16))), 1.0), 0.4)

# ---------------------------------------------------------------- horror
def scratch(d=1.6, seed=3):
    r = np.random.default_rng(seed); t = T(d)
    strokes = np.zeros_like(t)
    for s0 in np.arange(0.05, d - 0.3, 0.35):
        n = round(0.25 * SR); i = round(s0 * SR)
        seg = bp(r.standard_normal(n), 1200, 7000) * np.hanning(n) * (0.6 + 0.4 * r.random())
        strokes[i:i + n] += seg[:len(strokes) - i]
    return lp(strokes, 3500)
save("wall_scratch", scratch(), 0.7)
save("wet_slap", place(0.8, [(0, bp(noise(.3), 300, 3000) * env(round(SR * .3), .001, .04) + modal(0.3, [150, 300], [0.03, 0.02], [0.6, 0.3])),
                               (0.12, bp(noise(.5), 1500, 6000) * env(round(SR * .5), .01, .15) * 0.2)]), 0.8)
def press():
    d = 3.0; t = T(d); x = np.zeros_like(t)
    for k, t0 in enumerate([0.1, 0.9, 1.5, 2.2]):
        x += at(creak(0.5, 70 + k * 10, 90 + k * 10, 20 + k) * 0.6, t0, len(t))
        x += at(modal(0.4, [60, 120], [0.08, 0.05], [0.8, 0.4]), t0, len(t))
    return lp(x, 1800)
save("wall_press", press(), 0.8)
save("sting_soft", lp(noise(3.0), 120) * adsr(round(SR * 3), 0.6, 2.0) + np.sin(2 * np.pi * 55 * T(3.0)) * adsr(round(SR * 3), .8, 2.0) * 0.5, 0.6)
def sting_entity():
    d = 2.5; t = T(d)
    cl = sum(np.sin(2 * np.pi * f * t + R.random() * 6) for f in (311, 330, 347, 466)) * np.exp(-t / 0.9)
    lo = np.sin(2 * np.pi * 41 * t) * np.exp(-t / 1.4)
    return bp(cl, 150, 3000) * 0.5 + lo + bp(noise(d), 2000, 8000) * np.exp(-t / 0.2) * 0.3
save("sting_entity", sting_entity(), 0.85)
save("ceiling_creak", creak(1.8, 90, 120, 31) * 0.6 + modal(1.8, [70, 140], [0.2, 0.1], [0.4, 0.2]), 0.7)
def crawl(d=2.2):
    ev = []
    for i, t0 in enumerate(np.arange(0, d - 0.2, 0.19)):
        ev.append((t0, modal(0.18, [90 + (i % 3) * 20, 210], [0.03, 0.015], [0.7, 0.3]) + bp(noise(.18), 1000, 5000) * env(round(SR * .18), .001, .02) * 0.4))
    return place(d, ev) + scratch(d, 9) * 0.3
save("ceiling_crawl", crawl(), 0.8)
save("upstairs_steps", lp(place(3.0, [(i * 0.55, step("concrete", 90 + i)) for i in range(5)]), 500), 0.5)
save("pipe_knock", place(1.5, [(0, modal(0.4, [420, 980, 1700], [0.08, 0.04, 0.02], [1, .5, .3])), (0.35, modal(0.4, [410, 960], [0.08, 0.04], [.7, .4])), (0.9, modal(0.3, [430, 990], [0.06, 0.03], [.4, .2]))]), 0.6)
save("wall_knock", place(1.2, [(0, modal(0.3, [120, 260], [0.05, 0.03], [1, .5])), (0.45, modal(0.3, [118, 255], [0.05, 0.03], [1, .5]))]), 0.8)
def breath(d=2.6):
    t = T(d); x = bp(noise(d), 300, 2500)
    e = np.clip(np.sin(2 * np.pi * t / 2.6 * 1.0), 0, 1) ** 1.5 + 0.6 * np.clip(-np.sin(2 * np.pi * t / 2.6), 0, 1) ** 2
    return fade(x * e)
save("breath_close", breath(), 0.5)
save("cassette_click", modal(0.15, [900, 2300, 4100], [0.02, 0.01, 0.005], [1, 0.6, 0.3]), 0.7)
save("tape_hiss", fade(hp(noise(4.0), 2500) * 0.4 + np.sin(2 * np.pi * 60 * T(4.0)) * 0.1 + bp(noise(4.0), 300, 900) * (np.sin(2 * np.pi * 0.8 * T(4.0)) > 0.7) * 0.2, 0.2, 0.5), 0.45)
save("phone_beep", beep(1400, 0.08, 2, 0.08), 0.4)
save("phone_ring", place(2.0, [(0, beep(950, 0.4) * 0.6 + beep(1150, 0.4) * 0.4), (0.8, beep(950, 0.4) * 0.6 + beep(1150, 0.4) * 0.4)]), 0.5)
# recordings: what the recorder hears (differs from the room)
def whisper(d, seed):
    r = np.random.default_rng(seed); t = T(d); x = np.zeros_like(t)
    for s0 in np.arange(0.2, d - 0.4, 0.42):
        n = int(r.uniform(0.18, 0.35) * SR); i = round(s0 * SR)
        f1, f2 = r.uniform(500, 900), r.uniform(1200, 2600)
        seg = (bp(r.standard_normal(n), f1 - 120, f1 + 120) + bp(r.standard_normal(n), f2 - 200, f2 + 200) * 0.7) * np.hanning(n)
        x[i:i + n] += seg[:len(x) - i]
    return x
def roomtone(d):
    return lp(noise(d), 400) * 0.25 + hp(noise(d), 4000) * 0.08
gk = place(6.0, [(1.2, modal(0.3, [1800, 3400, 5200], [0.03, 0.015, 0.008], [1, .6, .3])), (1.65, modal(0.3, [1750, 3300], [0.03, 0.015], [1, .5])),
                 (2.1, modal(0.3, [1820, 3500], [0.03, 0.015], [1, .5]))])
save("rec_glass_knock", roomtone(6.0) + gk * 0.8 + at(whisper(2.5, 4), 3.0, round(6 * SR)) * 0.6, 0.7)
save("rec_wall_scratch", roomtone(6.0) + at(scratch(3.0, 12), 1.5, round(6 * SR)) * 0.6, 0.7)
save("rec_roomtone", roomtone(5.0), 0.3)
print("audio files:", len([f for f in os.listdir(OUT) if f.endswith(".wav")]))
