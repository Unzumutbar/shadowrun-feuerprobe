# Faces, brocade and embroidery of the guests who come to the last feast in the yard of
# storey 66. One sheet, fps/model/guests.webp, with its places in guests.json next to
# this file. The people themselves are built in people/feast.cjs.
#
#   python fps/tools/vinsalt/guests.py [--show folder]
#
# They are drawn after the pictures of the player, which stay on their own computer. A
# face lies over the skin as one sees it from the front, in metres from between the eyes:
# x to the right of the viewer, y up. Clothes work as in clothes.py.
from concurrent.futures import ProcessPoolExecutor

from clothes import *  # noqa: F401,F403
import pictures as P

PPM = 400


def mix(a, b, k):
    return tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3))


def soft(im, r):
    """Blurred without a dark seam around whatever is clear."""
    a = np.asarray(im).astype(np.float32)
    w = a[..., 3:] / 255
    rgb, k = cv2.GaussianBlur(a[..., :3] * w, (0, 0), r), cv2.GaussianBlur(w[..., 0], (0, 0), r)
    return Image.fromarray(np.dstack([np.clip(rgb / np.maximum(k, 1e-3)[..., None], 0, 255), k * 255]).astype(np.uint8), "RGBA")


class Face:
    WIDE, HIGH = 0.18, 0.10

    def __init__(self, low=-0.17, ppm=1400, seed=1):
        self.k, self.low = ppm, low
        self.w, self.h = round(self.WIDE * ppm / 2) * 2, round((self.HIGH - low) * ppm / 2) * 2
        self.im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        self.luck = np.random.default_rng(seed)

    def at(self, x, y):
        return self.w / 2 + x * self.k, (self.HIGH - y) * self.k

    def on(self, pts, m=1):
        return [self.at(x * m, y) for x, y in pts]

    def layer(self, draw, blur=0.0, within=None):
        s = Sheet(self.w, self.h)
        draw(s)
        im = s.done()
        if blur:
            im = soft(im, blur * self.k)
        if within:
            m = Sheet(self.w, self.h)
            m.poly(within, (255, 255, 255, 255))
            a = np.array(im)
            a[..., 3] = (a[..., 3].astype(np.float32) * np.asarray(m.done())[..., 3] / 255).astype(np.uint8)
            im = Image.fromarray(a, "RGBA")
        self.im.alpha_composite(im)
        return self

    def done(self):
        """Nothing reaches the sides, there the picture would be drawn out."""
        a = np.array(self.im).astype(np.float32)
        x = np.abs((np.arange(self.w) + 0.5 - self.w / 2) / self.k)
        y = np.minimum(np.arange(self.h) + 0.5, self.h - np.arange(self.h) - 0.5) / self.k
        a[..., 3] *= np.clip((0.0885 - x) / 0.012, 0, 1)[None, :] * np.clip(y / 0.006, 0, 1)[:, None]
        return Image.fromarray(a.astype(np.uint8), "RGBA")


def face(skin, iris=(112, 82, 54), other=None, brow=(44, 32, 28), arch=0.0, heavy=1.0, furrow=0.0, age=0.5, lip=None, full=1.0, smile=0.5, grin=0.0, gap=False, blush=0.25,
         freckles=0, stubble=None, thick=1.0, beard="jaw", lash=1.0, shadow=0.0, slit=False, squint=0.0, blind=0, patch=0, low=-0.17, seed=1, under=None, over=None, soft=0.0,
         tones=None, black=0):
    """skin as in the model. Whatever belongs to one side: 1 is the right of the viewer. soft:
    from 0, a rugged face, to 1, a gentle one with large eyes, full lips and few lines. tones:
    lines, shade and light if the skin below gets its colour in the game. black: an eye that
    is nothing but dark."""
    f, S = Face(low, seed=seed), hexed(skin)[:3]
    W = lambda a, b: a + (b - a) * soft
    r = f.luck.random
    ink, dark, pale = tones or (mix(S, (58, 20, 26), 0.72), mix(S, (110, 44, 40), 0.55), mix(S, (255, 246, 226), 0.55))
    px = f.k
    # ---- Light and shade
    # Cheeks stay round: they only turn away towards the ears, nothing below them falls in.
    def shade(s):
        for m in (-1, 1):
            s.poly(f.on(smooth([(0.080, 0.004), (0.070, -0.024), (0.060, -0.052), (0.047, -0.088), (0.058, -0.086), (0.074, -0.046), (0.086, -0.012)], 6, True), m), (*dark, round(W(74, 40))))
            s.poly(f.on(smooth([(0.0085, 0.010), (0.0135, 0.012), (0.0180, 0.004), (0.0135, -0.012), (0.0138, -0.029), (0.0100, -0.029), (0.0088, -0.010)], 6, True), m), (*dark, round(W(105, 58))))
            s.poly(f.on(smooth([(0.012, 0.0115), (0.030, 0.0165), (0.048, 0.0120), (0.050, 0.0005), (0.030, -0.006), (0.014, -0.004)], 6, True), m), (*dark, round(W(84, 52))))
            s.poly(f.on(smooth([(0.072, 0.020), (0.068, 0.050), (0.054, 0.078), (0.082, 0.080), (0.088, 0.030)], 6, True), m), (*dark, round(W(66, 34))))
        s.poly(f.on(smooth([(-0.016, -0.0845), (0, -0.0868), (0.016, -0.0845), (0.010, -0.0915), (-0.010, -0.0915)], 6, True)), (*dark, round(W(135, 100))))
        s.poly(f.on(smooth([(-0.012, -0.047), (0, -0.050), (0.012, -0.047), (0.008, -0.055), (-0.008, -0.055)], 6, True)), (*dark, round(W(120, 72))))
        s.poly(f.on([(-0.06, -0.118), (0.06, -0.118), (0.05, -0.150), (-0.05, -0.150)]), (*dark, round(W(110, 165))))
    f.layer(shade, 0.0058)
    def light(s):
        s.poly(f.on(smooth([(-0.028, 0.040), (0, 0.036), (0.028, 0.040), (0.024, 0.066), (-0.024, 0.066)], 6, True)), (*pale, 80))
        s.line(f.on([(0, 0.010), (0, -0.028)]), (*pale, round(W(130, 105))), W(0.0050, 0.0040) * px)
        s.dot(*f.at(-0.001, -0.0325), W(0.0045, 0.0036) * px, (*pale, 180))
        s.dot(*f.at(0, -0.102), 0.010 * px, (*pale, 90), ry=0.0065 * px)
        for m in (-1, 1):
            s.dot(*f.at(m * W(0.0400, 0.0380), W(-0.0230, -0.0245)), W(0.0120, 0.0135) * px, (*pale, round(W(62, 84))), ry=W(0.0085, 0.0100) * px)
    f.layer(light, 0.0048)
    if blush:
        rose = tuple(round(W(a, b)) for a, b in zip((206, 70, 62), (224, 98, 90)))
        f.layer(lambda s: [s.dot(*f.at(m * W(0.0425, 0.0405), W(-0.0280, -0.0315)), W(0.0140, 0.0165) * px, (*rose, round(255 * min(1, blush * W(0.85, 0.78)))), ry=W(0.0105, 0.0125) * px) for m in (-1, 1)] + [s.dot(*f.at(0, -0.035), 0.0075 * px, (*rose, round(170 * blush * W(1, 0.7))))], 0.0066)
    shadow = max(shadow, 0.20 * soft)
    if shadow:
        lid = tuple(round(W(a, b)) for a, b in zip((36, 24, 34), (104, 52, 66)))
        f.layer(lambda s: [s.poly(f.on(smooth([(0.013, 0.003), (0.030, W(0.0135, 0.0160)), (0.051, 0.0100), (0.050, -0.001), (0.030, W(-0.0095, -0.0070)), (0.014, -0.005)], 6, True), m), (*lid, round(255 * shadow * W(1, 1.35)))) for m in (-1, 1)], 0.0024)
    if under:
        under(f)
    # ---- Lines of a life
    line = lambda s, pts, a, wide=0.0010, m=1: s.pen(f.on(smooth(pts, 6), m), (*ink, round(255 * min(1, a))), wide * px, 0.3)
    def lines(s):
        for m in (-1, 1):
            line(s, [(W(0.0175, 0.0160), W(-0.0375, -0.0395)), (W(0.0262, 0.0232), W(-0.0500, -0.0490)), (W(0.0335, 0.0290), W(-0.0655, -0.0595) + 0.004 * smile)], (0.24 + 0.40 * age + 0.16 * smile) * W(1, 0.50), (0.0010 + 0.0007 * age) * W(1, 0.8), m)
            line(s, [(W(0.0145, 0.0122), -0.0330), (W(0.0172, 0.0146), -0.0395), (W(0.0125, 0.0108), W(-0.0462, -0.0445))], W(0.68, 0.48), W(0.0011, 0.0009), m)
            line(s, [(0.0180, 0.0075), (0.0305, 0.0118 - 0.004 * squint), (0.0450, 0.0072)], 0.55, 0.0009, m)
            if age > 0.15:
                line(s, [(0.0165, -0.0090 - 0.0014 * soft), (0.0290, -0.0145 - 0.0018 * soft), (0.0425, -0.0110 - 0.0014 * soft)], 0.50 * age * W(1, 0.62), 0.0010, m)
                for j, (a, b) in enumerate((((0.0480, 0.0035), (0.0610, 0.0115)), ((0.0492, -0.0005), (0.0640, 0.0005)), ((0.0480, -0.0045), (0.0605, -0.0105)))):
                    line(s, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 0.0008), b], (0.72 - 0.1 * j) * age * W(1, 0.62), 0.0010 * W(1, 0.85), m)
            if age > 0.55:
                line(s, [(0.0365, -0.0765), (0.0350, -0.0880), (0.0300, -0.0965)], 0.7 * (age - 0.35) * W(1, 0.45), 0.0011 * W(1, 0.8), m)
            if furrow:
                line(s, [(0.0048, 0.0150), (0.0066, 0.0225), (0.0060, 0.0320)], furrow, 0.0016, m)
        for j in range(round(3.4 * age)):
            y = 0.0445 + 0.0092 * j
            line(s, [(-0.034 + 0.004 * j, y + 0.0012), (-0.012, y - 0.0012), (0.010, y + 0.0006), (0.033 - 0.003 * j, y + 0.0022)], 0.52 * age * W(1, 0.50), 0.0011 * W(1, 0.85))
        s.pen(f.on(smooth([(-0.0060, -0.0472), (0, -0.0490), (0.0060, -0.0472)], 6)), (*ink, round(W(180, 120))), 0.0010 * px, 0.3)
        for m in (-1, 1):
            s.dot(*f.at(m * W(0.0078, 0.0068), W(-0.0447, -0.0432)), W(0.0030, 0.0022) * px, (*mix(ink, (20, 6, 10), 0.6), round(W(225, 185))), ry=W(0.0013, 0.0010) * px)
    f.layer(lines)
    # ---- Hair in the face
    if stubble:
        def hairs(s):
            for _ in range(round(2300 * thick)):
                x, y = (r() - 0.5) * 0.150, -0.030 - r() * 0.092
                a = abs(x)
                if a > 0.052 + 0.012 * r():
                    continue # Towards the ears the picture is drawn out.
                chin, lipy = a < 0.052 and y < -0.084 + 0.10 * max(0, a - 0.022), a < 0.034 and -0.0665 < y + 0.10 * max(0, a - 0.010) < -0.0535
                side = a > 0.046 + 0.10 * (y + 0.075) and y < -0.022
                goat = (a < 0.0145 and y < -0.0835) or lipy or (0.028 < a < 0.038 and -0.098 < y < -0.066)
                if not (goat if beard == "goatee" else (chin or lipy or side)) or y < -0.116 - 0.10 * (0.05 - a):
                    continue
                p, l = f.at(x, y), (0.0018 + 0.0022 * r()) * px
                s.line([p, (p[0] + (0.35 * math.copysign(1, x) + 0.5 * (r() - 0.5)) * l, p[1] + l)], (*stubble, 70 + round(110 * r())), 0.0006 * px)
        f.layer(hairs)
    # ---- Eyes
    q, big = (1 - 0.42 * squint) * W(1, 1.01), W(1.05, 1.24)
    top = [(-0.0128, -0.0030), (-0.0070, 0.0030 * q), (0.0010, 0.0053 * q), (0.0085, 0.0036 * q), (0.0140, 0.0002)]
    low_ = [(0.0140, 0.0002), (0.0080, -0.0046 * q), (0.0000, -0.0064 * q), (-0.0075, -0.0056 * q), (-0.0128, -0.0030)]
    for m in (-1, 1):
        if patch == m:
            continue
        eye = lambda pts: [f.at(m * (0.0305 + u * big), v * big + 0.0004) for u, v in pts]
        hole = eye(smooth(top, 7) + smooth(low_, 7))
        tone = (22, 20, 28) if black == m else (other if other and m == 1 else iris)
        def ball(s):
            s.poly(hole, (14, 12, 18) if black == m else (236, 232, 226))
            c = f.at(m * 0.0303, 0.0002)
            if blind == m:
                s.dot(*c, 0.0066 * big * px, (214, 220, 226), (168, 176, 188), 0.0008 * px)
                s.dot(*c, 0.0032 * big * px, (232, 236, 240))
            else:
                s.dot(*c, 0.0068 * big * px, mix(tone, (10, 8, 14), 0.62))
                s.dot(*c, 0.0058 * big * px, tone)
                s.dot(c[0], c[1] + 0.0022 * big * px, 0.0040 * big * px, mix(tone, (255, 250, 220), 0.32), ry=0.0028 * big * px)
                s.dot(*c, (0.0011 if slit else 0.0027) * big * px, (8, 6, 10), ry=(0.0056 if slit else 0.0027) * big * px)
            s.line(eye(smooth([(u, v - 0.0011) for u, v in top], 7)), (30, 16, 22, 110), 0.0026 * px)
            s.dot(c[0] - 0.0020 * big * px, c[1] - 0.0022 * big * px, 0.0014 * W(1, 1.35) * px, (255, 255, 255))
            if soft > 0.5:
                s.dot(c[0] + 0.0024 * px, c[1] + 0.0030 * px, 0.0008 * px, (255, 255, 255, 190))
        f.layer(ball, 0, hole)
        def lids(s):
            n = smooth(top + [(0.0140 + 0.0022 * lash, 0.0002 + 0.0010 * lash)], 7)
            thick_ = (0.6 + 0.6 * lash) * W(1, 1.25)
            limb(s, eye(n[::3]), [0.0004 * px, 0.0009 * px * thick_, 0.0012 * px * thick_, 0.0004 * px], (26, 14, 18))
            s.pen(eye(smooth(low_, 7)), (*ink, round(W(190, 150))), 0.0009 * px * W(1, 0.85), 0.3)
            if lash > 1:
                for u, v, a, b in ((0.0080, 0.0040 * q, 0.0036, 0.0042), (0.0115, 0.0022 * q, 0.0046, 0.0034), (0.0040, 0.0052 * q, 0.0020, 0.0044)):
                    s.line(eye([(u, v), (u + a * 0.6, v + b * 0.8), (u + a, v + b)]), (26, 14, 18), 0.0006 * px)
        f.layer(lids)
    # ---- Brows
    heavy, arch = heavy * W(1, 0.86), arch * W(1, 0.35)
    def brows(s):
        for m in (-1, 1):
            if patch == m:
                continue
            way = smooth([(W(0.0125, 0.0150), W(0.0172, 0.0190) - 0.0035 * furrow), (W(0.0230, 0.0240), W(0.0226, 0.0222) + 0.0015 * arch - 0.0015 * furrow),
                          (0.0365, W(0.0262, 0.0247) + 0.0040 * arch), (0.0475, W(0.0232, 0.0229) + 0.0020 * arch), (0.0545, W(0.0170, 0.0184))], 8)
            limb(s, f.on(way[::4], m), [0.0016 * px * heavy, 0.0026 * px * heavy, 0.0025 * px * heavy, 0.0017 * px * heavy, 0.0003 * px], (*brow, 225))
            for i in range(round(26 * heavy)):
                t = i / (26 * heavy)
                x, y = way[min(len(way) - 1, int(t * (len(way) - 1)))]
                l = (0.0050 + 0.0025 * r()) * (1 - 0.4 * t) * min(1.5, heavy)
                a = 1.15 - 1.05 * t + 0.35 * (r() - 0.5)
                y += (r() - 0.62) * 0.0038 * heavy
                s.line(f.on([(x, y), (x + math.cos(a) * l * 0.6, y + math.sin(a) * l * 0.62), (x + math.cos(a - 0.5) * l, y + math.sin(a - 0.5) * l)], m), mix(brow, (255, 250, 240), 0.16 * r()), 0.0007 * px)
    f.layer(brows)
    # ---- Mouth
    lip = mix(mix(lip or mix(S, (150, 40, 44), 0.55), S, 0.20 * soft), (214, 100, 100), 0.18 * soft)
    full *= W(1.0, 1.22)
    d, w = -0.0722, W(0.0285, 0.0238) + W(0.0035, 0.0040) * smile
    up = 0.0065 * smile
    if grin:
        o = grin
        edge = smooth([(-w - 0.001, d + up + 0.001), (-0.017, d + 0.0020), (0, d + 0.0008), (0.017, d + 0.0020), (w + 0.001, d + up + 0.001)], 7)
        base = smooth([(w + 0.001, d + up + 0.001), (0.020, d - 0.0062 * o), (0, d - 0.0118 * o), (-0.020, d - 0.0062 * o), (-w - 0.001, d + up + 0.001)], 7)
        hole = f.on(edge + base)
        def lips(s):
            s.poly(f.on(smooth([(-w - 0.002, d + up + 0.001), (-0.0125, d + 0.0066), (-0.0035, d + 0.0072), (0, d + 0.0062), (0.0035, d + 0.0072), (0.0125, d + 0.0066), (w + 0.002, d + up + 0.001)], 7) + smooth([(w + 0.002, d + up + 0.001), (0.021, d - 0.0100 * o - 0.002), (0, d - 0.0165 * o - 0.002), (-0.021, d - 0.0100 * o - 0.002), (-w - 0.002, d + up + 0.001)], 7)), lip)
            s.pen(f.on(smooth([(0.013, d - 0.0140 * o - 0.001), (0, d - 0.0152 * o - 0.001), (-0.013, d - 0.0140 * o - 0.001)], 5)), (*mix(lip, (255, 236, 226), 0.5), 200), 0.0015 * px, 0.3)
        f.layer(lips)
        def teeth(s):
            s.poly(hole, (58, 12, 18))
            band_ = [(x, y - 0.0086 * o * (1 - (x / (w + 0.004)) ** 2 * 0.55)) for x, y in edge]
            s.poly(f.on(edge + band_[::-1]), (246, 242, 230))
            for i in range(-4, 5):
                x = (i + (0.5 if i >= 0 else 0.5)) * 0.0056 - 0.0028
                s.line(f.on([(x, d + 0.004), (x, d - 0.0088 * o)]), (150, 126, 120, 150 if i else 220), (0.0003 if i or not gap else 0.0016) * px)
            if gap:
                s.line(f.on([(0, d + 0.0005), (0, d - 0.0080 * o)]), (58, 12, 18), 0.0014 * px)
        f.layer(teeth, 0, hole)
        f.layer(lambda s: s.pen(f.on(edge), (*mix(ink, (30, 6, 12), 0.5), 230), 0.0012 * px, 0.5))
    else:
        mid = smooth([(-w, d + up), (-0.016, d - 0.0002 + up * 0.15), (-0.005, d - 0.0008), (0, d - 0.0002), (0.005, d - 0.0008), (0.016, d - 0.0002 + up * 0.15), (w, d + up)], 7)
        def lips(s):
            s.poly(f.on(mid + smooth([(w, d + up), (0.0135, d + 0.0058 * full), (0.0040, d + 0.0078 * full), (0, d + 0.0064 * full), (-0.0040, d + 0.0078 * full), (-0.0135, d + 0.0058 * full), (-w, d + up)], 7)), mix(lip, (60, 10, 20), 0.18))
            s.poly(f.on(mid + smooth([(w, d + up), (0.0160, d - 0.0066 * full), (0, d - 0.0098 * full), (-0.0160, d - 0.0066 * full), (-w, d + up)], 7)), lip)
            s.pen(f.on(smooth([(0.011, d - 0.0048 * full), (0, d - 0.0060 * full), (-0.011, d - 0.0048 * full)], 5)), (*mix(lip, (255, 236, 226), 0.55), round(W(170, 150))), W(0.0018, 0.0023) * px, 0.3)
        f.layer(lips)
        f.layer(lambda s: s.pen(f.on(mid), (*mix(ink, (30, 6, 12), 0.45), round(W(240, 215))), W(0.0014, 0.0011) * px, 0.7))
    f.layer(lambda s: [line(s, [(w + 0.0005, d + up - 0.001), (w + 0.0030, d + up + 0.0010), (w + 0.0036, d + up + 0.0042)], (0.50 + 0.3 * smile) * W(1, 0.6), 0.0011 * W(1, 0.85), m) for m in (-1, 1)])
    if freckles:
        def dots(s):
            for _ in range(freckles):
                x, y = (r() - 0.5) * 0.116, 0.030 - r() * 0.085
                if abs(abs(x) - 0.0305) < 0.016 and -0.008 < y < 0.012 or (abs(x) < 0.030 and y < -0.052):
                    continue
                s.dot(*f.at(x, y), (0.0006 + 0.0006 * r()) * px, (*mix(S, (140, 62, 30), 0.75), 110 + round(110 * r())))
        f.layer(dots)
    if over:
        over(f)
    return f.done()


