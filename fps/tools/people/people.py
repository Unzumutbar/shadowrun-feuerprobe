# The faces of everybody who belongs into the tower and of the crew. One sheet,
# fps/model/people.webp, with its places in people.json next to this file. The heads they
# lie on are built in heads.cjs, which also reads from there how gentle a face is.
#
#   python fps/tools/people/people.py [--show folder] [--only a,b]
#
# A face is painted as in ../vinsalt/guests.py: over the skin as one sees it from the
# front, in metres from between the eyes, x to the right of the viewer and y up. Runners
# have two of them, one for each type.
import json, math, os, sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "vinsalt"))
from guests import FPS, P, face, mix, smooth  # noqa: E402

OUT, PLAN = os.path.join(FPS, "model", "people.webp"), os.path.join(HERE, "people.json")


def spots(colour, places, size, alpha=235):
    """Drops of paint: across, up, how big."""
    return lambda f: f.layer(lambda s: [s.dot(*f.at(x, y), r * size * f.k, (*colour, alpha)) for x, y, r in places], 0.0001)


def strokes(colour, paths, wide, alpha=255, ends=0.0):
    def draw(f):
        def lines(s):
            for p in paths:
                s.line(f.on(p), (*colour, alpha), wide * f.k)
                for q in (p[0], p[-1]) if ends else ():
                    s.dot(*f.at(*q), ends * f.k, (*colour, alpha))
        f.layer(lines)
    return draw


def both(*all_):
    return lambda f: [g(f) for g in all_]


mirrored = lambda paths: [[(x * m, y) for x, y in p] for p in paths for m in (1, -1)]
# White lines on the neck of Stille, the circuit above the right temple of Venn.
SIGNS = mirrored([[(0.012, -0.112), (0.028, -0.128), (0.020, -0.148), (0.036, -0.163)], [(0.034, -0.106), (0.046, -0.124), (0.038, -0.144)]]) + [[(0.0, -0.122), (0.0, -0.162)]]
CIRCUIT = [[(-x, y) for x, y in p] for p in ([(0.047, 0.050), (0.047, 0.074), (0.026, 0.074), (0.026, 0.056), (0.036, 0.056)], [(0.054, 0.036), (0.064, 0.036), (0.064, 0.066), (0.054, 0.066)],
                                             [(0.017, 0.084), (0.040, 0.084), (0.040, 0.095)], [(0.056, 0.077), (0.056, 0.089), (0.064, 0.089)], [(0.012, 0.066), (0.012, 0.076)])]

