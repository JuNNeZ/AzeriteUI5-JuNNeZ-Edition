"""Paint and render the unwired Noblegarden spring ornaments."""
import json
import math
import random
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
LUNAR = runpy.run_path(str(ROOT / "Tools/Render-LunarFestivalPreview.py"))
PAINT = runpy.run_path(str(ROOT / "Tools/Build-LunarFestivalAssets.py"))
Preview = LUNAR["Preview"]
shape, stroke, material = (PAINT[name] for name in ("shape", "stroke", "material"))
DRAFT = ROOT / "Assets_Draft/Noblegarden"
REVIEW = DRAFT / "review"
ORIGINS = {"crystal": (72, 48), "orb": (632, 18)}

CREAM = ("#fff3c7", "#d4c197", "#796649", "#ac9672")
BLUE = ("#cee1f8", "#87aed1", "#3b557d", "#6687a4")
GREEN = ("#eff0b3", "#a9bf89", "#48694c", "#779665")
LEAF = ("#d5e0a4", "#8ba970", "#3a5543", "#647d50")
BLOSSOM = ("#d8e6ff", "#9aaedc", "#485783", "#7d95bb")


def egg(image, x, y, radius, colors, seed):
    draw = ImageDraw.Draw(image)
    points = []
    for index in range(28):
        angle = index * math.tau / 28
        fill = 1 + .21 * math.sin(angle)
        points.append((x + radius * .75 * fill * math.cos(angle), y + radius * math.sin(angle)))
    shape(draw, "polygon", points, "#4b4338")
    material(image, "polygon", [(x + (px - x) * .91, y + (py - y) * .93) for px, py in points],
             colors, seed)
    rng = random.Random(seed)
    for _ in range(round(radius * 1.7)):
        u, v = rng.uniform(-.6, .6), rng.uniform(-.68, .69)
        if (u / .67) ** 2 + v ** 2 < 1:
            dx, dy = u * radius, v * radius
            fleck = rng.uniform(.26, .63)
            shape(draw, "ellipse", ((x + dx - fleck, y + dy - fleck),
                                     (x + dx + fleck, y + dy + fleck)), colors[2])
    stroke(draw, ((x - radius * .38, y - radius * .35), (x - radius * .27, y - radius * .56),
                  (x - radius * .14, y - radius * .67)), colors[0], .8)


def leaf(image, x, y, angle, length):
    theta = math.radians(angle)
    dx, dy = math.cos(theta), math.sin(theta)
    blade = ((x, y), (x + length * (.4 * dx - .19 * dy), y + length * (.4 * dy + .19 * dx)),
             (x + length * dx, y + length * dy),
             (x + length * (.47 * dx + .13 * dy), y + length * (.47 * dy - .13 * dx)))
    material(image, "polygon", blade, LEAF, int(x + y + length))
    stroke(ImageDraw.Draw(image), ((x, y), (x + length * .82 * dx, y + length * .82 * dy)),
           "#a3b580", .68)


def twig(image, path, width=3):
    draw = ImageDraw.Draw(image)
    stroke(draw, path, "#352c29", width)
    stroke(draw, tuple((x, y - .6) for x, y in path), "#a48d62", width * .54)


def blossom(image, x, y, radius, seed):
    for index in range(5):
        angle = index * math.tau / 5 + seed * .8
        px, py = x + radius * .57 * math.cos(angle), y + radius * .57 * math.sin(angle)
        r = radius * .46
        material(image, "ellipse", ((px - r, py - r), (px + r, py + r)), BLOSSOM, seed + index)
    shape(ImageDraw.Draw(image), "ellipse", ((x - radius * .25, y - radius * .25),
                                              (x + radius * .25, y + radius * .25)), "#f6d897")


def nest(image, x, y, width, size):
    draw = ImageDraw.Draw(image)
    twig(image, ((x - width / 2, y - 6), (x - width * .3, y - 9), (x + width * .26, y - 8),
                 (x + width / 2, y - 3)), 4.2)
    egg(image, x + width * .19, y - size * .72, size * .91, BLUE, 62)
    egg(image, x - width * .21, y - size * .79, size * .74, GREEN, 66)
    egg(image, x - width * .027, y - size * .69, size, CREAM, 53)
    # Forward strands partially cover the shells at their mounting point.
    for index in range(4):
        path = ((x - width * .52, y - 4 + index), (x - width * .27, y + 3 + index),
                (x + width * .04, y + 5 + index), (x + width * .29, y + 1 + index),
                (x + width * .54, y - 5 + index))
        stroke(draw, path, ("#534634", "#9f895a", "#c5ac72", "#6f6147")[index], 1.8)
    leaf(image, x - width * .33, y - 3, 208, width * .27)
    blossom(image, x + width * .36, y + 1, size * .44, 21)


