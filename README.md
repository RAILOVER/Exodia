# Exodia (nom provisoire)

RPG d'horreur 2D co-op à 3 (jouable en solo avec une équipe de 3), habillé en ASCII coloré avec un faux relief, pour PC (Windows, Linux) sur itch.io et Steam. Moteur : Godot 4.8, GDScript.

- Brief du créateur : [docs/BRIEF.md](docs/BRIEF.md) (source de vérité)
- Références visuelles : [docs/references/REFERENCES.md](docs/references/REFERENCES.md)

## Direction artistique validée

<<<<<<< HEAD
| Exploration | Combat |
|---|---|
| ![Exploration](docs/art/mockups/exploration.png) | ![Combat](docs/art/mockups/combat.png) |
||||||| 41712c2
| Rôle | Dossier | Livrable de formation |
|------|---------|-----------------------|
| Lore & storyboard | `docs/lore/` | Bible du lore, chronologie, storyboard |
| Game design | `docs/design/` | Fiche de perso, classes, Humanisme, combat, interactions |
| Rendu ASCII & animation | `game/` + `docs/art/` | Prototype Godot du rendu ASCII + bible visuelle |
| Audio | `audio/` + `docs/audio/` | Bible sonore + banque de sons/musiques libres |
| Dev gameplay | `game/` | Exploration, combat, dialogues |
| Dev réseau | `game/` | Co-op à 3, lobbies, invitations |
| QA | `docs/qa/` | Rapports de test |
=======
| Rôle | Dossier | Livrable de formation |
|------|---------|-----------------------|
| Lore & storyboard | `docs/lore/` | Bible du lore, chronologie, storyboard |
| Game design | `docs/design/` | Fiche de perso, classes, Humanisme, combat, interactions |
| Rendu ASCII & animation | `game/` + `docs/art/` | Prototype Godot du rendu ASCII + bible visuelle |
| Audio | `game/audio/` + `docs/audio/` | Bible sonore, banque de sons/musiques libres et branchement du son dans le jeu |
| Dev gameplay | `game/` | Exploration, combat, dialogues |
| Dev réseau | `game/` | Co-op à 3, lobbies, invitations |
| QA | `docs/qa/` | Rapports de test |
>>>>>>> origin/main

Maquettes fixes, pas encore dans le jeu. Scripts et sources pour les reproduire : [tools/ascii_mock/](tools/ascii_mock/README.md).

- Illustrations peintes originales converties en glyphes (cellule de 5 x 8 px), lisibles comme ASCII au zoom.
- Chaque élément est délimité par un contour de cellules vides.
- Combat : décor désaturé, héros vus de dos au premier plan, plus saturés ; monstre avec contour fin. Pas de fiche ennemie, pas de pourcentages.

## État du jeu

| Domaine | Fait (dans `main`) | Docs / code |
|---|---|---|
| Lore et storyboard | Bible du lore, révélations progressives, zones Z0 à Z7, scènes S1 à S10, pistes de fins | `docs/lore/` |
| Game design | Fiche D&D (27 points, lignées, historiques, 8 classes, 18 dons), Humanisme, combat à deux rangs, membres ciblables, 6 rencontres spéciales, co-op | `docs/design/` |
| Gameplay | Création des 3 fiches, Humanisme et implants, combat, Belle égarée, cuve, dialogues ciblés, défaite des trois et retour au feu de camp, sauvegarde au feu de camp, zones Portes et Ville haute | `game/systems/`, `game/data/` |
| Réseau | Solo sans socket, co-op ENet avec code de salon et UPnP, lobby Steam prévu (GodotSteam), reprise de place après déconnexion, chargement de sauvegarde en co-op, timeout hôte, refus de version incompatible | `game/net/`, `docs/dev/NETWORK.md` |
| Builds | ZIP Windows et Linux qui démarrent, CI d'export | `tools/`, `.github/` |
| Rendu | Couche ASCII Godot de référence (prototype), maquettes de la DA validée | `game/ui/ascii_canvas.gd`, `docs/art/` |
| Audio | Bible sonore, 170 sons CC0, son branché dans le jeu (`AudioDirector`, `sound_map.json`, bus) | `game/audio/`, `docs/audio/` |

