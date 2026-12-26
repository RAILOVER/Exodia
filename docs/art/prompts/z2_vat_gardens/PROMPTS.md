# Prompts d'images sources — Zone Z2 (`z2_vat_gardens`, Jardins des cuves)

Toutes les sources sont générées via `generate_image` (modèle de prompt de `docs/ROADMAP.md`) et stockées sous `game/art_source/zones/z2_vat_gardens/`.
Conversion ASCII effectuée avec `tools/ascii_bake/bake.py` (`--kind map` pour les salles et le fond de combat, `--kind sprite --style lit` pour les ennemis et PNJ).

## Salles (`--kind map`)

- **`z2_room.png`** : Parvis d'entrée des Jardins des cuves — vestibule de pierre sombre avec deux colonnes de verre cylindriques vert toxique, brasero de campement, terminal mural câblé, arches aux quatre points cardinaux, vue de dessus 3/4.
- **`z2_nave.png`** : Grande nef des cuves (scène S3) — vaste salle gothique industrielle avec quatre hautes cuves cylindriques de verre vert toxique et rose-doré pâle, cuve centrale ouverte avec tuyaux vers le plafond, vue de dessus 3/4.
- **`z2_basins.png`** : Bassins de vidange — fosse souterraine brumeuse, tuyaux rouillés, grilles d'égout, eau stagnante vert toxique, vannes éteintes sur les côtés, vue de dessus 3/4.
- **`z2_nursery.png`** : Galerie des conduites — couloir de pierre et tuyaux de cuivre/fer rouillé, deux colonnes de liquide vert toxique, manomètres et câbles, vue de dessus 3/4.
- **`z2_conservatory.png`** : Serre noyée — ancienne verrière brisée envahie de racines pâles et d'eau stagnante, une grande cuve intacte baignée d'une lueur vert toxique, vue de dessus 3/4.

## Fond de combat (`--kind map`)

- **`z2_nave_battle.png`** : Vue frontale de combat dans la Grande nef des cuves — dalles humides au premier plan, rangées de cuves vert toxique à l'arrière-plan, tuyaux et brume basse.

## Ennemis (`--kind sprite --style lit`)

- **`z2_vat_emergent.png`** : L'Émergé des cuves — humanoïde adulte décharné et trempé sortant d'une cuve, câbles arrachés, luisant de liquide vert toxique, fond noir uni.
- **`z2_mire_leech.png`** : Sangsue de vidange — monstre biomécanique annelé brun-violet, gueule circulaire à crochets métalliques rouillés, deux tentacules, fond noir uni.
- **`z2_vat_warden.png`** : Garde-cuve mécanique — automate de laiton rouillé et d'acier sombre, réservoir dorsal vert toxique, pince industrielle à gauche, injecteur à droite, capteur optique vert, fond noir uni.

## PNJ (`--kind sprite --style lit`)

- **`z2_awakened_sleeper.png`** : Dormeur réveillé — homme adulte amaigri en tunique humide, marques de capteurs, mains tendues en supplication, fond noir uni.
- **`z2_vat_caretaker.png`** : La Gardienne des cuves — silhouette féminine adulte en robe d'infirmière tachée de rouille, masque de laiton lisse à fente lumineuse verte, lanterne verte et registre métallique, fond noir uni.
