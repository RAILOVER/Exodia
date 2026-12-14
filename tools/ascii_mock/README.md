# Maquettes ASCII (direction artistique validée)

Scripts Python (Pillow + NumPy) qui ont produit les maquettes validées par le créateur :
`docs/art/mockups/exploration.png` et `docs/art/mockups/combat.png`.

Principe : une illustration peinte originale est découpée en cellules de 5 x 8 px ; chaque cellule devient un glyphe
(`" .,:;-=+*cxoeaO#%@"`) coloré, rendu en JetBrains Mono Bold (`game/assets/fonts/`). Les éléments sont délimités par
des cellules laissées vides (contours) ; les héros et le monstre sont rendus à part, avec un anneau vide d'une cellule.

Toutes les sources (`v6/` à `v9/`) sont des illustrations originales générées pour Exodia. Aucun fichier de Fear & Hunger.

```bash
pip install pillow numpy
cd tools/ascii_mock
# Exploration -> v9/map_k.png
SRC=v9/map_src2.png DK=0.16 python3 v9d.py 97 v9/map_k.png 12 0.10
# Combat : héros et monstre -> v7/battle_ascii_party.png, puis HUD -> v9/battle_ui2.png
python3 v9batt3.py && python3 v8c.py
```

| Fichier | Rôle |
|---|---|
| `ascii.py` | Convertisseur générique image -> ASCII coloré (utilisé pour le décor de combat et les portraits) |
| `v9d.py` | Carte d'exploration : contours vides (dalles, objets), héros détourés |
| `v9batt3.py` | Combat : décor désaturé, contour fin du monstre, héros vus de dos plus saturés |
| `v8c.py` | HUD de combat : commandes, panneau de ciblage, cartes des héros (portrait, PV, Humanisme) |
| `v7/battle_ascii.png` | Décor + monstre déjà convertis (étape intermédiaire) |
