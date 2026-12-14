# Gameplay — Les Portes

Cette tranche est un RPG **2D** : deux cartes en tuiles vues de dessus, une cordée de trois envoyés et des écrans séparés pour le combat, les rencontres et les dialogues. Les glyphes et les textes servent de prototype ; la scène n'utilise ni le rendu ASCII ni le réseau des autres équipes.

## Lancer

Depuis la racine du dépôt, avec Godot 4.8 stable (`godot` ci-dessous ; sur la VM, `~/godot/Godot_v4.8-stable_linux.x86_64`) :

```sh
godot --path game res://gameplay/gates.tscn
godot --headless --path game --script res://systems/test_gameplay.gd
```

Sans scène explicite, `godot --path game` lance le salon réseau de la branche principale (après import du projet). Les données JSON doivent être incluses dans le filtre d'export Godot (`data/*.json`).

En solo, choisir ou modifier chacune des trois fiches, puis choisir le meneur, ou choisir « Charger le dernier feu » au menu. Flèches ou boutons pour marcher ; les deux autres prennent les anciennes tuiles de la cordée. Interagir près d'un glyphe avec les boutons à droite. On peut suivre la chaussée jusqu'au camp et au réfugié, explorer le sentier est, ou traverser le pont. Une fois au corps de garde, la table n'oblige personne à se greffer ; après la cuve, ouvrir le bilan.

## Architecture

| Fichier | Responsabilité |
|---|---|
| `systems/session.gd` | Réducteur des commandes de l'hôte, carte et cordée, inventaire et Humanisme, choix de l'interpellé, checkpoint et défaite commune. |
| `systems/gameplay_gateway.gd` | Interface à brancher au transport pour accepter les commandes d'un siège authentifié et produire les vues et événements par destinataire. |
| `systems/dice.gd` | d20, avantage/désavantage, critiques et dés de dégâts. Le générateur est privé à l'hôte ; la graine du constructeur est prévue pour les tests. |
| `systems/characters.gd` | Validation de la fiche, achat par points et calcul des valeurs dérivées. |
| `systems/combat.gd` | Initiative, rangs, portée, zones et désarmement, annonces et attaques ennemies, décor, mises à terre et jets contre la mort. |
| `systems/stories.gd` | Nœuds/options, gestes des témoins, pistes et indices, tours de la cuve. |
| `gameplay/gates.tscn`, `gates.gd` | Présentation 2D provisoire : affiche l'état et les signaux, n'applique pas les règles. |

### Contrat pour le réseau et le rendu

