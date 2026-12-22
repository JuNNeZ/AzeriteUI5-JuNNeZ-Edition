"""Paint and render the fuller Love Festival art proposal."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
LOVE = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalPreview.py"))
PAINT = runpy.run_path(str(ROOT / "Tools/Build-LoveFestivalAssets.py"))
LUNAR = LOVE["LUNAR"]
DRAFT = LOVE["DRAFT"] / "garland-variant"
REVIEW = DRAFT / "review"
Preview = LOVE["Preview"]
shape, stroke, material = (PAINT[name] for name in ("shape", "stroke", "material"))

ROSE = ("#f49a9e", "#c94e68", "#6a1a39", "#8c3152")
BLUSH = ("#ffe0c5", "#e79a9a", "#9d5367", "#c17283")
LEAF = ("#d5bb8b", "#94a17c", "#40534e", "#5f745d")
PETAL = ("#ffc4b4", "#e67d8e", "#902a4a", "#bf516c")


def flower(image, x, y, radius, seed, soft=False):
    draw = ImageDraw.Draw(image)
    colors = BLUSH if soft else ROSE
    shape(draw, "ellipse", ((x - radius, y - radius), (x + radius, y + radius)), "#472234")
    for level, count in ((.56, 6), (.32, 5), (.14, 3)):
        for index in range(count):
            angle = index * math.tau / count + seed * .7 + level * 4
            px = x + radius * level * math.cos(angle)
            py = y + radius * level * math.sin(angle)
            pr = radius * (.22 + level * .26)
            material(image, "ellipse", ((px - pr, py - pr * .85), (px + pr, py + pr * .85)),
                     colors, seed + index)
    stroke(draw, ((x - radius * .14, y + radius * .06), (x, y - radius * .14),
                  (x + radius * .13, y - radius * .07)), "#efa89b", .8)


def leaves(image, x, y, angle, length):
    dx, dy = math.cos(angle), math.sin(angle)
    perp_x, perp_y = -dy, dx
    tip = (x + dx * length, y + dy * length)
    points = ((x, y), (x + dx * length * .44 + perp_x * length * .25,
                       y + dy * length * .44 + perp_y * length * .25),
              tip, (x + dx * length * .36 - perp_x * length * .22,
                    y + dy * length * .36 - perp_y * length * .22))
    material(image, "polygon", points, LEAF, int(x + y + length))
    stroke(ImageDraw.Draw(image), ((x, y), (x + dx * length * .8, y + dy * length * .8)), "#acb18c", .7)


def corsage(image, x, y, r, seed, tilt=0):
    for distance, angle in ((1.4, tilt - 2.45), (1.45, tilt - .8), (1.3, tilt + 2.15),
                            (1.55, tilt + .34), (1.18, tilt + 1.27)):
        leaves(image, x, y, angle, r * distance)
    flower(image, x + r * .81 * math.cos(tilt), y + r * .78 * math.sin(tilt), r * .59, seed + 3, True)
    flower(image, x, y, r, seed)


def garland():
    image = Image.new("RGBA", (512, 128))
    draw = ImageDraw.Draw(image)
    path = [(14 + i * 228 / 40, 13 + 19 * math.sin(math.pi * i / 40)) for i in range(41)]
    stroke(draw, path, "#422030", 11)
    stroke(draw, [(x, y - .5) for x, y in path], "#aa4a69", 7.7)
    stroke(draw, [(x, y - 2.5) for x, y in path], "#e5989d", 1.5)
    for index, (x, y, radius) in enumerate(((24, 17, 8), (51, 24, 11), (82, 29, 9),
                                            (126, 32, 13), (171, 29, 9), (205, 24, 11), (233, 16, 8))):
        corsage(image, x, y, radius, index + 10, .45 if index % 2 else -.3)
    return image


def minimap_crown():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)

    def at(degrees):
        angle = math.radians(degrees)
        return (64 + 49 * math.cos(angle), 69 + 49 * math.sin(angle))

    edge = [at(angle) for angle in range(209, 333, 3)]
    stroke(draw, edge, "#472232", 8)
    stroke(draw, edge, "#b65270", 5.3)
    stroke(draw, [(x, y - 1.3) for x, y in edge], "#e69e9e", 1.1)
    for index, (angle, radius) in enumerate(((217, 8), (238, 10), (270, 11), (301, 10), (321, 8))):
        corsage(image, *at(angle), radius, 45 + index, math.radians(angle + 80))
    return image


def corner():
    image = PAINT["paint_corner"]()
    corsage(image, 35, 35, 19, 33, .71)
    flower(image, 22, 65, 10, 39, True)
    flower(image, 67, 19, 9, 40, True)
    return image


def petal():
    image = Image.new("RGBA", (256, 256))
    material(image, "polygon", ((29, 46), (49, 25), (79, 24), (100, 46),
                                (95, 69), (77, 89), (55, 102), (40, 86), (33, 65)), PETAL, 75)
    stroke(ImageDraw.Draw(image), ((41, 52), (46, 37), (61, 31), (80, 31)), "#f6b6a7", 2)
    return image


def resource(theme, orb):
    image = PAINT["paint_resource"](theme, orb)
    origin = (632, 18) if orb else (72, 108)
    if orb:
        placements = ((716, 59, 11, -1.2), (760, 44 if theme == "hunter" else 45, 8, .2),
                      (803, 61, 10, -.25))
        # Leave the Hunter's original top stud visible.
        if theme == "hunter":
            placements = (placements[0], placements[2])
    else:
        placements = ((116, 178, 12, 1.15), (201, 178, 11, -.65))
    for index, (x, y, size, angle) in enumerate(placements):
        corsage(image, x - origin[0], y - origin[1], size, index + 70, angle)
    return image


def sprite(view, name, x, y, width, height=None, flip=False, angle=0, opacity=1, folder=DRAFT):
    with Image.open(folder / f"{name}.tga") as source:
        texture = source.convert("RGBA")
    if flip:
        texture = texture.transpose(Image.Transpose.ROTATE_180)
    if angle:
        texture = texture.rotate(angle, resample=Image.Resampling.BICUBIC)
    view.paint(texture, (x, y, width, height or width), opacity=opacity)


def surfaces(scale, overlap=False, time=.32, accents=DRAFT, backdrop=None):
    view = Preview((900, 494), scale)
    view.image.paste(backdrop if backdrop is not None else LUNAR["surfaces"](overlap, scale, chain=overlap))
    view.draw.rectangle(view.coords((20, 12, 410, 38)), fill="#1b1f25")
    view.text(25, 16, "Love is in the Air" + (" with Lunar Festival" if overlap else " · Rose garlands"))
    if overlap:
        sprite(view, "rose-garland", 205, 208, 308, 72, folder=accents)
        LOVE["sprite"](view, "sealed-letter", 272, 228, 39)
        LOVE["sprite"](view, "sealed-letter", 420, 230, 36, mirror=True)
    else:
        sprite(view, "rose-garland", 184, 39, 329, 71, folder=accents)
        sprite(view, "floral-corner", 31, 52, 48, folder=accents)
        sprite(view, "floral-corner", 461, 225, 58, flip=True, folder=accents)
        LOVE["sprite"](view, "sealed-letter", 268, 80, 35)
        LOVE["sprite"](view, "sealed-letter", 414, 80, 35, mirror=True)
        LOVE["sprite"](view, "wax-seal", 323, 80, 48)
        for index, (x, size) in enumerate(((40, 14), (179, 12), (189, 11), (351, 15),
                                          (468, 12), (493, 16), (505, 13))):
            progress = (time + index * .143) % 1
            y = 114 + progress * 148
            sway = 8 * math.sin(progress * math.tau + index)
            sprite(view, "rose-petal", x + sway, y, size, angle=index * 41 + progress * 170,
                   opacity=.70 * math.sin(math.pi * progress))

    for center in (632, 792):
        sprite(view, "minimap-crown", center - 80, 75, 160, folder=accents)

    if not overlap:
        for x, y, w, h, size in ((36, 318, 223, 150, 43), (282, 325, 241, 97, 30),
                                  (548, 317, 148, 106, 28), (721, 317, 149, 106, 28)):
            sprite(view, "floral-corner", x - 5, y - 5, size, folder=accents)
            sprite(view, "floral-corner", x + w - size + 5, y + h - size + 5, size, flip=True, folder=accents)
        sprite(view, "rose-garland", 141, 307, 116, 44, folder=accents)
    else:
        sprite(view, "rose-garland", 167, 426, 90, 38, folder=accents)
    LOVE["sprite"](view, "sealed-letter", 199, 422, 53)
    return view.image


def resources(scale, stock, overlap_base=None, accents=DRAFT):
    width, height = LOVE["WIDTH"] * scale, LOVE["HEIGHT"] * scale
    result = Image.new("RGB", (width, height * len(LOVE["THEMES"])))
    for row, theme in enumerate(LOVE["THEMES"]):
        left = width if overlap_base else 0
        base = (overlap_base or stock).crop((left, row * height, left + width, (row + 1) * height))
        view = Preview((LOVE["WIDTH"], LOVE["HEIGHT"]), scale)
        view.image.paste(base)
        if theme == "Legacy":
            sprite(view, "rose-garland", 347, 83, 174, 36, folder=accents)
            sprite(view, "floral-corner", 493, 146, 30, flip=True, folder=accents)
            areas = ((345, 82, 522, 112), (490, 143, 526, 179))
        else:
            key = "azerite" if theme == "AzeriteUI" else "hunter"
            sprite(view, f"{key}-crystal", 72, 108, 256, 128)
            sprite(view, f"{key}-orb", 632, 18, 256, 128)
            areas = ((91, 150, 230, 203), (688, 25, 832, 88))
        LOVE["check_differences"](base, view.image, areas, scale)
        result.paste(view.image, (0, row * height))
    return result


def require_clear(before, after, areas, scale):
    diff = ImageChops.difference(before.convert("RGB"), after.convert("RGB"))
    for box in areas:
        if diff.crop(tuple(n * scale for n in box)).getbbox():
            raise ValueError(f"Garland overlaps an original label or value in {box}")


def main():
    paintings = [("rose-garland", garland), ("minimap-crown", minimap_crown),
                 ("floral-corner", corner), ("rose-petal", petal)]
    for theme in ("azerite", "hunter"):
        for surface in ("crystal", "orb"):
            paintings.append((f"{theme}-{surface}",
                              lambda theme=theme, orb=surface == "orb": resource(theme, orb)))
    PAINT["export_pack"](DRAFT, paintings)
    REVIEW.mkdir(exist_ok=True)
    placements = LOVE["DRAFT"].parent / "LunarFestival/fitted-resources/placements.json"
    layout = json.loads(placements.read_text(encoding="utf-8"))
    for scale in (1, 2):
        stock = LUNAR["resources"](scale)
        larger, prior = surfaces(scale), LOVE["surfaces"](scale, True)
        base = LOVE["surfaces"](scale, False)
        require_clear(base, larger, ((87, 67, 155, 90), (63, 117, 153, 216),
                                    (210, 156, 280, 177), (627, 124, 641, 143),
                                    (787, 124, 801, 143)), scale)
        LOVE["compare"](prior, larger).save(REVIEW / f"surfaces-{scale}x.png")
        LOVE["compare"](LOVE["decorated_resources"](scale, stock), resources(scale, stock)).save(
            REVIEW / f"players-{scale}x.png")
        both = surfaces(scale, overlap=True)
        require_clear(LUNAR["surfaces"](True, scale, chain=True), both,
                      ((59, 419, 165, 436), (627, 124, 641, 143), (787, 124, 801, 143)), scale)
        lunar = LUNAR["resources"](scale, chain=True, fitted_layout=layout)
        player = resources(scale, stock, lunar)
        combined = Image.new("RGB", (both.width, both.height + player.height))
        combined.paste(both, (0, 0))
        combined.paste(player, (0, both.height))
        combined.save(REVIEW / f"overlap-{scale}x.png")
    base = LOVE["surfaces"](1, False)
    frames = []
    for step in range(48):
        frame = surfaces(1, time=step / 48)
        require_clear(base, frame, ((63, 117, 153, 216), (210, 156, 281, 177)), 1)
        frames.append(frame.crop((24, 41, 532, 286)).convert("RGB"))
    frames[0].save(REVIEW / "rose-petals.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    LUNAR["write_evidence"](REVIEW, DRAFT / "manifest.json", LOVE["DRAFT"] / "manifest.json")
    print("Rendered fuller rose-garland previews and a slow petal loop.")


if __name__ == "__main__":
    main()
