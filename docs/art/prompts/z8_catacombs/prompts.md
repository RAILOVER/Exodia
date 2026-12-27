# Z8 — Les Catacombes des dormeurs : prompts

Modèle de `docs/ROADMAP.md`. Sources dans `game/art_source/zones/z8_catacombs/<nom>.png`.

**Préfixe commun** : « Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d'horreur 2D. [SUJET]. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les cuves et écrans de Medusa. Éclairage chaud et directionnel de torches, ombres profondes. Formes très lisibles, silhouettes nettes, éléments bien séparés, joints de dalles marqués. Aucun texte, aucun logo. »

## Salles (suffixe : « Vue de dessus 3/4, cadrage complet de la salle, format paysage 3:2, aucun personnage ni créature »)

| Fichier | [SUJET] |
|---|---|
| `z8_chute` | Fond d'une goulotte d'évacuation en pierre : bouche de métal rouillé en haut, tas de bracelets d'étiquettes, civières brisées, brume épaisse |
| `z8_ossuary` | Ossuaire voûté : murs de crânes et de numéros gravés, pilier central, bougie votive, passages à gauche, à droite et en haut |
| `z8_vigil` | Petite chambre de fossoyeur : feu de camp au centre gauche, paillasse, pelles, lanterne suspendue, sortie en bas |
| `z8_gutter` | Canal de drainage traversant la salle, liquide vert luminescent dans un puisard à droite, passerelles de dalles de part et d'autre |
| `z8_niches` | Galerie de niches funéraires le long du mur du haut, corps endormis suggérés sous des linceuls, câbles, veilleuse |
| `z8_furnace` | Four crématoire de métal ancien à la gueule rougeoyante, rails, chariot, pupitre avec un registre en bas à gauche |

## Sprites (suffixe : « Vue de face, sujet unique en pied, entier, fond noir uni », ≥ 1024 px)

| Fichier | [SUJET] | Cuisson vers |
|---|---|---|
| `z8_tag_gleaner` | Homme voûté et décharné, tablier de cuir, sac rempli de bracelets d'étiquettes, long crochet | `enemies/` |
| `z8_drain_sac` | Corps adulte gonflé de liquide de cuve vert, peau translucide couturée, bras lourds, pas de jambes distinctes, habillé de linceuls | `enemies/` |
| `z8_gravedigger` | Vieux fossoyeur au sourire trop large, manteau gris-brun, grande pelle, lanterne, bracelet de cuve au poignet | `enemies/` et `npcs/` |
| `z8_unwoken_husk` | Femme adulte tirée de sa niche, linceul long, câbles de cuve sortant des bras, yeux ouverts et vides | `enemies/` |
| `z8_ash_porter` | Automate porteur de four, chenilles, grande pince, tisonnier rougi, optique unique | `enemies/` |
| `z8_unwoken` | Femme adulte endormie assise dans une niche, linceul, yeux fermés, sourire trop large | `npcs/` |
| `z8_sump` | Puisard de pierre rond rempli de liquide vert, fiole scellée au fond | `npcs/` |

## Cuisson

```bash
python3 tools/ascii_bake/bake.py --kind map --src game/art_source/zones/z8_catacombs/<salle>.png --out game/assets/baked/zones/z8_catacombs/<salle>.png
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src game/art_source/zones/z8_catacombs/<id>.png --out game/assets/baked/<enemies|npcs>/<id>.png
```
