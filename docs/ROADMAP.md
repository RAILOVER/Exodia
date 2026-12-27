# Roadmap Exodia (pour un agent de code : SWE 2.1 via le CLI)

Lire d'abord : `README.md`, `docs/BRIEF.md`, `docs/design/VERTICAL_SLICE.md`, `docs/dev/GAMEPLAY.md`, `docs/dev/NETWORK.md`, `tools/ascii_mock/README.md`.

## État : alpha complète — vague 3 et QA intégrées

- [x] Campagne Z0–Z7 et huit fins, en solo et en co-op à trois. Quatre zones optionnelles reliées au royaume de Medusa : Catacombes (Z8), Chapelle (Z9), Docks (Z10), Cirque (Z11).
- [x] Intrigue et fins du Bouffon ; bestiaire Z0–Z11, 45 objets illustrés, cinq marchands, 16 implants et coûts d’Humanisme.
- [x] Interface commune aux dialogues, aux rencontres, aux cuves et aux combats. Affichage réduit, logo à la silhouette du Bouffon et ouroboros animé. [Planche des écrans intégrés](art/review/wave3_final_board.png).
- [x] Correctifs QA solo, co-op et UI : sauvegarde et journal Z0–Z11, navigation clavier/souris/manette, reprise réseau en cinématique.
- [x] Recette : import Godot, gameplay, audio, parcours alpha avec détours optionnels et tests de zones (`bash tools/run_zone_tests.sh`), tests ENet et campagne co-op complète (`bash tools/build/run_net_e2e_tests.sh`), démarrage des exports Linux et Windows (Wine) jusqu’au titre.
- [x] ENet vérifié sur trois processus locaux, y compris sous latence et pertes simulées ; le profil le plus dégradé a nécessité une relance du test de reconnexion.
- [ ] Validation du créateur : planche des écrans, difficulté, textes `[PROPOSITION]`. Onze portraits de PNJ restent sans illustration dédiée.
- [ ] Vérification ENet sur Internet entre deux machines et Steam Spacewar en session réelle (voir [la recette réseau](dev/NETWORK.md)).

Les phases ci-dessous gardent le plan d'origine.

## Règles pour l'agent (à respecter à chaque tâche)

1. **Une tâche = une branche = une PR.** Branche `devin/<timestamp>-<slug>`. Ne jamais pousser sur `main`.
2. **Ne jamais casser les tests.** Avant chaque PR :
   ```bash
   godot --headless --path game --import
   godot --headless --path game --script res://systems/test_gameplay.gd
   godot --headless --path game --script res://audio/test_audio.gd
   bash tools/build/run_net_tests.sh
   ```
3. **Séparation stricte** : `game/systems/` (règles) et `game/net/` (réseau) ne connaissent pas le rendu. Le rendu lit `gateway.snapshot(slot)` et `event_view(...)`, il ne modifie jamais l'état.
4. **Données avant code** : ennemis, rencontres, dialogues et zones vont dans `game/data/*.json`. Ajouter un ennemi ne doit pas demander de nouveau code.
5. **Docs en français, code et identifiants en anglais.**
6. **L'agent ne juge pas la beauté.** Toute tâche visuelle se termine par une capture (`docs/art/review/<tâche>.png`) que le créateur valide. Pas de validation : pas de fusion. Pour toute UI tirée d'une maquette :
   1. **Mesurer avant de coder.** Extraire d'abord les coordonnées exactes du script qui a produit la maquette (`tools/ascii_mock/`), dans un tableau de référence. Interdit d'estimer une proportion à l'œil.
   2. **Capturer à la résolution de la maquette** (1842×1580 pour le combat), avec le même état (pour le combat : Sentinelle, meneur actif, panneau de ciblage ouvert).
   3. **Comparer automatiquement** avec `tools/ascii_bake/compare_mockup.py` : superposition à 50 %, carte des différences, et cadres englobants mesurés dans la capture comparés au tableau de référence. **Échec si un écart dépasse 2 %** de la largeur ou de la hauteur du repère.
   4. **Le rapport joint la superposition et la liste chiffrée des écarts.** Ne jamais écrire « reproduit la maquette » si la comparaison échoue. Le créateur valide ensuite.
