# Bible artistique — rendu ASCII

Document de référence pour tout ce qui s'affiche à l'écran. Chaque règle est vérifiable dans `game/` (scène `scenes/render_reference.tscn`, touche F1 pour comparer avec le rendu 3D brut).

Sources : `docs/BRIEF.md`, `docs/references/REFERENCES.md` (reels Dokkaebi 4, 5, 6), `docs/references/demon_reference.png`, et les références de `docs/art/REFERENCES.md`.

## 1. Principe

1. Le monde est une vraie scène 3D (modèles, lumières, ombres, animations).
2. Elle est dessinée dans une image minuscule : **un pixel par cellule de texte**.
3. Un shader plein écran (`game/ascii/ascii_post.gdshader`) remplace chaque cellule par un glyphe.
4. Le joueur ne voit jamais la 3D brute : uniquement des glyphes colorés sur fond noir.

Règles fixes :

- Le fond est noir pur `#000000`. Une cellule sans lumière ne dessine rien.
- Le glyphe est choisi par la **luminosité** de la cellule : plus c'est clair, plus le glyphe est « plein ».
- La **couleur d'origine** de la cellule est conservée (teinte du modèle + teinte des lumières).
- Aucun contour, aucun aplat, aucune texture visible : seuls les glyphes et les lueurs existent.

## 2. Grille et taille de cellule

| Élément | Valeur | Où |
|---|---|---|
| Lignes de cellules fines | 108 (réglable de 60 à 270, Page préc. / Page suiv.) | `AsciiView.rows` |
| Cellule fine en 1080p | 10 × 10 px | calculé |
| Cellule fine en 720p | ~6,7 × 6,7 px | calculé |
| Cellule de décor | 2 × 2 cellules fines (20 px en 1080p) | `AsciiView.coarse_factor` |
| Cellules carrées | oui, le glyphe est centré dans sa case | atlas |

Deux tailles cohabitent, comme dans Dokkaebi : le **décor** est en gros glyphes espacés, les **personnages, monstres et lumières** en glyphes fins et denses. C'est ce contraste qui détache les silhouettes.

La grille est fixe à l'écran : les glyphes ne bougent pas, c'est la scène qui « passe dessous ».

## 3. Jeux de glyphes

Cinq rampes, de la plus sombre à la plus claire. Chaque objet 3D porte une classe (`AsciiView.tag(node, classe)`), le décor étant la classe par défaut.

| Classe | Rampe | Usage |
|---|---|---|
| `ENVIRONMENT` | `` .,:;-~+=<>[]`` | sols, murs, mobilier : ponctuation, traits, crochets |
| `CHARACTER` | `` .:+=szSZNG#WM`` | héros et PNJ humains : lettres pleines |
| `MONSTER` | `` .'^x%XYVK&$@`` | monstres : formes anguleuses, croix, symboles |
| `LIGHT` | `` .'"^*!|)(}{#`` | flammes, étincelles, magie |
| `CORRUPTION` | `` .:|\/1#0`` | démon, cuves, tout ce que le démon ou Exodia a touché : chiffres et barres |

- Police : JetBrains Mono Bold (licence OFL), ASCII imprimable uniquement (codes 32 à 126).
- 16 niveaux de luminosité par rampe. L'atlas est généré par `game/tools/build_glyph_atlas.py` ; on ne le retouche jamais à la main.
- Un léger décalage aléatoire par cellule mélange deux glyphes voisins de la rampe, pour éviter les aplats d'un seul caractère.
- Une classe = une rampe. On ne mélange pas deux rampes sur un même objet.

## 4. Palette

Les couleurs viennent des lumières, pas des textures. Les modèles gardent leurs teintes d'origine mais la scène est sous-exposée : ce qui n'est pas éclairé disparaît.

| Rôle | Couleur | Réglage |
|---|---|---|
| Fond | `#000000` | toujours |
| Nuit / lune | bleu froid `#7380CC` | lumière directionnelle faible |
| Ambiance | bleu-violet `#384066` | lumière ambiante |
| Feu (torches, bougies) | orange `#FF8C2E`, cœur `#FFE68C` | énergie qui vacille |
| Sang / menace | rouge `#FF0F0A` | yeux et lueur des monstres |
| Lanterne du héros | blanc froid `#BFCCFF` | faible, suit le meneur |
| Corruption (démon, Exodia) | vert acide `#39FF6A` et rouge sang | réservé, voir §7 et §8 |
| Interface | blanc cassé `#C7C7B8` | texte |

