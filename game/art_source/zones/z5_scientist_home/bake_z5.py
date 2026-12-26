import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools" / "ascii_bake"))
import bake

ZONE = "z5_scientist_home"
SOURCES = ROOT / "game" / "art_source" / "zones" / ZONE
BAKED = ROOT / "game" / "assets" / "baked"
MAPS = ["z5_room", "z5_dining", "z5_kitchen", "z5_daughter_room", "z5_father_room",
        "z5_mirror_gallery", "z5_mirror_gallery_battle"]
GAMMA = 0.55

with tempfile.TemporaryDirectory() as tmp:
    for name in MAPS:
        rgb = np.asarray(Image.open(SOURCES / f"{name}.png").convert("RGB")) / 255.0
        graded = Path(tmp) / f"{name}.png"
        Image.fromarray((rgb ** GAMMA * 255).astype(np.uint8)).save(graded)
        bake.bake_map(str(graded), str(BAKED / "zones" / ZONE / f"{name}.png"))
for folder in ["enemies", "npcs"]:
    bake.bake_sprite(str(SOURCES / "z5_reflection.png"), str(BAKED / folder / "z5_reflection.png"))
