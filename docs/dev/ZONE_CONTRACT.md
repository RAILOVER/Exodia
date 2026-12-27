# Contrat des zones de l’alpha

Une zone, une branche, une PR. Ne modifiez jamais les fichiers partagés ni ceux
d’une autre zone. Coordonnez les identifiants et les points d’arrivée avec les
agents voisins ; signalez à l’intégration tout besoin de changer une règle
commune. Les noms de fichiers, clés et identifiants sont en anglais ; le texte
joueur est en français. Respectez la bible et le storyboard : les personnages
sont adultes, les violences sexuelles restent hors champ, et la séduction et
les cuves ne sont que suggérées. Placez les nouveaux textes dans les données
et listez-les dans le rapport sous la mention `[PROPOSITION]`.

## Fichiers autorisés

| Chemin depuis la racine | Contenu |
|---|---|
| `game/data/zones/<zone_id>/zone.json` | Zone, salles, événements, sorties et lumières. |
| `game/data/zones/<zone_id>/enemies.json` | Ennemis. |
| `game/data/zones/<zone_id>/encounters.json` | Rencontres spéciales et cuves. |
| `game/data/zones/<zone_id>/dialogues.json` | Dialogues. |
| `game/data/zones/<zone_id>/sounds.json` | Son de la zone. |
| `game/systems/tests/test_<zone_id>.gd` | Parcours de bout en bout de votre zone, et son fichier `.gd.uid` généré par Godot. |
| `game/assets/baked/zones/<zone_id>/<room_id>.png` | Décor de salle et, si présents, `<room_id>_fg.png` et `<room_id>_battle.png`. |
| `game/assets/baked/enemies/<enemy_id>.png`, `game/assets/baked/npcs/<npc_id>.png` | Sprites appartenant à votre zone. |
| `game/art_source/zones/<zone_id>/`, `docs/art/prompts/<zone_id>/` | Sources, prompts et crédits propres à votre zone. |
| `game/assets/audio/zones/<zone_id>/` | Fichiers audio propres à votre zone, si nécessaires ; référençables par chemin `res://`. |

Ajoutez les fichiers `.import` produits à côté de vos ressources, pas le cache
`game/.godot/`. Gardez les cinq JSON même s’ils sont vides (`{}` pour les
quatre tables facultatives de contenu). Le catalogue découvre les répertoires
sous `res://data/zones/` qui contiennent un `zone.json`, par ordre de nom ;
aucun registre partagé n’est à modifier.

| Zone | `id` | `short_id` |
|---|---|---|
| Z0 | `z0_gates` | `z0` |
| Z1 | `z1_upper_city` | `z1` |
| Z2 | `z2_vat_gardens` | `z2` |
| Z3 | `z3_passage` | `z3` |
| Z4 | `z4_undercity` | `z4` |
| Z5 | `z5_scientist_home` | `z5` |
| Z6 | `z6_laboratory` | `z6` |
| Z7 | `z7_medusa_heart` | `z7` |
| Z8 | `z8_catacombs` | `z8` |
| Z9 | `z9_chapel` | `z9` |
| Z10 | `z10_docks` | `z10` |
| Z11 | `z11_circus` | `z11` |

Préfixez les nouveaux identifiants de contenu par le `short_id` suivi de
`_` : salles, événements, sorties, lumières, ennemis, rencontres, dialogues,
PNJ, indicateurs, et entrées audio propres à la zone. Le catalogue rejette
les identifiants de salle, ennemi, rencontre et dialogue non préfixés ou
dupliqués dans leur table. Ne renommez pas les identifiants historiques.
Les valeurs réservées du moteur (`front`, `contact`, `spared`, etc.), les
références partagées (`ration`, `perception`, etc.) et les références à une
autre zone conservent leur nom exact.

## Schémas JSON et exemples

Les exemples illustrent la forme des données ; ne les ajoutez pas aux
zones telles quelles. Dans les listes ci-dessous, les champs indiqués
comme facultatifs peuvent être omis, pas remplacés par `null` sauf indication
explicite.

### `zone.json`

`id` correspond au nom du dossier ; `short_id`, `name`, `entry_room`
et `rooms` complètent la racine. `entry_room` doit être une clé de
`rooms`. `intro` (texte) et `initial_checkpoint` (ID d’un feu de la salle
initiale) sont facultatifs et utilisés au démarrage de la partie en Z0.

