"""Cut one glow sprite per bulb out of the shipped Winter Veil string lights.

No new art: each bulb is the existing painted bulb (its saturated pixels) plus a
soft halo blurred from it, on a 64px tile centred on the bulb. Bulbs are
numbered along the string from left to right; the manifest records each centre
on the 256px light texture, which Core/WinterVeilEffects.lua `BULBS` must
match (the Winter Veil harness compares them). Run from the repository root.
"""
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "Assets"
OUTPUT = ASSETS / "WinterVeil"
SOURCES = {"crystal": "seasonal_winterveil_crystal", "orb": "seasonal_winterveil_orb"}
# A bulb pixel is strongly coloured and bright; the string and its sockets are
# grey, so saturation separates them.
MIN_SATURATION, MIN_VALUE, MIN_ALPHA, MIN_PIXELS = .45, .45, 96, 12
TILE = 64


def components(mask):
    height, width = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    found = []
    for y in range(height):
        for x in range(width):
            if not mask[y, x] or seen[y, x]:
                continue
            stack, pixels = [(y, x)], []
            seen[y, x] = True
            while stack:
                cy, cx = stack.pop()
                pixels.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < height and 0 <= nx < width and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            if len(pixels) >= MIN_PIXELS:
                found.append(pixels)
    return found


def build():
    manifest = {}
    for key, name in SOURCES.items():
        path = ASSETS / f"{name}.tga"
        with Image.open(path) as source:
            image = source.convert("RGBA")
        rgba = np.asarray(image).astype(np.float32) / 255
        rgb, alpha = rgba[..., :3], rgba[..., 3]
        high, low = rgb.max(axis=2), rgb.min(axis=2)
        saturation = np.where(high > 0, (high - low) / np.maximum(high, 1e-6), 0)
        mask = (saturation > MIN_SATURATION) & (high > MIN_VALUE) & (alpha * 255 > MIN_ALPHA)
        bulbs = components(mask)
        bulbs.sort(key=lambda pixels: sum(x for _, x in pixels) / len(pixels))
        if len(bulbs) < 4:
            raise ValueError(f"{name}: found {len(bulbs)} bulbs, expected at least 4")
        centres = []
        for index, pixels in enumerate(bulbs, 1):
            keep = np.zeros(alpha.shape, dtype=bool)
            ys, xs = zip(*pixels)
            keep[list(ys), list(xs)] = True
            core_alpha = np.where(keep, alpha, 0)
            # A halo of the same colour, blurred out of the bulb itself. Blur
            # premultiplied colour and alpha separately so the dark string
            # never bleeds into it.
            blurred = []
            for channel in (*(rgb[..., c] * core_alpha for c in range(3)), core_alpha):
                plane = Image.fromarray((channel * 255).round().astype(np.uint8), "L")
                blurred.append(np.asarray(plane.filter(ImageFilter.GaussianBlur(4))).astype(np.float32) / 255)
            halo_alpha = blurred[3]
            halo_rgb = np.dstack(blurred[:3]) / np.maximum(halo_alpha[..., None], 1e-6)
            halo = np.dstack([np.clip(halo_rgb, 0, 1), halo_alpha * .85])
            core = np.dstack([rgb, core_alpha])
            full = Image.fromarray((halo * 255).round().astype(np.uint8), "RGBA")
            full.alpha_composite(Image.fromarray((core * 255).round().astype(np.uint8), "RGBA"))
            cx, cy = round(sum(xs) / len(xs)), round(sum(ys) / len(ys))
            left, top = cx - TILE // 2, cy - TILE // 2
            tile = Image.new("RGBA", (TILE, TILE))
            tile.paste(full.crop((left, top, left + TILE, top + TILE)), (0, 0))
            if tile.getchannel("A").getbbox() is None:
                raise ValueError(f"{name}: bulb {index} came out empty")
            lost = np.asarray(full.getchannel("A")).astype(int).sum() - np.asarray(tile.getchannel("A")).astype(int).sum()
            if lost > 255 * 2:
                raise ValueError(f"{name}: bulb {index} glow does not fit its {TILE}px tile")
            export = OUTPUT / f"lights-{key}-{index}.tga"
            tile.save(export, compression=None)
            centres.append({"centre": [cx, cy], "sha256": hashlib.sha256(export.read_bytes()).hexdigest()})
        manifest[key] = {
            "source": path.name,
            "source_sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "tile": TILE,
            "bulbs": centres,
        }
    (OUTPUT / "manifest-lights.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    for old in OUTPUT.glob("lights-*-[ab].tga"):
        old.unlink()
    print(", ".join(f"{key}: {len(data['bulbs'])} bulbs" for key, data in manifest.items()))
    for key, data in manifest.items():
        print(key, [bulb["centre"] for bulb in data["bulbs"]])


if __name__ == "__main__":
    build()
