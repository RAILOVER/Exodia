# Bible artistique — RPG 2D en rendu ASCII

Document de référence pour tout ce qui s'affiche à l'écran. Chaque règle est vérifiable dans `game/` (scène `scenes/main.tscn`). En jeu, **F1** fait défiler trois vues : rendu final, image 2D brute, masque des classes de glyphes.

Sources : `docs/BRIEF.md` (dont la « Correction du créateur » : jeu 2D type RPG, pas de scène 3D), `docs/references/REFERENCES.md` (reels Dokkaebi 4, 5, 6), `docs/references/demon_reference.png`, et `docs/art/REFERENCES.md`.

## 1. Principe

1. Le jeu est un **RPG 2D** : cartes en tuiles vues de dessus, sprites animés, écran de combat séparé.
2. La scène 2D (tuiles, sprites, lumières 2D) est dessinée dans une petite image : **un pixel par cellule de texte**.
3. Un shader plein écran (`game/ascii/ascii_post.gdshader`) remplace chaque cellule par un glyphe coloré.
4. Le joueur ne voit jamais la 2D brute : uniquement des glyphes sur fond noir, plus l'interface.
5. L'impression de relief (« fausse 3D ») ne vient d'aucune géométrie 3D : ombrage des glyphes, lumières 2D dynamiques avec ombres portées, normal maps, couches de profondeur et parallaxe, ombres au sol.

Règles fixes :

