"""Build and check the Personal Resource Display atlas and its matched fills."""

import argparse
import re
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Assets"
OUTPUT = ASSETS / "PersonalResourceDisplay"
PREVIEWS = ROOT / "Docs" / "Research_Assets" / "PersonalResourceDisplay"
SOURCE = ROOT / "Components" / "UnitFrames" / "PersonalResourceDisplay.lua"
BILINEAR = Image.Resampling.BILINEAR

# These are material colors, not resource colors. The client tints the fills.
METAL = {
    "nameplate": (100, 103, 106),
    "crystal": (103, 111, 130),
    "split": (104, 104, 108),
    "focus": (122, 126, 137),
    "power": (92, 96, 114),
    "crystalPower": (53, 55, 66),
}
ORNAMENTS = ("wing", "crystal", "splitEnd", "splitCenter", "stud", "bridge")

# Opaque swatches of the existing Azerite textures, inside their original
# contours. Copy the full material across the width, not just a color ramp.
FILL_MATERIALS = {
    "nameplate-fill": ("nameplate_bar", (31, 21, 225, 43), (256, 32)),
    "health-fill": ("hp_lowmid_bar", (61, 1, 451, 53), (512, 64)),
    "power-fill": ("power-bar-front", (123, 5, 901, 99), (1024, 128)),
    "tracked-fill": ("cast_bar", (31, 3, 225, 30), (256, 32)),
}


def read_layout():
    source = SOURCE.read_text(encoding="utf-8")
    size, tile_height = map(int, re.search(
        r"local atlasSize, tileHeight = (\d+), (\d+)", source
    ).groups())
    aperture = tuple(map(int, re.search(
        r"local aperture = \{ (\d+), (\d+), (\d+), (\d+) \}", source
    ).groups()))
    lip_columns = tuple(map(int, re.search(
        r"local lipColumns = \{ (\d+), (\d+) \}", source
    ).groups()))
    rails = {}
    for key, definition in re.findall(
        r"^\s*(\w+) = \{ (row = [^}]+) \}", source, re.MULTILINE
    ):
        fields = dict(re.findall(r'(\w+) = (\d+|"[a-z-]+")', definition))
        rails[key] = {field: int(value) if value.isdecimal() else value.strip('"')
                      for field, value in fields.items()}
    assert rails.keys() == METAL.keys(), "Every rail needs a painted material."
    assert len({rail["row"] for rail in rails.values()}) == len(rails)
    style_table = re.search(r"local styles = \{\n(.*?)\n\}", source, re.DOTALL).group(1)
    styles = {key: {field: float(value) for field, value in re.findall(r"(\w+) = ([.\d]+)", values)}
              for key, values in re.findall(r"(\w+) = \{([^}]+)\}", style_table)}
    cells = re.search(r"local ornamentCells = \{([^}]+)\}", source).group(1)
    assert tuple(re.findall(r"(\w+) = \d+", cells)) == ORNAMENTS
    assert tuple(map(int, re.findall(r"= (\d+)", cells))) == tuple(range(len(ORNAMENTS)))
    split_gap = int(re.search(r"local splitGap = (\d+)", source).group(1))
    terminal_table = re.search(r"local terminalSizes = \{\n(.*?)\n\}", source, re.DOTALL).group(1)
    terminals = {key: (int(width), int(top), int(bottom))
                 for key, width, top, bottom in re.findall(
                     r"(\w+) = \{ (\d+), (\d+), (\d+) \}", terminal_table)}
    return size, tile_height, aperture, lip_columns, rails, styles, split_gap, terminals


def color(material, shade, alpha=255):
    return tuple(min(255, round(channel * shade)) for channel in material) + (alpha,)


def lip_alpha(width, height, y, x):
    # Subpixel coverage of the chamfer; the shallow throat stays open
    # all the way to the end of the bar. The right end mirrors this cut.
    covered = 0
    for j in range(4):
        ty = (y + (j + .5) / 4) / height
        edge = width * max(0, (abs(1 - 2 * ty) - .36) / .64)
        for i in range(4):
            covered += x + (i + .5) / 4 < edge
    return round(covered * 255 / 16)


def paint_lip(width, height, material):
    lip = Image.new("RGBA", (width, height))
    for y in range(height):
        for x in range(width):
            phase = y / (height - 1)
            shade = (.80 - .35 * phase) + .22 * (x / width)
            lip.putpixel((x, y), color(material, shade, lip_alpha(width, height, y, x)))
    return lip


