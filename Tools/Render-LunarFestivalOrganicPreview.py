"""Fit the Lunar Festival silk and lanterns to the existing UI surfaces."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
LUNAR = runpy.run_path(str(ROOT / "Tools/Render-LunarFestivalPreview.py"))
PAINT = runpy.run_path(str(ROOT / "Tools/Build-LunarFestivalAssets.py"))
LOVE = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalOrganicPreview.py"))
Preview = LUNAR["Preview"]
shape, stroke, material = (PAINT[name] for name in ("shape", "stroke", "material"))
ART = LUNAR["DRAFT"] / "organic-set"
REVIEW = ART / "review"
ORIGINS = {"crystal": (72, 100), "orb": (632, 18)}
CORD = ((14, 14), (26, 19), (40, 22), (54, 28), (71, 33), (94, 37),
        (119, 39), (145, 38), (171, 33), (195, 25), (218, 19), (241, 11))
HANGERS = ((47, 25, 30, "red"), (84, 36, 36, "amber"), (126, 39, 43, "jade"),
           (162, 34, 30, "red"), (207, 22, 38, "amber"))
MAP_ANGLES = (132, 103, 71, 49)


def silk(image, path, width):
    draw = ImageDraw.Draw(image)
    outer, inner = [], []
    for index, (x, y) in enumerate(path):
        ax, ay = path[max(0, index - 1)]
        bx, by = path[min(len(path) - 1, index + 1)]
        length = math.hypot(bx - ax, by - ay)
        t = index / (len(path) - 1)
        half = width * (.27 + .22 * math.sin(math.pi * t) + .065 * math.sin(t * math.tau * 2))
        nx, ny = (ay - by) / length * half, (bx - ax) / length * half
        outer.append((x + nx, y + ny))
        inner.append((x - nx, y - ny))
    contour = (*outer, *reversed(inner))
    material(image, "polygon", contour, ("#95a3c6", "#556888", "#262b47", "#374760"), 54)
    stroke(draw, outer, "#8c765f", .9)
    stroke(draw, inner, "#1d2131", .9)


def mount(image, x, y, radius=4, seal=False):
    draw = ImageDraw.Draw(image)
    shape(draw, "ellipse", ((x - radius, y - radius), (x + radius, y + radius)), "#281f21")
    material(image, "ellipse", ((x - radius + .6, y - radius + .45), (x + radius - .6, y + radius - .68)),
             PAINT["BRASS"], 81)
    if seal:
        shape(draw, "polygon", ((x, y - radius * .57), (x + radius * .6, y),
                                (x, y + radius * .59), (x - radius * .6, y)), "#a8d7b6")


def tassel(image, origin, twist):
    x, y = origin
    tails = ((x, y), (x + twist * 2, y + 3), (x + twist * 6, y + 6), (x + twist * 7, y + 12))
    silk(image, tails, 4)
    stroke(ImageDraw.Draw(image), ((x + twist * 4, y + 10), (x + twist * 7, y + 12)),
           "#e1b779", 1.4)


def crystal(theme):
    image = Image.new("RGBA", (512, 512))
    old_origin = PAINT["RESOURCE_ORIGINS"][theme][0]
    x0, y0 = ORIGINS["crystal"]
    hunter = theme == "hunter"

    def at(x, y):
        return x - x0, y - y0

    # The existing inlays sit above the fabric at the foot of the cradle.
    # Narrow branches enter and leave along the bevels, rather than forming
    # another rim around the crystal.
    left = ((112, 211), (105, 204), (104, 194), (110, 183), (119, 174), (125, 162),
            (127, 150), (123, 139), (127, 128), (135, 120), (138, 113))
    right = ((213, 203), (207, 193), (203, 185), (205, 176), (211, 166),
             (211, 157), (204, 148), (200, 136))
    silk(image, tuple(at(*point) for point in left), 8)
    silk(image, tuple(at(*point) for point in right), 7)
    silk(image, tuple(at(*point) for point in ((110, 183), (117, 184), (125, 179), (136, 176))), 3.2)
    silk(image, tuple(at(*point) for point in ((208, 175), (203, 170), (195, 166), (189, 167))), 3.2)
    mount(image, *at(124, 166), 5, True)
    mount(image, *at(127, 135), 3.1)
    mount(image, *at(209, 163), 5 if hunter else 4.5, True)
    tassel(image, at(135, 176), 1)
    tassel(image, at(189, 168), -1)
    image.alpha_composite(PAINT["paint_fitted_resource"](theme, False),
                          ((old_origin[0] - x0) * 2, (old_origin[1] - y0) * 2))
    return image


def orb(theme):
    image = Image.new("RGBA", (512, 512))
    old_origin = PAINT["RESOURCE_ORIGINS"][theme][1]
    x0, y0 = ORIGINS["orb"]
    hunter = theme == "hunter"
    radius = 65 if hunter else 61

    def ring(degree, inset=0):
        angle = math.radians(degree)
        r = radius - inset + 1.2 * math.sin(angle * 3)
        return (760 - x0 + r * math.cos(angle), 103 - y0 + r * math.sin(angle))

    # The wider fold sits along the lower-left rail. Two deliberately
    # different knots are set into the original rim's mounting points.
    arcs = ((114, 156, 7.5), (198, 227, 6), (298, 333, 6.2), (25, 62, 6.7))
    for start, end, width in arcs:
        silk(image, tuple(ring(angle) for angle in range(start, end + 1, 3)), width)
        mount(image, *ring(start + 5), 3.4, False)
    for angle, size in ((154, 4.9), (212, 4.3), (303, 4.1), (325, 3.7)):
        mount(image, *ring(angle), size, True)
    x, y = ring(155, 2)
    silk(image, ((x, y), (x + 3, y + 4), (x + 3, y + 9), (x + 5, y + 12)), 3.2)
    image.alpha_composite(PAINT["paint_fitted_resource"](theme, True),
                          ((old_origin[0] - x0) * 2, (old_origin[1] - y0) * 2))
    return image


def cord():
    image = Image.new("RGBA", (512, 128))
    silk(image, CORD, 5.2)
    for x, y, *_ in HANGERS:
        mount(image, x, y, 3.6)
    mount(image, *CORD[0], 5.3, True)
    mount(image, *CORD[-1], 4.3, True)
    return image


def map_ring(degree):
    angle = math.radians(degree)
    return (64 + 49.5 * math.cos(angle), 64 + 49.5 * math.sin(angle))


def minimap_braid():
    image = Image.new("RGBA", (256, 256))
    silk(image, tuple(map_ring(d) for d in range(41, 143, 3)), 5.3)
    for degree in MAP_ANGLES:
        mount(image, *map_ring(degree), 3.5, degree in (132, 49))
    return image


def folded_corner():
    image = PAINT["paint_silk_corner"]()
    silk(image, ((24, 21), (44, 21), (64, 18), (81, 13)), 6.1)
    tassel(image, (21, 33), 1)
    mount(image, 23, 24, 10, True)
    return image


def asset(view, name, bounds, rotate=False):
    with Image.open(ART / f"{name}.tga") as source:
        art = source.convert("RGBA")
    if rotate:
        art = art.transpose(Image.Transpose.ROTATE_180)
    view.paint(art, bounds)


def lantern(view, x, y, size, color, index, phase):
    lift = .44 if phase is None else .44 + .34 * math.cos(phase + index * 1.23)
    LUNAR["lantern"](view, x - size / 2, y - size * 12 / 128, size, lift, color)


def hanging(view, bounds, positions, phase=None):
    x, y, w, h = bounds
    asset(view, "draped-cord", bounds)
    for index, (hx, hy, size, color) in enumerate(positions):
        lantern(view, x + hx * w / 256, y + hy * h / 64, size, color, index, phase)


def protect(before, after, areas, scale):
    diff = ImageChops.difference(before.convert("RGB"), after.convert("RGB"))
    for area in areas:
        if diff.crop(tuple(round(n * scale) for n in area)).getbbox():
            raise ValueError(f"Seasonal texture overlaps an original control or fitting in {area}")


def surfaces(scale, phase=None):
    view = Preview((900, 494), scale)
    base = LUNAR["surfaces"](False, scale)
    view.image.paste(base)
    view.draw.rectangle(view.coords((20, 12, 405, 38)), fill="#1b1f25")
    view.text(25, 16, "Lunar Festival · Silk and lanterns")
    for x, y, w, h, size in ((36, 55, 481, 227, 38), (33, 315, 229, 156, 32),
                              (279, 322, 247, 103, 25), (545, 314, 154, 112, 23),
                              (718, 314, 155, 112, 23)):
        asset(view, "folded-silk", (x, y, size, size))
        asset(view, "folded-silk", (x + w - size, y + h - size, size, size), True)
    hanging(view, (224, 52, 288, 33), HANGERS, phase)
    hanging(view, (142, 314, 118, 22), ((55, 28, 27, "red"), (126, 39, 33, "jade"),
                                       (207, 22, 24, "amber")))
    for center, phase_offset in ((632, 0), (792, .58)):
        origin = center - 80
        asset(view, "minimap-braid", (origin, 82, 160, 160))
        lights = ((132, 23, "red"), (103, 29, "jade"), (71, 25, "amber"), (49, 19, "red"))
        for index, (angle, size, color) in enumerate(lights):
            x, y = map_ring(angle)
            lantern(view, origin + x * 1.25, 82 + y * 1.25, size, color,
                    index, None if phase is None else phase + phase_offset)
    protect(base, view.image, ((87, 67, 155, 90), (63, 117, 153, 216), (210, 156, 280, 177),
                               (627, 124, 641, 143), (787, 124, 801, 143),
                               (57, 327, 151, 441)), scale)
    return view.image


def resources(scale, stock, overlap_layout=None):
    w, h = 900 * scale, 252 * scale
    result = Image.new("RGB", (w, h * len(LUNAR["THEMES"])))
    if overlap_layout:
        options = {"crystal_folder": LOVE["CRYSTAL"]["ART"], "orb_folder": LOVE["ART"], "accents": LOVE["ART"]}
        love = LOVE["WREATH"]["resources"](scale, stock, **options)
    for row, theme in enumerate(LUNAR["THEMES"]):
        top, bottom = row * h, (row + 1) * h
        base = (love if overlap_layout else stock).crop((0, top, w, bottom))
        view = Preview((900, 252), scale)
        view.image.paste(base)
        if theme == "Legacy":
            hanging(view, (282, 169, 237, 24), ((47, 25, 18, "red"), (90, 37, 26, "amber"),
                                              (145, 38, 22, "jade"), (207, 22, 23, "red")))
        else:
            key = "azerite" if theme == "AzeriteUI" else "hunter"
            for surface, (x, y) in ORIGINS.items():
                if overlap_layout:
                    # Preserve the approved compact brass inlays when the
                    # other season already uses the shoulders of the casing.
                    lx, ly = overlap_layout[key][int(surface == "orb")]
                    with Image.open(LUNAR["FITTED"] / f"{key}-{surface}.tga") as source:
                        view.paint(source.convert("RGBA"), (lx, ly, *source.size))
                else:
                    asset(view, f"{key}-{surface}", (x, y, 256, 256))
        boxes = [(222, 107, 619, 155), (736, 92, 787, 113)]
        if theme == "Hunter":
            boxes.extend(((154, 216, 175, 233), (748, 158, 772, 179), (750, 30, 770, 47)))
        protect(base, view.image, boxes, scale)
        result.paste(view.image, (0, top))
    return result


def main():
    PAINT["export_pack"](ART, (("azerite-crystal", lambda: crystal("azerite")), ("hunter-crystal", lambda: crystal("hunter")),
                               ("azerite-orb", lambda: orb("azerite")), ("hunter-orb", lambda: orb("hunter")),
                               ("draped-cord", cord), ("minimap-braid", minimap_braid), ("folded-silk", folded_corner)))
    REVIEW.mkdir(exist_ok=True)
    fit = json.loads((LUNAR["FITTED"] / "placements.json").read_text(encoding="utf-8"))
    placements = ART / "placements.json"
    placements.write_text(json.dumps({"resourceOrigins": ORIGINS, "cordHangers": HANGERS,
                                     "mapAngles": MAP_ANGLES}, indent=2) + "\n", encoding="utf-8")
    with Image.open(LOVE["GARLAND"]["DRAFT"] / "rose-petal.tga") as source:
        petal = source.convert("RGBA")
    with Image.open(ROOT / "Assets/minimap-mask-opaque.tga") as source:
        circle = source.convert("RGBA").getchannel("A")
    for scale in (1, 2):
        width, height = 900 * scale, 252 * scale * len(LUNAR["THEMES"])
        stock = LUNAR["resources"](scale, chain=True, fitted_layout=fit)
        old = stock.crop((width, 0, 2 * width, height))
        LUNAR["side_by_side"](old, resources(scale, stock)).save(REVIEW / f"resources-{scale}x.png")
        previous = LUNAR["surfaces"](True, scale, chain=True)
        latest = surfaces(scale)
        LUNAR["side_by_side"](previous, latest).save(REVIEW / f"surfaces-{scale}x.png")
        both = LOVE["WREATH"]["surfaces"](scale, 3.65, petal, circle, overlap=True,
                                          accents=LOVE["ART"], backdrop=latest)
        players = resources(scale, stock, fit)
        combined = Image.new("RGB", (both.width, both.height + players.height))
        combined.paste(both, (0, 0))
        combined.paste(players, (0, both.height))
        combined.save(REVIEW / f"love-overlap-{scale}x.png")
    frames = [surfaces(1, step * math.tau / 40).crop((24, 40, 885, 282)).convert("RGB")
              for step in range(40)]
    frames[0].save(REVIEW / "lanterns.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    LUNAR["write_evidence"](REVIEW, ART / "manifest.json", LUNAR["FITTED"] / "manifest.json", placements)
    print("Rendered both Lunar fits, the Love overlap and the staggered lantern glow.")


if __name__ == "__main__":
    main()
