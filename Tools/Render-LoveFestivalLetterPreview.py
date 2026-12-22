"""Build a self-contained, unwired Gala of Gifts letter prototype."""
import base64
import hashlib
import io
import json
import runpy
import textwrap
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
DRAFT = ROOT / "Assets_Draft/LoveFestival"
OUTPUT = DRAFT / "letter-prototype"
LOVE = runpy.run_path(str(ROOT / "Tools/Render-LoveFestivalPreview.py"))
PAINT = runpy.run_path(str(ROOT / "Tools/Build-LoveFestivalAssets.py"))
Preview = LOVE["Preview"]
shape, stroke, material = (PAINT[name] for name in ("shape", "stroke", "material"))

TITLE = "For the road ahead"
PARAGRAPHS = (
    "I once spent a whole evening at a roadside fire with someone whose name I never learned. "
    "They had the stew. I had the dry kindling. Neither of us had much else.",
    "I can’t remember the name of the inn I was trying to reach. I remember the stew.",
    "If there’s someone you wish you’d thanked, there’s still time.",
)
SIGNATURE = "A traveller at the Gala of Gifts"


def stationery():
    image = Image.new("RGBA", (1024, 1024))
    contour = ((46, 62), (162, 46), (280, 50), (443, 44), (474, 72), (468, 169),
               (477, 310), (460, 466), (349, 473), (239, 467), (69, 479),
               (42, 449), (49, 310), (40, 181))
    shape(ImageDraw.Draw(image), "polygon", contour, "#56363b")
    material(image, "polygon", tuple((x * .985 + 4, y * .985 + 4) for x, y in contour),
             ("#fff2d6", "#f0d7b0", "#ca9b75", "#eed1a3"), 17)
    return image


def rose():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)
    stem = ((38, 110), (51, 91), (61, 71), (68, 51), (75, 38))
    stroke(draw, stem, "#37283b", 6)
    stroke(draw, stem, "#647b63", 3)
    for leaf in (((52, 94), (34, 91), (23, 73), (45, 80)),
                 ((58, 81), (81, 69), (99, 69), (83, 87)),
                 ((64, 68), (45, 61), (38, 47), (58, 53)),
                 ((67, 60), (90, 51), (103, 55), (85, 67))):
        material(image, "polygon", leaf, ("#b1aa7f", "#718770", "#354c47", "#60795a"), 19)
    for index, (x, y, radius) in enumerate(((77, 34, 24), (71, 27, 16), (87, 30, 16),
                                           (85, 40, 12), (74, 34, 11))):
        material(image, "ellipse", ((x - radius, y - radius), (x + radius, y + radius)),
                 PAINT["WAX"], 27 + index)
    stroke(draw, ((71, 34), (72, 30), (80, 29), (85, 33), (84, 37), (78, 40)),
           "#fac1ad", 2)
    return image


def broken_wax():
    image = Image.new("RGBA", (256, 256))
    draw = ImageDraw.Draw(image)
    for index, piece in enumerate((
        ((29, 48), (38, 29), (56, 23), (66, 27), (54, 46), (65, 53), (52, 70), (57, 78), (36, 74)),
        ((74, 30), (90, 36), (100, 54), (96, 75), (83, 87), (65, 87),
         (62, 79), (72, 60), (64, 51)),
    )):
        shape(draw, "polygon", piece, "#462434")
        center = tuple(sum(p[axis] for p in piece) / len(piece) for axis in (0, 1))
        fill = [(x * .9 + center[0] * .1, y * .9 + center[1] * .1) for x, y in piece]
        material(image, "polygon", fill, PAINT["WAX"], 44 + index)
    stroke(draw, ((58, 31), (47, 34), (41, 46), (43, 61), (50, 67)), "#d38a82", 1.8)
    stroke(draw, ((80, 39), (90, 50), (90, 64), (82, 77), (72, 81)), "#d38a82", 1.8)
    return image


