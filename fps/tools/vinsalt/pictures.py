# Whatever is flat in the tailor's house on storey 66: portraits, posters, maps,
# rugs, patterns, paintings in the cave. One sheet, fps/model/vinsalt.webp, and
# the places on it in pictures.json next to this file.
#
# The portraits and posters come from the originals of the player, which stay on
# their own computer in fps/easteregg. They are scaled down here and redrawn with
# ink and flat tones. Without them the old sheet keeps those places.
#
#   python fps/tools/vinsalt/pictures.py [--show folder]
import json, math, os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FPS = os.path.dirname(os.path.dirname(HERE))
OLD = os.path.join(FPS, "easteregg")
OUT = os.path.join(FPS, "model", "vinsalt.webp")
PLAN = os.path.join(HERE, "pictures.json")
SIDE, TALL, GAP, FINE = 2048, 3072, 8, 4
FONTS = "C:/Windows/Fonts/"
INK = (44, 30, 26)
GOLD, CREAM, NIGHT, WINE = (222, 172, 82), (240, 228, 200), (27, 33, 72), (122, 26, 38)
TAU = math.pi * 2


def noise(w, h, cells, seed):
    """Soft clouds between 0 and 1, several sizes on top of each other."""
    luck, all_, sum_ = np.random.default_rng(seed), np.zeros((h, w), np.float32), 0.0
    for n, k in cells:
        grid = luck.random((max(2, round(h / w * n) + 2), n + 2)).astype(np.float32)
        all_ += cv2.resize(grid, (w, h), interpolation=cv2.INTER_CUBIC) * k
        sum_ += k
    return np.clip(all_ / sum_, 0, 1)


def smooth(points, fine=8, closed=False):
    """A line through all points."""
    p, n, out = [np.array(q, float) for q in points], len(points), []
    at = (lambda i: p[i % n]) if closed else (lambda i: p[max(0, min(n - 1, i))])
    for i in range(n if closed else n - 1):
        a, b, c, d = at(i - 1), at(i), at(i + 1), at(i + 2)
        for k in range(fine):
            t = k / fine
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return [tuple(q) for q in out]


class Sheet:
    """A drawing in pixels of the finished picture, made four times as fine."""

    def __init__(self, w, h, ground=None, seed=1):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * FINE, h * FINE), (*ground, 255) if ground else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im, "RGBA")
        self.luck = np.random.default_rng(seed)

    def up(self, pts):
        return [(x * FINE, y * FINE) for x, y in pts]

    def poly(self, pts, c, edge=None, wide=1.0):
        self.d.polygon(self.up(pts), fill=c)
        if edge:
            self.line(list(pts) + [pts[0]], edge, wide)
        return self

    def line(self, pts, c, wide=1.0):
        q = self.up(pts)
        w = max(1, round(wide * FINE))
        self.d.line(q, fill=c, width=w, joint="curve")
        if w > 3:
            for x, y in (q[0], q[-1]):
                self.d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=c)
        return self

    def pen(self, pts, c, wide=1.6, thin=0.3):
        """A stroke of a quill: it swells in the middle and ends in a point."""
        n = len(pts)
        for i in range(n - 1):
            k = math.sin(math.pi * (i + 0.5) / (n - 1)) if n > 2 else 1
            self.line(pts[i:i + 2], c, thin + (wide - thin) * k)
        return self

    def dot(self, x, y, r, c, edge=None, wide=1.0, ry=None):
        ry = r if ry is None else ry
        self.d.ellipse([(x - r) * FINE, (y - ry) * FINE, (x + r) * FINE, (y + ry) * FINE], fill=c, outline=edge, width=round(wide * FINE) if edge else 0)
        return self

    def box(self, x, y, w, h, c, edge=None, wide=1.0):
        self.d.rectangle([x * FINE, y * FINE, (x + w) * FINE, (y + h) * FINE], fill=c, outline=edge, width=round(wide * FINE) if edge else 0)
        return self

    def text(self, s, x, y, size, c, font="segoesc.ttf", mid=True, turn=0.0):
        f = ImageFont.truetype(FONTS + font, round(size * FINE))
        a, b, p, q = f.getbbox(s)
        im = Image.new("RGBA", (p - a + 20, q - b + 20), (*c[:3], 0))
        ImageDraw.Draw(im).text((10 - a, 10 - b), s, font=f, fill=c)
        if turn:
            im = im.rotate(turn, expand=True, resample=Image.BICUBIC)
        self.im.alpha_composite(im, (max(0, round(x * FINE - (im.width / 2 if mid else 10))), max(0, round(y * FINE - im.height / 2))))
        return self

    def scrawl(self, x, y, w, c, size=5.0, wide=0.8):
        """A line of handwriting that nobody can read."""
        at, r = x, self.luck.random
        while at < x + w - size:
            n = int(3 + r() * 6)
            pts = [(at + i * size * 0.42, y - (0 if i % 2 else size * (0.35 + 0.5 * r()) * (1.9 if r() < 0.2 else 1)) + (size * 0.8 if r() < 0.08 else 0)) for i in range(n * 2)]
            self.line(smooth([p for p in pts if p[0] < x + w], 3), c, wide)
            at += n * size * 0.84 + size * 0.9
        return self

    def done(self, rough=0.0, seed=3):
        im = self.im.resize((self.w, self.h), Image.BOX)
        if rough:
            a = np.asarray(im).astype(np.float32)
            a[..., :3] *= (1 - rough / 2 + rough * noise(self.w, self.h, [(6, 1), (40, 0.6), (200, 0.5)], seed))[..., None]
            im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
        return im


def parchment(w, h, seed=1, hue=(221, 197, 148), torn=3.0, burnt=0.45):
    n = noise(w, h, [(4, 1), (12, 0.7), (60, 0.35)], seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    rim = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y))
    k = (0.80 + 0.32 * n) * (1 - burnt * np.exp(-rim / (min(w, h) * 0.05)) * (0.5 + n))
    a = np.dstack([np.clip(k * c, 0, 255) for c in hue] + [np.clip((rim - torn * noise(w, h, [(30, 1), (80, 0.6)], seed + 9)) * 255, 0, 255)])
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def on(ground, sheet):
    ground = ground.copy()
    a = np.asarray(ground)[..., 3]
    ground.alpha_composite(sheet if isinstance(sheet, Image.Image) else sheet.done())
    b = np.array(ground)
    b[..., 3] = np.minimum(b[..., 3], a) if a.min() < 255 else b[..., 3]
    return Image.fromarray(b, "RGBA")


