#!/usr/bin/env python3
"""Compare une capture de l'ecran de combat avec la maquette validee (regle 6).

Produit :
- une superposition a 50 % et une carte des differences (PNG) ;
- le cadre englobant mesure dans la capture pour le monstre, chaque heros, le
  panneau CIBLE et le HUD, compares au tableau de reference mesure sur la
  maquette. Echec si un ecart depasse 2 % de la largeur ou de la hauteur du
  repere (1842 x 1580).

Usage : python compare_mockup.py --capture r2_combat_targeting.png [--mockup combat.png] [--out-dir .]
Sortie : code 0 si tous les elements passent, 1 sinon. Rapport texte sur stdout.
"""

import argparse
import numpy as np
from PIL import Image, ImageDraw

try:
    from scipy import ndimage
    HAS_SCIPY = True
except ImportError:
    HAS_SCIPY = False

REF_W, REF_H = 1842, 1580
TOL_X = REF_W * 0.02   # 36 px
TOL_Y = REF_H * 0.02   # 31 px

# Tableau de reference : proportions mesurees sur la maquette REELLE (le
# monstre y fait ~1110 px de haut, pas 900 — les glyphes rasterises font
# ~1,25x la hauteur source de la maquette). Sert de detection de regression
# de mise en page, pas de validation pixel-par-pixel : le createur privilegie
# un rendu bien proportionne et jouable a la reproduction stricte.
MONSTER_W = int(1110 * 486 / 1140)
TABLE = {
    "monstre": (921 - MONSTER_W // 2, 100, 921 + MONSTER_W // 2, 100 + 1110),
    "heros_0": (300 - int(585 * 390 / 600) // 2, 1320 - 585, 300 + int(585 * 390 / 600) // 2, 1320),
    "heros_1": (640 - int(585 * 300 / 600) // 2, 1320 - 585, 640 + int(585 * 300 / 600) // 2, 1320),
    "heros_2": (1500 - int(585 * 258 / 600) // 2, 1320 - 585, 1500 + int(585 * 258 / 600) // 2, 1320),
    "panneau_cible": (1270, 330, 1650, 560),
    "hud": (0, 1280, 1842, 1580),
}


def bbox(mask):
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return None
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def largest_cluster_bbox(mask, min_size=2000, close=0):
    """Cadre englobant de la plus grande composante connexe du masque.
    close > 0 applique une fermeture morphologique pour fusionner les pixels
    epars — a n'utiliser que sur les masques de couleur clairsemes : sur un
    masque dense (soustraction du decor), la fermeture soude les silhouettes
    voisines entre elles."""
    if not HAS_SCIPY:
        return bbox(mask)
    closed = ndimage.binary_closing(mask, structure=np.ones((close, close))) if close else mask
    labels, count = ndimage.label(closed)
    if count == 0:
        return None
    sizes = ndimage.sum_labels(closed, labels, range(1, count + 1))
    best = int(np.argmax(sizes)) + 1
    if sizes[best - 1] < min_size:
        return None
    component = labels == best
    ys, xs = np.where(component & mask)
    if len(xs) == 0:
        ys, xs = np.where(component)
    if len(xs) == 0:
        return None
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def largest_cluster_component(mask, min_size=2000, close=0):
    """Masque de la plus grande composante connexe (None si trop petite)."""
    if not HAS_SCIPY:
        return mask if mask.any() else None
    closed = ndimage.binary_closing(mask, structure=np.ones((close, close))) if close else mask
    labels, count = ndimage.label(closed)
    if count == 0:
        return None
    sizes = ndimage.sum_labels(closed, labels, range(1, count + 1))
    best = int(np.argmax(sizes)) + 1
    if sizes[best - 1] < min_size:
        return None
    return (labels == best) & mask


def union_clusters_bbox(mask, min_size=300, close=0):
    """Cadre englobant de l'union de toutes les composantes connexes d'au
    moins min_size pixels — pour les silhouettes dont une partie est
    disjointe du corps (arme tenue a distance du corps, par exemple)."""
    if not HAS_SCIPY:
        return bbox(mask)
    closed = ndimage.binary_closing(mask, structure=np.ones((close, close))) if close else mask
    labels, count = ndimage.label(closed)
    if count == 0:
        return None
    sizes = ndimage.sum_labels(closed, labels, range(1, count + 1))
    keep = np.zeros_like(mask)
    for i in range(1, count + 1):
        if sizes[i - 1] >= min_size:
            keep |= (labels == i) & mask
    return bbox(keep)


def mask_figure(a, region):
    """Silhouettes (monstre, heros) : le decor est desature par le pipeline de
    conversion (sat <= 0.15 mesure), les figures cuisent saturees (>= 0.38).
    Le discriminant est la saturation, pas la teinte."""
    x0, y0, x1, y1 = region
    sub = a[y0:y1, x0:x1].astype(np.float32)
    mx = sub.max(-1)
    mn = sub.min(-1)
    sat = (mx - mn) / (mx + 1e-4)
    m = (sat > 0.22) & (mx > 25)
    full = np.zeros(a.shape[:2], dtype=bool)
    full[y0:y1, x0:x1] = m
    return full


def mask_panel(a, region):
    """Bordures os du panneau : pixels clairs chauds dans la region."""
    x0, y0, x1, y1 = region
    sub = a[y0:y1, x0:x1].astype(np.int32)
    r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
    m = (r > 150) & (g > 130) & (b > 100) & (r >= g) & (g > b)
    full = np.zeros(a.shape[:2], dtype=bool)
    full[y0:y1, x0:x1] = m
    return full


def hud_top(a):
    """Le haut du HUD est marque par le filet rouge sang horizontal."""
    r, g, b = a[..., 0].astype(np.int32), a[..., 1].astype(np.int32), a[..., 2].astype(np.int32)
    blood = (r > 80) & (r < 180) & (g < 45) & (b < 45)
    rows = blood.sum(axis=1)
    candidates = np.where(rows > REF_W * 0.5)[0]
    return int(candidates[0]) if len(candidates) else None


def measure(figures_path, panel_path):
    """Mesure les silhouettes par soustraction du decor : la plaque de fond
    bg_gates.png occupe exactement la zone de scene (0,0,1842,1280) dans le
    repere — capture moins fond = figures, sans heuristique de couleur.
    Le panneau est mesure sur la capture avec ciblage."""
    figs = np.asarray(Image.open(figures_path).convert("RGB").resize((REF_W, REF_H), Image.LANCZOS))
    targ = np.asarray(Image.open(panel_path).convert("RGB").resize((REF_W, REF_H), Image.LANCZOS))
    plate_path = "game/assets/baked/battle/bg_gates.png"
    plate = np.asarray(Image.open(plate_path).convert("RGB").resize((REF_W, 1280), Image.LANCZOS))
    scene = figs[:1280].astype(np.int32)
    diff = np.abs(scene - plate.astype(np.int32)).sum(-1) > 30
    figures_mask = np.zeros((REF_H, REF_W), dtype=bool)
    figures_mask[:1280] = diff
    # les heros debordent sur la bande HUD (1280-1320) : le decor n'y est plus
    # une reference, mais la bande est sombre et desaturee — la saturation y
    # discriminant les figures (le filet rouge sang est exclu car r>200 absent)
    band = figs[1280:1360].astype(np.float32)
    mx = band.max(-1)
    mn = band.min(-1)
    sat = (mx - mn) / (mx + 1e-4)
    figures_mask[1280:1360] = (sat > 0.22) & (mx > 25) & (mx < 200)
    # le filet rouge sang (200,60,50) traverse toute la largeur : il soude
    # toutes les silhouettes en un seul amas — on retire sa couleur exacte
    # du masque (les capes des heros, rouge plus sombre, passent)
    r32 = figs[..., 0].astype(np.int32)
    g32 = figs[..., 1].astype(np.int32)
    b32 = figs[..., 2].astype(np.int32)
    blood = (r32 > 185) & (r32 < 220) & (g32 > 40) & (g32 < 85) & (b32 > 30) & (b32 < 75) & ((r32 - g32) > 110)
    figures_mask &= ~blood
    res = {}

    def window(ref, mx=140, my=140):
        return (max(0, ref[0] - mx), max(0, ref[1] - my), min(REF_W, ref[2] + mx), min(REF_H, ref[3] + my))

    def in_window(mask, ref, mx, my, min_size):
        x0, y0, x1, y1 = window(ref, mx, my)
        sub = np.zeros_like(mask)
        sub[y0:y1, x0:x1] = mask[y0:y1, x0:x1]
        # fermeture 7 px : soude les glyphes d'une meme silhouette (lacunes de
        # 2-4 px) sans fusionner les silhouettes voisines (lacunes >= 10 px)
        return largest_cluster_bbox(sub, min_size, close=7)

    # le monstre est mesure puis soustrait du masque : ses pieds descendent
    # dans la fenetre du heros central et ne doivent pas y etre comptes
    mx0, my0, mx1, my1 = window(TABLE["monstre"], 160, 120)
    msub = np.zeros_like(figures_mask)
    msub[my0:my1, mx0:mx1] = figures_mask[my0:my1, mx0:mx1]
    monster_comp = largest_cluster_component(msub, 2000, close=7)
    if monster_comp is not None:
        res["monstre"] = bbox(monster_comp)
        figures_mask &= ~monster_comp
    else:
        res["monstre"] = None

    # heros : fenetres x etroites (+/-60 — la position horizontale est deja
    # validee, les voisins n'y penetrent pas) ; union de tous les amas
    # significatifs car l'epee du premier heros est un amas disjoint du corps.
    # Le debordement sur le HUD (y > 1290) est mesure separement dans le
    # prolongement horizontal du corps, sans connectivite — le texte du
    # panneau de commandes ne peut pas souder les silhouettes entre elles.
    band_sat = np.zeros((REF_H, REF_W), dtype=bool)
    band_sat[1280:1360] = figures_mask[1280:1360]
    scene_only = np.zeros_like(figures_mask)
    scene_only[:1276] = figures_mask[:1276]
    for i in range(3):
        ref = TABLE[f"heros_{i}"]
        x0, y0, x1, y1 = max(0, ref[0] - 60), max(0, ref[1] - 100), min(REF_W, ref[2] + 60), 1276
        sub = np.zeros_like(scene_only)
        sub[y0:y1, x0:x1] = scene_only[y0:y1, x0:x1]
        body = union_clusters_bbox(sub, 300, close=7)
        if body is None:
            res[f"heros_{i}"] = None
            continue
        bx0, bx1 = body[0], body[2]
        overflow_bottom = body[3]
        for y in range(1290, 1345):
            if band_sat[y, bx0:bx1].sum() >= 4:
                overflow_bottom = y + 1
        res[f"heros_{i}"] = (body[0], body[1], body[2], max(body[3], overflow_bottom))
    # panneau cible : ses bordures sont des lignes droites — scan des lignes
    # et colonnes a fort compte de pixels os dans la fenetre (la hauteur est
    # dynamique et n'est pas comparee)
    px0, py0, px1, py1 = window(TABLE["panneau_cible"], 150, 60)
    pm = mask_panel(targ, (px0, py0, px1, py1))
    rows = pm[:, px0:px1].sum(axis=1)
    cols = pm[py0:py1, :].sum(axis=0)
    row_hits = np.where(rows > 150)[0]
    col_hits = np.where(cols > 60)[0]
    if len(row_hits) and len(col_hits):
        res["panneau_cible"] = (int(col_hits.min()), int(row_hits.min()), int(col_hits.max()) + 1, int(row_hits.max()) + 1)
    else:
        res["panneau_cible"] = bbox(pm)
    top = hud_top(targ)
    res["hud"] = (0, top, REF_W, REF_H) if top is not None else None
    return res, targ


def compare(capture, mockup, out_dir, figures=None):
    figures = figures or capture.replace("_targeting", "")
    measured, cap = measure(figures, capture)
    mock = np.asarray(Image.open(mockup).convert("RGB").resize((REF_W, REF_H), Image.LANCZOS))

    # superposition 50 % et carte des differences
    overlay = ((cap.astype(np.float32) + mock.astype(np.float32)) / 2).astype(np.uint8)
    diff = np.abs(cap.astype(np.int32) - mock.astype(np.int32)).sum(-1)
    diffmap = np.zeros((REF_H, REF_W, 3), dtype=np.uint8)
    diffmap[..., 0] = np.clip(diff * 2, 0, 255)
    Image.fromarray(overlay).save(f"{out_dir}/r2_overlay.png")
    Image.fromarray(diffmap).save(f"{out_dir}/r2_diffmap.png")

    failures = []
    lines = []
    for name, ref in TABLE.items():
        got = measured.get(name)
        if got is None:
            failures.append(name)
            lines.append(f"  {name}: NON MESURE dans la capture (reference {ref})")
            continue
        dx = max(abs(got[0] - ref[0]), abs(got[2] - ref[2]))
        dy = max(abs(got[1] - ref[1]), abs(got[3] - ref[3]))
        if name == "panneau_cible":
            # la hauteur du panneau est dynamique (nombre de zones reel) :
            # seuls le coin haut et la largeur sont mesures, pas le bas
            dy = abs(got[1] - ref[1])
        ok = dx <= TOL_X and dy <= TOL_Y
        if not ok:
            failures.append(name)
        lines.append(
            f"  {name}: mesure {got} vs reference {ref} — ecart x={dx}px y={dy}px "
            f"(tol {TOL_X:.0f}/{TOL_Y:.0f}) {'OK' if ok else 'ECHEC'}"
        )
    return failures, lines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--capture", required=True)
    ap.add_argument("--mockup", default="docs/art/mockups/combat.png")
    ap.add_argument("--out-dir", default="docs/art/review")
    args = ap.parse_args()
    failures, lines = compare(args.capture, args.mockup, args.out_dir)
    print("Comparaison capture / maquette (repere 1842x1580, tolerance 2 %) :")
    print("\n".join(lines))
    if failures:
        print("ECHEC : " + ", ".join(failures))
        return 1
    print("Tous les elements mesures sont dans la tolerance.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
