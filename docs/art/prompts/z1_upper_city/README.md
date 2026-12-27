# Ville haute (Z1) — illustrations sources

Ancrages : [bible du lore](../../../lore/LORE_BIBLE.md) et
[storyboard, scène S2](../../../lore/STORYBOARD.md). Les huit sujets ci-dessous
et le décor de combat sont des illustrations originales générées pour Z1.
Les formulations de cette page documentent la direction des images livrées ;
elles ne sont pas une transcription des requêtes de génération. La Patrouille
automatique réutilise sa source validée et son prompt d’origine.

## Consigne commune

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG
> d’horreur 2D. Proportions humaines réalistes, pas de style cartoon ni chibi.
> Palette gris-brun, beige, rouille, violet sombre, rouge sang ; lueurs vertes
> réservées aux écrans et aux optiques. Éclairage chaud et directionnel de
> torches, ombres profondes, formes très lisibles, silhouettes nettes et
> éléments bien séparés, joints de dalles marqués. Aucun texte, aucun logo.

## Salles et décor de combat

Sources sous `game/art_source/zones/z1_upper_city/`. Pour les cinq salles,
vue de dessus en trois quarts, salle entière cadrée, sol praticable lisible.

| Source | Sujet à ajouter au prompt |
| --- | --- |
| `z1_upper_city.png` | Place de la Ville haute : grandes dalles régulières, rangées de piliers et d’appliques, écran de contrôle éteint au fond. Laisser l’axe central dégagé jusqu’au seuil nord. |
| `z1_west_arcade.png` | Arcades du contrôle : trois grandes arches ouvertes sur des façades violettes, câbles suspendus, relais de pierre et de métal en retrait, une lampe chaude sur le côté. |
| `z1_east_promenade.png` | Promenade des affiches : affiches effacées sur un mur ordonné et kiosque fermé le long de la place. Dalles humides, lanternes espacées, pas de lettres lisibles. |
| `z1_watch_post.png` | Poste de guet 27 : petite salle de pierre, ouvertures violettes, casier métallique fermé, terminal isolé, câbles au bord des dalles. Aucune lampe de guet allumée. |
| `z1_toll_annex.png` | Annexe du péage : table d’inspection vide sous une lampe, armoires et registres, câbles et matériel rangés en périphérie. Rien d’explicite. |
| `z1_upper_city_battle.png` | Fond de combat à hauteur humaine : dalles au premier plan, arcades et lampes aux bords, câbles dans les hauteurs, écran éteint au fond. Perspective frontale, centre dégagé pour les combattants, aucune interface. |

## Sprites

Vue de face, silhouette entière centrée sur fond noir uni, un seul sujet par
image, sans sol ni décor. Tous les personnages humains sont adultes.

| Source | Sujet à ajouter au prompt |
| --- | --- |
| `game/art_source/models/clockwork_patrol_src.png` | Patrouille automatique : [prompt d’origine et notes de validation](../clockwork_patrol.md). |
| `game/art_source/zones/z1_upper_city/z1_obedient_enforcer.png` | Fidèle du contrôle : homme adulte debout, uniforme brun usé, regard immobile, matraque abaissée, silhouette raide. |
| `game/art_source/zones/z1_upper_city/z1_tollkeeper.png` | Péager : automate de contrôle à socle ouvragé, œil optique, vieux câbles et bras-presse distinct du torse. La même source sert pour l’interpellation et l’alarme. |
| `game/art_source/zones/z1_upper_city/z1_refugee.png` | Réfugié des arcades : adulte enveloppé d’une cape déchirée, posture discrète, mains visibles, visage à demi éclairé sous la capuche. |

## Conversion et crédits

Sources de la zone : illustrations originales générées avec l’outil d’image
Devin ; Patrouille : source validée, déjà suivie dans le dépôt. Aucun fichier
extrait d’un autre jeu. La police JetBrains Mono Bold est fournie sous
[SIL Open Font License](../../../../game/assets/fonts/OFL.txt).

Depuis la racine du dépôt, convertir avec `python3 tools/ascii_bake/bake.py` :
`--kind map` pour les décors, `--kind sprite --style lit` pour les personnages,
avec `--src` et `--out` pointant respectivement vers la source et le PNG
de destination. La cellule est de 5 × 8 px et l’anneau vide des sprites est
d’une cellule.
