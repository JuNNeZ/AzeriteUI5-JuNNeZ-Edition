"""Render Love Festival drafts at the same fixed viewports as Lunar Festival."""
import json
import math
import runpy
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / "Assets_Draft/LoveFestival"
OUTPUT = DRAFT / "review"
LUNAR = runpy.run_path(str(ROOT / "Tools/Render-LunarFestivalPreview.py"))
Preview = LUNAR["Preview"]
THEMES = LUNAR["THEMES"]
WIDTH, HEIGHT = 900, 252
compare = LUNAR["side_by_side"]
check_differences = LUNAR["check_differences"]


def sprite(view, name, x, y, w, h=None, **options):
    with Image.open(DRAFT / f"{name}.tga") as source:
        texture = source.convert("RGBA")
    if options.pop("flip", False):
        texture = texture.transpose(Image.Transpose.ROTATE_180)
    if options.pop("mirror", False):
        texture = texture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    view.paint(texture, (x, y, w, h or w), **options)


def decorated_resources(scale, stock, overlap_base=None):
    width, height = WIDTH * scale, HEIGHT * scale
    result = Image.new("RGB", (width, height * len(THEMES)))
    for row, theme in enumerate(THEMES):
        left = width if overlap_base else 0
        base = (overlap_base or stock).crop((left, row * height, left + width, (row + 1) * height))
        stock_row = stock.crop((0, row * height, width, (row + 1) * height))
        view = Preview((WIDTH, HEIGHT), scale)
        view.image.paste(base)
        if theme == "Legacy":
            sprite(view, "paper-corner", 493, 91, 24, flip=True)
            sprite(view, "wax-seal", 506, 146, 22)
            areas = [(490, 89, 520, 116), (504, 144, 530, 170)]
        else:
            key = "azerite" if theme == "AzeriteUI" else "hunter"
            sprite(view, f"{key}-crystal", 72, 108, 256, 128)
            sprite(view, f"{key}-orb", 632, 18, 256, 128)
            areas = [(96, 148, 224, 201), (688, 32, 833, 82)]
        check_differences(base, view.image, areas, scale)
        if theme != "Legacy":
            LUNAR["check_fitted_clearance"](stock_row, view.image if not overlap_base else base, scale, theme)
        result.paste(view.image, (0, row * height))
    return result


def surfaces(scale, decorated, overlap=False, pulse=None):
    view = Preview((900, 494), scale)
    view.image.paste(LUNAR["surfaces"](overlap, scale, chain=overlap))
    if not decorated:
        return view.image
    view.draw.rectangle(view.coords((20, 12, 405, 38)), fill="#1b1f25")
    view.text(25, 16, "Love is in the Air" + (" with Lunar Festival" if overlap else ""))

    # Folded paper and ribbon follow the edges. During the overlap, Love keeps
    # the bottom of the options window and the upper shoulder of the minimap.
    if not overlap:
        sprite(view, "paper-corner", 34, 55, 47)
        sprite(view, "paper-corner", 471, 235, 47, flip=True)
    sprite(view, "rose-ribbon", 168, 225, 363, 41)
    sprite(view, "sealed-letter", 264, 231, 40)
    sprite(view, "sealed-letter", 411, 233, 37, mirror=True)
    sprite(view, "wax-seal", 336, 237, 49)
    if pulse is not None and pulse < .36:
        step = pulse / .36
        sprite(view, "wax-sheen", 336 + 8 * (step - .5), 237, 49,
               opacity=math.sin(math.pi * step) ** 2)

    for center in (632, 792):
        sprite(view, "minimap-ribbon", center - 70, 93, 140)

    if not overlap:
        for x, y, w, h, size in ((36, 318, 223, 150, 35), (282, 325, 241, 97, 30),
                                  (548, 317, 148, 106, 23), (721, 317, 149, 106, 23)):
            sprite(view, "paper-corner", x - 2, y - 2, size)
            sprite(view, "paper-corner", x + w - size + 2, y + h - size + 2, size, flip=True)
    sprite(view, "sealed-letter", 203, 421, 55)
    return view.image


def main():
    OUTPUT.mkdir(exist_ok=True)
    fitted = DRAFT.parent / "LunarFestival/fitted-resources/placements.json"
    layout = json.loads(fitted.read_text(encoding="utf-8"))
    for scale in (1, 2):
        stock = LUNAR["resources"](scale)
        width, height = WIDTH * scale, HEIGHT * scale * len(THEMES)
        lunar = LUNAR["resources"](scale, chain=True, fitted_layout=layout)
        plain, love = surfaces(scale, False), surfaces(scale, True)
        areas = ((20, 12, 406, 39), (32, 53, 83, 104), (469, 233, 520, 284),
                 (168, 224, 532, 289), (568, 96, 636, 141), (728, 96, 796, 141),
                 (33, 315, 71, 352), (200, 419, 263, 479), (279, 322, 310, 354),
                 (493, 391, 526, 425), (545, 314, 570, 341), (674, 401, 700, 426),
                 (718, 314, 743, 341), (848, 401, 873, 426))
        check_differences(plain, love, areas, scale)
        compare(plain, love).save(OUTPUT / f"surfaces-{scale}x.png")
        love_players = decorated_resources(scale, stock)
        compare(stock.crop((0, 0, width, height)), love_players).save(OUTPUT / f"players-{scale}x.png")
        combined = Image.new("RGB", (width, 494 * scale + height))
        lunar_and_love = surfaces(scale, True, overlap=True)
        check_differences(surfaces(scale, False, overlap=True), lunar_and_love, areas, scale)
        combined.paste(lunar_and_love, (0, 0))
        combined.paste(decorated_resources(scale, stock, lunar), (0, 494 * scale))
        combined.save(OUTPUT / f"overlap-{scale}x.png")

    frames = [surfaces(2, True, pulse=step / 40).crop((628, 456, 797, 570)).convert("RGB")
              for step in range(40)]
    frames[0].save(OUTPUT / "wax-sheen.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    LUNAR["write_evidence"](OUTPUT, DRAFT / "manifest.json", DRAFT.parent / "LunarFestival/fitted-resources/manifest.json")
    print("Rendered Love Festival at 1x and 2x, including the Lunar Festival overlap and the wax sheen.")


if __name__ == "__main__":
    main()
