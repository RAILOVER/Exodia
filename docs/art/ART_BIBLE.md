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
- Glyphe choisi par la **luminosité** de la cellule, dans la rampe de sa classe (§3).
- **Couleur d'origine** conservée mais désaturée selon la classe (§4) : la couleur vive est réservée aux lueurs.
- Silhouettes des personnages et monstres soulignées par des **glyphes de contour orientés** (`|`, `/`, `-`, `\`).

## 2. Grille et taille de cellule

| Élément | Valeur | Où |
|---|---|---|
| Lignes de cellules | 150 par défaut (réglable de 60 à 240, Page préc. / Page suiv.) | `AsciiView.rows` |
| Cellule en 1080p | 7,2 × 7,2 px | calculé |
| Cellule en 720p | 4,8 × 4,8 px | calculé |
| Cellules | carrées, glyphe centré | atlas 48 px par case |
| Hauteur visible de la carte | 6,5 tuiles de 32 px | `Exploration.VISIBLE_TILES_Y` |
| Héros sur la carte | environ 35 cellules de haut | planches `*_map.png` |
| Monstre en combat | environ 110 cellules de haut | planche `monster_battle.png` |

La grille est fixe à l'écran : les glyphes ne bougent pas, c'est le monde qui « passe dessous ». Les tuiles sont plus petites que les sprites en cellules : un pavé fait environ 23 cellules, une silhouette en fait 35, ce qui donne la lecture « personnage dense, décor espacé » des reels.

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
- Les murs du décor portent aussi une copie de masque `ENVIRONMENT` : elle cache ce qui passe derrière eux.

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
| Ambiance carte | gris-bleu `#333340` | `CanvasModulate` de la carte |
| Feu (torches) | orange `#FF9E4D` | `PointLight2D` qui vacille |
| Torche du meneur | orange pâle `#FFB36B` | suit le meneur |
| Sang / yeux du monstre | rouge `#FF140A` | lumière portée par le monstre ; le rouge garde toute sa saturation (`blood_keep`) |
| Combat | gris froid + deux torches | `CanvasModulate` et lumières de `battle.gd` |
| Corruption (démon, Exodia) | vert acide `#39FF6A` et rouge sang | réservé, voir §8 et §9 |
| Interface | blanc cassé `#C7C7B8` | texte |

Règles :

- Au moins **50 % des cellules noires ou presque** sur un plan d'exploration (vérifier avec une capture).
- Le rouge saturé est réservé au sang, aux yeux et attaques des monstres, au démon.
- Le vert acide est réservé à la corruption et à la technologie d'Exodia. Jamais ailleurs.
- Les sols restent plus sombres que les silhouettes (dalles à 50 % de luminosité) ; les sommets de murs sont presque noirs.

## 5. Relief sans 3D

| Procédé | Technique | Où |
|---|---|---|
| Lumières dynamiques | `PointLight2D` (torches murales, torche du meneur, yeux du monstre) qui vacillent | `exploration.gd`, `monster.gd`, `battle.gd` |
| Ombres portées des murs | `LightOccluder2D` sur chaque mur : la lumière ne traverse pas | `exploration.gd` |
| Normal maps | chaque tuile et planche a sa normal map (`*_n.png`), réunies dans un `CanvasTexture` : la lumière glisse sur les reliefs | `SpriteBank` |
| Ombres au sol | tache sombre sous chaque personnage | `PartyMember.add_blob_shadow` |
| Façades de murs | rangée de façade sous chaque mur, sommet du mur presque noir : effet « vue de trois quarts » | `exploration.gd` |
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
- Menu : Attaquer, Se défendre, Fuir. Journal de combat en haut, jauges de PV en caractères (`[#####.....]`).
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

- Le texte d'interface n'est **pas** passé dans le shader : il est dessiné net par-dessus, en JetBrains Mono Bold.
- Taille minimale 16 px en 1080p ; couleur blanc cassé ; rouge uniquement pour le danger.
- Cadres en caractères ASCII, fond noir, aucune icône bitmap.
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

**Glyphes** : modifier `RAMPS` ou `EDGES` dans `tools/build_glyph_atlas.py`, relancer le script, mettre à jour le §3.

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
- La scène 2D est dessinée en environ 267 × 150 pixels, deux fois (image et masque) ; le shader fait une vingtaine de lectures par pixel d'écran.
- **Non mesuré sur une vraie carte graphique** : la machine de développement n'en a pas (rendu logiciel). À mesurer sur le PC cible.
- Garde-fous : une dizaine de lumières 2D au plus à l'écran, ombres seulement sur les torches.

## Questions ouvertes

Décisions qui reviennent au créateur :

1. **Démon.** Jusqu'où coller au personnage de référence ? Un dessin trop proche d'un manga existant pose un risque de droits pour Steam.
2. **Densité de la grille.** 150 lignes par défaut : plus fin (plus lisible) ou plus gros (plus « ASCII ») ?
3. **Sprites rendus depuis des modèles 3D libres** (images fixes, aucune 3D en jeu) ou sprites 2D dessinés ? Les packs 2D libres aux proportions adultes et en 4 directions sont rares ; le rendu de modèles CC0 donne des planches cohérentes et faciles à étendre.
4. **Vert acide** pour la corruption et la technologie : à valider.
5. **PC cible** pour mesurer les 60 images/seconde.
6. **Cuves et séduction** : le niveau de suggestion du §10 convient-il ?