7. **Ne pas inventer de lore.** Tout texte narratif vient de `docs/lore/` ou est marqué `[PROPOSITION]` pour validation.
8. **Contenu sensible** : agression hors champ mais comprise ; cuves et séduction suggérées, jamais explicites ; personnages adultes.
9. **Aucun fichier de Fear & Hunger** dans le dépôt.

## Décision technique : rendu ASCII « pré-cuit »

La DA validée (`docs/art/mockups/`) vient d'**illustrations peintes converties hors ligne** en glyphes (cellule 5 x 8 px). Le shader temps réel `game/ascii/` ne reproduit pas ce rendu. On fait donc comme les cartes « parallax » de RPG Maker (Fear & Hunger) :

- **Décor de chaque salle** = 1 image ASCII pré-cuite (fond) + 1 image d'avant-plan facultative (piliers, arches devant les héros).
- **Collisions, portes, objets, déclencheurs** = grille de tuiles invisible (TileMap ou JSON), indépendante de l'image.
- **Héros, PNJ, monstres** = sprites ASCII pré-cuits (planches d'animation), avec l'anneau de cellules vides autour.
- **HUD** = police JetBrains Mono Bold dans Godot (texte réel, pas d'image).

## Pipeline d'assets graphiques

Le point faible d'un agent de code : il **ne peut pas peindre** et **voit mal** la qualité d'une image. Répartition :

| Étape | Qui | Outil |
|---|---|---|
| 1. Écrire le prompt de l'image source | Agent, avec le modèle ci-dessous | `docs/art/prompts/<asset>.md` |
| 2. Générer l'image source | **Créateur** | Générateur d'images de son choix (ou Devin cloud) |
| 3. Déposer la source | Créateur | `game/art_source/<type>/<asset>.png` |
| 4. Convertir en ASCII | Agent | `tools/ascii_bake/` (à créer, tâche R1) |
| 5. Capture de contrôle | Agent | `docs/art/review/` |
| 6. Valider | **Créateur** | |

### Modèle de prompt (images sources)

> Peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d'horreur 2D. [SUJET]. Vue [de dessus 3/4 pour les cartes | de face pour les monstres | de dos pour les héros en combat]. Proportions humaines réalistes, pas de style cartoon ni chibi. Palette : gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les cuves et écrans de Medusa. Éclairage chaud et directionnel de torches, ombres profondes. Formes très lisibles, silhouettes nettes, éléments bien séparés, joints de dalles marqués. Fond noir uni (sprites) / cadrage complet de la salle (cartes). Aucun texte, aucun logo.

- **Sprites** : fond noir uni, un seul sujet, silhouette entière, au moins 1024 px.
- **Planches d'animation** : 4 poses minimum (repos, marche x2, attaque), même cadrage. Si le générateur est incohérent entre les poses, se limiter à 2 poses et animer le reste dans Godot (léger balancement, flash, secousse).
- **Cartes** : une salle par image, vue de dessus 3/4, à la taille de la grille de collisions.

## Phases

Chaque tâche indique ses **critères d'acceptation**. Faire les phases dans l'ordre.

### Phase R : rendu ASCII dans le jeu (priorité absolue)

- **R1. `tools/ascii_bake/bake.py`** : généraliser `tools/ascii_mock/ascii.py` et `v9d.py` en un outil en ligne de commande.
  `python3 tools/ascii_bake/bake.py --kind map|sprite|portrait --src X.png --out Y.png [--cell 5x8]`.
  Acceptation : `--kind map` sur `tools/ascii_mock/v9/map_src2.png` redonne `docs/art/mockups/exploration.png` (différence de pixels nulle) ; `--kind sprite` produit l'anneau vide et un fond transparent ; test `tools/ascii_bake/test_bake.py`.
- **R2. Écran de combat Godot** : reproduire `docs/art/mockups/combat.png` avec la vraie `Session` (fond et monstre pré-cuits, 3 héros de dos, HUD en texte réel : commandes, panneau de ciblage sans %, cartes des héros avec PV et Humanisme). Sources déjà prêtes dans `tools/ascii_mock/`.
  Acceptation : combat contre la Sentinelle jouable de bout en bout en solo ; capture comparée à la maquette et validée par le créateur.
- **R3. Écran d'exploration Godot** : salle « Portes » avec fond pré-cuit, grille de collisions, héros en sprites ASCII, caméra qui suit le meneur, HUD bas.
  Acceptation : la tranche « Les Portes » se joue entièrement sans texte brut ; les tests réseau passent toujours (3 joueurs voient la même carte).
- **R4. Transitions et effets** : fondu entre salles, secousse et flash rouge aux dégâts, scintillement des torches (variation de luminosité), sang qui s'étale.
- **R5. Supprimer l'ancien affichage texte** de `game/gameplay/gates.gd` une fois R2 et R3 validés.

### Phase A : son (corriger avant d'ajouter)

Défauts relevés par la revue de la PR #10 (voir ses commentaires) :
- **A1.** Pas de son dans les parties lancées depuis le lobby (le plus grave) : brancher `AudioDirector` dans le chemin lobby → partie, hôte et invités.
- **A2.** Ambiances ponctuelles (craquements, cris) qui ne s'arrêtent jamais.
- **A3.** Sons de porte manquants à la première entrée.
- **A4.** Musique du piège qui survit au retour au feu de camp.
- **A5.** Cloche de défaite qui coupe le rire ; musique et ambiance qui continuent pendant la défaite et pendant le silence du piège.
- **A6.** Terminer le commit « WIP: Z1 audio test coverage ».
Acceptation : un test par défaut dans `game/audio/test_audio.gd`.

### Phase C : contenu, zone par zone (Z0 à Z7 de `docs/lore/STORYBOARD.md`)

Pour chaque zone, dans cet ordre :
1. Données : salles, portes, objets, PNJ, dialogues, rencontres (`game/data/`).
2. Ennemis de la zone dans `enemies.json` (zones corporelles, rangs), avec tests de combat.
3. Prompts des images (salles, ennemis, PNJ) → le créateur génère → bake → captures → validation.
4. Sons : choisir dans la banque CC0 et compléter `sound_map.json`.
5. Test de bout en bout de la zone dans `test_gameplay.gd`.

Rencontres spéciales restantes à coder : Péager, Meute, Supplicié, Reflet (`docs/design/SPECIAL_ENCOUNTERS.md`).
À trancher par le créateur avant de coder : PV de la Mariée-mante (22 dans `enemies.json`, 38 dans la fiche), peuples (humains seuls ?), nombre de fins.

### Phase Q : qualité

- Partie complète en solo et à 3 sans erreur dans la console.
- Équilibrage : simuler 100 combats par ennemi (script headless) et viser un taux de victoire défini par le créateur.
- Sauvegarde, chargement et reconnexion testés à chaque zone.

### Phase P : publication

- itch.io : `tools/build/push_itch.sh` (compte et page du créateur).
- Steam : AppID Steamworks, GodotSteam, `tools/build/steam_*.vdf.template`.
- Page du jeu : captures, bande-annonce, crédits (`game/CREDITS.md`, `game/audio/CREDITS.md`).

## Ce que le créateur doit fournir

- Les images sources (étape 2 du pipeline) et la validation de chaque capture.
- La musique composée et les voix (outil de musique IA ou compositeur) : l'agent ne compose pas.
- Les décisions marquées « à trancher ».
- Les comptes Steamworks et itch.io.
