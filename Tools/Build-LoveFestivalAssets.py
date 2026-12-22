"""Paint and export the Love is in the Air review pack."""
import math
import runpy
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / "Assets_Draft/LoveFestival"
LUNAR = runpy.run_path(str(ROOT / "Tools/Build-LunarFestivalAssets.py"))
shape, stroke, material = (LUNAR[name] for name in ("shape", "stroke", "material"))
export_pack = LUNAR["export_pack"]

WAX = ("#e78690", "#ab354f", "#500f29", "#7d2244")
SILK = ("#f49ca8", "#a94c69", "#502338", "#7c354e")
PAPER = ("#fff2d6", "#ead2a3", "#9d7654", "#bc9771")
COPPER = ("#ffdbb0", "#b98160", "#5a372e", "#8e5946")


def seal(image, center, size, seed=2):
    x, y = center
    r = size / 2
    draw = ImageDraw.Draw(image)
    rim = tuple((x + math.sin(a * math.pi / 12) * r * (1 if a % 2 == 0 else .92),
                 y - math.cos(a * math.pi / 12) * r * (1 if a % 2 == 0 else .92))
                for a in range(24))
    shape(draw, "polygon", rim, "#351826")
    material(image, "polygon", tuple((x + .93 * (a - x), y + .93 * (b - y)) for a, b in rim),
             COPPER, seed)
    inset = r * .79
    material(image, "ellipse", ((x - inset, y - inset), (x + inset, y + inset)), WAX, seed + 1)
    inner = r * .65
    draw.ellipse(LUNAR["points"](((x - inner, y - inner), (x + inner, y + inner))),
                 outline="#6b293a", width=max(1, round(r * .10)))
    # The stamp is a small rose and stem, distinct from the unit-indicator hearts.
    spine = [(x - r * .23, y + r * .42), (x, y + r * .08), (x + r * .13, y - r * .08)]
    stroke(draw, spine, "#f5a296", r * .10)
    for dx, dy in ((-.17, -.23), (.16, -.26), (.01, -.43)):
        px, py = x + r * dx, y + r * dy
        shape(draw, "ellipse", ((px - r * .11, py - r * .10), (px + r * .11, py + r * .10)), "#ef9b91")
    stroke(draw, ((x - r * .42, y + r * .14), (x - r * .08, y + r * .28),
                  (x + r * .35, y + r * .09)), "#df776f", r * .10)


def paint_seal():
    image = Image.new("RGBA", (256, 256))
    seal(image, (64, 64), 100)
    return image


def paint_sheen():
    mask = Image.new("L", (256, 256))
    shape(ImageDraw.Draw(mask), "polygon", ((28, 72), (39, 82), (99, 45), (88, 37)), 115)
    shine = Image.new("RGBA", mask.size, "#ffdab0")
    shine.putalpha(mask.filter(ImageFilter.GaussianBlur(5)))
    return shine


def paint_letter():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)
    shape(draw, "polygon", ((16, 29), (108, 24), (118, 91), (22, 104)), "#412a31")
    material(image, "polygon", ((19, 32), (106, 28), (114, 88), (24, 101)), PAPER, 18)
    stroke(draw, ((22, 34), (66, 66), (105, 31)), "#9e7056", 2.3)
    stroke(draw, ((25, 96), (49, 74)), "#ad8367", 1.8)
    stroke(draw, ((110, 86), (83, 68)), "#ad8367", 1.8)
    stroke(draw, ((22, 39), (46, 57), (66, 69), (106, 37)), "#fff0ce", 1.2)
    seal(image, (68, 67), 32, 24)
    return image


def paint_corner():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)
    shape(draw, "polygon", ((8, 15), (114, 9), (106, 27), (42, 33), (28, 110), (11, 118)), "#33202b")
    material(image, "polygon", ((11, 16), (110, 12), (104, 24), (39, 31), (26, 107), (13, 114)), SILK, 31)
    material(image, "polygon", ((11, 12), (59, 10), (14, 59)), PAPER, 34)
    stroke(draw, ((40, 16), (101, 16)), "#f5b191", 1.1)
    stroke(draw, ((18, 44), (16, 103)), "#e18793", 1.4)
    seal(image, (27, 24), 28, 35)
    return image


