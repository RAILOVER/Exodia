# Réseau co-op et distribution PC

Ce document décrit le prototype Godot 4.8 (2D, habillage ASCII), son protocole actuel et la frontière avec le futur gameplay. Le [brief](../BRIEF.md) et le [design co-op](../design/COOP.md) restent les références pour les règles du jeu.

## Architecture

- **Trois héros, un hôte faisant autorité.** L'hôte garde l'état, associe chaque connexion à un emplacement, valide les commandes dans l'ordre où il les reçoit et fait tous les tirages. Un invité ne peut ni écrire son état local chez l'hôte, ni agir au nom d'un autre héros. Si le salon n'est pas plein, les héros manquants sont contrôlés par l'IA ; les héros ne sont pas remplacés en cours de partie.
- [`NetTransport`](../../game/net/net_transport.gd) expose la même interface pour le salon, les connexions, l'envoi et les invitations. [`SoloTransport`](../../game/net/solo_transport.gd) reste en mémoire, sans socket ni service Steam. [`ENetTransport`](../../game/net/enet_transport.gd) utilise des paquets ENet fiables sur UDP. [`SteamTransport`](../../game/net/steam_transport.gd) appelle dynamiquement GodotSteam : installer l'extension n'est pas nécessaire pour les builds solo et ENet.
- [`CoopSession`](../../game/net/coop_session.gd) gère les trois places, l'état « prêt », l'admission, la reprise de place, la validation liée au joueur et les vues à diffuser. Le [salon provisoire](../../game/ui/lobby/) affiche les rôles, les contrôleurs, la disponibilité Steam et les événements de connexion. Il ne remplace pas une scène de jeu.
- [`GameplayCommandAdapter`](../../game/net/gameplay_command_adapter.gd) est un banc d'essai isolé : quelques déplacements sur tuiles, combat, interpellations et défaite. Pour intégrer `game/systems/` et `game/gameplay/`, brancher leurs commandes sérialisables et leurs vues d'état à cette frontière, sans réimplémenter leurs règles dans la session ou le transport. Conserver le filtrage par destinataire. Les cartes, inventaires, transitions de zone, votes, sauvegardes aux feux de camp et autres règles complètes ne sont pas implémentés par ce prototype.

### Déconnexion et retour

L'invité déconnecté laisse le même héros en place : suivi automatique, IA en combat, nouveau meneur connecté si nécessaire. Si le héros était interpellé, le prototype cherche un autre héros connecté dans l'ordre du groupe ; faute de candidat, l'hôte peut choisir pour lui. Le retour utilise un jeton opaque de 24 octets encodé en hexadécimal. Le salon provisoire le garde en mémoire tant que l'application reste ouverte. Une fois admis, le joueur reprend immédiatement son héros hors combat ; en combat, il reçoit l'état mais l'IA garde le contrôle jusqu'au début du round suivant (ou à la fin du combat). Un nouvel invité peut prendre un héros IA ; si toutes les places libres sont d'anciennes places déconnectées, cela peut rendre l'ancien jeton inutilisable. Il n'y a pas de migration de l'hôte : s'il part, la session s'arrête pour tous. La reprise au dernier feu relève de la sauvegarde gameplay à intégrer.

### Interpellations et défaite

Dans une interpellation ordinaire, seul le héros ciblé choisit. Les témoins voient les options, le survol et le dé tiré par l'hôte ; ils peuvent relayer leurs gestes autorisés. Pour une interpellation `isolated`, les témoins ne reçoivent ni texte, ni options, ni indices de survol, ni jet privé. Cette restriction vaut pour le message d'interpellation **et** les instantanés, y compris à la reconnexion. Les conséquences visibles sont communes. En solo, la même personne contrôle les trois héros et peut voir l'intégralité de l'interpellation.

La mort d'un seul héros déclenche `party_defeated` et arrête les commandes de jeu pour les trois. Le prototype diffuse le héros concerné et la cause. La présentation de la mort, le dernier jet décisif et le retour au feu de camp restent à intégrer avec le gameplay.

## Protocole et messages

[`net_protocol.gd`](../../game/net/net_protocol.gd) définit la version **1** et les types. Chaque paquet est un `Dictionary` Godot avec une clé `type`, sérialisé par `var_to_bytes`, limité à 16 Kio ; le décodage ne désérialise pas d'objets. L'enveloppe ne donne pas d'autorité au client : la session déduit l'emplacement de la connexion authentifiée par le salon. ENet n'est pas chiffré ici : le code n'est ni un annuaire ni une protection cryptographique du canal. En dehors d'un réseau de confiance, préférer Steam ou un VPN.