def paint_rail(size, tile_height, aperture, rail, key):
    left, top, right, bottom = aperture
    x0, x1 = left - 2 * rail["left"], right + 2 * rail["right"] - 1
    y0, y1 = top - 2 * rail["top"], bottom + 2 * rail["bottom"] - 1
    middle = (top + bottom) // 2
    # Nominal outer chamfers lie outside the native fill rectangle.
    shoulder = min(9, left - x0)
    upper_y = y0
    upper = [(x0 + shoulder, upper_y), (x1 - shoulder, upper_y)]
    lower = [(x0 + shoulder, y1), (x1 - shoulder, y1)]
    outer = [(x0, middle), *upper, (x1, middle), *reversed(lower)]
    material = METAL[key]
    rail_image = Image.new("RGBA", (size, tile_height))
    draw = ImageDraw.Draw(rail_image)
    draw.polygon(outer, fill=color(material, .24))
    draw.line(outer + [outer[0]], fill=color(material, .15), width=2)
    draw.polygon([(x0 + 1, middle), *upper, (x1 - 1, middle),
                  (right, top + 1), (left, top + 1)], fill=color(material, .53))
    draw.polygon([(x0 + 1, middle), (left, bottom - 1), (right, bottom - 1),
                  (x1 - 1, middle), *reversed(lower)], fill=color(material, .34))
    draw.line(upper, fill=color(material, 1.26), width=2)
    draw.line(lower, fill=color(material, .55), width=1)
    draw.line([(left - 2, top - 1), (right + 1, top - 1)], fill=color(material, .79))
    draw.line([(left - 2, bottom), (right + 1, bottom)], fill=color(material, .66))
    for x in (116, 218, 321, 395):
        if key in ("nameplate", "crystal", "focus"):
            draw.line([(x - 4, upper_y + 1), (x + 1, top - 2)], fill=color(material, .37), width=1)
            draw.line([(x - 3, upper_y + 1), (x + 2, top - 2)], fill=color(material, .87), width=1)
    for i, x in enumerate(range(left+7, right-7, 7)):
        if key == "crystalPower":
            break
        # Broken highlights on the rails, away from the aperture and tile seams.
        glint = min(1.38, 1.15 + ((i*11) % 17 - 8) * .029)
        draw.line([(x, upper_y), (x+4, upper_y)], fill=color(material, glint))
        if i % 4 == 1 and upper_y + 3 < top - 1:
            draw.line([(x, upper_y+3), (x+3, upper_y+2)], fill=color(material, .69))

    # Paint the recess as a rectangle. Its two foreground lips form the opening
    # against the same coordinates used by the fill and native predictions.
    for y in range(top, bottom):
        depth = (y - top) / (bottom - top - 1)
        # Close the recess laterally with solid steel. The foreground
        # chamfer uses the same tone at the mounting edge.
        for x in (*range(x0, left), *range(right, x1+1)):
            if rail_image.getpixel((x, y))[3]:
                inner = left - 1 - x if x < left else x - right
                shade = .80 - .35 * depth - min(.26, inner * .035)
                rail_image.putpixel((x, y), color(material, shade))
        for x in range(left, right):
            grain = ((x * 41 + y * 23 + x * y * 5) % 17 - 8) / 260
            shade = .16 + .10 * (1 - depth) + grain
            rail_image.putpixel((x, y), color(material, shade))
    return rail_image


def add_atlas_piece(atlas, piece, x, y):
    """Pad the sampled tile by one pixel to keep bilinear sampling in its own art."""
    w, h = piece.size
    # Nearest-neighbor padding extends the edge texels, not the sampled UV box.
    padded = Image.new("RGBA", (w + 2, h + 2))
    padded.paste(piece, (1, 1))
    padded.paste(piece.crop((0, 0, w, 1)), (1, 0))
    padded.paste(piece.crop((0, h - 1, w, h)), (1, h + 1))
    padded.paste(piece.crop((0, 0, 1, h)), (0, 1))
    padded.paste(piece.crop((w - 1, 0, w, h)), (w + 1, 1))
    for dx, sx in ((0, 0), (w + 1, w - 1)):
        for dy, sy in ((0, 0), (h + 1, h - 1)):
            padded.putpixel((dx, dy), piece.getpixel((sx, sy)))
    atlas.paste(padded, (x - 1, y - 1))