Chaque salle déclare `name`, `size: [largeur, hauteur]`, `spawn: [x, y]`,
`tiles` (un tableau de chaînes, une chaîne par ligne, dimensions égales à
`size`), `events`, `exits`, `lights` et `fog_density`. Les coordonnées
sont entières, à partir de zéro, avec l’origine en haut à gauche. La
collision lit **`tiles`**, pas une seconde grille : `#` et `=` sont
infranchissables, `.` convient pour le sol. `formation` peut donner
deux décalages `[dx, dy]` pour les suiveurs. Facultatif :
`on_first_entry: {"encounter": "<id>"}` ouvre une rencontre une fois
lors d’une arrivée par sortie (`kind: "vat"` ouvre la phase d’appel privée).

```json
{
  "id": "z3_passage",
  "short_id": "z3",
  "name": "Le passage",
  "entry_room": "z3_room",
  "rooms": {
    "z3_room": {
      "name": "Le passage",
      "size": [7, 5],
      "spawn": [3, 3],
      "formation": [[-1, 0], [1, 0]],
      "tiles": ["#######", "#.....#", "#.....#", "#.....#", "#######"],
      "events": [
        {"id": "z3_marker", "name": "Repère", "glyph": "?", "x": 2, "y": 2,
         "range": 1, "fragment": "z3_marker_seen", "once": true, "text": "Bas-fonds"}
      ],
      "exits": [
        {"id": "z3_to_z5", "name": "Maison du Scientifique", "glyph": ">", "x": 5, "y": 2,
         "to_zone": "z5_scientist_home", "to_room": "z5_room",
         "requires_flag": "z4_returned_from_below"}
      ],
      "lights": [
        {"id": "z3_brazier", "x": 1, "y": 2, "radius": 3, "lit": false, "toggleable": true}
      ],
      "fog_density": 0.4
    }
  }
}
```

**Événement.** Donnez `id`, `x`, `y`, `name` (libellé d’action) et,
si un repère doit être affiché, `glyph` (un caractère). `range` vaut
1 par défaut ; `area: [x, y, largeur, hauteur]` remplace le point dans le
calcul de distance, mais conservez `x` et `y` pour le rendu. Le déclencheur
`trigger: "contact"` réagit au déplacement dans la portée de l’événement ;
sinon l’événement se déclenche par interaction (un ennemi caché peut aussi
déclencher un combat à proximité dans le noir). Sans `action`, utilisez un
seul comportement : `text`, `dialogue`, `enemy` ou `encounter`.
`fragment` avec `text` inscrit un indicateur de découverte ; `once: true`
empêche de rejouer ce fragment. `passive_check` peut ajouter `skill`, `dc`,
et, facultativement, `feat` et `set_flag`. Pour un ennemi, `terrain`
est facultatif (défaut `esplanade`) et `spot_flag` peut signaler qu’il a
déjà été repéré. `reset_pass_on_leave: true` réarme une rencontre passée
quand la cordée quitte sa portée. `requires_flag` et `requires_any_flag`
s’appliquent aussi aux événements.

`action` n’est pas un script : les types implémentés sont `camp`,
`bridge`, `charnel`, `winch`, `journal`, `vat`, `table` et
`prepare_terrain`. Plusieurs sont liés à Z0 : ne les considérez pas
comme des modèles génériques de quêtes. Pour une cuve en interaction
directe, `action: "vat"` lit `encounter` et utilise `text` à l’examen.
`prepare_terrain` lit `terrain_flag` ou `light` (identifiant d’une
lumière fixe à basculer).

**Sortie.** Donnez `id`, `x`, `y`, `name`, `to_room` et, vers une
autre zone, **`to_zone`**. Sans `to_zone`, la destination doit appartenir
à la zone courante. `to_room` est toujours nécessaire, même pour la salle
d’entrée. La position est `to_spawn` si fournie, sinon le `spawn` de la
destination ; elle doit être praticable. Peuvent s’ajouter `to_formation`,
`glyph`, `range`, `area`, `text`, `set_flag`, `requires_flag`,
`requires_any_flag` (liste, un seul indicateur suffit) et
`lock: {"key": "postern_key", "skill": "technology", "dc": 12}`
(clé dans la cordée **ou** jet réussi). Les indicateurs fonctionnent par
présence. L’itinéraire est **Z0 → Z1 → Z2 → Z3 → Z4 → Z3 → Z5 → Z6 → Z7**.
La sortie de retour de Z4 pose `z4_returned_from_below` avec `set_flag` ;
la sortie de Z3 vers Z5 exige ce même indicateur via `requires_flag`.
Conservez ces liens et coordonnez tout changement de salle d’arrivée.

