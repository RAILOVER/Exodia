# Images de marque (logo, chargement, titre, capsules)

Sources dans `game/art_source/branding/`, fond noir uni (conversion `bake.py --kind sprite`).
Style commun, ajouté à chaque prompt :

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d'horreur 2D. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les écrans de Medusa. Éclairage chaud et directionnel, ombres profondes. Formes très lisibles, silhouettes nettes, éléments bien séparés. Fond noir uni. Aucun texte, aucune lettre, aucun logo.

## `emblem_a.png` (carré)

Emblème centré : un grand écran rond et fissuré, halo vert toxique, sur lequel se découpe l'ombre gris-violet très sombre (jamais noire pure) de la tête d'un bouffon à coiffe à trois pointes et grelots, avec un immense sourire peint clair qui brille. Devant l'écran, en petit, un bouffon adulte en costume rapiécé rouge sang et beige, debout, éclairé à la torche.

## `emblem_b.png` (carré)

Emblème centré : une carte à jouer joker ancienne et déchirée, dorée et rouille, sur laquelle tombe l'ombre portée géante d'un bouffon au sourire trop large ; au pied de la carte, un bouffon adulte, masque de porcelaine fendu, fait la révérence.

## `emblem_c.png` (carré)

Emblème centré : un bouffon adulte, maigre, greffé de câbles, assis en tailleur ; derrière lui son ombre immense, violet sombre sur un disque de lumière rouge sang, forme une tête de joker souriante à grelots.

## `emblem_d.png` (carré)

Emblème centré et très graphique, peu de détails : un masque de joker souriant, moitié porcelaine beige, moitié ombre violet sombre, coiffe à trois pointes et grelots de rouille.

## `jester_shadow.png` (portrait, silhouette entière)

Silhouette entière, de profil, en train de marcher, d'un bouffon adulte : coiffe à grelots, chaussures à pointes. Aplat gris-violet sombre uniforme (jamais noir pur), sans détail intérieur sauf un sourire clair.

## `ouroboros.png` (carré)

Un ouroboros vu de face, parfaitement circulaire et centré : un serpent qui se mord la queue, écailles bien marquées vert-de-gris et rouille, ventre beige, œil rouge sang, mâchoire refermée sur le bout de la queue. Grand vide noir au centre. Gravure ancienne peinte, corps épais.

## `key_art.png` (16:9, cadrage complet)

La fête foraine abandonnée du royaume la nuit : au centre, un écran géant de Medusa vert toxique où se projette l'ombre souriante du bouffon ; au premier plan, de dos, trois envoyés adultes encordés portant une torche. Moitié gauche sombre et peu chargée. (Sans la mention « fond noir uni ».)

## Reproduire

Après génération des sources dans `game/art_source/branding/` :

```bash
python3 game/art_source/branding/prepare.py /tmp/prep
B=game/assets/baked/branding; S=game/art_source/branding
python3 tools/ascii_bake/bake.py --kind sprite --src /tmp/prep/emblem_a.png --out $B/emblem_a.png --height 672
python3 tools/ascii_bake/bake.py --kind sprite --src /tmp/prep/ouroboros.png --out $B/ouroboros.png --height 640
python3 tools/ascii_bake/bake.py --kind sprite --src /tmp/prep/key_art.png --out $B/key_art.png --height 1200 --no-trim
python3 tools/ascii_bake/bake.py --kind sprite --src $S/jester_shadow.png --out $B/jester_shadow.png --height 640
python3 game/art_source/branding/make_branding.py
```

`make_branding.py` produit le mot « EXODIA », les logos à aplats (`docs/store/`), les capsules,
les icônes et la planche des candidats.
