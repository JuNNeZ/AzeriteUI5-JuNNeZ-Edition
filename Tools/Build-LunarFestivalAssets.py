"""Paint and export the unwired Lunar Festival ornaments."""
import hashlib
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / "Assets_Draft/LunarFestival"
SIZE = 256
BRASS = ("#fff1c1", "#c89e59", "#66412a", "#ae7844")
JADE = ("#c8ebc7", "#7ebcaa", "#234a4d", "#60847a")
SILK = ("#899ad0", "#435783", "#171d36", "#35496a")
PAPER = ("#f0f3cb", "#b0d1ab", "#466d60", "#8db39c")
AMBER_PAPER = ("#fff2c0", "#f7bd61", "#a24a21", "#da7b33")
RED_PAPER = ("#ffdb98", "#ed854c", "#8d332b", "#c65c3e")
LINE = "#251e1d"
FITTED = DRAFT / "fitted-resources"
# The preview projects these intact paintings from a fixed 256 × 128 viewport.
RESOURCE_ORIGINS = {"azerite": ((76, 136), (640, 77)), "hunter": ((76, 136), (640, 77))}


def points(values):
    return tuple(round(value * 2) for pair in values for value in pair)


def shape(draw, kind, values, fill):
    coordinates = points(values)
    if kind == "polygon":
        draw.polygon(list(zip(coordinates[::2], coordinates[1::2])), fill=fill)
    else:
        draw.ellipse(coordinates, fill=fill)


def stroke(draw, values, color, width=1):
    coordinates = points(values)
    draw.line(coordinates, fill=color, width=round(width * 2), joint="curve")


def material(image, kind, values, colors, seed):
    """Shade an original outline with a soft directional highlight and grain."""
    mask = Image.new("L", image.size)
    shape(ImageDraw.Draw(mask), kind, values, 255)
    left, top, right, bottom = mask.getbbox()
    rng = random.Random(seed)
    palette = [tuple(bytes.fromhex(value[1:])) for value in colors]
    grain = Image.new("RGB", (right - left, bottom - top))
    pixels = []
    for y in range(top, bottom):
        for x in range(left, right):
            vertical = (y - top) / max(1, bottom - top - 1)
            horizontal = (x - left) / max(1, right - left - 1)
            shade = min(3, max(0, 3 * vertical + .52 * (horizontal - .48)))
            index = min(int(shade), 2)
            fraction = shade - index
            noise = rng.uniform(-5, 5)
            pixels.append(tuple(round(max(0, min(255, a + (b - a) * fraction + noise)))
                                for a, b in zip(palette[index], palette[index + 1])))
    grain.putdata(pixels)
    image.paste(grain, (left, top), mask.crop((left, top, right, bottom)))


def paint_medallion():
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    rim = ((64, 13), (95, 23), (111, 43), (115, 77), (102, 101), (83, 113),
           (64, 118), (42, 113), (22, 99), (13, 75), (16, 45), (34, 23))
    shape(draw, "polygon", rim, LINE)
    material(image, "polygon", ((64, 17), (93, 26), (108, 46), (111, 77), (99, 99),
                                (80, 110), (64, 114), (43, 109), (25, 97),
                                (17, 74), (20, 46), (36, 27)), BRASS, 12)
    shape(draw, "ellipse", ((25, 29), (103, 106)), "#4b352d")
    material(image, "ellipse", ((29, 31), (99, 101)), SILK, 17)
    material(image, "ellipse", ((38, 40), (90, 92)), JADE, 18)
    # The beveled recess leaves the broad jade crescent legible at 24 px.
    material(image, "ellipse", ((58, 38), (91, 73)), SILK, 19)
    draw.arc((76, 80, 180, 184), 65, 242, fill="#d5ecd5", width=3)
    shape(draw, "polygon", ((76, 47), (79, 53), (85, 56), (79, 59),
                            (76, 65), (73, 59), (67, 56), (73, 53)), "#e7d6a5")
    for angle in range(0, 360, 45):
        theta = math.radians(angle)
        x, y = 64 + 43 * math.sin(theta), 67 - 43 * math.cos(theta)
        shape(draw, "ellipse", ((x - 2, y - 2), (x + 2, y + 2)), "#f0d195")
    stroke(draw, ((19, 51), (36, 29), (63, 20), (89, 28)), "#f5d399", 1.5)
    return image