def paint_ribbon():
    image = Image.new("RGBA", (512, 128))
    draw = ImageDraw.Draw(image)
    run = [(12 + i * 232 / 36, 12 + 19 * math.sin(math.pi * i / 36)) for i in range(37)]
    stroke(draw, run, "#352131", 6.0)
    stroke(draw, [(x, y - .6) for x, y in run], "#ae5268", 3.8)
    stroke(draw, [(x, y - 1.7) for x, y in run], "#e7a1a1", 1.15)
    for x in (12, 244):
        seal(image, (x, 12), 10, int(x))
    return image


def paint_minimap_ribbon():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)

    def at(degrees):
        angle = math.radians(degrees)
        return 64 + 57 * math.cos(angle), 64 + 57 * math.sin(angle)

    run = [at(angle) for angle in range(218, 263, 3)]
    stroke(draw, run, "#352131", 6.0)
    stroke(draw, run, "#ac506c", 4.0)
    stroke(draw, [(x, y - 1.4) for x, y in run], "#f2aeae", 1.2)
    for angle in (218, 260):
        x, y = at(angle)
        shape(draw, "ellipse", ((x - 2, y - 2), (x + 2, y + 2)), "#d8a583")
    seal(image, at(230), 21, 65)
    return image


def paint_resource(theme, orb):
    image = Image.new("RGBA", (512, 256))
    shade = Image.new("RGBA", image.size)
    draw = ImageDraw.Draw(image)
    origin = (632, 18) if orb else (72, 108)

    def local(point):
        return point[0] - origin[0], point[1] - origin[1]

    def ribbon(path):
        path = [local(point) for point in path]
        stroke(draw, path, "#352131", 7.6)
        stroke(draw, [(x, y - .5) for x, y in path], "#923e5b", 5.3)
        stroke(draw, [(x, y - 1.8) for x, y in path], "#d97b90", 1.45)
        for x, y in (path[0], path[-1]):
            shape(draw, "ellipse", ((x - 1.6, y - 1.6), (x + 1.6, y + 1.6)), "#f0b287")

    if orb:
        radius = 61 if theme == "hunter" else 60

        def at(degrees):
            angle = math.radians(degrees)
            return 760 + radius * math.cos(angle), 104 + radius * math.sin(angle)

        for angle in (211, 294):
            ribbon([at(n) for n in range(angle, angle + 40, 3)])
        seals = ((at(229), 17), (at(316), 13))
    else:
        if theme == "hunter":
            left = ((110, 172), (116, 179), (125, 185), (139, 188))
            right = ((187, 190), (198, 185), (206, 177), (210, 170))
        else:
            left = ((109, 166), (116, 177), (127, 182), (139, 187))
            right = ((190, 186), (201, 180), (209, 174), (212, 165))
        ribbon(left)
        ribbon(right)
        seals = ((left[1], 17), (right[1], 12))
    for index, (point, size) in enumerate(seals):
        x, y = local(point)
        shape(ImageDraw.Draw(shade), "ellipse", ((x - size * .72, y - 4), (x + size * .72, y + 6)),
              (34, 13, 27, 114))
        seal(image, (x, y), size, 56 + index)
    shade = shade.filter(ImageFilter.GaussianBlur(3))
    shade.alpha_composite(image)
    return shade


def main():
    paintings = [("wax-seal", paint_seal), ("wax-sheen", paint_sheen), ("sealed-letter", paint_letter),
                 ("paper-corner", paint_corner), ("rose-ribbon", paint_ribbon),
                 ("minimap-ribbon", paint_minimap_ribbon)]
    for theme in ("azerite", "hunter"):
        for surface in ("crystal", "orb"):
            paintings.append((f"{theme}-{surface}",
                              lambda theme=theme, orb=surface == "orb": paint_resource(theme, orb)))
    export_pack(DRAFT, paintings)


if __name__ == "__main__":
    main()
