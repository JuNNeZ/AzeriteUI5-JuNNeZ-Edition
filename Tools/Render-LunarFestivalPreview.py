"""Render Lunar Festival draft comparisons from the exported TGAs."""
import hashlib
import json
import math
import runpy
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / "Assets_Draft/LunarFestival"
OUTPUT = DRAFT / "review"
CHAIN = DRAFT / "chain-variant"
FITTED = DRAFT / "fitted-resources"
WINTER = runpy.run_path(str(ROOT / "Tools/Render-WinterVeilPreview.py"))
OPTIONS = runpy.run_path(str(ROOT / "Tools/Build-OptionsPanelArt.py"))
Preview = WINTER["Preview"]
THEMES = ("AzeriteUI", "Hunter", "Legacy")


def sprite(preview, name, x, y, size, opacity=1, rotate=False, folder=DRAFT):
    with Image.open(folder / f"{name}.tga") as source:
        art = source.convert("RGBA")
    if rotate:
        art = art.transpose(Image.Transpose.ROTATE_180)
    preview.paint(art, (x, y, size, size), opacity=opacity)


def lantern(preview, x, y, size, amount=None, color="jade"):
    name = "lantern" if color == "jade" else f"lantern-{color}"
    sprite(preview, name, x, y, size, folder=DRAFT if color == "jade" else CHAIN)
    if amount is not None:
        sprite(preview, "lantern-glow", x, y, size, opacity=amount)


def lantern_chain(preview, x, y, width, sag, size, colors, phase=None):
    """Draw the chain and put the hooks on their corresponding links."""
    chain_width = width * 256 / 232
    chain_height = sag * 64 / 19
    left = x - chain_width * 12 / 256
    top = y - chain_height * 8 / 64
    with Image.open(CHAIN / "brass-chain.tga") as art:
        preview.paint(art.convert("RGBA"), (left, top, chain_width, chain_height))
    for index, color in enumerate(colors, start=1):
        t = index / (len(colors) + 1)
        hook_x, hook_y = x + width * t, y + 4 * sag * t * (1 - t)
        lantern_size = size * (1 if index % 2 else .9)
        light = .44
        if phase is not None:
            light += .4 * math.cos(phase + index * 1.31)
        lantern(preview, hook_x - lantern_size / 2, hook_y - lantern_size * 12 / 128,
                lantern_size, light, color)


def corners(preview, x, y, w, h, size):
    sprite(preview, "silk-corner", x, y, size)
    sprite(preview, "silk-corner", x + w - size, y + h - size, size, rotate=True)


def side_by_side(before, after):
    if before.size != after.size:
        raise ValueError("Both states must use the same viewport")
    sheet = Image.new("RGB", (before.width * 2, before.height))
    sheet.paste(before, (0, 0))
    sheet.paste(after, (before.width, 0))
    return sheet


def check_differences(before, after, areas, scale):
    difference = ImageChops.difference(before.convert("RGB"), after.convert("RGB"))
    if not difference.getbbox():
        raise ValueError("Decorations are missing from the preview")
    for left, top, right, bottom in areas:
        difference.paste((0, 0, 0), tuple(round(n * scale) for n in (left, top, right, bottom)))
    if difference.getbbox():
        raise ValueError(f"Pixels outside the planned decoration bounds changed: {difference.getbbox()}")


def check_fitted_clearance(before, after, scale, theme):
    base = before.convert("RGB")
    difference = ImageChops.difference(base, after.convert("RGB"))
    matte = Image.new("RGB", base.size, WINTER["BACKGROUND"])
    red, green, blue = ImageChops.difference(base, matte).split()
    occupied = ImageChops.lighter(red, ImageChops.lighter(green, blue)).point(lambda n: 255 if n else 0)
    # Include one viewport pixel of contour antialiasing.
    empty = ImageChops.invert(occupied.filter(ImageFilter.MaxFilter(2 * scale + 1)))
    spill = ImageChops.multiply(difference, empty.convert("RGB")).getbbox()
    if spill:
        raise ValueError(f"{theme}: fitted art extends onto the empty background at {spill}")
    if theme == "Hunter":
        for area in ((154, 216, 175, 233), (748, 158, 772, 179)):
            overlap = difference.crop(tuple(n * scale for n in area)).getbbox()
            if overlap:
                raise ValueError(f"Fitted art overlaps the Hunter emblem zone {area} at {overlap}")


