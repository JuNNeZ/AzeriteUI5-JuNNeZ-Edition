"""Build Ember Tales' quest seal and Library section emblems from the GPT paintings.

Sources (unwired, kept): Assets_Draft/EmberTales/quest-seal.png and
library-section-emblems.png (3x3 sheet, cells in StorySection order; see
Docs/Ember Tales Art Brief - 2026-12-11.md).

Outputs in Tools/LocalAddOns/EmberTales/Media/:
  quest-seal.tga        64x64
  library-emblems.tga   256x256 atlas, 4x4 cells of 64px, cells 0-8 used, row-major

Scaling is done on premultiplied alpha, and fully transparent pixels get the colour of their
nearest painted neighbour, so the game's bilinear filtering cannot pull in the red matte
the paintings carry under alpha 0.
"""
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DRAFT = ROOT / "Assets_Draft" / "EmberTales"
MEDIA = ROOT / "Tools" / "LocalAddOns" / "EmberTales" / "Media"
ALPHA_FLOOR = 12  # below this the painting's matte is noise, not edge


def premultiplied_resize(image, size):
    pre = image.copy()
    px = pre.load()
    w, h = pre.size
    src = image.load()
    for y in range(h):
        for x in range(w):
            cr, cg, cb, ca = src[x, y]
            px[x, y] = (cr * ca // 255, cg * ca // 255, cb * ca // 255, ca)
    small = pre.resize(size, Image.LANCZOS)
    out = small.load()
    for y in range(size[1]):
        for x in range(size[0]):
            cr, cg, cb, ca = out[x, y]
            if ca == 0:
                out[x, y] = (0, 0, 0, 0)
            else:
                out[x, y] = (min(255, cr * 255 // ca), min(255, cg * 255 // ca), min(255, cb * 255 // ca), ca)
    return small


def bleed(image, passes=8):
    """Give alpha-0 pixels the colour of painted neighbours (alpha stays 0)."""
    image = image.copy()
    px = image.load()
    w, h = image.size
    filled = [[px[x, y][3] > 0 for x in range(w)] for y in range(h)]
    for _ in range(passes):
        updates = []
        for y in range(h):
            for x in range(w):
                if filled[y][x]:
                    continue
                total, n = [0, 0, 0], 0
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and filled[ny][nx]:
                            c = px[nx, ny]
                            total[0] += c[0]; total[1] += c[1]; total[2] += c[2]; n += 1
                if n:
                    updates.append((x, y, tuple(t // n for t in total)))
        if not updates:
            break
        for x, y, c in updates:
            px[x, y] = (c[0], c[1], c[2], 0)
            filled[y][x] = True
    return image


def clean(image):
    image = image.convert("RGBA")
    a = image.getchannel("A").point(lambda v: 0 if v < ALPHA_FLOOR else v)
    image.putalpha(a)
    return image


def bbox(image):
    return image.getchannel("A").point(lambda v: 255 if v >= 32 else 0).getbbox()


def square_crop(image, box, side):
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    left, top = round(cx - side / 2), round(cy - side / 2)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(image.crop((left, top, left + side, top + side)) if left >= 0 and top >= 0
                           and left + side <= image.width and top + side <= image.height
                           else _padded_crop(image, left, top, side))
    return canvas


def _padded_crop(image, left, top, side):
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(image, (-left, -top))
    return canvas


def save_tga(image, path):
    image.save(path, format="TGA", rle=False)
    print(f"wrote {path.relative_to(ROOT)} {image.size}")


def main():
    MEDIA.mkdir(parents=True, exist_ok=True)

    seal = clean(Image.open(DRAFT / "quest-seal.png"))
    box = bbox(seal)
    side = int(max(box[2] - box[0], box[3] - box[1]) * 1.04)
    seal = square_crop(seal, box, side)
    save_tga(bleed(premultiplied_resize(seal, (64, 64))), MEDIA / "quest-seal.tga")

    sheet = clean(Image.open(DRAFT / "library-section-emblems.png"))
    cell = sheet.width // 3
    cells, boxes = [], []
    for index in range(9):
        cx, cy = (index % 3) * cell, (index // 3) * cell
        piece = sheet.crop((cx, cy, cx + cell, cy + cell))
        cells.append(piece)
        boxes.append(bbox(piece))
    # One shared scale, so a book and a road keep their relative size.
    side = int(max(max(b[2] - b[0], b[3] - b[1]) for b in boxes) * 1.06)
    atlas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    for index, (piece, box) in enumerate(zip(cells, boxes)):
        icon = premultiplied_resize(square_crop(piece, box, side), (64, 64))
        atlas.alpha_composite(icon, ((index % 4) * 64, (index // 4) * 64))
    save_tga(bleed(atlas), MEDIA / "library-emblems.tga")
    return 0


if __name__ == "__main__":
    sys.exit(main())
