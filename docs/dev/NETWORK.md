# Réseau co-op et distribution PC

Ce document décrit le prototype Godot 4.8, son protocole et son branchement aux Portes, le RPG en 2D. Le [brief](../BRIEF.md) et le [design co-op](../design/COOP.md) restent les références pour les règles du jeu.

## Architecture

- **Trois héros, un hôte faisant autorité.** L'hôte garde l'état, associe chaque connexion à un emplacement, valide les commandes dans l'ordre où il les reçoit et fait tous les tirages. Un invité ne peut ni écrire son état local chez l'hôte, ni agir au nom d'un autre héros. L'hôte joue les héros sans joueur.
- [`NetTransport`](../../game/net/net_transport.gd) expose la même interface pour le salon, les connexions, l'envoi et les invitations. [`SoloTransport`](../../game/net/solo_transport.gd) reste en mémoire, sans socket ni service Steam. [`ENetTransport`](../../game/net/enet_transport.gd) utilise des paquets ENet fiables sur UDP. [`SteamTransport`](../../game/net/steam_transport.gd) appelle dynamiquement GodotSteam : installer l'extension n'est pas nécessaire pour les builds solo et ENet.
- [`CoopSession`](../../game/net/coop_session.gd) gère les places, l'état « prêt », l'admission et la reprise de place. **Start game** ouvre `gates.tscn` en mode création chez tous les joueurs ; chacun prépare sa fiche (l'hôte prépare celles des héros sans joueur, ou les trois en solo). L'hôte choisit ensuite le meneur pour lancer la partie.
- [`GameplayGateway`](../../game/systems/gameplay_gateway.gd) transmet les commandes à la [session faisant autorité](../../game/systems/session.gd) et filtre l'état et les événements pour chaque destinataire. Les invités appliquent les instantanés à une réplique sans autorité. Voir le [contrat gameplay](GAMEPLAY.md#contrat-pour-le-réseau-et-le-rendu) pour les commandes et les champs.

### Déconnexion et retour

L'invité déconnecté laisse le même héros en place : l'hôte peut jouer ses actions, et la direction de la cordée passe à un joueur connecté si nécessaire. Le retour utilise un jeton opaque de 24 octets encodé en hexadécimal, conservé par le salon tant que l'application reste ouverte. Hors combat, le joueur reprend immédiatement son héros. En combat, l'hôte garde le contrôle jusqu'au round suivant ou à la fin du combat ; entre-temps, l'invité ne reçoit aucune vue privée. Un nouvel invité peut occuper une place libre, ce qui peut invalider le jeton d'un ancien occupant. Il n'y a pas de migration de l'hôte : s'il part, la session s'arrête pour tous.

L'hôte envoie un signal de présence chaque seconde. Après 9 secondes sans message de l'hôte, l'invité revient au salon avec un avertissement et peut tenter de rejoindre de nouveau si la partie existe encore.

### Interpellations et défaite

Dans une interpellation ordinaire, seul le héros ciblé choisit. Les témoins voient les options et les dés tirés par l'hôte ; ils peuvent effectuer les gestes autorisés. Au Murmure isolé de la cuve, les témoins ne reçoivent ni texte privé, ni options, ni jet privé. Cette restriction vaut pour les événements **et** les instantanés, y compris à la reconnexion. Les conséquences visibles sont communes. En solo, la même personne contrôle les trois héros et reçoit la vue complète.

La mort d'un seul héros déclenche `party_defeated` et place les trois joueurs en mode `defeat`. Le meneur peut envoyer `restore` pour revenir au dernier feu de camp, sans remettre la révision à zéro.

Pour reprendre une sauvegarde sur disque, l'hôte ENet crée son salon, attend que les invités soient prêts, puis clique sur **Charger le dernier feu** au lieu de **Start game**. Seul l'hôte lit le fichier local. La partie s'ouvre directement au feu et chaque invité reçoit l'instantané filtré et contrôle le héros de son emplacement dans le salon. Le fichier contient les héros, pas les identités réseau d'un ancien salon.

## Protocole et messages

[`net_protocol.gd`](../../game/net/net_protocol.gd) définit la version **5** et les types. La vague 3 utilise cette version pour refuser les clients antérieurs qui ne connaissent pas les nouvelles zones et leurs états. Chaque paquet est un `Dictionary` Godot avec une clé `type`, sérialisé par `var_to_bytes`, limité à 16 Kio ; le décodage ne désérialise pas d'objets. L'enveloppe ne donne pas d'autorité au client : la session déduit l'emplacement de la connexion authentifiée par le salon. ENet n'est pas chiffré ici : le code n'est ni un annuaire ni une protection cryptographique du canal. En dehors d'un réseau de confiance, préférer Steam ou un VPN.

### Invité → hôte

| Message | Contenu et validation |
| --- | --- |
| `hello` | Version du protocole (`version`), version du jeu (`game_version`), code ou ID de salon Steam, nom, jeton et indicateur de reprise ; obligatoire avant toute commande. L'hôte refuse deux versions de jeu différentes avant d'attribuer un emplacement. |
| `player_ready` | Booléen `ready` tant que la partie n'est pas lancée. |
| `gameplay_command` | Enveloppe `{"type":"gameplay_command","command":{"type":"move","actor":0,"revision":8,"option":"north"}}`. Le siège vient de la connexion, pas du paquet. Les commandes obsolètes sont rejetées ; `start` est réservé à l'hôte local. |

### Hôte → clients

| Message | Contenu et diffusion |
| --- | --- |
| `welcome`, `join_rejected` | Admission : emplacement, partie lancée ou non et éventuelle attente du prochain round ; ou code d'erreur avec détail si disponible. Au seul demandeur. |
| `heartbeat` | Signal de présence de l'hôte, même si la partie est inactive. Aux invités admis uniquement. |
| `lobby_state` | Trois emplacements : nom, connexion, statut prêt et reprise en attente. Aucun jeton envoyé. |
| `start_game` | Départ lancé par l'hôte, pas par un invité. Le salon attend que les joueurs connectés soient prêts. |
| `player_disconnected`, `player_reconnected` | Emplacement passé sous le contrôle de l'hôte ou rendu au joueur. |
| `state_snapshot` | Un paquet fiable par destinataire : `state` (révision, groupe, positions, mode, contexte) et `events` (liste filtrée dans l'ordre d'émission pour cette révision). Envoyé au départ, après chaque commande acceptée, et à la reconnexion avec une liste vide, sans rejouer les événements passés. Les événements comme `roll`, `leader_changed`, `party_defeated` et `restored` voyagent dans cette liste. |

## Connexion sur PC

### Steam

Sélectionner **Co-op Steam** dans un build muni de [GodotSteam](https://godotsteam.com/), avec le client Steam et l'application configurée. Créer un salon réservé aux amis, ouvrir **Invite** pour afficher l'overlay Steam, ou rejoindre par ID de salon. Lorsqu'une invitation parvient au prototype, son ID est prérempli dans le champ **Join**. Le transport fournit aussi la liste d'amis et l'invitation directe par ID Steam.

Le transport actuel utilise l'API P2P historique de GodotSteam avec `allowP2PPacketRelay(true)` : Steam peut relayer quand la liaison directe ne suffit pas. Le [Steam Datagram Relay (SDR)](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay) est la référence Valve pour le relais moderne ; le prototype n'utilise pas directement `ISteamNetworkingSockets` et ne garantit pas qu'une connexion passe par un relais. Vérifier la version de GodotSteam retenue et tester avec deux comptes invités et l'AppID du projet avant de publier. Sans extension, le salon indique que Steam est indisponible.

#### Recette locale avec Spacewar (App ID 480)

1. Sur deux machines, utiliser la même révision d'Exodia et Godot 4.8. Installer dans le projet la [GDExtension cliente GodotSteam 4.4+](https://godotengine.org/asset-library/asset/2445), compatible avec Godot 4.8 : importer `addons/godotsteam/` dans `game/`, avec le fichier `.gdextension` et les bibliothèques de la plateforme. Relancer l'éditeur après l'installation.
2. Sur chaque machine, créer un fichier local `steam_appid.txt` contenant uniquement `480` : dans `game/` pour lancer le projet depuis ce répertoire, ou à côté de l'exécutable pour un build lancé depuis son répertoire. Ce fichier est ignoré par Git : ne jamais le versionner ni l'inclure dans un build distribué. Ne pas mettre l'App ID d'essai dans le code ni dans les réglages du projet.
3. Lancer Steam sur les deux machines, avec deux comptes distincts qui sont amis, puis lancer Exodia. Dans **Co-op Steam**, l'hôte crée un salon réservé aux amis et choisit **Inviter** pour ouvrir l'interface Steam. L'invité accepte l'invitation puis choisit **Rejoindre** ; si l'interface Steam n'est pas disponible, il peut saisir l'identifiant numérique du salon copié par l'hôte.
4. Vérifier que les deux joueurs apparaissent dans le salon, indiquer que l'invité est prêt, puis lancer la partie. Faire jouer une action à l'invité et vérifier que les deux jeux affichent le même résultat. Le chargement de l'extension seul ne valide ni le salon ni l'échange P2P.

### itch.io / hors Steam

Sélectionner **Co-op ENet**, renseigner l'adresse de repli et le port UDP (par défaut **7777**), puis créer le salon. L'hôte essaie de mapper ce port avec UPnP sans bloquer le salon ; le pictogramme près de **Copier** indique le résultat. Si le routeur fournit une IPv4 publique après le mappage, l'invitation devient `CODE@IP-publique:port`. Sinon, l'adresse saisie est conservée. Le mappage ne prouve pas la joignabilité depuis Internet. À la fermeture du salon, le jeu demande au routeur de supprimer le mappage qu'il a créé.

L'hôte partage l'invitation avec **Copier** ; l'invité colle `CODE@hôte:port` dans le champ unique et choisit **Rejoindre**. Le code seul ne donne pas l'adresse. `127.0.0.1` ne convient que sur la même machine. Sur le même réseau local, utiliser l'adresse LAN de l'hôte si le routeur ne permet pas de rejoindre sa propre IP publique depuis le LAN.

| Situation | Option sans service payant obligatoire |
| --- | --- |
| LAN ou hôte joignable | Utiliser l'adresse LAN ou une adresse publique joignable. Autoriser le port UDP dans le pare-feu de l'hôte. |
| Routeur NAT contrôlable | Laisser le jeu essayer [UPnP](https://docs.godotengine.org/en/stable/classes/class_upnp.html), ou rediriger manuellement le **port UDP** vers la machine de l'hôte. Avec un CGNAT, la redirection du routeur local ne suffit pas. |
| NAT compatibles | [STUN](https://www.rfc-editor.org/rfc/rfc8489) peut découvrir un mappage public. Le perçage UDP (`hole punching`) nécessite aussi un rendez-vous et des envois coordonnés sur les mêmes sockets ; STUN seul n'est pas un relais et ne garantit pas la traversée. Non implémenté. |
| NAT stricts, connexion directe impossible | Monter un réseau privé via [WireGuard](https://www.wireguard.com/quickstart/) avec un nœud de transit auto-hébergé joignable publiquement, et partager l'adresse VPN de l'hôte dans le code d'invitation. Le trafic ENet reste inchangé ; les joueurs et le nœud doivent être configurés avant de jouer. Aucun abonnement n'est imposé, mais une machine joignable reste nécessaire. Le champ `relay_url` est réservé à une intégration ultérieure ; il ne lance ni ne sélectionne de relais dans cette version. |

## Tester à trois sur une machine

Depuis la racine du dépôt, avec Godot 4.8 installé :

```bash
bash tools/build/run_net_tests.sh
# Si Godot n'est pas détecté ou si le port par défaut est occupé :
bash tools/build/run_net_tests.sh --godot /chemin/vers/godot --port 17779
```

Le lanceur importe le projet, vérifie le solo, le refus de version et le délai d'expiration, puis démarre un hôte et deux invités **dans trois processus headless distincts**. Le chemin Steam indisponible est vérifié quand l'extension est absente. La partie ENet couvre le mauvais code, la création des fiches, la cordée, la Belle égarée, la défaite commune et le retour au feu, le dialogue du réfugié, un round de combat avec reprise d'une place au round suivant et le filtrage du Murmure de la cuve. Une seconde partie à trois recharge le feu écrit sur disque par la première, dans un dossier de test isolé. Les codes de sortie et le dossier des journaux sont affichés.

Pour tester manuellement le **salon**, importer puis ouvrir trois fois la scène principale (une commande de lancement dans trois terminaux) :

```bash
godot --headless --path game --import
godot --path game
```

1. Dans la première fenêtre, choisir **Co-op ENet / itch.io**, nommer l'hôte, conserver `127.0.0.1:7777`, créer le salon et noter le code. Si UPnP remplace l'adresse affichée, utiliser quand même `CODE@127.0.0.1:7777` pour ce test sur une seule machine.
2. Dans chacune des deux autres fenêtres, sélectionner ENet, saisir un autre nom, coller l'adresse et rejoindre. Vérifier les trois emplacements, puis cliquer **Ready** dans chaque fenêtre et **Start game** chez l'hôte.
3. Préparer les fiches, puis choisir le meneur chez l'hôte pour marcher, combattre et dialoguer aux Portes. **Quitter la partie** ramène au salon. Pour reprendre une place, rejoindre avec la même adresse sans fermer le jeu. Si l'hôte quitte, tous reviennent au salon.

## Export et distribution PC

Sur une machine avec Bash, `zip`, Godot 4.8 et ses **modèles d'export de la même version**, lancer :

```bash
bash tools/build/export_pc.sh --target all --version 0.1.0 --godot /chemin/vers/godot --out build
```

`--target linux` ou `--target windows` exporte seulement cette plateforme. Le script installe temporairement le [preset](../../tools/build/export_presets.cfg.template) sous `game/` (sans écraser un preset existant) et le retire à la sortie. Il appelle les exports headless **Linux/X11** et **Windows Desktop**, embarque le PCK et produit `exodia-0.1.0-linux-x86_64.zip` et `exodia-0.1.0-windows-x86_64.zip`. Si les modèles manquent, ouvrir **Editor → Manage Export Templates** dans Godot et installer la version indiquée par le script. Tester les exécutables produits sur les deux systèmes avant de publier.

Le [workflow GitHub Actions](../../.github/workflows/ci.yml) lance les tests gameplay et réseau sur chaque PR et chaque push sur `main`. Un tag `v*` (par exemple `v0.1.0`) lance aussi l'export Windows/Linux avec les modèles Godot 4.8 correspondants et joint les deux ZIP comme artefact du workflow. Il ne publie rien sur itch.io ni sur Steam.

Avant de poser le tag, renseigner la même version dans `application/config/version` dans `game/project.godot` : c'est cette valeur que compare le salon. L'option `--version` du script nomme les archives, mais ne change pas la version du jeu.

### itch.io

Installer [butler](https://itch.io/docs/butler/), créer la page de projet, puis exécuter `butler login` localement. Utiliser le slug `compte/jeu` sans canal :

```bash
ITCH_TARGET=compte/jeu bash tools/build/push_itch.sh --version 0.1.0 --out build --dry-run
ITCH_TARGET=compte/jeu bash tools/build/push_itch.sh --version 0.1.0 --out build
```

Les ZIP sont envoyés vers `:linux` et `:windows`. `--target linux` ou `--target windows` sélectionne un seul canal. `--dry-run` contrôle que les archives existent et affiche sans les lancer les commandes de publication.

### Steamworks / SteamPipe

1. Préparer un build avec les binaires GodotSteam compatibles Windows/Linux. Les ZIP du prototype n'installent pas l'extension : vérifier sa présence au lancement avant tout dépôt Steam.
2. Avec le Steamworks SDK, copier les trois [modèles VDF](../../tools/build/) en fichiers `.vdf` sous un même dossier `scripts/`. Renseigner `APP_ID`, `LINUX_DEPOT_ID` et `WINDOWS_DEPOT_ID` ; extraire les ZIP dans les dossiers voisins `content/linux/` et `content/windows/`. Prévoir un dossier `output/` pour les journaux et le cache de build.
3. Suivre la [procédure SteamPipe](https://partner.steamgames.com/doc/sdk/uploading) et passer `+run_app_build /chemin/scripts/steam_app_build.vdf` à SteamCMD après connexion d'un compte autorisé. Configurer les options de lancement et les associations de dépôts par système dans Steamworks ; vérifier le build dans une branche de test avant publication.

## Références consultées

- [GodotSteam : documentation](https://godotsteam.com/), [salons](https://godotsteam.com/classes/matchmaking/) et [P2P](https://godotsteam.com/classes/networking/) : intégration optionnelle et API effectivement appelée.
- Valve : [Steam Matchmaking et lobbies](https://partner.steamgames.com/doc/features/multiplayer/matchmaking), [Steam Datagram Relay](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay) et [SteamPipe](https://partner.steamgames.com/doc/sdk/uploading).
- [itch.io : publication avec butler](https://itch.io/docs/butler/pushing.html).
- [Divinity: Original Sin 2](https://store.steampowered.com/app/435150/) : autre RPG tactique au tour par tour jouable en co-op.
- Fear & Hunger : consultation hors du dépôt avec `tools/fetch_fnh_reference.py`. Les données RPG Maker MV disponibles ont permis d'examiner la séparation entre état, événements, choix et conséquences, y compris en combat. Aucun contenu de cette copie n'a été repris.
- [Analyse et planches des références du brief](../references/REFERENCES.md) : contraste et lisibilité de l'habillage ASCII.

## Questions ouvertes

- Quel compte Steamworks utilisera le créateur ? Fournir l'AppID, les deux Depot IDs, le compte autorisé à envoyer les builds et les accès à la branche de test.
- Quel est le slug définitif `compte/jeu` sur itch.io, et qui publie sur les deux canaux ?
- Faut-il proposer un relais libre auto-hébergé pour les joueurs hors Steam en NAT strict ? Si oui, qui héberge et maintient le nœud ?
- Quel nom définitif utiliser pour l'exécutable et les archives ? Les scripts utilisent actuellement `Exodia` et `exodia-…` comme noms provisoires.