def make_fill(material, box, size):
    with Image.open(ASSETS / (material + ".tga")) as source:
        swatch = source.convert("RGBA").crop(box)
    assert swatch.getchannel("A").getextrema() == (255, 255), f"{material}: swatch crosses the old contour"
    return swatch.resize(size, BILINEAR)


def paint_ornaments():
    atlas = Image.new("RGBA", (512, 64))
    gold = (204, 160, 107)
    light = (239, 210, 162)
    ochre = (126, 84, 48)
    bronze = (82, 50, 32)
    dark = (38, 27, 24)
    for cell, key in enumerate(ORNAMENTS):
        tile = Image.new("RGBA", (192, 192))
        draw = ImageDraw.Draw(tile)

        def polygon(rgb, *points):
            draw.polygon([(x*3, y*3) for x, y in points], fill=rgb)

        def line(rgb, *points, thickness=1):
            draw.line([(x*3, y*3) for x, y in points], fill=rgb, width=thickness*2)

        if key == "wing":
            polygon((25, 25, 29), (1, 31), (25, 24), (61, 8), (63, 10), (63, 55), (60, 55), (26, 40))
            polygon((86, 79, 76), (2, 31), (25, 25), (61, 9), (61, 17), (38, 28))
            polygon((43, 42, 48), (3, 32), (41, 28), (62, 16), (62, 28), (44, 35))
            polygon((45, 37, 35), (4, 33), (44, 35), (63, 46), (61, 54), (32, 40))
            line((170, 150, 128), (2, 31), (25, 26), (60, 11))
            line((79, 72, 68), (16, 35), (36, 40), (60, 52))
            polygon((73, 70, 72), (55, 11), (63.8, 3), (63.8, 61), (55, 53), (59, 33))
            line((165, 153, 138), (56, 12), (63, 5))
        elif key == "crystal":
            polygon(dark, (1, 9), (15, 13), (25, 1), (62, 32), (25, 62), (15, 49), (1, 55), (8, 41), (8, 21))
            polygon(gold, (1, 10), (16, 14), (26, 2), (61, 32), (36, 24), (27, 12), (14, 23))
            polygon(ochre, (2, 54), (14, 43), (28, 51), (61, 32), (26, 61), (16, 49))
            polygon((49, 28, 91), (9, 32), (27, 12), (56, 32), (27, 52))
            polygon((118, 79, 201), (9, 32), (27, 12), (30, 32))
            polygon((140, 92, 238), (27, 12), (56, 32), (30, 32))
            polygon((84, 48, 156), (30, 32), (56, 32), (27, 52))
            polygon((59, 34, 111), (9, 32), (30, 32), (27, 52))
            line((195, 164, 252), (10, 32), (27, 13), (53, 31))
            line(light, (16, 14), (26, 3), (56, 28))
            line(bronze, (4, 53), (15, 46), (25, 59), (51, 40))
            polygon((106, 79, 57), (0, 3), (8, 9), (12, 21), (11, 42), (8, 51), (0, 61))
            polygon(gold, (0, 3), (9, 10), (10, 22), (0, 19))
            polygon(ochre, (0, 46), (10, 41), (8, 52), (0, 61))
            line(light, (0, 4), (7, 9), (9, 16))
        elif key == "splitEnd":
            polygon(dark, (1, 33), (46, 2), (62, 10), (53, 20), (35, 34), (53, 47), (62, 54), (45, 62))
            polygon(gold, (1, 33), (45, 3), (61, 10), (36, 23), (27, 34))
            polygon(ochre, (1, 33), (27, 34), (37, 43), (61, 54), (45, 61))
            polygon(bronze, (26, 34), (36, 24), (60, 11), (54, 22), (39, 34), (55, 45), (60, 53), (36, 42))
            line(light, (3, 32), (45, 5), (59, 10))
            line(gold, (20, 42), (44, 59), (58, 54))
            polygon((126, 91, 60), (49, 9), (63.8, 3), (63.8, 61), (49, 54), (53, 33))
            line(light, (50, 9), (63, 3))
            line(ochre, (50, 54), (63, 60))
        elif key == "splitCenter":
            polygon(dark, (32, 1), (59, 20), (45, 31), (59, 44), (32, 63), (5, 44), (19, 32), (5, 20))
            polygon(gold, (32, 2), (32, 28), (7, 20))
            polygon(ochre, (32, 2), (57, 20), (32, 28))
            polygon(bronze, (7, 20), (32, 28), (32, 42), (21, 32))
            polygon((164, 109, 63), (32, 28), (57, 20), (43, 31), (32, 42))
            polygon(ochre, (32, 32), (32, 62), (7, 44))
            polygon(bronze, (32, 32), (57, 44), (32, 62))
            line(light, (8, 20), (32, 3), (32, 28))
            line(gold, (7, 44), (32, 34), (54, 44))
        elif key == "stud":
            polygon(dark, (31, 1), (60, 35), (31, 62), (3, 35))
            polygon(gold, (31, 3), (31, 36), (4, 35))
            polygon(ochre, (31, 3), (58, 35), (31, 36))
            polygon((114, 75, 43), (4, 35), (31, 36), (31, 61))
            polygon(bronze, (31, 36), (58, 35), (31, 61))
            line(light, (6, 34), (31, 3), (31, 34))
        else:
            for y in range(64):
                shade = .82 - .48 * y / 63
                polygon(color((109, 101, 100), shade), (0, y), (64, y), (64, y+1), (0, y+1))
            line((171, 148, 119), (0, 2), (63, 2))
            line((97, 77, 59), (0, 60), (63, 60))
        if key in ("wing", "crystal", "splitEnd"):
            # The machined mounting face has a flat contact edge. Keep it
            # solid through the whole height of the adjoining fill.
            mount = {
                "wing": (100, 96, 95), "crystal": (165, 126, 91),
                "splitEnd": (163, 120, 78)
            }[key]
            sx, ex = (0, 3) if key == "crystal" else (61, 64)
            for y in range(3, 61):
                shade = .91 - .40 * (y - 3) / 57
                polygon(color(mount, shade), (sx, y), (ex, y), (ex, y+1), (sx, y+1))
        add_atlas_piece(atlas, tile.resize((62, 62), Image.Resampling.BOX), cell*64+1, 1)
    return atlas


