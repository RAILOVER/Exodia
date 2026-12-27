# Exodia (nom provisoire)

RPG d'horreur 2D co-op à 3 (jouable en solo avec une équipe de 3), habillé en ASCII coloré avec un faux relief. Développé avec Godot 4.8 et GDScript pour Windows et Linux ; itch.io et Steam sont les plateformes de distribution visées.

- Brief du créateur : [docs/BRIEF.md](docs/BRIEF.md) (source de vérité)
- Références visuelles : [docs/references/REFERENCES.md](docs/references/REFERENCES.md)

## Direction artistique validée

| Exploration | Combat |
|---|---|
| ![Exploration](docs/art/mockups/exploration.png) | ![Combat](docs/art/mockups/combat.png) |

Ces maquettes sont les références d’origine. Voir la [planche des écrans de l’alpha](docs/art/review/wave3_final_board.png) pour le rendu intégré et [les outils des maquettes](tools/ascii_mock/README.md) pour les reproduire.

- Illustrations peintes originales converties en glyphes (cellule de 5 x 8 px), lisibles comme ASCII au zoom.
- Chaque élément est délimité par un contour de cellules vides.
- Combat : décor désaturé, héros vus de dos au premier plan, plus saturés ; monstre avec contour fin. Pas de fiche ennemie, pas de pourcentages.

## État actuel : alpha complète, vague 3

- Campagne des Portes (Z0) au cœur de Medusa (Z7), avec huit fins et quatre zones optionnelles du même royaume : les Catacombes des dormeurs (Z8), la Chapelle de Medusa (Z9), les Docks noyés (Z10) et le Cirque du Bouffon (Z11).
- Bestiaire complet de Z0 à Z11, 45 objets illustrés, cinq marchands et 16 implants transhumanistes. Les greffes donnent des pouvoirs au prix de l’Humanisme. L’intrigue du Bouffon relie l’anniversaire, la mascotte de Medusa et certaines fins. Les textes `[PROPOSITION]` restent à valider.
- Affichage minimal : icônes et jauges, logo à la silhouette du Bouffon et ouroboros animé pendant le chargement. Combats à zones ciblables, dialogues à jets et rencontres qu’on peut résoudre sans tuer.
- Correctifs QA solo, co-op et interface intégrés. Exports Linux et Windows démarrés jusqu’au titre (Windows via Wine).

La mort d’un seul envoyé met fin à la tentative. Si un point de reprise existe, on peut revenir au dernier feu. Voir les [repères de difficulté](docs/design/DIFFICULTY.md).

## Comment jouer

Depuis la racine du dépôt, avec Godot 4.8 :

```sh
godot --headless --path game --import
godot --path game
```

**Solo.** Au titre, choisissez **Jouer** et validez les trois fiches. Vous contrôlez les trois envoyés. **Charger** affiche les trois emplacements manuels et la sauvegarde automatique du dernier feu. Au feu, le menu de pause permet de sauvegarder manuellement.

**Co-op LAN.** Au titre, ouvrez **Co-op → Co-op ENet / itch.io**. L’hôte renseigne son adresse IP locale et le port UDP (7777 par défaut), puis choisit **Créer**. Partagez l’invitation LAN `CODE@host:port` avec **Copier**. Si UPnP affiche l’IP publique du routeur, remplacez-la par l’IP locale dans l’invitation LAN. Les invités collent le code complet, choisissent **Rejoindre**, puis tout le monde se met **Prêt**. L’hôte lance avec **Jouer**. En co-op, le feu sauvegarde sur la machine de l’hôte, qui peut reprendre avec **Charger** dans le salon.

**Co-op en ligne.** Même procédure ENet, avec l’adresse publique joignable de l’hôte. Autorisez le port UDP dans son pare-feu. L’hôte tente de mapper le port via UPnP ; si nécessaire, redirigez manuellement ce port UDP vers sa machine. Un mappage réussi ne garantit pas la connexion (notamment si le fournisseur utilise un CGNAT).

**Ce qui est vérifié.** Trois processus ENet sur une même machine ont joué de Z0 à une fin de Z7, avec défaite, reprise au feu, reconnexions et rechargement depuis le disque. Le parcours a aussi réussi sous latence et pertes simulées (`netem`), avec un délai de déconnexion dépassé au premier essai à 250 ms et reprise au second essai. Ni une session ENet sur Internet entre deux machines ni une session Steam Spacewar (App ID 480) n’ont été testées en conditions réelles sur cette VM. Les procédures figurent dans [Réseau et distribution PC](docs/dev/NETWORK.md).

## Contrôles

| Action | Clavier / souris | Manette |
|---|---|---|
| Se déplacer | Flèches ou ZQSD (WASD en QWERTY) | Stick gauche ou croix directionnelle |
| Interagir en exploration | E, Entrée ou clic sur l’action | A ; LB/RB pour changer d’action |
| Naviguer et valider dans les menus | Flèches, Entrée ou clic | Croix directionnelle, A |
| Pause / retour | Échap | B |
| Inventaire en exploration | I | Menu de pause |

## Ce qui reste

- Validation des captures, de la difficulté et des textes `[PROPOSITION]` par le créateur.
- Onze portraits de PNJ utilisent un carré de substitution de 8 × 8 px. Le corps de garde de Z0 réutilise un décor de Z2. Dans certains dialogues, le déclenchement du combat masque la réplique d’échec. Certaines décisions liées aux greffes ou au Bouffon n’affectent pas encore les fins.
- Tests ENet sur Internet entre deux machines et Steam en session réelle ; publication itch.io et Steam à préparer. Aucun relais ENet intégré.

## Développement

Exports Windows et Linux (modèles d'export 4.8 requis) :

```sh
bash tools/build/export_pc.sh --version 0.1.0
```

Tests de parcours : `bash tools/run_zone_tests.sh` (dont la partie complète `systems/tests/test_alpha_e2e.gd`).

Ouvrir `game/project.godot` avec Godot 4.8. Détails réseau et exports : [docs/dev/NETWORK.md](docs/dev/NETWORK.md) ; gameplay : [docs/dev/GAMEPLAY.md](docs/dev/GAMEPLAY.md).