def map_scene(scale, overlap=False):
    p = Preview((840, 620), scale)
    p.draw.rounded_rectangle(p.coords((9, 9, 831, 611)), 15 * scale, "#131822")
    # Keep the mock game scene quiet so the letter reads as a small HUD detail.
    for index in range(120):
        x = 20 + (index * 239) % 797
        y = 55 + (index * 107) % 523
        p.draw.point(p.coords((x, y)), fill="#283443" if index % 8 else "#49535e")
    for points, color in zip((
        ((10, 438), (89, 381), (170, 424), (291, 351), (390, 416), (470, 372),
         (563, 438), (662, 395), (833, 437), (833, 603), (10, 603)),
        ((10, 480), (133, 434), (214, 484), (310, 457), (438, 498), (537, 449),
         (678, 497), (761, 444), (833, 477), (833, 603), (10, 603)),
    ), ("#1a2433", "#151d29")):
        p.draw.polygon([p.coords(point) for point in points], fill=color)
    LOVE["LUNAR"]["OPTIONS"]["backdrop"](p.image, p.coords((0, 0, 840, 620)),
                                         "options-casing-round", 32 * scale)
    cx, cy = 704, 140
    p.draw.ellipse(p.coords((cx - 58, cy - 58, cx + 58, cy + 58)), fill="#414b46")
    for offset, tint in ((0, "#7e8264"), (20, "#58674f")):
        p.draw.arc(p.coords((cx - 37 + offset, cy - 40, cx + 43, cy + 43)),
                   34, 247, fill=tint, width=3 * scale)
    p.asset("minimap-border", (cx - 116, cy - 116, 232, 232))
    p.text(cx - 5, cy - 49, "N")
    LOVE["sprite"](p, "minimap-ribbon", cx - 70, cy - 70, 140)
    if overlap:
        LOVE["LUNAR"]["lantern_chain"](p, cx - 43, cy + 48, 86, 13, 27, ("red", "amber", "jade"))
    return p


def mounted_letter(view):
    LOVE["sprite"](view, "sealed-letter", 615, 83, 54)


def letter_card(view, paper, sprig, wax):
    view.paint(paper, (66, 109, 535, 490))
    view.paint(sprig, (447, 167, 108, 108), opacity=.92)
    view.paint(wax, (460, 466, 77, 77))
    # The mock letter is English, as it would appear on an enUS client.
    heading = ImageFont.truetype("georgia.ttf", 31 * view.scale)
    body = ImageFont.truetype("georgia.ttf", 17 * view.scale)
    italics = ImageFont.truetype("georgiai.ttf", 15 * view.scale)
    draw = ImageDraw.Draw(view.image)
    draw.text(view.coords((143, 210)), TITLE, font=heading, fill="#512333")
    y = 265
    for paragraph in PARAGRAPHS:
        lines = textwrap.wrap(paragraph, width=46)
        draw.multiline_text(view.coords((144, y)), "\n".join(lines), font=body, fill="#3c2730",
                            spacing=6 * view.scale)
        y += len(lines) * 24 + 14
    draw.text(view.coords((144, y + 3)), "— " + SIGNATURE, font=italics, fill="#772e42")