# ---- Clothes. x at the neck reads further out than it is, the cloth is drawn on a barrel.
WRAP = 520
INKY = (30, 20, 24)


def top(ground, seed=1, rough=0.15):
    s = Wrap(0.98, 1.56, 0.20, None, seed, WRAP)
    return s, ground if isinstance(ground, Image.Image) else cloth(s.w, s.h, hexed(ground), seed, rough), s.on, lambda p: s.on(p, True)


def away(im, s, pts, back=False, both=True):
    """No cloth inside this line, there the skin shows."""
    m = Sheet(s.w, s.h)
    m.poly(s.on(list(pts) + ([(-x, y) for x, y in pts[::-1]] if both else []), back), (255, 255, 255, 255))
    a = np.array(im)
    a[..., 3] = np.minimum(a[..., 3], 255 - np.asarray(m.done())[..., 3])
    return Image.fromarray(a, "RGBA")


def over(im, draw, w=None, h=None):
    s = Sheet(im.width, im.height)
    draw(s)
    im = im.copy()
    im.alpha_composite(s.done())
    return im


def folds(s, lines, c, wide=2.2, back=False):
    for pts in lines:
        for k in (-1, 1):
            s.pen(s.on(smooth([(k * x, y) for x, y in pts], 6), back), c, wide)


def around(s, y0, y1, c):
    s.box(-2, s.y(y1), s.w + 4, s.y(y0) - s.y(y1), c)


def ribbon(s, pts, c, wide, rim=None, line=1.4, pearls=None, gap=11.0):
    """A strip of cloth with a bright line on both sides."""
    q = smooth(pts, 8)
    s.line(q, INKY, wide + 2)
    s.line(q, c, wide)
    if rim:
        for k in (-1, 1):
            e = []
            for i, p in enumerate(q):
                d = np.array(q[min(len(q) - 1, i + 1)]) - np.array(q[max(0, i - 1)])
                n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) or 1)
                e.append(tuple(np.array(p) + n * k * (wide / 2 - line * 0.9)))
            s.line(e, rim, line)
    if pearls:
        far = gap / 2
        for a, b in zip(q, q[1:]):
            far += math.dist(a, b)
            if far > gap:
                far = 0
                s.dot(*b, max(1.0, wide * 0.17), pearls)
    return q


def ornament(s, pts, c, wide=1.5, size=7.0, gap=17.0):
    """Curls to both sides along a strip."""
    q, far, k = smooth(pts, 10), 0.0, 1
    for a, b in zip(q, q[1:]):
        far += math.dist(a, b)
        if far > gap:
            far, k = 0.0, -k
            w = (np.array(b) - np.array(a)) / (math.dist(a, b) or 1)
            n = np.array([-w[1], w[0]]) * k
            m = np.array(b) + n * size * 0.35
            s.line(spiral(m[0], m[1], size * 0.62, 1.3, math.atan2(-n[1], -n[0]), k), c, wide)
            s.poly(leaf(tuple(np.array(b) + w * size * 0.5), tuple(np.array(b) + w * size * 1.5 - n * size * 0.55), size * 0.20)[0], c)


def strap(s, pts, c, wide, holes=True):
    """Leather with a seam on both sides."""
    q = ribbon(s, pts, c, wide, mix(c, (240, 210, 170), 0.35), 0.8)
    if holes:
        for i in range(4, len(q), 9):
            s.dot(*q[i], 0.9, dim(c, 0.35))
    return q


def button(s, x, y, r, c=(168, 160, 150)):
    p = s.at(x, y)
    s.dot(p[0], p[1] + r * 0.35, r * 1.15, (20, 14, 18, 150))
    s.dot(*p, r, c, mix(c, INKY, 0.7), 0.9)
    s.dot(p[0] - r * 0.3, p[1] - r * 0.35, r * 0.35, mix(c, (255, 255, 255), 0.7))


def sun(s, x, y, r, c, rays=8, edge=None, turn=0.0):
    s.poly(star(x, y, r, rays, 0.42, turn), c, edge, 0.8)
    return s.dot(x, y, r * 0.24, mix(c, (255, 255, 255), 0.6))


def sleeve_of(ground, draw=None, seed=2, w=190, h=330, rough=0.15, hem=0):
    """Its middle runs down the outer side of the arm, from the shoulder to the wrist."""
    im = ground if isinstance(ground, Image.Image) else cloth(w, h, hexed(ground), seed, rough)
    s = Sheet(im.width, im.height, None, seed)
    if draw:
        draw(s, im.width, im.height)
    im = finished(s, im)
    if hem:
        a = np.array(im)
        a[round(im.height * hem):, :, 3] = 0
        im = Image.fromarray(a, "RGBA")
    return im