def resources(scale, chain=False, fitted_layout=None):
    width, height = (value * scale for value in (900, 252))
    sheet = Image.new("RGB", (2 * width, height * len(THEMES)))
    for row, theme in enumerate(THEMES):
        off = Preview((900, 252), scale)
        if theme == "Legacy":
            off.box((202, 91, 518, 177), "#111419", "#777b82", radius=7)
            for y, h, color in ((99, 58, (.28, .70, .4)), (157, 12, (.32, .53, .86))):
                off.asset("statusbar-power", (210, y, 300, h), "Legacy", tint=color)
                off.asset("statusbar-normal-overlay", (210, y, 300, h), "Legacy")
            off.text(338, 117, "100%")
            off.text(202, 215 if chain else 196, "Legacy power strip")
        else:
            off.image.alpha_composite(WINTER["resources"](theme, False, scale).crop((0, 0, width, height)))
            # Reuse the stock assembly and replace its label within the text gutter.
            off.draw.rectangle(off.coords((0, 0, 200, 37)), fill="#1b1f25")
        off.text(20, 12, theme)
        on = Preview((900, 252), scale)
        on.image.alpha_composite(off.image)
        if theme == "Legacy":
            positions = () if chain else ((510, 152, 22),)
        elif not fitted_layout:
            positions = ((144, 187, 30),) if chain else ((144, 187, 30), (784, 146, 26))
        else:
            positions = ()
        for x, y, size in positions:
            sprite(on, "medallion", x, y, size)
        areas = [(x, y, x + s, y + s) for x, y, s in positions]
        if chain and theme == "Legacy":
            lantern_chain(on, 209, 171, 302, 8, 25, ("red", "amber", "jade", "red", "amber"))
            areas.append((195, 166, 525, 206))
        elif fitted_layout:
            theme_key = "azerite" if theme == "AzeriteUI" else theme.lower()
            for name, (x, y) in zip(("crystal", "orb"), fitted_layout[theme_key]):
                with Image.open(FITTED / f"{theme_key}-{name}.tga") as source:
                    on.paint(source.convert("RGBA"), (x, y, *source.size))
            areas.extend(((98, 177, 235, 232), (688, 113, 832, 179)))
        elif chain:
            lantern_chain(on, 114, 211, 109, 8, 27, ("red", "amber", "jade"))
            lantern_chain(on, 707, 146, 102, 17, 26, ("amber", "jade", "red"))
            areas.extend(((106, 206, 232, 247), (698, 140, 816, 190)))
        check_differences(off.image, on.image, areas, scale)
        if fitted_layout and theme != "Legacy":
            check_fitted_clearance(off.image, on.image, scale, theme)
        sheet.paste(side_by_side(off.image, on.image), (0, row * height))
    return sheet


def surfaces(enabled, scale, glow=.62, chain=False, phase=None):
    view = Preview((900, 494), scale)
    title = "Lunar Festival · Lantern chains" if chain else "Lunar Festival"
    view.text(25, 16, title if enabled else "Seasonal art off")
    # Rounded options casing and logo use the addon textures.
    view.box((36, 58, 516, 280), "#101319", radius=13)
    OPTIONS["backdrop"](view.image, view.coords((26, 44, 526, 294)), "options-casing-round", 32 * scale)
    view.asset("power-crystal-ice-icon", (48, 62, 34, 34))
    view.text(90, 71, "AzeriteUI")
    view.box((49, 108, 183, 259), "#141820", "#3b4046", radius=7)
    for y, title in ((122, "Themes"), (157, "Unit Frames"), (192, "Minimap")):
        view.text(66, y, title)
    view.text(203, 121, "Themes")
    view.box((204, 152, 484, 184), "#20252d", "#424950", radius=4)
    view.text(216, 159, "AzeriteUI")
    if enabled:
        corners(view, 36, 55, 481, 227, 33)
        if chain:
            lantern_chain(view, 234, 58, 264, 13, 37,
                          ("red", "amber", "jade", "red", "amber"), phase)
        else:
            lantern(view, 454, 54, 39)

    # The minimap uses addon ring art and a neutral stand-in for the map terrain.
    for center, theme in ((632, "AzeriteUI"), (792, "Legacy")):
        view.text(center - 59, 49, f"{theme} minimap")
        view.draw.ellipse(view.coords((center - 58, 105, center + 58, 221)), fill="#414b46")
        view.draw.arc(view.coords((center - 33, 118, center + 46, 206)), 17, 214, fill="#7e8264",
                      width=3 * scale)
        if theme == "Legacy":
            view.asset("minimap-border-legacy", (center - 75, 88, 150, 150), "Legacy")
        else:
            view.asset("minimap-border", (center - 116, 47, 232, 232))
        view.text(center - 6, 124, "N")
        if enabled:
            if chain:
                lantern_chain(view, center - 43, 211, 86, 13, 27, ("red", "amber", "jade"), phase)
            else:
                lantern(view, center + 38, 112, 36, glow if theme == "AzeriteUI" else None)

    # Windows use schematic content to show clearance around their hit areas.
    for x, y, w, h, label, rows, size in (
        (36, 318, 223, 150, "Game Menu", ("Options", "AddOns", "Return to Game"), 34),
        (282, 325, 241, 97, "Item tooltip", ("Binds when picked up", "Mooncloth"), 24),
        (548, 317, 148, 106, "Legacy dropdown", ("AzeriteUI", "Legacy"), 23),
        (721, 317, 149, 106, "Blizzard_Menu", ("Set Focus", "Cancel"), 23),
    ):
        view.box((x, y, x + w, y + h), "#12161b", "#686b6a", radius=4)
        for index, text in enumerate((label, *rows)):
            view.text(x + 24, y + 9 + index * 31, text)
        if enabled:
            corners(view, x - 3, y - 3, w + 6, h + 6, size)
            if label == "Game Menu":
                if chain:
                    lantern_chain(view, x + 120, y + 1, 96, 7, 27, ("red", "jade", "amber"))
                else:
                    lantern(view, x + w - 39, y - 2, 37)
    return view.image


