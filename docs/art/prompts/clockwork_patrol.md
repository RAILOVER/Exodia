# Prompt — Patrouille automatique (`clockwork_patrol`)

Asset : sprite de combat, vue de face. Ennemi commun de Z1 (Ville haute), voir
`docs/lore/STORYBOARD.md` et `game/data/zones/z1_upper_city/enemies.json`.

Ancrages lore utilisés (ne pas inventer au-delà) : automates de l'ère Medusa,
le « Regard » (yeux peints ou gravés comme motif), les corps figés ; esthétique
du royaume ordonné sous Medusa, corrompu depuis 50 ans (`docs/lore/LORE_BIBLE.md`).

## Prompt à copier dans le générateur

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d'horreur 2D. Automate de patrouille de l'ère Medusa : une silhouette humanoïde mécanique d'un mètre quatre-vingt, corps de cuivre et de fer rivetés ternis par cinquante ans de pluie et de rouille, articulations à engrenages visibles, un seul œil optique grand comme un poing incrusté dans un visage sans bouche, l'œil peint et gravé repris en motif plus petit sur le torse, un bras terminé par une lame-projecteur d'impulsions, posture raide et militaire, légèrement penchée en avant comme une sentinelle qui écoute. Vue de face. Proportions humanoïdes réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, avec une lueur vert toxique dans l'œil et les engrenages. Éclairage chaud et directionnel de torches venant de la gauche, ombres profondes. Formes très lisibles, silhouette nette, un seul sujet entier de la tête aux pieds. Fond noir uni. Aucun texte, aucun logo.

## Notes pour le créateur / la session de génération

- Un seul sujet, silhouette entière, au moins 1024 px (exigence roadmap).
- Fond noir uni impératif : la conversion sprite découpe sur la luminosité.
- Si l'œil unique ressort mal, accepter une variante avec des yeux gravés multiples (motif du Regard) plutôt qu'un visage humain.
- Pas de pose dynamique excessive : la silhouette doit rester lisible une fois réduite en glyphes.

Destination de la source générée : `game/art_source/models/clockwork_patrol_src.png`