Règles :

- Au moins **60 % des cellules noires ou presque** sur un plan d'exploration normal.
- Le rouge saturé est réservé au sang, aux monstres et au démon. Jamais pour du décor neutre.
- Le vert acide est réservé à la corruption et à la technologie d'Exodia/Medusa. Jamais ailleurs.
- Deux sources chaudes maximum visibles en même temps dans un intérieur, pour garder l'obscurité.

## 5. Lueurs

| Lueur | Technique | Vérification |
|---|---|---|
| Halo | les cellules très claires débordent en lumière douce derrière les glyphes voisins (`halo_strength`, `halo_radius`) | autour des torches |
| Feu | lumière orange dont l'intensité vacille + particules en classe `LIGHT` | `scripts/torch.gd` |
| Rouge sang | lumière rouge portée par le monstre + yeux émissifs | `scripts/monster.gd` |

Le halo est la seule chose qui ne soit pas un glyphe. Il reste discret : on doit toujours lire les caractères à travers.

## 6. Personnages et monstres

Personnages :

- Glyphes fins, rampe `CHARACTER`, exposition plus forte que le décor : le héros se lit toujours.
- Vus de dos en troisième personne ; la caméra se replace derrière le meneur quand il marche.
- Silhouette avant détail : capuche, cape, arme doivent se reconnaître en 40 cellules de haut.

Monstres :

- Rampe `MONSTER`, jamais la rampe des humains : on sent qu'ils ne sont « pas faits de la même matière ».
- Toujours une source rouge (yeux, plaie, lueur au sol) visible avant la silhouette.
- Immobiles et presque invisibles tant que le groupe est loin, puis réveil animé.
- Leçon tirée de la consultation des fichiers de Fear & Hunger (sans rien en reprendre) : chairs pâles et désaturées, rouge uniquement sur les plaies, corps pensés membre par membre. Chez nous : monstres peu saturés, rouge localisé, et modèles découpables par membre (voir questions ouvertes).

## 7. Le démon

D'après `docs/references/demon_reference.png` : silhouette noire, cornes, grand sourire fendu, yeux allongés, langue tirée, aura sombre.

- Corps en classe `CORRUPTION`, **presque noir** : il se lit en creux, par les glyphes qu'il éteint autour de lui.
- Seuls éléments lumineux : les **yeux** et le **sourire**, en rouge sang, dessinés en glyphes fins et pleins (`#`, `0`).
- Les cornes sont le signe distinctif de la silhouette ; elles doivent se lire même en isométrique.
- Aura : autour de lui, les glyphes du décor sont remplacés par ceux de la rampe `CORRUPTION` et tremblent.
- Sous l'apparence de la fille : rampe `CHARACTER` normale, puis les yeux passent au rouge et le sourire s'élargit cellule par cellule. C'est le seul personnage autorisé à changer de rampe.
- Le personnage de référence vient d'un manga existant : on en garde les principes (silhouette, sourire, yeux), pas le dessin. Voir questions ouvertes.

## 8. Les cuves

Cadre fixé dans le brief : suggestion, puis bascule dans l'horreur, **aucune scène sexuelle explicite**.

- Cuve éteinte : cylindre en glyphes de décor, liquide en vert acide très sombre, classe `CORRUPTION`.
- Vision de plaisir : l'écran se réchauffe (rose-orangé), les glyphes deviennent ronds et lents, on ne voit que des **silhouettes floues en glyphes**, jamais d'anatomie lisible. Le reste passe par le son.
- Bascule : les glyphes passent d'un coup à la rampe `CORRUPTION`, la teinte vire au rouge sang, les silhouettes se déforment en monstre.
- Retour : l'écran se vide en noir cellule par cellule.

## 9. Interface et texte

- Le texte d'interface n'est **pas** passé dans le shader : il est dessiné net, par-dessus, dans la même police (JetBrains Mono Bold).
- Taille : un multiple de la cellule fine, au minimum 2 cellules de haut (20 px en 1080p).
- Couleur : blanc cassé `#C7C7B8` ; rouge sang uniquement pour le danger et la jauge d'Humanisme basse.
- Cadres en caractères ASCII (`+`, `-`, `|`), fond noir, aucun dégradé ni icône bitmap.
- Les dialogues s'affichent caractère par caractère.
- Tout texte doit rester lisible en 1280 × 720.

