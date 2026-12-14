# Références — rendu ASCII et animation (RPG 2D)

Complète `docs/references/REFERENCES.md` (analyse des six reels). Liens ouverts le 14 décembre 2026.

## Références du brief

| Référence | Ce qu'on en retient |
|---|---|
| Dokkaebi, reels 4, 5, 6 (liens dans `docs/references/REFERENCES.md`) | fond noir ; personnage dense en glyphes blancs et gris qui se détache d'un décor sombre ; pavés et herbe lisibles en glyphes clairsemés ; couleur réservée au feu orange, aux halos et aux traînées rouges |
| `docs/references/demon_reference.png` | silhouette noire à cornes ; yeux et sourire seuls éléments lumineux |
| Fear & Hunger (fichiers du jeu consultés hors dépôt, rien n'en est repris) | voir ci-dessous |

### Ce que la consultation de Fear & Hunger a appris

Consultation des données et images du jeu (projet RPG Maker MV, images déchiffrées hors dépôt, puis effacées de la copie de travail). Aucun fichier, texte, image, son, carte ou nom n'est entré dans ce dépôt.

- **Cartes** : grilles de tuiles de 48 px, petites (une vingtaine de tuiles de large), beaucoup de noir autour des zones jouables, murs vus de trois quarts (façade + sommet sombre), très peu de lumière.
- **Sprites de carte** : planches à quatre rangées de directions (bas, gauche, droite, haut), trois images de marche ; le groupe suit le meneur en file.
- **Combat** : écran séparé, fond fixe, ennemi dessiné en grand au centre, interface en fenêtres de texte ; les héros ne sont pas toujours visibles.
- **Ton** : chairs pâles et désaturées, rouge réservé aux plaies, monstres pensés membre par membre.

Limite : une partie des fichiers n'a pas pu être téléchargée (le serveur a refusé des requêtes répétées) ; les données, cartes, jeux de tuiles, ennemis et une partie des images ont été vus.

## RPG 2D d'horreur et rendu sombre

| Jeu | Intérêt |
|---|---|
| [Fear & Hunger](https://store.steampowered.com/app/1002300/) | modèle de structure du brief : exploration en tuiles, groupe en file, combat au tour par tour, mort permanente |
| [OMORI](https://store.steampowered.com/app/1150690/) | RPG 2D où l'horreur vient du contraste entre deux styles graphiques |
| [Undertale](https://store.steampowered.com/app/391540/) | rencontres où l'on n'est pas obligé de tuer (demandé par le brief) |
| [Darkest Dungeon](https://store.steampowered.com/app/262060/) | combat en vue de côté, groupe en ligne face au monstre, éclairage par la torche comme ressource |

## Shaders ASCII open source pour Godot

| Projet | Licence | Intérêt |
|---|---|---|
| [sjvnnings/godot-ascii-shader](https://github.com/sjvnnings/godot-ascii-shader) | MIT | post-traitement ASCII pour Godot |
| [kb173/godot-ascii-shader](https://github.com/kb173/godot-ascii-shader) | MIT | variante simple, bonne base de lecture |
| [joryleech/Godot-Ascii-Shader](https://github.com/joryleech/Godot-Ascii-Shader) | MIT | version Godot 4 |
| [nuzcraft/ascii-shader](https://github.com/nuzcraft/ascii-shader) | CC0 | collection de shaders orientés ASCII |
| [Ascii shader sur Godot Shaders](https://godotshaders.com/shader/ascii-shader/) | voir la page | exemple court |
| [PresidentMim/dokkaebi-ascii-game](https://github.com/PresidentMim/dokkaebi-ascii-game) | aucune licence indiquée | essai Godot inspiré de Dokkaebi ; à lire, pas à réutiliser |

Le shader du projet (`game/ascii/ascii_post.gdshader`) est écrit pour Exodia et ne reprend le code d'aucun de ces dépôts. Ce qu'il ajoute : une rampe de glyphes par classe d'objet grâce à un rendu de masque, des contours orientés, une désaturation par classe qui garde le rouge, un halo.

## Techniques

| Lien | Intérêt |
|---|---|
| [Acerola — I Tried Turning Games Into Text](https://www.youtube.com/watch?v=gg40RWiaHRY) | réduction, luminance, glyphes de contour selon la direction du bord |
| [AcerolaFX (code)](https://github.com/GarrettGunnell/AcerolaFX) | shader ASCII de la vidéo ci-dessus |
| [Alex Harri — ASCII characters are not pixels](https://alexharri.com/blog/ascii-rendering) | choisir le glyphe d'après sa forme ; piste d'amélioration |
| [Godot — lumières et ombres 2D](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) | `PointLight2D`, `LightOccluder2D`, normal maps en 2D |
| [Godot — Parallax2D](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html) | couches de profondeur |
| [Godot — SubViewport et World2D partagé](https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html) | deux rendus du même monde (image + masque) |
| [Rendu de sprites depuis des modèles 3D (Dead Cells, Motion Twin)](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-) | pipeline « modèle 3D rendu en sprites 2D » repris pour les héros et le monstre |

## Autres jeux en ASCII

| Jeu | Intérêt |
|---|---|
| [Effulgence RPG](https://store.steampowered.com/app/3302080/) | RPG entièrement en glyphes, effets lumineux |
| [Stone Story RPG](https://store.steampowered.com/app/603390/) | animation ASCII dessinée à la main, lisibilité des silhouettes |
| [Caves of Qud](https://store.steampowered.com/app/333640/) | RPG en tuiles-caractères, couleur réservée aux éléments importants |
| [Dwarf Fortress](https://store.steampowered.com/app/2218750/) | référence historique de l'interface en caractères |
| [Brogue: Community Edition](https://github.com/tmewett/BrogueCE) (AGPL, lu seulement) | un glyphe fixe par type de terrain (herbe, sol, mur, porte) : chaque tuile se reconnaît à son caractère ; repris comme idée pour les motifs de tuiles (§3 bis de la bible) |
| [Cogmind](https://store.steampowered.com/app/722730/) | interface entièrement en cadres et jauges ASCII sur la grille du jeu |

## Assets libres

| Source | Licence | Usage |
|---|---|---|
| [Dungeon Crawl 32x32 tiles](https://opengameart.org/content/dungeon-crawl-32x32-tiles) | CC0 | tuiles du château |
| [Dungeon Crawl 32x32 tiles supplemental](https://opengameart.org/content/dungeon-crawl-32x32-tiles-supplemental) | CC0 | réserve |
| [Quaternius — Universal Base Characters, Universal Animation Library](https://quaternius.com/) | CC0 | corps et animations |
| [Quaternius — Modular Character Outfits – Fantasy](https://quaternius.itch.io/modular-character-outfits-fantasy) | CC0 | tenues des héros |
| [JetBrains Mono](https://www.jetbrains.com/lp/mono/) | OFL 1.1 | police |