def creases(s, w, h, c, n=7, a=0.0, b=1.0, wide=2.4, seed=5):
    r = np.random.default_rng(seed).random
    for i in range(n):
        y, x, l = h * (a + (b - a) * (i + 0.5 * r()) / n), w * r(), w * (0.3 + 0.3 * r())
        s.pen([(x - l, y + 6 * r()), (x - l * 0.3, y + 5 + 8 * r()), (x + l * 0.4, y + 3), (x + l, y - 6 * r())], c, wide)


# ---- Nonica Brigonetti
GOLDEN, WINEY, CREAMY, ORANGE = (214, 166, 82), (104, 28, 40), (234, 218, 190), (214, 128, 52)
VEE = [(0.0, 1.250), (0.050, 1.310), (0.100, 1.385), (0.150, 1.455), (0.178, 1.505), (0.185, 1.56)]


def nonica_face():
    def scars(f):
        ways = [[(0.0230, 0.0980), (0.0320, 0.0800), (0.0290, 0.0700), (0.0430, 0.0560), (0.0400, 0.0460), (0.0560, 0.0320), (0.0600, 0.0120)], [(0.0430, 0.0560), (0.0560, 0.0580), (0.0640, 0.0480), (0.0760, 0.0440)], [(0.0290, 0.0700), (0.0180, 0.0620), (0.0150, 0.0510)],
                [(0.0660, -0.0060), (0.0580, -0.0200), (0.0610, -0.0300), (0.0480, -0.0440), (0.0500, -0.0560), (0.0380, -0.0760)], [(0.0610, -0.0300), (0.0720, -0.0420), (0.0700, -0.0560)], [(0.0480, -0.0440), (0.0370, -0.0480), (0.0330, -0.0570)],
                [(0.0420, -0.1180), (0.0300, -0.1300), (0.0330, -0.1440), (0.0180, -0.1660)], [(0.0330, -0.1440), (0.0440, -0.1560), (0.0430, -0.1680)]]
        f.layer(lambda s: [s.line(f.on(w), (196, 160, 214, 190), 0.0060 * f.k) for w in ways], 0.0026)
        f.layer(lambda s: [s.pen(f.on(w), (246, 232, 252), 0.0021 * f.k, 0.0009 * f.k) for w in ways])
    return face("c58c6c", (112, 134, 116), brow=(48, 38, 38), arch=0.8, heavy=0.95, age=0.75, smile=0.85, lip=(164, 74, 66), lash=1.3, shadow=0.16, blush=0.26, soft=0.90, seed=3, over=scars)


def nonica_top():
    s, im, F, B = top("e6d3b2", 3)
    folds(s, [[(0.186, 1.46), (0.13, 1.30), (0.04, 1.13)], [(0.160, 1.42), (0.105, 1.28), (0.02, 1.14)], [(0.195, 1.36), (0.155, 1.23), (0.09, 1.13)], [(0.19, 1.27), (0.17, 1.19), (0.14, 1.13)]], (150, 116, 84, 170))
    folds(s, [[(0.10, 1.48), (0.07, 1.30), (0.08, 1.14)], [(0.17, 1.42), (0.14, 1.28), (0.15, 1.14)]], (150, 116, 84, 130), 2.0, True)
    for k in (-1, 1):
        ribbon(s, F([(k * 0.004, 1.236), (k * 0.055, 1.298), (k * 0.105, 1.372), (k * 0.155, 1.440), (k * 0.186, 1.500)]), CREAMY, 15, GOLDEN, 1.6, ORANGE, 8)
        for a, b, w in (((0.030, 1.150), (0.074, 1.262), 9), ((0.052, 1.150), (0.112, 1.300), 10), ((0.080, 1.160), (0.150, 1.330), 10), ((0.110, 1.165), (0.182, 1.330), 9), ((0.120, 1.330), (0.176, 1.420), 7)):
            plume(s, *F([(k * a[0], a[1]), (k * b[0], b[1])]), w, ORANGE, (140, 72, 30), 0.10 * k, 9)
            s.dot(*s.at(k * (a[0] + 0.86 * (b[0] - a[0])), a[1] + 0.86 * (b[1] - a[1])), w * 0.30, GOLDEN, (140, 72, 30), 0.8)
    around(s, 1.020, 1.142, WINEY)
    for y in (1.026, 1.136):
        s.round(y, (60, 14, 24), 5).round(y, GOLDEN, 2.6)
    vine(s, [(s.w * i / 14, s.y(1.081) + (13 if i % 2 else -13)) for i in range(15)], GOLDEN, 2.2, 15, None, 17)
    return away(finished(s, im), s, VEE)


def nonica_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (150, 116, 84, 170), 8)
        for i, (x, y) in enumerate(((0.36, 0.30), (0.60, 0.36), (0.42, 0.52), (0.66, 0.60), (0.34, 0.70))):
            plume(s, (x * w, y * h), (x * w + (12 if i % 2 else -12), (y - 0.17) * h), 8, ORANGE, (140, 72, 30), 0.1)
        ribbon(s, [(0, h * 0.95), (w, h * 0.95)], CREAMY, 18, GOLDEN, 1.8, ORANGE, 9)
    return sleeve_of("e6d3b2", draw)


def nonica_drop():
    """The wide end of a sleeve, its hem at the bottom."""
    def draw(s, w, h):
        for i in range(9):
            s.pen([(w * (0.06 + 0.11 * i), 0), (w * (0.05 + 0.11 * i), h * 0.5), (w * (0.07 + 0.11 * i), h * 0.86)], (150, 116, 84, 150), 2.4)
        for i in range(7):
            plume(s, (w * (0.07 + 0.145 * i), h * 0.80), (w * (0.10 + 0.145 * i), h * (0.34 + 0.08 * (i % 2))), 8, ORANGE, (140, 72, 30), 0.1)
        ribbon(s, [(0, h * 0.92), (w, h * 0.92)], CREAMY, 20, GOLDEN, 2.0, ORANGE, 10)
    return sleeve_of("e6d3b2", draw, 4, 260, 170)


def nonica_shawl():
    def draw(s, w, h):
        for x in (16, w - 16):
            s.line([(x, 0), (x, h)], (60, 14, 24), 17)
            s.line([(x, 0), (x, h)], GOLDEN, 14)
            s.line([(x, 0), (x, h)], (126, 40, 46), 10)
            for i in range(round(h / 13)):
                s.dot(x, 6 + i * 13, 2.6, GOLDEN)
        vine(s, [(w / 2 + (w * 0.17 if i % 2 else -w * 0.17), h * i / 9) for i in range(10)], GOLDEN, 2.2, 17, None, 19)
        for i in range(6):
            flower(s, w * (0.28 if i % 2 else 0.72), h * (0.5 + i) / 6, 11, 6, (232, 186, 104), (150, 60, 40), (80, 24, 26))
    return finished(*(lambda s, g: (draw(s, s.w, s.h), (s, g))[1])(Sheet(170, 560, None, 5), cloth(170, 560, (116, 30, 44), 7, 0.2)))


# ---- Belzora
MOON, NAVY, PURPLE = (206, 212, 230), (30, 44, 84), (92, 62, 128)


def belzora_face():
    def dots(f):
        f.layer(lambda s: [s.dot(*f.at(m * x, y), 0.0010 * f.k, (70, 36, 34, 220)) for m in (-1, 1) for x, y in ((0.0165, -0.0535), (0.0215, -0.0505), (0.0180, -0.0590), (0.0245, -0.0570), (0.0225, -0.0635))])
    return face("d6a283", (238, 178, 40), slit=True, brow=(158, 136, 108), arch=0.3, heavy=0.85, age=0.72, smile=0.72, lip=(188, 98, 88), lash=1.5, shadow=0.34, blush=0.30, soft=0.92, seed=8, over=dots)


def belzora_top():
    s, im, F, B = top("1f2d57", 5)
    im = damask(im, (46, 62, 108), 46, 3, 0.8, 1.2)
    s.poly(F([(-0.050, 0.97), (-0.062, 1.20), (-0.115, 1.56), (0.115, 1.56), (0.062, 1.20), (0.050, 0.97)]), (88, 58, 122))
    folds(s, [[(0.014, 1.42), (0.012, 1.2), (0.010, 0.98)], [(0.036, 1.42), (0.034, 1.2), (0.030, 0.98)]], (58, 34, 88, 200), 2.2)
    for y in np.linspace(1.03, 1.40, 7):
        button(s, 0, y, 3.4, (198, 204, 218))
    for k in (-1, 1):
        q = ribbon(s, F([(k * 0.056, 0.98), (k * 0.068, 1.20), (k * 0.128, 1.48), (k * 0.140, 1.56)]), PURPLE, 17, MOON, 1.8)
        ornament(s, q[::4], MOON, 1.5, 8, 17)
        vine(s, F([(k * 0.105, 1.00), (k * 0.125, 1.10), (k * 0.110, 1.20), (k * 0.150, 1.30), (k * 0.185, 1.38)]), MOON, 1.8, 13, None, 16)
        vine(s, B([(k * 0.02, 1.00), (k * 0.060, 1.10), (k * 0.030, 1.20), (k * 0.090, 1.32)]), MOON, 1.8, 13, None, 16)
    return away(finished(s, im), s, [(0.0, 1.430), (0.060, 1.470), (0.130, 1.56)])


def belzora_collar():
    w, h = 620, 150
    s = Sheet(w, h, None, 4)
    s.line([(0, h - 11), (w, h - 11)], INKY, 24)
    s.line([(0, h - 11), (w, h - 11)], PURPLE, 21)
    for y in (h - 2, h - 21):
        s.line([(0, y), (w, y)], MOON, 2.4)
    for i in range(round(w / 15)):
        s.dot(8 + i * 15, h - 11, 2.6, MOON)
    for i in range(12):
        x = w * (i + 0.5) / 12
        for k in (-1, 1):
            s.line(smooth([(x, h - 26), (x + k * 11, h * 0.52), (x + k * 5, h * 0.30), (x, h * 0.14)], 7), MOON, 1.7)
            s.line(spiral(x + k * 12, h * 0.62, 8, 1.4, 0.5, k), MOON, 1.6)
        s.poly(leaf((x, h * 0.62), (x, h * 0.24), 4)[0], MOON)
    return finished(s, damask(cloth(w, h, (27, 39, 78), 6, 0.16), (44, 60, 104), 46, 2, 0.7, 1.2))


def belzora_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (14, 20, 44, 200), 8)
        vine(s, [(w * 0.5 + (16 if i % 2 else -16), h * (0.06 + 0.13 * i)) for i in range(7)], MOON, 1.7, 13, None, 17)
    return sleeve_of("1f2d57", draw, 3)


def belzora_drop():
    def draw(s, w, h):
        for i in range(8):
            s.pen([(w * (0.06 + 0.12 * i), 0), (w * (0.05 + 0.12 * i), h * 0.5), (w * (0.07 + 0.12 * i), h * 0.7)], (14, 20, 44, 190), 2.4)
        y = h * 0.80
        s.line([(0, y), (w, y)], INKY, 50)
        s.line([(0, y), (w, y)], PURPLE, 47)
        for dy in (-22, 22):
            s.line([(0, y + dy), (w, y + dy)], MOON, 2.6)
        for i in range(8):
            scroll(s, w * (0.03 + 0.125 * i), y + 4, 9, 1, MOON, 1.6)
    return sleeve_of("1f2d57", draw, 4, 260, 170)


# ---- Matteo
def matteo_face():
    def scar(f):
        f.layer(lambda s: s.line(f.on([(-0.0235, -0.0175), (-0.008, -0.0070), (0.006, -0.0085), (0.0205, -0.0140)]), (236, 150, 136, 170), 0.0026 * f.k), 0.0008)
        f.layer(lambda s: s.pen(f.on(smooth([(-0.0235, -0.0175), (-0.008, -0.0070), (0.006, -0.0085), (0.0205, -0.0140)], 5)), (150, 66, 58), 0.0013 * f.k, 0.4))
    return face("dba27e", (58, 122, 182), brow=(78, 48, 30), heavy=1.35, age=0.05, smile=0.30, lip=(196, 112, 96), full=1.05, freckles=90, blush=0.22, soft=0.18, seed=12, over=scar)