## 10. Caméras

| Mode | Réglage | Usage |
|---|---|---|
| Troisième personne | perspective, 55°, derrière et au-dessus du meneur, évite les murs | exploration |
| Isométrique | orthographique, 45° / 35,26° | tactique, lecture du groupe |

Touche C pour basculer. Les deux modes utilisent la même grille et les mêmes rampes.

## 11. Performance

- Objectif : 60 images/seconde sur un PC modeste.
- La 3D est dessinée en 192 × 108 pixels ; le shader fait une douzaine de lectures de texture par pixel d'écran. Moteur de rendu Godot « Compatibilité » (OpenGL 3.3), qui tourne aussi sur cartes graphiques intégrées.
- Mesure disponible : 27 images/seconde en 1280 × 720 **sans carte graphique** (rendu logiciel sur processeur). Il n'y a pas encore de mesure sur une vraie carte graphique : à faire sur le PC cible (voir questions ouvertes).
- Garde-fous : 4 lumières ponctuelles par salle dont 2 avec ombres, pas d'anticrénelage, pas d'effets d'écran supplémentaires.

## 12. Ajouter un modèle ou une animation

1. Choisir un modèle dans un pack retenu (§13), format `.glb`, licence CC0. Tout autre pack : vérifier la licence et l'ajouter à `game/CREDITS.md` avant de copier le fichier.
2. Copier le `.glb` dans `game/assets/models/<pack>/` avec le fichier de licence du pack.
3. Ouvrir le projet dans Godot : l'import est automatique.
4. Instancier le modèle sous `AsciiView/World` et lui donner sa classe : `AsciiView.tag(model, AsciiView.GlyphClass.MONSTER)`.
5. Animation : les `.glb` KayKit contiennent leurs animations ; jouer par nom avec l'`AnimationPlayer` du modèle (exemple dans `scripts/player.gd`). Pour une animation venue d'ailleurs, le squelette doit être le même que celui du modèle.
6. Vérifier en jeu : silhouette lisible en 40 cellules de haut, en troisième personne et en isométrique, avec F1 pour comparer au rendu brut.
7. Nouvelle rampe ou nouveau glyphe : modifier `RAMPS` dans `tools/build_glyph_atlas.py`, relancer le script, mettre à jour le §3.

## 13. Packs libres retenus

| Pack | Auteur | Licence | Usage |
|---|---|---|---|
| KayKit Dungeon Remastered | Kay Lousberg | CC0 | château : sols, murs, torches, mobilier |
| KayKit Adventurers | Kay Lousberg | CC0 | héros (76 animations par personnage) |
| KayKit Skeletons | Kay Lousberg | CC0 | monstres (95 animations) |
| Quaternius | Quaternius | CC0 | réserve : monstres et créatures supplémentaires |
| Kenney | Kenney | CC0 | réserve : accessoires et décors |
| JetBrains Mono | JetBrains | OFL 1.1 | police des glyphes et de l'interface |

Mixamo n'est pas retenu pour l'instant : ses conditions de redistribution des fichiers dans un dépôt public n'ont pas été vérifiées, et les packs CC0 suffisent au prototype.

## Questions ouvertes

Décisions qui reviennent au créateur :

1. **Style des modèles.** Les packs KayKit sont « mignons » (grosses têtes). Le rendu ASCII l'atténue mais ne l'efface pas. On garde, ou on cherche des modèles aux proportions réalistes (plus rares en CC0) ?
2. **Démon.** Jusqu'où coller au personnage de référence ? Un dessin trop proche d'un manga existant pose un risque de droits pour une sortie Steam.
3. **Densité de la grille.** 108 lignes par défaut : plus fin (plus lisible, moins « ASCII ») ou plus gros (plus stylisé) ?
4. **Couleur des héros.** Dokkaebi montre un héros presque blanc. Ici le héros garde les couleurs du modèle. Faut-il blanchir les héros ?
5. **Vert acide pour la corruption et la technologie.** Proposé ici, à valider.
6. **Démembrement.** Faut-il des monstres découpables par membre dès le premier jalon (demande des modèles préparés pour) ?
7. **PC cible.** Quelle machine sert de « PC modeste » de référence pour mesurer les 60 images/seconde ?
8. **Cuves.** Le niveau de suggestion décrit au §8 convient-il ?