def data_url(image):
    stream = io.BytesIO()
    image.save(stream, format="PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(stream.getvalue()).decode("ascii")


def write_page(paper, sprig, wax):
    scene = map_scene(1, overlap=True)
    with Image.open(DRAFT / "sealed-letter.tga") as source:
        envelope = data_url(source.convert("RGBA"))
    page = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Gala of Gifts · AzeriteUI art preview</title>
<style>
* { box-sizing: border-box }
body { margin: 0; min-height: 100dvh; display: grid; place-items: center;
       color: #fbebd9; background: #101117; font: 16px Georgia, serif; }
main { position: relative; width: min(840px, 98vw); }
.scene { display: block; width: 100%; }
h1 { position: absolute; top: 5%; left: 6%; margin: 0; font-size: clamp(18px, 4vw, 32px); }
.unread { position: absolute; top: 13%; left: 6%; margin: 0; color: #e2bdad; }
button { font: inherit; cursor: pointer; }
.envelope { position: absolute; top: 13.39%; left: 73.21%; width: max(44px, 6.43%);
            padding: 0; border: 0; background: transparent; filter: drop-shadow(0 1px 5px #f4a8619c); }
.envelope[aria-label^="Read"] { filter: drop-shadow(0 1px 2px #32121f); }
.envelope img { display: block; width: 100%; }
button:focus-visible { outline: 2px solid #ffd995; outline-offset: 3px; border-radius: 5px; }
.envelope:hover img { filter: brightness(1.16); }
dialog { padding: clamp(32px, 9vw, 72px); width: min(530px, calc(100vw - 20px));
         max-height: 94dvh; border: 0; color: #3c2730;
         background: #ead4ae url("@PAPER@") center / 123% 123%; }
dialog::backdrop { background: #100a13a3; }
dialog h2 { position: relative; margin: 0 0 1em; color: #512333; font-size: clamp(22px, 5vw, 31px); }
dialog p { position: relative; line-height: 1.48; margin: 0 0 .95em; }
.sprig { position: absolute; width: 21%; right: 6%; top: 5%; pointer-events: none; }
.wax { position: absolute; width: 13%; right: 9%; bottom: 8%; pointer-events: none; }
.signature { color: #772e42; font-style: italic; }
.fold { border: 1px solid #a87b68; color: #512333; background: #fff1d080;
        border-radius: 3px; padding: 7px 12px; }
</style>
</head>
<body>
<main>
<img class="scene" src="@SCENE@" alt="">
<h1>Gala of Gifts</h1>
<p class="unread" id="status" role="status">A sealed letter is tucked into the minimap.</p>
<button id="envelope" class="envelope" aria-label="Open the sealed letter" aria-haspopup="dialog"
        title="Open the sealed letter"><img src="@LETTER@" alt=""></button>
</main>
<dialog id="note" aria-labelledby="letter-title">
<img class="sprig" src="@ROSE@" alt="">
<img class="wax" src="@WAX@" alt="">
<h2 id="letter-title">@TITLE@</h2>
@PARAGRAPHS@
<p class="signature">— @SIGNATURE@</p>
<form method="dialog"><button class="fold" autofocus>Fold the letter</button></form>
</dialog>
<script>
const envelope = document.querySelector('#envelope');
const dialog = document.querySelector('#note');
const status = document.querySelector('#status');
envelope.addEventListener('click', () => {
    dialog.showModal();
    status.hidden = true;
    envelope.setAttribute('aria-label', 'Read the letter again');
    envelope.title = 'Read the letter again';
});
dialog.addEventListener('close', () => envelope.focus());
</script>
</body>
</html>
"""
    page = (page.replace("@PAPER@", data_url(paper)).replace("@SCENE@", data_url(scene.image))
            .replace("@LETTER@", envelope).replace("@ROSE@", data_url(sprig)).replace("@WAX@", data_url(wax))
            .replace("@TITLE@", TITLE).replace("@SIGNATURE@", SIGNATURE)
            .replace("@PARAGRAPHS@", "\n".join(f"<p>{line}</p>" for line in PARAGRAPHS)))
    (OUTPUT / "gala-letter.html").write_text(page, encoding="utf-8")


def main():
    OUTPUT.mkdir(exist_ok=True)
    PAINT["export_pack"](OUTPUT, (("letter-paper", stationery), ("rose-sprig", rose),
                                 ("broken-wax", broken_wax)))
    with Image.open(OUTPUT / "letter-paper.tga") as source:
        paper = source.convert("RGBA")
    with Image.open(OUTPUT / "rose-sprig.tga") as source:
        sprig = source.convert("RGBA")
    with Image.open(OUTPUT / "broken-wax.tga") as source:
        wax = source.convert("RGBA")
    for scale in (1, 2):
        sealed, opened = map_scene(scale, overlap=True), map_scene(scale, overlap=True)
        mounted_letter(sealed)
        mounted_letter(opened)
        sealed.text(54, 41, "Gala of Gifts")
        sealed.text(54, 70, "A sealed letter is tucked into the minimap.")
        letter_card(opened, paper, sprig, wax)
        LOVE["compare"](sealed.image, opened.image).save(OUTPUT / f"letter-{scale}x.png")
    write_page(paper, sprig, wax)
    files = ("manifest.json", "gala-letter.html", "letter-1x.png", "letter-2x.png")
    hashes = {name: hashlib.sha256((OUTPUT / name).read_bytes()).hexdigest() for name in files}
    (OUTPUT / "review-evidence.json").write_text(json.dumps(hashes, indent=2) + "\n", encoding="utf-8")
    print("Rendered 1x and 2x letter comparisons and a self-contained clickable preview.")


if __name__ == "__main__":
    main()
