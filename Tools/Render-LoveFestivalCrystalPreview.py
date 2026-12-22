"""Fit a climbing rose vine to the existing Love Festival crystal positions."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
WREATH = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalWreathPreview.py"))
GARLAND, LOVE, LUNAR, PAINT = (WREATH[name] for name in ("GARLAND", "LOVE", "LUNAR", "PAINT"))
ART = LOVE["DRAFT"] / "organic-crystal"
REVIEW = ART / "review"
shape, stroke, material = (PAINT[name] for name in ("shape", "stroke", "material"))


def smooth_path(knots):
    """Interpolate the stem between hand-placed bend points."""
    guide = (knots[0], *knots, knots[-1])
    path = []
    for a, b, c, d in zip(guide, guide[1:], guide[2:], guide[3:]):
        for index in range(7):
            t = index / 7
            path.append(tuple(.5 * ((2 * q) + (-p + r) * t
                                   + (2 * p - 5 * q + 4 * r - s) * t ** 2
                                   + (-p + 3 * q - 3 * r + s) * t ** 3)
                              for p, q, r, s in zip(a, b, c, d)))
    return (*path, knots[-1])


def crystal(theme):
    image = Image.new("RGBA", (512, 512))
    shadow = Image.new("RGBA", image.size)
    origin_x, origin_y = WREATH["ORIGINS"]["crystal"]
    hunter = theme == "hunter"

    def at(x, y):
        return x - origin_x, y - origin_y

    def stem(knots, width):
        path = smooth_path(tuple(at(*point) for point in knots))
        draw = ImageDraw.Draw(image)
        cut = len(path) * 3 // 4
        stroke(draw, path, "#28312e", width * .59)
        stroke(draw, path[:cut], "#29322b", width)
        stroke(draw, tuple((x, y - .5) for x, y in path), "#819276", width * .35)

    def leaf(x, y, angle, size, light=False):
        x, y = at(x, y)
        theta = math.radians(angle)
        dx, dy = math.cos(theta), math.sin(theta)

        def place(forward, bend):
            return (x + (dx * forward - dy * bend) * size,
                    y + (dy * forward + dx * bend) * size)

        contour = ((0, 0), (.22, -.15), (.48, -.10), (.72, -.15), (1, -.02),
                   (.83, .20), (.56, .26), (.26, .19))
        colors = (("#c3c4a0", "#9aa784", "#415c46", "#63785c") if light else
                  ("#92a786", "#668462", "#29493b", "#4c6e51"))
        material(image, "polygon", tuple(place(*point) for point in contour), colors, round(x + y + size))
        stroke(ImageDraw.Draw(image), (place(.04, .02), place(.39, .03), place(.77, .05)), colors[0], .7)

    # The stems grow from the cradle and follow different routes around
    # the facets. The thin top tendrils stop before they meet.
    root = 204 if hunter else 209
    stem(((170, root), (153, root + 1), (132, root - 6), (117, 194), (110, 179),
          (113, 161), (125, 149), (130, 134), (126, 124), (131, 109), (142, 99),
          (145, 85), (153, 79), (159, 83), (158, 89)), 4.5)
    stem(((160, root - 1), (175, root - 4), (194, 193), (205, 179), (208, 164),
          (203, 151), (199, 139), (201, 129), (193, 113), (184, 104), (182, 94),
          (171, 87), (166, 87)), 3.9)
    stem(((112, 184), (105, 179), (102, 166), (107, 157), (113, 153), (116, 144)), 2.4)
    stem(((126, 149), (136, 145), (140, 136), (146, 132), (151, 134)), 2.1)
    stem(((204, 175), (193, 169), (186, 160), (184, 153)), 2.3)
    stem(((192, 113), (185, 116), (176, 113), (173, 108)), 1.8)
    if hunter:
        stem(((131, 199), (143, 196), (149, 189), (147, 185)), 2.2)
    else:
        stem(((135, 200), (148, 193), (155, 194), (161, 190)), 2.2)

    greenery = (
        (113, 183, 162, 15), (109, 176, -122, 12), (104, 165, 211, 10),
        (109, 158, 276, 12), (114, 158, -20, 12), (118, 151, 195, 10),
        (128, 144, -88, 14), (137, 142, -30, 11), (143, 135, 163, 8),
        (128, 127, 207, 11), (131, 115, -48, 10), (138, 106, 194, 11),
        (142, 97, 30, 12), (144, 91, -112, 9), (153, 82, -41, 10),
        (171, 90, 160, 10), (181, 96, 7, 9), (180, 113, 169, 10),
        (194, 114, -58, 12), (196, 123, 16, 10), (202, 132, -68, 11),
        (200, 140, 142, 11), (204, 151, 24, 10), (205, 162, 119, 12),
        (194, 171, -92, 12), (188, 162, 186, 9), (206, 177, 22, 12),
        (198, 185, -53, 10), (193, 194, 29, 11), (186, 197, -124, 9),
        (170, root - 2, -74, 11), (158, root + 1, 188, 9),
        (142, root - 3, -107, 11), (129, root - 4, 115, 10),
        (122, 195, 176, 12), (131, 193, -37, 10),
    )
    for index, (x, y, angle, size) in enumerate(greenery):
        leaf(x, y, angle, size, index % 4 == 1)

    flowers = (
        (110, 180, 12, False), (118, 190, 8, True), (104, 191, 6, False),
        (124, 200, 7, False), (130, 193, 4, True), (116, 157, 5, True),
        (138, 145, 5, False), (132, 112, 4, True), (147, 85, 7, False),
        (157, 83, 4, True), (181, 97, 4, True), (191, 108, 8, False),
        (184, 113, 5, True), (202, 139, 4, False),
        (209, 166, 6, True), (201, 185, 9, False), (194, 190, 5, True),
        (179, root - 6, 5, False),
    )
    for index, (x, y, size, light) in enumerate(flowers):
        x, y = at(x, y)
        shape(ImageDraw.Draw(shadow), "ellipse",
              ((x - size, y - size * .5), (x + size, y + size * .7)), (26, 22, 32, 104))
        GARLAND["flower"](image, x, y, size, 90 + index, light)
    shadow.alpha_composite(image)
    return shadow


def only_crystal_changed(before, after, scale):
    diff = ImageChops.difference(before, after)
    height = LOVE["HEIGHT"] * scale
    for row in (0, 1):
        box = (86, row * LOVE["HEIGHT"] + 61, 224, row * LOVE["HEIGHT"] + 218)
        coords = tuple(value * scale for value in box)
        if not diff.crop(coords).getbbox():
            raise ValueError(f"No change in crystal row {row}")
        diff.paste((0, 0, 0), coords)
    if diff.getbbox() or before.height != height * len(LOVE["THEMES"]):
        raise ValueError("Pixels outside the two crystal mounts changed")


def main():
    PAINT["export_pack"](ART, (("azerite-crystal", lambda: crystal("azerite")),
                               ("hunter-crystal", lambda: crystal("hunter"))))
    REVIEW.mkdir(exist_ok=True)
    layout_path = LOVE["DRAFT"].parent / "LunarFestival/fitted-resources/placements.json"
    layout = json.loads(layout_path.read_text(encoding="utf-8"))
    for scale in (1, 2):
        stock = LUNAR["resources"](scale)
        before = WREATH["resources"](scale, stock)
        after = WREATH["resources"](scale, stock, crystal_folder=ART)
        only_crystal_changed(before, after, scale)
        LOVE["compare"](before, after).save(REVIEW / f"crystal-{scale}x.png")
        overlap_before = WREATH["resources"](scale, stock, layout)
        overlap_after = WREATH["resources"](scale, stock, layout, crystal_folder=ART)
        only_crystal_changed(overlap_before, overlap_after, scale)
        overlap_after.save(REVIEW / f"lunar-overlap-{scale}x.png")
    LUNAR["write_evidence"](REVIEW, ART / "manifest.json", WREATH["DRAFT"] / "manifest.json")
    print("Rendered both crystal fits and confirmed the pixel changes stay on the crystal mounts.")


if __name__ == "__main__":
    main()