def paint_lantern(paper=PAPER):
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    stroke(draw, ((64, 12), (57, 15), (55, 23), (64, 28), (73, 23), (71, 15), (64, 12)),
           LINE, 5)
    stroke(draw, ((64, 12), (57, 16), (56, 22), (64, 26), (72, 22), (71, 16), (64, 12)),
           "#ba8e53", 2)
    body = ((47, 33), (81, 33), (96, 46), (99, 66), (94, 84), (78, 93),
            (50, 93), (34, 84), (29, 66), (32, 46))
    shape(draw, "polygon", body, LINE)
    material(image, "polygon", ((48, 36), (80, 36), (93, 48), (95, 66), (90, 82),
                                (77, 89), (51, 89), (37, 82), (33, 66), (36, 48)), paper, 28)
    for rib in (((51, 36), (45, 50), (41, 65), (45, 79), (53, 90)),
                ((77, 36), (84, 50), (87, 65), (84, 79), (76, 90))):
        stroke(draw, rib, "#4a5d50", 2)
        stroke(draw, [(x + 1.5, y) for x, y in rib], "#e5d79d", .9)
    shape(draw, "polygon", ((46, 40), (41, 32), (50, 26), (78, 26), (87, 32), (82, 40)), LINE)
    material(image, "polygon", ((46, 36), (44, 32), (51, 28), (77, 28), (84, 32),
                                (81, 36)), BRASS, 32)
    shape(draw, "polygon", ((47, 86), (81, 86), (85, 93), (75, 98), (53, 98), (43, 93)), LINE)
    material(image, "polygon", ((49, 88), (79, 88), (81, 93), (74, 95), (54, 95),
                                (47, 93)), BRASS, 38)
    material(image, "polygon", ((60, 96), (69, 96), (74, 114), (64, 119), (55, 114)), SILK, 39)
    stroke(draw, ((64, 100), (62, 115)), "#9a98b4", 1.4)
    shape(draw, "polygon", ((62, 52), (66, 59), (73, 62), (66, 66), (62, 73),
                            (59, 66), (52, 62), (59, 59)), "#fff4c9")
    return image


def paint_chain():
    """Linked brass catenary. The five hanger points match the preview slots."""
    image = Image.new("RGBA", (512, 128))
    draw = ImageDraw.Draw(image)
    span = 232
    for index in range(25):
        x = 12 + span * index / 24
        t = index / 24
        y = 8 + 4 * 19 * t * (1 - t)
        if index % 2:
            stroke(draw, ((x - 5, y - .5), (x + 5, y + .5)), "#382517", 3.2)
            stroke(draw, ((x - 5, y - 1), (x + 5, y)), "#bb8b4d", 1.4)
        else:
            box = points(((x - 6, y - 3.5), (x + 6, y + 3.5)))
            draw.ellipse(box, outline="#35231a", width=5)
            draw.ellipse(box, outline="#b4854c", width=2)
            draw.arc(box, 195, 335, fill="#f3cf92", width=2)
    for x in (12, 244):
        shape(draw, "ellipse", ((x - 4, 4), (x + 4, 12)), LINE)
        shape(draw, "ellipse", ((x - 2.5, 5), (x + 2.5, 10)), "#e5bd7c")
    return image


def paint_glow():
    mask = Image.new("L", (SIZE, SIZE))
    shape(ImageDraw.Draw(mask), "ellipse", ((43, 48), (84, 78)), 172)
    glow = Image.new("RGBA", mask.size, "#ffebaa")
    glow.putalpha(mask.filter(ImageFilter.GaussianBlur(10)))
    return glow