def build(layout):
    size, tile_height, aperture, lip_columns, rails, _, _, _ = layout
    left, top, right, bottom = aperture
    atlas = Image.new("RGBA", (size, size))
    for key, rail in rails.items():
        y = rail["row"] * tile_height
        image = paint_rail(size, tile_height, aperture, rail, key)
        atlas.paste(image, (0, y))
        lip = paint_lip(rail["lip"] * 2, bottom - top, METAL[key])
        add_atlas_piece(atlas, lip, lip_columns[0], y + top)
        add_atlas_piece(atlas, lip.transpose(Image.Transpose.FLIP_LEFT_RIGHT),
                        lip_columns[1], y + top)
        assert lip_columns[1] + lip.width < left - 2 * rail["left"]
        assert right + 2 * rail["right"] <= size and y + bottom < size

    fills = {name: make_fill(*material) for name, material in FILL_MATERIALS.items()}
    assert {rail["fill"] for rail in rails.values()} == fills.keys()
    return {"rails": atlas, "ornaments": paint_ornaments(), **fills}


def sample_alpha(image, box, size, clamp):
    """Sample pixel centers with a two-texel bilinear filter and exact weights."""
    left, top, right, bottom = box
    width, height = size
    dx, dy = 2 * width, 2 * height
    divisor = dx * dy
    pixels = image.load()
    result = []
    for y in range(height):
        iy, fy = divmod((2*y + 1) * (bottom - top) - height, dy)
        y0, y1 = top + iy, top + iy + 1
        if clamp:
            y0, y1 = max(top, y0), min(bottom - 1, y1)
        for x in range(width):
            ix, fx = divmod((2*x + 1) * (right - left) - width, dx)
            x0, x1 = left + ix, left + ix + 1
            if clamp:
                x0, x1 = max(left, x0), min(right - 1, x1)
            first = (dx-fx) * pixels[x0, y0] + fx * pixels[x1, y0]
            second = (dx-fx) * pixels[x0, y1] + fx * pixels[x1, y1]
            result.append(((dy-fy)*first + fy*second + divisor//2) // divisor)
    sample = Image.new("L", size)
    sample.putdata(result)
    return sample


def check_fit(layout, assets):
    _, tile_height, aperture, lip_columns, rails, styles, split_gap, _ = layout
    left, top, right, bottom = aperture
    atlas_alpha = assets["rails"].getchannel("A")
    tests = 0
    for key, rail in rails.items():
        row = rail["row"] * tile_height
        center = atlas_alpha.crop((left, row + top, right, row + bottom))
        assert center.getextrema() == (255, 255), f"{key}: exposed pixels behind fill"
        for x in (left - 1, right):
            seal = assets["rails"].crop((x, row + top, x + 1, row + bottom))
            assert seal.getchannel("A").getextrema() == (255, 255), f"{key}: open rail shoulder"
            assert seal.getchannel("R").getextrema()[0] > round(METAL[key][0] * .33), f"{key}: empty channel beyond fill"
        fill = assets[rail["fill"]].getchannel("A")
        assert fill.getextrema() == (255, 255), f"{key}: transparent pixels in full fill"
        w, h = rail["lip"] * 2, bottom - top
        expected = Image.new("L", (w, h))
        expected.putdata([lip_alpha(w, h, y, x) for y in range(h) for x in range(w)])
        lip_boxes = [(x, row + top, x + w, row + bottom) for x in lip_columns]
        for side, box in enumerate(lip_boxes):
            source = atlas_alpha.crop(box)
            if side:
                source = source.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            assert source.tobytes() == expected.tobytes(), f"{key}: slide of the painted end"
        samples = {}
        for width in range(100, 301, 20):
            style = styles.get(key, {})
            main_width = width * style.get("widthScale", 1)
            widths = ((width - split_gap) / 2, main_width) if key == "split" else (main_width,)
            for bar_width in widths:
                for height in range(10, 31):
                    for scale in (1, 2):
                        dw, dh = round(bar_width * scale), round(height * scale)
                        if key in ("power", "crystalPower"):
                            sources = ("crystal",) if key == "crystalPower" else ("nameplate", "focus")
                            sizes = {dh, *(round(max(4, height * styles[name]["powerScale"]) * scale)
                                           for name in sources)}
                        else:
                            sizes = {dh, round(height * style.get("healthScale", 1) * scale)}
                        for render_height in sizes:
                            solid = fill.resize((dw, render_height), BILINEAR)
                            swatch = (rail["lip"] * scale, render_height)
                            if swatch not in samples:
                                cut = sample_alpha(expected, (0, 0, w, h), swatch, clamp=True)
                                left_cut = ImageChops.invert(cut)
                                right_cut = left_cut.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                                sampled_lips = [ImageChops.invert(sample_alpha(atlas_alpha, box, swatch, clamp=False))
                                                for box in lip_boxes]
                                samples[swatch] = (left_cut, right_cut, sampled_lips)
                            left_opening, right_opening, sampled_lips = samples[swatch]
                            opening = Image.new("L", (dw, render_height), 255)
                            opening.paste(left_opening, (0, 0))
                            opening.paste(right_opening, (dw - swatch[0], 0))
                            painted_opening = Image.new("L", opening.size, 255)
                            for lip, x in zip(sampled_lips, (0, dw - swatch[0])):
                                painted_opening.paste(lip, (x, 0))
                            visible_fill = ImageChops.multiply(solid, painted_opening)
                            assert ImageChops.difference(visible_fill, opening).getbbox() is None, (
                                key, dw, render_height, "full fill does not cover the designed opening exactly")
                            throat = visible_fill.crop((0, render_height//2, dw, render_height//2+1))
                            assert throat.getextrema() == (255, 255), f"{key}: full fill falls short at a terminal"
                            tests += 1
    return tests


def check_terminal_joins(layout, assets):
    *_, split_gap, terminals = layout
    alpha = assets["ornaments"].getchannel("A")
    tests = 0
    for key, (width, top, bottom) in terminals.items():
        slot = ORNAMENTS.index(key) * 64
        box = (slot+1, 1, slot+63, 63)
        for height in range(6, 31):
            for scale in (1, 2):
                w, h = width*scale, (top+height+bottom)*scale
                end = sample_alpha(alpha, box, (w, h), clamp=False)
                x = 0 if key == "crystal" else w-1
                seam = end.crop((x, top*scale, x+1, (top+height)*scale))
                assert seam.getextrema() == (255, 255), (key, height, scale, "open terminal join")
                tests += 1
    slot = ORNAMENTS.index("bridge") * 64
    bridge_box = (slot+1, 1, slot+63, 63)
    for height in range(6, 31):
        for scale in (1, 2):
            bridge = sample_alpha(alpha, bridge_box, (split_gap*scale, (height+6)*scale), clamp=False)
            assert bridge.getextrema() == (255, 255), "open seam at the Split Rail bridge"
            tests += 1
    return tests


def render_previews(layout, assets):
    _, tile_height, aperture, lip_columns, rails, styles, split_gap, terminals = layout
    left, top, right, bottom = aperture
    labels = {"nameplate": "Azerite Nameplate", "crystal": "Crystal Rail",
              "split": "Split Rail", "focus": "Combat Focus"}
    view_height = 65 + len(labels) * 109
    green, blue = (.13, .86, .17), (.36, .44, 1)
    stock = {key: Image.open(ASSETS / (key + ".tga")).convert("RGBA")
             for key in ("point_crystal", "cast_bar-absorb")}
    PREVIEWS.mkdir(parents=True, exist_ok=True)
    measurements = Image.new("RGBA", (512, (max(rail["row"] for rail in rails.values()) + 1) * tile_height),
                             (24, 26, 31, 255))
    annotation = ImageDraw.Draw(measurements)
    atlas = assets["rails"]
    for key, rail in rails.items():
        y = rail["row"] * tile_height
        x0, x1 = left - rail["left"] * 2, right + rail["right"] * 2
        y0, y1 = top - rail["top"] * 2, bottom + rail["bottom"] * 2
        measurements.alpha_composite(atlas.crop((x0, y+y0, x1, y+y1)), (x0, y+y0))
        width = 2 * rail["lip"]
        for source, x in zip(lip_columns, (left, right-width)):
            lip = atlas.crop((source, y+top, source+width, y+bottom))
            measurements.alpha_composite(lip, (x, y+top))
        annotation.polygon([
            (left, y+(top+bottom)//2), (left+width, y+top), (right-width-1, y+top),
            (right-1, y+(top+bottom)//2), (right-width-1, y+bottom-1), (left+width, y+bottom-1)
        ], outline="#92e5c4")
        annotation.text((10, y+1), labels.get(key, key), fill="white")
    measurements.convert("RGB").save(PREVIEWS / "Measured openings.png")
    for scale in (1, 2):
        def px(value):
            return round(scale * value)

        canvas = Image.new("RGBA", (px(826), px(view_height)), (24, 26, 31, 255))
        draw = ImageDraw.Draw(canvas)
        font_size = px(13)
        label_font = ImageFont.load_default(size=font_size)
        percent_font = ImageFont.load_default(size=px(16))

        def place(source, x, y, w, h, tint=None, box=None):
            output_size = (px(x+w)-px(x), px(y+h)-px(y))
            if min(output_size) <= 0:
                return
            assert 0 <= px(x) <= px(x+w) <= canvas.width and 0 <= px(y) <= px(y+h) <= canvas.height
            piece = source.resize(output_size, BILINEAR, box=box)
            if tint:
                channels = piece.split()
                piece = Image.merge("RGBA", tuple(c.point(lambda p: round(p*t))
                                                    for c, t in zip(channels[:3], tint)) + (channels[3],))
            canvas.alpha_composite(piece, (px(x), px(y)))

        def ornament(name, x, y, w, h, mirror=False):
            slot = ORNAMENTS.index(name) * 64
            piece = assets["ornaments"].crop((slot+1, 1, slot+63, 63))
            if mirror:
                piece = piece.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            place(piece, x, y, w, h)

        def terminal(name, side, x, y, height, mirror=False):
            width, top, bottom = terminals[name]
            ornament(name, x-width if side == "left" else x, y-top, width, height+top+bottom, mirror)

        def bar(key, x, y, w, h, level, tint, absorb=False, reverse=False):
            rail = rails[key]
            row = rail["row"] * tile_height
            a, b, t, d = (rail[field] for field in ("left", "right", "top", "bottom"))
            u, v = (left-2*a, left, right, right+2*b), (row+top-2*t, row+top, row+bottom, row+bottom+2*d)
            xs, ys = (x-a, x, x+w, x+w+b), (y-t, y, y+h, y+h+d)
            for j in range(3):
                for i in range(3):
                    place(assets["rails"], xs[i], ys[j], xs[i+1]-xs[i], ys[j+1]-ys[j],
                          box=(u[i], v[j], u[i+1], v[j+1]))
            place(assets[rail["fill"]], x+w*(1-level) if reverse else x, y, w*level, h, tint)
            if absorb and level == .65:
                absorb_x = x+w*(1-level-.12) if reverse else x+w*level
                place(stock["cast_bar-absorb"], absorb_x, y, w*.12, h, (.35, .76, .53))
            lip = rail["lip"]
            for edge, source in zip((x, x+w-lip), lip_columns):
                place(assets["rails"], edge, y, lip, h, box=(source, row+top, source+2*lip, row+bottom))

        for col, (title, health) in enumerate((("Empty", 0), ("Partial + absorb", .65), ("Full", 1))):
            origin = col * 272 + 36
            draw.text((px(origin), px(16)), title, font=label_font, fill=(200, 202, 209))
            for index, (key, label) in enumerate(labels.items()):
                style = styles[key]
                y, w, h = 74 + index * 109, 200 * style.get("widthScale", 1), 15 * style.get("healthScale", 1)
                x = origin + (200 - w) / 2
                draw.text((px(origin), px(y-24)), label, font=label_font, fill=(232, 232, 234))
                resource = 0 if health == 0 else .58 if health < 1 else 1
                if key == "split":
                    half = (w-split_gap)/2
                    terminal("splitEnd", "left", x, y, h)
                    terminal("splitEnd", "right", x+w, y, h, True)
                    bar(key, x, y, half, h, health, green, True, reverse=True)
                    bar(key, x+half+split_gap, y, half, h, resource, blue)
                    ornament("bridge", x+half, y-3, split_gap, h+6)
                    ornament("splitCenter", x+half, y+h/2-11, split_gap, 22)
                    continue
                bar(key, x, y, w, h, health, green, True)
                power_y = y+h+4-style.get("join", 0)
                if key == "crystal":
                    for offset in (33, w/2, w-33):
                        ornament("stud", x+offset-4.5, y-10, 9, 10)
                    terminal("crystal", "right", x+w, y, h)
                    for offset in (-9, 0, 9):
                        place(stock["point_crystal"], x+w/2+offset-3.5, power_y+2, 7, 8, (.52, .31, 1))
                    power_y += 16  # A 12px example class row plus native padding.
                inset = style["powerInset"]
                bar("crystalPower" if key == "crystal" else "power",
                    x+inset, power_y, w-2*inset, max(4, 15*style["powerScale"]), resource, blue)
                if key == "nameplate":
                    terminal("wing", "left", x, y, h)
                    terminal("wing", "right", x+w, y, h, True)
                elif key == "focus":
                    draw.text((px(x+w/2), px(y+h/2)), f"{health:.0%}", font=percent_font,
                              anchor="mm", fill="white", stroke_width=px(1), stroke_fill="black")
        draw.text((px(36), px(view_height-29)), f"{scale}x  |  Offline assembly from exported textures",
                  font=label_font, fill=(178, 181, 190))
        canvas.convert("RGB").save(PREVIEWS / f"Concept fit {scale}x.png")
        if scale == 2:
            full = canvas.crop((px(544), 0, canvas.width, px(view_height-36))).convert("RGB")
            full.resize((full.width*2, full.height*2), Image.Resampling.NEAREST).save(PREVIEWS / "Full ends 4x.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify existing assets without rewriting them.")
    parser.add_argument("--preview", action="store_true", help="Render full bar assemblies at 1x and 2x.")
    args = parser.parse_args()
    layout = read_layout()
    expected = build(layout)
    if not args.check:
        OUTPUT.mkdir(parents=True, exist_ok=True)
        for name, image in expected.items():
            image.save(OUTPUT / (name + ".tga"), compression="tga_rle")
    exported = {name: Image.open(OUTPUT / (name + ".tga")).convert("RGBA") for name in expected}
    for name, image in exported.items():
        assert image.size == expected[name].size and image.tobytes() == expected[name].tobytes(), name
    print(f"Checked {check_fit(layout, exported)} width/height/scale combinations against exported pixels.")
    print(f"Checked {check_terminal_joins(layout, exported)} terminal joins at different heights and scales.")
    if args.preview:
        render_previews(layout, exported)


if __name__ == "__main__":
    main()
