# Co-op à 3 et version solo

> Rôle : Game design. Phrase du brief à respecter : le jeu se joue à 3, « les deux autres suivent le group leader mais interviennent car certains monstres ou personnages interagissent avec un personnage en particulier et les autres regardent leurs choix et leurs décisions ». Jouable en solo, avec une équipe de 3 à personnaliser.
> Cadre technique fixé par le chef d'équipe : un hôte et 2 invités, Steam (lobbies, invitations) ou code de salon.

## 1. Vocabulaire

| Terme | Sens | Identifiant |
|-------|------|-------------|
| Meneur | le « group leader » : le personnage qui dirige la marche | `leader` |
| Suiveurs | les deux autres personnages | `followers` |
| Cordée | la zone autour du meneur dans laquelle les suiveurs doivent rester | `tether` |
| Interpellation | moment où un PNJ ou un monstre s'adresse à **un** personnage précis | `callout` |
| Interpellé | le personnage visé | `target` |
| Témoins | les deux autres, qui regardent | `witnesses` |

## 2. Exploration : le meneur et la cordée

### 2.1 Ce que fait le meneur

- Il se déplace librement. Lui seul peut : changer de zone (porte, escalier, sortie), lancer un repos, ouvrir un dialogue avec un PNJ **non ciblé**, engager un affrontement avec un ennemi visible sur la carte, valider une décision d'équipe.
- La carte est en tuiles vues de dessus (`COMBAT_AND_INTERACTIONS.md`, section 1). La caméra de chaque joueur reste centrée sur son propre personnage ; les affrontements, les dialogues et les rencontres spéciales s'ouvrent sur le même écran pour les trois.

### 2.2 Ce que font les suiveurs

