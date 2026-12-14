# Références — rendu ASCII et animation

Complète `docs/references/REFERENCES.md` (analyse des six reels). Tous les liens ont été ouverts le 14 décembre 2026.

## Références du brief

| Référence | Ce qu'on en retient |
|---|---|
| Dokkaebi, reels 4, 5, 6 (liens dans `docs/references/REFERENCES.md`) | fond noir, décor en gros glyphes sombres, personnage en glyphes fins et clairs, feu orange, traînées rouges, halos, vue troisième personne et vue isométrique |
| `docs/references/demon_reference.png` | silhouette noire à cornes, yeux et sourire seuls éléments lumineux |
| Fear & Hunger (fichiers du jeu consultés hors dépôt, rien n'en est repris) | chairs pâles et désaturées, rouge réservé aux plaies, monstres pensés membre par membre, décors de pierre ternes, images de petite taille très lisibles en silhouette |

Limite de la consultation de Fear & Hunger : le script `tools/fetch_fnh_reference.py` a récupéré 4 935 fichiers et en a manqué 3 339 (le serveur a refusé une partie des téléchargements). Les données, les ennemis, les décors et les images ont pu être consultés ; les dossiers d'animations de combat et de personnages sur carte sont restés vides.

## Shaders ASCII open source pour Godot

| Projet | Licence | Intérêt |
|---|---|---|
| [sjvnnings/godot-ascii-shader](https://github.com/sjvnnings/godot-ascii-shader) | MIT | post-traitement ASCII pour Godot, le plus suivi |
| [kb173/godot-ascii-shader](https://github.com/kb173/godot-ascii-shader) | MIT | variante simple, bonne base de lecture |
| [joryleech/Godot-Ascii-Shader](https://github.com/joryleech/Godot-Ascii-Shader) | MIT | version Godot 4 |
| [nuzcraft/ascii-shader](https://github.com/nuzcraft/ascii-shader) | CC0 | collection de shaders orientés rendu ASCII |
| [Ascii shader sur Godot Shaders](https://godotshaders.com/shader/ascii-shader/) | voir la page | exemple court |
| [PresidentMim/dokkaebi-ascii-game](https://github.com/PresidentMim/dokkaebi-ascii-game) | aucune licence indiquée | essai Godot 4.4 inspiré de Dokkaebi ; à lire, pas à réutiliser |

Le shader du projet (`game/ascii/ascii_post.gdshader`) est écrit pour Exodia et ne reprend le code d'aucun de ces dépôts. Ce qu'il ajoute : plusieurs rampes de glyphes par type d'objet, deux tailles de cellule, halo.

## Techniques

| Lien | Intérêt |
|---|---|
| [Acerola — I Tried Turning Games Into Text](https://www.youtube.com/watch?v=gg40RWiaHRY) | méthode complète : réduction, luminance, glyphes de contour |
| [AcerolaFX (code)](https://github.com/GarrettGunnell/AcerolaFX) | shader ASCII de la vidéo ci-dessus |
| [Alex Harri — ASCII characters are not pixels](https://alexharri.com/blog/ascii-rendering) | choisir le glyphe d'après sa forme, pas seulement sa densité ; piste d'amélioration |
| [Godot — post-traitement personnalisé](https://docs.godotengine.org/en/stable/tutorials/shaders/custom_postprocessing.html) | documentation officielle |

## Autres jeux en ASCII

| Jeu | Intérêt |
|---|---|
| [Effulgence RPG](https://store.steampowered.com/app/3302080/) | RPG entièrement en glyphes dans un espace 3D, effets lumineux |
| [Stone Story RPG](https://store.steampowered.com/app/603390/) | animation ASCII dessinée à la main, lisibilité des silhouettes |
| [Dwarf Fortress](https://store.steampowered.com/app/2218750/) | référence historique de l'interface en caractères |

## Packs de modèles

| Source | Licence |
|---|---|
| [KayKit Dungeon Remastered](https://kaylousberg.itch.io/kaykit-dungeon-remastered) | CC0 |
| [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) | CC0 |
| [KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons) | CC0 |
| [Quaternius](https://quaternius.com/) | CC0 |
| [Kenney](https://kenney.nl/assets) | CC0 |
| [JetBrains Mono](https://www.jetbrains.com/lp/mono/) | OFL 1.1 |