def matteo_top():
    s, im, F, B = top("222f55", 7)
    im = damask(im, (38, 50, 86), 52, 6, 0.8, 1.3)
    red, tin = (130, 34, 46), (176, 176, 182)
    for k in (-1, 1):
        s.line(F([(k * 0.017, 0.98), (k * 0.017, 1.40), (k * 0.050, 1.50)]), red, 3.6)
        s.line(F(smooth([(k * 0.075, 0.98), (k * 0.070, 1.15), (k * 0.110, 1.30), (k * 0.180, 1.42)], 7)), red, 3.2)
        s.line(F(smooth([(k * 0.081, 0.98), (k * 0.076, 1.15), (k * 0.116, 1.30), (k * 0.186, 1.42)], 7)), MOON, 1.3)
        vine(s, F([(k * 0.040, 1.00), (k * 0.052, 1.10), (k * 0.036, 1.20), (k * 0.060, 1.30), (k * 0.052, 1.39)]), MOON, 1.9, 14, None, 15)
        vine(s, F([(k * 0.105, 1.00), (k * 0.135, 1.10), (k * 0.130, 1.22), (k * 0.170, 1.32)]), MOON, 1.8, 14, None, 16)
        for x in (0.05, 0.125):
            vine(s, B([(k * x, 1.00), (k * (x + 0.02), 1.12), (k * (x - 0.01), 1.24), (k * (x + 0.015), 1.38)]), MOON, 1.7, 13, None, 17)
        s.line(B([(k * 0.004, 0.98), (k * 0.004, 1.50)]), red, 2)
    for y in np.linspace(1.03, 1.385, 9):
        button(s, 0, y, 3.8, tin)
    s.poly(F([(0, 1.375), (0.068, 1.49), (0.10, 1.56), (-0.10, 1.56), (-0.068, 1.49)]), (238, 230, 212))
    for k in (-1, 1):
        s.pen(F([(k * 0.012, 1.40), (k * 0.045, 1.46), (k * 0.070, 1.53)]), (176, 160, 138), 2.4)
    return away(finished(s, im), s, [(0.0, 1.418), (0.034, 1.470), (0.075, 1.56)])


def matteo_sleeve():
    def draw(s, w, h):
        # Slashes with the shirt in them, a guard of leather, lace at the end.
        for i in range(9):
            x = w * (i + 0.5) / 9
            s.poly(leaf((x, h * 0.03), (x, h * 0.40), w * 0.034)[0], (240, 232, 214), INKY, 1.2)
            s.pen([(x - 2, h * 0.10), (x, h * 0.22), (x - 1, h * 0.35)], (182, 166, 144), 1.8)
            s.line([(x + w / 18, h * 0.01), (x + w / 18, h * 0.42)], MOON, 1.3)
        s.line([(0, h * 0.43), (w, h * 0.43)], (130, 34, 46), 5)
        vine(s, [(w * 0.5 + (14 if i % 2 else -14), h * (0.45 + 0.06 * i)) for i in range(4)], MOON, 1.6, 11, None, 14)
        s.box(0, h * 0.62, w, h * 0.27, (92, 58, 38))
        for y in (0.63, 0.88):
            s.line([(0, h * y), (w, h * y)], (150, 104, 70), 3)
        for y in (0.68, 0.755, 0.83):
            s.line([(0, h * y), (w, h * y)], (58, 34, 24), 6)
            s.box(w * 0.47, h * y - 6, 13, 12, (176, 176, 182), INKY, 1)
        s.box(0, h * 0.895, w, h * 0.11, (242, 236, 222))
        for i in range(24):
            s.pen([(w * i / 24, h * 0.90), (w * i / 24 + 2, h)], (184, 172, 154), 1.8)
    return sleeve_of("222f55", draw, 8)


# ---- Alrik
def alrik_face():
    return face("bd8869", (116, 122, 94), brow=(40, 30, 28), heavy=1.5, furrow=0.95, age=0.42, smile=0.02, lip=(156, 92, 78), stubble=(40, 30, 28), thick=1.15, squint=0.32, blush=0.12, shadow=0.12, seed=21)


def alrik_top():
    s, im, F, B = top("8d8170", 9, 0.22)
    r = s.luck.random
    for _ in range(900):
        x, y, l = r() * s.w, r() * s.h, 3 + 5 * r()
        s.line([(x, y), (x + l, y)] if r() < 0.5 else [(x, y), (x, y + l)], (112, 100, 84, 120) if r() < 0.5 else (160, 148, 128, 90), 0.8)
    folds(s, [[(0.15, 1.36), (0.10, 1.22), (0.12, 1.02)], [(0.08, 1.34), (0.05, 1.20), (0.06, 1.02)], [(0.02, 1.30), (0.025, 1.18), (0.015, 1.02)]], (70, 60, 50, 170))
    folds(s, [[(0.12, 1.40), (0.08, 1.2), (0.10, 1.0)], [(0.04, 1.40), (0.03, 1.2), (0.04, 1.0)]], (70, 60, 50, 150), 2.2, True)
    s.line(F([(0.010, 1.50), (0.012, 1.26)]), (66, 48, 36), 3)
    return finished(s, im)


BRONZE = (188, 134, 74)


def alrik_mantle():
    w, h = 640, 150
    s = Sheet(w, h, None, 4)
    for i in range(26):
        x = w * (i + 0.5) / 26
        s.pen([(x, 0), (x + 5, h * 0.4), (x - 3, h * 0.75)], (22, 22, 28, 170), 3)
    s.line([(0, h - 17), (w, h - 17)], INKY, 34)
    s.line([(0, h - 17), (w, h - 17)], (58, 42, 34), 31)
    for y in (h - 3, h - 31):
        s.line([(0, y), (w, y)], BRONZE, 2.6)
    for i in range(round(w / 27)):
        x = 14 + i * 27
        s.line([(x - 13, h - 10), (x - 5, h - 24), (x + 4, h - 10), (x + 13, h - 24)], BRONZE, 2.2)
        s.dot(x - 5, h - 14, 2.0, BRONZE)
    return finished(s, cloth(w, h, (54, 54, 62), 6, 0.24))


def alrik_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (70, 60, 50, 190), 6, 0.05, 0.56)
        s.box(0, h * 0.57, w, h * 0.35, (74, 48, 34))
        for y in (0.575, 0.665, 0.83, 0.915):
            s.line([(0, h * y), (w, h * y)], (150, 104, 66), 3)
        for i in range(7):
            x = w * (i + 0.5) / 7
            s.poly([(x, h * 0.685), (x + 11, h * 0.747), (x, h * 0.81), (x - 11, h * 0.747)], None or (98, 66, 46), BRONZE, 1.6)
            s.dot(x, h * 0.747, 2.4, BRONZE)
            s.line([(x + w / 14 - 7, h * 0.60), (x + w / 14, h * 0.645), (x + w / 14 + 7, h * 0.60)], BRONZE, 1.5)
        s.box(0, h * 0.925, w, h * 0.075, (120, 108, 92))
    return sleeve_of("8d8170", draw, 8, rough=0.22)


# ---- Valjeri
def valjeri_face():
    return face("d0a080", (112, 128, 98), brow=(52, 38, 34), arch=0.4, heavy=1.0, age=0.48, smile=0.82, lip=(178, 88, 80), lash=1.3, blush=0.34, shadow=0.10, soft=1.0, seed=31)


def wheat(s, x, y, h, lean=0.0, c=(216, 172, 88), n=7):
    top_ = (x + lean * h, y - h)
    s.line(smooth([(x, y), (x + lean * h * 0.3, y - h * 0.5), top_], 6), c, 1.8)
    for i in range(n):
        t = 0.48 + 0.50 * i / (n - 1)
        px, py = x + lean * h * t * t, y - h * t
        for k in (-1, 1):
            s.poly(leaf((px, py), (px + k * h * 0.10, py - h * 0.10), h * 0.032)[0], c)
            s.line([(px + k * h * 0.10, py - h * 0.10), (px + k * h * 0.15, py - h * 0.20)], c, 0.8)
    return s


def valjeri_top():
    s, im, F, B = top("1d4a38", 9)
    im = damask(im, (32, 74, 56), 46, 3, 0.7, 1.2)
    gold = (214, 172, 88)
    folds(s, [[(0.13, 1.30), (0.09, 1.18), (0.10, 1.06)], [(0.18, 1.30), (0.15, 1.18), (0.15, 1.06)]], (10, 30, 24, 190))
    for k in (-1, 1):
        for back in (False, True):
            q = ribbon(s, s.on([(k * 0.062, 0.98), (k * 0.070, 1.18), (k * 0.104, 1.34), (k * 0.150, 1.46), (k * 0.176, 1.54)], back), (26, 66, 50), 20, gold, 2.2)
            ornament(s, q[::4], gold, 1.6, 8, 15)
        for x0, y0, x1, y1 in ((0.012, 1.13, 0.040, 1.20), (0.012, 1.20, 0.044, 1.27), (0.012, 1.26, 0.050, 1.33)):
            vine(s, F([(k * x0, y0), (k * (x0 + x1) * 0.5, y0 + 0.02), (k * x1, y1)]), gold, 1.6, 9, None, 10)
        flower(s, *s.at(k * 0.040, 1.17), 8, 6, (236, 226, 196), gold)
        flower(s, *s.at(k * 0.030, 1.30), 7, 6, (236, 226, 196), gold)
    wheat(s, *s.at(0, 1.10), 128, 0.0, gold, 7)
    return finished(s, im)


def valjeri_collar():
    w, h = 330, 84
    gold = (214, 172, 88)
    s = Sheet(w, h, None, 3)
    for y in (3, h - 4):
        s.line([(0, y), (w, y)], gold, 4)
    for i in range(12):
        x = w * (i + 0.5) / 12
        for k in (-1, 1):
            s.poly(leaf((x, h * 0.80), (x + k * 11, h * 0.34), 5, 0.12 * k)[0], gold)
        s.poly(leaf((x, h * 0.84), (x, h * 0.18), 5)[0], (238, 206, 130))
    return finished(s, cloth(w, h, (24, 62, 47), 6, 0.16))


def valjeri_cameo():
    s = Sheet(150, 190, (58, 96, 84), 3)
    w, k = (244, 238, 224), (52, 44, 46)
    # A stork on one leg between reeds.
    for x, h, l in ((30, 90, 0.1), (118, 100, -0.12), (108, 70, 0.1)):
        s.line(smooth([(x, 176), (x + l * h * 0.4, 176 - h * 0.6), (x + l * h, 176 - h)], 5), (176, 190, 140), 2.4)
    s.line([(76, 116), (74, 148), (77, 172)], (206, 96, 60), 3.4).line([(82, 116), (92, 136), (80, 146)], (206, 96, 60), 3.2)
    s.poly(smooth([(52, 88), (72, 72), (100, 84), (116, 112), (92, 120), (66, 116)], 6, True), w, k, 1.2)
    s.poly(smooth([(84, 92), (112, 98), (130, 124), (104, 118), (88, 108)], 5, True), k)
    limb(s, [(66, 86), (54, 66), (66, 48), (60, 32)], [9, 6, 5, 6], w, k, 1.2)
    s.dot(60, 30, 9, w, k, 1.2).line([(53, 32), (22, 46)], (206, 96, 60), 4.2).dot(57, 28, 1.7, k)
    return s.done()


def valjeri_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (10, 30, 24, 190), 5, 0.0, 0.5)
        s.box(0, h * 0.50, w, h * 0.50, (142, 172, 122))
        creases(s, w, h, (92, 122, 82, 200), 6, 0.52, 0.94)
        for x in (0.0, 0.25, 0.5, 0.75, 1.0):
            s.line([(w * x, h * 0.52), (w * x, h * 0.93)], (190, 206, 160), 1.6)
        ribbon(s, [(0, h * 0.965), (w, h * 0.965)], (32, 74, 56), 16, (214, 172, 88), 2)
    return sleeve_of("1d4a38", draw, 3)


def valjeri_drop():
    def draw(s, w, h):
        gold = (214, 172, 88)
        for i in range(9):
            s.pen([(w * (0.06 + 0.11 * i), 0), (w * (0.05 + 0.11 * i), h * 0.5), (w * (0.07 + 0.11 * i), h * 0.8)], (10, 30, 24, 190), 2.6)
        ribbon(s, [(0, h * 0.90), (w, h * 0.90)], (26, 66, 50), 28, gold, 2.4)
        for i in range(9):
            x = w * (0.055 + 0.111 * i)
            for k in (-1, 1):
                s.poly(leaf((x, h * 0.94), (x + k * 11, h * 0.87), 3.4)[0], gold)
            s.dot(x, h * 0.90, 3, (238, 206, 130))
    return sleeve_of("1d4a38", draw, 4, 260, 200)


# ---- Things that several of them wear
def meander(s, pts, c, size=8.0, wide=1.6):
    """A Greek key along a line."""
    q = np.array(smooth(pts, 12), np.float32)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    def at(u, v):
        p = np.array([np.interp(u, d, q[:, k]) for k in (0, 1)])
        e = np.array([np.interp(u + 1, d, q[:, k]) - np.interp(u - 1, d, q[:, k]) for k in (0, 1)])
        e /= np.linalg.norm(e) or 1
        return tuple(p + np.array([-e[1], e[0]]) * v)
    n = max(1, round(d[-1] / size))
    line = []
    for i in range(n):
        line += [at((i + u) * d[-1] / n, v * size * 0.5) for u, v in ((0.0, 0.8), (0.0, -0.8), (0.78, -0.8), (0.78, 0.35), (0.40, 0.35), (0.40, -0.2))]
        line += [at((i + u) * d[-1] / n, v * size * 0.5) for u, v in ((0.40, 0.35), (0.78, 0.35), (0.78, -0.8), (1.0, -0.8))][3:]
        s.line([line.pop()] and line[-6:], c, wide)
    return s