**Lumière et brume.** Une source fixe déclare `id`, `radius` (entier),
`lit` (booléen initial, faux par défaut) et `x`, `y` ou
`position: [x, y]`. `toggleable: true` permet de l’allumer ou de
l’éteindre à une case au plus du meneur ; `name` personnalise le libellé
du bouton et `terrain_flag` synchronise facultativement un indicateur avec
l’état de la source. `fog_density` est un nombre entre 0 et 1 qui module
le **rendu** : 0 ne désactive pas les règles d’obscurité. La portée se mesure
par distance de Manhattan ; les sources ont deux cases de pénombre après
leur rayon. Hors lumière, seuls le meneur et les cases adjacentes
constituent la visibilité de proximité, sans révéler les ennemis. Le rayon
perd une case sous 50 % d’Humanisme moyen et deux sous 25 % (minimum une
case). L’hôte réplique la grille, les sources, le combustible et les
murmures ; voir [Lumière et Brume](GAMEPLAY.md#lumière-et-brume).

### `enemies.json`

Table `enemy_id → ennemi`. Champs : `name`, `hp`, `ac` (CA), `dex`
(modificateur d’initiative, non le score brut), `rank` (`front` ou
`back`), `zones`, `attacks` et `loot` facultatif
(`objet → quantité`). Dans `zones`, `head`, `left_arm`,
`right_arm`, `left_leg` et `right_leg` sont les clés lues par les
règles existantes ; le torse est implicite. Une zone définit `hp`, `aim`
(modificateur au jet) et `name`. Une attaque définit `id`, `name`,
`hit`, `die` et `zone` (membre requis, ou `"torso"` sans
condition de membre) ; modificateurs facultatifs : `sight`,
`ranged`, `dice` (1 par défaut), `bonus`, `telegraph`, `injury_dc`,
`cooldown` (requis avec `telegraph: true`). Prévoyez une attaque
utilisable sans condition de membre.
`trauma_die` avec `trauma_dc` ajoute un jet de terreur.
`surrender_disarmed` avec `surrender_flag` configure la reddition de la
Sentinelle. `talk` est une liste facultative de choix `id`, `label`,
`skill`, `dc`, `effects` (voir dialogue, plus `stun`, `retreat` et
`spare` pour le combat), avec les conditions des options et `hint_flag`.

```json
{
  "z1_clockwork_patrol": {
    "name": "Patrouille mécanique", "hp": 20, "ac": 12, "dex": 0, "rank": "front",
    "zones": {"right_arm": {"name": "Bras droit", "hp": 6, "aim": -3}},
    "attacks": [{"id": "z1_strike", "name": "Coup", "hit": 3, "die": 6, "zone": "torso"}],
    "loot": {"scrap": 1}
  }
}
```

### `encounters.json`

Table `encounter_id → rencontre`. Pour une rencontre spéciale, renseignez
`name`, `target`, `prompt`, `interpose_dc`, `tracks` (table
`id → {name, length, outcome}`), `verbs` et `clues` (tableaux).
`npc` pointe facultativement sur un sprite de PNJ. Chaque verbe utilise
`id`, `label` et les conditions d’option décrites pour les dialogues.
Il accepte `skill` et `dc`, `outcome` (immédiat), `outcome_on_success`,
`on_success` et `on_failure` (tables piste → incrément),
`engage`, `engaged_only`, `requires_track`, `clue_auto` et
`on_failure_bonus`. Un indice donne `id`, `text` et, selon le cas,
`skill` et `dc`, `reaction`, `map_flag`, `requires_flag` et
`names_track`. Les issues reconnues sont :

| Issue | Champs propres à l’issue |
|---|---|
| `spared` | `spared_text`, `spared_effects` facultatif. |
| `fight` | `fight_enemy`, `terrain` facultatif. |
| `trap` | `trap_scene` ; mise en scène existante, hors champ. |
| `implant` | `implant` (ID du catalogue commun), `implant_text`. |
| `force_door` | `force_text` ; une piste complétée peut débloquer un verbe via `requires_track`. |
| `leave`, `pass` | Aucun champ supplémentaire ; `pass` marque la rencontre comme passée. |

Variante cuve : `kind: "vat"`, `name`, `target`, puis les nombres
`pull_dc`, `wake_dc`, `wake_increment`, `glass_ac`, `glass_hp`,
`cable_dc`, `cable_ac`, `cable_hp`, `cables`, `anchor_dc`,
`min_loss`, `rounds`, `drain_humanism` et `drain_hp`. Le modèle
complet se trouve dans l’entrée `z0_vat`.

```json
{
  "z1_tollkeeper": {
    "name": "Le Péager", "target": ["highest:cha", "random"],
    "prompt": "Le Péager attend.", "interpose_dc": 12,
    "spared_text": "Il s’écarte.",
    "tracks": {"z1_compliance": {"name": "Conformité", "length": 1, "outcome": "spared"}},
    "verbs": [{"id": "z1_answer", "label": "Répondre", "on_success": {"z1_compliance": 1}},
              {"id": "z1_leave", "label": "Partir", "outcome": "leave"}],
    "clues": []
  }
}
```

### `dialogues.json`

Table `dialogue_id → dialogue`. Donnez `name`, `target`,
`interpose_dc`, `start` (ID du premier nœud) et `nodes` (table
`node_id → {text, options}`). `target`, commun aux dialogues et aux
rencontres, départage les héros debout dans l’ordre : `class:<id>`,
`highest:<caractéristique>` (par exemple `highest:cha`),
`highest_humanism`, `lowest_humanism`, `most_chrome`,
`least_addressed` ou `random`.

Chaque option contient `id`, `label`, éventuellement `skill` et
`dc` pour un jet, `next`, `on_fail_next`, `effects` et `failure`.
Sans nœud suivant effectif, le dialogue se termine et pose
`<dialogue_id>_done`. Les conditions communes aux options sont
`class_id`, `min_humanism`, `max_humanism`, `min_chrome`,
`requires_flag` et `cost` (table objet → quantité). Les effets
communs sont `humanism`, `witness_humanism`, `resolve` (variations
entières), `flag`, `items` (table objet → variation) et `text`.

```json
{
  "z0_refugee": {
    "name": "Le réfugié", "target": ["class:confessor", "random"],
    "interpose_dc": 12, "start": "z0_intro",
    "nodes": {
      "z0_intro": {
        "text": "Il serre une vieille clé. « Vous auriez à manger ? »",
        "options": [
          {"id": "z0_ration", "label": "Lui donner une ration", "cost": {"ration": 1},
           "effects": {"items": {"postern_key": 1}}},
          {"id": "z0_leave", "label": "Partir"}
        ]
      }
    }
  }
}
```

### `sounds.json`

Objet de tables facultatives, fusionnées récursivement avec
`game/audio/sound_map.json` (les feuilles sont remplacées, pas
concaténées). Ne remplacez pas les entrées communes : pour un événement
partagé, ajoutez uniquement votre ID dans `cases`. Les entrées vides
ne nécessitent aucune ressource.

| Table | Clés et valeurs |
|---|---|
| `music`, `ambience` | `mode:id` (ex. `map:z3_room`, `combat:z1_clockwork_patrol`, `special:z1_tollkeeper`) ou mode seul en repli → ID de signal audio, ou `null` pour arrêter la boucle. Le mode cuve utilise `vat:<phase>`. |
| `footsteps` | ID de salle → ID de signal audio. |
| `ambience_details` | Clé d’état → `{cues: [id, …], interval: [min, max]}`, en secondes. |
| `enter`, `tracks`, `map_transitions` | Respectivement clé d’état, `rencontre:piste` et `salle_source>salle_destination` → action audio. |
| `events` | Type d’événement → action audio directe ou règle `{field, cases, default}`. `field` désigne le champ de l’événement (par ex. `id`) ; `cases` associe sa valeur à une action et `default` est facultatif. |
| `cues` | ID → `files` (tableau de chemins `res://`), et facultativement `bus`, `volume_db`, `volume_jitter_db`, `pitch_jitter`, `max_seconds` selon le type de lecture. Utilisez les bus existants. |
| `sequences` | ID → `steps` (liste d’étapes à temps `at` croissants en secondes, avec `silence`, `cue`, `cues` ou `phase`), et facultativement `blocking`, `release_at`, `stop_music`, `stop_ambience`. |

La table commune `crossfade_seconds` règle les fondus par bus ; ne la
redéfinissez pas dans une zone.

Une action audio peut combiner `cue`, `cues`, `sequence` et
`phase` (marqueur suivi par le directeur). Exemple réutilisant des
signaux communs, sans ajouter de fichiers audio :

```json
{
  "footsteps": {"z3_room": "step_stone"},
  "music": {"map:z3_room": "music_explore_castle"},
  "ambience": {"map:z3_room": "amb_guardroom"},
  "ambience_details": {"map:z3_room": {"cues": ["detail_drip"], "interval": [8, 20]}},
  "map_transitions": {"z3_room>z4_room": {"cue": "step_stone"}}
}
```

## Art et conversion ASCII

Le décor de salle doit couvrir la grille entière et correspondre à sa
géométrie. N’y intégrez ni les héros, ni les ennemis mobiles, ni le HUD.
Le premier plan facultatif se superpose à la même grille : préservez son
alpha. Le fond de combat est indépendant. Le résolveur essaie les chemins
du tableau, puis un ancien visuel quand il existe (par exemple la cour,
la Sentinelle et les fonds de combat Z0). Sinon, l’exploration dessine les
tuiles à partir de `tiles`, les autres visuels ont un substitut uni et un
premier plan absent n’est pas dessiné. Les sprites de PNJ sont facultatifs.

Utilisez des peintures générées ou des sources libres/CC0 dûment créditées,
jamais des fichiers de Fear & Hunger. Suivez le modèle de prompt de la
[feuille de route](../ROADMAP.md). La conversion utilise JetBrains Mono Bold
et des cellules sources de 5×8. Le style `lit` est le défaut pour
`--kind sprite` et garde un anneau noir vide d’une cellule. Gardez le
filtrage au plus proche et ouvrez chaque PNG produit avant de soumettre.
Exemples depuis la racine, avec NumPy et Pillow installés :

```sh
mkdir -p game/assets/baked/zones/z3_passage game/assets/baked/enemies game/assets/baked/npcs
python3 tools/ascii_bake/bake.py --kind map --src game/art_source/zones/z3_passage/z3_room.png --out game/assets/baked/zones/z3_passage/z3_room.png
python3 tools/ascii_bake/bake.py --kind map --src game/art_source/zones/z3_passage/z3_room_battle.png --out game/assets/baked/zones/z3_passage/z3_room_battle.png
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src game/art_source/zones/z3_passage/z3_guard.png --out game/assets/baked/enemies/z3_guard.png
python3 tools/ascii_bake/bake.py --kind sprite --style lit --src game/art_source/zones/z3_passage/z3_guide.png --out game/assets/baked/npcs/z3_guide.png
```

`--kind map` produit un décor opaque : pour le fichier `_fg.png`, composez
le calque avec un masque alpha aligné sur le décor, au lieu de livrer une
seconde carte opaque.

## Test de zone et vérifications

Étendez `ZoneTestBase` (ou le parcours commun `gates_route.gd` lorsqu’il
vous évite de réécrire la traversée de Z0). `spawn_solo(seed)` crée les
trois fiches, commence en Z0 et désactive l’écriture de sauvegarde.
`walk`, `interact`, `command` et `fight` émettent de vraies
commandes ; `fight` utilise le siège dont c’est le tour et
`dispatch` permet d’asserter un refus attendu. N’utilisez pas de
téléportation ni de changement d’indicateur dans le parcours de votre
zone : vérifiez l’entrée, les interactions déterminantes, les refus
attendus et la sortie avec l’instantané. Exemple de squelette
`test_z1_upper_city.gd` :

```gdscript
extends "res://systems/tests/gates_route.gd"

func run_zone() -> void:
	if not reach_upper_city():
		return
	expect_room("z1_upper_city", "z1_upper_city")
	expect(not dispatch("interact", {"option": "z1_inner_door"}), "Sortie hors de portée")
	if walk("south") and interact("z1_back_to_gates"):
		expect_room("z0_gates", "z0_guardroom")
```

Depuis la racine, exécutez les cinq commandes avant de pousser. Exigez zéro
échec et aucun `SCRIPT ERROR` ; le dernier script découvre automatiquement
les fichiers `test_*.gd`, dont le parcours complet de l’alpha.

```sh
(cd game && ~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --import)
(cd game && ~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://systems/test_gameplay.gd)
(cd game && ~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --script res://audio/test_audio.gd)
bash tools/build/run_net_tests.sh
bash tools/run_zone_tests.sh
```
