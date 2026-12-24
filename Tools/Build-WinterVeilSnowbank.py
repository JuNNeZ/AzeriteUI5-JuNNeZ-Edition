"""Builds the settled snow and snowball art in Assets/WinterVeil.

Original procedural art. snowbank.tga is the strip settled snow is drawn with: the top edge is soft and lit, the body shades to blue, and the
grain tiles sideways, so neighbouring columns (Core/WinterVeilEffects.lua) show no seam.
Run from the addon root: python Tools/Build-WinterVeilSnowbank.py
"""
import math
import os
import random
import struct

WIDTH, HEIGHT = 64, 32
random.seed(20261223)
grain = [[random.uniform(-1, 1) for _ in range(WIDTH)] for _ in range(HEIGHT)]

pixels = bytearray()
for y in reversed(range(HEIGHT)):
    down = (y + .5) / HEIGHT
    for x in range(WIDTH):
        soft = sum(grain[(y + dy) % HEIGHT][(x + dx) % WIDTH] for dx in (-1, 0, 1) for dy in (0, 1)) / 6
        shade = max(0, down - .12) ** .8
        light = 1 + soft * .05 * min(1, down * 4)
        red, green, blue = (255 - 92 * shade) * light, (255 - 58 * shade) * light, (255 - 14 * shade) * light
        edge = min(1, down / .16)
        alpha = 255 * edge * edge * (3 - 2 * edge) * min(1, (1 - down) / .06 + .35)
        pixels += bytes(max(0, min(255, round(v))) for v in (blue, green, red, alpha))

# 32 bit uncompressed, rows from the bottom up, like the other exports.
header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, WIDTH, HEIGHT, 32, 8)
with open("Assets/WinterVeil/snowbank.tga", "wb") as target:
    target.write(header + pixels)
print("Assets/WinterVeil/snowbank.tga", WIDTH, HEIGHT)

# The snowball is two layers: a lumpy body that turns, and a shade that never does.
SIZE = 128
lumps = [(random.uniform(0, 6.283), random.uniform(.012, .03)) for _ in range(5)]
dents = [(random.uniform(-.8, .8), random.uniform(-.8, .8), random.uniform(.08, .24), random.uniform(-1, 1)) for _ in range(46)]


# Painted versions listed here are never overwritten by these placeholders.
PAINTED = "Assets_Draft/WinterVeil/painted.txt"
painted = open(PAINTED).read().split() if os.path.exists(PAINTED) else []


def save(name, shader):
    if name in painted:
        print("kept painted", name)
        return
    data = bytearray()
    for row in reversed(range(SIZE)):
        for column in range(SIZE):
            x, y = (column + .5) / SIZE * 2 - 1, (row + .5) / SIZE * 2 - 1
            red, green, blue, alpha = shader(x, y)
            data += bytes(max(0, min(255, round(v))) for v in (blue, green, red, alpha * 255))
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 8)
    with open("Assets/WinterVeil/" + name + ".tga", "wb") as target:
        target.write(head + data)
    print("Assets/WinterVeil/" + name + ".tga", SIZE, SIZE)


def body(x, y):
    angle, radius = math.atan2(y, x), math.hypot(x, y)
    edge = .9 + sum(size * math.sin((index + 3) * angle + phase) for index, (phase, size) in enumerate(lumps))
    tone = 0
    for dx, dy, reach, depth in dents:
        away = ((x - dx) ** 2 + (y - dy) ** 2) / reach ** 2
        if away < 6:
            tone += depth * math.exp(-away) * 15
    tone += random.uniform(-3, 3)
    return 240 + tone, 246 + tone * .8, 254 + tone * .3, max(0, min(1, (edge - radius) * SIZE / 5))


def shade(x, y):
    radius = math.hypot(x, y)
    away = math.hypot(x + .32, y + .36)
    return 74, 112, 172, max(0, min(1, (away - .35) / 1.15)) ** 1.4 * .82 * max(0, min(1, (.9 - radius) * SIZE / 5))


save("snowball", body)
save("snowball-shade", shade)


# The snowman's parts. All are drawn upright over the balls; the hat band is white, for tinting.
def mix(low, high, amount):
    return low + (high - low) * max(0, min(1, amount))


def cover(distance, soft=.03):
    return max(0, min(1, .5 - distance / soft))


def over(under, color, alpha):
    red, green, blue, below = under
    total = alpha + below * (1 - alpha)
    if total <= 0:
        return 0, 0, 0, 0
    parts = [(new * alpha + old * below * (1 - alpha)) / total for new, old in zip(color, (red, green, blue))]
    return parts[0], parts[1], parts[2], total


def coal(pixel, x, y, cx, cy, size):
    away = math.hypot(x - cx, y - cy)
    pixel = over(pixel, (24, 24, 30), cover(away - size))
    return over(pixel, (120, 126, 140), cover(math.hypot(x - cx + size * .3, y - cy + size * .35) - size * .22, .06) * .8)


def face(x, y):
    pixel = (0, 0, 0, 0)
    for cx, cy, size in ((-.27, -.2, .085), (.27, -.2, .085), (-.36, .24, .042), (-.2, .36, .045), (0, .41, .047),
                         (.2, .36, .045), (.36, .24, .042)):
        pixel = coal(pixel, x, y, cx, cy, size)
    # A carrot pointing at the viewer's right.
    along = (x + .04) / .62
    if -.05 < along < 1.05:
        half = .105 * (1 - max(0, along)) + .008
        tone = mix(255, 196, (y - .05 - along * .06) / half * .5 + .5)
        ring = 14 if int(along * 9) % 2 and along > .1 else 0
        distance = max(abs(y - .05 - along * .06) - half, -(x + .06), x - .58)
        pixel = over(pixel, (tone - ring, tone * .5 - ring, 34), cover(distance))
    return pixel