def heaven(s, pts, links, c=MOON, r=5.0):
    """Stars with lines between them."""
    for a, b in links:
        s.line([pts[a], pts[b]], (*c, 150), 1.0)
    for i, (x, y) in enumerate(pts):
        sparkle(s, x, y, r * (1.5 if i % 3 == 0 else 0.9), c)


def dust(s, w, h, n, c=MOON, seed=3):
    r = np.random.default_rng(seed).random
    for _ in range(n):
        s.dot(r() * w, r() * h, 0.6 + 1.1 * r(), (*c, 90 + round(150 * r())))


def scales(f, m=1):
    """A shimmer of scales that climbs up one side of the neck."""
    r = f.luck.random
    def draw(s):
        for j in range(13):
            for i in range(9):
                x, y = 0.004 + 0.0076 * i + 0.0038 * (j % 2), -0.166 + 0.0062 * j
                if x > 0.074 or r() < 0.05 + 0.075 * max(0, j - 5) + (0.5 if x < 0.012 + 0.0018 * j else 0):
                    continue
                c = mix((60, 190, 196), (150, 236, 226), r())
                s.dot(*f.at(m * x, y), 0.0040 * f.k, c, (24, 104, 128), 0.0006 * f.k)
                s.dot(*f.at(m * x - 0.001, y + 0.0012), 0.0011 * f.k, (240, 255, 250))
    f.layer(draw)


SHIRT, SHADE = (240, 233, 216), (176, 162, 140)


def shirt(s, F, low, wide, high=1.56, lace=None):
    """The shirt in a neck that stands open."""
    s.poly(F([(0, low), (wide * 0.55, (low + high) / 2 - 0.004), (wide, high), (-wide, high), (-wide * 0.55, (low + high) / 2 - 0.004)]), SHIRT)
    for k in (-1, 1):
        s.pen(F([(k * wide * 0.12, low + 0.03), (k * wide * 0.44, (low + high) / 2 + 0.01), (k * wide * 0.72, high - 0.02)]), SHADE, 2.2)
    if lace:
        for i in range(lace):
            y = low + 0.012 + 0.020 * i
            for k in (-1, 1):
                s.line(F([(-k * (0.010 + 0.006 * i), y), (k * (0.013 + 0.006 * i), y + 0.018)]), (122, 84, 52), 2)


def leather(s, w, h, y0, y1, c=(86, 54, 36), straps=3, metal=(184, 176, 160)):
    s.box(0, h * y0, w, h * (y1 - y0), c)
    for y in (y0 + 0.012, y1 - 0.012):
        s.line([(0, h * y), (w, h * y)], mix(c, (255, 220, 170), 0.32), 2.6)
    for i in range(straps):
        y = y0 + (y1 - y0) * (i + 0.5) / straps
        s.line([(0, h * y), (w, h * y)], mix(c, (10, 6, 6), 0.45), 6)
        s.box(w * 0.47, h * y - 6, 13, 12, metal, INKY, 1)


# ---- Der herrliche Karokkoli
BROCADE = (212, 168, 86)


def karokkoli_face():
    return face("dba680", (116, 78, 46), brow=(62, 42, 28), heavy=1.35, age=0.5, smile=0.95, lip=(178, 98, 84), blush=0.28, squint=0.12, soft=0.10, seed=41)


def karokkoli_top():
    s, im, F, B = top("2f6338", 11)
    im = damask(im, (66, 122, 72), 50, 4, 0.9, 1.3)
    dark = (138, 100, 44)
    for back in (False, True):
        s.poly(s.on([(0, 1.365 if back else 1.30), (0.10, 1.405), (0.21, 1.42), (0.21, 1.57), (-0.21, 1.57), (-0.21, 1.42), (-0.10, 1.405)], back), dark)
        for k in (-1, 1):
            s.line(s.on([(0, 1.365 if back else 1.30), (k * 0.10, 1.405), (k * 0.21, 1.42)], back), BROCADE, 3)
            for x, y, r in ((0.045, 1.425, 9), (0.095, 1.435, 9), (0.140, 1.450, 8), (0.170, 1.480, 7), (0.070, 1.470, 8)):
                scroll(s, *s.at(k * x, y, back), r, k, BROCADE, 1.8)
    s.poly(F([(-0.046, 0.97), (-0.046, 1.33), (0.046, 1.33), (0.046, 0.97)]), dark)
    for k in (-1, 1):
        s.line(F([(k * 0.046, 0.97), (k * 0.046, 1.33)]), BROCADE, 3)
        vine(s, F([(k * 0.027, 0.99 + 0.035 * i + 0) if i % 2 else (k * 0.014, 0.99 + 0.035 * i) for i in range(10)]), BROCADE, 1.6, 9, None, 12)
        s.line(F([(k * 0.118, 0.97), (k * 0.108, 1.20), (k * 0.128, 1.40)]), BROCADE, 2)
        s.line(B([(k * 0.100, 0.97), (k * 0.085, 1.20), (k * 0.110, 1.39)]), BROCADE, 2)
    for y in np.linspace(1.02, 1.33, 7):
        s.line(F([(-0.020, y), (0.020, y)]), (232, 196, 116), 3)
        button(s, 0, y, 3.6, (226, 186, 100))
    shirt(s, F, 1.375, 0.074, 1.56, 5)
    return away(finished(s, im), s, [(0.0, 1.425), (0.028, 1.475), (0.055, 1.56)])


def karokkoli_sleeve():
    def draw(s, w, h):
        for i in range(8):
            x = w * (i + 0.5) / 8
            s.poly(leaf((x, h * 0.02), (x, h * 0.41), w * 0.030)[0], (236, 226, 202), INKY, 1.1)
            for d in (-1, 1):
                s.line(smooth([(x + d * 2, h * 0.02), (x + d * w * 0.036, h * 0.21), (x + d * 2, h * 0.41)], 6), BROCADE, 1.8)
        s.box(0, h * 0.425, w, 9, (138, 100, 44))
        s.line([(0, h * 0.43 + 4), (w, h * 0.43 + 4)], BROCADE, 2.4)
        leather(s, w, h, 0.60, 0.905)
        s.box(0, h * 0.905, w, h * 0.10, (242, 236, 222))
        for i in range(24):
            s.pen([(w * i / 24, h * 0.91), (w * i / 24 + 2, h)], (184, 172, 154), 1.8)
    return sleeve_of(damask(cloth(190, 330, (47, 99, 56), 8, 0.15), (66, 122, 72), 46, 4, 0.8, 1.2), draw, 8)


# ---- Knoelle Karotta
def knoelle_face():
    return face("eab898", (60, 122, 204), brow=(168, 112, 60), arch=0.5, heavy=0.85, age=0.0, smile=1.0, grin=1.0, gap=True, freckles=130, lash=1.35, blush=0.42, lip=(206, 104, 96), soft=1.0, seed=43)


def knoelle_top():
    s, im, F, B = top("eee8da", 13)
    folds(s, [[(0.15, 1.40), (0.11, 1.25), (0.13, 1.03)], [(0.09, 1.36), (0.07, 1.22), (0.08, 1.03)], [(0.18, 1.32), (0.17, 1.2), (0.17, 1.04)]], (182, 172, 156, 210), 2.6)
    folds(s, [[(0.12, 1.42), (0.09, 1.25), (0.11, 1.02)], [(0.05, 1.42), (0.03, 1.25), (0.05, 1.02)]], (182, 172, 156, 190), 2.4, True)
    s.line(F([(0, 1.30), (0, 0.98)]), (166, 154, 136), 2)
    for y in (1.10, 1.18, 1.26):
        button(s, 0.010, y, 3.2, (190, 160, 112))
    for k in (-1, 1):
        s.poly(F([(0, 1.30), (k * 0.030, 1.335), (k * 0.120, 1.455), (k * 0.185, 1.56), (k * 0.130, 1.56), (k * 0.060, 1.44)]), (250, 246, 236), (170, 158, 140), 1.6)
    return away(finished(s, im), s, [(0.0, 1.310), (0.055, 1.42), (0.115, 1.56)])


def knoelle_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (182, 172, 156, 220), 6, 0.0, 0.46)
        s.box(0, h * 0.45, w, h * 0.10, (250, 246, 236))
        for y in (0.455, 0.50, 0.545):
            s.line([(0, h * y), (w, h * y)], (170, 158, 140), 2)
    return sleeve_of("eee8da", draw, 9, hem=0.553)


# ---- Alev
STEEL, NIGHTY = (196, 200, 208), (34, 34, 40)


def alev_face():
    return face("bd8864", (84, 54, 36), brow=(22, 18, 20), heavy=1.75, furrow=0.55, age=0.18, smile=0.0, lip=(162, 92, 80), stubble=(24, 18, 20), beard="goatee", thick=1.5, lash=1.15, shadow=0.26, soft=0.12, seed=47)


def alev_top():
    s, im, F, B = top("1f1f25", 15)
    folds(s, [[(0.15, 1.34), (0.11, 1.2), (0.13, 1.0)], [(0.08, 1.32), (0.06, 1.2), (0.07, 1.0)]], (6, 6, 10, 200))
    for k in (-1, 1):
        for back in (False, True):
            q = ribbon(s, s.on([(k * 0.020, 0.98), (k * 0.030, 1.16), (k * 0.085, 1.34), (k * 0.140, 1.50), (k * 0.150, 1.56)], back), (74, 76, 84), 17, STEEL, 2)
            ornament(s, q[::4], (226, 230, 236), 1.5, 8, 15)
    return away(finished(s, im), s, [(0.0, 1.462), (0.030, 1.49), (0.085, 1.56)])


def alev_collar():
    w, h = 620, 150
    s = Sheet(w, h, None, 4)
    ink = (70, 72, 82)
    for y in (0.06, 0.40, 0.93):
        s.line([(0, h * y), (w, h * y)], ink, 8).line([(0, h * y - 1), (w, h * y - 1)], (236, 240, 246), 3)
    for i in range(24):
        x = w * (i + 0.5) / 24
        s.line([(x - 9, h * 0.32), (x - 9, h * 0.14), (x + 7, h * 0.14), (x + 7, h * 0.26), (x - 1, h * 0.26)], ink, 2.6)
    for i in range(16):
        x = w * (i + 0.5) / 16
        s.dot(x, h * 0.665, 12, (212, 216, 224), ink, 2.2)
        s.poly(star(x, h * 0.665, 9, 4, 0.36), ink)
        s.line([(x + 19, h * 0.48), (x + 14, h * 0.66), (x + 19, h * 0.85)], ink, 2.4).line([(x + 19, h * 0.48), (x + 25, h * 0.66), (x + 19, h * 0.85)], ink, 2.4)
    return finished(s, cloth(w, h, (166, 170, 180), 6, 0.20))


def alev_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (6, 6, 10, 200), 3, 0.0, 0.24)
        ribbon(s, [(0, h * 0.27), (w, h * 0.27)], (74, 76, 84), 20, STEEL, 2.4)
        for i in range(13):
            s.poly(star(w * (i + 0.5) / 13, h * 0.27, 6, 4, 0.36), (226, 230, 236))
    return sleeve_of("1f1f25", draw, 9, hem=0.30)


# ---- Korisande
def korisande_face():
    def paint(f):
        f.layer(lambda s: s.pen(f.on(smooth([(0.0400, 0.0420), (0.0385, 0.0200), (0.0370, 0.0120)], 5)), (150, 62, 54, 200), 0.0010 * f.k, 0.4))
    return face("cc926e", (92, 158, 72), blind=-1, brow=(26, 20, 24), arch=0.6, heavy=1.15, age=0.06, smile=0.12, full=1.25, lip=(176, 76, 70), lash=1.6, shadow=0.42, blush=0.34, freckles=26, soft=1.0, seed=53, over=paint)


def korisande_top():
    s, im, F, B = top("28573a", 17)
    im = damask(im, (52, 98, 66), 44, 5, 0.7, 1.2)
    gold = (196, 160, 90)
    s.poly(F([(-0.140, 1.372), (0.140, 1.372), (0.175, 1.46), (0.182, 1.56), (-0.182, 1.56), (-0.175, 1.46)]), (236, 228, 208))
    for i in range(15):
        x = -0.13 + 0.0186 * i
        s.pen(F([(x, 1.374), (x * 1.02, 1.395)]), (170, 158, 136), 1.6)
    ribbon(s, F([(-0.146, 1.365), (0.146, 1.365)]), (34, 72, 48), 15, gold, 1.8, (226, 196, 120), 10)
    for k in (-1, 1):
        ribbon(s, F([(k * 0.146, 1.360), (k * 0.184, 1.45), (k * 0.194, 1.55)]), (34, 72, 48), 14, gold, 1.8, (226, 196, 120), 10)
        ribbon(s, F([(k * 0.034, 1.13), (k * 0.040, 1.25), (k * 0.062, 1.355)]), (34, 72, 48), 9, gold, 1.4)
        folds(s, [[(0.09, 1.34), (0.07, 1.22), (0.05, 1.12)], [(0.14, 1.33), (0.12, 1.22), (0.09, 1.12)]], (14, 38, 26, 200))
    for i in range(6):
        y = 1.14 + 0.034 * i
        for k in (-1, 1):
            s.line(F([(-k * (0.030 + 0.003 * i), y), (k * (0.030 + 0.003 * i), y + 0.030)]), (116, 78, 48), 2)
    around(s, 1.035, 1.115, (116, 34, 38))
    for y in (1.05, 1.072, 1.095):
        s.round(y, (72, 16, 24), 2)
    return away(finished(s, im), s, [(0.0, 1.390), (0.128, 1.390), (0.160, 1.47), (0.166, 1.56)])


