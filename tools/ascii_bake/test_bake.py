"""test_bake.py -- test d'acceptation de bake.py (tache R1, docs/ROADMAP.md).

Usage : python3 tools/ascii_bake/test_bake.py  (ou pytest)

Critere principal : --kind map sur tools/ascii_mock/v9/map_src2.png avec les
parametres de la maquette validee redonne docs/art/mockups/exploration.png.

Nuancage documente : la comparaison porte sur la zone image, sans les 48 px de
la barre HUD. Le texte du HUD est rasterise par FreeType et depend donc de la
version systeme ; dans le jeu, le HUD est du texte reel Godot, pas une image.
La conversion ASCII elle-meme est exacte au pixel pres.
"""
import json
import os
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BAKE = os.path.join(HERE, "bake.py")
MOCK = os.path.join(ROOT, "tools", "ascii_mock")
EXPLORATION = os.path.join(ROOT, "docs", "art", "mockups", "exploration.png")

HUD_STRIP = 48  # hauteur de la barre de texte ajoutee sous la zone image


def run_bake(args):
    r = subprocess.run([sys.executable, BAKE] + args, capture_output=True, text=True)
    assert r.returncode == 0, f"bake.py a echoue :\n{r.stdout}\n{r.stderr}"


def bake_map_exploration(out_path):
    """Reproduit la commande de la maquette validee :
    SRC=v9/map_src2.png DK=0.16 python3 v9d.py 97 out.png 12 0.10
    """
    spec = [
        {"src": os.path.join(MOCK, "v7", "heroes_src.png"), "crop": [100, 180, 520, 820], "height": 230, "pos": [760, 400]},
        {"src": os.path.join(MOCK, "v7", "heroes_src.png"), "crop": [600, 180, 950, 820], "height": 230, "pos": [690, 590]},
        {"src": os.path.join(MOCK, "v7", "heroes_src.png"), "crop": [1080, 180, 1420, 820], "height": 230, "pos": [800, 770]},
    ]
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(spec, f)
        spec_path = f.name
    try:
        run_bake([
            "--kind", "map",
            "--src", os.path.join(MOCK, "v9", "map_src2.png"),
            "--out", out_path,
            "--p", "97", "--qn", "12", "--lt", "0.10", "--dk", "0.16",
            "--compose", spec_path,
            "--hud-left", "COUR DES PORTES   ·   meneur : ALDRIC   ·   torche 41%",
            "--hud-right", "[E] examiner   [Tab] fiches   [Échap] menu",
        ])
    finally:
        os.remove(spec_path)


def test_map_reproduit_maquette():
    """La zone image doit etre identique au pixel pres a la maquette validee."""
    with tempfile.TemporaryDirectory() as td:
        out = os.path.join(td, "map.png")
        bake_map_exploration(out)
        with Image.open(out) as im:
            got = np.asarray(im.convert("RGB")).astype(int)
        with Image.open(EXPLORATION) as im:
            ref = np.asarray(im.convert("RGB")).astype(int)
        assert got.shape == ref.shape, f"dimensions {got.shape} != maquette {ref.shape}"
        zone_got = got[:-HUD_STRIP]
        zone_ref = ref[:-HUD_STRIP]
        diff = np.abs(zone_got - zone_ref).max(-1)
        nz = int(np.count_nonzero(diff))
        assert nz == 0, f"{nz} pixels differents dans la zone image (max {int(diff.max())})"


def test_determinisme_map():
    """Deux conversions identiques donnent deux fichiers identiques."""
    with tempfile.TemporaryDirectory() as td:
        a = os.path.join(td, "a.png")
        b = os.path.join(td, "b.png")
        bake_map_exploration(a)
        bake_map_exploration(b)
        with open(a, "rb") as fa, open(b, "rb") as fb:
            assert fa.read() == fb.read(), "la conversion map n'est pas deterministe"