def crystal(theme):
    image = Image.new("RGBA", (512, 512))
    ox, oy = ORIGINS["crystal"]
    hunter = theme == "hunter"

    def at(x, y):
        return x - ox, y - oy

    left = ((146, 210), (128, 207), (114, 198), (109, 188), (111, 176), (119, 164),
            (121, 152), (128, 142), (132, 133), (131, 123), (137, 113))
    right = ((178, 208), (192, 202), (204, 190), (211, 176), (208, 164), (204, 157))
    for path in (left, right):
        twig(image, [at(x, y) for x, y in path], 3.7)
    for index, (x, y, angle) in enumerate(((110, 189, 195), (112, 175, 231), (120, 161, 297),
                                          (122, 151, 195), (129, 139, 313), (131, 128, 248),
                                          (193, 201, 321), (207, 183, 15), (210, 171, -74))):
        leaf(image, *at(x, y), angle, 10 + index % 4)
    for index, (x, y, radius) in enumerate(((116, 175, 5), (128, 143, 4), (135, 117, 4),
                                            (210, 176, 5.2), (203, 191, 6), (184, 203, 4))):
        blossom(image, *at(x, y), radius, 50 + index)
    nest(image, *at(125, 201 if hunter else 205), 30, 8.5)
    return image


def orb(theme):
    image = Image.new("RGBA", (512, 512))
    ox, oy = ORIGINS["orb"]
    hunter = theme == "hunter"
    radius = 65 if hunter else 60

    def at(degrees):
        theta = math.radians(degrees)
        r = radius + 1.4 * math.sin(3 * theta + .38)
        return 760 - ox + r * math.cos(theta), 104 - oy + r * math.sin(theta)

    for start, end in ((112, 156), (203, 249), (300, 337)):
        twig(image, [at(d) for d in range(start, end + 1, 3)], 3.3)
        for index, degree in enumerate(range(start + 3, end, 9)):
            leaf(image, *at(degree), degree + (51 if index % 2 else 123), 9 + index % 3)
    nest(image, *at(136), 26, 7.6)
    for index, (degree, size) in enumerate(((212, 4.5), (231, 6), (242, 3.8),
                                            (308, 4.5), (319, 6), (331, 4))):
        blossom(image, *at(degree), size, 22 + index)
    return image


def window_branch():
    image = Image.new("RGBA", (512, 128))
    path = ((14, 17), (27, 21), (48, 24), (72, 24), (90, 29), (112, 33),
            (132, 35), (151, 31), (173, 25), (190, 20), (212, 19), (225, 15), (240, 13))
    twig(image, path, 4.5)
    twig(image, ((41, 22), (54, 18), (66, 12), (80, 9)), 2.4)
    twig(image, ((156, 31), (164, 37), (171, 40), (185, 39)), 2.5)
    for index, (x, y) in enumerate(path[1:-1]):
        leaf(image, x, y, (-42 if index % 3 else 37), 9 + index % 6)
    for index, (x, y, size) in enumerate(((31, 21, 5), (55, 20, 7), (69, 13, 4),
                                            (102, 30, 5), (136, 34, 7), (165, 37, 5),
                                            (184, 39, 5), (227, 15, 5))):
        blossom(image, x, y, size, 74 + index)
    nest(image, 205, 29, 49, 13.5)
    return image


def map_branch():
    image = Image.new("RGBA", (256, 256))

    def at(degree):
        theta = math.radians(degree)
        return 64 + 49.5 * math.cos(theta), 64 + 49.5 * math.sin(theta)

    twig(image, [at(d) for d in range(95, 209, 3)], 4)
    for index, d in enumerate(range(98, 201, 11)):
        leaf(image, *at(d), d + (59 if index % 2 else 112), 9 + index % 4)
    for index, angle in enumerate((106, 157, 177, 192)):
        blossom(image, *at(angle), 5 + index % 2, 33 + index)
    nest(image, *at(128), 27, 8.5)
    return image


def corner():
    image = Image.new("RGBA", (256, 256))
    twig(image, ((17, 103), (18, 83), (22, 61), (24, 42), (35, 29),
                 (56, 20), (76, 19), (101, 12)), 6)
    twig(image, ((28, 37), (42, 44), (59, 39), (73, 33)), 3.3)
    for index, (x, y, angle) in enumerate(((20, 86, 19), (24, 68, 148), (25, 50, 23),
                                          (40, 29, -79), (52, 23, 24), (74, 20, -40))):
        leaf(image, x, y, angle, 14 + index % 4)
    blossom(image, 33, 35, 13, 99)
    blossom(image, 53, 25, 9, 100)
    blossom(image, 26, 62, 9, 101)
    return image


