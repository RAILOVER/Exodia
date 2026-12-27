# Exploration — conversion des peintures existantes

Cette passe réutilise les peintures de salles et leurs prompts déjà déposés
dans `game/art_source/zones/` et `docs/art/prompts/`. La chaussée et les
trois envoyés proviennent des illustrations de la maquette validée
(`tools/ascii_mock/v9/map_src2.png` et `tools/ascii_mock/v7/heroes_src.png`).
Aucune nouvelle peinture ni aucun texte narratif ne sont ajoutés.

```sh
python3 tools/ascii_bake/bake_exploration_assets.py --rooms-only --jobs 4
python3 tools/ascii_bake/bake_exploration_assets.py --heroes-only
```

Les salles gardent les glyphes JetBrains Mono Bold et les cellules sources de
5 × 8 px. Le passage de netteté et le fond coloré des cellules encrées
préservent la lecture de la peinture sans remplir les cellules noires de
contour. Les héros sont convertis à une hauteur source de 180 px, en style
éclairé et avec le même anneau vide d'une cellule. La maquette composite et les
fonds de combat ne sont pas modifiés.

Le corps de garde Z0 n’a pas de peinture source sur cette branche ; il utilise
le rendu de secours basé sur les tuiles.