# ---- The crew. Both types of a runner have the same skin, eyes and habits.
VELVET = dict(skin="c9a08a", iris=(132, 164, 190), shadow=0.16)
CHAMAELEON = dict(skin="b98d72", iris=(84, 116, 96))
KESSEL = dict(skin="b98468", iris=(92, 146, 172), brow=(116, 58, 28))
ZEPHYR = dict(skin="a8714c", iris=(112, 150, 82))
BASTION = dict(skin="8f7a6b", iris=(222, 168, 66))
FIZZ = dict(skin="8f9a68", iris=(178, 226, 70), brow=(34, 32, 36))
STILLE = dict(skin="c79c7c", iris=(74, 54, 44), brow=(26, 24, 32), over=strokes((244, 241, 234), SIGNS, 0.0030))
RAVN = dict(skin="7f8560", iris=(176, 124, 48))
PAINT = [(0.043, -0.020, 1.0), (0.050, -0.027, 0.6), (0.038, -0.031, 0.7), (0.047, -0.037, 0.45), (0.055, -0.018, 0.4)]
CREW = {
    "velvet_1": dict(VELVET, soft=0.36, brow=(112, 114, 128), arch=0.8, heavy=0.95, age=0.34, smile=0.72, lip=(160, 100, 98), lash=1.15, blush=0.14, seed=201),
    "velvet_2": dict(VELVET, soft=1.0, brow=(124, 126, 142), arch=1.0, heavy=0.92, age=0.22, smile=0.72, lip=(158, 46, 84), lash=1.6, shadow=0.36, blush=0.30, seed=202),
    "chamaeleon_1": dict(CHAMAELEON, soft=0.22, brow=(34, 28, 28), heavy=1.15, age=0.20, smile=0.26, lip=(152, 94, 82), blush=0.14, seed=203),
    "chamaeleon_2": dict(CHAMAELEON, soft=0.96, brow=(38, 30, 30), arch=0.3, heavy=1.0, age=0.10, smile=0.30, lip=(172, 88, 82), lash=1.25, shadow=0.16, blush=0.24, seed=204),
    "kessel_1": dict(KESSEL, soft=0.18, heavy=1.5, age=0.05, smile=0.55, lip=(166, 90, 76), freckles=60, blush=0.34, seed=205),
    "kessel_2": dict(KESSEL, soft=1.0, arch=0.3, heavy=1.15, age=0.0, smile=0.80, lip=(188, 88, 80), lash=1.25, freckles=110, blush=0.40, seed=206),
    "zephyr_1": dict(ZEPHYR, soft=0.10, brow=(46, 32, 24), heavy=1.4, age=0.42, smile=0.42, lip=(146, 82, 66), stubble=(48, 34, 26), thick=1.25, squint=0.12, blush=0.22, seed=207),
    "zephyr_2": dict(ZEPHYR, soft=0.90, brow=(60, 40, 28), arch=0.2, heavy=1.15, age=0.30, smile=0.55, lip=(166, 84, 70), lash=1.15, shadow=0.10, blush=0.32, freckles=50, seed=208),
    "bastion_1": dict(BASTION, soft=0.0, brow=(40, 32, 30), heavy=1.8, furrow=0.25, age=0.62, smile=0.10, lip=(112, 78, 68), blush=0.08, squint=0.12, seed=209),
    "bastion_2": dict(BASTION, soft=0.78, brow=(44, 34, 34), arch=0.2, heavy=1.4, age=0.30, smile=0.30, lip=(134, 76, 74), lash=1.3, shadow=0.24, blush=0.16, seed=210),
    "fizz_1": dict(FIZZ, soft=0.42, heavy=1.35, age=0.0, smile=0.70, lip=(120, 104, 74), blush=0.10, seed=211, over=spots((109, 255, 58), PAINT, 0.0030)),
    "fizz_2": dict(FIZZ, soft=1.0, arch=0.4, heavy=1.15, age=0.0, smile=0.82, lip=(152, 94, 84), lash=1.4, shadow=0.26, blush=0.22, seed=212, over=spots((109, 255, 58), PAINT, 0.0030)),
    "stille_1": dict(STILLE, soft=0.34, heavy=1.1, age=0.05, smile=0.05, lip=(162, 102, 90), blush=0.10, lash=1.05, seed=213),
    "stille_2": dict(STILLE, soft=1.0, arch=0.2, heavy=0.95, age=0.0, smile=0.10, lip=(182, 92, 88), lash=1.35, shadow=0.20, blush=0.20, seed=214),
    "ravn_1": dict(RAVN, soft=0.04, brow=(66, 62, 56), heavy=1.65, furrow=0.35, age=0.72, smile=0.34, lip=(112, 88, 66), stubble=(58, 58, 50), thick=1.15, blush=0.06, seed=215),
    "ravn_2": dict(RAVN, soft=0.86, brow=(70, 64, 58), arch=0.5, heavy=1.2, age=0.52, smile=0.50, lip=(138, 82, 70), lash=1.15, shadow=0.18, blush=0.14, seed=216),
    # Below the hood, the mask and the visor of somebody without a sheet.
    "nobody": dict(skin="a97f66", soft=0.18, iris=(106, 82, 60), brow=(40, 32, 30), heavy=1.25, age=0.16, smile=0.20, lip=(148, 90, 76), blush=0.14, seed=217),
}
# ---- Whoever is paid for being here, and those who pay.
HOUSE = {
    "wache": dict(skin="a87a60", soft=0.04, iris=(86, 104, 118), brow=(50, 40, 36), heavy=1.4, age=0.60, smile=0.22, lip=(146, 88, 74), stubble=(62, 50, 44), thick=1.1, blush=0.26, seed=221),
    "portier": dict(skin="8a5a40", soft=0.12, iris=(78, 52, 36), brow=(32, 26, 24), heavy=1.35, age=0.46, smile=0.62, lip=(122, 66, 56), blush=0.12, seed=222),
    "service_a": dict(skin="8f5d45", soft=1.0, iris=(76, 50, 34), brow=(36, 28, 28), arch=0.3, heavy=1.05, age=0.0, smile=0.66, lip=(152, 60, 68), lash=1.35, shadow=0.18, blush=0.22, seed=223),
    "service_b": dict(skin="cfa184", soft=0.26, iris=(98, 134, 156), brow=(124, 88, 50), heavy=1.15, age=0.05, smile=0.60, lip=(184, 112, 96), blush=0.24, freckles=30, seed=224),
    "garde_a": dict(skin="86705f", soft=0.0, iris=(196, 142, 62), brow=(32, 28, 34), heavy=1.8, furrow=0.55, age=0.42, smile=0.0, lip=(106, 74, 64), stubble=(50, 42, 38), thick=1.0, blush=0.06, squint=0.18, seed=225),
    "garde_b": dict(skin="c99a80", soft=0.92, iris=(92, 172, 180), brow=(126, 120, 134), arch=0.8, heavy=0.92, age=0.08, smile=0.10, lip=(152, 44, 72), lash=1.45, shadow=0.34, blush=0.20, seed=226),
    # Dorian Kade: a scar on the right cheek, and hardly a night's sleep.
    "kade": dict(skin="ab8470", soft=0.0, iris=(118, 134, 146), brow=(62, 60, 66), heavy=1.85, furrow=0.75, age=0.80, smile=0.0, full=0.78, lip=(124, 88, 76), stubble=(92, 90, 96), thick=1.0, blush=0.16, squint=0.20, shadow=0.10, seed=227,
                 over=strokes((206, 168, 150), [[(-0.0496, -0.050), (-0.0555, -0.031), (-0.0600, -0.012)]], 0.0021, 235)),
    "kade_troll": dict(skin="96806f", soft=0.0, iris=(186, 146, 54), brow=(36, 28, 34), heavy=2.5, furrow=1.0, age=0.95, smile=0.0, full=0.55, lip=(112, 84, 74), blush=0.06, squint=0.34, shadow=0.26, seed=228),
    # Dr. Amara Venn: one eye like amber, the other one black.
    "venn": dict(skin="94906c", soft=0.72, iris=(20, 18, 26), other=(242, 164, 32), black=-1, brow=(62, 54, 44), arch=0.8, heavy=1.05, age=0.50, smile=0.14, lip=(116, 66, 78), lash=1.35, shadow=0.62, blush=0.10, seed=229,
                 over=strokes((46, 45, 54), CIRCUIT, 0.0040, 245, 0.0030)),
}
# ---- The guests of the gala. Their skin gets one of six colours in the game, so whatever
# is painted has to suit all of them. Two faces of a kind lie side by side.
ANY = dict(skin="a87a60", tones=((50, 24, 26), (86, 38, 34), (222, 174, 142)), blush=0.12)
MAN, LADY = dict(ANY, lip=(136, 74, 66), brow=(48, 38, 38)), dict(ANY, brow=(54, 42, 42), lash=1.5, blush=0.18)
GALA = {
    "herr": [dict(MAN, soft=0.12, heavy=1.25, age=0.42, smile=0.55), dict(MAN, soft=0.12, heavy=1.4, age=0.15, smile=0.35, iris=(92, 128, 160))],
    "dandy": [dict(MAN, soft=0.34, heavy=1.1, arch=0.5, age=0.10, smile=0.75, lash=1.15), dict(MAN, soft=0.34, heavy=1.15, age=0.25, smile=0.40, iris=(98, 134, 92), stubble=(58, 44, 42), beard="goatee")],
    "ork": [dict(MAN, soft=0.0, heavy=1.7, age=0.45, smile=0.30, furrow=0.2), dict(MAN, soft=0.0, heavy=1.6, age=0.20, smile=0.60, iris=(170, 124, 50), stubble=(54, 44, 44))],
    "elf": [dict(MAN, soft=0.46, heavy=0.95, arch=0.9, age=0.05, smile=0.35, lash=1.2, iris=(120, 160, 186)), dict(MAN, soft=0.46, heavy=1.0, arch=0.7, age=0.22, smile=0.60, iris=(110, 150, 104))],
    "zwerg": [dict(MAN, soft=0.0, heavy=1.8, age=0.60, smile=0.70, blush=0.26), dict(MAN, soft=0.0, heavy=1.6, age=0.35, smile=0.45, blush=0.22, iris=(96, 130, 160))],
    "troll": [dict(MAN, soft=0.0, heavy=1.9, age=0.55, smile=0.25, iris=(180, 132, 56)), dict(MAN, soft=0.0, heavy=1.8, age=0.25, smile=0.55, furrow=0.2)],
    "dame": [dict(LADY, soft=1.0, arch=0.8, heavy=0.95, age=0.18, smile=0.72, lip=(170, 44, 70), shadow=0.32), dict(LADY, soft=1.0, arch=0.5, heavy=1.0, age=0.40, smile=0.50, lip=(150, 66, 70), shadow=0.24, iris=(92, 128, 160))],
    "diva": [dict(LADY, soft=1.0, arch=1.0, heavy=0.9, age=0.05, smile=0.35, lip=(176, 34, 62), shadow=0.46), dict(LADY, soft=1.0, arch=0.7, heavy=0.95, age=0.10, smile=0.82, lip=(196, 66, 88), shadow=0.36, iris=(96, 140, 110))],
    "orkin": [dict(LADY, soft=0.86, arch=0.5, heavy=1.25, age=0.15, smile=0.62, lip=(138, 48, 76), shadow=0.34, iris=(160, 118, 52)), dict(LADY, soft=0.86, arch=0.3, heavy=1.3, age=0.32, smile=0.40, lip=(130, 66, 66), shadow=0.26)],
    "elfin": [dict(LADY, soft=1.0, arch=1.0, heavy=0.85, age=0.0, smile=0.45, lip=(166, 66, 104), shadow=0.36, iris=(112, 168, 190)), dict(LADY, soft=1.0, arch=0.8, heavy=0.88, age=0.05, smile=0.70, lip=(178, 62, 78), shadow=0.30, iris=(126, 104, 164))],
}
ALL = {**CREW, **HOUSE, **{"%s_%d" % (k, i + 1): dict(v, seed=241 + 7 * n + i) for n, (k, pair) in enumerate(GALA.items()) for i, v in enumerate(pair)}}