def breeze_sprig():
    image = Image.new("RGBA", (256, 256))
    twig(image, ((64, 21), (61, 43), (63, 54), (57, 70), (59, 90), (50, 105)), 4)
    leaf(image, 60, 62, 161, 24)
    leaf(image, 60, 72, 24, 25)
    blossom(image, 53, 91, 13, 19)
    blossom(image, 73, 78, 8, 24)
    return image


def asset(view, name, bounds, rotate=False, angle=0):
    with Image.open(DRAFT / f"{name}.tga") as source:
        texture = source.convert("RGBA")
    if rotate:
        texture = texture.transpose(Image.Transpose.ROTATE_180)
    if angle:
        texture = texture.rotate(angle, resample=Image.Resampling.BICUBIC,
                                 center=(texture.width / 2, texture.height * 21 / 128))
    view.paint(texture, bounds)


def clear(before, after, areas, scale):
    diff = ImageChops.difference(before.convert("RGB"), after.convert("RGB"))
    for area in areas:
        if diff.crop(tuple(round(n * scale) for n in area)).getbbox():
            raise ValueError(f"Noblegarden art covers a native control or emblem in {area}")


def surfaces(scale, phase=0):
    view = Preview((900, 494), scale)
    base = LUNAR["surfaces"](False, scale)
    view.image.paste(base)
    view.draw.rectangle(view.coords((20, 12, 405, 38)), fill="#1b1f25")
    view.text(25, 16, "Noblegarden")
    for x, y, w, h, size in ((36, 54, 481, 228, 45), (34, 315, 227, 156, 36),
                              (279, 322, 247, 103, 26), (545, 314, 154, 112, 24),
                              (718, 314, 155, 112, 24)):
        asset(view, "willow-corner", (x, y, size, size))
        asset(view, "willow-corner", (x + w - size, y + h - size, size, size), True)
    asset(view, "window-branch", (195, 43, 329, 73))
    asset(view, "breeze-sprig", (329, 75, 43, 47), angle=math.sin(phase) * 7.5)
    asset(view, "window-branch", (145, 307, 116, 42))
    for center in (632, 792):
        asset(view, "minimap-branch", (center - 80, 81, 160, 160))
    clear(base, view.image, ((87, 67, 155, 90), (63, 117, 153, 216), (210, 156, 280, 177),
                           (627, 124, 641, 143), (787, 124, 801, 143), (57, 327, 151, 441)), scale)
    return view.image


def player_frames(scale, stock):
    w, h = 900 * scale, 252 * scale
    result = Image.new("RGB", (w, h * len(LUNAR["THEMES"])))
    for row, theme in enumerate(LUNAR["THEMES"]):
        top, bottom = row * h, (row + 1) * h
        base = stock.crop((0, top, w, bottom))
        view = Preview((900, 252), scale)
        view.image.paste(base)
        if theme == "Legacy":
            asset(view, "window-branch", (346, 83, 176, 28))
        else:
            name = "azerite" if theme == "AzeriteUI" else "hunter"
            for kind, (x, y) in ORIGINS.items():
                asset(view, f"{name}-{kind}", (x, y, 256, 256))
        protected = ((222, 107, 619, 155), (736, 92, 787, 113))
        if theme == "Hunter":
            protected += ((154, 216, 175, 233), (748, 158, 772, 179), (750, 30, 770, 47))
        clear(base, view.image, protected, scale)
        result.paste(view.image, (0, top))
    return result


def main():
    PAINT["export_pack"](DRAFT, (("azerite-crystal", lambda: crystal("azerite")), ("hunter-crystal", lambda: crystal("hunter")),
                                 ("azerite-orb", lambda: orb("azerite")), ("hunter-orb", lambda: orb("hunter")),
                                 ("window-branch", window_branch), ("minimap-branch", map_branch),
                                 ("willow-corner", corner), ("breeze-sprig", breeze_sprig)))
    REVIEW.mkdir(exist_ok=True)
    placements = DRAFT / "placements.json"
    placements.write_text(json.dumps({"resourceOrigins": ORIGINS}, indent=2) + "\n", encoding="utf-8")
    for scale in (1, 2):
        w, h = 900 * scale, 252 * scale * len(LUNAR["THEMES"])
        stock = LUNAR["resources"](scale)
        LUNAR["side_by_side"](stock.crop((0, 0, w, h)), player_frames(scale, stock)).save(
            REVIEW / f"players-{scale}x.png")
        LUNAR["side_by_side"](LUNAR["surfaces"](False, scale), surfaces(scale)).save(
            REVIEW / f"surfaces-{scale}x.png")
    frames = [surfaces(2, step * math.tau / 36).crop((390, 82, 1030, 252)).convert("RGB")
              for step in range(36)]
    frames[0].save(REVIEW / "spring-breeze.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    LUNAR["write_evidence"](REVIEW, DRAFT / "manifest.json", placements=placements)
    print("Rendered Noblegarden at 1x and 2x and a quiet blossom animation.")


if __name__ == "__main__":
    main()