### Invité → hôte

| Message | Contenu et validation |
| --- | --- |
| `hello` | Version, code ou ID de salon Steam, nom, jeton et indicateur de reprise ; obligatoire avant toute commande. |
| `player_ready` | Booléen `ready` tant que la partie n'est pas lancée. |
| `request_move` | `path`, cases adjacentes ; les suiveurs avancent à la suite du meneur par défaut, avec une cordée de 8 cases pour le mouvement manuel. |
| `request_action` | Action de combat du héros actif ; le design prévoit aussi la cible et la zone visée. Le factice accepte `attack` et `guard`. |
| `request_interact` | Identifiant `object` ; le design prévoit aussi le verbe. Le factice reconnaît le suivi et les rencontres d'essai. |
| `request_pass_leader`, `request_leader` | Offre du meneur (cible), demande d'un suiveur ou réponse `accept`, hors combat et dialogue. |
| `vote` | Décision et choix selon le §9 ; identifiant réservé, non traité par l'adaptateur actuel. |
| `callout_hover` | Option survolée par la cible, limitée à 10 mises à jour par seconde et par emplacement. |
| `callout_choose` | Option choisie par le héros ciblé. |
| `callout_advice` | Option proposée par un témoin. |
| `callout_whisper_bonus`, `callout_restraint` | Souffle (+1d4) et Retenue (−1d4, voir [rencontres spéciales](../design/SPECIAL_ENCOUNTERS.md)), validés et tirés chez l'hôte. |
| `callout_interpose` | Compétence choisie par le témoin pour s'interposer. |
| `ping` | Position proche du héros ; réémise aux joueurs par l'hôte après validation. |

### Hôte → clients

| Message | Contenu et diffusion |
| --- | --- |
| `welcome`, `join_rejected` | Admission : emplacement, partie lancée ou non et éventuelle attente du prochain round ; ou code d'erreur. Au seul demandeur. |
| `lobby_state` | Trois emplacements : nom, connexion, statut prêt et reprise en attente. Aucun jeton envoyé. |
| `start_game` | Départ lancé par l'hôte, pas par un invité. Le salon attend que les joueurs connectés soient prêts. |
| `player_disconnected`, `player_reconnected` | Emplacement passé à l'IA ou revenu sous le contrôle du joueur. |
| `state_snapshot` | Vue par destinataire : positions, PV, Humanisme, contrôleurs, chef, combat, dialogue et défaite. Envoyée au départ, aux changements et à la reprise ; surfaces, alerte et entrées de zone relèvent de l'intégration prévue au §9. |
| `leader_changed` | Emplacement du nouveau meneur ; `request_pass_leader` et `request_leader` peuvent aussi être diffusés comme notifications de proposition ou de refus. |
| `callout_started`, `callout_node` | Cible et drapeau `isolated` ; le nœud contient le délai et uniquement le texte et les options autorisés pour le destinataire. |
| `callout_hover`, `callout_advice`, `callout_whisper_bonus`, `callout_restraint` | Relais des gestes validés, limité aux destinataires autorisés. |
| `dice_rolled`, `callout_ended` | Dé, total des bonus, DD et résultat ; puis conséquence visible. Le détail des bonus relève du futur gameplay. |
| `turn_started`, `action_resolved`, `combat_ended` | Tour et round actifs, action et résultat factice, fin du combat. |
| `party_defeated` | Héros mort et cause, pour toute l'équipe. |

## Connexion sur PC

### Steam

