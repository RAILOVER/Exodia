import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools" / "ascii_bake"))
import bake

ZONE = "z8_catacombs"
SOURCES = ROOT / "game" / "art_source" / "zones" / ZONE
BAKED = ROOT / "game" / "assets" / "baked"
MAPS = ["z8_chute", "z8_ossuary", "z8_vigil", "z8_gutter", "z8_niches", "z8_furnace"]
CROPS = {"z8_vigil": (230, 80, 1310, 800)}
SPRITES = {"enemies": ["z8_tag_gleaner", "z8_drain_sac", "z8_gravedigger", "z8_unwoken_husk", "z8_ash_porter"],
           "npcs": ["z8_gravedigger", "z8_unwoken", "z8_sump"]}
GAMMA = 0.65

with tempfile.TemporaryDirectory() as tmp:
    for name in MAPS:
        image = Image.open(SOURCES / f"{name}.png").convert("RGB")
        if name in CROPS:
            image = image.crop(CROPS[name]).resize(image.size, Image.LANCZOS)
        rgb = np.asarray(image) / 255.0
        graded = Path(tmp) / f"{name}.png"
        Image.fromarray((rgb ** GAMMA * 255).astype(np.uint8)).save(graded)
        bake.bake_map(str(graded), str(BAKED / "zones" / ZONE / f"{name}.png"))
for folder, names in SPRITES.items():
    for name in names:
        bake.bake_sprite(str(SOURCES / f"{name}.png"), str(BAKED / folder / f"{name}.png"))
