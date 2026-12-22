"""Fit the Love Festival wreaths and preview masked minimap petals."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
GARLAND = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalGarlandPreview.py"))
LOVE, LUNAR, PAINT = (GARLAND[name] for name in ("LOVE", "LUNAR", "PAINT"))
Preview = LOVE["Preview"]
DRAFT = LOVE["DRAFT"] / "wreath-variant"
REVIEW = DRAFT / "review"
ORIGINS = {"crystal": (72, 48), "orb": (632, 18)}
LOOP_SECONDS = 9.6


def vine(image, path, seed):
    draw = ImageDraw.Draw(image)
    GARLAND["stroke"](draw, path, "#252230", 5)
    GARLAND["stroke"](draw, path, "#66745a", 3)
    GARLAND["stroke"](draw, [(x, y - .65) for x, y in path], "#aaaf81", .8)
    distance = 0
    for (x, y), (nx, ny) in zip(path, path[1:]):
        step = math.hypot(nx - x, ny - y)
        distance += step
        if distance >= 12:
            seed += 1
            angle = math.atan2(ny - y, nx - x)
            for side in (-1, 1):
                GARLAND["leaves"](image, x, y, angle + side * (.55 + seed % 3 * .19),
                                  8 + (seed + side) % 4)
            distance = 0


def wreath(theme, surface):
    image = Image.new("RGBA", (512, 512))
    origin_x, origin_y = ORIGINS[surface]

    def at(x, y):
        return x - origin_x, y - origin_y

    if surface == "orb":
        radius = 70 if theme == "hunter" else 61

        def ring(degrees):
            angle = math.radians(degrees)
            return at(760 + radius * math.cos(angle), 104 + radius * math.sin(angle))

        # The Hunter's four metal clasps serve as visible mounting points.
        if theme == "hunter":
            for start in range(0, 360, 90):
                path = [ring(d) for d in range(start + 18, start + 74, 3)]
                vine(image, path, start)
        else:
            vine(image, [ring(d) for d in range(0, 361, 3)], 3)
        stations = ((25, 7), (48, 9), (67, 6), (113, 7), (136, 9), (158, 7),
                    (202, 7), (224, 10), (247, 7), (293, 8), (316, 10), (338, 7))
        for index, (degrees, size) in enumerate(stations):
            if theme == "hunter":
                degrees = {67: 60, 113: 120}.get(degrees, degrees)
            GARLAND["corsage"](image, *ring(degrees), size, index + 10, math.radians(degrees + 77))
    else:
        # An asymmetric loop follows the broad lower facets and the pointed
        # top, leaving the neighbouring health bar and the base emblem clear.
        route = ((143, 77), (150, 78), (164, 83), (177, 88), (183, 96), (190, 110),
                 (197, 126), (204, 148), (210, 165), (207, 179), (197, 192),
                 (182, 202), (163, 205), (143, 206), (127, 200), (114, 191),
                 (105, 179), (105, 169), (112, 149), (119, 128), (126, 109),
                 (133, 92), (143, 77))
        vine(image, [at(x, y) for x, y in route], 7)
        flowers = ((143, 77, 9, -.9), (176, 88, 8, .3), (188, 106, 6, .9),
                   (201, 140, 7, .9), (209, 166, 9, 1.8), (196, 191, 8, 2.3),
                   (176, 202, 6, 3.2), (143, 205, 7, 3.15), (117, 194, 8, 3.3),
                   (104, 170, 10, 4.2), (116, 135, 7, 4.7), (128, 106, 7, 5))
        for index, (x, y, size, angle) in enumerate(flowers):
            GARLAND["corsage"](image, *at(x, y), size, index + 40, angle)
    return image


def apply_wreath(view, name, surface, folder=DRAFT):
    x, y = ORIGINS[surface]
    with Image.open(folder / f"{name}-{surface}.tga") as source:
        view.paint(source.convert("RGBA"), (x, y, *source.size))


def resources(scale, stock, overlap_layout=None, crystal_folder=DRAFT,
              orb_folder=DRAFT, accents=None):
    width, height = LOVE["WIDTH"] * scale, LOVE["HEIGHT"] * scale
    result = Image.new("RGB", (width, height * len(LOVE["THEMES"])))
    options = {"accents": accents} if accents else {}
    garland_rows = GARLAND["resources"](scale, stock, **options)
    if overlap_layout:
        lunar_rows = LUNAR["resources"](scale, chain=True, fitted_layout=overlap_layout)
        overlap_garland = GARLAND["resources"](scale, stock, lunar_rows, **options)
    for row, theme in enumerate(LOVE["THEMES"]):
        top, bottom = row * height, (row + 1) * height
        if theme == "Legacy":
            base = overlap_garland if overlap_layout else garland_rows
            result.paste(base.crop((0, top, width, bottom)), (0, top))
            continue
        base = stock.crop((0, top, width, bottom))
        view = Preview((LOVE["WIDTH"], LOVE["HEIGHT"]), scale)
        view.image.paste(base)
        name = "azerite" if theme == "AzeriteUI" else "hunter"
        apply_wreath(view, name, "crystal", crystal_folder)
        apply_wreath(view, name, "orb", orb_folder)
        protected = [(224, 108, 623, 156), (735, 93, 786, 115)]
        if theme == "Hunter":
            protected += [(155, 217, 175, 233), (750, 158, 772, 174), (751, 32, 770, 46)]
        GARLAND["require_clear"](base, view.image, protected, scale)
        if overlap_layout:
            # Overlay Lunar's current inlays on the full wreath with the
            # approved mount offsets and the original transparent TGA.
            for surface, (x, y) in zip(("crystal", "orb"), overlap_layout[name]):
                path = LOVE["DRAFT"].parent / f"LunarFestival/fitted-resources/{name}-{surface}.tga"
                with Image.open(path) as source:
                    view.paint(source.convert("RGBA"), (x, y, *source.size))
        result.paste(view.image, (0, top))
    return result


def fall(age, index, center):
    """Finite top-to-bottom shower, following Winter Veil's drift and fade."""
    age -= index * .27
    duration = 4.5 + (index % 5) * .52
    if not 0 < age < duration:
        return None
    progress = age / duration
    lanes = (-47, 19, -12, 39, -33, 5, 47, -21, 28, -41, 12, 34)
    x = center + lanes[index] + (-1 if index % 3 == 0 else 1) * (8 + index % 4) * progress
    x += (3 + index % 5) * math.sin(math.pi * progress)
    y = 93 + 140 * progress
    fade = min(1, age / .45, (duration - age) / .64)
    return x, y, 11 + (index * 7) % 8, (index % 2 * 2 - 1) * 112 * progress, (.64 + .11 * (index % 3)) * fade