- Instancier `Session.new(true)` à l'hôte et `Session.new(false)` à chaque réplique. `snapshot()` et `catalog()` donnent des copies profondes ; uniquement des valeurs JSON, aucune référence de nœud. Les coordonnées sont des paires `[x, y]` et les acteurs des indices 0 à 2.
- L'hôte reçoit `dispatch(command, permitted_slot)`. Il passe le numéro de fiche authentifié, jamais fourni par le pair ; `-1` est réservé aux appels locaux de confiance (solo, administration de l'hôte). L'hôte seul doit autoriser l'ordre `start` après les validations du salon. `actor` désigne le meneur sur cet ordre, et le participant effectif dans les autres commandes. Une commande dont la révision est obsolète, dont le propriétaire ou le mode est incorrect, ou qui est illégale n'est pas appliquée. Aucune commande ne contient de dé, de dégâts ou d'effet choisi par un client.
- Exemple : `{"type":"move","actor":0,"revision":8,"option":"north"}`. Création : `create` avec objet `sheet` ; `start` choisit le meneur après les trois fiches. Carte : `move`, `interact` (identifiant d'événement et `method` facultative), `use`, `rank`. Combat : `combat` (option et cible). Dialogue/rencontre : `choose`, `gesture`, `read`. Cuve : `vat`. Défaite : seul le meneur peut demander `restore`.
- Sur acceptation : `event_emitted(event)` dans l'ordre des conséquences, puis `state_changed(snapshot)`. Tous portent la révision résultante. Répliquer les instantanés avec `apply_snapshot` et transmettre les événements de cette révision dans le même paquet fiable ; le rendu peut afficher les effets dans l'ordre avant de montrer le nouvel état. `roll` expose les faces, relances, dé retenu, bonus, total et DD ; `damage_roll` expose les dés de dégâts. Les événements sont nécessaires pour animer **tous** les jets d'une commande ; `last_roll` n'en contient que le dernier.
- Le flux d'autorité brut doit rester côté hôte. Pour le rendu par pair, utiliser `view_for(slot)` et limiter les événements portant `visible_to` à ces destinataires. En particulier, ne pas envoyer le Sommeil et les actions extérieures au héros plongé. Le prototype solo alterne ces interfaces devant la même personne.
- **Branchement au salon** ([contrat réseau](NETWORK.md)) : après la validation du salon et des trois fiches, l'hôte lance `start` localement. Pour remplacer le banc d'essai de `CoopSession`, envelopper la commande gameplay JSON dans un message de jeu, en conservant sa révision, puis appeler `GameplayGateway.apply_command(slot, command)` avec le siège authentifié (l'acteur peut être omis ; s'il est fourni, il doit correspondre). La passerelle refuse `start` à cette frontière. Pour chaque pair, envoyer `gateway.snapshot(slot)` comme charge utile de `state_snapshot` et passer chaque événement autoritaire par `gateway.event_view(event, slot)` ; ignorer les dictionnaires vides. Utiliser le siège `-1` pour une place en attente de reprise, et ne passer `see_all = true` que pour le solo local. Les vues ont le schéma gameplay (`party`, `leader`, `mode`, `context`), pas celui du banc d'essai ; le salon conserve ses propres sièges, délais et contrôleurs. Le câblage dans `game/net/` et la traduction des anciens messages factices ne sont pas effectués ici.
- Au Murmure de la cuve, les témoins reçoivent la cible et `isolated`, mais ni le texte lié à l'Ancrage, ni le menu privé, ni le jet. Les conséquences visibles (l'appel cesse ou la cible est charmée) restent communes. Le filtrage vaut aussi pour `last_roll` et `last_event`, même après la sortie du mode.
- Toute mort passe par `_defeat`. L'état `defeat` bloque toute continuation à deux. La restauration remet les positions, fiches et marqueurs au dernier camp, sans rembobiner la révision ni le générateur de dés. Avant la première visite, un point de retour initial au feu évite un état insoluble.
- Après une fuite réussie, un envoyé à 0 PV est stabilisé et reste dans la cordée (`party[slot].carried`), sans action ni déplacement autonome et sans jet contre la mort sur la carte. Si le meneur est à terre, l'envoyé qui a réussi la fuite prend la tête. Au feu de camp ou après une victoire, l'envoyé à terre se relève à 1 PV. De nouveaux dégâts interrompent la stabilisation et comptent comme un échec (deux sur un critique) ; à l'ouverture d'un combat le portage cesse et les jets reprennent au premier tour de l'envoyé.

## Ajouter du contenu

Les huit classes et dix-huit dons sont sélectionnables à la création. L’XP est commune : une première résolution de combat, de dialogue ou de rencontre et chaque fragment de lore rapportent de l’XP. `characters.json` fixe les seuils 1–10, les récompenses par défaut et les Voies. Sur la carte, `advance` accepte `option: "path"` au niveau 3, ou `"ability"` / `"feat"` pour un gain disponible aux niveaux 4 et 8 (`value` = identifiant). Les gains s’ajoutent au don de départ. Événements : `xp_gained` (source, id, amount, xp), `level_up` (actor, level, hp_gain), `advancement_chosen` (actor, level, choice, value).

`combat` accepte `option: "technique"` avec `id` (catalogue `characters.techniques`), `target` pour une cible alliée et `blood: true` pour la Saignée. Les rites dépensent un emplacement du rang correspondant ; les gadgets dépensent l’objet. `craft` (option = gadget) fabrique un gadget au feu après un repos long contre une ferraille, dans la limite du Bricolage. `interact` au feu accepte `method: "short_rest"` ou `"absolution"` (site du Confesseur, `target` = siège). `combat` accepte aussi `option: "recover"` avec l’état à retirer. Événements : `technique` (actor, id, target), `gadget_crafted` (actor, id), `short_rest` (actor), `status_changed` (actor, status, rounds ; actor −1 pour l’ennemi, 0 round à la fin). Les événements `terrain` et `damage_roll` restent utilisables pour les effets de terrain et de dés.

En combat, `combat` accepte les options `brawl` (Bagarreur) et `stabilize` (Secouriste, `target` = siège), et le champ booléen `power` sur `attack` (Maître des armes lourdes).

Le feu (interaction simple ou repos long) écrit `user://camp-save.json`, un objet JSON `{"version":1,"checkpoint":{…}}` remplacé après écriture du fichier temporaire. Seule la session d’autorité écrit, y compris lorsqu’un pair déclenche le feu. `load` (acteur 0, révision courante) est une commande locale du menu de création, refusée aux sièges réseau. Un fichier illisible ou de version inconnue laisse la session inchangée. Les dés et la révision réseau ne sont pas repris du disque. Le lobby réseau conserve sa propre interface.