def buttons(x, y):
    pixel = (0, 0, 0, 0)
    for cy in (-.4, 0, .4):
        pixel = coal(pixel, x, y, .02 * math.sin(cy * 9), cy, .075)
    return pixel


def segment(x, y, ax, ay, bx, by):
    along = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)))
    return math.hypot(x - ax - (bx - ax) * along, y - ay - (by - ay) * along), along


def arm(x, y):
    pixel = (0, 0, 0, 0)
    for ax, ay, bx, by, thick in ((-.95, .5, .35, -.2, .075), (.35, -.2, .88, -.72, .05), (.35, -.2, .92, -.22, .045),
                                  (.05, -.04, .2, -.5, .04)):
        away, along = segment(x, y, ax, ay, bx, by)
        thick *= 1 - along * .45
        light = 1.25 if y < ay + (by - ay) * along else .8
        pixel = over(pixel, (98 * light, 66 * light, 42 * light), cover(away - thick, .035))
    return pixel


def hat(x, y):
    pixel = (0, 0, 0, 0)
    brim = (x / .92) ** 2 + ((y - .62) / .17) ** 2
    light = mix(92, 28, x * .6 + .5)
    pixel = over(pixel, (light * .8, light * .82, light), cover((brim - 1) * .15))
    half = .56 - (y + .85) * .05
    body = max(abs(x) - half, -.82 - y, y - .62)
    pixel = over(pixel, (light, light * 1.02, light * 1.2), cover(body))
    top = (x / .56) ** 2 + ((y + .8) / .1) ** 2
    return over(pixel, (light * 1.35, light * 1.4, light * 1.6), cover((top - 1) * .1))


def band(x, y):
    curve = y - .06 * (1 - (x / .56) ** 2)
    light = mix(255, 150, x * .7 + .5)
    return light, light, light, cover(max(abs(x) - .5, .22 - curve, curve - .47))


for name, shader in (("snowman-face", face), ("snowman-buttons", buttons), ("snowman-arm", arm), ("snowman-hat", hat), ("snowman-band", band)):
    save(name, shader)


# New Year. The painted versions are asked for in Docs/New Year Art - Codex Prompt - 2026-12-23.md.
def spark(x, y):
    away = math.hypot(x, y)
    core = math.exp(-(away / .16) ** 2)
    halo = math.exp(-(away / .42) ** 2) * .45
    rays = math.exp(-(min(abs(x), abs(y)) / .045) ** 2) * max(0, 1 - away) ** 2 * .7
    return 255, 255, 255, min(1, core + halo + rays) * max(0, min(1, (1 - away) * 4))


def flash(x, y):
    away = math.hypot(x, y)
    return 255, 255, 255, max(0, 1 - away) ** 2 * .9


def rocket(x, y):
    pixel = (0, 0, 0, 0)
    pixel = over(pixel, (126, 88, 52), cover(max(abs(x) - .035, .1 - y, y - .95)))
    red = mix(232, 128, x * 2.4 + .5)
    stripe = int((y + x * .8 + 1) * 6) % 2
    pixel = over(pixel, (red, red * .82 if stripe else red * .16, red * .7 if stripe else red * .14), cover(max(abs(x) - .17, -.5 - y, y - .32)))
    tip = .25 * (y + .95) / .45
    pixel = over(pixel, (mix(255, 190, x * 2 + .5), mix(214, 130, x * 2 + .5), 62), cover(max(abs(x) - tip, -.95 - y, y + .48)))
    return pixel


def confetti(x, y):
    # Four white scraps in one file, for tinting: square, strip, disc and curl.
    column, line = x > 0, y > 0
    u, v = (x % 1 - .5) * 2, (y % 1 - .5) * 2
    if not column and not line:
        distance = max(abs(u) - .55, abs(v) - .5)
    elif column and not line:
        distance = max(abs(u + v * .15) - .24, abs(v) - .74)
    elif not column:
        distance = math.hypot(u, v) - .52
    else:
        distance = abs(u - .3 * math.sin(v * 4.2)) - .17 if abs(v) < .78 else 1
    light = mix(255, 190, (u + v) * .4 + .5)
    return light, light, light, cover(distance, .12)


def party(x, y):
    # Bottom of the cone sits where the brim of the other hat does.
    pixel = (0, 0, 0, 0)
    along = (y + .74) / 1.4
    if 0 <= along <= 1.08:
        half = .56 * along
        turn = int((along * 5.2 + x * .9) + 10) % 3
        base = ((214, 44, 60), (246, 196, 62), (48, 120, 214))[turn]
        light = mix(1.14, .62, x / max(.08, half) * .5 + .5)
        curve = y - .66 - .08 * (1 - min(1, (x / .56) ** 2))
        pixel = over(pixel, tuple(min(255, c * light) for c in base), cover(max(abs(x) - half, curve)))
        pixel = over(pixel, (250, 226, 130), cover(max(abs(x) - .58, abs(curve + .03) - .045)))
    for index in range(16):
        angle = index * math.pi / 8
        away, reach = segment(x, y, 0, -.76, .19 * math.cos(angle), -.76 + .19 * math.sin(angle))
        shade_ = 255 if index % 2 else 226
        pixel = over(pixel, (shade_, shade_ * .9, 120), cover(away - .045 * (1 - reach * .5)))
    return pixel



for name, shader in (("newyear-spark", spark), ("newyear-flash", flash), ("newyear-rocket", rocket),
                     ("newyear-confetti", confetti), ("snowman-partyhat", party)):
    save(name, shader)
