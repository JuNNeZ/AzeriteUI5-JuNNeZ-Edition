"""Export the retained Winter Veil sprites and paint the menu's rim frost."""
import hashlib
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Assets_Draft/WinterVeil"
OUTPUT = ROOT / "Assets/WinterVeil"
# Unwired alternates stay out of the shipped folder (AGENTS.md: Assets_Draft).
DRAFT = {"merchant"}
# The generated sheets carry faint gutter noise (alpha 1-8/255) that reaches
# the cell edges. Bounds from every non-zero pixel made the painting a small,
# off-centre part of each canvas, so the crop ignores alpha at or below this.
BOUNDS_ALPHA = 8
SHEETS = {
    "a": (("holly", 128, 120), ("lantern", 64, 60),
          ("merchant", 128, 120), ("gift-sled", 128, 120)),
    "b": (("frost-sigil", 256, 248), ("flake", 32, 30),
          ("flake-soft", 32, 30), ("flakes", 64, 60)),
    "c": (("winter-host-alliance", 128, 120), ("winter-host-horde", 128, 120)),
}


def threshold_bounds(alpha, level):
    return alpha.point(lambda value: 255 if value > level else 0).getbbox()


def paint_menu_frost():
    """Paint granular rime and short feather crystals along an uneven edge."""
    rng = random.Random(211216)
    width, height, samples = 256, 32, 3
    alpha = Image.new("L", (width * samples, height * samples))
    draw = ImageDraw.Draw(alpha)

    def point(x, y):
        return (round(x * samples), round(y * samples))

    def ridge(x):
        return 24 + 1.7 * math.sin(x / 11) + 1.2 * math.sin(x / 4.7)

    def taper(x):
        return min(1, x / 22, (width - x) / 26)

    for _ in range(1650):
        x = rng.uniform(3, width - 3)
        y = ridge(x) + rng.gauss(0, 1.55)
        radius = rng.uniform(.16, .91)
        draw.ellipse(
            (point(x - radius, y - radius), point(x + radius, y + radius)),
            fill=round(rng.uniform(75, 235) * taper(x)),
        )

    for x in range(7, width - 6, 3):
        x += rng.uniform(-1.5, 1.5)
        y = ridge(x)
        length = rng.uniform(3, 18) * taper(x)
        lean = rng.uniform(-.75, .75)
        opacity = round(rng.uniform(115, 245) * taper(x))
        draw.line((point(x, y), point(x + lean * length, y - length)), fill=opacity, width=2)
        for at in (.22, .39, .58, .77):
            root_x = x + lean * length * at
            root_y = y - length * at
            for side in (-1, 1):
                reach = rng.uniform(.16, .32) * length * (1 - at)
                tip = point(root_x + side * reach + lean, root_y - reach * 1.1)
                draw.line((point(root_x, root_y), tip), fill=opacity, width=1)

    frost = Image.new("RGBA", (width, height), (210, 234, 249, 0))
    frost.putalpha(alpha.resize((width, height), Image.Resampling.LANCZOS))
    return frost


def build():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    manifests = {OUTPUT: {"bounds_alpha": BOUNDS_ALPHA, "sprites": {}},
                 SOURCE: {"bounds_alpha": BOUNDS_ALPHA, "sprites": {}}}
    for sheet, exports in SHEETS.items():
        path = SOURCE / f"sheet-{sheet}-source.png"
        source_hash = hashlib.sha256(path.read_bytes()).hexdigest()
        with Image.open(path) as source:
            width, height = source.size
            rows = len(exports) // 2
            cell = width // 2
            if source.mode != "RGBA" or width % 2 or height != rows * cell:
                raise ValueError(f"{path.name}: expected a 2-by-{rows} RGBA atlas with square cells")
            for index, (name, dimension, fit) in enumerate(exports):
                row, column = divmod(index, 2)
                x, y = column * cell, row * cell
                quadrant = (x, y, x + cell, y + cell)
                tile = source.crop(quadrant)
                alpha = tile.getchannel("A")
                if alpha.getbbox() is None or alpha.getextrema()[0] != 0:
                    raise ValueError(f"{name}: expected isolated artwork on transparency")
                # Ignore one-step alpha quantization noise for the seam check only.
                visible = threshold_bounds(alpha, 1)
                if not visible or 0 in visible[:2] or cell in visible[2:]:
                    raise ValueError(f"{name}: sprite reaches a quadrant boundary")
                bounds = threshold_bounds(alpha, BOUNDS_ALPHA)
                painting = tile.crop(bounds)
                scale = fit / max(painting.size)
                size = tuple(max(1, round(length * scale)) for length in painting.size)
                offset = tuple((dimension - length) // 2 for length in size)
                canvas = Image.new("RGBA", (dimension, dimension))
                canvas.paste(painting.resize(size, Image.Resampling.LANCZOS), offset)
                folder = SOURCE if name in DRAFT else OUTPUT
                export = folder / f"{name}.tga"
                canvas.save(export, compression=None)
                manifests[folder]["sprites"][name] = {
                    "source": path.name,
                    "source_sha256": source_hash,
                    "quadrant": quadrant,
                    "alpha_bounds": bounds,
                    "scale": scale,
                    "size": size,
                    "offset": offset,
                    "canvas": canvas.size,
                    "sha256": hashlib.sha256(export.read_bytes()).hexdigest(),
                }
    frost = paint_menu_frost()
    export = OUTPUT / "frost-rime.tga"
    frost.save(export, compression=None)
    manifests[OUTPUT]["sprites"]["frost-rime"] = {
        "source": "Tools/Build-WinterVeilAssets.py::paint_menu_frost",
        "canvas": frost.size,
        "sha256": hashlib.sha256(export.read_bytes()).hexdigest(),
    }
    (OUTPUT / "manifest.json").write_text(json.dumps(manifests[OUTPUT], indent=2) + "\n", encoding="utf-8")
    (SOURCE / "manifest-draft.json").write_text(json.dumps(manifests[SOURCE], indent=2) + "\n", encoding="utf-8")
    shipped, draft = (len(manifests[folder]["sprites"]) for folder in (OUTPUT, SOURCE))
    print(f"Exported {shipped} Winter Veil RGBA sprites and {draft} draft alternate(s)")


if __name__ == "__main__":
    build()
