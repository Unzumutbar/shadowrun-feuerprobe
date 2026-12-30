# Brocade, embroidery, lace and torn hems for the six costumes on storey 66. One
# sheet, fps/model/clothes.webp, with its places in clothes.json next to this file.
#
#   python fps/tools/vinsalt/clothes.py [--show folder]
#
# Whatever is wrapped around a body is drawn as one sees it from the front and from
# the back, in metres: x to the right of the viewer, y up. See people/costume.cjs.
from pictures import *  # noqa: F401,F403
from pictures import pictures as _  # noqa: F401
import pictures as P

SILVER, STEEL, RED, IVORY = (206, 212, 226), (150, 160, 184), (190, 34, 48), (238, 230, 212)
DARK = (22, 18, 28)
PPM = 740


def hexed(h, a=255):
    return (int(h[:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def dim(c, k):
    return tuple(max(0, min(255, round(v * k))) for v in c[:3]) + tuple(c[3:])


class Wrap(Sheet):
    """Cloth around a trunk. Its seam lies below the right arm."""

    def __init__(self, y0, y1, half=0.20, ground=None, seed=1, ppm=PPM):
        self.half, self.y0, self.y1 = half, y0, y1
        w = round(TAU * half * ppm / 4) * 4
        super().__init__(w, round((y1 - y0) * ppm), ground, seed)
        self.k = ppm

    def at(self, x, y, back=False):
        a = math.asin(max(-1.0, min(1.0, x / self.half))) / TAU + (0.75 if back else 0.25)
        return a * self.w, (self.y1 - y) / (self.y1 - self.y0) * self.h

    def on(self, pts, back=False):
        return [self.at(x, y, back) for x, y in pts]

    def y(self, y):
        return (self.y1 - y) / (self.y1 - self.y0) * self.h

    def round(self, y, c, wide):
        """A line all the way around."""
        return self.line([(0, self.y(y)), (self.w, self.y(y))], c, wide)

    def both(self, draw):
        """The same on the left and on the right of the middle."""
        for k in (-1, 1):
            draw(k)
        return self


def damask(im, tone, cell=62, seed=3, strength=1.0, wide=1.5):
    """Tone on tone: drops with leaves, every second row half a step further."""
    c = (*tone[:3], round(255 * strength))
    t = Sheet(cell, round(cell * 1.7))
    w, h = t.w, t.h

    def motif(x, y):
        for k in (-1, 1):
            t.line(smooth([(x, y - h * 0.46), (x + k * w * 0.10, y - h * 0.30), (x + k * w * 0.40, y - h * 0.06), (x + k * w * 0.33, y + h * 0.20), (x, y + h * 0.40)], 8), c, wide)
            t.poly(leaf((x + k * w * 0.02, y + h * 0.26), (x + k * w * 0.24, y - h * 0.02), w * 0.055, -0.22 * k)[0], c)
            t.poly(leaf((x + k * w * 0.02, y + h * 0.12), (x + k * w * 0.17, y - h * 0.14), w * 0.045, -0.2 * k)[0], c)
            t.line(spiral(x + k * w * 0.21, y + h * 0.13, w * 0.09, 1.3, 0.4, k), c, wide * 0.8)
        t.poly(leaf((x, y + h * 0.10), (x, y - h * 0.27), w * 0.06)[0], c)
    for x, y in ((w / 2, h / 2), (0, 0), (w, 0), (0, h), (w, h)):
        motif(x, y)
    tile, a = np.array(t.done()), np.array(im)
    big = np.tile(tile, (a.shape[0] // t.h + 1, a.shape[1] // t.w + 1, 1))[:a.shape[0], :a.shape[1]]
    under = Image.fromarray(a, "RGBA")
    big[..., 3] = np.minimum(big[..., 3], a[..., 3])
    under.alpha_composite(Image.fromarray(big, "RGBA"))
    return under


def cloth(w, h, c, seed=1, rough=0.16, cells=((5, 1), (30, 0.6), (160, 0.5))):
    n = noise(w, h, cells, seed)
    k = 1 - rough / 2 + rough * n
    return Image.fromarray(np.dstack([np.clip(k * v, 0, 255) for v in c[:3]] + [np.full((h, w), 255.0)]).astype(np.uint8), "RGBA")


def hide(w, h, c, seed=1, worn=0.42):
    """Leather with darker clouds and pale scratches."""
    n, m = noise(w, h, [(4, 1), (11, 0.8), (40, 0.4)], seed), noise(w, h, [(90, 1), (260, 0.8)], seed + 5)
    k = 1 - worn / 2 + worn * n + 0.10 * (m - 0.5)
    s = Sheet(w, h, None, seed)
    r = s.luck.random
    for _ in range(int(w * h / 2600)):
        x, y, l, a = r() * w, r() * h, 4 + r() * 16, r() * 3.14
        s.line([(x, y), (x + math.cos(a) * l, y + math.sin(a) * l)], (*[min(255, round(v * 1.45 + 20)) for v in c[:3]], int(30 + r() * 60)), 0.7)
    im = Image.fromarray(np.dstack([np.clip(k * v, 0, 255) for v in c[:3]] + [np.full((h, w), 255.0)]).astype(np.uint8), "RGBA")
    im.alpha_composite(s.done())
    return im


def finished(s, under=None):
    """Drawing on top of cloth."""
    top = s.done()
    if under is None:
        return top
    under = under.copy()
    under.alpha_composite(top)
    return under


# ---- Motifs of the costumes
def heart(s, x, y, r, c=RED, edge=DARK, rim=None, wide=1.0):
    q = smooth([(0, 0.95), (-0.62, 0.30), (-0.98, -0.22), (-0.72, -0.78), (-0.28, -0.80), (0, -0.42), (0.28, -0.80), (0.72, -0.78), (0.98, -0.22), (0.62, 0.30)], 7, True)
    if rim:
        s.poly([(x + a * r * 1.22, y + (b + 0.0) * r * 1.2) for a, b in q], rim, edge, wide)
    s.poly([(x + a * r, y + b * r) for a, b in q], c, edge, wide * 0.8)
    s.line(smooth([(x - 0.62 * r, y - 0.18 * r), (x - 0.58 * r, y - 0.48 * r), (x - 0.36 * r, y - 0.58 * r)], 4), (255, 190, 186, 210), max(0.8, r * 0.12))
    return s


def thorns(s, pts, c, edge=None, wide=2.0, gap=13.0, size=7.0):
    """A stem with thorns to both sides."""
    line, far, k = smooth(pts, 12), 0.0, 1
    if edge:
        s.line(line, edge, wide + 1.6)
    s.line(line, c, wide)
    for i in range(1, len(line)):
        a, b = np.array(line[i - 1]), np.array(line[i])
        far += np.linalg.norm(b - a)
        if far > gap:
            far, k = 0.0, -k
            w = (b - a) / (np.linalg.norm(b - a) or 1)
            q = np.array([-w[1], w[0]]) * k
            s.poly([tuple(b - w * wide * 1.1), tuple(b + q * size + w * size * 0.55), tuple(b + w * wide * 1.1)], c, edge, 0.7)
    return s


def chain(s, pts, c, edge=DARK, size=5.0):
    line, far, flat = smooth(pts, 12), 0.0, True
    for i in range(1, len(line)):
        a, b = np.array(line[i - 1]), np.array(line[i])
        far += np.linalg.norm(b - a)
        if far < size * 1.35:
            continue
        far, flat, w = 0.0, not flat, (b - a) / (np.linalg.norm(b - a) or 1)
        n = np.array([-w[1], w[0]])
        if flat:
            o = [tuple(b + w * math.cos(t) * size + n * math.sin(t) * size * 0.62) for t in np.linspace(0, TAU, 17)]
            s.line(o, edge, size * 0.62)
            s.line(o, c, size * 0.36)
        else:
            s.line([tuple(b - w * size * 0.75), tuple(b + w * size * 0.75)], edge, size * 0.75)
            s.line([tuple(b - w * size * 0.75), tuple(b + w * size * 0.75)], c, size * 0.42)
    return s


def oak(s, x, y, r, turn, c, edge=None):
    """A leaf with round lobes."""
    out = []
    for i, (u, v) in enumerate([(0.0, 0.03), (0.12, 0.13), (0.24, 0.10), (0.34, 0.30), (0.46, 0.16), (0.58, 0.36), (0.70, 0.17), (0.82, 0.27), (0.92, 0.12), (1.0, 0.0)]):
        out.append((u, v))
    q = smooth(out + [(u, -v) for u, v in out[-2::-1]], 4, True)
    c0, n0 = math.cos(turn), math.sin(turn)
    at = lambda p: [(x + (u * c0 - v * n0) * r, y + (u * n0 + v * c0) * r) for u, v in p]
    s.poly(at(q), c, edge, 0.8)
    s.line(at([(-0.18, 0), (0.95, 0)]), edge or dim(c, 0.55), 0.9)
    for u in (0.28, 0.5, 0.72):
        for k in (-1, 1):
            s.line(at([(u - 0.06, 0), (u + 0.05, 0.15 * k)]), edge or dim(c, 0.55), 0.6)
    return s


def sabre(s, a, b, bend, wide, c=SILVER, edge=DARK):
    """A curved blade from the grip a to the point b."""
    a, b = np.array(a, float), np.array(b, float)
    way = b - a
    side = np.array([-way[1], way[0]])
    n, l, r = 18, [], []
    for i in range(n + 1):
        t = i / n
        m = a + way * t + side * bend * math.sin(math.pi * min(1, t * 1.02))
        w = wide * (1 - 0.15 * t) * (1 if t < 0.75 else (1 - t) / 0.25)
        q = side / np.linalg.norm(side) * w
        l.append(tuple(m + q))
        r.append(tuple(m - q))
    s.poly(l + r[::-1], c, edge, 1.0)
    s.line([tuple((np.array(p) + np.array(q)) / 2 + (np.array(p) - np.array(q)) * 0.18) for p, q in zip(l, r)][1:-3], dim(c, 0.72), 0.9)
    return s


def flower(s, x, y, r, petals=6, c=GOLD, heartc=(150, 80, 30), edge=None, turn=0.0):
    for i in range(petals):
        a = turn + TAU * i / petals
        s.poly(leaf((x + math.cos(a) * r * 0.2, y + math.sin(a) * r * 0.2), (x + math.cos(a) * r, y + math.sin(a) * r), r * 0.24)[0], c, edge, 0.6)
    s.dot(x, y, r * 0.30, heartc, edge, 0.6)
    return s


def lavender(s, x, y, h, lean=0.0, c=(150, 124, 200), stem=(150, 140, 96)):
    top = (x + lean * h, y - h)
    s.line(smooth([(x, y), (x + lean * h * 0.4, y - h * 0.5), top], 6), stem, 0.9)
    for i in range(7):
        t = 0.52 + 0.48 * i / 6
        px, py, r = x + lean * h * t ** 1.4, y - h * t, h * 0.055 * (1.25 - 0.7 * (i / 6))
        for k in (-1, 1):
            s.dot(px + k * r * 0.9, py, r, c if i % 2 else dim(c, 1.18), ry=r * 1.15)
    return s


def yarrow(s, x, y, h, lean=0.0, c=GOLD, stem=(178, 140, 78), pale=(236, 214, 160)):
    top = (x + lean * h, y - h)
    line = smooth([(x, y), (x + lean * h * 0.25, y - h * 0.5), top], 8)
    s.line(line, stem, 1.6)
    for i in (5, 8, 11):
        for k in (-1, 1):
            p = line[min(i + (k > 0), len(line) - 1)]
            s.poly(leaf(p, (p[0] + k * h * 0.20, p[1] - h * 0.10), h * 0.030, 0.14 * k)[0], stem)
    for i in range(9):
        a = (i - 4) / 4
        px, py = top[0] + a * h * 0.17, top[1] + abs(a) ** 2 * h * 0.045 - h * 0.05
        s.line([top, (px, py)], stem, 0.8)
        s.dot(px, py, h * 0.030, pale if i % 2 else c, dim(c, 0.6), 0.6)
        s.dot(px + h * 0.012, py - h * 0.028, h * 0.022, c if i % 2 else pale, dim(c, 0.6), 0.5)
    return s


def plume(s, a, b, wide, c=GOLD, edge=(120, 82, 34), bend=0.1, barbs=11):
    """A feather with a quill and barbs."""
    o, vein = leaf(a, b, wide, bend)
    s.poly(o, c, edge, 0.8)
    n = len(vein)
    for i in range(barbs):
        t = (i + 1) / (barbs + 1)
        p = np.array(vein[min(n - 1, int(t * (n - 1)))])
        way = np.array(b, float) - np.array(a, float)
        way /= np.linalg.norm(way) or 1
        q = np.array([-way[1], way[0]])
        for k in (-1, 1):
            e = p + (q * k * 0.8 + way * 0.75) * wide * 0.82 * math.sin(math.pi * min(1, t * 0.9 + 0.08)) ** 0.7
            s.line([tuple(p), tuple(e)], edge, 0.6)
    s.line(vein, edge, 1.1)
    return s


def scroll(s, x, y, r, k, c, wide=1.6, leafs=True):
    """Two curls that part from each other."""
    s.line(spiral(x + k * r * 0.6, y, r * 0.55, 1.5, math.pi if k > 0 else 0, k), c, wide)
    s.line(smooth([(x, y), (x + k * r * 0.5, y - r * 0.9), (x + k * r * 1.5, y - r * 0.5), (x + k * r * 2.0, y - r * 0.05)], 6), c, wide)
    s.line(spiral(x + k * r * 1.75, y + r * 0.18, r * 0.34, 1.3, -math.pi / 2, k), c, wide * 0.9)
    if leafs:
        for u, v, a, b in ((0.4, -0.75, 0.5, -1.35), (1.05, -0.78, 1.5, -1.3), (1.6, -0.45, 2.15, -0.8)):
            s.poly(leaf((x + k * u * r, y + v * r), (x + k * a * r, y + b * r), r * 0.13, 0.15 * k)[0], c)
    return s


def torn(im, seed=1, deep=26, side=0, teeth=26, holes=0):
    """The lower edge comes apart: clear below a ragged line."""
    a = np.array(im)
    h, w = a.shape[:2]
    luck = np.random.default_rng(seed)
    line, x = np.zeros(w), 0
    while x < w:
        n = int(w / teeth * (0.35 + luck.random() * 1.3)) + 2
        tip, d = luck.random() * n, deep * (0.25 + 0.75 * luck.random() ** 1.6)
        for i in range(min(n, w - x)):
            line[x + i] = d * (i / max(1, tip) if i < tip else (n - i) / max(1, n - tip))
        x += n
    y = np.arange(h)[:, None]
    a[..., 3] = np.where(y < h - 2 - deep + line[None, :], a[..., 3], 0)
    for _ in range(holes):
        cx, cy, r = luck.random() * w, h * (0.35 + 0.5 * luck.random()), 2 + luck.random() * 7
        yy, xx = np.mgrid[0:h, 0:w]
        a[..., 3][((xx - cx) / r) ** 2 + ((yy - cy) / (r * 1.8)) ** 2 < 1 + 0.4 * np.sin(np.arctan2(yy - cy, xx - cx) * 5)] = 0
    return Image.fromarray(a, "RGBA")


def border(s, w, y, c, wide=1.4, size=11.0, ends=(0, 0)):
    """A running branch along the hem."""
    n = max(4, round((w - ends[0] - ends[1]) / 46))
    pts = [(ends[0] + (w - ends[0] - ends[1]) * i / n, y + (5 if i % 2 else -5)) for i in range(n + 1)]
    vine(s, pts, c, wide, size, None, 12, False)
    return s


# ---- Alrik
def alrik_top():
    s = Wrap(0.79, 1.56)
    gold, grey = (178, 160, 112), (166, 172, 190)
    ground = damask(cloth(s.w, s.h, (23, 25, 37), 4, 0.12), (39, 43, 62), 66, 1, 0.9)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    # Seams, then the two borders along the middle and the clasps.
    for k in (-1, 1):
        for back in (False, True):
            s.line(s.on(smooth([(k * 0.112, 1.44), (k * 0.088, 1.30), (k * 0.078, 1.15), (k * 0.100, 0.98), (k * 0.118, 0.79)], 6), back), (20, 22, 36), 1.6)
        s.line(F([(k * 0.0125, 1.49), (k * 0.0125, 1.00)]), DARK, 4.4)
        s.line(F([(k * 0.0125, 1.49), (k * 0.0125, 1.00)]), grey, 2.4)
    s.line(F([(0, 1.47), (0, 1.02)]), DARK, 1.6)
    for y in (1.315, 1.235, 1.155):
        x, q = s.at(0, y)
        for k in (-1, 1):
            for dy in (-1, 1):
                o = smooth([(x, q), (x + k * 13, q + dy * 9), (x + k * 25, q + dy * 6), (x + k * 20, q)], 5)
                s.line(o, DARK, 4.6)
                s.line(o, SILVER, 2.4)
            s.dot(x + k * 31, q, 3.2, SILVER, DARK, 1)
            s.dot(x + k * 25, q - 7, 2.6, SILVER, DARK, 1)
            s.dot(x + k * 25, q + 7, 2.6, SILVER, DARK, 1)
        s.dot(x, q, 5.2, SILVER, DARK, 1.2)
        s.dot(x - 1.4, q - 1.6, 1.6, (255, 255, 255))
    # Thorns, a silver branch and one of gold climb over the chest on his right.
    sil = (196, 204, 222)
    for pts, c, w in (([(-0.030, 1.02), (-0.050, 1.12), (-0.036, 1.22), (-0.066, 1.32), (-0.118, 1.41)], sil, 2.6), ([(-0.046, 1.24), (-0.030, 1.34), (-0.050, 1.42), (-0.090, 1.47)], gold, 2.2), ([(-0.060, 1.31), (-0.105, 1.335), (-0.142, 1.385)], sil, 2.2)):
        vine(s, F(pts), c, w, 14, None, 17)
    s.poly(leaf(*F([(-0.055, 1.27), (-0.128, 1.400)]), 7.5, -0.16)[0], SILVER, DARK, 1)
    s.poly(leaf(*F([(-0.040, 1.20), (-0.098, 1.300)]), 5.5, -0.16)[0], SILVER, DARK, 1)
    heart(s, *s.at(-0.112, 1.442), 9)
    heart(s, *s.at(-0.032, 1.105), 5)
    vine(s, F([(0.050, 1.05), (0.064, 1.16), (0.050, 1.28), (0.080, 1.40)]), (92, 104, 142), 2.0, 13, None, 17)
    # Chains and hearts at the lower corners, silver along the hem.
    for k in (-1, 1):
        chain(s, F([(k * 0.030, 0.985), (k * 0.052, 0.93), (k * 0.060, 0.87), (k * 0.108, 0.838)]), sil, DARK, 4.6)
        vine(s, F([(k * 0.150, 0.835), (k * 0.110, 0.862), (k * 0.085, 0.90), (k * 0.088, 0.95)]), gold, 1.8, 11, None, 14)
        heart(s, *s.at(k * 0.070, 0.832), 7.5)
        heart(s, *s.at(k * 0.062, 0.892), 4.5)
        oak(s, *s.at(k * 0.045, 0.835, True), 34, -math.pi / 2 - k * 0.35, (128, 134, 84), (44, 48, 34))
        oak(s, *s.at(k * 0.085, 0.830, True), 30, -math.pi / 2 + k * 0.15, (150, 142, 88), (44, 48, 34))
        oak(s, *s.at(k * 0.060, 0.905, True), 26, -math.pi / 2 + k * 0.5, (128, 134, 84), (44, 48, 34))
        vine(s, B([(k * 0.040, 0.99), (k * 0.085, 0.965), (k * 0.120, 0.985)]), (92, 104, 142), 1.6, 9)
    s.round(0.812, DARK, 5.2).round(0.812, grey, 3.0)
    # The back: two crossed sabres and a third one across, a heart within thorns.
    thorns(s, B([(0.0, 1.090), (-0.046, 1.150), (-0.098, 1.200), (-0.112, 1.275), (-0.074, 1.325), (-0.02, 1.318)]), sil, DARK, 3.2, 14, 8)
    thorns(s, B([(0.0, 1.090), (0.050, 1.145), (0.102, 1.205), (0.108, 1.280), (0.070, 1.330), (0.02, 1.318)]), sil, DARK, 3.2, 14, 8)
    thorns(s, B([(-0.026, 1.135), (0.022, 1.092), (0.034, 1.052)]), sil, DARK, 2.4, 11, 6)
    chain(s, B([(0.108, 1.300), (0.106, 1.365), (0.080, 1.392), (0.058, 1.400)]), sil, DARK, 4.4)
    oak(s, *s.at(0.112, 1.262, True), 24, -0.9, (150, 142, 88), (44, 48, 34))
    oak(s, *s.at(-0.108, 1.215, True), 20, -2.4, (128, 134, 84), (44, 48, 34))
    sabre(s, *B([(-0.066, 1.300), (0.024, 1.455)]), 0.10, 5.2)
    sabre(s, *B([(0.066, 1.300), (-0.024, 1.455)]), -0.10, 5.2)
    sabre(s, *B([(0.078, 1.344), (-0.076, 1.352)]), 0.12, 4.4)
    heart(s, *s.at(0.004, 1.235, True), 27, RED, DARK, (196, 158, 90), 1.4)
    for x, y in ((-0.088, 1.355), (0.064, 1.180), (-0.055, 1.125), (0.046, 1.118)):
        heart(s, *s.at(x, y, True), 5)
    return finished(s, ground)


def sleeve(w=250, h=430, draw=None, ground=None):
    """Around an arm: the outer side in the middle, the shoulder on top."""
    s = Sheet(w, h)
    if draw:
        draw(s, w, h)
    return finished(s, ground)


def alrik_sleeve():
    grey, gold = (166, 172, 190), (190, 168, 112)

    def draw(s, w, h):
        s.line(smooth([(w * 0.5, 0), (w * 0.47, h * 0.4), (w * 0.5, h * 0.80)], 6), (20, 22, 36), 1.8)
        s.box(0, h * 0.80, w, h * 0.20, (27, 29, 42))
        for y in (0.80, 0.985):
            s.line([(0, h * y), (w, h * y)], DARK, 5)
            s.line([(0, h * y), (w, h * y)], grey, 3)
        for x in (0.25, 0.75):
            heart(s, w * x, h * 0.89, 9)
            for k in (-1, 1):
                vine(s, [(w * x + k * 14, h * 0.90), (w * x + k * 34, h * 0.865), (w * x + k * 60, h * 0.92)], gold, 1.8, 12, None, 13)
    return sleeve(250, 430, draw, damask(cloth(250, 430, (23, 25, 37), 6, 0.12), (39, 43, 62), 62, 2, 0.9))


def alrik_cape():
    w, h = 470, 560
    s, gold = Sheet(w, h), (186, 150, 92)
    for x in np.linspace(0.06, 0.94, 8):
        s.line(smooth([(w * x, 0), (w * (x + 0.012), h * 0.5), (w * x, h)], 6), (40, 27, 24), 1.4)
    border(s, w, h - 34, gold, 1.8, 13)
    for y in (h - 7, h - 60):
        s.line([(0, y), (w, y)], gold, 1.8)
    for x in (5, w - 5):
        s.line([(x, 0), (x, h)], gold, 2.6)
    return finished(s, cloth(w, h, (76, 55, 48), 8, 0.30))


def alrik_lining():
    w, h = 470, 560
    s, pale = Sheet(w, h), (226, 196, 200)
    vine(s, [(26, h - 24), (w * 0.3, h - 44), (w * 0.5, h - 20), (w * 0.75, h - 46), (w - 26, h - 24)], pale, 2.0, 16, None, 17)
    for k, x in ((1, 22), (-1, w - 22)):
        vine(s, [(x, h - 26), (x + k * 18, h - 90), (x + k * 6, h - 150), (x + k * 26, h - 200)], pale, 2.0, 14, None, 16)
    bird(s, w * 0.80, h - 132, 58, {"feather": (246, 244, 240), "covert": (228, 226, 228), "plume": (240, 238, 236), "eye": (220, 214, 214), "pupil": (170, 120, 130), "head": (250, 248, 244), "body": (250, 248, 244), "beak": (240, 210, 150), "arm": (250, 248, 244)}, (110, 30, 48), 1.0)
    s.poly(star(w * 0.80, h - 206, 11, 8, 0.30), (250, 248, 244))
    s.line([(0, h - 5), (w, h - 5)], (190, 110, 120), 2.4)
    return finished(s, cloth(w, h, (156, 32, 54), 9, 0.22))


# ---- Valjeri
WINED, WINEL, VIOLET, OLDGOLD = (84, 22, 36), (112, 38, 52), (62, 32, 50), (206, 162, 86)


def limb(s, pts, wide, c, edge=None, line=1.2, fine=8):
    """A stroke whose width changes on the way."""
    mid = smooth(pts, fine)
    n, l, r = len(mid), [], []
    for i, p in enumerate(mid):
        t = i / (n - 1) * (len(wide) - 1)
        k = min(len(wide) - 2, int(t))
        w = wide[k] + (wide[k + 1] - wide[k]) * (t - k)
        q = np.array(mid[min(n - 1, i + 1)]) - np.array(mid[max(0, i - 1)])
        q = np.array([-q[1], q[0]]) / (np.linalg.norm(q) or 1) * w
        l.append(tuple(np.array(p) + q))
        r.append(tuple(np.array(p) - q))
    s.poly(l + r[::-1], c, edge, line)
    return mid, l, r


def dragon(s, x, y, k, c=(222, 178, 96), dark=(150, 104, 44), edge=(74, 44, 24)):
    """Three heads and two wings, seen from above. k is half its height."""
    pale = (244, 212, 140)
    at = lambda q: [(x + a * k, y + b * k) for a, b in q]
    for m in (-1, 1):
        e = lambda q: at([(a * m, b) for a, b in q])
        top, tips = (0.60, -0.92), [(0.74, 0.66), (0.98, 0.10), (0.56, 0.30), (0.36, 0.14)]
        skin = [(0.10, -0.34)] + smooth([(0.10, -0.34), (0.34, -0.50), (0.50, -0.70), top], 6) + smooth([top, (0.84, -0.60), (0.99, -0.20), (0.96, 0.24), tips[0]], 6)
        skin += smooth([tips[0], (0.70, 0.40), (0.62, 0.32), tips[2]], 5) + smooth([tips[2], (0.50, 0.12), (0.44, 0.08), tips[3]], 5) + smooth([tips[3], (0.30, 0.02), (0.22, 0.0), (0.12, 0.02)], 5)
        s.poly(e(skin), c, edge, 1.6)
        s.poly(e(smooth([(0.16, -0.30), (0.40, -0.34), (0.60, -0.70), (0.56, -0.20), (0.50, 0.08), (0.36, 0.0), (0.16, -0.02)], 6, True)), dim(c, 0.86))
        for q in (tips[0], tips[2], tips[3], (0.98, -0.06)):
            limb(s, e([top, (top[0] * 0.55 + q[0] * 0.45 + 0.05, top[1] * 0.5 + q[1] * 0.5), q]), [k * 0.022, k * 0.014, k * 0.006], pale, edge, 0.9)
        limb(s, e([(0.08, -0.30), (0.30, -0.46), (0.48, -0.66), top, (0.66, -1.06)]), [k * 0.075, k * 0.055, k * 0.045, k * 0.034, k * 0.004], pale, edge, 1.4)
    # Side heads first, then the one in the middle.
    def head(neck, wide, way, only=False):
        if not only:
            limb(s, at(neck), [w * k for w in wide], c, edge, 1.5)
        hx, hy = neck[-1]
        p = lambda q: at([(hx + a * way, hy + b) for a, b in q])
        for a, b in ((0.02, -0.10), (0.07, -0.05)):
            limb(s, p([(a, b), (a + 0.09, b - 0.07), (a + 0.20, b - 0.09)]), [k * 0.020, k * 0.013, k * 0.002], pale, edge, 0.9)
        s.poly(p(smooth([(0.06, -0.10), (-0.05, -0.105), (-0.17, -0.055), (-0.27, -0.035), (-0.285, 0.005), (-0.17, 0.02), (-0.09, 0.03), (0.05, 0.07)], 5, True)), c, edge, 1.4)
        s.poly(p(smooth([(0.02, 0.05), (-0.08, 0.045), (-0.16, 0.055), (-0.225, 0.075), (-0.15, 0.10), (-0.03, 0.10)], 5, True)), dark, edge, 1.2)
        for a in (-0.24, -0.20, -0.155):
            s.poly(p([(a - 0.012, 0.008), (a + 0.012, 0.012), (a, 0.045)]), (250, 244, 224))
        s.dot(*p([(-0.055, -0.052)])[0], k * 0.020, (190, 40, 40), edge, 0.8)
    head([(0.02, -0.26), (0.17, -0.40), (0.24, -0.58), (0.38, -0.70)], [0.10, 0.075, 0.062, 0.058], -1)
    head([(-0.02, -0.26), (-0.17, -0.40), (-0.24, -0.58), (-0.38, -0.70)], [0.10, 0.075, 0.062, 0.058], 1)
    for m in (-1, 1):
        e = lambda q: at([(a * m, b) for a, b in q])
        for a in ([(0.10, -0.18), (0.27, -0.16), (0.30, -0.02)], [(0.08, 0.20), (0.27, 0.22), (0.26, 0.40), (0.31, 0.46)]):
            limb(s, e(a), [k * 0.068, k * 0.050, k * 0.030], c, edge, 1.4)
            fx, fy = a[-1]
            for d in (-0.06, 0.0, 0.06):
                limb(s, e([(fx, fy), (fx + d * 0.8, fy + 0.05), (fx + d * 1.3, fy + 0.09)]), [k * 0.020, k * 0.014, k * 0.002], pale, edge, 0.8)
    trunk = [(0.04, -0.90), (-0.05, -0.72), (0.05, -0.50), (0.0, -0.30), (0.02, -0.10), (-0.02, 0.20), (-0.08, 0.50), (-0.02, 0.80), (0.20, 0.92), (0.38, 0.76), (0.28, 0.60), (0.12, 0.70), (0.06, 0.94), (0.10, 1.10)]
    mid, l, r = limb(s, at(trunk), [w * k for w in (0.060, 0.070, 0.088, 0.135, 0.155, 0.13, 0.085, 0.068, 0.058, 0.048, 0.040, 0.034, 0.026, 0.018)], c, edge, 1.6)
    s.poly(at(smooth([(0.02, 1.08), (0.14, 1.12), (0.20, 1.10), (0.13, 1.27), (0.03, 1.19)], 3, True)), c, edge, 1.3)
    n = len(mid)
    for i in range(10, n - 8, 2):
        a, b = np.array(l[i]), np.array(r[i])
        way = np.array(mid[min(n - 1, i + 2)]) - np.array(mid[i])
        s.line(smooth([tuple(a), tuple((a + b) / 2 + way * 0.9), tuple(b)], 5), dark, 1.0)
        for q in (0.33, 0.67):
            u = a + (b - a) * q
            s.line([tuple(u + way * 0.55), tuple(u + way * 1.1)], dark, 0.8)
    head([(0.0, -0.78), (0.04, -0.90)], [0.064, 0.060], 1, True)
    for i in range(6):
        px, py = at([[(0.055, -0.47), (0.075, -0.55), (0.045, -0.63), (0.005, -0.70), (-0.0, -0.78), (0.045, -0.86)][i]])[0]
        s.poly([(px - k * 0.01, py - k * 0.03), (px + k * 0.055, py - k * 0.035), (px + k * 0.0, py + k * 0.03)], pale, edge, 0.8)


def valjeri_top():
    s = Wrap(0.96, 1.56, 0.18)
    red = damask(cloth(s.w, s.h, WINED, 11, 0.16), WINEL, 52, 5, 0.75)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    veil = Sheet(s.w, s.h)
    # A veil of black lace over the shoulders, with an opening shaped like a heart.
    veil.box(0, 0, s.w, s.h, (24, 18, 26, 208))
    for x, y in ((x, y) for x in range(0, s.w, 9) for y in range(0, s.h, 9)):
        veil.dot(x + (y // 9 % 2) * 4.5, y, 1.5, (16, 11, 18, 235))
    veil = np.array(veil.done())
    hole = Sheet(s.w, s.h)
    hole.poly(F(smooth([(0, 1.478), (0.040, 1.432), (0.092, 1.392), (0.106, 1.352), (0.10, 1.24), (-0.10, 1.24), (-0.106, 1.352), (-0.092, 1.392), (-0.040, 1.432)], 6, True)), (0, 0, 0, 255))
    hole.poly(B([(-0.120, 1.60), (0.120, 1.60), (0.135, 1.42), (0.105, 1.34), (0.0, 1.30), (-0.105, 1.34), (-0.135, 1.42)]), (0, 0, 0, 255))
    veil[..., 3] = np.minimum(veil[..., 3], 255 - np.asarray(hole.done())[..., 3])
    # Scallops of lace along its edge.
    rim = smooth([(0, 1.472), (0.040, 1.432), (0.092, 1.392), (0.108, 1.352)], 9)
    for k in (-1, 1):
        for i, (x, y) in enumerate(rim):
            if i % 3 == 0:
                q = s.at(k * x, y)
                s.dot(*q, 6.2, (26, 18, 26, 235), (12, 8, 14), 1.0)
                s.dot(*q, 2.4, (120, 92, 88, 160))
        vine(s, F([(k * 0.050, 1.452), (k * 0.100, 1.440), (k * 0.140, 1.405)]), (70, 50, 48), 1.4, 9)
    # The bodice below it.
    mask = Sheet(s.w, s.h)
    edge = [(0, 1.292), (0.030, 1.328), (0.072, 1.352), (0.112, 1.345), (0.150, 1.330), (0.179, 1.326)]
    up = smooth([(-x, y) for x, y in edge[::-1]] + edge[1:], 5)
    mask.poly(F(up + [(0.18, 0.90), (-0.18, 0.90)]), (0, 0, 0, 255))
    low = smooth([(-0.179, 1.326), (-0.12, 1.300), (0, 1.270), (0.12, 1.300), (0.179, 1.326)], 6)
    mask.poly(B(low + [(0.18, 0.90), (-0.18, 0.90)]), (0, 0, 0, 255))
    for k in (-1, 1):
        mask.poly(F([(k * 0.122, 1.33), (k * 0.150, 1.33), (k * 0.166, 1.50), (k * 0.140, 1.50)]), (0, 0, 0, 255))
    mask = np.asarray(mask.done())[..., 3]
    # Gold along every edge and seam.
    g, d = OLDGOLD, (70, 30, 24)
    for c, w in ((d, 5.0), (g, 3.0)):
        s.line(F(up), c, w)
        s.line(B(low), c, w)
        for k in (-1, 1):
            s.line(F([(k * 0.125, 1.345), (k * 0.143, 1.50)]), c, w * 0.7)
            s.line(F([(k * 0.151, 1.335), (k * 0.165, 1.50)]), c, w * 0.7)
            s.line(F(smooth([(k * 0.088, 1.345), (k * 0.070, 1.24), (k * 0.058, 1.12), (k * 0.050, 1.02)], 6)), c, w * 0.8)
            s.line(F(smooth([(k * 0.150, 1.330), (k * 0.128, 1.22), (k * 0.108, 1.10), (k * 0.100, 1.0)], 6)), c, w * 0.7)
            s.line(F([(k * 0.010, 1.290), (k * 0.010, 1.0)]), c, w * 0.6)
    for k in (-1, 1):
        for pts in ([(k * 0.034, 1.04), (k * 0.030, 1.14), (k * 0.044, 1.22), (k * 0.034, 1.29)], [(k * 0.030, 1.29), (k * 0.070, 1.318), (k * 0.115, 1.316)]):
            vine(s, F(pts), g, 1.8, 13, None, 15)
        flower(s, *s.at(k * 0.040, 1.250), 9, 8, g, (150, 74, 26), d)
        flower(s, *s.at(k * 0.030, 1.180), 7, 8, g, (150, 74, 26), d)
        flower(s, *s.at(k * 0.096, 1.290), 7, 7, g, (150, 74, 26), d)
        lavender(s, *s.at(k * 0.040, 1.105), 34, 0.10 * k)
        lavender(s, *s.at(k * 0.026, 1.095), 28, -0.05 * k)
    s.poly(F([(0, 1.312), (0.006, 1.298), (0, 1.27), (-0.006, 1.298)]), (240, 214, 150), d, 1)
    im = np.array(red)
    im[..., 3] = mask
    base = Image.fromarray(veil, "RGBA")
    base.alpha_composite(Image.fromarray(im, "RGBA"))
    return finished(s, base)


def valjeri_collar():
    w, h = 340, 72
    s = Sheet(w, h)
    for y in (4, h - 5):
        s.line([(0, y), (w, y)], OLDGOLD, 3.2)
    border(s, w, h / 2, OLDGOLD, 1.8, 14)
    return finished(s, cloth(w, h, WINED, 12, 0.14))


def valjeri_sleeve():
    w, h, g = 250, 430, (206, 164, 92)

    def draw(s, w, h):
        s.box(0, 0, w, h, (26, 20, 28, 214))
        for y in range(0, h, 8):
            for x in range(0, w, 8):
                s.dot(x + (y // 8 % 2) * 4, y, 1.2, (14, 10, 16, 240))
        for k in (-1, 1):
            vine(s, [(w * 0.5 + k * 12, h * 0.40), (w * 0.5 + k * 34, h * 0.28), (w * 0.5 + k * 16, h * 0.16), (w * 0.5 + k * 38, h * 0.04)], g, 2.0, 15, None, 17)
            s.line(smooth([(w * 0.5, h * 0.44), (w * 0.5 + k * 26, h * 0.60), (w * 0.5 + k * 60, h * 0.80)], 6), g, 3.0)
            vine(s, [(w * 0.5 + k * 10, h * 0.80), (w * 0.5 + k * 6, h * 0.70), (w * 0.5 + k * 16, h * 0.60)], g, 1.8, 12, None, 14)
            scroll(s, w * 0.5 + k * 78, h * 0.74, 15, k, g, 1.8)
        for y in (0.36, 0.44):
            s.poly([(w * 0.5, h * y - 10), (w * 0.5 + 6, h * y), (w * 0.5, h * y + 10), (w * 0.5 - 6, h * y)], (240, 240, 246), (120, 90, 50), 1.2)
        s.box(0, h * 0.825, w, h, WINED)
        for y in (0.832, 0.990):
            s.line([(0, h * y), (w, h * y)], OLDGOLD, 3.4)
        s.line([(0, h * 0.952), (w, h * 0.952)], OLDGOLD, 1.8)
        for x in (0.12, 0.31, 0.5, 0.69, 0.88):
            # Goblets.
            cx, cy = w * x, h * 0.892
            s.poly(smooth([(cx - 9, cy - 12), (cx + 9, cy - 12), (cx + 7, cy - 2), (cx, cy + 3), (cx - 7, cy - 2)], 4, True), OLDGOLD, (90, 50, 24), 1)
            s.line([(cx, cy + 2), (cx, cy + 12)], OLDGOLD, 2.6)
            s.line([(cx - 7, cy + 13), (cx + 7, cy + 13)], OLDGOLD, 2.8)
        for x in range(0, w, 12):
            s.poly(leaf((x, h * 0.972), (x + 11, h * 0.972), 2.4)[0], OLDGOLD)
    return sleeve(w, h, draw)


def valjeri_skirt():
    w, h = 1240, 520
    s, g, silver = Sheet(w, h), OLDGOLD, (190, 186, 208)
    band = h - 74
    s.box(0, band, w, 74, (*VIOLET, 235))
    for y, c, t in ((band, g, 2.6), (h - 14, silver, 2.4), (h - 5, g, 4.0)):
        s.line([(0, y), (w, y)], c, t)
    border(s, w, band + 32, g, 2.0, 17)
    for x in np.arange(40, w, 82):
        flower(s, x, band + 32, 9, 8, g, (150, 74, 26), (70, 30, 24))
    # Borders along the opening in front.
    for k, x in ((1, 0), (-1, w)):
        s.box(min(x, x + k * 46), 0, 46, band, (*VIOLET, 235))
        for d in (4, 46):
            s.line([(x + k * d, 0), (x + k * d, band)], g, 3.0)
        vine(s, [(x + k * (22 + 6 * (i % 2)), band - i * 52) for i in range(9)], g, 1.9, 15, None, 16)
        for i in range(5):
            flower(s, x + k * 25, band - 50 - i * 92, 8, 8, g, (150, 74, 26), (70, 30, 24))
        # A bush of flowers beside it.
        cx = x + k * 118
        for dx, top, r in ((0, 190, 13), (-34, 130, 11), (36, 142, 12), (62, 84, 9), (-58, 78, 9)):
            vine(s, [(cx, band - 8), (cx + dx * 0.4, band - top * 0.5), (cx + dx, band - top + 14)], g, 1.8, 14, None, 16, False)
            flower(s, cx + dx, band - top, r, 9, (232, 190, 96), (176, 78, 30), (70, 30, 24))
        for dx in (-84, -20, 20, 90):
            lavender(s, cx + dx, band - 6, 84 + (dx % 3) * 14, 0.08 * (1 if dx > 0 else -1), (142, 118, 190))
    mid = w / 2
    for x in (mid - 330, mid - 165, mid, mid + 165, mid + 330):
        for k in (-1, 1):
            scroll(s, x + k * 6, band - 46, 32, k, silver, 2.4)
        lavender(s, x - 82, band - 8, 104, 0.05, (142, 118, 190))
        lavender(s, x - 66, band - 8, 84, 0.12, (142, 118, 190))
        s.poly(star(x, band - 96, 12, 8, 0.28), (236, 234, 244))
    return finished(s, damask(cloth(w, h, WINED, 13, 0.16), WINEL, 74, 6, 0.6))


def valjeri_panel():
    w, h = 460, 520
    s, g = Sheet(w, h), OLDGOLD
    for x in np.linspace(0.05, 0.95, 9):
        s.line([(w * (0.5 + (x - 0.5) * 0.5), 0), (w * x, h)], (22, 22, 32), 2.0)
    m, foot = w / 2, h - 74
    # A yarrow with its roots, two stems around each other.
    for k in (-1, 1):
        vine(s, [(m + k * 3, foot), (m - k * 22, foot - 90), (m + k * 20, foot - 190), (m - k * 12, foot - 290), (m + k * 6, foot - 370)], g, 2.4, 20, None, 24)
        for dx, dy in ((30, 26), (62, 16), (14, 34)):
            s.line(smooth([(m, foot - 2), (m + k * dx * 0.5, foot + dy * 0.4), (m + k * dx, foot + dy)], 6), g, 1.8)
        yarrow(s, m + k * 10, foot - 30, 176, 0.30 * k, g)
        yarrow(s, m + k * 24, foot - 6, 118, 0.62 * k, g)
        vine(s, [(m + k * 6, foot - 6), (m + k * 70, foot - 30), (m + k * 112, foot - 78)], g, 2.0, 18, None, 20)
        flower(s, m + k * 120, foot - 92, 14, 8, g, (150, 74, 26), (40, 28, 24))
        flower(s, m + k * 34, foot - 270, 10, 8, g, (150, 74, 26), (40, 28, 24))
        for dx, t in ((84, 100), (100, 76), (150, 120), (164, 92)):
            lavender(s, m + k * dx, foot + 8, t, 0.06 * k, (134, 116, 186))
    for y, c, t in ((h - 58, (150, 146, 176), 2.4), (h - 22, (150, 146, 176), 2.4), (h - 6, g, 4)):
        s.line([(0, y), (w, y)], c, t)
    border(s, w, h - 40, (170, 160, 170), 1.8, 14)
    return finished(s, cloth(w, h, (40, 40, 54), 14, 0.22))


def valjeri_over():
    w, h = 900, 300
    s, g = Sheet(w, h), OLDGOLD
    border(s, w, h - 34, g, 2.0, 17)
    for y, t in ((h - 62, 2.0), (h - 6, 4.4)):
        s.line([(0, y), (w, y)], g, t)
    for x in np.arange(38, w, 96):
        flower(s, x, h - 34, 9, 8, g, (150, 74, 26), (70, 30, 24))
    for k, x in ((1, 0), (-1, w)):
        s.line([(x + k * 4, 0), (x + k * 4, h)], g, 4)
        vine(s, [(x + k * 24, h - 60), (x + k * 34, h * 0.5), (x + k * 22, 10)], g, 1.9, 15, None, 16)
    return finished(s, damask(cloth(w, h, (94, 26, 42), 15, 0.18), (124, 44, 60), 66, 7, 0.7))


def valjeri_cape():
    w, h = 820, 980
    s, g, d = Sheet(w, h), OLDGOLD, (70, 30, 24)
    m = w / 2
    # Panels of scales to both sides.
    for k in (-1, 1):
        for j in range(17):
            for i in range(4):
                x, y = m + k * (208 + i * 26 + (j % 2) * 13), h * 0.60 + j * 17
                s.line(smooth([(x - 13, y), (x, y + 15), (x + 13, y)], 4), (84, 14, 30), 1.6)
    dragon(s, m, h * 0.415, 236)
    bird(s, m, h * 0.835, 74, {"feather": (246, 244, 240), "covert": (222, 222, 230), "plume": (240, 238, 236), "eye": (214, 210, 218), "pupil": (150, 140, 160), "head": (250, 248, 244), "body": (250, 248, 244), "beak": (240, 220, 170), "arm": (250, 248, 244)}, (92, 62, 84), 1.2)
    s.poly(star(m, h * 0.742, 15, 8, 0.28), (244, 244, 250))
    for k in (-1, 1):
        scroll(s, m + k * 34, h * 0.895, 26, k, (214, 208, 222), 2.4)
        vine(s, [(m + k * 46, h - 44), (m + k * 130, h - 62), (m + k * 212, h - 46), (m + k * 300, h - 76)], g, 2.4, 24, None, 26)
        x = m + k * (w / 2 - 34)
        vine(s, [(x, h - 40), (x - k * 14, h - 190), (x + k * 6, h - 330), (x - k * 8, h - 460)], g, 2.4, 24, None, 26)
        for dy in (120, 250, 372):
            flower(s, x - k * 18, h - dy, 16, 9, (232, 190, 96), (176, 78, 30), d)
            lavender(s, x - k * 34, h - dy + 60, 76, -0.1 * k, (150, 128, 200))
        for dx in (0, 34):
            oak(s, x - k * (40 + dx), h - 60 + dx * 0.4, 58, -math.pi / 2 - k * (0.7 + dx * 0.02), g, d)
        # Garlands from the shoulders.
        vine(s, [(m + k * 285, 40), (m + k * 270, 130), (m + k * 296, 220), (m + k * 276, 300)], g, 2.2, 20, None, 22)
        flower(s, m + k * 284, 120, 14, 8, g, (150, 74, 26), d)
        lavender(s, m + k * 262, 250, 66, 0.05, (150, 128, 200))
        vine(s, [(m + k * 20, 74), (m + k * 100, 58), (m + k * 190, 26)], g, 2.0, 19, None, 20)
    flower(s, m, 74, 17, 10, (232, 190, 96), (176, 78, 30), d)
    for a, t in ((4, 5.0), (15, 1.8)):
        s.line([(a, 0), (a, h - a), (w - a, h - a), (w - a, 0)], g, t)
    return finished(s, damask(cloth(w, h, WINED, 16, 0.18), WINEL, 86, 8, 0.35))


def valjeri_sash():
    w, h = 130, 460
    s, g, d = Sheet(w, h), OLDGOLD, (70, 30, 24)
    for a, t in ((4, 3.4), (12, 1.4)):
        s.line([(a, 0), (a, h - a), (w - a, h - a), (w - a, 0)], g, t)
    m = w / 2
    s.line([(m, 150), (m, h - 60)], d, 9)
    s.line([(m, 150), (m, h - 60)], g, 5.6)
    for y in (190, 250, 330, 372):
        s.line([(m - 6, y), (m + 6, y)], (244, 212, 140), 5)
    s.poly([(m, 24), (m + 13, 84), (m + 5, 118), (m - 5, 118), (m - 13, 84)], (240, 206, 130), d, 1.4)
    s.line([(m, 34), (m, 114)], dim(g, 0.7), 1.4)
    for k in (-1, 1):
        s.line(smooth([(m, 124), (m + k * 14, 128), (m + k * 24, 116), (m + k * 20, 104)], 5), d, 7)
        s.line(smooth([(m, 124), (m + k * 14, 128), (m + k * 24, 116), (m + k * 20, 104)], 5), g, 4)
        vine(s, [(m + k * 40, h - 30), (m + k * 32, h * 0.72), (m + k * 42, h * 0.5), (m + k * 34, h * 0.30)], (170, 126, 70), 1.4, 10, None, 13)
    s.poly([(m, h - 40), (m + 8, h - 62), (m - 8, h - 62)], g, d, 1)
    return finished(s, cloth(w, h, WINED, 17, 0.14))


# ---- Nonica on the road
def stitch(s, pts, c, wide=1.3, dash=6.0, gap=4.5):
    """A seam: short stitches along a line."""
    line, far, on, run = smooth(pts, 14), 0.0, True, []
    for i in range(1, len(line)):
        a, b = np.array(line[i - 1]), np.array(line[i])
        d = np.linalg.norm(b - a)
        n = max(1, int(d / 1.5))
        for j in range(n):
            q = a + (b - a) * (j + 1) / n
            far += d / n
            if on:
                run.append(tuple(q))
            if far > (dash if on else gap):
                if on and len(run) > 1:
                    s.line(run, c, wide)
                far, on, run = 0.0, not on, []
    return s


def seam(s, pts, dark, pale, off=5.0, wide=1.6):
    """A dark seam with stitches beside it."""
    line = smooth(pts, 10)
    s.line(line, dark, wide)
    a = np.array(line)
    w = np.gradient(a, axis=0)
    w /= np.linalg.norm(w, axis=1)[:, None] + 1e-9
    stitch(s, [tuple(q) for q in a + np.stack([-w[:, 1], w[:, 0]], 1) * off][::4], pale)
    return s


def pasted(base, other, shape):
    """Another cloth inside an outline."""
    m = Sheet(*base.size)
    for o in shape:
        m.poly(o, (0, 0, 0, 255))
    over = np.array(other)
    over[..., 3] = np.minimum(over[..., 3], np.asarray(m.done())[..., 3])
    base = base.copy()
    base.alpha_composite(Image.fromarray(over, "RGBA"))
    return base


LEATHER, STRAP, OLIVE = (60, 48, 44), (106, 72, 52), (82, 85, 58)


def abenteuer_top():
    s = Wrap(0.86, 1.56, 0.19)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    shirt = cloth(s.w, s.h, OLIVE, 21, 0.2)
    dark, pale = (36, 26, 26), (148, 110, 78)
    neck = [(0, 1.318), (0.030, 1.352), (0.058, 1.400), (0.074, 1.450), (0.080, 1.56)]
    arm = [(0.110, 1.56), (0.122, 1.46), (0.140, 1.385), (0.172, 1.330), (0.1899, 1.318)]
    shape = [F([(k * x, y) for x, y in neck] + [(k * x, y) for x, y in arm] + [(k * 0.1899, 0.86), (0, 0.86)]) for k in (-1, 1)]
    top = [(0.0, 1.492), (0.070, 1.500), (0.108, 1.56)]
    shape += [B([(k * x, y) for x, y in top] + [(k * x, y) for x, y in arm[1:]] + [(k * 0.1899, 0.86), (0, 0.86)]) for k in (-1, 1)]
    # Pleats of the shirt first, they end below the leather.
    q = Sheet(s.w, s.h)
    for k in (-1, 1):
        for i in range(1, 9):
            q.line(s.on([(k * i * 0.0095, 1.30), (k * i * 0.0095, 1.56)]), (52, 54, 36), 2.0)
            q.line(s.on([(k * (i * 0.0095 - 0.0025), 1.30), (k * (i * 0.0095 - 0.0025), 1.56)]), (112, 114, 78), 1.0)
    q.poly(s.on(smooth([(0, 1.478), (0.009, 1.440), (0.007, 1.395), (0, 1.372), (-0.007, 1.395), (-0.009, 1.440)], 5, True)), (206, 178, 142), (52, 54, 36), 1.4)
    stitch(q, s.on([(0.014, 1.33), (0.014, 1.49)]), (52, 54, 36))
    stitch(q, s.on([(-0.014, 1.33), (-0.014, 1.49)]), (52, 54, 36))
    shirt.alpha_composite(q.done())
    base = pasted(shirt, hide(s.w, s.h, LEATHER, 22, 0.55), shape)
    for k in (-1, 1):
        e = lambda l, back=False: s.on([(k * x, y) for x, y in l], back)
        for back in (False, True):
            s.line(e(arm if not back else arm[1:], back), dark, 3.4)
            seam(s, e([(0.100, 1.345), (0.088, 1.25), (0.080, 1.14), (0.098, 1.0), (0.112, 0.86)], back), dark, pale, 5 * k)
            seam(s, e([(0.158, 1.335), (0.140, 1.22), (0.132, 1.12), (0.148, 0.98), (0.160, 0.86)], back), dark, pale, 5 * k)
        s.line(e(neck), dark, 3.4)
        stitch(s, e([(x + 0.0085, y - 0.006) for x, y in neck]), pale)
        stitch(s, e([(x + 0.009, y - 0.002) for x, y in arm]), pale)
        seam(s, e([(0.034, 1.325), (0.046, 1.24), (0.050, 1.13), (0.060, 1.0), (0.066, 0.86)]), dark, pale, 5 * k)
        s.line(s.on([(k * 0.0125, 1.316), (k * 0.0125, 0.86)]), dark, 2.4)
        stitch(s, s.on([(k * 0.021, 1.318), (k * 0.021, 0.86)]), pale)
        s.line(e(top, True), dark, 3.4)
        stitch(s, e([(x, y - 0.011) for x, y in top], True), pale)
    s.poly(s.on([(-0.012, 1.312), (0.012, 1.312), (0.012, 0.86), (-0.012, 0.86)]), (30, 22, 22))
    # Laces cross each other from hole to hole.
    ys = np.arange(0.885, 1.312, 0.0245)
    for i, y in enumerate(ys):
        for k in (-1, 1):
            if i + 1 < len(ys):
                a, b = s.at(k * 0.0165, y), s.at(-k * 0.0165, ys[i + 1])
                s.line([a, b], (34, 22, 20), 6.0)
                s.line([a, b], (134, 84, 52), 3.6)
        for k in (-1, 1):
            s.dot(*s.at(k * 0.0165, y), 3.6, (150, 118, 72), (34, 22, 20), 1.2)
    seam(s, B([(0, 1.485), (0, 1.2), (0, 0.86)]), dark, pale, 5)
    for back in (False, True):
        s.line(s.on([(-0.189, 0.874), (0.189, 0.874)], back), dark, 2.0)
        stitch(s, s.on([(-0.189, 0.882), (0.189, 0.882)], back), pale)
    return finished(s, base)


def abenteuer_sleeve():
    w, h = 250, 430
    s, dark, pale = Sheet(w, h), (44, 26, 20), (168, 112, 74)
    c = hide(w, h, (104, 69, 52), 23, 0.6)
    for y, d in ((0.30, 9), (0.36, -7), (0.42, 8), (0.60, 7), (0.65, -6)):
        s.line(smooth([(w * 0.12, h * y), (w * 0.4, h * y + d), (w * 0.7, h * y - d * 0.6), (w * 0.92, h * y + d * 0.4)], 6), (*dark, 150), 2.2)
    seam(s, [(w * 0.20, 0), (w * 0.20, h * 0.66)], dark, pale, 5)
    seam(s, [(w * 0.80, 0), (w * 0.80, h * 0.66)], dark, pale, -5)
    # A patch on the elbow.
    o = smooth([(w * 0.5, h * 0.46), (w * 0.62, h * 0.50), (w * 0.62, h * 0.58), (w * 0.5, h * 0.625), (w * 0.38, h * 0.58), (w * 0.38, h * 0.50)], 6, True)
    s.poly(o, (92, 54, 36), dark, 2.0)
    stitch(s, [(w * 0.5 + (x - w * 0.5) * 0.84, h * 0.542 + (y - h * 0.542) * 0.88) for x, y in o][::5], pale)
    im = finished(s, c)
    # The bracer, pointed towards the elbow.
    s = Sheet(w, h)
    top = [(0, h * 0.70), (w * 0.28, h * 0.685), (w * 0.5, h * 0.645), (w * 0.72, h * 0.685), (w, h * 0.70)]
    im = pasted(im, hide(w, h, (90, 58, 44), 24, 0.5), [top + [(w, h * 0.955), (0, h * 0.955)]])
    s.line(top, dark, 3.6)
    stitch(s, [(x, y + 9) for x, y in top], pale)
    s.line([(0, h * 0.955), (w, h * 0.955)], dark, 3.4)
    stitch(s, [(0, h * 0.94), (w, h * 0.94)], pale)
    s.line([(w * 0.30, h * 0.70), (w * 0.30, h * 0.95)], dark, 1.8)
    s.line([(w * 0.70, h * 0.70), (w * 0.70, h * 0.95)], dark, 1.8)
    for y in (0.755, 0.895):
        s.box(0, h * y - 8, w, 16, (118, 78, 56), dark, 1.8)
        s.box(w * 0.5 - 12, h * y - 11, 24, 22, (0, 0, 0, 0), (182, 144, 86), 3.6)
        s.line([(w * 0.5 - 12, h * y), (w * 0.5 + 8, h * y)], (182, 144, 86), 2.6)
        for x in (0.14, 0.30, 0.70, 0.86):
            s.dot(w * x, h * y, 3.8, (196, 160, 100), dark, 1.2)
    return finished(s, im)


def abenteuer_tail():
    w, h = 420, 400
    s, dark, pale = Sheet(w, h), (44, 26, 20), (160, 106, 70)
    for x in (0.34, 0.66):
        seam(s, [(w * x, 0), (w * (0.5 + (x - 0.5) * 1.15), h)], dark, pale, 5)
    for y in (7, 21):
        (s.line if y < 10 else lambda p, c, t: stitch(s, p, pale))([(y, 0), (y, h - y), (w - y, h - y), (w - y, 0)], dark, 4.0)
    return finished(s, hide(w, h, (88, 60, 48), 25, 0.7))


# ---- Nonica among witches
PLUM, PLUML, HIDE, CREAM = (72, 52, 64), (98, 72, 84), (74, 53, 44), (222, 206, 176)


def spider(s, x, y, k, c=(158, 36, 34), edge=(70, 16, 18)):
    for m in (-1, 1):
        for i, (a, b, d) in enumerate(((-0.55, -0.95, -0.55), (-0.85, -0.35, -0.95), (-0.80, 0.30, 0.95), (-0.45, 0.75, 1.35))):
            pts = [(x + m * 0.16 * k, y + (-0.12 + i * 0.09) * k), (x + m * -a * k * 0.95, y + (b * 0.55 - 0.05) * k), (x + m * -a * 1.45 * k, y + d * k)]
            s.line(pts, edge, k * 0.13)
            s.line(pts, c, k * 0.075)
    s.dot(x, y + k * 0.36, k * 0.34, c, edge, 1.2, ry=k * 0.44)
    s.dot(x, y - k * 0.12, k * 0.22, c, edge, 1.2, ry=k * 0.20)
    s.poly([(x, y + k * 0.12), (x + k * 0.12, y + k * 0.30), (x, y + k * 0.62), (x - k * 0.12, y + k * 0.30)], dim(c, 0.55))
    return s


def zigzag(s, a, b, c=CREAM, size=5.0, step=7.0):
    """Two edges held together by crossed stitches."""
    a, b = np.array(a, float), np.array(b, float)
    d = np.linalg.norm(b - a)
    w = (b - a) / d
    q = np.array([-w[1], w[0]])
    s.line([tuple(a), tuple(b)], (34, 22, 22), 3.0)
    n = max(2, int(d / step))
    for i in range(n):
        p = a + w * d * (i + 0.5) / n
        s.line([tuple(p - q * size - w * 1.6), tuple(p + q * size + w * 1.6)], (52, 36, 32), 2.6)
        s.line([tuple(p - q * size - w * 1.6), tuple(p + q * size + w * 1.6)], c, 1.6)
    return s


def lame(base, s, shape, edge, seed, c=HIDE):
    """A plate of leather that lies over the next one."""
    out = pasted(base, hide(base.width, base.height, c, seed, 0.6), [shape])
    n = len(edge)
    s.line([(x, y + 5) for x, y in edge], (18, 12, 16, 120), 8.0)
    s.line(shape + [shape[0]], (30, 20, 20), 2.6)
    s.line([(x, y - 3.5) for x, y in edge], (142, 104, 78), 1.6)
    return out


def hexe_top():
    s = Wrap(0.92, 1.56, 0.19)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    base = cloth(s.w, s.h, PLUM, 31, 0.24)
    dark = (30, 20, 20)
    side = [(0.1899, 1.300), (0.1899, 0.92)]
    front = [(-0.078, 1.470), (-0.030, 1.418), (0.030, 1.405), (0.086, 1.398), (0.150, 1.372), (0.1899, 1.300), (0.1899, 0.92), (-0.1899, 0.92), (-0.1899, 1.300), (-0.158, 1.372), (-0.128, 1.470)]
    back = [(-0.128, 1.470), (-0.060, 1.455), (0.060, 1.455), (0.128, 1.470), (0.158, 1.372), (0.1899, 1.300), (0.1899, 0.92), (-0.1899, 0.92), (-0.1899, 1.300), (-0.158, 1.372)]
    base = pasted(base, hide(s.w, s.h, HIDE, 32, 0.7), [F(front), B(back)])
    s.line(F(front + front[:1]), dark, 3.4)
    s.line(B(back + back[:1]), dark, 3.4)
    # The breastplate is sewn together from pieces.
    knot, low = (-0.004, 1.318), (0.018, 1.236)
    for a, b in ((knot, (0.022, 1.408)), (knot, (-0.150, 1.262)), (knot, (0.160, 1.300)), ((-0.052, 1.296), low), (low, (0.030, 1.200)), ((-0.052, 1.296), (-0.086, 1.232))):
        zigzag(s, *F([a, b]))
    spider(s, *s.at(-0.082, 1.352), 27)
    for x, y in ((-0.145, 1.345), (-0.120, 1.445), (0.125, 1.352), (0.150, 1.262), (-0.150, 1.225)):
        s.dot(*s.at(x, y), 3.4, (156, 120, 76), dark, 1.1)
    base.alpha_composite(s.done())
    # Four lames across the belly, each with a point in the middle.
    s2 = Wrap(0.92, 1.56, 0.19)
    s2.k = s.k
    for i, y in enumerate((0.985, 1.045, 1.105, 1.165)):
        e = [(-0.1899, y + 0.040), (-0.10, y + 0.026), (0, y - 0.018), (0.10, y + 0.026), (0.1899, y + 0.040)]
        base = lame(base, s2, s2.on(e + [(0.1899, y + 0.105), (0.10, y + 0.092), (0, y + 0.052), (-0.10, y + 0.092), (-0.1899, y + 0.105)]), s2.on(e), 40 + i, (78 + i * 2, 55 + i, 45))
        base.alpha_composite(s2.done())
        s2 = Wrap(0.92, 1.56, 0.19)
        for x, dy in ((-0.145, 0.052), (-0.062, 0.030), (0, 0.006), (0.062, 0.030), (0.145, 0.052)):
            s2.dot(*s2.at(x, y + dy), 3.2, (166, 128, 80), dark, 1.0)
    # The plate on the back with a strap across.
    for k in (-1, 1):
        l = s2.on([(k * 0.128, 1.36), (k * 0.112, 1.20), (k * 0.120, 0.94)], True)
        s2.line(l, dark, 2.6)
        zigzag(s2, l[0], l[1], (128, 96, 72), 5, 11)
        zigzag(s2, l[1], l[2], (128, 96, 72), 5, 11)
    return finished(s2, base)


def hexe_sleeve(left):
    w, h, dark = 250, 430, (34, 24, 30)
    s = Sheet(w, h)
    for y, d in ((0.10, 9), (0.17, -7), (0.40, 9), (0.46, -8), (0.52, 7), (0.57, -6)):
        s.line(smooth([(w * 0.06, h * y), (w * 0.35, h * y + d), (w * 0.68, h * y - d * 0.6), (w * 0.96, h * y + d * 0.4)], 6), (*dark, 170), 2.4)
    for k in (0, 1):
        s.line([(w * 0.02, h * (0.255 + k * 0.022)), (w * 0.98, h * (0.255 + k * 0.022))], (*PLUML, 255), 2.0)
    im = finished(s, cloth(w, h, PLUM, 34, 0.24))
    s = Sheet(w, h)
    top = 0.64
    if left:
        # A plate with a star that somebody has painted in gold.
        gold = (196, 150, 82)
        o = [(0, h * top), (w, h * top), (w, h * 0.96), (0, h * 0.96)]
        im = pasted(im, hide(w, h, (70, 48, 40), 35, 0.6), [o])
        s.line(o + o[:1], dark, 3.4)
        cx, cy = w * 0.5, h * 0.80
        s.poly([(w * 0.24, h * 0.655), (w * 0.76, h * 0.655), (w * 0.72, h * 0.945), (w * 0.28, h * 0.945)], (84, 58, 46), dark, 2.4)
        s.poly(star(cx, cy, 34, 4, 0.22), gold, dark, 1.4)
        s.poly(star(cx, cy, 20, 4, 0.30, math.pi / 4), dim(gold, 0.78), dark, 1.2)
        for m in (-1, 1):
            s.line([(cx + m * 62, h * 0.67), (cx + m * 16, cy - 8)], gold, 2.4)
            s.line([(cx + m * 56, h * 0.93), (cx + m * 16, cy + 8)], gold, 2.4)
        for y in (0.672, 0.93):
            s.line([(w * 0.25, h * y), (w * 0.75, h * y)], gold, 2.4)
        for y in (0.70, 0.90):
            s.box(0, h * y - 6, w * 0.24, 12, (98, 66, 50), dark, 1.6)
            s.box(w * 0.76, h * y - 6, w * 0.24, 12, (98, 66, 50), dark, 1.6)
    else:
        im = pasted(im, hide(w, h, (66, 46, 40), 36, 0.6), [[(0, h * top), (w, h * top), (w, h * 0.96), (0, h * 0.96)]])
        s.line([(0, h * top), (w, h * top)], dark, 3.0)
        n = 3
        for m in (-1, 1):
            for i in range(-1, n + 1):
                y = h * (top + 0.02 + i * 0.098)
                p = [(0 if m > 0 else w, y), (w * 0.5, y + h * 0.055), (w if m > 0 else 0, y + h * 0.098)]
                s.line(p, dark, 14)
                s.line(p, (104, 72, 56), 10.5)
        s.box(0, h * 0.965, w, h * 0.04, (0, 0, 0, 0))
    s.line([(0, h * 0.96), (w, h * 0.96)], dark, 3.4)
    return finished(s, im)


def hexe_sleeve_r():
    return hexe_sleeve(False)


def hexe_sleeve_l():
    return hexe_sleeve(True)


def crane(s, x, y, k):
    """A pale bird with a wing of blue and red, its tail hangs down."""
    pale, edge, blue, red = (226, 212, 184), (92, 74, 66), (112, 140, 158), (178, 98, 84)
    for i, (a, b) in enumerate(((-0.52, 1.30), (-0.40, 1.46), (-0.30, 1.40), (-0.62, 1.12), (-0.20, 1.20))):
        plume(s, (x - 0.10 * k, y + 0.30 * k), (x + a * k * 1.05, y + b * k), k * 0.052, pale, edge, 0.04, 14)
    for i in range(11):
        t = i / 10
        a = math.radians(-168 + t * 100)
        r = k * (0.80 + 0.36 * math.sin(math.pi * (0.25 + 0.65 * t)))
        plume(s, (x - 0.06 * k, y - 0.10 * k), (x - 0.06 * k + math.cos(a) * r, y - 0.10 * k + math.sin(a) * r), k * 0.062, pale if i % 2 else (206, 196, 176), edge, 0.03, 12)
    for i in range(9):
        t = i / 8
        a = math.radians(-162 + t * 92)
        r = k * 0.66
        plume(s, (x - 0.05 * k, y - 0.09 * k), (x - 0.05 * k + math.cos(a) * r, y - 0.09 * k + math.sin(a) * r), k * 0.060, blue if i % 3 else (142, 160, 166), edge, 0.03, 8)
    for i in range(7):
        t = i / 6
        a = math.radians(-154 + t * 84)
        r = k * 0.40
        plume(s, (x - 0.04 * k, y - 0.08 * k), (x - 0.04 * k + math.cos(a) * r, y - 0.08 * k + math.sin(a) * r), k * 0.055, red, edge, 0.03, 5)
    limb(s, [(x - 0.12 * k, y + 0.42 * k), (x - 0.02 * k, y + 0.12 * k), (x + 0.10 * k, y - 0.10 * k), (x + 0.24 * k, y - 0.24 * k), (x + 0.20 * k, y - 0.42 * k), (x + 0.30 * k, y - 0.50 * k)], [k * 0.05, k * 0.13, k * 0.10, k * 0.050, k * 0.040, k * 0.052], pale, edge, 1.4)
    s.poly([(x + 0.32 * k, y - 0.545 * k), (x + 0.62 * k, y - 0.47 * k), (x + 0.33 * k, y - 0.455 * k)], (196, 176, 136), edge, 1.2)
    s.dot(x + 0.31 * k, y - 0.515 * k, k * 0.014, (40, 30, 34))
    for a, b in ((0.16, 0.24), (0.06, 0.32)):
        s.line([(x + 0.02 * k, y + 0.10 * k), (x + a * k, y + b * k * 0.8), (x + (a + 0.16) * k, y + b * k * 0.86)], edge, 3.0)
        s.line([(x + 0.02 * k, y + 0.10 * k), (x + a * k, y + b * k * 0.8), (x + (a + 0.16) * k, y + b * k * 0.86)], pale, 1.6)
    return s


def rags(s, w, h, c, n, seed):
    """Folds and worn threads."""
    r = np.random.default_rng(seed)
    for i in range(n):
        x = w * (i + r.random() * 0.8) / n
        s.line(smooth([(x, 0), (x + 6 * r.random() - 3, h * 0.5), (x + 16 * r.random() - 8, h)], 5), (*c, int(60 + 90 * r.random())), 1.4 + 2.6 * r.random())
    for _ in range(n * 5):
        x, y, l = w * r.random(), h * (0.3 + 0.7 * r.random()), 8 + 30 * r.random()
        s.line([(x, y), (x + 3 * r.random() - 1.5, y + l)], (*[min(255, int(v * 1.6 + 14)) for v in c], 90), 0.8)
    return s


def hexe_skirt():
    w, h = 1080, 400
    s = Sheet(w, h)
    rags(s, w, h, (38, 26, 36), 40, 5)
    crane(s, w * 0.905, h * 0.40, 128)
    return torn(finished(s, cloth(w, h, (84, 56, 70), 37, 0.3)), 9, 54, teeth=40, holes=6)


def hexe_under():
    w, h = 900, 480
    s = Sheet(w, h)
    rags(s, w, h, (26, 20, 30), 44, 6)
    return torn(finished(s, cloth(w, h, (62, 46, 60), 38, 0.34)), 12, 76, teeth=34, holes=9)


def hexe_bag():
    w, h = 150, 132
    s = Sheet(w, h)
    for i, (a, b) in enumerate((((26, 74), (96, 34)), ((44, 88), (112, 52)))):
        plume(s, a, b, 7.5, (206, 200, 170), (70, 62, 50), 0.06, 10)
    s.poly([(96, 96), (118, 86), (112, 106)], (168, 52, 40), (50, 20, 20), 1.2)
    s.line([(5, 4), (5, h - 5), (w - 5, h - 5), (w - 5, 4)], (34, 24, 22), 3.4)
    stitch(s, [(12, 4), (12, h - 12), (w - 12, h - 12), (w - 12, 4)], (150, 118, 90))
    return finished(s, hide(w, h, (66, 52, 44), 39, 0.6))


# ---- La Fenice Stellare
NAVY, NAVYL, SUN, SUND, PEARL = (28, 36, 66), (44, 56, 94), (196, 154, 88), (112, 78, 38), (224, 208, 174)


def quill(s, a, b, wide, bend=0.08, c=SUN):
    return plume(s, a, b, wide, c, SUND, bend, 13)


def sprig(s, x, y, k, turn, n=7, c=SUN, wide=0.095):
    """Feathers that grow along a stem, the longest at its end."""
    at = lambda u, v: (x + (u * math.cos(turn) - v * math.sin(turn)) * k, y + (u * math.sin(turn) + v * math.cos(turn)) * k)
    for i in range(n):
        t = i / n
        m = 1 if i % 2 else -1
        quill(s, at(t * 0.62, 0), at(t * 0.62 + 0.30 + 0.10 * t, m * (0.27 - 0.14 * t)), k * wide * (0.75 + 0.35 * t), 0.10 * m, c)
    quill(s, at(0.50, 0), at(1.06, 0.0), k * wide * 1.15, 0.05, c)
    s.line([at(-0.05, 0), at(0.66, 0)], SUND, 1.8)
    return s


def sparkle(s, x, y, r, c=SUN):
    return s.poly(star(x, y, r, 4, 0.20), c)


def fenice_top():
    s = Wrap(0.92, 1.56, 0.19)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    base = damask(cloth(s.w, s.h, NAVY, 51, 0.16), NAVYL, 60, 9, 0.9)
    cream = damask(cloth(s.w, s.h, PEARL, 52, 0.12), (196, 164, 104), 44, 10, 0.75, 1.3)
    # The insert, from the shoulders down to a point between the laces.
    up = [(0.0, 1.300), (0.020, 1.316), (0.052, 1.352), (0.094, 1.362), (0.120, 1.385), (0.128, 1.56)]
    slit = [(0.026, 1.310), (0.022, 1.20), (0.013, 1.10), (0.004, 1.040)]
    shape = F([(-x, y) for x, y in up[::-1][:-1]] + [(-0.026, 1.318)] + [(-x, y) for x, y in slit[1:]] + [(x, y) for x, y in slit[::-1]] + [(0.026, 1.318)] + up[2:])
    base = pasted(base, cream, [shape])
    for k in (-1, 1):
        e = lambda l, back=False: s.on([(k * x, y) for x, y in l], back)
        for c, w in ((SUND, 5.0), (SUN, 3.0)):
            s.line(e(smooth(up[2:], 5)), c, w)
            s.line(e([(0.052, 1.352), (0.026, 1.318)] + slit[1:]), c, w)
            s.line(e(smooth([(0.094, 1.362), (0.078, 1.24), (0.072, 1.12), (0.088, 1.0), (0.100, 0.92)], 6)), c, w * 0.6)
            s.line(e(smooth([(0.140, 1.36), (0.122, 1.22), (0.118, 1.10), (0.132, 0.98), (0.142, 0.92)], 6), True), c, w * 0.5)
        # Feathers climb up beside the laces.
        for i, (x, y, r, a) in enumerate(((0.030, 1.065, 38, -62), (0.036, 1.115, 40, -70), (0.040, 1.170, 42, -72), (0.044, 1.228, 44, -64), (0.050, 1.285, 42, -48), (0.082, 1.300, 34, -40))):
            px, py = s.at(k * x, y)
            t = math.radians(a if k > 0 else -180 - a)
            quill(s, (px, py), (px + math.cos(t) * r, py + math.sin(t) * r), 6.4, 0.10 * k)
        vine(s, e([(0.022, 1.03), (0.040, 1.14), (0.050, 1.25), (0.078, 1.33)]), SUN, 1.6, 9, None, 15)
        vine(s, e([(0.110, 1.02), (0.100, 1.12), (0.108, 1.24), (0.128, 1.33)]), dim(SUN, 0.82), 1.5, 10, None, 15)
        vine(s, e([(0.02, 1.02), (0.055, 1.14), (0.05, 1.28), (0.09, 1.40)], True), SUN, 1.6, 11, None, 16)
        sprig(s, *s.at(k * 0.030, 1.33, True), 66, math.radians(-62 if k > 0 else -118), 5)
    # Golden laces.
    ys = np.linspace(1.300, 1.075, 8)
    half = lambda y: 0.012 + 0.018 * (y - 1.075) / 0.225
    for i in range(len(ys) - 1):
        for k in (-1, 1):
            a, b = s.at(k * half(ys[i]), ys[i]), s.at(-k * half(ys[i + 1]), ys[i + 1])
            s.line([a, b], SUND, 4.6)
            s.line([a, b], SUN, 2.8)
    s.line([s.at(-half(ys[0]), ys[0]), s.at(half(ys[0]), ys[0])], SUN, 2.8)
    for y in ys:
        for k in (-1, 1):
            s.dot(*s.at(k * half(y), y), 3.4, (232, 198, 126), SUND, 1.0)
    return finished(s, base)


def fenice_collar():
    w, h = 340, 84
    s = Sheet(w, h)
    for y in (18, h - 5):
        s.line([(0, y), (w, y)], SUND, 4.6)
        s.line([(0, y), (w, y)], SUN, 2.8)
    for i in range(7):
        x = w * (i + 0.5) / 7
        for k in (-1, 1):
            quill(s, (x, h - 12), (x + k * 17, h - 42), 5.2, 0.12 * k)
        quill(s, (x, h - 12), (x, h - 52), 5.0, 0.02)
    im = finished(s, cloth(w, h, NAVY, 53, 0.16))
    s = Sheet(w, h)
    s.box(0, 0, w, 14, PEARL)
    for x in range(0, w + 10, 10):
        s.dot(x, 5, 6.0, (240, 230, 206), (150, 122, 80), 1.1)
    return finished(s, im)


def fenice_sleeve():
    w, h = 250, 430
    base = damask(cloth(w, h, NAVY, 54, 0.16), NAVYL, 60, 11, 0.9)
    s = Sheet(w, h)
    m = w / 2
    slash = lambda a, b, r: smooth([(m, h * a), (m + r, h * (a + b) / 2), (m, h * b)], 9)[:-1] + smooth([(m, h * b), (m - r, h * (a + b) / 2), (m, h * a)], 9)
    holes = [slash(0.30, 0.50, 27), slash(0.53, 0.74, 27)]
    base = pasted(base, damask(cloth(w, h, PEARL, 55, 0.12), (196, 164, 104), 40, 12, 0.75, 1.2), holes)
    for o in holes:
        s.line(o, SUND, 5.4)
        s.line(o, SUN, 3.4)
        s.line([(m + (x - m) * 1.42, (y - h * 0.52) * 1.035 + h * 0.52) for x, y in o], SUN, 1.6)
    for y in (0.29, 0.515, 0.755):
        s.dot(m, h * y, 5.6, (232, 198, 126), SUND, 1.3)
    for k in (-1, 1):
        vine(s, [(m + k * 82, h * 0.74), (m + k * 66, h * 0.60), (m + k * 86, h * 0.46), (m + k * 70, h * 0.30)], SUN, 1.6, 10, None, 15)
        quill(s, (m + k * 52, h * 0.27), (m + k * 74, h * 0.12), 8, 0.1 * k)
        quill(s, (m + k * 30, h * 0.26), (m + k * 36, h * 0.09), 8, 0.05 * k)
    base.alpha_composite(s.done())
    s = Sheet(w, h)
    # The cuff, feathers on it and lace below.
    s.box(0, h * 0.80, w, h * 0.135, NAVY)
    for y in (0.805, 0.932):
        s.line([(0, h * y), (w, h * y)], SUND, 5.4)
        s.line([(0, h * y), (w, h * y)], SUN, 3.4)
    for i in range(7):
        x = w * (i + 0.5) / 7
        for k in (-1, 1):
            quill(s, (x, h * 0.922), (x + k * 14, h * 0.842), 4.6, 0.12 * k)
        quill(s, (x, h * 0.922), (x, h * 0.822), 4.4, 0.02)
    s.box(0, h * 0.942, w, h * 0.06, (232, 222, 200))
    for x in range(0, w + 8, 9):
        s.line([(x, h * 0.945), (x + 2, h)], (168, 148, 116), 1.2)
    return finished(s, base)


def fenice_skirt():
    w, h = 1080, 520
    s = Sheet(w, h)
    for a, t, c in ((5, 6.2, SUND), (5, 4.0, SUN), (17, 1.8, SUN)):
        s.line([(a, 0), (a, h - a), (w - a, h - a), (w - a, 0)], c, t)
    for k, x in ((1, 0), (-1, w)):
        quill(s, (x + k * 34, 6), (x + k * 46, 96), 13, -0.08 * k)
        quill(s, (x + k * 52, 4), (x + k * 82, 78), 12, -0.08 * k)
        quill(s, (x + k * 30, 104), (x + k * 38, 150), 7, -0.08 * k)
        vine(s, [(x + k * 40, h - 150), (x + k * 28, h - 230), (x + k * 48, h - 310), (x + k * 30, h - 390)], SUN, 2.0, 15, None, 18)
        sprig(s, x + k * 44, h - 26, 176, math.radians(-90 + k * 8), 9)
        sprig(s, x + k * 74, h - 22, 116, math.radians(-90 + k * 42), 7)
        sprig(s, x + k * 118, h - 20, 96, math.radians(-90 + k * 74), 6)
        for dx, dy in ((78, 190), (120, 128), (96, 250), (172, 92)):
            sparkle(s, x + k * dx, h - dy, 9)
    for x in np.linspace(w * 0.26, w * 0.74, 5):
        for k in (-1, 1):
            sprig(s, x + k * 4, h - 26, 74, math.radians(-90 + k * 62), 5)
        sparkle(s, x, h - 84, 8)
    return finished(s, damask(cloth(w, h, NAVY, 56, 0.16), NAVYL, 76, 13, 0.8))


def fenice_lining():
    w = h = 420
    return damask(cloth(w, h, PEARL, 57, 0.12), (194, 160, 98), 70, 14, 0.85, 1.8)


def fenice_cape():
    w, h = 960, 900
    s = Sheet(w, h)
    for a, t, c in ((5, 6.2, SUND), (5, 4.0, SUN), (17, 1.8, SUN)):
        s.line([(a, 0), (a, h - a), (w - a, h - a), (w - a, 0)], c, t)
    for k, x in ((1, 0), (-1, w)):
        # Sprays over both shoulders, single feathers hang from threads.
        for (dx, dy, r, a) in ((214, 20, 158, 66), (240, 78, 156, 76), (268, 140, 150, 86), (176, 34, 126, 96), (166, 106, 116, 110)):
            sprig(s, x + k * dx, dy, r, math.radians(a) if k > 0 else math.radians(180 - a), 7)
        for dx, a, b in ((318, 270, 372), (356, 292, 440), (268, 286, 414)):
            s.line(smooth([(x + k * (dx - 24), a - 24), (x + k * dx, a + 10), (x + k * dx, b - 40)], 6), SUN, 1.6)
            s.dot(x + k * dx, b - 42, 3.2, (232, 198, 126), SUND, 1)
            quill(s, (x + k * dx, b - 40), (x + k * (dx + 6), b + 16), 9, 0.06 * k)
        for dx, dy in ((384, 226), (410, 330), (206, 350), (312, 470)):
            sparkle(s, x + k * dx, dy, 9)
        # Garlands along the lower corners.
        sprig(s, x + k * 40, h - 60, 190, math.radians(-90 + k * 6), 9)
        sprig(s, x + k * 56, h - 40, 170, math.radians(-90 + k * 58), 9)
        vine(s, [(x + k * 40, h - 260), (x + k * 28, h - 340), (x + k * 48, h - 420)], SUN, 2.0, 15, None, 18)
        scroll(s, x + k * 262, h - 42, 24, k, SUN, 2.2)
    for k in (-1, 1):
        sprig(s, w / 2 + k * 8, h - 34, 118, math.radians(-90 + k * 64), 8)
    for x, y in ((w * 0.5, h - 130), (w * 0.36, h - 110), (w * 0.64, h - 110)):
        sparkle(s, x, y, 11)
    return finished(s, cloth(w, h, (30, 38, 68), 58, 0.2))


def fenice_hood():
    w, h = 420, 220
    s = Sheet(w, h)
    for y, t, c in ((6, 6.0, SUND), (6, 3.8, SUN), (52, 1.8, SUN)):
        s.line([(0, y), (w, y)], c, t)
    border(s, w, 29, SUN, 1.8, 14)
    for i in range(6):
        x = w * (i + 0.5) / 6
        quill(s, (x, 56), (x + (x - w / 2) * 0.10, 112), 8, 0.05)
    s.line([(w / 2, 56), (w / 2, h)], (18, 24, 46), 2.4)
    return finished(s, cloth(w, h, NAVY, 59, 0.2))


def fenice_mask():
    """Only what is painted here stays, everything else around it is cut away."""
    w, h = 420, 260
    s = Sheet(w, h)
    m = w / 2
    gold, ivory, dark = (206, 162, 90), (236, 224, 196), (92, 62, 34)
    for k in (-1, 1):
        p = lambda q: [(m + k * x, y) for x, y in q]
        # Wings: long feathers of gold, shorter ones of midnight blue in front of them.
        for i, (a, b) in enumerate((((84, 128), (206, 60)), ((88, 116), (200, 26)), ((84, 108), (180, 8)), ((74, 102), (152, 4)), ((90, 138), (204, 96)), ((92, 146), (198, 130)), ((62, 98), (120, 16)))):
            plume(s, *p([a, b]), 15, gold if i % 2 else (232, 200, 132), dark, 0.10 * k, 12)
        for a, b in (((70, 124), (166, 74)), ((66, 112), (146, 44)), ((56, 106), (116, 40)), ((76, 134), (168, 108))):
            plume(s, *p([a, b]), 11, (38, 48, 84), (18, 22, 40), 0.10 * k, 10)
    body = lambda k: [(m + k * x, y) for x, y in smooth([(0, 96), (34, 94), (74, 100), (118, 118), (138, 142), (128, 172), (98, 192), (62, 194), (34, 184), (20, 206), (8, 232), (0, 240)], 6)]
    s.poly(body(1) + body(-1)[::-1], ivory, dark, 2.6)
    for k in (-1, 1):
        p = lambda q: [(m + k * x, y) for x, y in q]
        s.line(p(smooth([(4, 112), (40, 106), (80, 112), (112, 128), (126, 146)], 6)), gold, 3.2)
        for a, b in (((40, 110), (88, 104)), ((58, 114), (112, 118)), ((74, 122), (126, 138))):
            plume(s, *p([a, b]), 7, (44, 54, 92), (20, 24, 44), 0.12 * k, 7)
        s.line(p(smooth([(30, 180), (60, 188), (96, 184), (122, 166)], 6)), gold, 2.6)
        vine(s, p([(12, 216), (24, 188), (46, 180)]), gold, 1.6, 8, None, 11)
    s.line([(m, 120), (m, 232)], (252, 246, 230), 3.4)
    s.poly(star(m, 104, 26, 8, 0.36), gold, dark, 1.8)
    s.poly(star(m, 104, 13, 8, 0.40), (250, 232, 176))
    im = np.array(s.done())
    eyes = Sheet(w, h)
    for k in (-1, 1):
        o = [(m + k * x, y) for x, y in smooth([(34, 152), (54, 136), (80, 138), (104, 154), (84, 168), (54, 168)], 6, True)]
        eyes.poly(o, (0, 0, 0, 255))
    cut = np.asarray(eyes.done())[..., 3]
    im[..., 3] = np.where(im[..., 3] > 110, 255, 0)
    im[..., 3] = np.minimum(im[..., 3], 255 - cut)
    # Clear parts keep a colour close to the edge, for smaller copies of the picture.
    im[im[..., 3] == 0, :3] = (150, 120, 76)
    return Image.fromarray(im, "RGBA")


# ---- Rotzfratz, shaman
RAWHIDE, CORD = (106, 68, 46), (72, 44, 32)


def plait(s, pts, wide, c, edge=(44, 26, 20)):
    """Three strands around each other, seen from the front."""
    line = smooth(pts, 14)
    a = np.array(line)
    w = np.gradient(a, axis=0)
    w /= np.linalg.norm(w, axis=1)[:, None] + 1e-9
    q = np.stack([-w[:, 1], w[:, 0]], 1)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))])
    s.line(line, edge, wide * 2.1)
    n = max(3, int(far[-1] / (wide * 0.95)))
    for i in range(n):
        k = 1 if i % 2 else -1
        j0, j1 = np.searchsorted(far, far[-1] * i / n), min(len(line) - 1, np.searchsorted(far, far[-1] * (i + 1.5) / n))
        p0, p1 = a[j0] + q[j0] * k * wide * 0.80, a[j1] - q[j1] * k * wide * 0.30
        s.poly(leaf(tuple(p0 - w[j0] * wide * 0.2), tuple(p1 + w[j1] * wide * 0.3), wide * 0.46, 0.16 * k)[0], c if i % 2 else dim(c, 1.16), edge, 1.1)
    return s


def rotzfratz_top():
    s = Wrap(0.92, 1.56, 0.19)
    F, B = (lambda p: s.on(p)), (lambda p: s.on(p, True))
    dark, pale = (44, 26, 20), (158, 112, 76)
    clear = Image.new("RGBA", (s.w, s.h), (*RAWHIDE, 0))
    top = smooth([(-0.1899, 1.345), (-0.130, 1.372), (-0.060, 1.352), (0, 1.322), (0.060, 1.352), (0.130, 1.372), (0.1899, 1.345)], 6)
    straps = [[(k * 0.092, 1.34), (k * 0.140, 1.34), (k * 0.150, 1.56), (k * 0.104, 1.56)] for k in (-1, 1)]
    back = [(-0.150, 1.56), (-0.060, 1.500), (0.060, 1.500), (0.150, 1.56), (0.1899, 1.345), (0.1899, 0.92), (-0.1899, 0.92), (-0.1899, 1.345)]
    base = pasted(clear, hide(s.w, s.h, RAWHIDE, 61, 0.65), [F(top + [(0.1899, 0.92), (-0.1899, 0.92)]), *[F(o) for o in straps], B(back)])
    s.line(F(top), dark, 3.6)
    stitch(s, F([(x, y - 0.010) for x, y in top]), pale)
    # Cords from both sides meet in a plait.
    for k in (-1, 1):
        for pts in ([(k * 0.150, 1.330), (k * 0.110, 1.24), (k * 0.030, 1.165)], [(k * 0.165, 1.12), (k * 0.10, 1.085), (k * 0.020, 1.075)]):
            for c, w in ((dark, 6.4), ((132, 88, 60), 3.8)):
                s.line(F(smooth(pts, 6)), c, w)
        plait(s, F([(k * 0.098, 1.30), (k * 0.090, 1.18), (k * 0.086, 1.06), (k * 0.088, 0.95)]), 5.2, (118, 76, 52))
        for back_ in (False, True):
            seam(s, s.on(smooth([(k * 0.146, 1.34), (k * 0.132, 1.18), (k * 0.140, 0.92)], 5), back_), dark, pale, 5 * k)
        zigzag(s, *B([(k * 0.112, 1.38), (k * 0.096, 1.14)]), (178, 140, 104), 5, 11)
    plait(s, F([(0, 1.345), (0, 1.2), (0, 1.0), (0, 0.93)]), 10.5, (128, 82, 56))
    # Laced up on the back.
    s.poly(B([(-0.010, 1.30), (0.010, 1.30), (0.010, 0.92), (-0.010, 0.92)]), (36, 22, 18))
    ys = np.arange(1.02, 1.30, 0.056)
    for i, y in enumerate(ys):
        for k in (-1, 1):
            a, b = s.at(k * 0.030, y, True), s.at(-k * 0.030, y + 0.040, True)
            s.line([a, b], dark, 6.4)
            s.line([a, b], (146, 100, 68), 3.8)
        for k in (-1, 1):
            for yy in (y, y + 0.040):
                s.dot(*s.at(k * 0.032, yy, True), 4.0, (40, 24, 20), (150, 108, 74), 1.6)
    return finished(s, base)


def rotzfratz_arm():
    w, h = 250, 430
    s, dark = Sheet(w, h), (44, 26, 20)
    base = Image.new("RGBA", (w, h), (*RAWHIDE, 0))
    # A plaited band around the upper arm, below it only skin.
    base = pasted(base, hide(w, h, (104, 64, 44), 62, 0.5), [[(0, h * 0.235), (w, h * 0.235), (w, h * 0.315), (0, h * 0.315)], [(0, h * 0.63), (w, h * 0.63), (w, h * 0.955), (0, h * 0.955)]])
    for y in (0.238, 0.312):
        s.line([(0, h * y), (w, h * y)], dark, 3.4)
    plait(s, [(-10, h * 0.275), (w * 0.5, h * 0.275), (w + 10, h * 0.275)], 9.5, (132, 84, 58))
    for i in range(4):
        y = h * (0.645 + i * 0.078)
        for m in (-1, 1):
            p = [(0 if m > 0 else w, y), (w * 0.5, y + h * 0.046), (w if m > 0 else 0, y + h * 0.080)]
            s.line(p, dark, 8.0)
            s.line(p, (134, 88, 60), 5.0)
    return finished(s, base)


def fringes(s, w, y0, y1, c, edge, seed=4, n=60):
    r = np.random.default_rng(seed)
    for i in range(n):
        x, d = w * (i + 0.5) / n, w / n * 0.36
        e = y1 - (y1 - y0) * 0.45 * r.random()
        s.poly([(x - d, y0), (x + d, y0), (x + d * 0.8 + r.random() * 5 - 2.5, e), (x - d * 0.8 + r.random() * 5 - 2.5, e)], dim(c, 0.82 + 0.3 * r.random()), edge, 1.0)
    return s


def rotzfratz_skirt():
    w, h, dark = 960, 260, (44, 26, 20)
    base = pasted(Image.new("RGBA", (w, h), (*RAWHIDE, 0)), hide(w, h, (118, 72, 48), 63, 0.75), [[(0, 0), (w, 0)] + [(x, h * 0.66 + 14 * math.sin(x * 0.021) + 9 * math.sin(x * 0.053 + 1)) for x in range(w, -1, -12)]])
    f = Sheet(w, h)
    fringes(f, w, h * 0.55, h * 0.99, (112, 72, 50), dark, 5, 74)
    under = f.done()
    under.alpha_composite(base)
    s = Sheet(w, h)
    for x0, y0, x1, y1 in ((120, 40, 190, 120), (330, 30, 300, 130), (470, 90, 590, 60), (700, 36, 740, 130), (850, 60, 800, 130)):
        zigzag(s, (x0, y0), (x1, y1), (62, 36, 26), 6, 13)
    for x in range(14, w, 22):
        s.dot(x, h * 0.60 + 14 * math.sin(x * 0.021) + 9 * math.sin(x * 0.053 + 1), 2.6, dark)
    rags(s, w, h * 0.55, (62, 36, 26), 26, 7)
    out = finished(s, under)
    a = np.array(out)
    a[..., 3] = np.where(np.asarray(under)[..., 3] > 120, 255, 0)
    a[a[..., 3] == 0, :3] = (92, 58, 40)
    return Image.fromarray(a, "RGBA")


def rotzfratz_flap():
    w, h = 190, 400
    s = Sheet(w, h)
    rags(s, w, h, (66, 38, 28), 9, 8)
    zigzag(s, (54, 60), (92, 150), (62, 36, 26), 6, 13)
    zigzag(s, (150, 190), (96, 268), (62, 36, 26), 6, 13)
    im = finished(s, hide(w, h, (126, 78, 52), 64, 0.8))
    m = Sheet(w, h)
    m.poly([(3, 0), (w - 3, 0), (w - 8, h * 0.50), (w - 20, h * 0.62), (w - 14, h * 0.74), (w * 0.72, h * 0.80), (w * 0.66, h * 0.90), (w * 0.52, h * 0.99), (w * 0.44, h * 0.88), (w * 0.32, h * 0.93), (w * 0.24, h * 0.80), (18, h * 0.76), (12, h * 0.60)], (0, 0, 0, 255), None)
    a = np.array(im)
    a[..., 3] = np.where(np.asarray(m.done())[..., 3] > 120, 255, 0)
    return Image.fromarray(a, "RGBA")


def rotzfratz_skull():
    """Seen from the front, 24 cm wide and 30 cm high."""
    w, h = 384, 480
    s, red, m = Sheet(w, h), (188, 78, 46), w / 2
    at = lambda x, y: (m + x * 1600, (0.135 - y) * 1600)
    # Cracks and shadows of old bone.
    for pts in ([(0.0, 0.12), (0.004, 0.07), (-0.003, 0.03)], [(-0.05, 0.10), (-0.035, 0.07), (-0.045, 0.045)], [(0.02, -0.05), (0.014, -0.085), (0.02, -0.11)]):
        s.line([at(*p) for p in smooth(pts, 6)], (120, 98, 74), 1.6)
    # Chevrons from the crown down to the snout, bands beside them.
    for i, y in enumerate(np.linspace(0.112, -0.10, 13)):
        k = 0.030 - 0.0012 * i
        if -0.012 < y < 0.012 or i % 6 == 5:
            continue
        for g in (-1, 1):
            o = [at(g * 0.0035, y), at(g * k * 0.55, y + 0.007), at(g * k, y + 0.016)]
            s.pen(smooth(o, 6), red, 8.5, 0.25)
    for g in (-1, 1):
        for j, r in enumerate((0.034, 0.045)):
            s.pen(smooth([at(g * (0.040 - r * 0.2), 0.030 + r * 0.60), at(g * (0.050 + r * 0.45), 0.024 + r * 0.55), at(g * (0.052 + r * 0.72), 0.010)], 7), red, 7.5 - j * 1.5, 0.2)
        for y in (-0.040, -0.056):
            s.pen(smooth([at(g * 0.020, y), at(g * 0.040, y - 0.004), at(g * 0.062, y + 0.008)], 6), red, 6.5, 0.2)
        for x, y in ((0.030, 0.070), (0.044, 0.088), (0.058, 0.066), (0.020, 0.095)):
            s.dot(*at(g * x, y), 4.2, red)
        s.pen(smooth([at(g * 0.012, 0.128), at(g * 0.030, 0.108), at(g * 0.052, 0.112)], 6), red, 7.0, 0.2)
    return finished(s, cloth(w, h, (204, 190, 160), 65, 0.3))


def costumes():
    return [(k, *im.size, (lambda im=im: im)) for k, im in ((f.__name__, f()) for f in DRAWN)]


DRAWN = [alrik_top, alrik_sleeve, alrik_cape, alrik_lining,
         valjeri_top, valjeri_collar, valjeri_sleeve, valjeri_skirt, valjeri_panel, valjeri_over, valjeri_cape, valjeri_sash,
         abenteuer_top, abenteuer_sleeve, abenteuer_tail,
         hexe_top, hexe_sleeve_r, hexe_sleeve_l, hexe_skirt, hexe_under, hexe_bag,
         fenice_top, fenice_collar, fenice_sleeve, fenice_skirt, fenice_lining, fenice_cape, fenice_hood, fenice_mask,
         rotzfratz_top, rotzfratz_arm, rotzfratz_skirt, rotzfratz_flap, rotzfratz_skull]

if __name__ == "__main__":
    P.main(costumes, os.path.join(FPS, "model", "clothes.webp"), os.path.join(HERE, "clothes.json"), 2048, 6144, 88)