Sélectionner **Co-op Steam** dans un build muni de [GodotSteam](https://godotsteam.com/), avec le client Steam et l'application configurée. Créer un salon réservé aux amis, ouvrir **Invite** pour afficher l'overlay Steam, ou rejoindre par ID de salon. Lorsqu'une invitation parvient au prototype, son ID est prérempli dans le champ **Join**. Le transport fournit aussi la liste d'amis et l'invitation directe par ID Steam.

Le transport actuel utilise l'API P2P historique de GodotSteam avec `allowP2PPacketRelay(true)` : Steam peut relayer quand la liaison directe ne suffit pas. Le [Steam Datagram Relay (SDR)](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay) est la référence Valve pour le relais moderne ; le prototype n'utilise pas directement `ISteamNetworkingSockets` et ne garantit pas qu'une connexion passe par un relais. Vérifier la version de GodotSteam retenue et tester avec deux comptes invités et l'AppID du projet avant de publier. Sans extension, le salon indique que Steam est indisponible.

### itch.io / hors Steam

Sélectionner **Co-op ENet**. Renseigner l'adresse que les invités peuvent réellement atteindre et le port UDP (par défaut **7777**), puis créer le salon. Partager l'adresse affichée sous la forme `CODE@hôte:port` ou saisir séparément `hôte:port` et le code à six caractères. Le code valide l'entrée dans ce salon ; seul, il ne donne pas l'adresse. `127.0.0.1` ne convient que si les processus tournent sur la même machine.

| Situation | Option sans service payant obligatoire |
| --- | --- |
| LAN ou hôte joignable | Utiliser l'adresse LAN ou une adresse publique joignable. Autoriser le port UDP dans le pare-feu de l'hôte. |
| Routeur NAT contrôlable | Rediriger manuellement le **port UDP** vers la machine de l'hôte, ou configurer un mappage UPnP si le routeur et la politique locale le permettent. [Godot propose une API UPnP](https://docs.godotengine.org/en/stable/classes/class_upnp.html), mais le prototype ne crée pas de mappage automatiquement. Avec un CGNAT, la redirection du routeur local ne suffit pas. |
| NAT compatibles | [STUN](https://www.rfc-editor.org/rfc/rfc8489) peut découvrir un mappage public. Le perçage UDP (`hole punching`) nécessite aussi un rendez-vous et des envois coordonnés sur les mêmes sockets ; STUN seul n'est pas un relais et ne garantit pas la traversée. Non implémenté. |
| NAT stricts, connexion directe impossible | Monter un réseau privé via [WireGuard](https://www.wireguard.com/quickstart/) avec un nœud de transit auto-hébergé joignable publiquement, et partager l'adresse VPN de l'hôte dans le code d'invitation. Le trafic ENet reste inchangé ; les joueurs et le nœud doivent être configurés avant de jouer. Aucun abonnement n'est imposé, mais une machine joignable reste nécessaire. Le champ `relay_url` est réservé à une intégration ultérieure ; il ne lance ni ne sélectionne de relais dans cette version. |

## Tester à trois sur une machine

Depuis la racine du dépôt, avec Godot 4.8 installé :

```bash
bash tools/build/run_net_tests.sh
# Si Godot n'est pas détecté ou si le port par défaut est occupé :
bash tools/build/run_net_tests.sh --godot /chemin/vers/godot --port 17779
```

Le lanceur importe le projet, vérifie le solo, puis démarre un hôte et deux invités **dans trois processus headless distincts**. Le chemin Steam indisponible est vérifié quand l'extension est absente. La partie ENet couvre le mauvais code, le suivi, une interpellation ordinaire et une isolée, un tour de combat, la reprise de l'emplacement au round suivant, la défaite commune et l'arrêt de la session quand l'hôte part. Les quatre codes de sortie et le dossier des journaux sont affichés.

Pour tester manuellement le **salon**, importer puis ouvrir trois fois la scène principale (une commande de lancement dans trois terminaux) :

```bash
godot --headless --path game --import
godot --path game
```

1. Dans la première fenêtre, choisir **Co-op ENet / itch.io**, nommer l'hôte, conserver `127.0.0.1:7777`, créer le salon et copier l'adresse.
2. Dans chacune des deux autres fenêtres, sélectionner ENet, saisir un autre nom, coller l'adresse et rejoindre. Vérifier les trois emplacements, puis cliquer **Ready** dans chaque fenêtre et **Start game** chez l'hôte.
3. Quitter depuis un invité : son siège passe à l'IA. Sans fermer cette fenêtre, rejoindre avec la même adresse pour retrouver l'emplacement. Quitter depuis l'hôte : les invités sont déconnectés. Pour les scénarios de mouvement, combat et interpellation, utiliser le test headless : le salon ne fournit pas de commandes de gameplay.

## Export et distribution PC

Sur une machine avec Bash, `zip`, Godot 4.8 et ses **modèles d'export de la même version**, lancer :

```bash
bash tools/build/export_pc.sh --target all --version 0.1.0 --godot /chemin/vers/godot --out build
```

`--target linux` ou `--target windows` exporte seulement cette plateforme. Le script installe temporairement le [preset](../../tools/build/export_presets.cfg.template) sous `game/` (sans écraser un preset existant) et le retire à la sortie. Il appelle les exports headless **Linux/X11** et **Windows Desktop**, embarque le PCK et produit `exodia-0.1.0-linux-x86_64.zip` et `exodia-0.1.0-windows-x86_64.zip`. Si les modèles manquent, ouvrir **Editor → Manage Export Templates** dans Godot et installer la version indiquée par le script. Tester les exécutables produits sur les deux systèmes avant de publier.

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
