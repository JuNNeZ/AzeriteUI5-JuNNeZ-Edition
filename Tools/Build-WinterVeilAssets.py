"""Export whole Winter Veil sprites from the retained atlases."""
import hashlib
import json
from pathlib import Path

from PIL import Image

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
    (OUTPUT / "manifest.json").write_text(json.dumps(manifests[OUTPUT], indent=2) + "\n", encoding="utf-8")
    (SOURCE / "manifest-draft.json").write_text(json.dumps(manifests[SOURCE], indent=2) + "\n", encoding="utf-8")
    shipped, draft = (len(manifests[folder]["sprites"]) for folder in (OUTPUT, SOURCE))
    print(f"Exported {shipped} Winter Veil RGBA sprites and {draft} draft alternate(s)")


if __name__ == "__main__":
    build()
