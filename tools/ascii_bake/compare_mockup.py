#!/usr/bin/env python3
"""Compare une capture de combat avec la maquette (règle 6 de la roadmap).

Les captures du harnais tools_capture_battle.gd doivent être dans le même
dossier : r2_combat_targeting.png et les quatre passes r2_{monstre,heros_*}.png.
Sortie : mesures dans le repère 1842 × 1580, superposition et différences.
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

REF_W, REF_H = 1842, 1580
TOL_X, TOL_Y = REF_W * 0.02, REF_H * 0.02
ROOT = Path(__file__).resolve().parents[2]
FIGURES = ("monstre", "heros_0", "heros_1", "heros_2")

# Cadres (x0, y0, x1 exclu, y1 exclu) relevés sur combat.png. Le HUD
# occulte le bas des héros à y=1279 ; la mesure porte sur leur partie visible.
TABLE = {
    "monstre": (684, 90, 1158, 1210),
    "heros_0": (108, 720, 492, 1279),
    "heros_1": (486, 720, 780, 1279),
    "heros_2": (1368, 720, 1626, 1279),
    "panneau_cible": (1270, 330, 1651, 561),
    "hud": (0, 1279, 1842, 1580),
}


def pixels(path, size=(REF_W, REF_H)):
    with Image.open(path) as img:
        return np.asarray(img.convert("RGB").resize(size, Image.Resampling.NEAREST), dtype=np.int16)


def bbox(mask):
    ys, xs = np.where(mask)
    if not len(xs):
        return None
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def measure(cap, directory):
    r, g, b = np.moveaxis(cap, -1, 0)
    band = (r > 80) & (r < 180) & (g < 45) & (b < 45)
    rows = np.flatnonzero(band.sum(axis=1) > REF_W * 0.5)
    top = int(rows[0]) if len(rows) else 1280
    measured = {"hud": (0, top, REF_W, REF_H) if len(rows) else None}

    # Une passe par figure, avec le décor inchangé, permet de mesurer
    # exactement les silhouettes même quand elles se chevauchent.
    scene_height = 1280
    plate = pixels(ROOT / "game/assets/baked/battle/bg_gates.png", (REF_W, scene_height))
    end = min(top, scene_height)
    for name in FIGURES:
        frame = pixels(directory / f"r2_{name}.png")
        measured[name] = bbox(np.any(frame[:end] != plate[:end], axis=-1))

    x0, y0, x1, y1 = 1120, 270, 1801, 950
    mask = ((r > 150) & (g > 130) & (b > 100) & (r >= g) & (g > b))[y0:y1, x0:x1]
    borders = []
    for y, row in enumerate(mask):
        edges = np.flatnonzero(np.diff(np.r_[False, row, False]))
        for left, right in edges.reshape(-1, 2):
            if right - left > 150:
                borders.append((x0 + int(left), y0 + y, x0 + int(right), y0 + y + 1))
    measured["panneau_cible"] = (
        min(b[0] for b in borders), min(b[1] for b in borders),
        max(b[2] for b in borders), max(b[3] for b in borders),
    ) if borders else None
    return measured


def compare(capture, mockup, out_dir):
    cap, mock = pixels(capture), pixels(mockup)
    measured = measure(cap, capture.parent)
    Image.fromarray(((cap + mock) // 2).astype(np.uint8)).save(out_dir / "r2_overlay.png")
    diffmap = np.zeros(cap.shape, dtype=np.uint8)
    diffmap[..., 0] = np.clip(np.abs(cap - mock).sum(-1) * 2, 0, 255)
    Image.fromarray(diffmap).save(out_dir / "r2_diffmap.png")

    failures, lines = [], []
    for name, ref in TABLE.items():
        got = measured[name]
        if got is None:
            failures.append(name)
            lines.append(f"  {name}: NON MESURÉ dans la capture (référence {ref})")
            continue
        dx, dy = abs(got[0] - ref[0]), abs(got[1] - ref[1])
        dw = abs((got[2] - got[0]) - (ref[2] - ref[0]))
        dh = abs((got[3] - got[1]) - (ref[3] - ref[1]))
        # La hauteur du panneau dépend du nombre de zones ciblables.
        check_height = name != "panneau_cible"
        ok = max(dx, dw) <= TOL_X and dy <= TOL_Y and (not check_height or dh <= TOL_Y)
        if not ok:
            failures.append(name)
        height_delta = f"{dh}px" if check_height else "variable"
        lines.append(
            f"  {name}: mesure {got} vs référence {ref} — "
            f"écart x={dx}px y={dy}px largeur={dw}px hauteur={height_delta} "
            f"{'OK' if ok else 'ÉCHEC'}"
        )
    return failures, lines


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--capture", required=True, type=Path)
    parser.add_argument("--mockup", type=Path, default=ROOT / "docs/art/mockups/combat.png")
    parser.add_argument("--out-dir", type=Path, default=ROOT / "docs/art/review")
    args = parser.parse_args()
    try:
        failures, lines = compare(args.capture, args.mockup, args.out_dir)
    except OSError as error:
        parser.error(str(error))
    print("Comparaison capture / maquette (repère 1842×1580, tolérance 2 %) :")
    print("\n".join(lines))
    if failures:
        print("ÉCHEC : " + ", ".join(failures))
        return 1
    print("Tous les éléments mesurés sont dans la tolérance.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