- **Suivi automatique** activé par défaut : le personnage marche derrière le meneur en file (1 case d'écart), sans aucune saisie. Toute saisie de déplacement le coupe ; une touche le réactive.
- **Cordée** : rayon de **8 cases** autour du meneur. Dans ce rayon, un suiveur est libre : fouiller, examiner, ramasser, crocheter, se cacher, parler à un PNJ qui s'adresse à lui.
- À la limite de la cordée, le personnage est freiné (bord de l'écran assombri) et ne peut pas aller plus loin. S'il se retrouve à plus de 12 cases (chute, porte fermée), il est ramené au meneur après 5 secondes, sauf en combat.
- Un suiveur peut **pointer** (un glyphe apparaît dans le monde pour tous, 5 secondes) et **demander l'arrêt** (icône à côté du nom du meneur).
- Changement de zone : le meneur lance la transition ; elle se fait quand les deux suiveurs sont dans la cordée. Un compte à rebours de 5 secondes laisse le temps de refuser (un refus annule).

### 2.3 Changer de meneur

- « Passer le flambeau » : le meneur le propose à un suiveur, qui accepte. Hors combat et hors dialogue seulement.
- Un suiveur peut le demander ; le meneur a 15 secondes pour répondre, sans réponse la demande est acceptée.
- Automatique si le meneur est À terre, Possédé ou déconnecté : le suiveur suivant dans l'ordre des joueurs devient meneur.
- Le personnage avec la Séquelle Mutisme ne peut pas ouvrir de dialogue ; un suiveur le fait à sa place.

### 2.4 Décisions d'équipe

Repos long, départ d'une zone sans retour, sacrifice d'un objet commun, pose d'un implant qui ferait d'un personnage une Coquille : vote à 3, majorité simple, 20 secondes, la voix du meneur tranche les égalités.

## 3. Interpellations : quand le monde s'adresse à un seul

C'est le cœur du co-op. Une interpellation retire la parole au meneur et la donne à un personnage choisi par le jeu.

### 3.1 Qui est visé

Chaque interpellation définit une règle de ciblage, évaluée dans l'ordre jusqu'à trouver un personnage. Règles disponibles :

| Règle | Exemple d'usage |
|-------|-----------------|
| `lineage:<id>`, `class:<id>`, `background:<id>` | Un spectre ne parle qu'à l'Elfe ; un blessé appelle le Chirurgien |
| `lowest_humanism` / `highest_humanism` | Le démon choisit le plus fragile ; un enfant va vers le plus humain |
| `most_chrome` / `has_implant:<id>` | Une machine reconnaît l'un des siens |
| `has_item:<id>` / `has_anchor:<id>` | Un PNJ reconnaît un objet |
| `highest:<ability ou skill>` / `lowest:<...>` | Un monstre vise le plus faible |
| `did:<event>` | Celui qui a porté le coup de grâce, celui qui a ouvert le coffre, celui qui a plongé dans la cuve |
| `has_sequela:<id>`, `bond_of:<character>` | Scènes personnelles |
| `not_leader` | Force un suiveur |
| `random` | Dernier recours, tirage avec la graine de partie |

Règle d'équité : à égalité, le jeu préfère le personnage **interpellé le moins souvent** depuis le début de la partie (`callout_count`). Objectif de contenu : sur une heure de jeu, chaque joueur doit être interpellé au moins 2 fois, et au moins 40 % des interpellations doivent viser un suiveur.

### 3.2 Déroulé

1. **Appel** (1,5 seconde) : le jeu se fige pour tout le monde, la caméra des trois joueurs se tourne vers l'interpellé, son glyphe signature s'affiche avec la ligne du PNJ.
2. **Choix** : seul l'interpellé choisit. Les témoins voient **les mêmes options**, la position du curseur de l'interpellé en direct, et le dé lancé.
3. **Délai** : 45 secondes par choix. À 10 secondes de la fin, un compteur apparaît. À zéro : l'option marquée `default` est prise (toujours la plus prudente).
4. **Conséquence** : affichée à tous, appliquée à l'équipe ou au seul interpellé selon l'option.

### 3.3 Ce que les témoins peuvent faire

Les témoins regardent, mais ne sont pas passifs. Ils ont trois gestes, et seulement ceux-là :

| Geste | Coût | Effet |
|-------|------|-------|
| **Avis** | gratuit, illimité | Pose son glyphe signature à côté d'une option. Visible de tous. N'engage à rien |
| **Souffle** | 1 par témoin et par dialogue | Avant un jet de l'interpellé : +1d4 au jet (1d6 avec le don Beau parleur). Impossible si l'interpellé a la Séquelle Paranoïa |
| **S'interposer** | 1 par personnage et par repos long | Le témoin coupe la scène. Jet d'Athlétisme, d'Intimidation ou de Persuasion (au choix) contre le DD d'interposition de la scène (12 à 18). Réussite : il devient l'interpellé pour le reste de la scène et subit les conséquences à la place. Échec : le PNJ devient hostile ou la conséquence en cours est aggravée (indiqué dans la scène) |

Les scènes marquées `no_interrupt` interdisent S'interposer (visions, cuves, Murmures).

### 3.4 Interpellations isolées (secrets)

Certaines interpellations portent l'étiquette `isolated` : Murmures du démon, visions de cuve, souvenirs.

- L'interpellé voit le texte et les options en clair.
- Les témoins voient le personnage parler seul : le texte est remplacé par des glyphes brouillés, les options sont masquées, et seule la **durée** de l'échange est visible. Ils voient ensuite ses effets visibles (objet apparu, palier d'Humanisme qui change, porte qui s'ouvre).
- L'interpellé peut recevoir un **Pacte** : un objectif caché avec récompense personnelle (par exemple : « Laisse la porte ouverte derrière vous »). Le journal de l'interpellé le garde ; il est libre de le dire ou non aux autres en vocal.
- Un Pacte ne demande jamais d'attaquer directement un allié (voir Questions ouvertes).

### 3.5 Interpellations en combat

- Certaines attaques visent un personnage selon les mêmes règles de ciblage (`lowest_humanism`, `most_chrome`...), ce que l'ennemi dit à voix haute avant de frapper.
- L'action Parler d'un personnage ouvre un échange où il est l'interpellé ; les témoins peuvent Souffler mais pas S'interposer.
- Quand un personnage joueur tombe sous Emprise, les deux autres reçoivent l'option Rappel (`HUMANISME.md`).

## 4. Combat à 3

- Chaque joueur contrôle son personnage. Les alliés consécutifs dans l'initiative jouent en même temps.
- Délai de tour : 60 secondes par joueur (réglable par l'hôte : 30, 60, 90, illimité). À la fin : action Esquiver automatique.
- Un joueur dont le personnage est À terre regarde ; il lance lui-même ses jets contre la mort (un clic, dé à l'écran). Les deux autres voient ses jets et le nombre d'échecs : le relever devient la priorité de l'équipe, puisque sa mort serait la défaite des trois.
- Rencontres spéciales : mêmes règles d'écran, avec l'engagé et ses témoins (`SPECIAL_ENCOUNTERS.md`, section 2.3).
- Les actions d'un joueur sont validées par l'hôte dans l'ordre de réception ; deux actions incompatibles (même objet ramassé) : la première gagne, la seconde est annulée et remboursée.

## 5. Butin, inventaire, échanges

- Inventaires séparés. Le butin n'est **pas** dupliqué par joueur : ce qui est ramassé l'est pour un seul. Tout le monde voit qui ramasse quoi dans le journal.
- Bourse commune pour les écus.
- Échange libre entre personnages à 1 case, hors combat ; en combat, donner un objet coûte une action bonus.
- Les rations et les objets de soin sont volontairement trop peu nombreux pour trois : le partage est une décision de jeu.

## 6. Les trois restent en vie

Règle du créateur : « si un des heros meurent les deux autres perdent aussi. il faut que les 3 restent toujours en vie ».

- Dès qu'un personnage meurt ou est Perdu (Coquille), la partie s'arrête pour les trois : scène de mort montrée sur les trois écrans, écran de défaite commun, retour à la **dernière sauvegarde de feu de camp**.
- Il n'y a **pas de spectateur**, pas de personnage de remplacement, pas de partie à deux. Personne n'attend sur le banc : tout le monde recommence ensemble.
- L'écran de défaite indique à tous qui est mort, de quoi, et le dernier jet décisif (dé, bonus, DD). Il ne désigne pas de coupable, mais il montre les choix : la leçon doit être partagée.
- Conséquence de design : chaque mort possible (piège, faim, infection, Emprise, rencontre spéciale) doit laisser au moins un tour ou un geste aux deux autres pour l'empêcher (S'interposer, Aider, Rappel, Retenue). Même la Belle égarée laisse un round aux témoins entre les deux jets de Séduction (`SPECIAL_ENCOUNTERS.md`, section 2.4).

## 7. Connexions

| Situation | Règle |
|-----------|-------|
| Création de partie | L'hôte crée un salon : invitation Steam ou code de salon à 6 caractères. 3 places |
| Moins de 3 joueurs | Les personnages manquants sont créés par l'hôte et pilotés comme en solo (section 8). À 2 joueurs : l'hôte crée et pilote le troisième |
| Déconnexion d'un invité | Son personnage passe en suivi automatique et en IA de combat (section 8.2). Les interpellations qui le visent sont re-ciblées sur la règle suivante ; s'il n'y en a pas, l'hôte choisit pour lui |
| Retour | À tout moment hors combat ; en combat, au début du round suivant. Il reprend son personnage |
| Déconnexion de l'hôte | La session s'arrête pour tous ; reprise à la dernière sauvegarde de feu de camp |
| Arrivée en cours de partie | Un nouveau joueur prend un personnage piloté par l'IA. Il n'y a jamais de création de personnage en cours de partie : l'équipe reste la même du début à la fin |
| Sauvegarde | Chez l'hôte. Elle contient les trois personnages. Les invités n'emportent pas leur personnage dans une autre partie |

## 8. Version solo

### 8.1 Exploration

- Le joueur crée 3 personnages (`CHARACTER_SYSTEM.md`, section 12) et contrôle le meneur. Les deux autres sont en suivi automatique.
- Une touche fait passer le contrôle au personnage suivant (il devient le meneur). Un mode « séparer » permet de poser un personnage quelque part (levier, guet) : il y reste jusqu'au rappel, dans la limite de la cordée de 8 cases.
- Le jeu peut être mis en pause à tout moment en solo (pas en co-op).

### 8.2 Combat

- Le joueur joue les trois personnages, chacun à son initiative.
- Option « compagnons autonomes » (désactivée par défaut) : les deux suiveurs sont joués par une IA simple : attaquer la cible du meneur, soigner un allié sous 30 % de PV si possible, ne jamais utiliser de consommable rare ni de capacité à usage limité sans ordre. C'est aussi l'IA qui prend le relais d'un joueur déconnecté.

### 8.3 Interpellations en solo

- Même règle de ciblage : le PNJ choisit un des trois personnages. Le joueur **incarne alors ce personnage**, même si ce n'est pas le meneur. La fiche utilisée pour les jets est celle de l'interpellé : on ne peut pas faire parler « le meilleur en Charisme » à sa place.
- Les deux autres deviennent des témoins pilotés par leur **Tempérament** :
  - **Réplique** : une ligne courte commente le choix (6 tempéraments, 3 lignes par type de choix : cruel, humain, prudent, cupide, Murmure).
  - **Souffle automatique** : un témoin donne son Souffle si l'option choisie correspond à son tempérament ou si l'interpellé est son Lien.
  - **S'interposer** : le joueur peut le déclencher lui-même pour un témoin (même coût, même jet).
- Conséquence relationnelle : un choix à l'opposé du tempérament d'un témoin lui fait perdre 1 Humanisme (2 si le choix est un `[Murmure]`) ; un choix accordé lui en rend 1. Maximum 3 points dans chaque sens par repos long.
- Interpellations isolées : le joueur voit tout. Il n'y a pas de secret en solo, mais les Pactes existent toujours, avec la réaction des compagnons ci-dessus quand le Pacte est accompli.

## 9. Ce que les développeurs doivent prévoir

Modèle : hôte autoritaire. Les invités envoient des demandes ; l'hôte valide, applique et diffuse.

| Demande d'un invité vers l'hôte | Contenu |
|---------------------------------|---------|
| `request_move` | chemin de cases |
| `request_action` | action, cible, zone visée |
| `request_interact` | objet, verbe |
| `request_pass_leader` / `request_leader` | personnage |
| `vote` | décision, choix |
| `callout_hover` | option survolée (10 envois par seconde maximum) |
| `callout_choose` | option |
| `callout_advice` | option |
| `callout_whisper_bonus` | (Souffle) |
| `callout_interpose` | compétence choisie |
| `ping` | position |

| Diffusion de l'hôte vers tous | Contenu |
|-------------------------------|---------|
| `state_snapshot` | positions, PV, états, surfaces, alerte (à l'entrée en zone et à la reconnexion) |
| `leader_changed` | personnage |
| `callout_started` | scène, interpellé, `isolated` oui ou non |
| `callout_node` | texte et options (aux seuls ayants droit si `isolated`) |
| `dice_rolled` | jet, bonus détaillés, DD, résultat (les dés sont tirés par l'hôte) |
| `callout_ended` | conséquences visibles |
| `turn_started`, `action_resolved`, `combat_ended` | combat |

Tous les tirages aléatoires se font chez l'hôte. Un invité ne reçoit jamais le texte d'une interpellation isolée qui ne le vise pas.

## Questions ouvertes

1. Les suiveurs doivent-ils être **strictement attachés** au meneur (aucun déplacement libre), ou la cordée de 8 cases proposée ici convient-elle ? Le brief dit qu'ils « suivent » le meneur ; la cordée garde cela tout en laissant chacun fouiller.
2. Les Pactes secrets peuvent-ils aller jusqu'à la trahison (nuire à un allié) ? Proposition actuelle : non, jamais d'attaque directe.
3. Avec la défaite commune, les feux de camp doivent être assez proches pour qu'une mort ne coûte pas une soirée. Proposition : un feu de camp toutes les 15 à 20 minutes de jeu, et jamais plus de 5 minutes avant une rencontre spéciale mortelle. Le créateur veut-il en plus une sauvegarde automatique à l'entrée de chaque zone ?
4. Les invités peuvent-ils garder leur personnage d'une partie à l'autre (progression personnelle), ou tout reste dans la sauvegarde de l'hôte ?
5. Faut-il un tchat vocal intégré, ou compte-t-on sur Steam et Discord ?
6. Le délai de 45 secondes par choix d'interpellation convient-il, ou faut-il le laisser illimité par défaut ?