def test_sprite_anneau_et_transparence():
    """--kind sprite : fond transparent, anneau de cellules noires autour du sujet."""
    with tempfile.TemporaryDirectory() as td:
        out = os.path.join(td, "sprite.png")
        run_bake([
            "--kind", "sprite",
            "--src", os.path.join(MOCK, "v9", "party_back_src.png"),
            "--out", out,
            "--crop", "0,0,680,1024", "--height", "470", "--floor", "0.5", "--sat", "1.6",
        ])
        with Image.open(out) as img:
            assert img.mode == "RGBA", f"mode {img.mode} != RGBA"
            a = np.asarray(img)
        alpha = a[..., 3]
        # les quatre coins doivent etre transparents (fond transparent)
        for y, x in ((0, 0), (0, -1), (-1, 0), (-1, -1)):
            assert alpha[y, x] == 0, f"coin ({y},{x}) non transparent"
        # l'anneau existe : des pixels noirs opaques entourent le sujet
        noirs = (alpha == 255) & (a[..., :3].max(-1) == 0)
        assert noirs.sum() > 100, "pas assez de cellules noires d'anneau"
        # le sujet existe : des glyphes colores non noirs
        colores = (alpha == 255) & (a[..., :3].max(-1) > 30)
        assert colores.sum() > 1000, "pas assez de glyphes colores"


def test_portrait_deterministe():
    """--kind portrait : conversion fine reproductible."""
    with tempfile.TemporaryDirectory() as td:
        a = os.path.join(td, "pa.png")
        b = os.path.join(td, "pb.png")
        src = os.path.join(MOCK, "v6", "portrait_src.png")
        with Image.open(src) as im:
            w0, h0 = im.size
        crop = f"{int(w0*.18)},{int(h0*.08)},{int(w0*.82)},{int(h0*.08)+int(w0*.64)}"
        for out in (a, b):
            run_bake(["--kind", "portrait", "--src", src, "--out", out, "--crop", crop])
        with open(a, "rb") as fa, open(b, "rb") as fb:
            assert fa.read() == fb.read(), "la conversion portrait n'est pas deterministe"
        with Image.open(a) as img:
            assert img.width > 0 and img.height > 0


def test_sprite_lit():
    with tempfile.TemporaryDirectory() as td:
        src = os.path.join(td, "src.png")
        im = Image.new("RGB", (25, 40))
        im.paste((120, 90, 60), (5, 8, 20, 32))
        im.save(src)
        args = ["--kind", "sprite", "--src", src, "--no-trim"]
        out = os.path.join(td, "lit.png")
        run_bake(args + ["--out", out, "--style", "lit", "--height", "40"])
        with Image.open(out) as img:
            assert img.size == (42, 70)
            assert img.getpixel((6, 10)) == (0, 0, 0, 0)
            assert img.getpixel((12, 10)) == (0, 0, 0, 255)
            cell = np.asarray(img)[20:30, 12:18]
            assert tuple(cell[0, 0]) == (94, 67, 40, 255)
            assert np.any(cell[..., 0] > 94)
        run_bake(args + ["--out", out])
        with Image.open(out) as img:
            assert img.height == 2020


def test_sprite_lit_empty_and_invalid_style():
    with tempfile.TemporaryDirectory() as td:
        src, out = (os.path.join(td, name) for name in ("empty.png", "lit.png"))
        Image.new("RGB", (25, 40)).save(src)
        args = ["--kind", "sprite", "--src", src, "--out", out, "--height", "40"]
        run_bake(args + ["--style", "lit"])
        with Image.open(out) as img:
            assert img.getbbox() is None
        result = subprocess.run([sys.executable, BAKE, *args, "--style", "invalid"],
                                capture_output=True, text=True)
        assert result.returncode == 2 and "invalid choice" in result.stderr


def main():
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    echecs = 0
    for t in tests:
        try:
            t()
            print(f"OK   {t.__name__}")
        except AssertionError as e:
            echecs += 1
            print(f"FAIL {t.__name__} : {e}")
    print(f"\n{len(tests) - echecs}/{len(tests)} tests passent")
    sys.exit(1 if echecs else 0)


if __name__ == "__main__":
    main()