def korisande_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (14, 38, 26, 200), 6, 0.0, 0.5)
        ribbon(s, [(0, h * 0.545), (w, h * 0.545)], (34, 72, 48), 16, (196, 160, 90), 2, (226, 196, 120), 10)
        s.box(0, h * 0.575, w, h * 0.055, (236, 228, 208))
        for i in range(16):
            s.pen([(w * i / 16, h * 0.576), (w * i / 16 + 3, h * 0.63)], (170, 158, 136), 1.8)
    return sleeve_of("28573a", draw, 9, hem=0.632)


# ---- Ouo
DEEP, IVORY, SUNNY = (38, 50, 100), (238, 228, 200), (222, 178, 74)


def ouo_face():
    return face("f0c9a8", (240, 186, 50), other=(74, 160, 240), brow=(70, 60, 62), heavy=0.85, age=0.0, smile=0.10, full=1.1, lip=(214, 140, 124), lash=1.25, blush=0.20, shadow=0.10, soft=0.82, seed=59, over=lambda f: scales(f, 1))


def twig(s, pts, c, size=11.0):
    """A branch with small leaves and blossoms."""
    q = smooth(pts, 9)
    s.line(q, c, 2)
    for i in range(3, len(q) - 1, 4):
        k = 1 if i % 8 < 4 else -1
        d = np.array(q[i + 1]) - np.array(q[i - 1])
        d = d / (np.linalg.norm(d) or 1)
        n = np.array([-d[1], d[0]]) * k
        a = np.array(q[i])
        s.poly(leaf(tuple(a), tuple(a + (d * 0.7 + n) * size), size * 0.26)[0], c)
        if i % 3 == 0:
            flower(s, *(a - n * size * 0.7), size * 0.42, 5, (246, 214, 130), c)
    return s


def ouo_top():
    s, im, F, B = top("26325f", 19)
    pale = cloth(s.w, s.h, IVORY, 21, 0.12)
    m = Sheet(s.w, s.h)
    white = (255, 255, 255, 255)
    m.poly(F([(0.0, 0.96), (0.012, 1.24), (-0.150, 1.56), (0.215, 1.58), (0.215, 0.96)]), white)
    m.poly(B([(0.0, 0.96), (0.0, 1.58), (-0.215, 1.58), (-0.215, 0.96)]), white)
    a = np.asarray(m.done())[..., 3]
    im = Image.fromarray(np.where(a[..., None] > 127, np.asarray(pale.convert("RGBA")), np.asarray(im.convert("RGBA"))), "RGBA")
    # A sun on the night, branches on the day.
    x, y = s.at(-0.100, 1.335)
    s.poly(star(x, y, 25, 16, 0.62), SUNNY, (150, 104, 34), 1.2).dot(x, y, 12, (246, 212, 118), (150, 104, 34), 1.2)
    twig(s, F([(0.055, 1.00), (0.075, 1.10), (0.060, 1.20), (0.100, 1.30), (0.090, 1.40)]), SUNNY)
    twig(s, F([(0.130, 1.00), (0.150, 1.12), (0.135, 1.24), (0.165, 1.36)]), SUNNY)
    twig(s, B([(-0.050, 1.02), (-0.070, 1.16), (-0.050, 1.28), (-0.090, 1.42)]), SUNNY)
    ribbon(s, F([(0.176, 1.56), (0.070, 1.36), (-0.040, 1.225), (-0.075, 1.12)]), (190, 146, 56), 21, (250, 220, 132), 2.2)
    ribbon(s, F([(-0.176, 1.56), (-0.080, 1.37), (0.0, 1.27)]), (190, 146, 56), 21, (250, 220, 132), 2.2)
    around(s, 1.035, 1.150, (206, 160, 62))
    for y in (1.040, 1.145):
        s.round(y, (150, 104, 34), 4)
    for y in (1.065, 1.095, 1.122):
        s.round(y, (240, 206, 116), 1.8)
    im = away(finished(s, im), s, [(0.0, 1.290), (0.060, 1.380), (0.145, 1.56)])
    # The scales go on below the neck.
    k = Sheet(s.w, s.h, None, 3)
    r = k.luck.random if hasattr(k, "luck") else np.random.default_rng(5).random
    for j in range(17):
        for i in range(12):
            x, y = 0.012 + 0.0115 * i + 0.0058 * (j % 2), 1.360 + 0.0118 * j
            if x > 0.060 + (y - 1.360) * 0.62 or x < (y - 1.44) * 0.12 or r() < 0.16:
                continue
            c = mix((60, 190, 196), (150, 236, 226), r())
            k.dot(*s.at(x, y), 4.0, c, (24, 104, 128), 0.9)
    out = k.done()
    out.alpha_composite(im)
    return out


def ouo_sleeve_r():
    def draw(s, w, h):
        creases(s, w, h, (16, 24, 56, 200), 7)
        dust(s, w, h, 40, SUNNY)
    return sleeve_of("26325f", draw, 9)


def ouo_sleeve_l():
    def draw(s, w, h):
        creases(s, w, h, (190, 172, 134, 200), 7)
        twig(s, [(w * 0.40, h * 0.05), (w * 0.60, h * 0.25), (w * 0.42, h * 0.45), (w * 0.62, h * 0.66)], SUNNY, 13)
    return sleeve_of(cloth(190, 330, IVORY, 21, 0.12), draw, 9)


def ouo_drop_r():
    def draw(s, w, h):
        twig(s, [(w * 0.04, h * 0.80), (w * 0.24, h * 0.62), (w * 0.44, h * 0.76), (w * 0.66, h * 0.58), (w * 0.92, h * 0.76)], SUNNY, 13)
        dust(s, w, h, 60, SUNNY)
        ribbon(s, [(0, h * 0.95), (w, h * 0.95)], (190, 146, 56), 17, (250, 220, 132), 2)
    return sleeve_of("26325f", draw, 4, 260, 220)


def ouo_drop_l():
    def draw(s, w, h):
        twig(s, [(w * 0.04, h * 0.76), (w * 0.24, h * 0.50), (w * 0.44, h * 0.72), (w * 0.66, h * 0.44), (w * 0.92, h * 0.70)], SUNNY, 14)
        twig(s, [(w * 0.10, h * 0.30), (w * 0.34, h * 0.20), (w * 0.60, h * 0.30), (w * 0.86, h * 0.16)], SUNNY, 12)
        ribbon(s, [(0, h * 0.95), (w, h * 0.95)], (190, 146, 56), 17, (250, 220, 132), 2)
    return sleeve_of(cloth(260, 220, IVORY, 21, 0.12), draw, 4)


# ---- Phex
def phex_face():
    return face("d5a27e", (128, 96, 54), brow=(38, 28, 26), arch=0.7, heavy=1.35, age=0.22, smile=0.62, lip=(176, 100, 84), stubble=(40, 30, 28), thick=1.0, lash=1.1, squint=0.18, shadow=0.12, soft=0.15, seed=61)


def phex_top():
    s, im, F, B = top("1c2350", 23)
    vest = (40, 62, 132)
    s.poly(F([(-0.078, 0.97), (-0.070, 1.15), (-0.100, 1.34), (-0.160, 1.56), (0.160, 1.56), (0.100, 1.34), (0.070, 1.15), (0.078, 0.97)]), vest)
    dust(s, s.w, s.h, 90, MOON, 8)
    for k in (-1, 1):
        for x in (0.030, 0.056):
            vine(s, F([(k * x, 1.00), (k * (x + 0.008), 1.10), (k * x, 1.20), (k * (x + 0.012), 1.28)]), (92, 118, 190), 1.4, 9, None, 13)
        # Lapels with stars, clasps of silver.
        s.poly(F([(k * 0.070, 1.13), (k * 0.100, 1.33), (k * 0.155, 1.52), (k * 0.190, 1.44), (k * 0.150, 1.30)]), (26, 32, 72), MOON, 2)
        for x, y, r in ((0.110, 1.29, 6), (0.140, 1.375, 9), (0.160, 1.44, 6)):
            sparkle(s, *s.at(k * x, y), r, MOON)
        s.line(F([(k * 0.076, 0.97), (k * 0.069, 1.13)]), MOON, 2.2)
        for y in (1.02, 1.07, 1.12):
            s.line(F([(k * 0.082, y), (k * 0.122, y)]), MOON, 4).dot(*s.at(k * 0.122, y), 4.4, MOON, INKY, 1)
        s.line(B([(k * 0.004, 0.98), (k * 0.004, 1.30)]), (12, 16, 40), 2.4)
    pts = [s.at(x, y, True) for x, y in ((-0.12, 1.40), (-0.06, 1.44), (0.0, 1.39), (0.05, 1.45), (0.12, 1.41), (0.02, 1.33), (-0.05, 1.35))]
    heaven(s, pts, ((0, 1), (1, 2), (2, 3), (3, 4), (2, 5), (5, 6)), MOON, 5)
    for y in np.linspace(1.00, 1.24, 6):
        button(s, 0, y, 3.4, MOON)
    s.poly(F([(0, 1.268), (0.050, 1.36), (0.150, 1.56), (-0.150, 1.56), (-0.050, 1.36)]), SHIRT)
    for k in (-1, 1):
        s.pen(F([(k * 0.030, 1.33), (k * 0.070, 1.41), (k * 0.115, 1.52)]), SHADE, 2.4)
        s.pen(F([(k * 0.046, 1.34), (k * 0.090, 1.42), (k * 0.130, 1.52)]), SHADE, 2.0)
    return away(finished(s, im), s, [(0.0, 1.300), (0.034, 1.40), (0.100, 1.56)])


def phex_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (10, 12, 34, 210), 7, 0.0, 0.74)
        dust(s, w, h * 0.78, 40)
        s.box(0, h * 0.77, w, h * 0.15, (26, 32, 72))
        for y in (0.775, 0.918):
            s.line([(0, h * y), (w, h * y)], MOON, 2.6)
        for i in range(6):
            sparkle(s, w * (i + 0.5) / 6, h * 0.846, 8, MOON)
        s.box(0, h * 0.925, w, h * 0.08, (242, 236, 222))
        for i in range(22):
            s.pen([(w * i / 22, h * 0.925), (w * i / 22 + 2, h)], (184, 172, 154), 1.8)
    return sleeve_of("1c2350", draw, 8)


def phex_cape():
    """A piece of the sky at night."""
    w, h = 360, 460
    s = Sheet(w, h, None, 5)
    r = np.random.default_rng(12).random
    for _ in range(9):
        x, y = r() * w, r() * h
        s.dot(x, y, 40 + 50 * r(), (92, 96, 190, 26), ry=26 + 30 * r())
    im = soft(s.done(), 16)
    s = Sheet(w, h, None, 5)
    dust(s, w, h, 260, (214, 222, 250), 14)
    pts = [(60, 80), (120, 60), (170, 110), (150, 180), (80, 160), (230, 90), (290, 140), (300, 210), (90, 280), (150, 320), (220, 290), (270, 350), (180, 400), (90, 380)]
    heaven(s, pts, ((0, 1), (1, 2), (2, 3), (3, 4), (4, 0), (2, 5), (5, 6), (6, 7), (8, 9), (9, 10), (10, 11), (9, 12), (12, 13)), (222, 230, 252), 6)
    for x in (5, w - 5):
        s.line([(x, 0), (x, h)], MOON, 3)
    s.line([(0, h - 5), (w, h - 5)], MOON, 3)
    out = cloth(w, h, (52, 58, 128), 6, 0.22)
    out.alpha_composite(im)
    out.alpha_composite(s.done())
    return out


# ---- Bery
def bery_face():
    return face("dc9d78", (104, 72, 46), brow=(46, 36, 34), heavy=2.0, age=0.8, smile=1.0, grin=0.75, lip=(182, 92, 80), blush=0.52, squint=0.38, seed=67)


