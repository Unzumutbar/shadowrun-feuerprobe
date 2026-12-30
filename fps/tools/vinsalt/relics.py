"""What lies in Nonica's cabinet, as far as it is painted: the fire of an opal,
the feathers on a mask, gold thread on blue leather, scrolls of copper. Drawn by
hand after the memories in fps/easteregg, nothing in here is a photograph.
pictures.py puts all of it on its sheet."""
import math

import cv2
import numpy as np
from PIL import Image

from pictures import INK, Sheet, TAU, leaf, noise, on, parchment, smooth, spiral, star, vine

GOLD, GOLDL, GOLDD = (206, 160, 76), (240, 206, 128), (122, 84, 34)
COPPER, COPPERL, COPPERD = (214, 134, 92), (250, 196, 152), (58, 34, 30)
RED, REDD, REDL = (166, 36, 34), (98, 16, 20), (198, 66, 54)


def shaded(im, k):
    a = np.asarray(im).astype(np.float32)
    a[..., :3] = np.clip(a[..., :3] * k[..., None], 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def opal():
    """Embers in the upper left, a cold sky in the lower right."""
    w, h = 200, 260
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    n = [noise(w, h, [(3, 1), (7, 0.7), (18, 0.4)], 300 + i) for i in range(4)]
    a = np.dstack([np.full((h, w), c, np.float32) for c in (214, 140, 118)])
    mix = lambda a, c, k: a + (np.array(c, np.float32) - a) * np.clip(k, 0, 1)[..., None]
    fire = np.clip(1.5 - np.hypot(u - 0.34, (v - 0.32) * 1.2) * 4.6 + (n[0] - 0.5) * 1.9, 0, 1)
    cold = np.clip(1.5 - np.hypot(u - 0.66, (v - 0.60) * 1.15) * 4.4 + (n[1] - 0.5) * 1.9, 0, 1)
    a = mix(a, (232, 116, 30), fire)
    a = mix(a, (252, 196, 62), np.clip(fire * 2.2 - 1.2 + (n[2] - 0.5), 0, 1))
    a = mix(a, (118, 112, 206), cold)
    a = mix(a, (176, 214, 236), np.clip(cold * 2.3 - 1.3 + (n[3] - 0.5) * 1.4, 0, 1))
    # Flakes that catch the light, each in a colour of its own.
    luck = np.random.default_rng(310)
    s = Sheet(w, h, seed=311)
    tones = [(255, 170, 40), (255, 226, 96), (120, 214, 170), (236, 96, 92), (190, 130, 230), (110, 190, 240)]
    for i in range(130):
        p, q, r = luck.random() * w, luck.random() * h, 3 + luck.random() * 8
        t = luck.random() * TAU
        cool = p / w + q / h > 1.05
        c = tones[int(luck.choice([2, 4, 5, 5, 1] if cool else [0, 0, 1, 3, 2]))]
        s.poly([(p + math.cos(t + k * TAU / 5) * r * (0.5 + luck.random() * 0.6), q + math.sin(t + k * TAU / 5) * r * (0.4 + luck.random() * 0.6)) for k in range(5)], (*c, 84))
    s.line(smooth([(48, 100), (62, 84), (80, 70), (96, 66)], 5), (150, 52, 14, 220), 2.2).line(smooth([(62, 84), (72, 90), (84, 86)], 4), (150, 52, 14, 200), 1.6)
    im = Image.fromarray(np.dstack([np.clip(a, 0, 255), np.full((h, w), 255, np.float32)]).astype(np.uint8), "RGBA")
    im = on(im, s)
    # Round at its edge, one window shines in it.
    r = np.hypot((u - 0.5) * 2, (v - 0.5) * 2)
    glow = np.exp(-(((u - 0.30) / 0.10) ** 2 + ((v - 0.17) / 0.045) ** 2)) * 0.8
    return shaded(im, 1.05 - 0.42 * np.clip(r - 0.55, 0, 1) * 2 + glow)


# ---- The mask of a bird from Maraskan. x and y are metres, 0 is between the eyes.
MASK = (0.105, 0.145, 0.260)


def mask():
    w, h = 320, 396
    at = lambda pts: [((x + MASK[0]) / (2 * MASK[0]) * w, (MASK[1] - y) / MASK[2] * h) for x, y in pts]
    s = Sheet(w, h, seed=320)
    both = lambda pts: [[(k * x, y) for x, y in pts] for k in (-1, 1)]
    # Feathers around the eyes, ragged outside.
    feathers = [(0.006, -0.012), (0.012, 0.016), (0.026, 0.028), (0.050, 0.036), (0.072, 0.052), (0.086, 0.080), (0.0865, 0.062), (0.093, 0.056), (0.088, 0.044), (0.096, 0.036), (0.089, 0.026), (0.097, 0.016), (0.088, 0.008), (0.094, -0.004), (0.083, -0.008),
                (0.086, -0.020), (0.074, -0.017), (0.073, -0.028), (0.062, -0.021), (0.052, -0.028), (0.042, -0.021), (0.026, -0.022)]
    eye = smooth([(0.016, -0.006), (0.024, 0.008), (0.038, 0.015), (0.054, 0.014), (0.066, 0.012), (0.060, -0.004), (0.048, -0.013), (0.032, -0.014)], 6, True)
    for q in both(feathers):
        s.poly(at(q), RED, REDD, 1.2)
        k = 1 if q[1][0] > 0 else -1
        for a, b in (((0.030, 0.021), (0.080, 0.066)), ((0.060, 0.019), (0.088, 0.050)), ((0.066, 0.008), (0.090, 0.032)), ((0.066, 0.002), (0.090, 0.014)), ((0.062, -0.006), (0.087, -0.002)), ((0.052, -0.015), (0.078, -0.018)), ((0.036, -0.017), (0.062, -0.024))):
            s.line(at([(a[0] * k, a[1]), (b[0] * k, b[1])]), REDD, 0.9)
        s.line(at([(x * k, y) for x, y in smooth([(0.012, 0.012), (0.026, 0.024), (0.050, 0.031), (0.070, 0.045)], 5)]), REDL, 1.4)
    for q in both(eye):
        s.poly(at(q), (22, 14, 14), (70, 10, 14), 2.4)
        k = 1 if q[8][0] > 0 else -1
        s.line(at([(x * k, y) for x, y in smooth([(0.022, -0.010), (0.040, -0.0125), (0.058, -0.006)], 5)]), (120, 92, 74), 1.6)
    for x, y, a, b, turn in ((0.024, 0.040, 0.0062, 0.030, 0.06), (0.045, 0.058, 0.0066, 0.031, 0.22), (0.070, 0.086, 0.0092, 0.038, 0.42), (0.071, -0.043, 0.0070, 0.022, 0.30)):
        for k in (-1, 1):
            m = (math.sin(turn) * b / 2 * k, math.cos(turn) * b / 2)
            line, vein = leaf(at([(x * k - m[0], y - m[1])])[0], at([(x * k + m[0], y + m[1])])[0], a / MASK[2] * h, 0.05 * k)
            s.poly(line, RED, REDD, 1.0).line(vein, REDL, 0.8)
    # Seam in the middle, stitches along the edge.
    s.line(at([(0, 0.078), (0, 0.004)]), (150, 124, 100), 1.3)
    rim = smooth([(0.054, 0.112), (0.078, 0.092), (0.091, 0.058), (0.0945, 0.018), (0.089, -0.028), (0.073, -0.064), (0.050, -0.086)], 14)
    for q in both(rim):
        q = at(q)
        for i in range(0, len(q) - 1, 2):
            s.line([q[i], q[i + 1]], (142, 108, 80), 1.2)
    top = at(smooth([(-0.050, 0.104), (-0.030, 0.082), (0, 0.0735), (0.030, 0.082), (0.050, 0.104)], 10))
    for i in range(0, len(top) - 1, 2):
        s.line([top[i], top[i + 1]], (142, 108, 80), 1.2)
    n = noise(w, h, [(5, 1), (24, 0.6), (120, 0.7)], 321)
    ground = np.dstack([np.clip(c * (0.86 + 0.22 * n), 0, 255) for c in (226, 212, 190)] + [np.full((h, w), 255.0)]).astype(np.uint8)
    im = on(Image.fromarray(ground, "RGBA"), s)
    return shaded(im, 0.94 + 0.12 * noise(w, h, [(90, 1), (200, 1)], 322))


# ---- A glove, fingers down. x to the thumb, y up, metres around the wrist.
GLOVE = (0.115, 0.170, 0.345)
FINGERS = [((-0.036, -0.040), (-0.052, -0.118)), ((-0.013, -0.048), (-0.018, -0.160)), ((0.011, -0.047), (0.013, -0.165)), ((0.033, -0.040), (0.040, -0.146))]
THUMB = ((0.044, 0.022), (0.086, -0.068))


def glove():
    w, h = 246, 370
    at = lambda pts: [((x + GLOVE[0]) / (2 * GLOVE[0]) * w, (GLOVE[1] - y) / GLOVE[2] * h) for x, y in pts]
    s = Sheet(w, h, seed=330)
    thread = lambda pts, wide=1.5: s.line(at(pts), GOLDD, wide + 1.1).line(at(pts), GOLD, wide).line([(x - 0.4, y - 0.5) for x, y in at(pts)], (*GOLDL, 170), 0.5)
    # The hem of the cuff and scrolls on both sides of it.
    for y, k in ((0.160, 0.076), (0.153, 0.074)):
        thread(smooth([(-k, y + 0.004), (0, y - 0.002), (k, y + 0.004)], 8), 1.6)
    for k in (-1, 1):
        thread(smooth([(k * 0.066, 0.146), (k * 0.050, 0.126), (k * 0.043, 0.100), (k * 0.030, 0.118), (0, 0.141)], 8), 1.7)
        for x, y, r, t, c in ((0.060, 0.128, 0.011, 1.4, 0.5), (0.049, 0.098, 0.010, 1.3, 2.0), (0.044, 0.070, 0.009, 1.4, 0.2), (0.040, 0.040, 0.010, 1.3, 2.4), (0.041, 0.008, 0.008, 1.3, 0.8), (0.066, 0.142, 0.007, 1.2, 3.0)):
            thread([(k * p, q) for p, q in spiral(x, y, r, t, c, 1, 22)], 1.2)
        thread(smooth([(k * 0.054, 0.118), (k * 0.042, 0.086), (k * 0.038, 0.054), (k * 0.044, 0.020), (k * 0.036, -0.014)], 8), 1.1)
    # A hand that plays with puppets reaches out of the cuff.
    dark, pale = (22, 34, 104), (78, 116, 214)
    knuckles = [(-0.019, 0.112), (-0.007, 0.108), (0.006, 0.108), (0.018, 0.113)]
    tips = [(-0.023, 0.086), (-0.009, 0.078), (0.007, 0.080), (0.022, 0.089)]
    s.poly(at(smooth([(-0.017, 0.147), (-0.024, 0.128), (-0.023, 0.110), (-0.010, 0.104), (0.010, 0.104), (0.023, 0.111), (0.025, 0.128), (0.017, 0.147)], 6, True)), (46, 78, 178), dark, 1.6)
    for a, b in zip(knuckles, tips):
        for c, k in ((dark, 9.4), ((56, 92, 196), 7.0)):
            s.line(at(smooth([(a[0] * 0.8, a[1] + 0.012), a, b], 5)), c, k)
        s.line(at(smooth([(a[0] * 0.8 - 0.001, a[1] + 0.010), (a[0] - 0.001, a[1])], 3)), pale, 1.8)
    s.line(at(smooth([(0.024, 0.128), (0.034, 0.112), (0.032, 0.098)], 5)), dark, 8.4).line(at(smooth([(0.024, 0.128), (0.034, 0.112), (0.032, 0.098)], 5)), (56, 92, 196), 6.0)
    # Threads with knots run from its fingers into those of whoever wears it.
    knot = lambda x, y, r=2.6: s.dot(*at([(x, y)])[0], r + 0.8, GOLDD).dot(*at([(x, y)])[0], r, GOLD).dot(at([(x, y)])[0][0] - 0.6, at([(x, y)])[0][1] - 0.7, r * 0.35, GOLDL)
    across = smooth([(-0.044, -0.022), (-0.024, -0.012), (-0.012, -0.024), (0.001, -0.012), (0.014, -0.024), (0.026, -0.012), (0.042, -0.020)], 7)
    thread(across, 1.4)
    for i, (root, tip) in enumerate(FINGERS):
        a = tips[i]
        mid = (root[0] * 0.9, 0.020 - 0.010 * (i % 2))
        thread(smooth([a, ((a[0] + mid[0]) / 2 * 1.04, (a[1] + mid[1]) / 2), mid, root, ((root[0] + tip[0]) / 2, (root[1] + tip[1]) / 2)], 8), 1.2)
        thread(smooth([a, (a[0] * 0.4 + 0.004 * (i - 1.5), 0.045), (0.001, 0.016)], 7), 0.9)
        for q in (mid, root, (root[0] * 0.55 + tip[0] * 0.45, root[1] * 0.55 + tip[1] * 0.45), (root[0] * 0.25 + tip[0] * 0.75, root[1] * 0.25 + tip[1] * 0.75)):
            knot(*q)
        for t, r in ((0.32, 0.0062), (0.62, 0.0058), (0.88, 0.0046)):
            x, y = root[0] + (tip[0] - root[0]) * t, root[1] + (tip[1] - root[1]) * t
            thread(spiral(x + 0.0028 * (1 if i % 2 else -1), y, r, 1.2, 1.0 + i, 1 if i % 2 else -1, 18), 1.0)
    thread(smooth([(0.030, 0.092), (0.042, 0.050), THUMB[0], ((THUMB[0][0] + THUMB[1][0]) / 2, (THUMB[0][1] + THUMB[1][1]) / 2), (THUMB[1][0] - 0.004, THUMB[1][1] + 0.014)], 8), 1.2)
    for t in (0.22, 0.52, 0.80):
        x, y = THUMB[0][0] + (THUMB[1][0] - THUMB[0][0]) * t, THUMB[0][1] + (THUMB[1][1] - THUMB[0][1]) * t
        knot(x, y)
        thread(spiral(x + 0.003, y + 0.004, 0.0060, 1.2, t * 9, 1, 18), 1.0)
    knot(0.001, 0.016, 3.0)
    # Leather with fine folds across, darker towards its edges.
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    n = noise(w, h, [(4, 1), (11, 0.8), (40, 0.4)], 331)
    fold = 0.5 + 0.5 * np.sin(y * 0.16 + n * 16 + np.abs(x / w - 0.5) * 5)
    k = 0.62 + 0.42 * n + 0.20 * fold * noise(w, h, [(3, 1), (6, 0.6)], 332)
    ground = np.dstack([np.clip(c * k, 0, 255) for c in (30, 62, 168)] + [np.full((h, w), 255.0)]).astype(np.uint8)
    return on(Image.fromarray(ground, "RGBA"), s)


# ---- The metal of the Balestrina
def scrolls(s, x, y, w, h, wide=2.6):
    """Scrolls of copper that fill a panel, the left half mirrors the right one."""
    cu = lambda pts, k=1.0: s.line(pts, COPPERD, wide * k + 1.6).line(pts, COPPER, wide * k).line([(a - 0.5, b - 0.7) for a, b in pts], (*COPPERL, 200), wide * k * 0.32)
    m = (x + w / 2, y + h / 2)
    cu(smooth([(x + w * 0.10, y + h * 0.90), (x + w * 0.34, y + h * 0.66), m, (x + w * 0.66, y + h * 0.34), (x + w * 0.90, y + h * 0.10)], 9), 1.1)
    for k in (-1, 1):
        for a, b, r, t, c in ((0.22, -0.20, 0.17, 1.5, 0.9), (0.30, 0.16, 0.15, 1.4, 2.6), (0.05, 0.27, 0.13, 1.4, 4.0), (0.40, -0.34, 0.09, 1.2, 1.2), (0.07, -0.30, 0.08, 1.2, 5.0)):
            p = spiral(m[0] + a * w * k, m[1] + b * h * k, r * h * 1.15, t, c if k > 0 else c + math.pi, 1, 24)
            cu(p, 0.95)
            s.dot(*p[-1], wide * 0.95, COPPERD).dot(*p[-1], wide * 0.62, COPPERL)
        for a, b, c, d in ((0.12, 0.02, 0.22, 0.10), (0.36, -0.05, 0.46, 0.02), (0.20, 0.34, 0.32, 0.42), (0.16, -0.40, 0.28, -0.44)):
            s.poly(leaf((m[0] + a * w * k, m[1] + b * h * k), (m[0] + c * w * k, m[1] + d * h * k), wide * 1.5, 0.16)[0], COPPER, COPPERD, 0.9)
    return s


def steel(w, h, seed, tone=(112, 116, 126)):
    n = noise(w, h, [(3, 1), (14, 0.6), (90, 0.6)], seed)
    return Image.fromarray(np.dstack([np.clip(c * (0.66 + 0.55 * n), 0, 255) for c in tone] + [np.full((h, w), 255.0)]).astype(np.uint8), "RGBA")


def scrollwork():
    w, h = 220, 150
    s = Sheet(w, h, seed=340)
    s.box(5, 5, w - 10, h - 10, None, COPPERD, 2.4).box(6, 6, w - 12, h - 12, None, COPPER, 1.2)
    return on(steel(w, h, 341), scrolls(s, 6, 6, w - 12, h - 12))


def copper():
    w, h = 96, 64
    s = Sheet(w, h, seed=345)
    s.box(3, 3, w - 6, h - 6, None, COPPERD, 1.6)
    vine(s, [(12, 48), (34, 24), (60, 38), (84, 16)], COPPERD, 1.5, 11, None, 13)
    return on(steel(w, h, 346, (208, 128, 90)), s)


def band():
    """Runs around the vessel with the air."""
    w, h = 240, 40
    s = Sheet(w, h, seed=350)
    s.box(0, 3, w, 2.4, COPPERD).box(0, h - 5.4, w, 2.4, COPPERD)
    for i in range(6):
        x, k = 20 + i * 40, 1 if i % 2 else -1
        s.line(smooth([(x - 20, 20 + 7 * k), (x, 20 - 8 * k), (x + 20, 20 - 7 * k)], 7), COPPERD, 1.8)
        s.line(spiral(x + 2, 20 + 3 * k, 7.5, 1.3, 1.6 * k, k, 20), COPPERD, 1.6)
    return on(steel(w, h, 351, (204, 124, 86)), s)


# ---- The key to the well of wishes. Three of its faces, the others repeat them.
def runes():
    n = 170
    luck = np.random.default_rng(360)
    s = Sheet(n * 3, n, seed=360)
    pale = (196, 206, 210)
    signs = [[(-1, -1), (-1, 1)], [(-1, -1), (0, -0.4), (1, -1), (1, 1)], [(1, -1), (-1, 0), (1, 1)], [(-1, 1), (0, -1), (1, 1)], [(-1, -1), (1, -1), (-1, 1), (1, 1)], [(0, -1), (0, 1), (0, 0), (1, -0.6)], [(-1, -0.2), (0, -1), (1, -0.2), (0, 0.6), (-1, -0.2)]]
    for f in range(3):
        o = f * n
        for i in range(4):
            a, b = (0.27, 0.73)[i % 2] * n + o, (0.27, 0.73)[i // 2] * n
            kx, ky = 1 if i % 2 else -1, 1 if i // 2 else -1
            # Steps that lead down to the middle of the field.
            for j, r in enumerate((31, 25, 19, 13)):
                q = [(a - r, b - r), (a + r, b - r), (a + r, b + r), (a - r, b + r)]
                s.poly(q, [(26, 34, 44), (20, 52, 62), (34, 36, 62), (14, 18, 26)][j], (92, 116, 128), 0.8)
            for j in range(3):
                g = signs[int(luck.integers(len(signs)))]
                p, r = (a + kx * (20 - j * 13), b + ky * (18 if j % 2 else 6) - ky * j * 3), 4.4
                s.line([(p[0] + u * r * 0.8, p[1] + v * r) for u, v in g], pale, 1.7)
        c = (o + n / 2, n / 2)
        if f == 2:
            s.dot(*c, 31, (40, 46, 54), (168, 178, 182), 2.2).dot(*c, 25, None, (108, 130, 138), 1.2)
            s.line(spiral(*c, 15, 0.8, 0.6, 1, 22), pale, 2.4).line([(c[0] - 7, c[1] + 14), (c[0] + 2, c[1] - 14), (c[0] + 10, c[1] - 6), (c[0], c[1] + 1), (c[0] + 13, c[1] + 12)], pale, 2.2)
        else:
            s.box(c[0] - 25, c[1] - 27, 50, 54, (38, 43, 50), (168, 178, 182), 2.4).box(c[0] - 21, c[1] - 23, 42, 46, None, (90, 104, 112), 1.0)
            if f:
                for line in ([(-13, -15), (13, -15)], [(-9, -15), (-3, 0), (-13, 16)], [(9, -15), (-3, 0), (13, 16)], [(-13, 16), (-4, 11), (13, 16)]):
                    s.line([(c[0] + u, c[1] + v) for u, v in line], pale, 2.6)
            else:
                for line in ([(-14, 16), (-14, -13), (-4, -13), (-4, 0), (-14, 0)], [(-4, -2), (4, -2)], [(4, -16), (4, 16)], [(14, -15), (4, 0), (14, 4), (14, 14), (4, 15)]):
                    s.line([(c[0] + u, c[1] + v) for u, v in line], pale, 2.6)
    im = s.done()
    ground = steel(n * 3, n, 361, (48, 54, 62))
    a = np.asarray(on(ground, im)).astype(np.float32)
    # Teal, violet and a little copper wander over the metal like oil over water.
    p, q = noise(n * 3, n, [(5, 1), (11, 0.7)], 362), noise(n * 3, n, [(6, 1), (15, 0.6)], 363)
    for k, c in ((np.clip((p - 0.50) * 5, 0, 1), (40, 170, 190)), (np.clip((q - 0.58) * 6, 0, 1), (160, 70, 200)), (np.clip((0.34 - p) * 6, 0, 1), (196, 120, 70))):
        a[..., :3] += np.array(c, np.float32) * (0.36 * k * (0.35 + a[..., :3].mean(-1) / 255))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


# ---- The holy dagger of Ouo. x to the right, y up from the guard, metres.
OUO = (0.052, 0.244)


def ouo():
    w, h = 150, 352
    at = lambda pts: [((x + OUO[0]) / (2 * OUO[0]) * w, (OUO[1] - y) / OUO[1] * h) for x, y in pts]
    s = Sheet(w, h, seed=370)
    pale, dark, light = (164, 214, 214), (16, 70, 84), (218, 242, 236)
    cut = lambda pts, wide: s.line(at(pts), dark, wide + 2.0).line(at(pts), pale, wide)
    # The heron on the left: it hangs down from its wing, the beak towards the guard.
    for i in range(12):
        t = i / 11
        a, b = (-0.018 - 0.004 * t, 0.176 - 0.085 * t), (-0.012 - 0.030 * math.sin(math.pi * (0.10 + 0.72 * t)), 0.232 - 0.116 * t)
        line, vein = leaf(at([a])[0], at([b])[0], 4.2, 0.10)
        s.poly(line, pale, dark, 1.0).line(vein, (104, 168, 172), 0.8)
    s.poly(at(smooth([(-0.013, 0.150), (-0.026, 0.120), (-0.029, 0.092), (-0.021, 0.080), (-0.012, 0.100), (-0.008, 0.130)], 7, True)), pale, dark, 1.6)
    cut(smooth([(-0.024, 0.088), (-0.012, 0.076), (-0.013, 0.062), (-0.021, 0.054), (-0.018, 0.046)], 7), 4.2)
    s.poly(at([(-0.022, 0.048), (-0.012, 0.047), (-0.015, 0.028)]), light, dark, 1.0).dot(*at([(-0.0175, 0.0475)])[0], 1.0, dark)
    for k in (0, 1):
        cut(smooth([(-0.026 - 0.003 * k, 0.092), (-0.033 - 0.002 * k, 0.068), (-0.030 - 0.004 * k, 0.048)], 6), 1.4)
    for i in range(5):
        y = 0.006 + i * 0.0062
        for k in (-1, 1):
            s.poly(leaf(at([(-0.027, y)])[0], at([(-0.027 + 0.008 * k, y + 0.007)])[0], 2.2, 0.1)[0], pale, dark, 0.8)
    cut([(-0.027, 0.002), (-0.026, 0.040)], 1.2)
    # Two lizards on the right, one above the other.
    for o, k in ((0.126, 1), (0.026, -1)):
        x = 0.024
        put = lambda q: at([(x + a * k, o + b) for a, b in q])
        for limb in ([(0.000, 0.070), (-0.012, 0.074), (-0.015, 0.084)], [(0.004, 0.070), (0.015, 0.066), (0.018, 0.075)], [(0.002, 0.044), (-0.011, 0.041), (-0.015, 0.031)], [(0.006, 0.044), (0.016, 0.043), (0.019, 0.033)]):
            s.line(put(limb), dark, 5.2).line(put(limb), pale, 3.2)
            e = put(limb)[-1]
            for t in (-0.9, 0, 0.9):
                s.line([e, (e[0] + math.sin(t) * 4.4, e[1] + (-4.4 if limb[2][1] > limb[1][1] else 4.4) * math.cos(t))], pale, 1.1)
        spine = smooth([(0.003, 0.094), (0.001, 0.080), (0.002, 0.070), (0.000, 0.058), (0.004, 0.044), (0.009, 0.030), (0.006, 0.014), (-0.005, 0.006), (-0.012, 0.014), (-0.007, 0.021), (-0.002, 0.017)], 6)
        wide = np.interp(np.linspace(0, 1, len(spine)), [0, 0.07, 0.14, 0.20, 0.30, 0.42, 0.55, 0.80, 1.0], [1.4, 4.6, 5.0, 3.2, 6.4, 5.6, 3.0, 1.9, 0.8])
        for c, more in ((dark, 1.5), (pale, 0)):
            for q, r in zip(put(spine), wide):
                s.dot(*q, r + more, c)
            for i in range(len(spine) - 1):
                s.line(put(spine[i:i + 2]), c, float(wide[i] + wide[i + 1]) + 2 * more)
        for j in range(16):
            q = put([spine[10 + j]])[0]
            s.dot(q[0] + 2.6 * math.cos(j * 2.4), q[1], 0.9, dark)
        q = put([(0.0, 0.086), (0.004, 0.086)])
        s.dot(*q[0], 0.9, dark).dot(*q[1], 0.9, dark)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    n = noise(w, h, [(3, 1), (9, 0.7), (60, 0.5)], 371)
    k = 0.74 + 0.40 * n + 0.10 * np.abs(x / w - 0.5)
    g = np.dstack([np.clip(c * k + 26 * (y / h - 0.5) * e, 0, 255) for c, e in ((44, -1), (142, -0.6), (156, -0.4))] + [np.full((h, w), 255.0)]).astype(np.uint8)
    return on(Image.fromarray(g, "RGBA"), s)


def grip():
    """A heron carved into the wood between two windings of cord."""
    w, h = 90, 150
    s = Sheet(w, h, seed=380)
    lit, dark = (178, 122, 66), (54, 30, 16)
    cut = lambda pts, wide: s.line(pts, dark, wide + 2.4).line(pts, lit, wide)
    for i in range(6):
        line, vein = leaf((38 + i * 1.5, 72 + i * 4), (68 - i * 2, 88 + i * 7), 4.0, -0.1)
        s.poly(line, lit, dark, 1.2).line(vein, dark, 0.7)
    s.poly(smooth([(34, 58), (54, 64), (64, 84), (52, 100), (36, 92), (28, 74)], 7, True), lit, dark, 1.8)
    for i in range(4):
        s.line(smooth([(36 + i * 5, 66 + i * 5), (46 + i * 4, 78 + i * 4), (58, 92 + i * 2)], 5), dark, 1.0)
    cut(smooth([(36, 62), (24, 48), (34, 34), (48, 30), (54, 22)], 8), 5.0)
    s.dot(54, 22, 6.2, dark).dot(54, 22, 5.0, lit).dot(55, 21, 1.0, dark).poly([(51, 17), (50, 26), (24, 20)], lit, dark, 1.0)
    cut(smooth([(44, 100), (42, 116), (50, 128)], 5), 2.0)
    cut(smooth([(52, 98), (56, 112), (50, 124)], 5), 2.0)
    s.line(spiral(28, 126, 13, 1.5, 0.4, 1), dark, 4.2).line(spiral(28, 126, 13, 1.5, 0.4, 1), lit, 2.0)
    s.line(spiral(66, 124, 10, 1.4, 2.6, -1), dark, 4.0).line(spiral(66, 124, 10, 1.4, 2.6, -1), lit, 1.8)
    n = noise(w, h, [(5, 1), (30, 0.6)], 381)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    k = 0.62 + 0.46 * n + 0.10 * np.sin(y * 0.9 + n * 9)
    return on(Image.fromarray(np.dstack([np.clip(c * k, 0, 255) for c in (112, 70, 36)] + [np.full((h, w), 255.0)]).astype(np.uint8), "RGBA"), s)


def paper():
    """The ground of a note, large enough to be read."""
    w, h = 560, 330
    s = Sheet(w, h, seed=390)
    for x, y, r in ((470, 262, 26), (486, 276, 20)):
        s.d.ellipse([(x - r) * 4, (y - r) * 4, (x + r) * 4, (y + r) * 4], outline=(150, 108, 60, 44), width=10)
    s.dot(30, 30, 8.5, None, GOLDD, 3.4).dot(30, 30, 7.6, None, GOLD, 2.0)
    im = on(parchment(w, h, 391, (232, 212, 164), 2.6, 0.34), s)
    a = np.array(im)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a[..., 3] = np.minimum(a[..., 3], np.clip((np.hypot(x - 30, y - 30) - 5.4) * 200, 0, 255)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def slip():
    """Plain and light, for the short lines on storey 66. It is stretched between
    its edges, so nothing on it has a shape."""
    w, h = 384, 192
    a = np.asarray(parchment(w, h, 395, (246, 230, 190), 2.2, 0.20)).astype(np.float32)
    x = np.minimum(np.arange(w), w - 1 - np.arange(w))[None, :]
    y = np.minimum(np.arange(h), h - 1 - np.arange(h))[:, None]
    calm = np.clip((np.minimum(x, y) - 8) / 32, 0, 1)[..., None] * 0.72
    a[..., :3] += (np.array((240, 224, 184), np.float32) - a[..., :3]) * calm
    return Image.fromarray(a.astype(np.uint8), "RGBA")


LIST = [("opal", 200, 260, opal), ("mask", 320, 396, mask), ("glove", 246, 370, glove), ("scrollwork", 220, 150, scrollwork), ("copper", 96, 64, copper), ("band", 240, 40, band),
        ("runes", 510, 170, runes), ("ouo", 150, 352, ouo), ("grip", 90, 150, grip)]
