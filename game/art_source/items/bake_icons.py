"""Convertit chaque source d'icone en une icone ASCII carree (python3 bake_icons.py [id...])."""
import os
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "ascii_bake"))
import bake  # noqa: E402

SOURCES = Path(__file__).resolve().parent
OUTPUTS = {SOURCES: ROOT / "game/assets/baked/items", SOURCES / "ui": ROOT / "game/assets/baked/ui_icons"}
SIZE = 128
# Cellules de 4 x 6 px : plus fines que celles des sprites pour rester lisibles à 64 px.
FONT_SIZE = 5
LIFT = 0.8


def bake_icon(source: Path, target: Path) -> None:
    _font, gw, gh = bake.glyph_dims(FONT_SIZE)
    width, height = (SIZE // gw - 2) * gw, (SIZE // gh - 2) * gh
    im = bake.trim(Image.open(source).convert("RGB"), 24)
    im.thumbnail((width * 8, height * 8), Image.LANCZOS)
    im = im.point(lambda x: int(255 * (x / 255) ** LIFT))
    im = im.filter(ImageFilter.UnsharpMask(12, 90, 2))
    with tempfile.TemporaryDirectory() as tmp:
        flat, out = os.path.join(tmp, "in.png"), os.path.join(tmp, "out.png")
        canvas = Image.new("RGB", (width * 8, height * 8))
        canvas.paste(im, ((canvas.width - im.width) // 2, (canvas.height - im.height) // 2))
        canvas.save(flat)
        art = bake.bake_sprite(flat, out, cell=(gw, gh), fs=FONT_SIZE, height=height, do_trim=False, style="lit")
    icon = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    icon.paste(art, ((SIZE - art.width) // 2, (SIZE - art.height) // 2))
    icon.save(target)


if __name__ == "__main__":
    for folder, output in OUTPUTS.items():
        for source in sorted(folder.glob("*.png")):
            if len(sys.argv) == 1 or source.stem in sys.argv[1:]:
                bake_icon(source, output / source.name)