def bery_top():
    s, im, F, B = top("7a2230", 25)
    gold, black = (206, 160, 78), (32, 30, 34)
    im = damask(im, (104, 38, 48), 48, 4, 0.7, 1.2)
    s.poly(F([(-0.082, 0.97), (-0.088, 1.20), (-0.108, 1.40), (-0.150, 1.56), (0.150, 1.56), (0.108, 1.40), (0.088, 1.20), (0.082, 0.97)]), black)
    for i in range(-5, 6):
        s.pen(F([(i * 0.0140, 0.98), (i * 0.0146, 1.20), (i * 0.0175, 1.42)]), (66, 62, 70), 2)
    for k in (-1, 1):
        q = ribbon(s, F([(k * 0.100, 0.97), (k * 0.106, 1.20), (k * 0.128, 1.40), (k * 0.168, 1.56)]), (92, 26, 36), 27, gold, 2.2)
        ornament(s, q[::4], gold, 1.9, 12, 17)
        ribbon(s, s.on([(k * 0.0, 1.475), (k * 0.10, 1.465), (k * 0.20, 1.44)], True), (92, 26, 36), 20, gold, 2)
        s.line(B([(k * 0.080, 0.98), (k * 0.070, 1.20), (k * 0.110, 1.44)]), (60, 14, 24), 2.4)
    shirt(s, F, 1.330, 0.110, 1.56)
    for k in (-1, 1):
        s.poly(F([(k * 0.004, 1.325), (k * 0.060, 1.42), (k * 0.130, 1.56), (k * 0.165, 1.54), (k * 0.110, 1.42)]), (244, 236, 214), (176, 160, 134), 1.6)
    return away(finished(s, im), s, [(0.0, 1.352), (0.040, 1.435), (0.100, 1.56)])


def bery_sleeve():
    def draw(s, w, h):
        for i in range(14):
            s.pen([(w * i / 14, 0), (w * i / 14 + 5, h * 0.4), (w * i / 14 - 3, h * 0.88)], (62, 60, 68), 3)
        ribbon(s, [(0, h * 0.915), (w, h * 0.915)], (92, 26, 36), 24, (206, 160, 78), 2.4)
        s.box(0, h * 0.955, w, h * 0.05, (240, 232, 214))
    return sleeve_of("242228", draw, 8)


# ---- Hybranes
def hybranes_face():
    return face("bd8159", (92, 60, 40), brow=(34, 26, 26), arch=0.4, heavy=1.4, age=0.46, smile=1.0, grin=1.0, lip=(176, 86, 74), lash=1.2, blush=0.24, soft=0.84, seed=71)


def hybranes_top():
    s, im, F, B = top("1f6f74", 27)
    gold = (222, 180, 92)
    folds(s, [[(0.150, 1.46), (0.090, 1.33), (0.020, 1.28)], [(0.165, 1.42), (0.110, 1.28), (0.030, 1.20)], [(0.180, 1.34), (0.140, 1.21), (0.090, 1.10)], [(0.060, 1.24), (0.050, 1.14), (0.052, 1.0)], [(0.12, 1.14), (0.11, 1.06), (0.12, 0.99)]], (12, 52, 58, 210), 2.8)
    folds(s, [[(0.12, 1.42), (0.09, 1.25), (0.11, 1.02)], [(0.05, 1.40), (0.03, 1.25), (0.05, 1.02)]], (12, 52, 58, 190), 2.4, True)
    line = F([(-0.196, 1.52), (-0.150, 1.435), (-0.075, 1.380), (0, 1.365), (0.075, 1.380), (0.150, 1.435), (0.196, 1.52)])
    s.line(smooth(line, 8), (14, 46, 58), 24)
    meander(s, line, gold, 13, 2)
    for d in (-11, 11):
        s.line([(x, y + d) for x, y in smooth(line, 8)], gold, 2)
    around(s, 1.035, 1.125, (112, 66, 40))
    for y in (1.042, 1.118):
        s.round(y, (62, 34, 22), 4)
    meander(s, [(0, s.y(1.080)), (s.w, s.y(1.080))], (206, 150, 96), 16, 2.4)
    im = away(finished(s, im), s, [(0.0, 1.386), (0.075, 1.402), (0.140, 1.450), (0.172, 1.56)])
    return away(im, s, [(0.0, 1.455), (0.09, 1.47), (0.150, 1.56)], True)


# ---- Jora
def jora_face():
    def cuts(f):
        for w in ([(0.0060, 0.0600), (0.0200, 0.0480)], [(0.0120, 0.0640), (0.0230, 0.0550)], [(-0.0560, -0.0260), (-0.0440, -0.0340)], [(-0.0540, -0.0330), (-0.0400, -0.0400)], [(0.0440, -0.0420), (0.0560, -0.0340)]):
            f.layer(lambda s: s.pen(f.on(w), (176, 58, 48, 225), 0.0013 * f.k, 0.4))
    return face("ebc2a6", (76, 128, 190), patch=1, brow=(150, 72, 34), heavy=1.0, furrow=0.55, age=0.05, smile=0.0, full=1.05, lip=(196, 106, 96), freckles=60, lash=1.1, blush=0.30, shadow=0.10, soft=0.94, seed=73, over=cuts)


def mail(w, h, c=(124, 130, 142), size=8, seed=3):
    s = Sheet(w, h, (44, 48, 58), seed)
    for j in range(round(h / (size * 0.72)) + 1):
        for i in range(round(w / size) + 1):
            x, y = (i + 0.5 * (j % 2)) * size, j * size * 0.72
            s.dot(x, y, size * 0.50, None, c, 1.5)
            s.line([(x - size * 0.34, y - size * 0.30), (x, y - size * 0.46)], (206, 212, 222), 1.2)
    return s.done()


def jora_top():
    s, im, F, B = top("4c6580", 29, 0.22)
    steel = mail(s.w, s.h)
    m = Sheet(s.w, s.h)
    for back in (False, True):
        m.poly(s.on([(-0.21, 1.58), (-0.21, 1.385), (-0.10, 1.345), (0, 1.315), (0.10, 1.345), (0.21, 1.385), (0.21, 1.58)], back), (255, 255, 255, 255))
        m.poly(s.on([(-0.21, 0.96), (-0.21, 1.000), (0.21, 1.000), (0.21, 0.96)], back), (255, 255, 255, 255))
    a = np.asarray(m.done())[..., 3]
    im = Image.fromarray(np.where(a[..., None] > 127, np.asarray(steel), np.asarray(im.convert("RGBA"))), "RGBA")
    folds(s, [[(0.14, 1.34), (0.10, 1.2), (0.12, 1.02)], [(0.07, 1.31), (0.05, 1.2), (0.06, 1.02)]], (34, 46, 64, 210), 2.6)
    for back in (False, True):
        strap(s, s.on([(-0.21, 1.385), (-0.10, 1.345), (0, 1.315), (0.10, 1.345), (0.21, 1.385)], back), (112, 72, 46), 13)
    return finished(s, im)


def jora_sleeve():
    def draw(s, w, h):
        # Lames of leather, mail in the bend of the arm, a guard with straps.
        for i in range(4):
            y = h * (0.04 + 0.095 * i)
            s.box(0, y, w, h * 0.090, (118, 74, 48))
            s.line([(0, y + h * 0.086), (w, y + h * 0.086)], (58, 34, 24), 5)
            s.line([(0, y + 3), (w, y + 3)], (168, 116, 78), 2.4)
            for k in range(9):
                s.dot(w * (k + 0.5) / 9, y + h * 0.055, 3, (176, 180, 188), INKY, 0.8)
        leather(s, w, h, 0.60, 0.94, (104, 64, 42), 4)
    return sleeve_of(mail(190, 330), draw, 8)


# ---- Lamea
def lamea_face():
    return face("e6b696", (80, 142, 206), brow=(150, 108, 66), arch=0.4, heavy=1.0, age=0.24, smile=1.0, grin=0.9, lip=(200, 98, 92), lash=1.35, blush=0.36, soft=1.0, seed=79)


WINE, OLD = (112, 30, 48), (186, 146, 82)


def lamea_top():
    s, im, F, B = top("6a1c2e", 31)
    im = damask(im, (104, 38, 58), 42, 4, 0.8, 1.2)
    s.poly(F([(-0.034, 0.97), (-0.040, 1.20), (-0.058, 1.36), (0.058, 1.36), (0.040, 1.20), (0.034, 0.97)]), (48, 14, 26))
    for i in range(9):
        y = 1.02 + 0.036 * i
        for k in (-1, 1):
            s.line(F([(-k * (0.030 + 0.002 * i), y), (k * (0.030 + 0.002 * i), y + 0.032)]), (196, 160, 104), 2.2)
    for k in (-1, 1):
        q = ribbon(s, F([(k * 0.042, 0.97), (k * 0.048, 1.20), (k * 0.070, 1.36), (k * 0.120, 1.43), (k * 0.176, 1.50), (k * 0.186, 1.56)]), (74, 40, 30), 15, OLD, 1.8)
        ornament(s, q[::4], OLD, 1.4, 7, 14)
        folds(s, [[(0.13, 1.36), (0.10, 1.22), (0.12, 1.02)]], (48, 10, 22, 200))
    s.pen(F(smooth([(-0.066, 1.366), (0, 1.350), (0.066, 1.366)], 6)), OLD, 5)
    return away(finished(s, im), s, [(0.0, 1.362), (0.060, 1.378), (0.112, 1.445), (0.158, 1.56)])


def lamea_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (48, 10, 22, 200), 6, 0.0, 0.6)
        s.box(0, h * 0.62, w, h * 0.40, (48, 14, 26))
        leather(s, w, h, 0.78, 0.95, (92, 58, 38), 2, (196, 160, 96))
    return sleeve_of(damask(cloth(190, 330, (106, 28, 46), 8, 0.15), (128, 46, 64), 42, 4, 0.7, 1.2), draw, 3)


def lamea_drop():
    def draw(s, w, h):
        for i in range(8):
            s.pen([(w * (0.06 + 0.12 * i), 0), (w * (0.05 + 0.12 * i), h * 0.5), (w * (0.07 + 0.12 * i), h * 0.76)], (48, 10, 22, 190), 2.6)
        q = ribbon(s, [(0, h * 0.88), (w, h * 0.88)], (74, 40, 30), 26, OLD, 2.4)
        ornament(s, [(0, h * 0.88), (w, h * 0.88)], OLD, 2, 12, 20)
    return sleeve_of("6a1c2e", draw, 4, 260, 180)


# ---- Niobara
def niobara_face():
    return face("deb091", (112, 104, 88), brow=(134, 84, 58), arch=0.6, heavy=0.95, age=0.62, smile=0.48, lip=(178, 92, 84), lash=1.25, blush=0.24, shadow=0.20, soft=0.95, seed=83)


def niobara_top():
    s, im, F, B = top("1d2a5a", 33)
    im = damask(im, (38, 52, 96), 52, 6, 0.5, 1.1)
    folds(s, [[(0.13, 1.32), (0.09, 1.2), (0.11, 1.12)], [(0.07, 1.28), (0.05, 1.2), (0.05, 1.12)]], (12, 18, 44, 200))
    dust(s, s.w, s.h, 120)
    for k in (-1, 1):
        ribbon(s, F([(0, 1.275), (k * 0.055, 1.340), (k * 0.110, 1.415), (k * 0.160, 1.490), (k * 0.176, 1.56)]), (40, 54, 104), 14, MOON, 1.8, MOON, 11)
        s.line(spiral(*s.at(k * 0.022, 1.235), 10, 1.4, 0.4, k), MOON, 1.7)
    heaven(s, F([(0.030, 1.30), (0.075, 1.27), (0.115, 1.31), (0.150, 1.27), (0.170, 1.34), (0.120, 1.22), (0.080, 1.19)]), ((0, 1), (1, 2), (2, 3), (3, 4), (1, 5), (5, 6)))
    heaven(s, F([(-0.030, 1.30), (-0.080, 1.30), (-0.120, 1.26), (-0.160, 1.31), (-0.150, 1.20), (-0.095, 1.20)]), ((0, 1), (1, 2), (2, 3), (2, 4), (4, 5)))
    around(s, 1.045, 1.100, (92, 100, 122))
    for y in (1.050, 1.096):
        s.round(y, MOON, 3)
    for i in range(38):
        s.poly(star(s.w * (i + 0.5) / 38, s.y(1.073), 7, 4, 0.36), MOON)
    return away(finished(s, im), s, [(0.0, 1.292), (0.050, 1.356), (0.100, 1.430), (0.140, 1.50), (0.152, 1.56)])


def niobara_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (12, 18, 44, 200), 7)
        dust(s, w, h, 60)
        heaven(s, [(60, 60), (110, 90), (90, 140), (140, 180), (70, 200)], ((0, 1), (1, 2), (2, 3), (2, 4)))
    return sleeve_of("1d2a5a", draw, 3)


def niobara_drop():
    def draw(s, w, h):
        dust(s, w, h, 90)
        heaven(s, [(20, 60), (60, 90), (104, 56), (150, 96), (196, 60), (238, 92)], ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5)))
        ribbon(s, [(0, h * 0.90), (w, h * 0.90)], (40, 54, 104), 20, MOON, 2.2, MOON, 12)
    return sleeve_of("1d2a5a", draw, 4, 260, 190)


def niobara_cape():
    w, h = 460, 300
    s = Sheet(w, h, None, 5)
    for i in range(15):
        x = w * (i + 0.5) / 15
        s.pen([(x, 0), (x + 6, h * 0.45), (x - 4, h)], (12, 18, 44, 180), 3.6)
    dust(s, w, h, 190)
    heaven(s, [(40, 220), (90, 180), (140, 230), (190, 170), (240, 240), (300, 180), (350, 230), (410, 190), (230, 110)], ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (3, 8)), MOON, 7)
    s.line([(0, h - 8), (w, h - 8)], MOON, 3).line([(0, h - 16), (w, h - 16)], MOON, 1.4)
    return finished(s, cloth(w, h, (30, 42, 88), 6, 0.2))


