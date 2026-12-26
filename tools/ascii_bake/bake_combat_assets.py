"""bake_combat_assets.py -- produit les assets pre-cuits de l'ecran de combat (R2).

Convertit les illustrations sources de tools/ascii_mock/ en PNG ASCII prets
pour le jeu, dans game/assets/baked/battle/. Parametres repris des scripts de
la maquette validee (v9batt3.py, v8c.py) ; le contour noir fin est celui
implemente dans bake.py (4-connexe, valide par le createur sur la Patrouille).

Usage : python3 tools/ascii_bake/bake_combat_assets.py
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bake

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MOCK = os.path.join(ROOT, "tools", "ascii_mock")
OUT = os.path.join(ROOT, "game", "assets", "baked", "battle")
BAKED = os.path.dirname(OUT)

RAMP18 = " .,:;-=+*cxoeaO#%@"


def bake_background():
    """Decor de combat : conversion generique puis desaturation integree,
    comme dans v9batt3.py ((gris + couleur*0.55) * 0.72)."""
    tmp = os.path.join(OUT, "_bg_raw.png")
    bake.convert(
        os.path.join(MOCK, "v7", "bb_src.png"), tmp,
        cw=5, ch=8, fs=8, ramp=RAMP18, edges=False, sat=1.0, bg=0.08,
        gamma=1.0, vivid=0.25, void=0.02, auto=1, lift=0.85,
    )
    with Image.open(tmp) as im:
        a = np.asarray(im.convert("RGB")).astype(np.float32)
    g = a.mean(-1, keepdims=True)
    dn = ((g + (a - g) * 0.55) * 0.72).clip(0, 255).astype(np.uint8)
    Image.fromarray(dn).save(os.path.join(OUT, "bg_gates.png"))
    os.remove(tmp)
    print("bg_gates.png", dn.shape[1], "x", dn.shape[0])


def bake_enemy():
    """Sentinelle grefree : sprite avec contour, hauteur 900 comme la maquette."""
    bake.bake_sprite(
        os.path.join(MOCK, "v7", "enemy_src.png"),
        os.path.join(OUT, "sentinel_battle.png"),
        height=900,
    )
    bake.bake_sprite(
        os.path.join(ROOT, "game", "art_source", "models", "clockwork_patrol_src.png"),
        os.path.join(OUT, "clockwork_patrol_battle.png"),
        height=900,
    )


def bake_hero_backs():
    """Trois heros vus de dos, decoupes de party_back_src comme v9batt3.py."""
    src = os.path.join(MOCK, "v9", "party_back_src.png")
    boxes = [(0, 0, 680, 1024), (620, 60, 1110, 1024), (1100, 60, 1536, 1024)]
    names = ["hero_back_0.png", "hero_back_1.png", "hero_back_2.png"]
    for i, (box, name) in enumerate(zip(boxes, names)):
        bake.bake_sprite(
            src, os.path.join(OUT, name),
            crop=box, height=470,
        )


def bake_portraits():
    """Trois portraits de cartes, decoupes comme v8c.py."""
    with Image.open(os.path.join(MOCK, "v6", "portrait_src.png")) as im:
        w0, h0 = im.size
    bake.bake_portrait(
        os.path.join(MOCK, "v6", "portrait_src.png"),
        os.path.join(OUT, "portrait_0.png"),
        crop=(int(w0 * .18), int(h0 * .08), int(w0 * .82), int(h0 * .08) + int(w0 * .64)),
    )
    bake.bake_portrait(
        os.path.join(MOCK, "v8", "portraits2_src.png"),
        os.path.join(OUT, "portrait_1.png"),
        crop=(120, 120, 680, 680),
    )
    bake.bake_portrait(
        os.path.join(MOCK, "v8", "portraits2_src.png"),
        os.path.join(OUT, "portrait_2.png"),
        crop=(900, 120, 1460, 680),
    )


def main():
    os.makedirs(OUT, exist_ok=True)
    bake_background()
    bake_enemy()
    bake_hero_backs()
    bake_portraits()
    for filename, folder, target in [
        ("bg_gates.png", "zones/z0_gates", "z0_outside_battle.png"),
        ("sentinel_battle.png", "enemies", "z0_sentinel.png"),
        ("clockwork_patrol_battle.png", "enemies", "z1_clockwork_patrol.png"),
    ]:
        destination = os.path.join(BAKED, folder)
        os.makedirs(destination, exist_ok=True)
        shutil.copyfile(os.path.join(OUT, filename), os.path.join(destination, target))
    print("\nAssets produits dans", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