**Jouable aujourd'hui** : lobby (solo ou à 3) puis création des 3 fiches, puis la tranche « Les Portes ». L'affichage est encore provisoire : la carte jouable est en texte brut, sans le rendu ASCII validé.

### Bestiaire

- **Dans les données** (`game/data/enemies.json`) : Patrouille automatique, Fidèle du contrôle, Péager en alarme, Sentinelle greffée, Mariée-mante (vraie forme de la Belle égarée).
- **Écrits seulement** : pantins, Refaits, Revenus, essais du laboratoire, la Meute, le Démon.

### Rencontres spéciales

- **Jouables** : la Belle égarée, la cuve.
- **Écrites seulement** : le Péager, la Meute, le Supplicié, le Reflet (`docs/design/SPECIAL_ENCOUNTERS.md`).

## Reste à faire

1. Brancher le rendu ASCII validé dans le jeu : carte, combat, sprites des héros et des ennemis, HUD (`game/ui/`, `game/gameplay/gates.gd`).
2. Corriger les 7 défauts audio relevés par la revue de la [PR #10](https://github.com/RAILOVER/Exodia/pull/10), fusionnée telle quelle : pas de son dans les parties lancées depuis le lobby, ambiances qui ne s'arrêtent pas, musique et ambiance qui continuent pendant la défaite et le piège, sons de porte manquants à la première entrée. Le dernier commit de tests audio de la Ville haute est incomplet.
3. Produire les sprites, décors et animations de chaque zone.
4. Musique composée (thème principal, chœur) et voix.
5. Zones Z2 à Z7 : jardins des cuves, passage, bas-fonds, maison, laboratoire, cœur de Medusa ; trancher les fins.
6. Les 4 rencontres spéciales restantes et le reste du bestiaire.
7. Décisions en attente : peuples (humains seuls ou aussi des elfes), relais réseau pour itch.io, nombre de jets pour la Belle égarée.
8. QA : agent pas encore lancé, rapports prévus dans `docs/qa/`.
9. Publication : AppID Steamworks, page itch.io, `butler`.

## Agents déployés

Chaque agent a travaillé sur sa propre branche et ouvert des PR vers `main`. Tous sont **en pause** depuis la phase de maquettes visuelles.

| Rôle | Session | PR |
|---|---|---|
| Lore & storyboard | [e7a8cbc2](https://app.devin.ai/sessions/e7a8cbc26b2249358c550a6c92ff5659) | [#1](https://github.com/RAILOVER/Exodia/pull/1) |
| Game design | [f72617e7](https://app.devin.ai/sessions/f72617e7c0b64a8e8e645e7f352f3bcc) | [#3](https://github.com/RAILOVER/Exodia/pull/3) |
| Rendu ASCII & animation | [551aa1af](https://app.devin.ai/sessions/551aa1afaad54cb086dcd01253bcd68d) | [#2](https://github.com/RAILOVER/Exodia/pull/2) |
| Audio | [af07a66f](https://app.devin.ai/sessions/af07a66fb1704a9980132397cb4e6d54) | [#6](https://github.com/RAILOVER/Exodia/pull/6), [#10](https://github.com/RAILOVER/Exodia/pull/10) |
| Dev gameplay | [9387b681](https://app.devin.ai/sessions/9387b681edaa43e8935e3829cf1e0d82) | [#4](https://github.com/RAILOVER/Exodia/pull/4), [#7](https://github.com/RAILOVER/Exodia/pull/7), [#9](https://github.com/RAILOVER/Exodia/pull/9) |
| Dev réseau | [0e4754ab](https://app.devin.ai/sessions/0e4754abf61945dc872a73f6cbbe5a12) | [#5](https://github.com/RAILOVER/Exodia/pull/5), [#8](https://github.com/RAILOVER/Exodia/pull/8), [#11](https://github.com/RAILOVER/Exodia/pull/11), [#12](https://github.com/RAILOVER/Exodia/pull/12) |
| QA | pas encore lancé | - |

## Lancer le jeu

Ouvrir `game/project.godot` avec Godot 4.8. Détails réseau et exports : [docs/dev/NETWORK.md](docs/dev/NETWORK.md) ; gameplay : [docs/dev/GAMEPLAY.md](docs/dev/GAMEPLAY.md).