def paint_silk_corner():
    image = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(image)
    band = ((11, 12), (35, 10), (65, 15), (91, 13), (115, 10), (108, 24),
            (86, 28), (53, 24), (28, 29), (25, 51), (27, 80), (20, 109),
            (10, 112), (13, 85), (12, 57), (8, 29))
    shape(draw, "polygon", band, LINE)
    material(image, "polygon", ((12, 14), (35, 12), (65, 17), (91, 15), (111, 13),
                                (106, 22), (86, 26), (53, 22), (26, 27), (23, 51),
                                (25, 80), (18, 107), (13, 109), (15, 85), (14, 57),
                                (10, 29)), SILK, 52)
    stroke(draw, ((14, 29), (18, 54), (20, 82), (16, 104)), "#a8aed0", 1.6)
    stroke(draw, ((33, 17), (61, 20), (86, 20), (106, 16)), "#a8aed0", 1.4)
    knot = ((11, 13), (21, 6), (34, 15), (35, 26), (27, 36), (13, 34), (7, 23))
    shape(draw, "polygon", knot, LINE)
    material(image, "polygon", ((12, 15), (21, 9), (32, 16), (33, 26),
                                (27, 33), (14, 31), (9, 23)), BRASS, 58)
    material(image, "polygon", ((21, 13), (29, 21), (22, 29), (14, 21)), JADE, 59)
    stroke(draw, ((28, 29), (35, 32), (41, 42)), "#bf9a62", 2)
    return image


