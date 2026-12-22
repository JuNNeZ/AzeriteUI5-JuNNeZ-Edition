from math import atan2, hypot, pi
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / "Assets"
SIZE = 256
CENTER = (SIZE - 1) / 2
LANCZOS = Image.Resampling.LANCZOS


def radial_texture():
    pixels = []
    for y in range(SIZE):
        for x in range(SIZE):
            radius = hypot(x - CENTER, y - CENTER)
            alpha = max(0, min(1, radius - 110, 122 - radius))
            bevel = max(0, 1 - abs(radius - 116) / 7)
            shade = round(135 + 120 * bevel)
            pixels.append((shade, shade, shade, round(alpha * 255)))
    ring = Image.new("RGBA", (SIZE, SIZE))
    ring.putdata(pixels)
    return ring


def tint(image, color):
    r, g, b, alpha = image.split()
    channels = [channel.point(lambda value: round(value * scale)) for channel, scale in zip((r, g, b), color)]
    return Image.merge("RGBA", (*channels, alpha))


def orb_asset(name, size, color=(1, 1, 1)):
    asset = Image.open(ASSETS / f"{name}.tga").convert("RGBA")
    return tint(asset.resize((size, size), LANCZOS), color)


def arc(ring, color, percent, reverse):
    direction = -1 if reverse else 1
    start = .5 + direction * .0125
    mask = Image.new("L", ring.size)
    mask.putdata([
        255 if ((atan2(x - CENTER, CENTER - y) / (2 * pi) - start) * direction % 1) < .475 * percent else 0
        for y in range(SIZE) for x in range(SIZE)
    ])
    result = tint(ring, color)
    result.putalpha(ImageChops.multiply(ring.getchannel("A"), mask))
    return result


def render(ring, health, mana, extra):
    canvas = Image.new("RGBA", (SIZE, SIZE))
    art_size = 288
    art_offset = (SIZE - art_size) // 2
    canvas.alpha_composite(orb_asset("orb-backdrop2", art_size), (art_offset, art_offset))
    fill_size = 184
    offset = (SIZE - fill_size) // 2
    fluid = Image.new("RGBA", (fill_size, fill_size))
    for name, color in [
        ("orb4", (.59, .06, .107)), ("orb3", (.66, .09, .12)),
        ("orb2", (.70, .108, .128)), ("orb1", (.88, .18, .16)),
    ]:
        layer = orb_asset(name, fill_size, color)
        if name in ("orb1", "orb2"):
            layer.putalpha(layer.getchannel("A").point(lambda value: round(value * .5)))
        fluid.alpha_composite(layer)
    surface = round(fill_size * (1 - health))
    if surface < fill_size:
        canvas.alpha_composite(fluid.crop((0, surface, fill_size, fill_size)),
                               (offset, offset + surface))
    for name in ("orb-glass", "orb-border"):
        canvas.alpha_composite(orb_asset(name, art_size), (art_offset, art_offset))
    for color, value, reverse in [
        ((.10, .16, .23), 1, False), ((.20, .13, .25), 1, True),
        ((.38, .77, 1), mana, False), ((.78, .54, .96), extra, True),
    ]:
        canvas.alpha_composite(arc(ring, color, value, reverse))
    return canvas.resize((128, 128), LANCZOS)


def main():
    ring = radial_texture()
    ring.save(HERE / "AzeriteOrbRingProof" / "Ring.tga")
    canvas = Image.new("RGBA", (650, 276), "#13171c")
    draw = ImageDraw.Draw(canvas)
    heading = ImageFont.load_default(size=20)
    label = ImageFont.load_default(size=15)
    draw.text((28, 22), "Azerite Health Orb", font=heading, fill="#ecedf0")
    draw.text((28, 54), "Health i kuglen. Mana og ekstra ressource langs kanten.",
              font=label, fill="#b9c3cf")
    for x, health, mana, extra in [(116, 1, 1, 1), (325, .75, .6, .25), (534, .28, .4, .75)]:
        canvas.alpha_composite(render(ring, health, mana, extra), (x - 64, 86))
        draw.text((x, 218), f"Health {health:.0%}", anchor="mt", font=label, fill="#f1a190")
        draw.text((x - 8, 248), f"Mana {mana:.0%}", anchor="rt", font=label, fill="#9adcf9")
        draw.text((x + 8, 248), f"Ekstra {extra:.0%}", anchor="lt", font=label, fill="#dfb2ff")
    canvas.convert("RGB").save(HERE / "Concept.png", optimize=True)


if __name__ == "__main__":
    main()
