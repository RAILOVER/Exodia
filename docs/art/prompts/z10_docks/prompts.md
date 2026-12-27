# Prompts — Z10 Les Docks noyés (`z10_docks`)

Chaque prompt ci-dessous suit le modèle de `docs/ROADMAP.md`. Sources enregistrées sous `game/art_source/zones/z10_docks/`.

## Base commune (à préfixer à chaque prompt)

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d'horreur 2D. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les écrans de Medusa. Éclairage chaud et directionnel de torches, ombres profondes. Formes très lisibles, silhouettes nettes, éléments bien séparés, joints de dalles marqués. Aucun texte, aucun logo.

## Cartes (`1536x1024`, cadrage complet de la salle, vue de dessus 3/4, ni héros ni ennemis)

Les zones infranchissables indiquées suivent la grille de `zone.json` (colonnes, lignes à partir de 0, bord = mur).

- `z10_stair.png` — Escalier de pierre qui descend dans une eau noire, ligne de crue sombre sur les murs, lampe à huile. Grille 11x8 : eau profonde en haut (colonnes 4-5, ligne 1) et en bas (colonnes 4-6, ligne 6). Passage à gauche et à droite.
- `z10_quay.png` — Quai de pierre noyé, anneaux d'amarrage rouillés, ruban de fête délavé, fanal de fer éteint en haut à droite, brasero froid et réchaud en bas à gauche, panneau d'horaires. Grille 13x9 : bassin d'eau noire en bas (colonnes 4-9, lignes 6-7). Porte d'entrepôt en haut à gauche.
- `z10_warehouse.png` — Entrepôt inondé, ballots de toile gonflés, filets pendus, une caisse restée au sec en haut à droite, lanterne de magasinier. Grille 11x8 : piles de ballots (colonnes 2-3 lignes 2-3, colonnes 7-8 lignes 2 et 5).
- `z10_sluice.png` — Écluse : grande grille de fer levée retenue par une chaîne rongée, coffret luisant dessous en haut à droite, roues de vanne, eau verdâtre. Grille 11x8 : chenal d'eau profonde (colonnes 4-6, lignes 1-2 et 6).
- `z10_pontoon.png` — Long ponton de planches sur l'eau noire, barrière de couvre-feu, écran de Medusa vert toxique en haut à droite, cabine au bout à droite. Grille 13x9 : eau en haut (colonnes 3-7, ligne 1) et en bas (colonnes 3-9, ligne 7).
- `z10_cabin.png` — Cabine de passeuse en bois pourri, table avec registre ouvert, perche, lampe chaude, hublot sur l'eau. Grille 11x8 : meubles (colonnes 7-9 ligne 1, colonnes 3-4 ligne 6).

## Fonds de combat (`1536x1024`, vue frontale, centre dégagé)

- `z10_quay_battle.png` — Quai noyé de face, anneaux, pieux, brume sur l'eau noire.
- `z10_warehouse_battle.png` — Allée d'entrepôt inondée entre des ballots, filets pendus.
- `z10_sluice_battle.png` — Grille d'écluse de face, chaînes, eau verdâtre.
- `z10_pontoon_battle.png` — Ponton vers le large, barrière, écran vert au loin.

## Monstres et PNJ (`1024x1024`, vue de face, un seul sujet entier, fond noir uni `#000000`)

- `z10_drowned_porter.png` — Débardeur noyé : homme adulte massif et gonflé d'eau, greffes rouillées de Medusa au dos, longue gaffe à crochet, ballot sanglé aux épaules.
- `z10_net_mender.png` — Ravaudeur de filets : silhouette adulte voûtée, visage cousu, bras terminés par de longues aiguilles à ramender, filet lesté.
- `z10_lamp_eel.png` — Anguille-fanal : énorme anguille dressée en anneaux, câbles sous la peau, un fanal de verre vert greffé sur le crâne, mâchoire ouverte.
- `z10_mooring_crab.png` — Crabe d'amarrage : machine-grue de quai fusionnée à une carapace, une énorme pince de levage et une petite pince, une optique rouge.
- `z10_curfew_warden.png` — Vigile du couvre-feu : très grand automate en manteau de douanier pourri, pavillon de porte-voix à la place de la tête, cloche de bronze dans une main, bras-barrière rayé.

À enregistrer sous le nom du PNJ :

- `z10_ferrywoman.png` — La Passeuse : très vieille femme adulte, châle trempé, perche de bac tenue droite, ruban de fête délavé autour du poignet de la perche, regard baissé.

## Cuisson

Depuis la racine du dépôt. Les cartes et fonds de combat sont éclaircis (gamma) avant cuisson, sinon le rendu ASCII est nettement plus sombre que la peinture.

```bash
S=game/art_source/zones/z10_docks; Z=game/assets/baked/zones/z10_docks
for spec in stair:0.68 quay:0.75 warehouse:0.68 sluice:0.68 pontoon:0.65 cabin:0.6 quay_battle:0.75 warehouse_battle:0.68 sluice_battle:0.68 pontoon_battle:0.75; do
  name=z10_${spec%:*}.png
  python3 -c "import sys;from PIL import Image;g=float(sys.argv[3]);Image.open(sys.argv[1]).convert('RGB').point([round(255*(i/255)**g) for i in range(256)]*3).save(sys.argv[2])" $S/$name /tmp/$name ${spec#*:}
  python3 tools/ascii_bake/bake.py --kind map --src /tmp/$name --out $Z/$name
done
for id in drowned_porter net_mender lamp_eel mooring_crab curfew_warden; do
  python3 tools/ascii_bake/bake.py --kind sprite --style lit --src $S/z10_$id.png --out game/assets/baked/enemies/z10_$id.png
done
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src $S/z10_ferrywoman.png --out game/assets/baked/npcs/z10_ferrywoman.png
```