def paint_fitted_resource(theme, orb):
    """Paint the paper inlays and contact light around the casing's contours."""
    origin_x, origin_y = RESOURCE_ORIGINS[theme][int(orb)]
    image = Image.new("RGBA", (512, 256))
    reflection = Image.new("RGBA", image.size)
    colors = (RED_PAPER, AMBER_PAPER, PAPER)

    def local(point):
        x, y = point
        return x - origin_x, y - origin_y

    def plate(path):
        local_path = tuple(map(local, path))
        draw = ImageDraw.Draw(image)
        stroke(draw, local_path, "#181414", 6)
        stroke(draw, local_path, "#684831", 3.8)
        stroke(draw, [(x, y - 1) for x, y in local_path], "#c49658", 1.4)
        for endpoint in local_path[0], local_path[-1]:
            x, y = endpoint
            shape(draw, "ellipse", ((x - 2.8, y - 2.8), (x + 2.8, y + 2.8)), LINE)
            shape(draw, "ellipse", ((x - 1.6, y - 1.9), (x + 1.6, y + 1.3)), "#d8b27b")

    def inlay(point, color, light_at, seed):
        x, y = local(point)
        rx, ry = local(light_at)
        lamp = ((x - 2, y - 4.6), (x + 2, y - 4.6), (x + 5.2, y - 1.5),
                (x + 4.5, y + 2.8), (x + 1.7, y + 4.4), (x - 1.7, y + 4.4),
                (x - 4.5, y + 2.8), (x - 5.2, y - 1.5))
        draw = ImageDraw.Draw(image)
        shape(draw, "polygon", lamp, "#221925")
        material(image, "polygon", tuple((x + .77 * (px - x), y + .77 * (py - y))
                                         for px, py in lamp), color, seed)
        stroke(draw, ((x - 2, y - 3.8), (x + 2, y - 3.8)), "#f9d79a", .9)
        shape(draw, "polygon", ((x, y - 2.2), (x + 1.35, y), (x, y + 2),
                                (x - 1.35, y)), "#fff1bd")
        tint = tuple(bytes.fromhex(color[1][1:]))
        shape(ImageDraw.Draw(reflection), "ellipse", ((rx - 9, ry - 4), (rx + 9, ry + 4)),
              (*tint, 67))

    if orb:
        radius = 66 if theme == "hunter" else 61

        def ring(angle, inset=0):
            angle = math.radians(angle)
            return (760 + (radius - inset) * math.cos(angle),
                    103 + (radius - inset) * math.sin(angle))

        # Two arcs leave the original six o'clock fitting and class studs visible.
        for start, lamps in ((26, (34, 49, 64)), (111, (120, 135, 150))):
            plate([ring(degrees) for degrees in range(start, start + 46, 3)])
            for index, degrees in enumerate(lamps):
                color_index = index if start == 26 else 2 - index
                inlay(ring(degrees), colors[color_index], ring(degrees, 18), degrees)
    else:
        if theme == "hunter":
            left = ((108, 205), (117, 207), (126, 215), (139, 218), (146, 216))
            right = ((182, 217), (188, 218), (202, 213), (213, 203), (224, 206))
            lamps = ((119, 210), (135, 217), (188, 217), (206, 210))
        else:
            left = ((106, 198), (112, 207), (124, 219), (143, 222), (154, 222))
            right = ((175, 222), (193, 221), (209, 218), (221, 207), (225, 197))
            lamps = ((115, 210), (136, 222), (189, 221), (212, 215))
        plate(left)
        plate(right)
        for index, point in enumerate(lamps):
            x, y = point
            inside_x = 160 + (x - 160) * .68
            inlay(point, colors[(0, 1, 2, 0)[index]], (inside_x, y - 22), index + 70)
        # A small central jade clutch replaces the loose medallion.
        if theme == "azerite":
            inlay((164, 221), PAPER, (164, 199), 76)
            plate(((153, 222), (155, 222)))
            plate(((173, 222), (175, 222)))
    reflection = reflection.filter(ImageFilter.GaussianBlur(6))
    reflection.alpha_composite(image)
    return reflection


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def export_pack(folder, paintings):
    sources = folder / "sources"
    sources.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for name, paint in paintings:
        source = sources / f"{name}.png"
        export = folder / f"{name}.tga"
        paint().save(source)
        with Image.open(source) as painting:
            size = tuple(extent // 2 for extent in painting.size)
            expected = painting.resize(size, Image.Resampling.LANCZOS)
        expected.save(export)
        with Image.open(export) as saved:
            reopened = saved.convert("RGBA")
            bounds = reopened.getchannel("A").getbbox()
            if (reopened.tobytes() != expected.tobytes() or not bounds or min(bounds[:2]) <= 0
                    or bounds[2] >= size[0] or bounds[3] >= size[1]):
                raise ValueError(f"{name}: source replay or transparent padding failed")
        manifest[name] = {
            "source": source.relative_to(folder).as_posix(), "sourceSha256": sha256(source),
            "export": export.name, "exportSha256": sha256(export), "alphaBounds": bounds, "size": size,
        }
    (folder / "manifest.json").write_text(json.dumps({
        "status": "unwired draft",
        "transform": "whole RGBA painting at 1/2 scale, Lanczos", "sprites": manifest,
    }, indent=2) + "\n", encoding="utf-8")
    print(f"Verified exact source-to-TGA replay for {len(manifest)} sprites in {folder.name}.")


def main():
    export_pack(DRAFT, (("medallion", paint_medallion), ("lantern", paint_lantern),
                       ("lantern-glow", paint_glow), ("silk-corner", paint_silk_corner)))
    export_pack(DRAFT / "chain-variant", (
        ("brass-chain", paint_chain),
        ("lantern-amber", lambda: paint_lantern(AMBER_PAPER)),
        ("lantern-red", lambda: paint_lantern(RED_PAPER)),
    ))
    export_pack(FITTED, tuple((f"{theme}-{surface}",
                               lambda theme=theme, orb=surface == "orb": paint_fitted_resource(theme, orb))
                              for theme in RESOURCE_ORIGINS for surface in ("crystal", "orb")))
    (FITTED / "placements.json").write_text(json.dumps(RESOURCE_ORIGINS, indent=2) + "\n",
                                             encoding="utf-8")


if __name__ == "__main__":
    main()