def minimap_petals(view, time, center, petal, circle):
    layer = Image.new("RGBA", view.image.size)
    for index in range(12):
        sample = fall(time, index, center)
        if sample:
            x, y, size, angle, opacity = sample
            view.paint(petal.rotate(angle, resample=Image.Resampling.BICUBIC),
                       (x - size / 2, y - size / 2, size, size), opacity=opacity, target=layer)
    x, y, w, h = view.coords((center - 58, 105, 116, 116))
    mask = Image.new("L", layer.size)
    mask.paste(circle.resize((w, h), Image.Resampling.LANCZOS), (x, y))
    # Keep the mock minimap's compass marker above the weather layer.
    ImageDraw.Draw(mask).rectangle(view.coords((center - 6, 124, center + 7, 138)), fill=0)
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    outside = ImageChops.multiply(layer.getchannel("A"), mask.point(lambda n: 0 if n else 255))
    if outside.getbbox():
        raise ValueError("A petal escaped the minimap mask")
    view.image.alpha_composite(layer)


def surfaces(scale, time, petal, circle, overlap=False, accents=None, backdrop=None):
    view = Preview((900, 494), scale)
    options = {"accents": accents} if accents else {}
    view.image.paste(GARLAND["surfaces"](scale, overlap=overlap, time=time / LOOP_SECONDS,
                                         backdrop=backdrop, **options))
    for center, delay in ((632, 0), (792, .55)):
        minimap_petals(view, (time + delay) % LOOP_SECONDS, center, petal, circle)
    return view.image


def main():
    PAINT["export_pack"](DRAFT, tuple(
        (f"{theme}-{surface}", lambda theme=theme, surface=surface: wreath(theme, surface))
        for theme in ("azerite", "hunter") for surface in ORIGINS))
    REVIEW.mkdir(exist_ok=True)
    with Image.open(GARLAND["DRAFT"] / "rose-petal.tga") as source:
        petal = source.convert("RGBA")
    with Image.open(ROOT / "Assets/minimap-mask-opaque.tga") as source:
        circle = source.convert("RGBA").getchannel("A")
    fitted = LOVE["DRAFT"].parent / "LunarFestival/fitted-resources/placements.json"
    overlap_layout = json.loads(fitted.read_text(encoding="utf-8"))
    for scale in (1, 2):
        stock = LUNAR["resources"](scale)
        before = GARLAND["resources"](scale, stock)
        after = resources(scale, stock)
        LOVE["compare"](before, after).save(REVIEW / f"wreaths-{scale}x.png")
        motion = surfaces(scale, 3.65, petal, circle)
        motion.save(REVIEW / f"petals-{scale}x.png")
        both = surfaces(scale, 3.65, petal, circle, overlap=True)
        players = resources(scale, stock, overlap_layout)
        combined = Image.new("RGB", (both.width, both.height + players.height))
        combined.paste(both, (0, 0))
        combined.paste(players, (0, both.height))
        combined.save(REVIEW / f"overlap-{scale}x.png")
    frames = [surfaces(1, step / 5, petal, circle).crop((22, 38, 885, 282)).convert("RGB")
              for step in range(round(LOOP_SECONDS * 5))]
    assert fall(0, 0, 632) is None and all(fall(9.4, i, 632) is None for i in range(12))
    frames[0].save(REVIEW / "petal-shower.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    LUNAR["write_evidence"](REVIEW, DRAFT / "manifest.json", GARLAND["DRAFT"] / "manifest.json")
    print("Rendered both wreath scales and the clipped minimap petal shower.")


if __name__ == "__main__":
    main()
