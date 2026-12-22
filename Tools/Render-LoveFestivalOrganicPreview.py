"""Extend the climbing-crystal treatment to the rest of the seasonal set."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CRYSTAL = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalCrystalPreview.py"))
WREATH, GARLAND, LOVE, LUNAR, PAINT = (CRYSTAL[name] for name in ("WREATH", "GARLAND", "LOVE", "LUNAR", "PAINT"))
ART = LOVE["DRAFT"] / "organic-set"
REVIEW = ART / "review"
shape, stroke = (PAINT[name] for name in ("shape", "stroke"))
flower, leaves = (GARLAND[name] for name in ("flower", "leaves"))


def stem(image, path, width):
    draw = ImageDraw.Draw(image)
    stroke(draw, path, "#2c342e", width)
    stroke(draw, tuple((x, y - .55) for x, y in path), "#819176", width * .44)


def spray(image, x, y, radius, angle, seed):
    """A rose, a smaller neighbour and leaves that follow the mounting surface."""
    for offset, length in ((-1.42, 1.52), (-.35, 1.46), (.77, 1.28)):
        leaves(image, x, y, angle + offset, radius * length)
    flower(image, x + radius * .85 * math.cos(angle), y + radius * .68 * math.sin(angle),
           radius * .53, seed + 1, True)
    flower(image, x, y, radius, seed)


def orb(theme):
    image = Image.new("RGBA", (512, 512))
    origin_x, origin_y = WREATH["ORIGINS"]["orb"]
    hunter = theme == "hunter"
    radius = 68 if hunter else 61

    def ring(degrees, offset=0):
        angle = math.radians(degrees)
        r = radius + offset + 1.8 * math.sin(angle * 3 + .3)
        return (760 - origin_x + r * math.cos(angle), 104 - origin_y + r * math.sin(angle))

    # Broad arcs mount on the metal. The Hunter branches end at its clasps.
    arcs = ((19, 62), (117, 163), (202, 249), (290, 344)) if hunter else ((9, 88), (96, 182), (190, 258), (272, 353))
    for index, (start, end) in enumerate(arcs):
        path = [ring(d) for d in range(start, end + 1, 3)]
        stem(image, path, 3.9 if index in (1, 3) else 2.8)
        for offset, step in enumerate(range(start + 6, end - 3, 10)):
            angle = math.radians(step + 80)
            x, y = ring(step)
            leaves(image, x, y, angle + .68 * (-1 if offset % 2 else 1), 8 + offset % 4)
    # One main cluster low on the left and a lighter group high on the right.
    for index, (degree, size) in enumerate(((37, 6), (126, 8), (137, 11), (152, 7),
                                            (219, 6), (237, 4), (298, 5), (315, 9), (331, 6))):
        x, y = ring(degree)
        spray(image, x, y, size, math.radians(degree + 78), 42 + index)
    return image


def minimap():
    image = Image.new("RGBA", (256, 256))

    def ring(degrees, offset=0):
        angle = math.radians(degrees)
        radius = 48 + offset + 1.7 * math.sin(angle * 4)
        return 64 + radius * math.cos(angle), 69 + radius * math.sin(angle)

    stem(image, [ring(d) for d in range(188, 340, 3)], 3.7)
    for index, angle in enumerate(range(196, 335, 11)):
        x, y = ring(angle)
        leaves(image, x, y, math.radians(angle + (43 if index % 2 else 103)), 8 + index % 5)
    for index, (angle, size) in enumerate(((205, 7), (218, 10), (237, 9), (257, 5), (298, 6), (318, 8), (332, 5))):
        spray(image, *ring(angle), size, math.radians(angle + 84), index + 65)
    return image


def window_garland():
    image = Image.new("RGBA", (512, 128))
    draw = ImageDraw.Draw(image)
    path = CRYSTAL["smooth_path"](((14, 19), (37, 26), (69, 31), (107, 34),
                                   (145, 30), (173, 25), (209, 23), (243, 14)))
    stroke(draw, path, "#432638", 7.8)
    stroke(draw, [(x, y - 1) for x, y in path], "#a24a67", 5.3)
    stroke(draw, [(x, y - 2) for x, y in path], "#ecadab", 1.25)
    for index, (x, y) in enumerate(path[4:52:5]):
        leaves(image, x, y, -.93 - index % 4 * .42, 9 + index % 5)
    for index, (x, y, size) in enumerate(((19, 19, 5), (34, 25, 9), (48, 28, 12), (67, 29, 8),
                                            (101, 34, 6), (132, 31, 4), (180, 25, 8),
                                            (197, 22, 10), (213, 21, 6), (234, 17, 4))):
        spray(image, x, y, size, .7 if index % 3 == 0 else -.42, index + 70)
    for x, y in ((14, 19), (243, 14)):
        shape(draw, "ellipse", ((x - 2.7, y - 2.4), (x + 2.7, y + 2.4)), "#d7a47f")
    return image


def window_corner():
    image = PAINT["paint_corner"]()
    stem(image, CRYSTAL["smooth_path"](((17, 77), (26, 47), (32, 29), (56, 23), (84, 18))), 3.5)
    for index, (x, y, r) in enumerate(((24, 55, 9), (32, 33, 14), (48, 25, 9), (70, 21, 7))):
        spray(image, x, y, r, -.65, 99 + index)
    return image


def main():
    PAINT["export_pack"](ART, (("azerite-orb", lambda: orb("azerite")), ("hunter-orb", lambda: orb("hunter")),
                               ("minimap-crown", minimap), ("rose-garland", window_garland),
                               ("floral-corner", window_corner)))
    REVIEW.mkdir(exist_ok=True)
    fitted = LOVE["DRAFT"].parent / "LunarFestival/fitted-resources/placements.json"
    layout = json.loads(fitted.read_text(encoding="utf-8"))
    with Image.open(GARLAND["DRAFT"] / "rose-petal.tga") as source:
        petal = source.convert("RGBA")
    with Image.open(ROOT / "Assets/minimap-mask-opaque.tga") as source:
        circle = source.convert("RGBA").getchannel("A")
    crystal_options = {"crystal_folder": CRYSTAL["ART"]}
    new_options = {**crystal_options, "orb_folder": ART, "accents": ART}
    protected = ((87, 67, 155, 90), (63, 117, 153, 216), (210, 156, 280, 177),
                 (627, 124, 641, 143), (787, 124, 801, 143), (59, 419, 165, 436))
    for scale in (1, 2):
        stock = LUNAR["resources"](scale)
        old = WREATH["resources"](scale, stock, **crystal_options)
        new = WREATH["resources"](scale, stock, **new_options)
        LOVE["compare"](old, new).save(REVIEW / f"resources-{scale}x.png")
        prior = WREATH["surfaces"](scale, 3.65, petal, circle)
        latest = WREATH["surfaces"](scale, 3.65, petal, circle, accents=ART)
        GARLAND["require_clear"](LOVE["surfaces"](scale, False), latest, protected, scale)
        LOVE["compare"](prior, latest).save(REVIEW / f"surfaces-{scale}x.png")
        overlap = WREATH["surfaces"](scale, 3.65, petal, circle, overlap=True, accents=ART)
        GARLAND["require_clear"](LUNAR["surfaces"](True, scale, chain=True), overlap, protected, scale)
        both = WREATH["resources"](scale, stock, layout, **new_options)
        sheet = Image.new("RGB", (overlap.width, overlap.height + both.height))
        sheet.paste(overlap, (0, 0))
        sheet.paste(both, (0, overlap.height))
        sheet.save(REVIEW / f"overlap-{scale}x.png")
    LUNAR["write_evidence"](REVIEW, ART / "manifest.json", CRYSTAL["ART"] / "manifest.json")
    print("Rendered the organic resource and window fits in both scales and during the Lunar overlap.")


if __name__ == "__main__":
    main()