- Fond noir pur `#000000`. Une cellule trop sombre ne dessine rien.
- Sprites (personnages, monstres, flammes, accessoires) : glyphe choisi par la **luminosité** de la cellule, dans la rampe de sa classe (§3).
- Tuiles (sol, herbe, terre, murs, porte) : glyphe choisi par le **motif** de la tuile (joints des pavés, brins d'herbe, briques, planches) ; la lumière ne règle que son intensité (§3 bis). Chaque tuile se reconnaît.
- **Couleur d'origine** conservée mais désaturée selon la classe (§4) : la couleur vive est réservée aux lueurs.
- Silhouettes des personnages et monstres soulignées par des **glyphes de contour orientés** (`|`, `/`, `-`, `\`).

## 2. Grille et taille de cellule

| Élément | Valeur | Où |
|---|---|---|
| Lignes de cellules | 68 par défaut (réglable par pas de 6, Page préc. / Page suiv.), bornées pour garder des cellules d'au moins 10 px et au moins 100 colonnes ; fenêtre minimale 1024 × 576 | `AsciiView.rows`, `MIN_CELL_PX`, `MIN_COLS` |
| Colonnes en 16:9 | 121 (cible des reels 4-5 : 100 à 140) | calculé |
| Cellule en 1080p | 15,9 × 15,9 px | calculé |
| Cellule en 720p | 10,6 × 10,6 px | calculé |
| Cellules | carrées, glyphe centré | atlas 48 px par case |
| Hauteur visible de la carte | 5,5 tuiles de 32 px (une tuile ≈ 12 cellules) | `Exploration.VISIBLE_TILES_Y` |
| Héros sur la carte | environ 20 cellules de haut | planches `*_map.png` |
| Monstre en combat | environ 55 cellules de haut | planche `monster_battle.png` |

La grille est fixe à l'écran : les glyphes ne bougent pas, c'est le monde qui « passe dessous ». Les motifs des tuiles sont accrochés au monde et défilent avec lui. Un pavé fait environ 6 × 6 cellules, une silhouette 20 cellules de haut : « personnage dense, décor espacé », comme dans les reels.

## 3. Classes et jeux de glyphes

Chaque sprite peut porter une classe : `AsciiView.tag(sprite, AsciiView.GlyphClass.X)`. Une copie du sprite en aplat est dessinée dans un second rendu (le **masque**), qui dit au shader quelle rampe utiliser. Ce qui n'est pas marqué est du décor.

| Classe | Rampe (sombre → clair) | Usage |
|---|---|---|
| `ENVIRONMENT` | `` .,:;-~=+icuoaenx`` | sols, murs, colonnes : ponctuation et minuscules légères |
| `CHARACTER` | `` .:-=+szSZNGHM#W`` | héros et PNJ : lettres pleines, denses |
| `MONSTER` | `` .'^xYVX%K&$@`` | monstres : formes anguleuses et symboles |
| `LIGHT` | `` .'"!^*|(){}#`` | flammes, étincelles, magie |
| `CORRUPTION` | `` .:|\/1#0`` | démon, cuves, tout ce qu'Exodia a touché |
| Contours | `` |/-\ `` | bord des silhouettes, choisi selon la direction du bord |

- Police : JetBrains Mono Bold (OFL), ASCII imprimable uniquement.
- 16 niveaux par rampe. L'atlas est généré par `game/tools/build_glyph_atlas.py` ; on ne le retouche jamais à la main.
- Un léger bruit par cellule mélange deux niveaux voisins pour éviter les aplats d'un seul caractère.
- Les personnages et monstres ont une luminosité plancher (`entity_floor` = 0,55) : une silhouette se lit même dans l'ombre.
- Les murs du décor portent aussi une copie de masque `ENVIRONMENT` (`tag(sprite, ENVIRONMENT, true)`) : elle cache ce qui passe derrière eux sans effacer leur motif de briques.
- **Détourage** : une cellule de décor qui touche un personnage ou un monstre reste vide. La silhouette est séparée du sol par un liseré noir d'une cellule (`entity_gap`).

## 3 bis. Motifs des tuiles

La scène d'exploration fournit une **carte des matières** (`Exploration.material_map`, un pixel par tuile, valeurs de `AsciiView.TileMaterial`). Pour chaque cellule de décor sans sprite, le shader retrouve la tuile sous la cellule et dessine son motif, calculé en pixels du monde (le motif ne « glisse » pas quand la caméra bouge).

| Matière | Motif | Glyphes |
|---|---|---|
| `PAVING` (dalles, sang) | dalles de 16 px en quinconce, tracées par leurs joints ; quelques grains à l'intérieur | `-` `|` `+`, `.` `,` |
| `GRASS` | brins penchés dans les deux sens, 60 % des cellules | `/` `\` `,` `'` `"` |
| `DIRT` | grains épars, 40 % des cellules | `.` `:` `~` `,` |
| `BRICK_WALL` (façade) | briques de 16 × 8 px en quinconce | `_` `|`, intérieur `=` |
| `WALL_TOP` (sommet) | hachure en damier, sombre : masse pleine à côté du sol | `:` |
| `WOOD_DOOR` (vantaux de la porte) | planches verticales et deux ferrures | `|` `=`, intérieur `:` |

- Intensité : couleur éclairée × `pattern_gain` (2,4) × poids du glyphe (joints plus clairs que l'intérieur). En dessous de `pattern_black` (0,06), la cellule est noire.
- Les motifs sont dans les rangées 6 et 7 de l'atlas (`PATTERNS` dans `build_glyph_atlas.py`) ; le shader les désigne par leur colonne.
- Sans carte des matières (écran de combat), tout le décor utilise la rampe de luminosité.

## 4. Palette

Les couleurs viennent des lumières. Les tuiles et sprites gardent leur teinte, puis le shader la désature selon la classe.

| Classe | Saturation conservée |
|---|---|
| Décor | 35 % |
| Personnages | 12 % (blanc/gris) |
| Monstres | 8 % (blanc/gris), sauf le rouge |
| Lueurs | 125 % |
| Corruption | 100 % |

| Rôle | Couleur | Réglage |
|---|---|---|
| Fond | `#000000` | toujours |
| Ambiance carte | gris-bleu `#333340` : la zone autour du groupe reste lisible, le noir commence au-delà du rayon des torches | `CanvasModulate` de la carte |
| Feu (torches) | orange `#FF9E4D` | `PointLight2D` qui vacille |
| Torche du meneur | orange pâle `#FFB36B` | suit le meneur |
| Sang / yeux du monstre | rouge `#FF140A` | lumière portée par le monstre ; le rouge garde toute sa saturation (`blood_keep`) |
| Combat | gris froid + deux torches | `CanvasModulate` et lumières de `battle.gd` |
| Corruption (démon, Exodia) | vert acide `#39FF6A` et rouge sang | réservé, voir §8 et §9 |
| Interface | blanc cassé `#C7C7B8` | texte |

Règles :

- Au moins **50 % des cellules vides** sur un plan d'exploration (vérifier avec une capture) : les motifs dessinent les joints et les brins, pas des aplats.
- Toute la zone autour du groupe se lit (sol, murs, porte) ; seules les zones hors de portée des lumières sont noires.
- Le rouge saturé est réservé au sang, aux yeux et attaques des monstres, au démon.
- Le vert acide est réservé à la corruption et à la technologie d'Exodia. Jamais ailleurs.
- Les sols restent plus sombres que les silhouettes (dalles à 50 % de luminosité) ; les sommets de murs sont à 30 % et éclairés sans être ombrés par leur propre mur (`light_mask` 2).
- Monstres : teinte pâle à reflet rouge froid (`monster_tint`), les héros restent blancs/gris.

## 5. Relief sans 3D

| Procédé | Technique | Où |
|---|---|---|
| Lumières dynamiques | `PointLight2D` (torches murales, torche du meneur, yeux du monstre) qui vacillent | `exploration.gd`, `monster.gd`, `battle.gd` |
| Ombres portées des murs | `LightOccluder2D` sur chaque mur : la lumière ne traverse pas | `exploration.gd` |
| Normal maps | chaque tuile et planche a sa normal map (`*_n.png`), réunies dans un `CanvasTexture` : la lumière glisse sur les reliefs | `SpriteBank` |
| Ombres au sol | tache sombre sous chaque personnage | `PartyMember.add_blob_shadow` |
| Façades de murs | rangée de façade en briques sous chaque mur, sommet hachuré plus sombre : effet « vue de trois quarts » | `exploration.gd`, §3 bis |
| Couches et parallaxe | brume en `Parallax2D` au-dessus de la carte ; en combat, fond de maçonnerie, sol en bandes de perspective, monstre devant | `exploration.gd`, `battle.gd` |
| Tri en profondeur | les sprites sont triés par leur position verticale (`y_sort`) | calque des entités |

## 6. Carte d'exploration

- Vue de dessus, tuiles de 32 px, déplacement case par case (0,24 s par pas, 0,15 s en courant).
- Le meneur est suivi de deux compagnons en file, qui reprennent ses cases précédentes.
- Collisions : murs, colonnes, torches murales et membres du groupe bloquent la case.
- Les cartes sont écrites en texte dans le script (une lettre par tuile), voir la légende en tête de `exploration.gd`.
- Leçon tirée de la consultation des fichiers de Fear & Hunger (sans rien en reprendre) : cartes de 17 à 30 tuiles de large, beaucoup de noir autour des zones jouables, peu de sources de lumière, sprites de 48 × 64 avec quatre rangées de directions, ennemis de combat dessinés en grand sur un fond fixe.

## 7. Personnages et monstres

Personnages :

- Proportions adultes (modèles Quaternius, voir §12).
- Classe `CHARACTER` : blancs et gris, denses, avec contour.
- Planches carte : 4 rangées (bas, gauche, droite, haut), 8 images de marche puis 4 d'attente, 48 × 64 px.
- Planches combat : vue de dos, 128 × 160 px, attente, attaque, coup reçu.

Monstres :

- Classe `MONSTER`, jamais la rampe des humains.
- Corps humain déformé : cou deux fois plus long, bras étirés, mains agrandies, tête écrasée, posture accroupie sur la carte.
- Toujours une source rouge (yeux) visible avant la silhouette.
- Sur la carte, il poursuit le meneur quand il le voit ; au contact, le combat commence.
- Leçon tirée de Fear & Hunger (consultation) : chairs pâles et désaturées, rouge seulement sur les plaies et les yeux.

## 8. Écran de combat

- Écran séparé, rendu par le même shader ASCII. Fondu au noir à l'entrée et à la sortie.
- Monstre grand format au centre, face aux trois héros vus de dos au premier plan.
- Menu : Attaquer, Se défendre, Fuir. Journal de combat en haut, jauges de PV en caractères (`[#####.....]`), le tout dans des cadres ASCII (§11).
- L'écran est une **couche d'affichage** : `Battle.setup(données)` reçoit les noms, planches et PV, puis des appels (`say`, `prompt`, `play_hero_attack`, `set_hero_hp`, `play_defeat`…) l'animent. Les règles (dégâts, fuite, tours) n'y sont pas : dans le prototype, `DemoBattleRules` les simule en attendant les systèmes de l'équipe gameplay.
- Coups : le héros avance, le monstre clignote en blanc, l'écran tremble ; attaque du monstre en rouge.
- **La mort d'un seul héros fait perdre les trois** (brief) : défaite immédiate.
- Rencontres « spéciales » façon Undertale : prévues par le brief, pas encore dans le prototype.

## 9. Le démon

D'après `docs/references/demon_reference.png` : silhouette noire, cornes, grand sourire fendu, yeux allongés, langue tirée, aura sombre.

- Classe `CORRUPTION`, corps **presque noir** : il se lit en creux.
- Seuls éléments lumineux : les **yeux** et le **sourire**, en rouge sang.
- Les cornes doivent se lire en silhouette, sur la carte comme en combat.
- Aura : autour de lui, le décor passe dans la rampe `CORRUPTION` et tremble.
- Sous l'apparence de la fille : classe `CHARACTER`, puis les yeux rougissent et le sourire s'élargit. C'est le seul personnage autorisé à changer de classe.
- On garde les principes du personnage de référence, pas son dessin (voir questions ouvertes).

## 10. Les cuves et la scène de séduction

Cadre fixé dans le brief : suggestion, puis bascule dans l'horreur, **aucune scène sexuelle explicite**.

- Cuve : cylindre en glyphes de décor, liquide vert acide très sombre, classe `CORRUPTION`.
- Vision ou séduction : l'écran se réchauffe, les glyphes s'arrondissent, on ne voit que des **silhouettes floues en glyphes**, jamais d'anatomie. Le reste passe par le son et la coupe.
- Bascule : passage d'un coup à la rampe `CORRUPTION`, teinte rouge sang ; la décapitation est montrée (brief), en glyphes rouges.

## 11. Interface et texte

- L'interface est posée **sur la même grille** que le rendu (`AsciiCanvas`, `game/ui/ascii_canvas.gd`) : cadres et jauges à un caractère par cellule ; le texte (`AsciiCanvas.text`) part du bord d'une cellule avec l'espacement naturel de la police, soit environ deux lettres par cellule, à la même taille que les glyphes du monde. Rien n'est passé dans le shader : le texte reste net.
- Cadres `+-|`, fond noir plein sous chaque cadre, titres dans le bord supérieur (`+- Actions -+`).
- Jauges `[########......]` ; couleurs : cadre gris `#73737A`, texte `#D1D1D1`, inactif `#737373`, sélection blanc, danger rouge `#E61F14`. Aucune autre teinte.
- Aucune icône bitmap.
- Tout texte reste lisible en 1280 × 720.

## 12. Ajouter un asset

**Tuile**

1. Prendre la tuile dans un pack libre (CC0 de préférence), noter source et licence dans `game/CREDITS.md`.
2. La copier dans `game/art_source/tiles/dcss/` (dossier ignoré par Godot ; le script prend toutes les PNG de ce dossier).
3. Depuis `game/`, relancer `python3 tools/build_tile_atlas.py` : l'atlas, sa normal map et l'index sont régénérés.
4. L'utiliser par son nom : `SpriteBank.tile("nom")`.

**Personnage ou monstre**

1. Modèle `.glb`/`.gltf` libre, de préférence sur le squelette de l'Universal Animation Library de Quaternius (les animations s'appliquent alors directement). Le copier dans `game/art_source/models/<pack>/` avec sa licence.
2. Ajouter une ligne aux tâches de `game/tools/bake_sprites.gd` : nom de planche, modèle, taille d'image, angle de caméra, directions, animations et nombre d'images.
3. Depuis `game/`, lancer `godot --path . --script tools/bake_sprites.gd` : la planche et sa normal map arrivent dans `assets/sprites/`.
4. En jeu : `SpriteBank.sheet("nom")`, puis `AsciiView.tag(sprite, classe)`.
5. Vérifier avec F1 : silhouette lisible, rien de coupé en bas des images, classe correcte dans la vue masque.

**Glyphes** : modifier `RAMPS`, `EDGES` ou `PATTERNS` dans `tools/build_glyph_atlas.py`, relancer le script puis l'import Godot (`godot --headless --path . --import`), mettre à jour le §3. Les colonnes de `PATTERNS` sont utilisées par `tile_pattern()` dans le shader : ne pas les réordonner sans le modifier.

**Matière de tuile** : ajouter une valeur à `AsciiView.TileMaterial`, son motif dans `tile_pattern()` du shader, et l'attribuer dans `Exploration._material_of()`.

## 13. Packs libres retenus

| Pack | Auteur | Licence | Usage |
|---|---|---|---|
| Dungeon Crawl 32x32 tiles | contributeurs DCSS / Project Utumno | CC0 | tuiles du château |
| Universal Base Characters | Quaternius | CC0 | corps du monstre |
| Modular Character Outfits – Fantasy | Quaternius | CC0 | héros |
| Universal Animation Library | Quaternius | CC0 | animations |
| JetBrains Mono | JetBrains | OFL 1.1 | police des glyphes et de l'interface |

Les anciens packs 3D KayKit du premier prototype ont été retirés.

## 14. Performance

- Objectif : 60 images/seconde sur un PC modeste. Moteur de rendu « Compatibilité » (OpenGL 3.3).
- La scène 2D est dessinée en 121 × 68 pixels, deux fois (image et masque) ; le shader fait une trentaine de lectures par pixel d'écran.
- **Non mesuré sur une vraie carte graphique** : la machine de développement n'en a pas (rendu logiciel). À mesurer sur le PC cible.
- Garde-fous : une dizaine de lumières 2D au plus à l'écran, ombres seulement sur les torches.

## Questions ouvertes

Décisions qui reviennent au créateur :

1. **Démon.** Jusqu'où coller au personnage de référence ? Un dessin trop proche d'un manga existant pose un risque de droits pour Steam.
2. **Densité de la grille.** 68 lignes (121 colonnes) par défaut, comme les reels 4-5 : à confirmer sur l'écran cible.
3. **Sprites rendus depuis des modèles 3D libres** (images fixes, aucune 3D en jeu) ou sprites 2D dessinés ? Les packs 2D libres aux proportions adultes et en 4 directions sont rares ; le rendu de modèles CC0 donne des planches cohérentes et faciles à étendre.
4. **Vert acide** pour la corruption et la technologie : à valider.
5. **PC cible** pour mesurer les 60 images/seconde.
6. **Cuves et séduction** : le niveau de suggestion du §10 convient-il ?