Les cinq fichiers `data/*.json` sont des objets à clés stables en anglais. Les libellés sont en français. Le chargement attend des données locales de confiance ; il n'y a pas de langage de scripts dans le JSON.

- **Personnage** : `characters.json` contient les quatre classes de la tranche, cinq lignées, dix historiques, dix-sept compétences, six dons, l'équipement, les implants et les prêts-à-jouer. Partir d'une entrée de `presets` pour une fiche, adapter la maîtrise libre de l'Humain et remplacer les doublons de maîtrise. Le Lien est l'indice d'un autre membre de l'équipe.
- **Ennemi** : ajouter une clé à `enemies.json` avec `name`, `hp`, `ac`, `dex`, `rank`, `zones` (identifiant → `name`, `hp`, `aim`) et `attacks` (chacune : `id`, `name`, `zone`, `hit`, `die`, facultativement `dice`, `bonus`, `ranged`, `sight`, `telegraph`, `cooldown`). La zone-source détruite désactive l'attaque. `talk` liste les options à usage unique ; un succès peut retirer un tour, repousser ou mettre fin au combat. `loot` est un objet identifiant → quantité. Ajouter un événement avec `enemy` égal à la nouvelle clé dans `gates.json`. La Sentinelle dispose de déclencheurs propres (contact, esquive, combat sur le pont).
- **Rencontre** : ajouter une clé à `encounters.json`, avec `name`, `prompt`, `target`, `interpose_dc`, `tracks`, `verbs`, `clues`. Une piste fixe `name`, `length`, `outcome` ; un verbe fixe `id`, `label`, un `skill` + `dc` facultatif et les increments par piste dans `on_success` ou `on_failure`. Renseigner `fight_enemy` pour un combat, `trap_scene` pour une mort scénarisée ; `engage` et `engaged_only` lient les deux jets à un seul envoyé. Un événement de carte peut référencer la clé via `encounter`. La cuve utilise le même état d'interaction, avec une machine d'états dédiée et des seuils dans son entrée JSON.
- **Dialogue** : ajouter une clé à `dialogues.json` puis un événement `dialogue` portant cette référence. Une chaîne `target` (p. ex. `["class:confessor","highest_humanism","least_addressed","random"]`) filtre les candidats par rang de priorité. `start` désigne un nœud ; `nodes` indexe les nœuds par identifiant. Un nœud contient `text` et `options`. Une option contient `id`, `label`, éventuellement `skill`/`dc`, `cost`, `effects`/`failure`, `next`/`on_fail_next` ; sans nœud suivant, l'échange se termine. Effets déclaratifs : `humanism`, `witness_humanism`, `resolve`, `items`, `flag`, `text`. Conditions communes : `class_id`, `min_humanism`, `max_humanism`, `requires_flag`.
- **Carte** : `gates.json` donne les lignes `tiles`, les trois points `spawn` dans l'ordre de marche, puis les événements (`id,x,y,glyph,name,range`). `#` (mur) et `=` (vide) sont bloqués. Tous les événements génériques ajoutés via ces références sont déclenchés en interagissant à portée.

## Formation et références

