"""Render fixed Winter Veil art-review compositions outside the client."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Assets"
OUT = ROOT / "Docs/Research_Assets/WinterVeil"
THEMES = ("AzeriteUI", "Hunter", "Mage", "Paladin", "Druid", "Warrior", "Rogue", "Shaman", "Legacy")
BACKGROUND = "#1b1f25"
PANEL = (900, 280)
LANCZOS = Image.Resampling.LANCZOS


def load(name, theme="AzeriteUI"):
    path = ASSETS / theme / f"{name}.tga"
    if not path.is_file():
        path = ASSETS / f"{name}.tga"
    with Image.open(path) as source:
        return source.convert("RGBA")


class Preview:
    def __init__(self, size, scale=1):
        self.scale = scale
        self.image = Image.new("RGBA", self.coords(size), BACKGROUND)
        self.draw = ImageDraw.Draw(self.image)
        self.font = ImageFont.truetype("arial.ttf", 15 * scale)

    def coords(self, values):
        return tuple(round(value * self.scale) for value in values)

    def text(self, x, y, label):
        self.draw.text(self.coords((x, y)), label, font=self.font, fill="white")

    def box(self, bounds, fill, outline=None, radius=0):
        self.draw.rounded_rectangle(self.coords(bounds), radius * self.scale,
                                    fill, outline, width=2 * self.scale)

    def paint(self, art, bounds, opacity=1, tint=None, additive=False, target=None):
        x, y, w, h = self.coords(bounds)
        art = art.resize((w, h), LANCZOS)
        if tint:
            red, green, blue, alpha = art.split()
            rgb = [band.point(lambda v: round(v * shade))
                   for band, shade in zip((red, green, blue), tint)]
            art = Image.merge("RGBA", (*rgb, alpha))
        if opacity != 1:
            art.putalpha(art.getchannel("A").point(lambda v: round(v * opacity)))
        if additive:
            layer = Image.new("RGBA", self.image.size)
            layer.alpha_composite(art, (x, y))
            light = ImageChops.multiply(layer.convert("RGB"), layer.getchannel("A").convert("RGB"))
            self.image.paste(ImageChops.add(self.image.convert("RGB"), light))
        else:
            (target if target is not None else self.image).alpha_composite(art, (x, y))

    def asset(self, name, bounds, theme="AzeriteUI", **options):
        self.paint(load(name, theme), bounds, **options)

    def sprite(self, name, cx, cy, size, **options):
        self.asset(name, (cx - size / 2, cy - size / 2, size, size), "WinterVeil", **options)

    def snow(self, bounds, flakes, mask_name="orb2"):
        layer = Image.new("RGBA", self.image.size)
        for name, x, y, size, alpha in flakes:
            self.sprite(name, x, y, size, opacity=alpha, target=layer)
        x, y, w, h = self.coords(bounds)
        mask = Image.new("L", self.image.size)
        circle = load(mask_name).getchannel("A").resize((w, h), LANCZOS)
        mask.paste(circle, (x, y))
        layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
        self.image.alpha_composite(layer)


def resources(theme, enabled, scale):
    preview = Preview(PANEL, scale)
    state = "On" if enabled else "Off"
    preview.text(20, 12, f"{theme}  |  {state}")
    if theme == "Legacy":
        preview.box((202, 91, 518, 191), "#111419", "#777b82", radius=8)
        preview.box((210, 98, 510, 155), "#387955")
        preview.box((210, 170, 510, 182), "#486da2")
        preview.text(338, 116, "100%")
        if enabled:
            preview.sprite("frost-sigil", 360, 176, 6 * .8914, opacity=.40,
                           tint=(.72, .89, 1), additive=True)
        preview.text(202, 209, "Legacy power strip  |  No crystal, mana orb or lights in this layout")
        return preview.image

    case = "hp_cap_case-fitted" if theme == "Hunter" else "hp_cap_case"
    preview.asset(case, (63, 40, 716, 188), theme)
    preview.asset("hp_cap_bar", (228, 113, 385, 40), theme, tint=(.28, .70, .4))
    ice = enabled and theme != "Hunter"
    back = "power-crystal-ice-back" if ice else "power_crystal_back"
    front = "power-crystal-ice-front" if ice else "power_crystal_front"
    preview.asset(back, (62, 44, 196, 196), theme)
    crystal = load(front, theme)
    w, h = crystal.size
    crystal = crystal.crop(tuple(round(a * b / 255) for a, b in zip((50, 37, 206, 219), (w, h, w, h))))
    crystal_tint = (1, .62, .12) if theme == "Hunter" else (.48, .32, 1)
    preview.paint(crystal, (100, 72, 120, 140), tint=None if ice else crystal_tint)
    preview.asset("pw_crystal_case", (68, 165, 198, 98), theme)
    over = ASSETS / theme / f"{case}-over.tga"
    if over.is_file():
        preview.paint(load(f"{case}-over", theme), (63, 40, 716, 188))
    if enabled:
        # Project the Halloween crystal slot, with the 20px downward nudge.
        # Thresholded export: the same painted sigil as the earlier 102px canvas.
        sigil = 102 * .8914
        preview.sprite("frost-sigil", 160 + sigil * .0026, 159 - sigil * .0104, sigil, opacity=.36,
                       tint=(.72, .89, 1), additive=True)
        if ice:
            preview.asset("seasonal_winterveil_crystal", (59.5, 19.5, 197, 197))

    preview.asset("orb-backdrop2", (670, 15, 180, 180), theme)
    preview.asset("orb2", (708.5, 53.5, 103, 103), theme, tint=(.4, .45, .9))
    preview.asset("orb_case_hi", (666, 11, 188, 188), theme)
    if enabled:
        preview.snow((708.5, 53.5, 103, 103), [
            ("flake", 737, 85, 13, .50),
            ("flake-soft", 767, 78, 9, .42),
            ("flake", 785, 101, 14, .50),
            ("flake-soft", 727, 115, 10, .45),
            ("flake", 751, 135, 14, .50),
            ("flake-soft", 782, 127, 10, .45),
        ])
    preview.asset("orb-glass", (673.5, 18.5, 173, 173), theme, opacity=.9)
    if ice:
        preview.asset("seasonal_winterveil_orb", (666, 11, 188, 188))
    preview.text(405, 124, "100%")
    preview.text(744, 97, "100%")
    return preview.image


def windows_minimap():
    preview = Preview((1380, 490))
    preview.text(22, 16, "Winter Veil  |  Smokywood Pastures art")
    for x, y, w, h, label, size in [
        (65, 87, 270, 245, "Game Menu", 42.2),
        (65, 367, 270, 82, "Item tooltip", 30.1),
    ]:
        holly = load("holly", "WinterVeil")
        if label == "Game Menu":
            preview.box((x, y, x + w, y + h), "#11151c", "#878b91", radius=6)
            preview.asset("holly", (x + 2.8, y + 4.8, size, size), "WinterVeil")
            preview.paint(holly.transpose(Image.Transpose.ROTATE_180),
                          (x + w - size - 2.8, y + h - size - 4.8, size, size))
            preview.asset("lantern", (x + .3, y + 40.3, 27, 27), "WinterVeil")
            preview.text(x + 54, y + 15, label)
            for index, name in enumerate(("Options", "AddOns", "Log Out", "Return to Game")):
                top = y + 52 + index * 40
                preview.box((x + 59, top, x + w - 39, top + 29), "#25292f", "#555960", radius=3)
                preview.text(x + 71, top + 5, name)
        else:
            # Project the centers of the painted Azerite tooltip corners.
            left, top, right, bottom = x - 3.5, y - 3, x + w + 3.5, y + h + 2
            preview.box((left, top, right, bottom), "#11151c", "#878b91", radius=2)
            mount_x, mount_y = size * 16.9 / 128, size * 21.6 / 128
            preview.paint(holly.transpose(Image.Transpose.FLIP_LEFT_RIGHT),
                          (left - size + mount_x, top - mount_y, size, size))
            preview.paint(holly.transpose(Image.Transpose.FLIP_TOP_BOTTOM),
                          (right - mount_x, bottom - size + mount_y, size, size))
            preview.asset("lantern", (left - 10 - 20.7 / 2, top + 5 - 20.7 * 1.85 / 64, 20.7, 20.7), "WinterVeil")
            preview.text(x + 11, y + 9, label)
            preview.text(x + 11, y + 33, "Binds when picked up")
            preview.text(x + 11, y + 56, "Winter Veil gift")

    # Portrait size and centre shift per faction, as in WinterVeilEffects.lua.
    portraits = {"winter-host-alliance": (.4013, -.0014, -.0060),
                 "winter-host-horde": (.4154, .0039, -.0181)}
    for cx, state, portrait in (
        (475, "Snow flurry", None),
        (730, "Alliance | Ironforge", "winter-host-alliance"),
        (985, "Horde | Orgrimmar", "winter-host-horde"),
        (1240, "Gift sled visit", None),
    ):
        cy = 250
        preview.text(cx - 65, 67, state)
        preview.draw.ellipse((cx - 98, cy - 98, cx + 98, cy + 98), fill="#404b45")
        if state == "Snow flurry":
            flakes = [("flake" if i % 3 else "flake-soft", cx + x, cy + y, size, .65)
                      for i, (x, y, size) in enumerate((
                          (-90, -39, 13), (-55, -66, 12), (-49, 5, 10), (-68, 51, 15),
                          (-21, -25, 16), (-12, 57, 14), (3, 10, 11), (27, -58, 12),
                          (36, 45, 13), (55, -17, 15), (78, 28, 12), (104, -9, 15),
                      ))]
            preview.snow((cx - 98, cy - 98, 196, 196), flakes, "minimap-mask-opaque")
        if portrait:
            size, dx, dy = portraits[portrait]
            preview.sprite(portrait, cx + dx * 162.8, cy + 74 - dy * 162.8, size * 162.8)
        if state == "Gift sled visit":
            preview.sprite("gift-sled", cx + 10, cy - 130, 108 * .9055)
        preview.asset("minimap-border", (cx - 197, cy - 197, 394, 394))
    preview.text(410, 410, "Timed effects shown individually at a still frame")
    preview.image.convert("RGB").save(OUT / "windows-minimap-preview.png")


def main():
    for scale in (1, 2):
        width, height = (value * scale for value in PANEL)
        sheet = Image.new("RGB", (2 * width, len(THEMES) * height))
        for row, theme in enumerate(THEMES):
            for column, enabled in enumerate((False, True)):
                sheet.paste(resources(theme, enabled, scale), (column * width, row * height))
        sheet.save(OUT / f"all-themes-{scale}x.png")
    windows_minimap()
    print("Rendered nine fixed-viewport comparisons at 1x/2x and a windows/minimap sheet")


if __name__ == "__main__":
    main()
