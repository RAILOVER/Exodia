# Crédits — contenus tiers du projet Godot

Tout ce qui n'a pas été créé pour Exodia. Le texte de chaque licence est à côté des fichiers.

## Tuiles 2D

| Contenu | Auteur | Source | Licence | Dossier |
|---|---|---|---|---|
| Dungeon Crawl 32x32 tiles (Dungeon Crawl Stone Soup Full, Project Utumno) | contributeurs de Dungeon Crawl Stone Soup et de Project Utumno | https://opengameart.org/content/dungeon-crawl-32x32-tiles | CC0 1.0 (« No Copyright ») | sources : `art_source/tiles/dcss/` ; atlas : `assets/tiles/` |

86 tuiles retenues (murs de catacombe, dalles, herbe, terre, sang, porte de château ouverte, colonnes, flammes). Elles sont assemblées sans retouche dans `assets/tiles/dcss_atlas.png` par `tools/build_tile_atlas.py`, qui calcule aussi `dcss_atlas_n.png` (normal map déduite de la luminosité). Licence : `art_source/tiles/dcss/LICENSE.txt`, copiée dans `assets/tiles/LICENSE_DCSS.txt`.

## Modèles 3D source des sprites

Les personnages et le monstre sont des modèles 3D libres **rendus une fois en planches de sprites 2D** par `tools/bake_sprites.gd` (Godot, hors jeu). Le jeu ne charge que les PNG de `assets/sprites/` ; aucune scène 3D ne tourne en jeu.

| Contenu | Auteur | Source | Licence | Dossier | Utilisé pour |
|---|---|---|---|---|---|
| Universal Base Characters (version gratuite) | Quaternius | https://quaternius.com | CC0 1.0 | `art_source/models/quaternius_base/` | corps du monstre (os étirés et mains agrandies au rendu) |
| Modular Character Outfits – Fantasy (version gratuite) | Quaternius | https://quaternius.itch.io/modular-character-outfits-fantasy | CC0 1.0 | `art_source/models/quaternius_outfits/` | meneur (rôdeur), éclaireuse (rôdeuse), paysan |
| Universal Animation Library (Standard, gratuit) | Quaternius | https://quaternius.com | CC0 1.0 | `art_source/models/quaternius_animations/` | marche, attente, attaques, coups reçus |

Planches produites : `assets/sprites/*_map.png` (4 directions, carte) et `*_battle.png` (combat), chacune avec sa normal map `*_n.png`.

## Police

| Contenu | Auteur | Source | Licence | Dossier |
|---|---|---|---|---|
| JetBrains Mono Bold | JetBrains | https://github.com/JetBrains/JetBrainsMono | SIL Open Font License 1.1 | `assets/fonts/` |

`ascii/glyph_atlas.png` est généré à partir de cette police par `tools/build_glyph_atlas.py`.

## Code

Les shaders et scripts de `ascii/`, `scripts/` et `tools/` ont été écrits pour ce projet. Les projets consultés comme références sont listés dans `docs/art/REFERENCES.md` ; aucun code n'en est repris.

## Moteur

Godot Engine 4.8 — licence MIT — https://godotengine.org
