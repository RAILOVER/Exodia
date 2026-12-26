# La Belle égarée — forme humaine

Source fournie et validée par le créateur : `game/art_source/models/seductress_src.png`.
Le prompt original n’a pas été fourni ; référence pour une éventuelle variante,
d’après la rencontre « La Belle égarée » dans `docs/design/VERTICAL_SLICE.md` :

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d’horreur 2D. Une femme adulte semble égarée et en pleurs dans un halo dont on ne voit pas la source. Vue de face, tenue couvrante, silhouette entière. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette gris-brun, beige, rouille, violet sombre et rouge sang. Éclairage chaud et directionnel, ombres profondes. Formes très lisibles, silhouette nette. Fond noir uni. Aucun texte, aucun logo.

```bash
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src game/art_source/models/seductress_src.png --out game/assets/baked/npcs/z0_seductress.png
```