# ---- Pictures of the player, redrawn
def redrawn(name, w, h, crop=None, tones=7, ink=0.9, life=1.12, blur=1.0, alpha=None):
    path = next((os.path.join(OLD, f) for f in os.listdir(OLD) if f.startswith(name)), None) if os.path.isdir(OLD) else None
    if not path:
        return None
    im = Image.open(path).convert("RGB")
    if crop:
        im = im.crop([round(c * s) for c, s in zip(crop, (im.width, im.height) * 2)])
    k = max(w / im.width, h / im.height)
    a, b = im.width * k, im.height * k
    im = im.resize((round(a * 2), round(b * 2)), Image.LANCZOS)
    x, y = (im.width - 2 * w) // 2, (im.height - 2 * h) // 3
    p = cv2.cvtColor(np.asarray(im.crop((x, y, x + 2 * w, y + 2 * h))), cv2.COLOR_RGB2BGR)
    q = p
    for _ in range(4):
        q = cv2.bilateralFilter(q, 9, 34, 7)
    lab = cv2.cvtColor(q.astype(np.float32) / 255, cv2.COLOR_BGR2LAB)
    # Flat steps of light with a soft edge between them.
    l = lab[..., 0] / 100 * tones
    f = l - np.floor(l)
    lab[..., 0] = np.clip((np.floor(l) + 1 / (1 + np.exp(-(f - 0.5) * 11))) / tones * 100 * 1.02 + 1, 0, 100)
    lab[..., 1:] *= life
    out = np.clip(cv2.cvtColor(lab, cv2.COLOR_LAB2BGR), 0, 1)
    # Ink where light changes, from the difference of two soft pictures.
    g = cv2.cvtColor(cv2.bilateralFilter(p, 7, 28, 5), cv2.COLOR_BGR2GRAY).astype(np.float32) / 255
    d = cv2.GaussianBlur(g, (0, 0), blur) - 0.985 * cv2.GaussianBlur(g, (0, 0), blur * 1.7)
    line = np.where(d > 0.002, 1.0, 1 + np.tanh((d - 0.002) * 60))
    line = cv2.GaussianBlur(line.astype(np.float32), (0, 0), 0.6)
    out = out * (1 - ink * (1 - np.clip(line, 0, 1)))[..., None]
    out = cv2.resize(np.clip(out, 0, 1).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
    rgba = cv2.cvtColor((out * 255).astype(np.uint8), cv2.COLOR_BGR2RGBA)
    return Image.fromarray(rgba, "RGBA")


# ---- Motifs
def leaf(a, b, wide, bend=0.0, n=9):
    """A slim leaf or feather from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    way = b - a
    side = np.array([-way[1], way[0]])
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        m = a + way * t + side * bend * math.sin(math.pi * t)
        w = wide * (math.sin(math.pi * min(1, t * 0.92 + 0.04)) ** 0.75)
        s = side / (np.linalg.norm(side) or 1) * w
        left.append(tuple(m + s))
        right.append(tuple(m - s))
    return left + right[::-1], [tuple(a + way * i / n * 0.9 + side * bend * math.sin(math.pi * i / n * 0.9)) for i in range(n + 1)]


def phoenix():
    """Rising with spread wings, two units wide. Lists of outlines with their part and its vein, back to front. y points down."""
    parts = []
    for k in (-1, 1):
        for i in range(9):
            t = i / 8
            root = (k * (0.10 + 0.44 * (1 - t) ** 0.9), -0.16 - 0.36 * (1 - t))
            a = math.radians(98 - 118 * t - 8)
            l = 0.80 - 0.34 * t + 0.06 * math.sin(t * 9)
            tip = (root[0] + k * math.cos(a) * l * 0.92 + k * 0.14 * (1 - t), root[1] - math.sin(a) * l)
            parts.append(("feather", *leaf(root, tip, 0.055 - 0.01 * t, 0.10 * k)))
        for i in range(7):
            t = i / 6
            root = (k * (0.09 + 0.42 * (1 - t)), -0.15 - 0.33 * (1 - t))
            a = math.radians(84 - 112 * t)
            l = 0.40 - 0.13 * t
            parts.append(("covert", *leaf(root, (root[0] + k * math.cos(a) * l, root[1] - math.sin(a) * l), 0.045, 0.08 * k)))
        arm = smooth([(k * 0.07, -0.05), (k * 0.17, -0.20), (k * 0.36, -0.36), (k * 0.56, -0.56), (k * 0.60, -0.66), (k * 0.50, -0.60), (k * 0.30, -0.44), (k * 0.10, -0.32)], 6, True)
        parts.append(("arm", arm, []))
    for i, x in ((0, -0.62), (4, 0.62), (1, -0.32), (3, 0.32), (2, 0.0)):
        far = 1.18 - 0.16 * abs(i - 2)
        mid = smooth([(x * 0.05, 0.22), (x * 0.30 + 0.05 * (i % 2 * 2 - 1), 0.52), (x * 0.72, 0.52 + (far - 0.5) * 0.55), (x + 0.09 * (1 if x >= 0 else -1), far)], 8)
        w = [0.028 + 0.016 * math.sin(math.pi * j / (len(mid) - 1)) for j in range(len(mid))]
        l, r = [], []
        for j, p in enumerate(mid):
            q = np.array(mid[min(j + 1, len(mid) - 1)]) - np.array(mid[max(j - 1, 0)])
            s = np.array([-q[1], q[0]]) / (np.linalg.norm(q) or 1) * w[j]
            l.append(tuple(np.array(p) + s))
            r.append(tuple(np.array(p) - s))
        parts.append(("plume", l + r[::-1], mid))
        e = mid[-1]
        parts.append(("eye", smooth([(e[0], e[1] - 0.10), (e[0] + 0.075, e[1] + 0.02), (e[0], e[1] + 0.12), (e[0] - 0.075, e[1] + 0.02)], 6, True), []))
        parts.append(("pupil", smooth([(e[0], e[1] - 0.03), (e[0] + 0.03, e[1] + 0.025), (e[0], e[1] + 0.07), (e[0] - 0.03, e[1] + 0.025)], 5, True), []))
    parts.append(("body", smooth([(-0.05, -0.44), (0.06, -0.40), (0.15, -0.16), (0.13, 0.08), (0.0, 0.30), (-0.13, 0.08), (-0.15, -0.16), (-0.10, -0.32)], 8, True), []))
    for j in range(4):
        for i in range(4 - j % 2):
            x, y = (i - 1.5 + (j % 2) * 0.5) * 0.062, -0.16 + j * 0.085
            parts.append(("scale", smooth([(x - 0.03, y), (x, y + 0.05), (x + 0.03, y)], 4), []))
    for a in (112, 88, 64):
        r = math.radians(a)
        parts.append(("crest", *leaf((-0.05, -0.66), (-0.05 + math.cos(r) * 0.22, -0.66 - math.sin(r) * 0.22), 0.02, 0.1)))
    parts.append(("head", smooth([(0.04, -0.40), (0.07, -0.54), (0.02, -0.68), (-0.08, -0.72), (-0.15, -0.65), (-0.10, -0.56), (-0.09, -0.48), (-0.08, -0.40)], 7, True), []))
    parts.append(("beak", smooth([(-0.13, -0.68), (-0.24, -0.64), (-0.235, -0.585), (-0.13, -0.60)], 5, True), []))
    parts.append(("dot", [(-0.095, -0.655)], []))
    return parts


def bird(s, x, y, k, tones, edge, wide=1.0, only=None, turn=0.0):
    c, n = math.cos(turn), math.sin(turn)
    at = lambda q: [(x + (a * c - b * n) * k, y + (a * n + b * c) * k) for a, b in q]
    for part, line, vein in phoenix():
        if only and not only(part, line):
            continue
        if part == "dot":
            s.dot(*at(line)[0], 0.022 * k, edge)
        elif part == "scale":
            s.line(at(line), edge, wide * 0.7)
        else:
            s.poly(at(line), tones.get(part, tones["feather"]), edge, wide)
            if vein and part in ("feather", "covert", "plume"):
                s.line(at(vein), edge, wide * 0.6)


def spiral(x, y, r, turns=1.6, start=0.0, way=1, n=26):
    return [(x + math.cos(start + way * TAU * turns * i / n) * r * (1 - i / n * 0.86), y + math.sin(start + way * TAU * turns * i / n) * r * (1 - i / n * 0.86)) for i in range(n + 1)]


def vine(s, pts, c, wide=1.4, size=9.0, leafy=None, gap=15.0, curl=True, tendril=True):
    """A stem with leaves and curls to both sides."""
    line = smooth(pts, 10)
    s.line(line, c, wide)
    far, k = 0.0, 1
    for i in range(1, len(line)):
        a, b = np.array(line[i - 1]), np.array(line[i])
        far += np.linalg.norm(b - a)
        if far > gap:
            far, k = 0.0, -k
            w = (b - a) / (np.linalg.norm(b - a) or 1)
            q = np.array([-w[1], w[0]]) * k
            tip = b + (q * 0.9 + w * 0.7) * size
            s.poly(leaf(b, tip, size * 0.27, 0.12 * k)[0], leafy or c)
            if curl:
                m = b - q * size * 0.62 + w * size * 0.2
                a0 = math.atan2(*(b - m)[::-1])
                s.line(spiral(m[0], m[1], size * 0.62, 1.2, a0, k), c, wide * 0.7)


def star(x, y, r, n=8, inner=0.38, turn=0.0):
    return [(x + math.cos(turn - math.pi / 2 + math.pi * i / n) * r * (1 if i % 2 == 0 else inner), y + math.sin(turn - math.pi / 2 + math.pi * i / n) * r * (1 if i % 2 == 0 else inner)) for i in range(2 * n)]


def scissors(s, x, y, k, steel, grip, edge, wide=1.0, gap=16.0, turn=0.0):
    """Open shears with their points up."""
    for m in (-1, 1):
        a = math.radians(gap / 2 * m) + turn
        at = lambda q: [(x + (u * math.cos(a) - v * math.sin(a)) * k, y + (u * math.sin(a) + v * math.cos(a)) * k) for u, v in q]
        s.line(at(smooth([(0, 0.0), (-0.05 * m, 0.24), (-0.14 * m, 0.40)], 6)), edge, k * 0.10)
        s.line(at(smooth([(0, 0.0), (-0.05 * m, 0.24), (-0.14 * m, 0.40)], 6)), grip, k * 0.065)
        ring = at([(-0.20 * m + math.cos(TAU * i / 20) * 0.135, 0.56 + math.sin(TAU * i / 20) * 0.18) for i in range(21)])
        s.line(ring, edge, k * 0.085)
        s.line(ring, grip, k * 0.052)
        s.poly(at([(-0.045 * m, 0.08), (-0.055 * m, -0.05), (-0.02 * m, -1.0), (0.03 * m, -0.6), (0.06 * m, 0.0)]), steel, edge, wide)
    s.dot(x, y, k * 0.05, grip, edge, wide)


def mirrored(im, both=True):
    """The upper left quarter on all sides."""
    a = np.array(im)
    a[:, a.shape[1] - a.shape[1] // 2:] = a[:, :a.shape[1] // 2][:, ::-1]
    if both:
        a[a.shape[0] - a.shape[0] // 2:] = a[:a.shape[0] // 2][::-1]
    return Image.fromarray(a, "RGBA")


def hand(x, y, r, turn, k=1, seed=0):
    """Outlines of a small hand with four fingers and a thumb."""
    luck, out = np.random.default_rng(seed), []
    c, n = math.cos(turn), math.sin(turn)
    at = lambda q: [(x + (a * k * c - b * n) * r, y + (a * k * n + b * c) * r) for a, b in q]
    palm = smooth([(-0.36, 0.42), (-0.42, 0.0), (-0.34, -0.36), (0.0, -0.44), (0.32, -0.34), (0.40, 0.02), (0.28, 0.42), (0.0, 0.52)], 6, True)
    out.append(at(palm))
    for a, root, l in ((-24, (-0.31, -0.32), 0.52), (-7, (-0.10, -0.42), 0.64), (7, (0.11, -0.41), 0.60), (24, (0.31, -0.30), 0.46), (66, (0.36, 0.10), 0.46)):
        q = math.radians(a + luck.normal(0, 3))
        l *= 0.92 + 0.16 * luck.random()
        tip = (root[0] + math.sin(q) * l, root[1] - math.cos(q) * l)
        out.append(at(smooth([(root[0] - 0.085 * math.cos(q), root[1] - 0.085 * math.sin(q)), (tip[0] - 0.075 * math.cos(q), tip[1] - 0.075 * math.sin(q)), (tip[0] + 0.05 * math.sin(q), tip[1] - 0.09 * math.cos(q)), (tip[0] + 0.075 * math.cos(q), tip[1] + 0.075 * math.sin(q)), (root[0] + 0.085 * math.cos(q), root[1] + 0.085 * math.sin(q))], 5, True)))
    return out


BOAR = [(-1.0, 0.10), (-0.98, -0.06), (-0.80, -0.16), (-0.70, -0.30), (-0.62, -0.42), (-0.56, -0.30), (-0.38, -0.44), (0.0, -0.52), (0.42, -0.46), (0.74, -0.30), (0.86, -0.10), (0.80, 0.12), (0.70, 0.30), (0.72, 0.62), (0.60, 0.62), (0.52, 0.34), (0.40, 0.26), (0.38, 0.62), (0.26, 0.62), (0.22, 0.24), (-0.20, 0.22), (-0.24, 0.62), (-0.36, 0.62), (-0.36, 0.22), (-0.46, 0.60), (-0.58, 0.58), (-0.54, 0.16), (-0.70, 0.16), (-0.84, 0.18)]


def rough(im, seed=1, far=3.0, holes=0.35):
    """Paint that a finger or a bunch of moss has put on a rough ground."""
    a = np.array(im)
    h, w = a.shape[:2]
    u = (noise(w, h, [(24, 1), (60, 0.7)], seed) - 0.5) * far * 2
    v = (noise(w, h, [(24, 1), (60, 0.7)], seed + 1) - 0.5) * far * 2
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = cv2.remap(a, x + u, y + v, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    n = noise(w, h, [(30, 0.7), (90, 1), (220, 0.8)], seed + 2)
    a[..., 3] = (a[..., 3] * np.clip((n - holes * 0.62) * 6 + 0.35, 0, 1)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


# ---- The pictures
def world():
    w, h = 700, 512
    s = Sheet(w, h, seed=4)
    sea, land, blue = (96, 128, 128, 70), (150, 104, 48, 50), (58, 92, 112)
    west = smooth([(214, 36), (196, 74), (208, 108), (178, 130), (146, 128), (138, 160), (168, 176), (176, 204), (150, 226), (112, 236), (96, 270), (122, 292), (160, 288), (188, 306), (190, 344), (222, 372), (262, 366), (290, 390), (336, 398), (372, 380), (398, 404), (440, 400), (468, 372), (512, 380), (548, 352), (540, 316), (562, 288), (548, 250), (572, 216), (560, 176), (580, 140), (556, 100), (520, 84), (500, 52), (440, 40), (380, 52), (320, 34), (262, 46)], 8, True)
    s.box(20, 20, w - 40, h - 40, sea)
    for r in (15, 9, 4):
        s.line(west + west[:1], (58, 92, 112, 60), r)
    s.poly(west, (226, 204, 156, 255), INK, 2.0)
    s.poly(west, land)
    isles = [smooth([(612, 330), (640, 310), (664, 330), (660, 370), (636, 398), (610, 380)], 8, True)] + [smooth([(x + math.cos(a) * r * (0.8 + 0.4 * math.sin(a * 3 + x)), y + math.sin(a) * r * 0.7) for a in np.linspace(0, TAU, 8)[:-1]], 6, True) for x, y, r in ((70, 330, 22), (110, 366, 13), (62, 380, 10), (268, 440, 16), (330, 452, 9), (640, 120, 15), (60, 150, 12))]
    for i in isles:
        s.line(i + i[:1], (58, 92, 112, 60), 8)
        s.poly(i, (222, 196, 146, 255), INK, 1.6)
    luck = np.random.default_rng(8)
    hills = [(300 + i * 23 + luck.normal(0, 5), 150 + 34 * math.sin(i * 0.8) + luck.normal(0, 6)) for i in range(9)] + [(420 + i * 17, 296 - i * 11 + luck.normal(0, 5)) for i in range(6)] + [(222 + i * 15, 252 + i * 8 + luck.normal(0, 4)) for i in range(4)]
    for x, y in sorted(hills, key=lambda p: p[1]):
        r = 11 + 7 * luck.random()
        s.poly([(x - r, y), (x - r * 0.1, y - r * 1.5), (x + r * 0.95, y)], (206, 178, 126, 255))
        s.poly([(x - r * 0.1, y - r * 1.5), (x + r * 0.95, y), (x + r * 0.1, y)], (120, 88, 58, 150))
        s.line([(x - r, y), (x - r * 0.1, y - r * 1.5), (x + r * 0.95, y)], INK, 1.3)
    for i in range(46):
        a, b = (468, 178) if i < 24 else (330, 330)
        x, y = a + luck.normal(0, 26), b + luck.normal(0, 15)
        s.line([(x, y + 7), (x, y)], INK, 1.0).dot(x, y - 2, 4.6, (98, 118, 66, 255), INK, 1.0)
    for r in ([(330, 128), (322, 176), (288, 208), (240, 210), (176, 204)], [(440, 274), (416, 316), (380, 340), (372, 380)], [(500, 236), (530, 246), (548, 250)]):
        s.line(smooth(r, 8), blue, 2.0)
    towns = [("Vinsalt", 246, 196, 1), ("Jasbidari", 392, 246, 0), ("Maraskan", 636, 352, 0), ("Tasfallenstein", 498, 122, 0)]
    for name, x, y, big in towns:
        for k in ((-9, 7), (0, 13), (9, 8)) if big else ((-5, 5), (4, 8)):
            s.box(x + k[0] - 3.5, y - k[1], 7, k[1], (236, 220, 180, 255), INK, 1.1)
            s.poly([(x + k[0] - 5, y - k[1]), (x + k[0], y - k[1] - 7), (x + k[0] + 5, y - k[1])], (158, 62, 44, 255), INK, 1.0)
        s.text(name, x - (22 if big else 0), y + (-37 if big else 11), 17 if big else 13, (74, 26, 22), "segoesc.ttf")
    # The way of a restless life, and a cross at its end.
    route = smooth([(250, 184), (292, 226), (344, 232), (388, 236), (430, 206), (456, 150), (496, 112), (548, 176), (596, 250), (632, 330), (600, 420), (520, 442), (430, 440), (352, 420), (252, 412), (150, 394), (86, 336)], 14)
    for i in range(0, len(route) - 3, 6):
        s.line(route[i:i + 4], (166, 32, 28), 2.2)
    for k in (-1, 1):
        s.line([(72 - 9 * k, 322), (72 + 9 * k, 340)], (166, 32, 28), 3.6)
    s.text("Quell der Wünsche?", 98, 306, 12, (120, 26, 24), "segoesc.ttf", turn=5)
    # Rose of the winds, a ship, a serpent.
    x, y = 610, 446
    s.dot(x, y, 34, None, INK, 1.2)
    s.poly(star(x, y, 38, 8, 0.36), (206, 160, 82, 255), INK, 1.1).poly(star(x, y, 38, 4, 0.2), (150, 46, 38, 255), INK, 1.1)
    s.text("N", x, y - 47, 13, INK, "segoesc.ttf")
    s.poly([(420, 470), (430, 482), (462, 482), (474, 466)], (128, 84, 48, 255), INK, 1.3)
    for a, b in ((434, 438), (452, 446)):
        s.line([(a + 5, 470), (a + 5, b - 6)], INK, 1.4).poly(smooth([(a + 5, b), (a + 22, b + 8), (a + 20, 466), (a + 5, 466)], 5, True), (236, 224, 196, 255), INK, 1.1)
    for i in range(3):
        a = 172 + i * 26
        s.line([(a + 12 * math.cos(q), 470 - 15 * math.sin(q)) for q in np.linspace(0, math.pi, 12)], (64, 92, 82), 5)
    s.poly(smooth([(160, 470), (152, 448), (136, 442), (128, 450), (144, 456), (150, 470)], 5, True), (64, 92, 82, 255), INK, 1.1)
    s.box(12, 12, w - 24, h - 24, None, INK, 1.4).box(17, 17, w - 34, h - 34, None, (134, 84, 40), 2.4)
    s.text("Wo ich war und wo ich lieber nicht mehr hin will", 330, 28, 15, (74, 26, 22), "segoesc.ttf")
    return on(parchment(w, h, 5), s)


def chart():
    n = 330
    s = Sheet(n, n, seed=6)
    c = n / 2
    s.dot(c, c, 162, NIGHT, GOLD, 3.0)
    luck = np.random.default_rng(3)
    for r in (146, 104, 62):
        s.dot(c, c, r, None, (*GOLD, 180), 1.0)
    for i in range(24):
        a = TAU * i / 24
        s.line([(c + math.cos(a) * 146, c + math.sin(a) * 146), (c + math.cos(a) * (156 if i % 2 else 160), c + math.sin(a) * (156 if i % 2 else 160))], GOLD, 1.2)
        if i % 2 == 0:
            s.line([(c + math.cos(a) * 30, c + math.sin(a) * 30), (c + math.cos(a) * 146, c + math.sin(a) * 146)], (*GOLD, 90), 0.7)
    for i in range(170):
        a, r = luck.random() * TAU, 150 * math.sqrt(luck.random())
        s.dot(c + math.cos(a) * r, c + math.sin(a) * r, 0.5 + luck.random() ** 3 * 1.4, (*CREAM, 220))
    for k in range(9):
        a, r = TAU * k / 9 + 0.3, 84 + 26 * (k % 2)
        x, y = c + math.cos(a) * r, c + math.sin(a) * r
        q = [(x + luck.normal(0, 15), y + luck.normal(0, 15)) for _ in range(5)]
        s.line(q, (*GOLD, 210), 0.9)
        for p in q:
            s.poly(star(*p, 4.2, 4, 0.3), CREAM)
    for i in range(8):
        a = TAU * i / 8 - math.pi / 2
        x, y, k = c + math.cos(a) * 125, c + math.sin(a) * 125, math.cos(TAU * i / 8)
        s.dot(x, y, 8, CREAM if k > -0.98 else (50, 56, 96), GOLD, 1.0)
        if 0 < i < 8 and abs(k) < 0.98:
            s.dot(x + (4 if i < 4 else -4) * (1 + k * 0.6), y, 7.4, NIGHT)
    s.poly(star(c, c, 34, 12, 0.6), GOLD, INK, 1.0).dot(c, c, 17, (240, 200, 110), INK, 1.0)
    for x in (-6, 6):
        s.dot(c + x, c - 3, 1.7, INK)
    s.line(smooth([(c - 6, c + 6), (c, c + 9), (c + 6, c + 6)], 5), INK, 1.3)
    return s.done(0.12)


def pattern(kind):
    w, h = 250, 330
    s = Sheet(w, h, seed=11 + kind)
    red, ink = (176, 52, 44), (58, 46, 44)
    shapes = [[[(40, 40), (92, 30), (104, 62), (128, 74), (126, 190), (46, 196), (34, 120)], [(160, 46), (206, 42), (226, 84), (214, 178), (168, 186), (150, 108)], [(40, 226), (120, 214), (204, 232), (212, 262), (122, 250), (44, 262)], [(52, 284), (190, 280), (194, 304), (50, 308)]],
        [[(30, 60), (112, 30), (208, 54), (220, 110), (168, 268), (120, 296), (76, 270)], [(46, 296), (82, 290), (90, 314), (44, 318)], [(164, 292), (214, 288), (218, 314), (160, 316)]]][kind]
    for i, q in enumerate(shapes):
        line = smooth(q, 7, True)
        s.line(line + line[:1], ink, 1.7)
        c = np.mean(line, 0)
        inner = [tuple(c + (np.array(p) - c) * 0.90) for p in line]
        for j in range(0, len(inner) - 1, 2):
            s.line(inner[j:j + 2], red, 1.0)
        far = (max(p[1] for p in line) - min(p[1] for p in line)) * 0.3
        s.line([(c[0], c[1] - far), (c[0], c[1] + far)], ink, 0.9).poly([(c[0] - 3, c[1] - far), (c[0], c[1] - far - 7), (c[0] + 3, c[1] - far)], ink)
        s.text(str(i + 1 + kind * 4), c[0] + 14, c[1], 15, ink, "segoesc.ttf")
        for j in range(3, len(line), 11):
            p, o = np.array(line[j]), c
            u = (p - o) / np.linalg.norm(p - o)
            s.line([tuple(p), tuple(p - u * 6)], ink, 1.2)
    s.scrawl(24, 20, 90, ink, 4.5)
    return on(parchment(w, h, 20 + kind, (214, 190, 146), 2.0, 0.25), s)


def gown(s, x, y, k, tone, trim, ink, cape=None, sleeves=True):
    """A lady without a face, drawn with a few strokes and washed with colour."""
    at = lambda q: [(x + a * k, y + b * k) for a, b in q]
    both = lambda q: q + [(-a, b) for a, b in q[::-1]]
    if cape:
        s.poly(smooth(at(both([(0.13, -0.66), (0.34, -0.40), (0.50, 0.30), (0.62, 1.0)])), 5, True), cape, ink, 1.0)
    s.poly(smooth(at(both([(0.10, 0.0), (0.24, 0.18), (0.36, 0.62), (0.46, 1.02), (0.22, 1.06)])), 5, True), tone, ink, 1.3)
    for a in (-0.26, -0.13, 0.0, 0.13, 0.26):
        s.line(smooth(at([(a * 0.25, 0.08), (a * 0.7, 0.5), (a * 1.25, 1.0)]), 6), ink, 0.8)
    s.poly(smooth(at(both([(0.06, -0.66), (0.19, -0.60), (0.16, -0.32), (0.105, 0.0), (0.0, 0.08)])), 5, True), trim, ink, 1.2)
    if sleeves:
        for m in (-1, 1):
            s.poly(smooth(at([(m * 0.16, -0.62), (m * 0.29, -0.52), (m * 0.36, -0.16), (m * 0.27, 0.10), (m * 0.21, 0.08), (m * 0.25, -0.18)]), 5, True), tone, ink, 1.1)
    s.line(at([(0.0, -0.58), (0.0, 0.02)]), ink, 0.9)
    s.dot(*at([(0, -0.82)])[0], 0.085 * k, (232, 208, 172, 255), ink, 1.1, 0.11 * k)
    s.line(at([(0, -0.71), (0, -0.66)]), ink, 0.05 * k)
    s.poly(smooth(at([(-0.10, -0.80), (-0.06, -0.96), (0.06, -0.96), (0.10, -0.80), (0.04, -0.90), (-0.05, -0.90)]), 5, True), (70, 44, 36, 255))


def sketch(kind):
    w, h = 190, 268
    s = Sheet(w, h, seed=30 + kind)
    ink = (54, 40, 40)
    a = [((150, 40, 52, 200), (222, 176, 92, 220), (60, 26, 40, 160)), ((58, 84, 140, 200), (232, 222, 196, 230), None), ((74, 112, 78, 200), (206, 158, 84, 220), (96, 74, 56, 170))][kind]
    gown(s, 88, 132, 106, a[0], a[1], ink, a[2], kind != 1)
    for i, c in enumerate(a[:2]):
        x, y = 158, 40 + i * 34
        s.poly([(x - 13, y - 13), (x + 11, y - 12), (x + 13, y + 12), (x - 11, y + 13)], (*c[:3], 255), ink, 0.9)
        for j in range(5):
            s.line([(x - 13 + j * 6, y + 12), (x - 14 + j * 6, y + 16)], (*c[:3], 255), 0.8)
    s.scrawl(18, 26, 74, ink, 4.6).scrawl(120, 246, 56, ink, 4.0).scrawl(120, 256, 44, ink, 4.0)
    s.pen(smooth([(120, 100), (138, 96), (148, 84)], 6), ink, 1.0)
    return on(parchment(w, h, 40 + kind, (232, 216, 178), 1.5, 0.2), s)


def page(kind):
    w, h = 210, 290
    s = Sheet(w, h, seed=50 + kind)
    ink = (54, 40, 40)
    if kind == 0:
        tones = [(150, 40, 52), (38, 58, 108), (84, 120, 76), (206, 160, 76), (104, 64, 112), (222, 210, 184), (52, 48, 58), (182, 96, 70), (76, 128, 138)]
        for i, c in enumerate(tones):
            x, y = 24 + (i % 3) * 58, 40 + i // 3 * 70
            s.poly([(x, y), (x + 45, y + 1), (x + 46, y + 47), (x + 1, y + 46)], c, ink, 1.0)
            for j in range(9):
                if i % 3 == 0:
                    s.line([(x + 2, y + 5 + j * 5), (x + 44, y + 5 + j * 5)], (*[min(255, q + 46) for q in c], 150), 1.0)
                elif i % 3 == 1:
                    s.dot(x + 8 + (j % 3) * 14, y + 9 + j // 3 * 14, 2.6, GOLD)
                elif j < 4:
                    s.line([(x + 5 + j * 11, y + 2), (x + 5 + j * 11, y + 45)], (*[max(0, q - 40) for q in c], 170), 2.4)
            s.scrawl(x, y + 57, 44, ink, 3.4, 0.7)
        s.text("Stoffe", w / 2, 20, 17, (122, 26, 38), "segoesc.ttf")
    else:
        gown(s, 80, 142, 100, (122, 30, 44, 215), (214, 168, 84, 230), ink, (54, 24, 44, 150))
        for i in range(9):
            s.scrawl(146, 60 + i * 12, 46 - 14 * (i % 4 == 3), ink, 3.8, 0.7)
        s.pen(smooth([(112, 176), (132, 184), (146, 176)], 6), ink, 1.0)
        s.text("Der Drache", w / 2, 20, 17, (122, 26, 38), "segoesc.ttf")
        s.scrawl(24, 268, 150, ink, 4.0)
    return on(parchment(w, h, 60 + kind, (236, 220, 184), 0.0, 0.18), s)


def rug():
    w, h = 560, 372
    s = Sheet(w, h, (118, 26, 34), 70)
    navy, red, sand = (28, 36, 78), (140, 34, 40), (226, 196, 142)
    s.box(0, 0, w, h, sand).box(6, 6, w - 12, h - 12, navy).box(44, 44, w - 88, h - 88, sand).box(48, 48, w - 96, h - 96, red)
    for i in range(12):
        x = 25 + i * 30
        s.poly(star(x, 25, 12, 4, 0.5), GOLD).dot(x, 25, 3.4, red)
        s.poly(leaf((x + 8, 17), (x + 22, 33), 3.4)[0], (110, 140, 118))
    for i in range(1, 7):
        y = 25 + i * 28
        s.poly(star(25, y, 12, 4, 0.5), GOLD).dot(25, y, 3.4, red)
        s.poly(leaf((17, y - 22), (33, y - 7), 3.4)[0], (110, 140, 118))
    s.box(0, 0, w, h, None, INK, 1.0).box(44, 44, w - 88, h - 88, None, INK, 1.0)
    # Corner and middle.
    s.poly(smooth([(48, 48), (150, 48), (132, 78), (106, 84), (96, 108), (72, 116), (48, 140)], 6), navy, sand, 2.0)
    s.poly(star(78, 74, 17, 6, 0.55), GOLD, INK, 0.8).dot(78, 74, 6, red)
    c = (w / 2, h / 2)
    for k, t in ((1.0, navy), (0.86, sand), (0.82, (92, 22, 34)), (0.52, sand), (0.47, navy)):
        s.poly([(c[0] + math.cos(a) * 150 * k * (1 + 0.09 * math.cos(a * 8)), c[1] + math.sin(a) * 100 * k * (1 + 0.09 * math.cos(a * 8))) for a in np.linspace(0, TAU, 121)], t)
    for a in np.linspace(0, TAU, 17)[:-1]:
        x, y = c[0] + math.cos(a) * 102, c[1] + math.sin(a) * 68
        s.poly(star(x, y, 11, 4, 0.45, a), GOLD).dot(x, y, 3, navy)
    s.poly(star(*c, 46, 8, 0.5), GOLD, INK, 1.0).poly(star(*c, 30, 8, 0.5, 0.2), red).dot(*c, 9, sand)
    vine(s, [(140, 112), (170, 84), (214, 76), (262, 66)], sand, 1.6, 12, (222, 172, 82), 22)
    vine(s, [(70, 172), (92, 142), (120, 130), (124, 156)], sand, 1.6, 11, (222, 172, 82), 20)
    im = np.array(mirrored(s.done()))
    k = 0.90 + 0.10 * (np.arange(h) % 3 > 0)[:, None, None] - 0.05 * (np.arange(w) % 2)[None, :, None]
    im[..., :3] = np.clip(im[..., :3] * k * (0.86 + 0.24 * noise(w, h, [(5, 1), (22, 0.7)], 71))[..., None], 0, 255)
    return Image.fromarray(im, "RGBA")


def moon():
    """A round rug: sun, moons and stars on the colour of the night."""
    n = 440
    s = Sheet(n, n, seed=75)
    c = n / 2
    s.dot(c, c, 218, (216, 180, 104)).dot(c, c, 211, NIGHT).dot(c, c, 178, None, GOLD, 2.2).dot(c, c, 171, None, GOLD, 1.0).dot(c, c, 92, None, GOLD, 1.6)
    for i in range(16):
        a = TAU * i / 16
        x, y = c + math.cos(a) * 194, c + math.sin(a) * 194
        s.poly(star(x, y, 10 if i % 2 else 13, 5 if i % 2 else 4, 0.42, a), GOLD if i % 2 else CREAM)
    for i in range(8):
        a = TAU * i / 8 - math.pi / 2
        x, y, k = c + math.cos(a) * 131, c + math.sin(a) * 131, math.cos(TAU * i / 8)
        s.dot(x, y, 22, CREAM)
        if abs(k) < 0.98:
            s.dot(x + (10 if i < 4 else -10) * (1 + k * 0.7), y, 21, NIGHT)
        elif k < 0:
            s.dot(x, y, 19, (46, 54, 100))
    s.poly(star(c, c, 84, 16, 0.62), GOLD).poly(star(c, c, 70, 16, 0.70, math.pi / 16), (196, 122, 52)).dot(c, c, 41, (236, 192, 100), INK, 1.2)
    for x in (-14, 14):
        s.line(smooth([(c + x - 7, c - 7), (c + x, c - 11), (c + x + 7, c - 7)], 5), INK, 2.0).dot(c + x, c - 5, 2.6, INK)
    s.line([(c, c - 6), (c - 4, c + 7), (c + 2, c + 8)], INK, 1.6).line(smooth([(c - 12, c + 17), (c, c + 22), (c + 12, c + 17)], 6), INK, 2.2)
    luck = np.random.default_rng(76)
    for i in range(60):
        a, r = luck.random() * TAU, 98 + 68 * luck.random()
        s.dot(c + math.cos(a) * r, c + math.sin(a) * r, 0.8 + luck.random(), (*GOLD, 200))
    im = np.array(s.done())
    im[..., :3] = np.clip(im[..., :3] * (0.84 + 0.28 * noise(n, n, [(5, 1), (30, 0.7), (140, 0.9)], 77))[..., None], 0, 255)
    return Image.fromarray(im, "RGBA")


def runner():
    w, h = 768, 132
    s = Sheet(w, h, (142, 24, 34), 80)
    s.box(0, 0, w, 9, GOLD).box(0, h - 9, w, 9, GOLD).box(0, 12, w, 2, GOLD).box(0, h - 14, w, 2, GOLD)
    for i in range(48):
        s.poly(star(8 + i * 16, 4.5, 4, 4, 0.5), WINE).poly(star(8 + i * 16, h - 4.5, 4, 4, 0.5), WINE)
    for i in range(6):
        x = 64 + i * 128
        s.poly(star(x, h / 2, 27, 8, 0.55), GOLD, (86, 14, 22), 1.0).dot(x, h / 2, 9, (142, 24, 34)).dot(x, h / 2, 4, CREAM)
        for k in (-1, 1):
            vine(s, [(x + k * 30, h / 2), (x + k * 44, h / 2 - 24), (x + k * 56, h / 2 - 30), (x + k * 64, h / 2 - 12)], GOLD, 1.6, 11, None, 14)
            vine(s, [(x + k * 30, h / 2), (x + k * 44, h / 2 + 24), (x + k * 56, h / 2 + 30), (x + k * 64, h / 2 + 12)], GOLD, 1.6, 11, None, 14)
    return s.done(0.16, 81)


def hem():
    """White cloth with openwork along its lower edge."""
    w, h = 512, 96
    s = Sheet(w, h, seed=85)
    white, shade = (240, 234, 220), (188, 184, 182)
    s.box(0, 0, w, h - 20, white)
    for i in range(16):
        x = 16 + i * 32
        s.dot(x, h - 21, 16, white, shade, 1.0, 17)
        for k in range(5):
            a = math.pi * (0.1 + 0.2 * k)
            s.dot(x + math.cos(a) * 9.5, h - 21 + math.sin(a) * 10, 1.9, (60, 60, 82, 200))
        s.poly(star(x, 50, 9, 6, 0.4), (150, 164, 196)).dot(x, 50, 2.4, white)
        s.line(smooth([(x + 8, 50), (x + 13, 43), (x + 16, 50), (x + 19, 57), (x + 24, 50)], 5), (150, 164, 196), 1.4)
    for y in (32, 66):
        s.line([(0, y), (w, y)], shade, 1.4)
        for i in range(64):
            s.box(2 + i * 8, y + 2.5, 4, 3.4, (82, 84, 104, 190))
    return s.done(0.07, 86)


def tapestry():
    w, h = 320, 510
    s = Sheet(w, h, (104, 20, 34), 90)
    s.box(0, 0, w, h, GOLD).box(7, 7, w - 14, h - 14, NIGHT).box(33, 33, w - 66, h - 66, GOLD).box(36, 36, w - 72, h - 72, (110, 22, 36))
    for k in (0, 1):
        x = 20 if k == 0 else w - 20
        vine(s, [(x, 40), (x + 6, 100), (x - 6, 170), (x + 6, 250), (x - 6, 330), (x + 6, 410), (x, h - 40)], GOLD, 1.4, 10, None, 17)
        y = 20 if k == 0 else h - 20
        vine(s, [(40, y), (90, y - 5), (160, y + 5), (230, y - 5), (w - 40, y)], GOLD, 1.4, 10, None, 17)
    for x in (20, w - 20):
        for y in (20, h - 20):
            s.poly(star(x, y, 14, 8, 0.5), CREAM, GOLD, 1.0)
    bird(s, w / 2, 196, 124, {"feather": (224, 172, 84), "covert": (240, 204, 120), "arm": (246, 220, 150), "body": (238, 196, 108), "head": (246, 220, 150), "crest": (232, 120, 60), "plume": (228, 150, 66), "eye": (240, 204, 120), "pupil": (60, 74, 136), "beak": (196, 92, 46)}, (74, 22, 26), 1.3)
    scissors(s, w / 2, 406, 58, (206, 208, 216), (222, 172, 82), (52, 18, 26), 1.1, 34)
    for k in (-1, 1):
        s.line([(w / 2 + k * 52, 452), (w / 2 + k * 92, 356)], CREAM, 2.4)
        s.line(smooth([(w / 2 + k * 92, 356), (w / 2 + k * 104, 384), (w / 2 + k * 84, 410), (w / 2 + k * 104, 440), (w / 2 + k * 82, 458)], 7), GOLD, 1.6)
    s.text("BRIGONETTI", w / 2, h - 52, 22, CREAM, "pala.ttf")
    return s.done(0.2, 91)


def hoop():
    """A phoenix in the frame, the left half of it still waits for its silk."""
    n = 300
    s = Sheet(n, n, (232, 220, 196), 95)
    for i in range(0, n, 5):
        s.line([(i, 0), (i, n)], (206, 192, 166, 110), 0.6).line([(0, i), (n, i)], (206, 192, 166, 110), 0.6)
    empty = {"feather": None}
    bird(s, 150, 136, 122, {k: None for k in ("feather", "covert", "arm", "body", "head", "crest", "plume", "eye", "pupil", "beak")}, (120, 110, 112), 0.9)
    done = lambda part, line: np.mean([p[0] for p in line]) > -0.01
    bird(s, 150, 136, 122, {"feather": (198, 52, 44), "covert": (234, 138, 58), "arm": (244, 196, 92), "body": (238, 172, 80), "head": (244, 196, 92), "crest": (214, 74, 48), "plume": (214, 92, 48), "eye": (244, 196, 92), "pupil": (44, 70, 128), "beak": (146, 58, 38)}, (92, 26, 30), 1.0, done)
    return s.done(0.10, 96)


def quilt():
    w, h = 360, 300
    s = Sheet(w, h, (80, 60, 70), 100)
    tones = [(112, 32, 48), (40, 58, 104), (74, 104, 72), (204, 158, 82), (100, 62, 108), (222, 206, 176), (160, 84, 58), (62, 104, 116), (58, 50, 66)]
    luck, last = np.random.default_rng(101), {}
    for j in range(5):
        for i in range(6):
            free = [k for k in range(9) if k not in (last.get((i - 1, j)), last.get((i, j - 1)))]
            last[(i, j)] = k = free[luck.integers(len(free))]
            x, y, c, o = i * 60, j * 60, tones[k], tones[(k + 4) % 9]
            s.box(x, y, 60, 60, c)
            m = int(luck.integers(6))
            if m == 0:
                s.poly(star(x + 30, y + 30, 21, 4, 0.45), o)
            elif m == 1:
                for q in range(5):
                    s.line([(x + 6 + q * 12, y + 2), (x + 6 + q * 12, y + 58)], (*o, 170), 3)
            elif m == 2:
                for q in range(9):
                    s.dot(x + 12 + q % 3 * 18, y + 12 + q // 3 * 18, 4, o)
            elif m == 3:
                s.poly([(x, y), (x + 60, y), (x, y + 60)], o)
            elif m == 4:
                for a in np.linspace(0, TAU, 7)[:-1]:
                    s.dot(x + 30 + math.cos(a) * 11, y + 30 + math.sin(a) * 11, 7, o)
                s.dot(x + 30, y + 30, 6, GOLD)
            for q in range(6):
                s.line([(x + 4 + q * 10, y + 3.5), (x + 9 + q * 10, y + 3.5)], (*CREAM, 190), 0.9).line([(x + 3.5, y + 4 + q * 10), (x + 3.5, y + 9 + q * 10)], (*CREAM, 190), 0.9)
            s.box(x, y, 60, 60, None, (40, 26, 32), 0.9)
    return s.done(0.2, 102)


def drum():
    n = 256
    s = Sheet(n, n, seed=110)
    c, red, black = n / 2, (150, 46, 26), (46, 30, 26)
    s.dot(c, c, 119, None, red, 7)
    for i in range(20):
        a = TAU * i / 20
        s.poly([(c + math.cos(a + d) * r, c + math.sin(a + d) * r) for d, r in ((-0.11, 112), (0, 94), (0.11, 112))], black)
    s.poly(smooth([(c + x * 74, c + 6 + y * 74) for x, y in BOAR], 4, True), red)
    for i in range(9):
        a = -0.52 + i * 0.13
        s.line([(c + (a + 0.02) * 74, c + 6 - 0.46 * 74), (c + (a - 0.05) * 74, c + 6 - 0.72 * 74)], black, 3.6)
    s.line(smooth([(c - 72, c + 14), (c - 86, c + 6), (c - 84, c - 8)], 5), (232, 216, 184), 4.4)
    s.line(spiral(c + 8, c, 21, 1.8, 0.4), (232, 206, 160), 5).dot(c - 52, c - 6, 3.6, (232, 206, 160))
    s.dot(c, c, 127, None, None)
    im = rough(s.done(), 111, 3.0, 0.26)
    g = Sheet(n, n, seed=1).dot(c, c, 127, (214, 188, 146)).done(0.4, 112)
    g.alpha_composite(im)
    return g


def hunt():
    """Painted by a small hand: the hunt, the sun, somebody who tells of it."""
    w, h = 420, 300
    s = Sheet(w, h, seed=120)
    red, black, ochre, white = (150, 44, 24), (38, 26, 24), (206, 140, 52), (232, 220, 196)
    def boar(x, y, k, c, m=1):
        s.poly(smooth([(x + a * k * m, y + b * k) for a, b in BOAR], 4, True), c)
        for i in range(8):
            a = -0.5 + i * 0.14
            s.line([(x + a * k * m, y - 0.46 * k), (x + (a - 0.06) * k * m, y - 0.68 * k)], black, 0.05 * k)
        s.line(smooth([(x - 0.92 * k * m, y + 0.1 * k), (x - 1.12 * k * m, y), (x - 1.08 * k * m, y - 0.2 * k)], 5), white, 0.07 * k)
        s.dot(x - 0.72 * k * m, y - 0.1 * k, 0.05 * k, white)
    boar(290, 170, 88, red)
    boar(122, 246, 38, ochre)
    boar(208, 252, 32, black)
    def man(x, y, k, c, arm, spear=True):
        s.dot(x, y - 0.95 * k, 0.17 * k, c)
        s.line([(x, y - 0.8 * k), (x + 0.03 * k, y - 0.25 * k)], c, 0.17 * k)
        s.line([(x + 0.03 * k, y - 0.25 * k), (x - 0.24 * k, y + 0.28 * k)], c, 0.12 * k).line([(x + 0.03 * k, y - 0.25 * k), (x + 0.28 * k, y + 0.26 * k)], c, 0.12 * k)
        s.line([(x, y - 0.68 * k), (x + 0.34 * k, y - (0.68 - arm) * k)], c, 0.10 * k).line([(x, y - 0.68 * k), (x - 0.28 * k, y - 0.45 * k)], c, 0.10 * k)
        if spear:
            e = (x + 0.34 * k, y - (0.68 - arm) * k)
            s.line([(e[0] - 0.7 * k, e[1] + 0.22 * k), (e[0] + 0.7 * k, e[1] - 0.22 * k)], black, 0.05 * k)
            s.poly([(e[0] + 0.66 * k, e[1] - 0.32 * k), (e[0] + 0.95 * k, e[1] - 0.30 * k), (e[0] + 0.70 * k, e[1] - 0.12 * k)], black)
        for q in (-0.12, 0, 0.12):
            s.line([(x + q * k, y - 1.08 * k), (x + q * 1.9 * k, y - 1.36 * k)], red if c == black else black, 0.05 * k)
    man(66, 150, 52, black, -0.10)
    man(120, 118, 46, black, -0.18)
    man(152, 186, 44, black, -0.02)
    man(386, 270, 34, ochre, -0.3, False)
    s.dot(352, 50, 21, ochre)
    for i in range(12):
        a = TAU * i / 12
        s.line([(352 + math.cos(a) * 27, 50 + math.sin(a) * 27), (352 + math.cos(a) * 40, 50 + math.sin(a) * 40)], ochre, 4.4)
    s.line(spiral(232, 52, 25, 2.2, 0.8), red, 5.0).line(spiral(48, 48, 20, 2.0, 2.4, -1), white, 4.4)
    for i in range(9):
        s.dot(96 + i * 14, 46 + 7 * math.sin(i * 0.9), 3.6, white)
    for i in range(6):
        s.line([(20 + i * 9, 224), (24 + i * 9, 250)], red, 3.4)
    return rough(s.done(), 121, 3.6, 0.36)


def prints():
    """Hands on the wall, some pressed in red, some blown around with chalk."""
    w, h = 420, 230
    s = Sheet(w, h, seed=130)
    luck = np.random.default_rng(131)
    red, ochre, white = (158, 46, 26), (204, 136, 50), (228, 214, 188)
    for i, (x, y, c, blown) in enumerate([(52, 60, red, 0), (128, 48, white, 1), (204, 66, ochre, 0), (284, 50, red, 1), (364, 66, white, 0), (62, 168, white, 0), (150, 172, red, 0), (238, 176, red, 0), (316, 164, ochre, 0), (380, 178, red, 0)]):
        q = hand(x, y, 40 - 6 * (i % 3), luck.normal(0, 0.3), 1 if i % 2 else -1, i)
        if blown:
            for _ in range(420):
                a, r = luck.random() * TAU, abs(luck.normal(0, 1)) * 24 + 16
                s.dot(x + math.cos(a) * r, y - 6 + math.sin(a) * r * 1.25, 0.8 + luck.random() * 2.2, (*c, 190))
            for o in q:
                s.d.polygon(s.up(o), fill=(0, 0, 0, 0))
        else:
            for o in q:
                s.poly(o, c)
    return rough(s.done(), 132, 1.6, 0.30)


def cards():
    w, h, n = 86, 136, 5
    s = Sheet(w * n, h, seed=140)
    for i in range(n):
        x = i * w
        s.box(x + 1, 1, w - 2, h - 2, (238, 224, 190), INK, 1.2).box(x + 6, 6, w - 12, h - 12, [(34, 42, 88), (120, 30, 42), (44, 74, 62), (150, 96, 40), (60, 40, 72)][i], GOLD, 1.4)
        c, m = x + w / 2, h / 2 - 6
        if i == 0:
            s.dot(c, m, 22, CREAM, GOLD, 1.0).dot(c + 10, m - 3, 19, (34, 42, 88))
        elif i == 1:
            s.poly(star(c, m, 30, 8, 0.5), GOLD, INK, 1.0).dot(c, m, 11, (240, 200, 110), INK, 1.0)
        elif i == 2:
            s.poly([(c - 4, m + 14), (c - 5, m - 24), (c, m - 36), (c + 5, m - 24), (c + 4, m + 14)], (212, 214, 220), INK, 1.0).line([(c - 15, m + 15), (c + 15, m + 15)], GOLD, 4).line([(c, m + 16), (c, m + 30)], (92, 58, 40), 5).dot(c, m + 33, 4, GOLD)
        elif i == 3:
            bird(s, c, m - 2, 27, {"feather": (30, 26, 34), "arm": (52, 46, 60), "beak": (206, 160, 76)}, (206, 180, 120), 0.7)
        else:
            s.poly(smooth([(c, m + 26), (c - 27, m - 4), (c - 17, m - 25), (c, m - 13), (c + 17, m - 25), (c + 27, m - 4)], 6, True), (188, 36, 44), INK, 1.0)
        s.scrawl(x + 20, h - 15, w - 38, CREAM, 3.6, 0.8)
    return s.done(0.10, 141)


def banner():
    w, h = 560, 190
    s = Sheet(w, h, (32, 62, 52), 150)
    s.box(4, 4, w - 8, h - 8, None, GOLD, 3.0).box(11, 11, w - 22, h - 22, None, GOLD, 1.2)
    scissors(s, 74, 84, 58, (214, 216, 222), GOLD, INK, 1.2, 36, 0.35)
    s.line([(464, 150), (506, 44)], (226, 228, 232), 3.4).line(smooth([(506, 44), (536, 66), (498, 92), (532, 118), (486, 136), (516, 158)], 8), (188, 46, 52), 2.6)
    s.text("Schneiderei", w / 2, 56, 34, CREAM, "segoesc.ttf")
    s.text("BRIGONETTI", w / 2, 108, 50, (24, 18, 18), "palab.ttf").text("BRIGONETTI", w / 2 - 1.4, 106.4, 50, GOLD, "palab.ttf")
    s.text("VINSALT", w / 2, 156, 18, CREAM, "pala.ttf")
    for k in (-1, 1):
        vine(s, [(w / 2 + k * 56, 156), (w / 2 + k * 96, 150), (w / 2 + k * 140, 160)], GOLD, 1.3, 9, None, 14)
    return s.done(0.24, 151)


def tag():
    w, h = 132, 90
    s = Sheet(w, h, seed=160)
    ink = (52, 34, 62)
    for i in range(4):
        s.scrawl(16, 26 + i * 14, 98 - 30 * (i == 3), ink, 5.4, 1.1)
    s.pen(smooth([(70, 74), (92, 68), (108, 76), (118, 66)], 6), ink, 1.4).dot(12, 12, 4, (40, 28, 24)).dot(12, 12, 6, None, (178, 134, 70), 1.4)
    return on(parchment(w, h, 161, (236, 218, 174), 1.4, 0.3), s)


def names():
    """Five cards for the chairs that stay free at her table."""
    w, h, all = 190, 92, ["Nonica", "Belzora", "Matteo", "Alrik", "Valjeri"]
    s = Sheet(w, h * len(all), seed=165)
    for i, name in enumerate(all):
        y = i * h
        s.box(0, y, w, h, (244, 236, 214)).box(5, y + 5, w - 10, h - 10, None, GOLD, 2.6).box(10, y + 10, w - 20, h - 20, None, WINE, 1.0)
        for x in (18, w - 18):
            for z in (18, h - 18):
                s.dot(x, y + z, 2.4, GOLD)
        s.text(name, w / 2, y + h / 2 - 3, 41 if len(name) < 7 else 37, (40, 26, 44))
    return s.done(0.10, 166)


def letters():
    """Three papers with too many seals: a noble, a merchant and a priest, all of them the same person."""
    w, h, n = 170, 226, 3
    s = Sheet(w * n, h, seed=170)
    g = Image.new("RGBA", (w * n, h))
    for i in range(n):
        g.paste(parchment(w - 6, h - 4, 171 + i, [(232, 214, 172), (220, 206, 184), (238, 226, 198)][i], 1.6, 0.3), (i * w + 3, 2))
        x = i * w
        s.text(["Adelsbrief", "Handelsbrief", "Geleitbrief"][i], x + w / 2, 28, 19, [WINE, (30, 52, 92), (46, 82, 58)][i], "OLDENGL.TTF" if os.path.exists(FONTS + "OLDENGL.TTF") else "segoesc.ttf")
        s.line([(x + 26, 44), (x + w - 26, 44)], INK, 0.9)
        for j in range(9):
            s.scrawl(x + 20, 62 + j * 12, w - 40 - (26 if j in (4, 8) else 0), INK, 4.4, 0.8)
        s.pen(smooth([(x + 78, 182), (x + 100, 172), (x + 112, 188), (x + 136, 170), (x + 148, 180)], 7), (34, 40, 92), 1.8)
        c = (x + 44, 192)
        for k in (-1, 1):
            s.poly([(c[0] + k * 3, c[1] + 6), (c[0] + k * 11, c[1] + 30), (c[0] + k * 2, c[1] + 26)], [(150, 30, 38), (38, 62, 118), (196, 150, 70)][i], INK, 0.8)
        s.poly([(c[0] + math.cos(a) * 16 * (1 + 0.06 * math.sin(a * 7 + i)), c[1] + math.sin(a) * 16 * (1 + 0.06 * math.cos(a * 5))) for a in np.linspace(0, TAU, 40)], [(148, 24, 32), (120, 26, 34), (60, 84, 62)][i], (70, 12, 18), 1.0)
        s.poly(star(*c, 9, [5, 4, 6][i], 0.42), [(188, 62, 62), (164, 58, 60), (110, 138, 104)][i])
    return on(g, s)


def weave():
    """What grows on the loom: stripes of lozenges and small birds."""
    w, h = 360, 220
    s = Sheet(w, h, (222, 206, 176), 180)
    rows = [((120, 34, 46), 0), ((36, 54, 100), 1), ((198, 152, 72), 2), ((120, 34, 46), 0), ((70, 100, 74), 1)]
    for j, (c, kind) in enumerate(rows):
        y = j * 44
        s.box(0, y, w, 40, c)
        for i in range(12):
            x = 15 + i * 30
            if kind == 0:
                s.poly([(x, y + 5), (x + 12, y + 20), (x, y + 35), (x - 12, y + 20)], (226, 188, 108)).poly([(x, y + 13), (x + 5, y + 20), (x, y + 27), (x - 5, y + 20)], c)
            elif kind == 1:
                s.poly([(x - 11, y + 24), (x - 2, y + 15), (x + 8, y + 15), (x + 13, y + 9), (x + 9, y + 24), (x + 2, y + 29), (x - 5, y + 28)], (232, 218, 186))
            else:
                s.poly(star(x, y + 20, 13, 4, 0.4), (110, 30, 42))
    im = np.array(s.done())
    im[..., :3] = np.clip(im[..., :3] * (0.82 + 0.18 * (np.arange(h) % 2))[:, None, None] * (0.90 + 0.10 * (np.arange(w) % 3 > 0))[None, :, None], 0, 255)
    return Image.fromarray(im, "RGBA")


def heroes():
    im = redrawn("Objekt_Holzschild", 380, 384, (0.153, 0.150, 0.848, 0.856), 8, 0.7, 1.1)
    return im


def pictures():
    from relics import LIST
    return [
        ("alrik", 420, 520, lambda: redrawn("Bild_Alrik", 420, 520, (0.12, 0.0, 0.86, 1.0), 7, 0.9, 1.25, 0.9)),
        ("valjeri", 420, 520, lambda: redrawn("Bild_Valjeri", 420, 520, (0.06, 0.0, 0.90, 1.0), 8, 0.85, 1.05)),
        ("velora", 440, 440, lambda: redrawn("Bild_Velora", 440, 440, (0.02, 0.0, 1.0, 0.98), 8, 0.8, 1.1)),
        ("wanted", 580, 774, lambda: redrawn("Objekt_Steckbrief", 580, 774, None, 9, 0.75, 1.1, 0.8)),
        ("belzora", 548, 774, lambda: redrawn("Objekt_Pariculosa", 548, 774, None, 9, 0.75, 1.1, 0.8)),
        ("heroes", 380, 384, heroes),
        ("world", 700, 512, world), ("chart", 330, 330, chart), ("pattern0", 250, 330, lambda: pattern(0)), ("pattern1", 250, 330, lambda: pattern(1)),
        ("sketch0", 190, 268, lambda: sketch(0)), ("sketch1", 190, 268, lambda: sketch(1)), ("sketch2", 190, 268, lambda: sketch(2)),
        ("page0", 210, 290, lambda: page(0)), ("page1", 210, 290, lambda: page(1)),
        ("rug", 560, 372, rug), ("moon", 440, 440, moon), ("runner", 768, 132, runner), ("hem", 512, 96, hem), ("tapestry", 320, 510, tapestry),
        ("hoop", 300, 300, hoop), ("quilt", 360, 300, quilt), ("drum", 256, 256, drum), ("hunt", 420, 300, hunt), ("prints", 420, 230, prints),
        ("cards", 430, 136, cards), ("banner", 560, 190, banner), ("tag", 132, 90, tag), ("names", 190, 460, names), ("letters", 510, 226, letters), ("weave", 360, 220, weave), *LIST]


def pack(sizes, SIDE=SIDE):
    """Shelves from the tallest to the lowest, every gap is filled as soon as something fits."""
    places, shelves, top = {}, [], 0
    for key, w, h in sorted(sizes, key=lambda s: (-s[2], -s[1])):
        w, h = w + 2 * GAP, h + 2 * GAP
        for shelf in shelves:
            hole = next((q for q in shelf if q[2] >= w and q[3] >= h), None)
            if hole:
                break
        else:
            hole = [0, top, SIDE, h]
            shelves.append([hole])
            shelf, top = shelves[-1], top + h
        x, y, a, b = hole
        shelf.remove(hole)
        places[key] = (x + GAP, y + GAP)
        # What is left beside it and below it.
        if a - w > 40:
            shelf.append([x + w, y, a - w, b])
        if b - h > 60:
            shelf.append([x, y + h, w, b - h])
        shelf.sort(key=lambda q: q[2] * q[3])
    return places, top


def main(pictures=pictures, OUT=OUT, PLAN=PLAN, SIDE=SIDE, TALL=TALL, quality=90):
    show = sys.argv[sys.argv.index("--show") + 1] if "--show" in sys.argv else None
    made, sizes = {}, []
    old = json.load(open(PLAN)) if os.path.exists(PLAN) else {}
    before = Image.open(OUT).convert("RGBA") if os.path.exists(OUT) else None
    for key, w, h, draw in pictures():
        im = draw()
        if im is None:
            if key not in old or before is None:
                raise SystemExit("no original and no old picture of " + key)
            x, y, w, h = old[key]
            im = before.crop((x, y, x + w, y + h))
        made[key] = im
        sizes.append((key, w, h))
        if show:
            os.makedirs(show, exist_ok=True)
            im.save(os.path.join(show, key + ".png"))
    places, tall = pack(sizes, SIDE)
    if tall > TALL:
        raise SystemExit("too much for one sheet: %d" % tall)
    sheet, plan = np.zeros((TALL, SIDE, 4), np.uint8), {}
    for key, w, h in sizes:
        x, y = places[key]
        a = np.pad(np.asarray(made[key]), ((GAP, GAP), (GAP, GAP), (0, 0)), mode="edge")
        sheet[y - GAP:y + h + GAP, x - GAP:x + w + GAP] = a
        plan[key] = [x, y, w, h]
    # Colours reach a little below whatever is clear, so that no edge turns dark.
    solid = sheet[..., 3] > 0
    far = cv2.distanceTransformWithLabels((~solid).astype(np.uint8), cv2.DIST_L2, 3, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(solid)
    order = np.zeros(far[1].max() + 1, np.int64)
    order[far[1][ys, xs]] = np.arange(len(ys))
    near = order[far[1]]
    sheet[..., :3] = np.where(solid[..., None], sheet[..., :3], sheet[ys[near], xs[near], :3])
    Image.fromarray(sheet, "RGBA").save(OUT, quality=quality, method=6, exact=True)
    json.dump({"size": [SIDE, TALL], **plan}, open(PLAN, "w", newline="\n"), separators=(",", ":"))
    print("%d pictures, %d of %d rows, %d KB" % (len(sizes), tall, TALL, os.path.getsize(OUT) // 1024))


if __name__ == "__main__":
    from relics import paper, slip
    main()
    # The lens of the runners holds a slip of its own in front of their eyes.
    paper().save(os.path.join(FPS, "model", "paper.webp"), quality=88, method=6)
    slip().save(os.path.join(FPS, "model", "slip.webp"), quality=90, method=6)