def drawn(name):
    return face(**ALL[name])


def people():
    from PIL import Image
    names = list(ALL)
    if "--only" in sys.argv:
        some = sys.argv[sys.argv.index("--only") + 1].split(",")
        names = [n for n in names if any(n.startswith(k) for k in some)]
    with ProcessPoolExecutor(min(8, max(2, (os.cpu_count() or 4) // 2))) as crew:
        ready = dict(zip(names, crew.map(drawn, names)))
    out = [(n + "_face", ready[n]) for n in names if n in CREW or n in HOUSE]
    for k in GALA:
        if k + "_1" in ready:
            a, b = ready[k + "_1"], ready[k + "_2"]
            im = Image.new("RGBA", (a.width * 2, a.height))
            im.paste(a, (0, 0))
            im.paste(b, (a.width, 0))
            out.append((k + "_pair", im))
    return [(n, im.width, im.height, lambda im=im: im) for n, im in out]


if __name__ == "__main__":
    P.main(people, OUT, PLAN, 2048, 2816, 92)
    plan = json.load(open(PLAN))
    # Both faces of a pair have a place of their own, always this far apart.
    for k in [k for k in plan if k.endswith("_pair")]:
        x, y, w, h = plan.pop(k)
        plan[k[:-5] + "_1_face"], plan[k[:-5] + "_2_face"] = [x, y, w // 2, h], [x + w // 2, y, w // 2, h]
    plan["soft"] = {k: v["soft"] for k, v in ALL.items()}
    json.dump(plan, open(PLAN, "w", newline="\n"), separators=(",", ":"))