- Les six reels ont été étudiés à partir de l'analyse et des deux planches du brief. Pour le gameplay : distinguer les glyphes de personnages et d'objets actionnables plutôt que de rendre tout le décor également net ; faire porter les indices de la Belle et de la cuve par pose, ombre et lumière. L'image du démon informe la silhouette, pas un modèle à reprendre.
- Consultation locale de la référence fournie par le créateur, en dehors du dépôt : pages d'événements de cartes, groupes de combat, ennemis et événements communs JSON. Une page peut commencer par un échange avec choix, appeler le combat séparé, puis traiter victoire, fuite et défaite avec des branches et des marqueurs qui modifient l'exploration. Les groupes de combat ont aussi leurs propres pages avec textes et choix. Dans Les Portes, les données d'événement désignent un mode et son contenu ; la résolution remet le groupe sur la carte ou restaure l'état du camp. Aucun contenu ni nom propre de cette référence n'est repris.
- [Chrono Ark](https://store.steampowered.com/app/1188930/Chrono_Ark/) : distinguer la phase d'exploration et une interface d'affrontement qui montre à qui appartient chaque décision d'équipe.
- [Path of Achra](https://store.steampowered.com/app/2128270/Path_of_Achra/) : séparer la lisibilité d'une carte austère du détail des règles de combinaison d'objets et de classes.
- [The Last Spell](https://store.steampowered.com/app/1105670/The_Last_Spell/) : téléguidage par annonces, lisibilité des menaces et importance de ce que le groupe décide avant l'impact ; la grille tactique de ce jeu n'est pas reprise.

## Périmètre du prototype

Après la résolution de la cuve, la sortie nord du corps de garde mène à la Ville haute. Ses points d’intérêt utilisent la commande existante `interact` : `destination` change de carte, `requires_flag` contrôle l’accès, et `fragment` enregistre un indice facultatif à l’examen. La première consigne passe par le dialogue ciblé ; le terminal Medusa puis l’affiche complètent les fragments Z1 sans identifier la voix actuelle. Le Péager accepte la conformité, l’autorisation, la panne suivie d’un forçage ou le combat ; la conformité ouvre la porte au prix d’une greffe, sans mort.

Le seuil après le Péager descend vers les **Jardins des cuves (Z2)** : le registre révèle `LORE_Z2_TRM_01`, le Dormeur réveillé peut être écouté puis rassuré pour `LORE_Z2_PNJ_01`, et la vision mène à `LORE_Z2_VIS_01`. Le bras de service et le dormeur creux ouvrent deux combats séparés. Deux événements `vat` référencent `garden_vat` dans `encounters.json` (hérite des paramètres de la cuve de Z0). Le héros appelé répond avec `vat` (`enter` / `back_away`) ; ensuite les témoins gardent leurs actions existantes et l’éveil apparaît à la bascule. Le bilan ne prolonge pas le passage vers Z3.

Événements Z2 pour le rendu et l’audio : `vat_entered` (actor, id du site, forced), puis `vat_phase` (actor, phase) ; `vat_vision` (actor, id, beat = kingdom → silhouettes → monster, text) est privé au plongé ; `vat_drained` (actor, id, hp, humanism) est réservé aux témoins. `vat_exited` (actor, id, method, text) est public ; une aspiration sans secours émet aussi `vat_fed` (actor, id). Respecter `visible_to` : ne pas diffuser les visions au groupe.

Le rendu texte/glyphes, le solo et les commandes sont livrés ; la synchronisation Steam/itch, le son, l'éclairage d'ambiance, les sprites et la recette à trois machines ne font pas partie de cette branche. Les témoins solo se jouent à la main. Les combats et le décor ont les trajectoires principales de la tranche (zones, dialogue, chute sur le pont, feu/huile/eau, évitement), mais pas le catalogue exhaustif de capacités, altérations, interactions de surfaces et blessures du document de design. La Satiété est liée aux pas, pas au temps réel ; il n'y a pas de simulation hors session. L'Emprise complète reste hors tranche.

## Questions ouvertes

- Conserver la Belle égarée sur le chemin facultatif ? Faut-il un avertissement de contenu au lancement de la démo ?
- Conserver la perte d'un bras dès le premier combat ? Le Mécaniste ou l'Occultiste dans les quatre classes de démonstration ?
- Le démon doit-il rester une voix, et la cuve proposer une vision liée à chaque Ancrage plutôt qu'une vision commune du passé ?
- Jusqu'où permettre l'agression du réfugié au-delà des options actuelles ? Confirmer la durée cible de 20–30 minutes après le test à trois.
- Ville haute : château continu ou ville autour (STORYBOARD S-6) ? Les fragments clés restent facultatifs ; confirmer s’ils doivent le rester et si les témoins peuvent lire le fragment adressé (DISCOVERY D1/D6).
- Confirmer les textes définitifs des fragments et la traduction dès la première version (DISCOVERY D5), ainsi que le périmètre de lecture propre au Lecteur des Anciens (CHARACTER_SYSTEM).
- Le Péager peut finir en combat comme dans SPECIAL_ENCOUNTERS ; confirmer si certaines rencontres doivent rester impossibles à tuer et si le coût d’Humanisme des mises à mort doit être étendu.
- Confirmer les récompenses d’XP (provisoires), les capacités de Voie des niveaux 6 et 10 et le catalogue des rites de rang 3, qui ne sont pas détaillés dans CHARACTER_SYSTEM. Le choix de Voie est enregistré, mais toutes ses capacités ne sont pas implémentées. La préparation des liturgies et le nombre de rites connus, les réactions hors tour et les surfaces détaillées restent incomplets.
- Z2 : confirmer le coût du recul forcé et ce que gagne le Démon lorsque personne ne porte secours (pour l’instant, un marqueur `garden_vat_fed`, sans effet ultérieur).