# ---- Philomena
def philomena_face():
    return face("cd9b76", (104, 92, 54), brow=(70, 56, 50), arch=0.8, heavy=1.0, age=0.74, smile=0.66, lip=(168, 72, 66), lash=1.25, blush=0.22, shadow=0.18, soft=0.92, seed=89)


def philomena_top():
    s, im, F, B = top("1c5a3c", 35)
    gold = (216, 176, 92)
    folds(s, [[(0.165, 1.44), (0.100, 1.31), (0.010, 1.24)], [(0.175, 1.38), (0.120, 1.25), (0.020, 1.17)], [(0.185, 1.30), (0.150, 1.19), (0.080, 1.12)], [(0.07, 1.20), (0.05, 1.12), (0.05, 1.0)], [(0.14, 1.12), (0.12, 1.05), (0.13, 0.99)]], (8, 40, 28, 220), 3)
    folds(s, [[(0.12, 1.38), (0.09, 1.25), (0.11, 1.12)], [(0.05, 1.38), (0.03, 1.25), (0.05, 1.12)]], (8, 40, 28, 190), 2.6, True)
    for back in (False, True):
        line = s.on([(-0.196, 1.51), (-0.155, 1.420), (-0.080, 1.355), (0, 1.335), (0.080, 1.355), (0.155, 1.420), (0.196, 1.51)], back)
        s.line(smooth(line, 8), (16, 40, 30), 27)
        vine(s, [(x, y + (3 if i % 2 else -3)) for i, (x, y) in enumerate(smooth(line, 3))], gold, 1.8, 11, None, 12)
        for d in (-12.5, 12.5):
            s.line([(x, y + d) for x, y in smooth(line, 8)], gold, 2.4)
    around(s, 1.075, 1.125, (120, 88, 40))
    for y in (1.079, 1.121):
        s.round(y, gold, 3)
    vine(s, [(s.w * i / 18, s.y(1.100) + (5 if i % 2 else -5)) for i in range(19)], gold, 1.7, 8, None, 13)
    im = away(finished(s, im), s, [(0.0, 1.360), (0.078, 1.380), (0.142, 1.436), (0.170, 1.56)])
    return away(im, s, [(0.0, 1.360), (0.078, 1.380), (0.142, 1.436), (0.170, 1.56)], True)


def philomena_stole():
    def draw(s, w, h):
        for x in (12, w - 12):
            s.line([(x, 0), (x, h)], (206, 168, 92), 3)
        for i in range(8):
            y = h * (i + 0.5) / 8
            for k in (-1, 1):
                s.poly(leaf((w * 0.5, y + 12), (w * (0.5 + 0.17 * k), y - 16), 6)[0], (206, 168, 92))
            s.poly(leaf((w * 0.5, y + 14), (w * 0.5, y - 26), 6)[0], (226, 192, 118))
        for i in range(5):
            s.pen([(w * (0.18 + 0.16 * i), 0), (w * (0.15 + 0.16 * i), h * 0.5), (w * (0.19 + 0.16 * i), h)], (190, 176, 146, 150), 3)
    return finished(*(lambda s, g: (draw(s, s.w, s.h), (s, g))[1])(Sheet(150, 480, None, 5), cloth(150, 480, (234, 224, 200), 7, 0.14)))


def philomena_fan():
    """Seen as a half circle around the middle of the lower edge."""
    w, h = 300, 150
    s = Sheet(w, h, None, 5)
    c = (w / 2, h - 2)
    ring = lambda r, a0=4, a1=176, n=40: [(c[0] + math.cos(math.radians(a0 + (a1 - a0) * i / n)) * r, c[1] - math.sin(math.radians(a0 + (a1 - a0) * i / n)) * r) for i in range(n + 1)]
    s.poly(ring(147) + ring(56)[::-1], (26, 92, 62))
    s.poly(ring(56) + ring(10)[::-1], (196, 154, 84))
    for i in range(15):
        a = math.radians(4 + 172 * i / 14)
        s.line([(c[0] + math.cos(a) * 8, c[1] - math.sin(a) * 8), (c[0] + math.cos(a) * 146, c[1] - math.sin(a) * 146)], (12, 54, 38) if i % 2 else (222, 184, 106), 2)
    for i in range(7):
        a = math.radians(16 + 148 * i / 6)
        p, q = [(c[0] + math.cos(a) * r, c[1] - math.sin(a) * r) for r in (70, 128)]
        s.poly(leaf(p, q, 7)[0], (222, 184, 106))
        for k in (-1, 1):
            b = a + 0.13 * k
            s.poly(leaf((c[0] + math.cos(a) * 84, c[1] - math.sin(a) * 84), (c[0] + math.cos(b) * 116, c[1] - math.sin(b) * 116), 4)[0], (206, 166, 88))
    s.line(ring(145), (232, 198, 120), 4)
    s.line(ring(57), (232, 198, 120), 3)
    return s.done()


# ---- Yussef
def yussef_face():
    return face("85563b", (74, 46, 30), brow=(150, 142, 138), heavy=1.45, age=0.8, smile=1.0, grin=1.1, squint=0.42, lip=(140, 72, 64), soft=0.05, seed=97)


def yussef_top():
    s, im, F, B = top("9c2828", 37)
    gold = (222, 172, 82)
    s.poly(F([(-0.066, 0.97), (-0.070, 1.20), (-0.110, 1.56), (0.110, 1.56), (0.070, 1.20), (0.066, 0.97)]), (228, 206, 158))
    folds(s, [[(0.018, 1.30), (0.016, 1.15), (0.018, 0.98)], [(0.044, 1.34), (0.040, 1.15), (0.044, 0.98)]], (166, 140, 96, 210), 2.4)
    for k in (-1, 1):
        q = ribbon(s, F([(k * 0.092, 0.97), (k * 0.096, 1.20), (k * 0.124, 1.40), (k * 0.166, 1.56)]), (122, 40, 34), 33, gold, 2.6)
        ornament(s, q[::4], gold, 2.1, 15, 17)
        folds(s, [[(0.16, 1.36), (0.14, 1.2), (0.15, 1.0)]], (72, 14, 18, 210))
        s.line(B([(k * 0.070, 0.98), (k * 0.060, 1.20), (k * 0.100, 1.44)]), (72, 14, 18), 2.4)
    around(s, 1.035, 1.120, (206, 156, 56))
    for y in (1.050, 1.072, 1.096):
        s.round(y, (142, 98, 30), 2.4)
    return away(finished(s, im), s, [(0.0, 1.285), (0.038, 1.40), (0.086, 1.56)])


def yussef_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (72, 14, 18, 210), 7, 0.0, 0.72)
        ribbon(s, [(0, h * 0.87), (w, h * 0.87)], (122, 40, 34), 44, (222, 172, 82), 3)
        ornament(s, [(0, h * 0.87), (w, h * 0.87)], (222, 172, 82), 2.4, 17, 22)
        s.box(0, h * 0.945, w, h * 0.06, (206, 156, 56))
    return sleeve_of("9c2828", draw, 8)


def yussef_shawl():
    def draw(s, w, h):
        for x in (14, w - 14):
            s.line([(x, 0), (x, h)], (54, 30, 84), 16).line([(x, 0), (x, h)], (206, 160, 92), 3)
        for i in range(9):
            y = h * (i + 0.5) / 9
            s.line([(26, y - 17), (w / 2, y + 7), (w - 26, y - 17)], (140, 104, 176), 3)
            s.poly(star(w / 2, y + 2, 9, 4, 0.5), (206, 160, 92))
            for k in (-1, 1):
                s.dot(w / 2 + k * w * 0.24, y + 9, 4, (206, 160, 92))
    return finished(*(lambda s, g: (draw(s, s.w, s.h), (s, g))[1])(Sheet(140, 460, None, 5), cloth(140, 460, (90, 58, 128), 7, 0.2)))


# ---- Zankoku
def zankoku_face():
    return face("d8a37c", (58, 40, 32), brow=(44, 40, 44), heavy=1.75, arch=0.2, age=0.66, smile=1.0, grin=1.25, squint=0.86, lip=(172, 92, 78), stubble=(96, 92, 94), beard="goatee", thick=0.9, blush=0.22, soft=0.05, seed=101)


def zankoku_top():
    s, im, F, B = top("33346b", 39)
    gold = (206, 162, 86)
    r = np.random.default_rng(4).random
    for back in (False, True):
        for x, y, a in ((-0.150, 1.10, 1.1), (-0.110, 1.24, 0.6), (-0.155, 1.36, 1.0), (0.110, 1.14, 2.0), (0.150, 1.28, 1.8), (0.120, 1.40, 2.4), (0.060, 1.05, 1.6), (-0.055, 1.05, 1.4)) + (((0.0, 1.20, 1.5), (0.03, 1.36, 1.2), (-0.05, 1.42, 1.9)) if back else ()):
            p = np.array(s.at(x, y, back))
            q = p + np.array([math.cos(a), -math.sin(a)]) * 40
            twig(s, [tuple(p), tuple((p + q) / 2 + np.array([5, 3])), tuple(q)], gold, 10)
            flower(s, *p, 9, 5, (226, 188, 112), (150, 60, 50))
    red = (118, 32, 44)
    folds(s, [[(0.16, 1.34), (0.14, 1.2), (0.15, 1.0)]], (20, 20, 48, 210))
    for a, b, c in (((-0.176, 1.56), (-0.075, 1.36), (0.040, 1.18)), ((0.176, 1.56), (0.070, 1.36), (-0.050, 1.17))):
        q = ribbon(s, F([a, b, c]), red, 27, gold, 2.2)
        ornament(s, q[::4], gold, 1.8, 11, 16)
    around(s, 1.030, 1.150, (142, 104, 66))
    for y in (1.034, 1.146):
        s.round(y, (74, 50, 32), 4)
    for y in (1.060, 1.090, 1.118):
        s.round(y, (186, 146, 98), 2.2)
    return away(finished(s, im), s, [(0.0, 1.300), (0.056, 1.390), (0.138, 1.56)])


def zankoku_sleeve():
    def draw(s, w, h):
        creases(s, w, h, (20, 20, 48, 210), 7, 0.0, 0.78)
        for x, y in ((0.30, 0.16), (0.66, 0.30), (0.36, 0.48), (0.66, 0.64)):
            twig(s, [(w * x, h * y), (w * x + 12, h * y - 18), (w * x + 6, h * y - 38)], (206, 162, 86), 10)
            flower(s, w * x, h * y, 10, 5, (226, 188, 112), (150, 60, 50))
        q = ribbon(s, [(0, h * 0.885), (w, h * 0.885)], (118, 32, 44), 36, (206, 162, 86), 2.6)
        ornament(s, [(0, h * 0.885), (w, h * 0.885)], (206, 162, 86), 2.2, 14, 20)
    return sleeve_of("33346b", draw, 8)


DRAWN = [nonica_face, nonica_top, nonica_sleeve, nonica_drop, nonica_shawl, belzora_face, belzora_top, belzora_collar, belzora_sleeve, belzora_drop, matteo_face, matteo_top, matteo_sleeve,
         alrik_face, alrik_top, alrik_mantle, alrik_sleeve, valjeri_face, valjeri_top, valjeri_collar, valjeri_cameo, valjeri_sleeve, valjeri_drop,
         karokkoli_face, karokkoli_top, karokkoli_sleeve, knoelle_face, knoelle_top, knoelle_sleeve, alev_face, alev_top, alev_collar, alev_sleeve, korisande_face, korisande_top, korisande_sleeve,
         ouo_face, ouo_top, ouo_sleeve_r, ouo_sleeve_l, ouo_drop_r, ouo_drop_l, phex_face, phex_top, phex_sleeve, phex_cape, bery_face, bery_top, bery_sleeve, hybranes_face, hybranes_top, jora_face, jora_top, jora_sleeve,
         lamea_face, lamea_top, lamea_sleeve, lamea_drop, niobara_face, niobara_top, niobara_sleeve, niobara_drop, niobara_cape, philomena_face, philomena_top, philomena_stole, philomena_fan,
         yussef_face, yussef_top, yussef_sleeve, yussef_shawl, zankoku_face, zankoku_top, zankoku_sleeve]


def drawn(name):
    return globals()[name]()


def guests():
    """Every picture has nothing to do with the others, so several are drawn at a time."""
    names = [f.__name__ for f in DRAWN]
    if "--only" in sys.argv:
        some = sys.argv[sys.argv.index("--only") + 1].split(",")
        names = [n for n in names if any(n.startswith(k) for k in some)]
    with ProcessPoolExecutor(min(8, max(2, (os.cpu_count() or 4) // 2))) as crew:
        ready = list(crew.map(drawn, names))
    return [(n, im.width, im.height, lambda im=im: im) for n, im in zip(names, ready)]


if __name__ == "__main__":
    P.main(guests, os.path.join(FPS, "model", "guests.webp"), os.path.join(HERE, "guests.json"), 2048, 6144, 90)
