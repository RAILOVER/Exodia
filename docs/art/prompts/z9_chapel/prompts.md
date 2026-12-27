# Art de `z9_chapel` — La Chapelle de Medusa [PROPOSITION]

Sources dans `game/art_source/zones/z9_chapel/` (1024×1024, fond noir), générées par l’agent principal avec l’outil de génération d’images.
Les descriptions ci-dessous sont rédigées d’après les images avec le gabarit « Modèle de prompt » de `docs/ROADMAP.md` ; ce ne sont pas les prompts mot pour mot.

## Gabarit

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d’horreur 2D. [SUJET]. Vue de face. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les cuves et écrans de Medusa. Éclairage chaud et directionnel de torches, ombres profondes. Formes très lisibles, silhouettes nettes, éléments bien séparés. Fond noir uni. Aucun texte, aucun logo.

## Sujets

- `z9_acolyte.png` : Fidèle encapuchonné portant sur la poitrine un écran vert de Medusa, auréole de fer à pointes, encensoir à fumée verte au bout d’une chaîne, robe en lambeaux.
- `z9_cantor.png` : Chantre âgé, tête sanglée dans un porte-voix de cuivre, partition en rouleau, câbles à fiches dans la main, chasuble violet sombre.
- `z9_censor.png` : Censeur massif, cagoule de toile cousue percée d’œillets, grands ciseaux rouillés, lanterne à lueur verte, tablier taché.
- `z9_zealot.png` : Zélote maigre au masque riant cousu, pique surmontée de cierges rouges, robe déchirée.
- `z9_preacher.png` : Prêcheur squelettique mitré, visage remplacé par un écran vert, crosse de fer gainée de câbles, chape pourpre et or.

## Cuisson

```sh
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src game/art_source/zones/z9_chapel/<id>.png --out game/assets/baked/enemies/<id>.png
```

`game/assets/baked/npcs/z9_preacher.png` est une copie de la cuisson du Prêcheur (portrait du sermon).

## Salles et arènes (1536×1024)

Générées par l’agent principal ; descriptions rédigées d’après les images. Gabarit : « Vue de dessus 3/4 », « cadrage complet de la salle », « joints de dalles marqués » pour les salles.

- `z9_parvis.png` : parvis de pierre, porche au nord et au sud, deux piliers à écran vert, câbles au sol, niches à statues.
- `z9_nave.png` : nef à bancs brisés, allée centrale, braseros, piliers à écrans, portes aux quatre côtés.
- `z9_confessional.png` : grand confessionnal de fer au centre, grille et voyant vert, aveux éparpillés, traces de sang.
- `z9_pulpit.png` : estrade avec pupitre devant un écran vert, balustrades, bancs, tapis violet, chandeliers.
- `z9_reliquary.png` : châsses grillagées aux quatre coins, autel central portant une clef, écran vert au fond.
- `z9_sanctuary.png` : autel monumental couvert d’écrans verts, tentures violettes, ex-voto au sol, escalier au sud.
- `z9_battle_nave.png` : nef vue de face, arches et écrans verts ; arène du parvis, de la nef, des confessionnaux et du reliquaire.
- `z9_battle_pulpit.png` : chaire vue de face, écrans verts et tentures ; arène de la chaire.

```sh
python3 tools/ascii_bake/bake.py --kind map --src game/art_source/zones/z9_chapel/<source>.png --out game/assets/baked/zones/z9_chapel/<salle>[_battle].png
```