def write_evidence(folder, manifest, shared=None, placements=None):
    evidence = {path.name: hashlib.sha256(path.read_bytes()).hexdigest()
                for path in sorted(folder.iterdir()) if path.suffix in (".png", ".gif")}
    manifests = {"assetManifestSha256": hashlib.sha256(manifest.read_bytes()).hexdigest()}
    if shared:
        manifests["sharedAssetManifestSha256"] = hashlib.sha256(shared.read_bytes()).hexdigest()
    if placements:
        manifests["placementsSha256"] = hashlib.sha256(placements.read_bytes()).hexdigest()
    (folder / "render-evidence.json").write_text(json.dumps({
        **manifests, "images": evidence,
    }, indent=2) + "\n", encoding="utf-8")


def main():
    OUTPUT.mkdir(exist_ok=True)
    chain_review = CHAIN / "review"
    chain_review.mkdir(exist_ok=True)
    fitted_review = FITTED / "review"
    fitted_review.mkdir(exist_ok=True)
    fitted_layout = json.loads((FITTED / "placements.json").read_text(encoding="utf-8"))
    corners = [(35, 54, 72, 90), (483, 248, 518, 284), (32, 314, 71, 351),
               (227, 436, 263, 473), (278, 321, 305, 347), (501, 400, 528, 426),
               (544, 313, 569, 338), (675, 402, 701, 428), (717, 313, 742, 338),
               (849, 402, 875, 428)]
    for scale in (1, 2):
        resources(scale).save(OUTPUT / f"player-frames-{scale}x.png")
        chain_players = resources(scale, chain=True)
        chain_players.save(chain_review / f"player-frames-{scale}x.png")
        fitted_players = resources(scale, chain=True, fitted_layout=fitted_layout)
        right_half = (900 * scale, 0, fitted_players.width, fitted_players.height)
        side_by_side(chain_players.crop(right_half), fitted_players.crop(right_half)).save(
            fitted_review / f"before-and-fitted-{scale}x.png")
        before, after = surfaces(False, scale), surfaces(True, scale)
        check_differences(before, after, corners + [(22, 14, 200, 39), (453, 53, 495, 94),
                          (670, 112, 706, 148), (830, 112, 866, 148), (219, 315, 258, 354)], scale)
        side_by_side(before, after).save(OUTPUT / f"surfaces-{scale}x.png")
        chained = surfaces(True, scale, chain=True)
        check_differences(before, chained, corners + [(22, 14, 270, 39), (220, 51, 512, 106),
                          (582, 206, 683, 249), (742, 206, 843, 249), (147, 314, 259, 351)], scale)
        side_by_side(after, chained).save(chain_review / f"surfaces-{scale}x.png")

    # The lantern stays still. Only its inner light changes over an eight-second loop.
    frames, chain_frames = [], []
    for step in range(40):
        glow = .18 + .44 * (.5 - .5 * math.cos(2 * math.pi * step / 40))
        frame = surfaces(True, 2, glow).crop((1110, 86, 1460, 480)).convert("RGB")
        frames.append(frame)
        chain_frames.append(surfaces(True, 2, chain=True, phase=2 * math.pi * step / 40)
                            .crop((444, 98, 1020, 214)).convert("RGB"))
    frames[0].save(OUTPUT / "lantern-glow.gif", save_all=True, append_images=frames[1:],
                   duration=200, loop=0, disposal=2)
    chain_frames[0].save(chain_review / "lantern-chain-glow.gif", save_all=True,
                         append_images=chain_frames[1:], duration=200, loop=0, disposal=2)
    write_evidence(OUTPUT, DRAFT / "manifest.json")
    write_evidence(chain_review, CHAIN / "manifest.json", DRAFT / "manifest.json")
    write_evidence(fitted_review, FITTED / "manifest.json", placements=FITTED / "placements.json")
    print("Rendered fixed-on/off comparisons at 1x and 2x and an eight-second lantern loop.")


if __name__ == "__main__":
    main()
