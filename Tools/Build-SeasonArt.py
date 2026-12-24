"""Builds the art of the seasonal toys (Core/SeasonLooks.lua) into Assets/Seasons/.

Original procedural placeholders: drawn at eight times the size with a dark edge and light from
the upper left, then scaled down. Painted versions listed in Assets_Draft/Seasons/painted.txt
(names without .tga) are kept. Run from the addon root: python Tools/Build-SeasonArt.py
Needs Pillow and numpy.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT, PAINTED, BIG = "Assets/Seasons/", "Assets_Draft/Seasons/painted.txt", 512
painted = open(PAINTED).read().split() if os.path.exists(PAINTED) else []
os.makedirs(OUT, exist_ok=True)
random.seed(20261224)


class Art:
    """Shapes in a square from -1 to 1, y down. Every shape gets an edge and light of its own."""

    def __init__(self, edge=.045):
        self.image, self.edge = Image.new("RGBA", (BIG, BIG)), edge

    def shape(self, color, draw, edge=None, light=.34):
        mask = Image.new("L", (BIG, BIG))
        draw(ImageDraw.Draw(mask))
        edge = self.edge if edge is None else edge
        if edge:
            wide = mask.filter(ImageFilter.MaxFilter(int(edge * BIG / 2) // 2 * 2 + 1)).filter(ImageFilter.GaussianBlur(2))
            dark = tuple(int(c * .28) for c in color[:3])
            self.image.alpha_composite(Image.merge("RGBA", [Image.new("L", (BIG, BIG), c) for c in dark] + [wide]))
        # Light: the shape against itself, moved and blurred.
        soft = mask.filter(ImageFilter.GaussianBlur(BIG * .05))
        shift = int(BIG * .045)
        relief = (np.asarray(ImageChops.offset(soft, shift, shift), float) - np.asarray(ImageChops.offset(soft, -shift, -shift), float)) / 255
        tone = np.clip(1 - relief * light * 2.2, .45, 1.5)[..., None]
        body = np.clip(np.array(color[:3], float)[None, None] * tone + np.clip(tone - 1, 0, 1) * 90, 0, 255)
        alpha = np.asarray(mask, float)[..., None] * (color[3] / 255 if len(color) > 3 else 1)
        self.image.alpha_composite(Image.fromarray(np.concatenate([body, alpha], 2).astype("uint8"), "RGBA"))
        return self

    def at(self, *points):
        return [((x + 1) * BIG / 2, (y + 1) * BIG / 2) for x, y in points]

    def disc(self, color, x, y, rx, ry=None, **more):
        ry = ry or rx
        return self.shape(color, lambda d: d.ellipse(self.at((x - rx, y - ry), (x + rx, y + ry)), fill=255), **more)

    def poly(self, color, points, **more):
        return self.shape(color, lambda d: d.polygon(self.at(*points), fill=255), **more)

    def line(self, color, points, width, **more):
        def draw(d):
            d.line(self.at(*points), fill=255, width=int(width * BIG / 2), joint="curve")
            for x, y in points:
                d.ellipse(self.at((x - width / 2, y - width / 2), (x + width / 2, y + width / 2)), fill=255)
        return self.shape(color, draw, **more)

    def petals(self, color, x, y, count, reach, size, turn=0, **more):
        for index in range(count):
            angle = turn + index * 2 * math.pi / count
            self.disc(color, x + math.cos(angle) * reach, y + math.sin(angle) * reach, size, **more)
        return self

    def eyes(self, y=-.12, gap=.3, size=.1, color=(26, 24, 30)):
        for side in (-1, 1):
            self.disc(color, side * gap, y, size, size * 1.15, edge=0)
            self.disc((255, 255, 255), side * gap - size * .3, y - size * .4, size * .32, edge=0, light=0)
        return self

    def smile(self, y=.28, wide=.34, deep=.16, color=(70, 30, 30), width=.055):
        return self.line(color, [(wide * t / 6, y + deep * (1 - (t / 6) ** 2)) for t in range(-6, 7)], width, edge=0)


def save(name, art, size=128):
    if name in painted:
        print("kept painted", name)
        return
    image = art.image if isinstance(art, Art) else art
    # Colour runs on under the transparent edge, so nothing fringes when it is filtered.
    wide = np.asarray(image, float)
    small = Image.fromarray((wide[..., :3] * wide[..., 3:] / 255).astype("uint8")).resize(size if isinstance(size, tuple) else (size, size), Image.LANCZOS)
    alpha = image.getchannel("A").resize(small.size, Image.LANCZOS)
    a = np.asarray(alpha, float)[..., None]
    rgb = np.where(a > 0, np.asarray(small, float) * 255 / np.maximum(a, 1), 128).clip(0, 255).astype("uint8")
    Image.merge("RGBA", [*Image.fromarray(rgb).split(), alpha]).save(OUT + name + ".tga", compression=None, orientation=-1)
    print(OUT + name + ".tga", small.size)


def bank(name, base, piece, count, size, tints=None, extra=None):
    """A strip of settled things: tiles sideways, thins out at its upper edge."""
    wide, tall = 512, 256
    strip = Image.new("RGBA", (wide, tall))
    ramp = np.linspace(1.12, .62, tall)[:, None, None] * np.array(base, float)[None, None]
    fill = np.concatenate([np.broadcast_to(ramp, (tall, wide, 3)).clip(0, 255), np.full((tall, wide, 1), 255.)], 2)
    fill[: int(tall * .16), :, 3] = 0
    strip.alpha_composite(Image.fromarray(fill.astype("uint8"), "RGBA"))
    source = piece.image if isinstance(piece, Art) else piece
    for index in range(count):
        span = int(size * random.uniform(.8, 1.2))
        thing = source.resize((span, span), Image.LANCZOS).rotate(random.uniform(0, 360), Image.BICUBIC)
        y = int(index / count * (tall - span * .3) + tall * .02)
        if tints:
            tint = tints[index % len(tints)]
            thing = Image.merge("RGBA", [band.point(lambda v, t=t: int(v * t)) for band, t in zip(thing.split()[:3], tint)] + [thing.getchannel("A")])
        x = random.randrange(wide)
        for turn in (-wide, 0, wide):
            place = Image.new("RGBA", (wide, tall))
            place.paste(thing, (x + turn, y))
            strip.alpha_composite(place)
    if extra:
        extra(strip)
    save(name, strip, (64, 32))


def load(name):
    return Image.open("Assets/" + name + ".tga").convert("RGBA").resize((BIG, BIG), Image.LANCZOS)


# What falls ---------------------------------------------------------------------------------
near = {
    "love": Art().poly((255, 255, 255), [(0, .8), (-.55, .2), (-.66, -.35), (-.34, -.72), (0, -.5), (.34, -.72), (.66, -.35), (.55, .2)], edge=.06),
    "noblegarden": Art().petals((255, 255, 255), 0, 0, 5, .46, .36, -.3).disc((255, 206, 84), 0, 0, .22),
    "children": Art(0).disc((255, 255, 255, 70), 0, 0, .84, edge=0).disc((255, 255, 255, 230), -.34, -.36, .2, .14, edge=0),
    "harvest": Art().line((196, 142, 52), [(0, .86), (0, -.1)], .07),
    "pirates": Art().disc((246, 190, 60), 0, 0, .8).disc((214, 150, 36), 0, 0, .58, edge=.02).disc((250, 206, 90), 0, 0, .5, edge=0),
    "brewfest": Art(),
    "dead": Art().petals((240, 120, 18), 0, 0, 11, .6, .25).petals((255, 150, 30), 0, 0, 8, .36, .24, .3).disc((255, 184, 60), 0, 0, .26),
    "lunar": Art().poly((206, 30, 38), [(-.5, -.8), (.5, -.8), (.5, .8), (-.5, .8)]).disc((248, 200, 80), 0, -.1, .24),
}
ring = Image.new("L", (BIG, BIG))
ImageDraw.Draw(ring).ellipse([40, 40, BIG - 40, BIG - 40], outline=235, width=20)
near["children"].image.alpha_composite(Image.merge("RGBA", [Image.new("L", (BIG, BIG), 255)] * 3 + [ring.filter(ImageFilter.GaussianBlur(3))]))
for step in range(4):
    for side in (-1, 1):
        near["harvest"].disc((236, 184, 78), side * .2, -.62 + step * .27, .16, .22)
near["harvest"].disc((240, 192, 88), 0, -.8, .14, .2)
near["pirates"].poly((255, 226, 130), [(.42 * math.cos(a * math.pi / 5 - math.pi / 2) * (1 if a % 2 == 0 else .45), .42 * math.sin(a * math.pi / 5 - math.pi / 2) * (1 if a % 2 == 0 else .45)) for a in range(10)], edge=.02)
for row, places in enumerate(((0,), (-.26, .26), (-.36, 0, .36), (-.26, .26), (0,))):
    for x in places:
        near["brewfest"].disc((140 + row * 8, 186 - row * 6, 74), x, -.6 + row * .3, .27, .3)
for key, art in near.items():
    save(key + "-near", art, 64)

# What settles --------------------------------------------------------------------------------
leaf, dot = load("Halloween/autumn-leaf"), Art().disc((255, 255, 255), 0, 0, .8)
bank("love-bank", (150, 26, 46), near["love"], 60, 84, [(1, .5, .56), (.92, .26, .36), (1, .74, .78)])
bank("noblegarden-bank", (74, 132, 58), Art().poly((112, 176, 76), [(-.16, .9), (0, -.9), (.16, .9)]), 90, 100, extra=lambda strip: [
    strip.alpha_composite(near["noblegarden"].image.resize((60, 60), Image.LANCZOS), (x, y)) for x, y in ((30, 40), (190, 74), (340, 36), (430, 90))])
bank("children-bank", (92, 120, 190), dot, 56, 80, [(1, .42, .42), (1, .84, .36), (.42, .76, 1), (.52, .88, .52), (.86, .56, 1)])
bank("midsummer-bank", (58, 40, 38), Art().poly((255, 255, 255), [(-.8, .2), (-.3, -.7), (.6, -.5), (.8, .4), (0, .8)]), 60, 64, [(.3, .24, .24), (.4, .28, .24), (1, .46, .14), (.24, .2, .22), (1, .7, .24)])
bank("harvest-bank", (196, 146, 60), Art().line((234, 190, 92), [(-.9, 0), (.9, 0)], .14), 110, 110)
bank("pirates-bank", (176, 118, 26), near["pirates"], 64, 76)
bank("brewfest-bank", (250, 238, 206), dot, 70, 60, [(1, .98, .9), (.98, .93, .8), (1, 1, .96)])
bank("halloween-bank", (120, 62, 28), leaf, 60, 110, [(1, 1, 1), (1, .8, .6), (.85, .62, .5)])
bank("dead-bank", (190, 84, 14), near["dead"], 60, 84)
bank("lunar-bank", (150, 20, 28), near["lunar"], 54, 80)

# What is thrown ------------------------------------------------------------------------------
heart = [(.86 * (16 * math.sin(t) ** 3) / 16, -.86 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16) for t in (i * math.pi / 40 for i in range(80))]
save("love-ball", Art().poly((226, 44, 66), heart, light=.5).disc((255, 190, 196), -.38, -.38, .15, .1, edge=0))
egg = Art().shape((255, 255, 255), lambda d: d.polygon(Art().at(*[((.72 - .1 * math.cos(t)) * math.sin(t), -.88 * math.cos(t)) for t in (i * math.pi / 40 for i in range(80))]), fill=255))
for y, color in ((-.3, (226, 226, 236)), (.24, (222, 222, 232))):
    egg.line(color, [(x / 10, y + (.1 if x % 2 else -.02)) for x in range(-6, 7)], .1, edge=0, light=.1)
save("noblegarden-ball", egg)
save("noblegarden-piece", Art().poly((255, 252, 244), [(-.8, .3), (-.5, -.3), (-.1, 0), (.2, -.5), (.8, .1), (.4, .7), (-.4, .7)]), 64)
ball = Art().disc((250, 250, 250), 0, 0, .88)
for index, color in enumerate(((232, 60, 64), (255, 204, 60), (64, 150, 232))):
    a = index * 2 * math.pi / 3
    ball.poly(color, [(0, 0)] + [(.86 * math.cos(a + t * .105), .86 * math.sin(a + t * .105)) for t in range(11)], edge=.012)
save("children-ball", ball.disc((255, 255, 255), 0, 0, .15, edge=.02).disc((255, 255, 255, 150), -.4, -.44, .16, .1, edge=0))
fire = Art().disc((214, 62, 16), 0, 0, .84).disc((255, 132, 30), .02, .04, .64, edge=0).disc((255, 206, 84), .04, .08, .4, edge=0)
save("midsummer-ball", fire.petals((255, 160, 44), 0, 0, 9, .74, .13, edge=0))
sheaf = Art().disc((214, 162, 66), 0, 0, .86)
for x in range(-6, 7):
    sheaf.line((240, 198, 104), [(x * .11, -.62 + abs(x) * .05), (x * .07, .1), (x * .12, .66 - abs(x) * .05)], .05, edge=.01)
save("harvest-ball", sheaf.line((150, 60, 40), [(-.7, .08), (0, .16), (.7, .08)], .13))
save("pirates-ball", Art().disc((58, 62, 74), 0, 0, .86, light=.6).disc((170, 178, 196, 190), -.36, -.4, .18, .12, edge=0))
keg = Art().disc((158, 96, 44), 0, 0, .84)
for x in (-.5, -.17, .17, .5):
    keg.line((112, 64, 28), [(x, -.66 + abs(x) * .3), (x * 1.12, 0), (x, .66 - abs(x) * .3)], .025, edge=0, light=0)
for y in (-.42, .42):
    keg.line((206, 164, 72), [(-.72, y * .94), (0, y * 1.12), (.72, y * .94)], .13, edge=.02)
save("brewfest-ball", keg.disc((214, 176, 90), 0, 0, .15))
gourd = Art().line((92, 120, 48), [(0, -.62), (.08, -.92)], .15)
for x, w in ((-.52, .36), (.52, .36), (-.27, .38), (.27, .38), (0, .36)):
    gourd.disc((236, 124, 28), x, .06, w, .76, edge=.03)
save("halloween-ball", gourd)
save("halloween-piece", Art().poly((240, 136, 36), [(-.8, .2), (-.4, -.6), (.5, -.7), (.8, .1), (.2, .7)]), 64)
skull = Art().disc((246, 240, 228), 0, .5, .46, .38).disc((250, 246, 236), 0, -.12, .84, .74)
for side in (-1, 1):
    skull.petals((236, 110, 160), side * .36, -.06, 6, .17, .1, edge=.012).disc((44, 32, 52), side * .36, -.06, .17, edge=0)
skull.poly((60, 44, 64), [(0, .16), (-.1, .34), (.1, .34)], edge=0).petals((90, 170, 220), 0, -.58, 5, .1, .07, edge=.01)
for x in range(-2, 3):
    skull.line((120, 104, 112), [(x * .13, .54), (x * .13, .74)], .03, edge=0, light=0)
save("dead-ball", skull)
bun = Art().disc((206, 132, 58), 0, 0, .86).disc((228, 160, 80), -.06, -.1, .66, .56, edge=0)
for x in (-.36, 0, .36):
    bun.line((250, 214, 150), [(x - .12, .22), (x + .12, -.34)], .09, edge=.015)
save("pilgrim-ball", bun)
save("pilgrim-piece", Art().disc((238, 194, 124), -.1, .1, .6).disc((206, 132, 58), .2, -.2, .44, edge=0), 64)
lamp = Art().disc((216, 34, 36), 0, 0, .86, .78)
for x in (-.5, -.2, .2, .5):
    lamp.line((250, 120, 70), [(x * .7, -.7), (x * 1.1, 0), (x * .7, .7)], .03, edge=0, light=0)
save("lunar-ball", lamp.line((246, 196, 76), [(-.4, -.76), (.4, -.76)], .16).line((246, 196, 76), [(-.4, .76), (.4, .76)], .16))

# What the games are played with (Core/SeasonGames/) ------------------------------------------------
def head(color, **more):
    return Art().disc(color, 0, 0, .9, **more)


def ring_of(count, radius, turn=0, y=0, squash=1):
    return [(radius * math.cos(turn + i * 2 * math.pi / count), y + squash * radius * math.sin(turn + i * 2 * math.pi / count)) for i in range(count)]


def star(outer, inner, points=5, x=0, y=0):
    return [(x + (outer if i % 2 == 0 else inner) * math.sin(i * math.pi / points), y - (outer if i % 2 == 0 else inner) * math.cos(i * math.pi / points)) for i in range(points * 2)]


GOLD, WOOD, DARK = (240, 192, 76), (150, 92, 46), (44, 38, 50)
def glow(color, power=1.6):
    """A soft cloud of one colour."""
    y, x = np.mgrid[-1:1:BIG * 1j, -1:1:BIG * 1j]
    lumps = sum(np.exp(-(((x - a) ** 2 + (y - b) ** 2) / r) * 3) for a, b, r in ((0, 0, .42), (-.34, .16, .2), (.36, .1, .22), (.08, -.34, .2), (-.2, -.24, .16)))
    alpha = np.clip(lumps * .8 * np.clip(1.25 - np.hypot(x, y) * 1.3, 0, 1) * power, 0, 1) ** 1.3 * 205
    body = np.broadcast_to(np.array(color, float), (BIG, BIG, 3)) * (1.12 - .2 * (y[..., None] + 1) / 2)
    return Image.fromarray(np.concatenate([body.clip(0, 255), alpha[..., None]], 2).astype("uint8"), "RGBA")


# Shared
flame = Art().poly((222, 62, 14), [(-.02, .92), (-.5, .74), (-.62, .24), (-.42, -.16), (-.32, .1), (-.2, -.46), (.06, -.94), (.1, -.42), (.3, -.62), (.42, -.12), (.58, .26), (.46, .74)])
flame.poly((255, 140, 30), [(0, .88), (-.34, .66), (-.38, .26), (-.18, .12), (.02, -.5), (.14, -.02), (.3, .02), (.36, .4), (.3, .7)], edge=0)
save("season-flame", flame.poly((255, 226, 120), [(0, .84), (-.18, .62), (-.12, .34), (.03, .04), (.16, .38), (.18, .64)], edge=0))

# Love
paper, wax = (252, 236, 214), (212, 34, 58)
for name, seal, tone in (("love-letter", wax, paper), ("love-letter-bad", (76, 168, 52), (226, 226, 190))):
    letter = Art().poly(tone, [(-.88, -.5), (.88, -.5), (.88, .6), (-.88, .6)]).line((206, 176, 150), [(-.8, .52), (-.16, .06)], .035, edge=0, light=0).line((206, 176, 150), [(.8, .52), (.16, .06)], .035, edge=0, light=0)
    letter.poly(tuple(int(c * .95) for c in tone), [(-.86, -.48), (.86, -.48), (0, .26)], edge=.025)
    save(name, letter.disc(seal, 0, .1, .25).poly(tuple(min(255, int(c * 1.3) + 20) for c in seal), [(x * .15, y * .15 + .11) for x, y in heart], edge=0) if name == "love-letter" else letter.disc(seal, 0, .1, .25).disc((30, 60, 24), -.08, .07, .045, edge=0).disc((30, 60, 24), .08, .07, .045, edge=0).line((30, 60, 24), [(-.07, .21), (.07, .21)], .035, edge=0))
rose = Art().line((62, 128, 58), [(0, .9), (.03, 0)], .1).poly((82, 152, 70), [(.02, .5), (.44, .2), (.36, .52)]).disc((206, 30, 52), 0, -.34, .5, .46)
save("love-rose", rose.disc((238, 70, 90), -.06, -.4, .33, .28, edge=.02).disc((180, 20, 44), .02, -.42, .16, .13, edge=.015))
save("love-chocolate", Art().poly((112, 62, 38), [(x * .95, y * .95) for x, y in heart]).line((236, 170, 160), [(-.5, -.3), (-.2, .1), (.1, -.24), (.4, .1), (.56, -.24)], .09, edge=.01))
save("love-arrow", Art().line(GOLD, [(-.6, .6), (.42, -.42)], .1).poly((236, 60, 86), [(x * .34 + .5, y * .34 - .5) for x, y in heart]).line((250, 240, 236), [(-.86, .5), (-.56, .56)], .13).line((250, 240, 236), [(-.5, .86), (-.56, .56)], .13))
band = Art()
band.shape(GOLD, lambda d: d.ellipse(band.at((-.58, -.3), (.58, .86)), outline=255, width=int(.17 * BIG / 2)))
save("love-ring", band.poly((120, 210, 255), [(-.3, -.6), (0, -.9), (.3, -.6), (0, -.2)]).poly((220, 246, 255), [(-.16, -.6), (0, -.8), (.04, -.56)], edge=0))
save("love-link", Art(.09).disc(GOLD, 0, 0, .68), 32)
save("love-gas", glow((120, 196, 60), .72))
# The approved teddy bear, ears and all, as one gift.
draft = "Assets_Draft/Seasons/love/"
if os.path.exists(draft + "love-face.tga"):
    face, crown = (Image.open(draft + name + ".tga").convert("RGBA") for name in ("love-face", "love-hat"))
    bear = Image.new("RGBA", (256, 256))
    # As the figure wore them: ears 1.9 x the head's radius wide, 1.42 above its centre.
    part = crown.resize((139, 139), Image.LANCZOS)
    bear.paste(part, (128 - 70, 150 - 104 - 69))
    bear.alpha_composite(face.resize((146, 146), Image.LANCZOS), (128 - 73, 150 - 73))
    box = bear.getbbox()
    side = max(box[2] - box[0], box[3] - box[1]) + 8
    middle = ((box[0] + box[2]) // 2, (box[1] + box[3]) // 2)
    save("love-bear", bear.crop((middle[0] - side // 2, middle[1] - side // 2, middle[0] + side // 2, middle[1] + side // 2)))

# Lunar
eyes = Art(0)
for side in (-1, 1):
    eyes.poly((150, 10, 10), [(side * .1, .3), (side * .3, -.42), (side * .94, -.86), (side * .84, .1), (side * .5, .56)], light=0).poly((255, 90, 20), [(side * .2, .2), (side * .36, -.26), (side * .82, -.6), (side * .72, .06), (side * .48, .38)], light=0)
    eyes.poly((255, 226, 110), [(side * .44, .24), (side * .5, -.36), (side * .58, -.4), (side * .6, .14)], light=0)
save("lunar-eyes", eyes.image.filter(ImageFilter.GaussianBlur(5)), (128, 64))
coin = Art().disc(GOLD, 0, 0, .86).disc((206, 146, 44), 0, 0, .66, edge=.02).disc((248, 208, 100), 0, 0, .6, edge=0)
save("lunar-coin", coin.poly((120, 76, 20), [(-.2, -.2), (.2, -.2), (.2, .2), (-.2, .2)], edge=.02).line((190, 130, 36), [(0, -.5), (0, -.36)], .1, edge=0).line((190, 130, 36), [(0, .5), (0, .36)], .1, edge=0), 64)

# Noblegarden
tuft = Art()
for x, top, width, color in ((-.4, -.3, .15, (74, 142, 56)), (.42, -.2, .15, (70, 136, 54)), (-.18, -.76, .17, (100, 172, 68)), (.2, -.62, .17, (92, 162, 62)), (.02, -.92, .17, (120, 190, 78))):
    tuft.poly(color, [(x * .7 - width, .94), (x * 1.1 - width * .5, .1), (x * 1.7, top), (x * 1.1 + width * .6, .16), (x * .7 + width, .94)], edge=.03)
save("noblegarden-tuft", tuft)
basket = Art()
basket.shape((176, 116, 58), lambda d: d.arc(basket.at((-.62, -.94), (.62, .7)), 180, 360, fill=255, width=int(.13 * BIG / 2)))
basket.disc((120, 78, 40), 0, -.04, .8, .2).poly((196, 136, 70), [(-.82, -.04), (.82, -.04), (.6, .86), (-.6, .86)])
for row in range(4):
    for column in range(-3, 4):
        basket.disc(((222, 166, 92), (170, 112, 54))[(row + column) % 2], column * (.22 - row * .012), .12 + row * .2, .12, .085, edge=.012)
save("noblegarden-basket", basket.line((150, 200, 110), [(-.8, -.02), (.8, -.02)], .16))
duck = Art().poly((250, 206, 60), [(-.9, -.1), (-.5, .1), (-.5, .4)]).disc((255, 220, 84), -.1, .3, .62, .44).disc((255, 226, 100), .4, -.34, .38).poly((240, 130, 30), [(.68, -.42), (.98, -.24), (.68, -.12)])
duck.disc((26, 24, 30), .5, -.4, .07, edge=0).line((120, 70, 20), [(.36, -.62), (.6, -.5)], .06, edge=0).poly((240, 190, 50), [(-.5, .1), (.16, .14), (-.06, .5), (-.44, .46)], edge=.025)
save("noblegarden-duck", duck.line((240, 130, 30), [(-.14, .7), (-.2, .9)], .08).line((240, 130, 30), [(.12, .7), (.08, .9)], .08))
save("noblegarden-feather", Art().poly((255, 250, 236), [(-.8, .7), (-.6, .1), (0, -.5), (.76, -.8), (.6, -.1), (.1, .5), (-.5, .62)]).line((200, 190, 180), [(-.8, .8), (.5, -.55)], .05, edge=0), 64)
rabbit = Art().disc((255, 250, 246), -.78, .3, .16).disc((226, 206, 194), -.2, .34, .6, .42).disc((238, 222, 212), .42, -.14, .36, .33)
for x in (.1, .3):
    rabbit.poly((238, 222, 212), [(x + .1, -.36), (x - .34, -.92), (x - .1, -.96), (x + .24, -.42)]).poly((250, 180, 190), [(x + .08, -.46), (x - .2, -.82), (x + .16, -.5)], edge=0)
save("noblegarden-rabbit", rabbit.disc((30, 26, 34), .52, -.2, .06, edge=0).disc((246, 130, 150), .76, -.06, .06, .05, edge=0).disc((238, 222, 212), -.4, .62, .32, .16).disc((238, 222, 212), .3, .66, .2, .12))

# Children
kite = Art().poly((236, 70, 74), [(0, -.94), (.66, -.2), (0, .94), (-.66, -.2)]).poly((255, 206, 70), [(0, -.86), (.58, -.2), (0, -.2)], edge=.015).poly((74, 160, 236), [(0, -.2), (-.58, -.2), (0, .82)], edge=.015)
save("children-kite", kite.line((110, 66, 40), [(0, -.88), (0, .86)], .045, edge=0).line((110, 66, 40), [(-.6, -.2), (.6, -.2)], .045, edge=0))
save("children-reel", Art().line(WOOD, [(-.86, 0), (.86, 0)], .2).poly((250, 244, 230), [(-.42, -.46), (.42, -.46), (.42, .46), (-.42, .46)]).line((190, 180, 170), [(-.4, -.2), (.4, -.12)], .04, edge=0).line((190, 180, 170), [(-.4, .1), (.4, .2)], .04, edge=0).line((236, 70, 74), [(-.46, -.56), (-.46, .56)], .2).line((236, 70, 74), [(.46, -.56), (.46, .56)], .2))
save("children-bow", Art().poly((255, 255, 255), [(0, 0), (-.84, -.54), (-.84, .54)]).poly((240, 240, 240), [(0, 0), (.84, -.54), (.84, .54)]).disc((225, 225, 225), 0, 0, .2), 64)
save("children-bead", Art(0).disc((250, 246, 236), 0, 0, .6), 16)
save("children-star", Art().poly((255, 255, 255), star(.94, .42)).poly((232, 232, 238), [(0, 0), (0, -.88), (.25, -.34), (.8, -.28)], edge=0))
balloon = Art().line((236, 236, 236), [(0, .5), (.06, .94)], .03, edge=0).poly((225, 225, 225), [(-.1, .58), (.1, .58), (0, .44)])
save("children-balloon", balloon.disc((250, 250, 250), 0, -.18, .6, .7).disc((255, 255, 255), -.22, -.44, .13, .2, edge=0))
ship = Art().poly((236, 70, 74), [(-.94, -.5), (-.6, -.24), (-.94, 0)]).disc((250, 206, 80), .04, -.2, .88, .44)
ship.poly((236, 70, 74), [(-.3, -.62), (.0, -.64), (.0, .24), (-.3, .22)], edge=.015).poly((74, 160, 236), [(.36, -.6), (.6, -.52), (.6, .12), (.36, .2)], edge=.015).poly(WOOD, [(-.34, .36), (.4, .36), (.28, .72), (-.24, .72)])
for x in (-.12, .06, .24):
    ship.disc((255, 240, 180), x, .5, .07, edge=.012)
save("children-zeppelin", ship, 256)

# Midsummer
torch = Art().line(WOOD, [(0, .94), (0, .06)], .17).line((110, 66, 36), [(-.1, .1), (.1, .2)], .06, edge=0).poly((206, 160, 84), [(-.2, .12), (-.24, -.16), (.24, -.16), (.2, .12)])
save("midsummer-torch", torch.poly((226, 66, 16), [(-.3, -.12), (-.38, -.42), (-.12, -.56), (0, -.96), (.16, -.6), (.38, -.44), (.3, -.12)]).poly((255, 190, 60), [(-.16, -.14), (-.18, -.36), (.02, -.68), (.18, -.36), (.16, -.14)], edge=0))
logs = Art()
for a, b in (((-.86, .74), (.6, .3)), ((.86, .74), (-.6, .3)), ((-.9, .84), (.9, .84))):
    logs.line((126, 76, 42), [a, b], .24).disc((214, 160, 96), a[0], a[1], .1, edge=.015)
save("midsummer-logs", logs)
ice = Art()
for x, top, width in ((-.62, -.2, .28), (.62, -.1, .28), (-.3, -.66, .32), (.34, -.54, .32), (0, -.9, .34)):
    ice.poly((150, 214, 250, 225), [(x - width, .84), (x - width * .6, top + .3), (x, top), (x + width * .7, top + .36), (x + width, .84)], edge=.025).poly((232, 250, 255, 220), [(x - width * .5, .7), (x - width * .4, top + .4), (x, top + .1), (x - width * .05, .7)], edge=0)
save("midsummer-ice", ice)

# Harvest
stalk = Art().line((206, 158, 66), [(0, .96), (.02, .2), (.08, -.3)], .07).line((220, 176, 84), [(0, .5), (-.3, .16)], .06)
for step in range(5):
    for side in (-1, 1):
        stalk.disc((240, 190, 84), .09 + side * .13, -.78 + step * .17, .11, .14, edge=.03)
save("harvest-stalk", stalk.disc((246, 200, 96), .09, -.9, .1, .1))
sheaf = Art()
for x in range(-6, 7):
    sheaf.line((226 - abs(x) * 6, 176 - abs(x) * 6, 80), [(x * .13, -.72 + abs(x) * .05), (x * .045, .14), (x * .1, .92)], .09, edge=.02).disc((246, 202, 100), x * .135, -.74 + abs(x) * .05, .09, .17, edge=.02)
save("harvest-sheaf", sheaf.line((182, 52, 44), [(-.32, .14), (0, .22), (.32, .14)], .16))
doll = Art().poly((232, 184, 88), [(-.1, -.1), (.1, -.1), (.56, .92), (-.56, .92)]).line((236, 190, 96), [(-.7, .2), (0, -.02), (.7, .2)], .17).disc((244, 202, 108), 0, -.46, .28, .3)
for x in (-.3, -.1, .1, .3):
    doll.line((190, 138, 56), [(x * .3, .1), (x * 1.3, .86)], .03, edge=0)
doll.line((244, 202, 108), [(-.1, -.72), (-.24, -.96)], .08).line((244, 202, 108), [(.1, -.72), (.24, -.96)], .08).line((244, 202, 108), [(0, -.74), (0, -.98)], .08)
save("harvest-dolly", doll.line((182, 52, 44), [(-.16, .02), (.16, .02)], .13).disc((206, 62, 50), -.24, -.66, .09, edge=.015).disc((255, 220, 90), 0, -.72, .09, edge=.015).disc((90, 130, 210), .24, -.66, .09, edge=.015))
save("harvest-straw", Art().line((240, 196, 92), [(-.8, .3), (.8, -.3)], .16), 64)

# Pirates
gun = Art().poly((62, 66, 80), [(-.2, -.9), (.2, -.9), (.29, .4), (.2, .62), (-.2, .62), (-.29, .4)], light=.6).line((92, 98, 116), [(-.2, -.84), (.2, -.84)], .12).line((92, 98, 116), [(-.25, -.1), (.25, -.1)], .1).line((92, 98, 116), [(-.28, .36), (.28, .36)], .1)
save("pirates-cannon", gun.disc((62, 66, 80), 0, .72, .12))
save("pirates-carriage", Art().poly(WOOD, [(-.8, .5), (-.6, -.2), (.6, -.2), (.8, .5)]).disc((104, 62, 34), -.46, .5, .38).disc((104, 62, 34), .46, .5, .38).disc((176, 116, 62), -.46, .5, .26, edge=.02).disc((176, 116, 62), .46, .5, .26, edge=.02).disc((62, 66, 80), -.46, .5, .1, edge=.01).disc((62, 66, 80), .46, .5, .1, edge=.01))
boat = Art().line((110, 70, 38), [(-.3, .5), (-.3, -.8)], .06).line((110, 70, 38), [(.24, .5), (.24, -.92)], .06)
boat.poly((240, 230, 206), [(-.62, -.62), (-.06, -.62), (.02, .1), (-.64, .12)]).poly((248, 240, 220), [(-.04, -.72), (.54, -.72), (.66, .08), (-.02, .1)]).poly((40, 38, 50), [(.24, -.96), (.56, -.88), (.24, -.78)], edge=.02)
boat.disc((60, 54, 66), .28, -.34, .13, edge=.01).disc((248, 240, 220), .23, -.36, .035, edge=0).disc((248, 240, 220), .33, -.36, .035, edge=0)
boat.poly((140, 82, 42), [(-.92, .16), (-.66, .24), (.6, .24), (.98, .06), (.72, .84), (-.66, .84)]).line(GOLD, [(-.82, .36), (.0, .42), (.86, .28)], .06, edge=.01)
for x in (-.46, -.12, .22, .54):
    boat.disc(DARK, x, .58, .07, edge=.01)
save("pirates-ship", boat, 256)
chest = Art().poly((142, 84, 42), [(-.8, .0), (.8, .0), (.74, .8), (-.74, .8)]).shape(GOLD, lambda d: d.ellipse(Art().at((-.66, -.28), (.66, .3)), fill=255))
for x, y in ((-.4, -.12), (0, -.2), (.4, -.1), (-.2, .02), (.22, .02)):
    chest.disc((255, 220, 110), x, y, .16, edge=.015)
chest.poly((142, 84, 42), [(-.8, .14), (.8, .14), (.74, .8), (-.74, .8)]).poly((170, 104, 54), [(-.8, -.34), (-.66, -.8), (.66, -.8), (.8, -.34)])
save("pirates-chest", chest.line((92, 98, 116), [(-.5, .2), (-.48, .76)], .1, edge=.015).line((92, 98, 116), [(.5, .2), (.48, .76)], .1, edge=.015).disc(GOLD, 0, .34, .15))
save("pirates-smoke", glow((226, 222, 216), .72), 64)
save("pirates-plank", Art().poly((166, 104, 56), [(-.86, -.1), (.7, -.4), (.9, .04), (-.7, .36)]).line((116, 70, 38), [(-.6, .08), (.6, -.14)], .04, edge=0), 64)

# Brewfest. The mug is empty glass; the game pours.
mug = Art(.05)
mug.shape((196, 214, 226, 235), lambda d: d.arc(mug.at((.28, -.36), (.92, .5)), 260, 100, fill=255, width=int(.13 * BIG / 2)))
mug.poly((206, 226, 240, 70), [(-.72, -.72), (.42, -.72), (.36, .86), (-.66, .86)], edge=0)
for a, b in (((-.72, -.76), (-.66, .84)), ((.42, -.76), (.36, .84)), ((-.66, .84), (.36, .84))):
    mug.line((206, 224, 236), [a, b], .09, edge=.03)
save("brewfest-mug", mug.line((255, 255, 255, 170), [(-.52, -.5), (-.49, .5)], .08, edge=0))
foam = Art()
for x, y, r in ((-.6, .2, .34), (.6, .2, .34), (-.3, -.1, .44), (.32, -.12, .44), (0, .2, .5)):
    foam.disc((255, 250, 234), x, y, r, edge=.03, light=.15)
save("brewfest-foam", foam, 64)
keg = Art().poly((110, 68, 36), [(-.8, .92), (-.5, .5), (-.3, .5), (-.5, .92)]).poly((110, 68, 36), [(.8, .92), (.5, .5), (.3, .5), (.5, .92)]).poly((168, 104, 50), [(-.72, -.62), (.6, -.62), (.76, -.06), (.6, .5), (-.72, .5), (-.86, -.06)])
for y in (-.34, -.06, .22):
    keg.line((122, 74, 36), [(-.8, y), (.7, y)], .03, edge=0)
save("brewfest-keg", keg.line(GOLD, [(-.5, -.6), (-.56, -.06), (-.5, .48)], .12, edge=.02).line(GOLD, [(.34, -.6), (.42, -.06), (.34, .48)], .12, edge=.02).line((214, 176, 90), [(.7, .1), (.94, .1), (.94, .36)], .13).line((214, 176, 90), [(.84, -.12), (.84, .06)], .09))
save("brewfest-mat", Art().disc((178, 128, 76), 0, 0, .92).disc((236, 214, 168), 0, 0, .74, edge=.02).disc((74, 132, 70), 0, 0, .34, edge=.02))
save("brewfest-shard", Art().poly((220, 238, 250, 220), [(-.7, .5), (-.1, -.8), (.7, .3), (.1, .7)]), 64)
elekk = Art().disc((244, 140, 190), -.24, -.04, .58, .46)
for x in (-.6, -.3, .06):
    elekk.line((236, 124, 178), [(x, .3), (x, .8)], .2)
elekk.disc((248, 156, 202), .42, -.22, .36, .34).line((248, 156, 202), [(.66, -.1), (.8, .3), (.7, .58), (.86, .66)], .15).disc((232, 110, 166), .16, -.24, .24, .32).line((255, 246, 226), [(.6, .06), (.86, .18), (.96, .02)], .07)
save("brewfest-elekk", elekk.disc((40, 26, 44), .54, -.3, .06, edge=0).line((236, 124, 178), [(-.8, -.1), (-.92, .22)], .06))

# Halloween
rider = Art(.03)
night, bone = (62, 46, 92), (92, 72, 130)
rider.poly(night, [(-.86, .02), (-.6, -.12), (.3, -.1), (.62, -.46), (.8, -.5), (.98, -.24), (.9, -.14), (.72, -.2), (.56, .14), (.3, .3), (-.6, .28)])
for points in ([(-.56, .2), (-.8, .52), (-.96, .5)], [(-.42, .24), (-.6, .62), (-.42, .8)], [(.28, .22), (.56, .44), (.8, .36)], [(.16, .24), (.3, .6), (.14, .78)]):
    rider.line(night, points, .1)
rider.poly((60, 200, 130), [(-.8, .0), (-.98, .2), (-.9, -.2), (-.7, -.1)], edge=0).poly((60, 200, 130), [(.6, -.46), (.4, -.42), (.24, -.12), (.36, -.1)], edge=0)
rider.poly((130, 40, 60), [(-.16, -.6), (-.66, -.36), (-.9, .1), (-.5, -.02), (-.1, -.08)]).poly(bone, [(-.2, -.62), (.12, -.62), (.16, -.06), (-.2, -.06)]).line(bone, [(.06, -.5), (.3, -.62), (.4, -.76)], .1).line(night, [(.0, -.04), (.08, .28)], .12)
rider.disc((240, 126, 28), .44, -.84, .17, .14).disc((255, 224, 90), .39, -.86, .035, edge=0).disc((255, 224, 90), .5, -.86, .035, edge=0).line((255, 224, 90), [(.38, -.78), (.5, -.78)], .03, edge=0).disc((255, 60, 30), .84, -.36, .035, edge=0)
save("halloween-horseman", rider, 256)
pail = Art()
pail.shape((120, 124, 138), lambda d: d.arc(pail.at((-.58, -.96), (.58, .4)), 180, 360, fill=255, width=int(.07 * BIG / 2)))
save("halloween-bucket", pail.poly((150, 156, 172), [(-.74, -.26), (.74, -.26), (.54, .86), (-.54, .86)]).disc((96, 170, 236), 0, -.26, .72, .2).disc((190, 226, 255), -.2, -.3, .26, .06, edge=0).line((104, 110, 126), [(-.66, .2), (.66, .2)], .07, edge=0))
save("halloween-candy", Art().poly((255, 255, 255), [(-.3, 0), (-.9, -.44), (-.8, .44)]).poly((255, 255, 255), [(.3, 0), (.9, -.44), (.8, .44)]).disc((255, 255, 255), 0, 0, .46).line((210, 210, 216), [(-.2, -.3), (.16, .32)], .1, edge=0), 64)

# Day of the Dead
table = Art()
for y, half, color in ((.62, .92, (184, 44, 110)), (.22, .68, (226, 120, 40)), (-.14, .44, (74, 150, 170))):
    table.poly(color, [(-half, y - .26), (half, y - .26), (half, y + .32), (-half, y + .32)])
    for x in range(int(half * 10) // 2 * 2 + 1):
        place = -half + .06 + x * (2 * half - .12) / (int(half * 10) // 2 * 2)
        table.petals((250, 150, 30), place, y - .24, 6, .055, .045, edge=.01)
for x in range(-4, 5):
    table.poly((255, 246, 230), [(x * .2 - .07, .5), (x * .2 + .07, .5), (x * .2, .64)], edge=0)
table.shape((120, 60, 34), lambda d: d.arc(table.at((-.4, -.98), (.4, -.02)), 180, 360, fill=255, width=int(.09 * BIG / 2))).petals((250, 140, 26), 0, -.52, 9, .38, .1, edge=.02)
for index, y in ((-2, .24), (-1, .09), (0, -.06 - .24), (1, .09), (2, .24)):
    table.poly((250, 240, 214), [(index * .32 - .055, y), (index * .32 + .055, y), (index * .32 + .055, y + .22), (index * .32 - .055, y + .22)], edge=.02)
save("dead-altar", table, 256)
ghost = Art(.03).poly((190, 228, 246, 225), [(-.5, -.3), (-.3, -.72), (0, -.86), (.32, -.72), (.5, -.3), (.44, .3), (.6, .8), (.24, .56), (.04, .92), (-.2, .56), (-.56, .76), (-.42, .3)])
for side in (-1, 1):
    ghost.petals((236, 110, 170), side * .2, -.36, 6, .11, .065, edge=.008).disc((40, 40, 70), side * .2, -.36, .11, edge=0)
save("dead-spirit", ghost.poly((60, 60, 96), [(0, -.2), (-.05, -.1), (.05, -.1)], edge=0).line((60, 60, 96), [(-.18, .02), (0, .08), (.18, .02)], .035, edge=0).petals((250, 150, 30), 0, -.74, 7, .11, .07, edge=.01).disc((255, 200, 80), 0, -.74, .06, edge=0))
monarch = Art()
for side in (-1, 1):
    monarch.poly((240, 124, 24), [(side * .06, -.1), (side * .5, -.8), (side * .94, -.66), (side * .8, -.1), (side * .1, .12)], edge=.09).poly((246, 146, 40), [(side * .06, .08), (side * .7, .1), (side * .66, .6), (side * .3, .72)], edge=.08)
    for a, b in (((.1, -.02), (.56, -.62)), ((.12, .02), (.74, -.3)), ((.1, .14), (.5, .56))):
        monarch.line(DARK, [(side * a[0], a[1]), (side * b[0], b[1])], .05, edge=0)
save("dead-butterfly", monarch.line(DARK, [(0, -.4), (0, .5)], .12, edge=0).line(DARK, [(0, -.4), (-.14, -.7)], .03, edge=0).line(DARK, [(0, -.4), (.14, -.7)], .03, edge=0))

# Pilgrim
board = Art(.03).poly((236, 222, 194), [(-.98, -.6), (.98, -.6), (.98, .3), (-.98, .3)]).poly((168, 60, 44), [(-.98, -.6), (.98, -.6), (.98, -.36), (-.98, -.36)], edge=0)
for x in range(-9, 10):
    board.poly((214, 150, 70), [(x * .105 - .05, .06), (x * .105, -.06), (x * .105 + .05, .06), (x * .105, .18)], edge=0)
save("pilgrim-table", board.poly((120, 74, 40), [(-.9, .3), (-.84, .3), (-.84, .96), (-.9, .96)]).poly((120, 74, 40), [(.84, .3), (.9, .3), (.9, .96), (.84, .96)]), (256, 64))


def plate():
    return Art().disc((226, 226, 234), 0, .56, .94, .3).disc((250, 250, 252), 0, .5, .8, .22, edge=0)


roast = plate().disc((190, 104, 44), 0, .06, .66, .52).disc((222, 140, 66), -.12, -.1, .4, .28, edge=0)
for side in (-1, 1):
    roast.line((206, 122, 54), [(side * .4, .3), (side * .7, -.02)], .26).line((250, 240, 224), [(side * .74, -.08), (side * .86, -.26)], .12)
save("pilgrim-turkey", roast)
bowl = plate()
for x, y, r in ((-.4, .2, .28), (.4, .2, .28), (-.16, -.06, .32), (.2, -.04, .3), (0, .24, .34)):
    bowl.disc((206, 158, 92), x, y, r, r * .86, edge=.025)
for x, y in ((-.3, .1), (.1, -.14), (.36, .16), (0, .2), (-.1, -.2)):
    bowl.disc((96, 142, 62), x, y, .06, edge=0).disc((206, 70, 50), x + .14, y + .06, .05, edge=0)
save("pilgrim-stuffing", bowl)
sweet = plate()
for x, y, a in ((-.36, .22, .3), (.38, .22, -.3), (0, .02, .1)):
    sweet.line((232, 120, 44), [(x - .26, y + a * .3), (x + .26, y - a * .3)], .4).line((255, 176, 90), [(x - .16, y - .06 + a * .2), (x + .1, y - .1 - a * .1)], .1, edge=0)
save("pilgrim-potatoes", sweet)
berry = plate().disc((150, 14, 40), 0, .3, .64, .3)
for index in range(11):
    berry.disc((206, 30, 58), -.5 + index % 4 * .33 + (index // 4) * .14, .24 - index // 4 * .2, .17, edge=.025)
save("pilgrim-cranberry", berry)
pie = plate().poly((196, 120, 52), [(-.8, .1), (.8, .1), (.6, .52), (-.6, .52)]).disc((236, 168, 84), 0, .06, .84, .3)
for x in (-.44, 0, .44):
    pie.line((206, 104, 34), [(x - .14, .2), (x + .14, -.1)], .09, edge=0)
save("pilgrim-pie", pie.disc((255, 250, 240), 0, -.08, .2, .13))
splat = Art(.02).disc((255, 255, 255), 0, 0, .5, .42)
for index, (x, y) in enumerate(ring_of(9, .62, .3)):
    splat.line((255, 255, 255), [(0, 0), (x, y * .9)], .2, edge=.02).disc((255, 255, 255), x * (1.1 + index % 3 * .12), y * (1 + index % 2 * .2), .12 + index % 3 * .03, edge=.02)
save("pilgrim-splat", splat.disc((255, 255, 255), 0, 0, .46, .38, edge=0))
bird = Art()
for index in range(7):
    angle = math.pi * (.82 + index * .115)
    bird.line(((176, 62, 36), (226, 140, 44), (120, 66, 38))[index % 3], [(-.2, .24), (-.2 + .74 * math.cos(angle), .24 + .98 * math.sin(angle))], .24)
bird.disc((134, 82, 48), -.06, .26, .5, .42).disc((150, 94, 56), .5, -.24, .23).line((150, 94, 56), [(.3, .14), (.48, -.16)], .26).poly((248, 180, 60), [(.68, -.3), (.94, -.2), (.68, -.1)]).line((206, 44, 40), [(.66, -.1), (.68, .1)], .09)
save("pilgrim-bird", bird.disc((26, 24, 30), .56, -.28, .05, edge=0).line((236, 150, 50), [(-.12, .66), (-.16, .92)], .07).line((236, 150, 50), [(.12, .66), (.1, .92)], .07))
