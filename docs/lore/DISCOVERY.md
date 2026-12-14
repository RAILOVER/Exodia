# Découverte du lore par fragments

> Comment les joueurs apprennent l'histoire du royaume, dans quel ordre, et par quels supports.
> Le contenu de l'histoire est dans [LORE_BIBLE.md](LORE_BIBLE.md). Les scènes sont dans [STORYBOARD.md](STORYBOARD.md).
> **[BRIEF]** : "le lore du royaume devra être découvert au fur et à mesure par les joueurs, un peu comme le lore de Fear & Hunger qu'on découvre petit à petit."

## 1. Ce que montrent les fichiers de Fear & Hunger

Étude faite sur les fichiers du jeu (`www/data/*.json`), en consultation seule : je n'en retiens que des chiffres et des principes de structure. Aucun texte, nom ou contenu n'est repris ici. Les chiffres viennent d'un comptage par script des commandes d'événements.

| Constat dans les fichiers | Chiffre mesuré | Ce qu'on en retient |
|---|---|---|
| Le texte est dans les lieux, pas dans des cinématiques | Environ 512 000 mots dans les événements de cartes, contre 66 000 dans les événements communs et 57 000 dans les combats | L'histoire s'apprend en fouillant et en parlant sur place |
| Les répliques sont très courtes | Environ 59 000 boîtes de texte, médiane 7 mots, 90 % sous 16 mots, maximum 43 | Phrases sèches. Jamais de tirade |
| Peu de textes longs | 35 objets "à lire" seulement, de 77 à 851 mots, médiane 176 ; environ 8 000 mots au total | Un journal est un événement rare, pas un tapis de texte |
| Les descriptions d'objets sont minuscules | 204 objets, 12 mots de description en moyenne | Une ligne suffit pour poser un indice |
| Une partie des livres est tirée au sort | Des tirages "livre courant" (16 entrées) et "livre rare" (5 entrées), plus des variantes pour une autre époque ; d'autres livres sont posés à des endroits fixes (1 à 10 cartes chacun) | Deux circuits : les pièces obligatoires sont fixes, le reste est aléatoire, donc chaque partie donne un puzzle incomplet et différent |
| Les lieux existent en plusieurs variantes | 16 groupes de cartes en versions A/B/C tirées au sort ; environ 4 900 tirages aléatoires dans les cartes | Deux groupes de joueurs ne racontent pas la même descente : ils comparent |
| Le jeu réagit à qui est dans le groupe | Environ 6 300 conditions "tel personnage est dans le groupe" dans les cartes | Un même lieu ne dit pas la même chose selon qui le regarde |
| Tout est mémorisé | 3 443 interrupteurs, 402 variables ; environ 51 000 tests d'interrupteurs dans les cartes | Les PNJ et les lieux changent selon ce que le groupe a déjà vu, pris ou tué |
| Les ennemis parlent | 182 groupes d'ennemis sur 220 contiennent du texte, 167 proposent des choix de dialogue en plein combat | Le combat est aussi une source de lore |
| On interroge ses compagnons | Un système de questions classées en personnes, lieux et termes, avec réponses différentes selon le compagnon | Le lore passe par des points de vue, pas par un narrateur |
| Les compagnons craquent et il faut leur répondre | Un événement dédié de dialogues de peur avec des choix (rassurer, secouer, abandonner) | La folie est une scène jouée entre personnages |
| Un même lieu existe dans le passé et dans le présent | Une quinzaine de cartes doublées dans une version "ancienne" | Voir l'avant donne son sens à l'après |
| Des cartes de rêve liées à chaque personnage | 4 cartes de rêve, pour 4 personnages jouables | Le passé du personnage joué fait partie de la découverte |
| Plusieurs fins | 6 interrupteurs de fin distincts | La compréhension du lore change la fin atteinte |
| Texte d'ouverture court | Une centaine de lignes de texte défilant sur tout le jeu | Presque rien n'est expliqué au départ |

## 2. Nos principes

1. **Rien n'est raconté, tout est trouvé.** Pas de narrateur, pas de cinématique d'exposition. La seule scène "donnée" entière est l'étreinte, et elle se mérite.
2. **Trois couches.** Le joueur pressé comprend la surface ; le curieux comprend l'histoire ; le groupe qui recoupe comprend la vérité.
   - Surface : "une IA dirigeait ce royaume, un démon l'a remplacée".
   - Histoire : le père, la fille, l'anniversaire, la clé.
   - Vérité : qui ment, ce que le Démon ne peut pas faire, ce qu'est vraiment l'Humanisme.
3. **Des sources qui se contredisent.** Chaque fait important existe en trois versions : celle de Medusa (journaux système, froids, exacts, incomplets), celle des bas-fonds (témoignages, vrais mais haineux), celle du Démon (visions, belles et arrangées). La vérité se trouve en recoupant.
4. **Format court.** Réplique : 7 mots en moyenne, 16 au plus. Description d'objet : une ligne. Journal : 80 à 300 mots, jamais plus de deux par zone sur le chemin obligatoire.
5. **Fixe et aléatoire.** Les fragments "clés" (section 5) sont posés à un endroit fixe du chemin principal. Les fragments "écho" sont tirés au sort dans des meubles, cadavres et terminaux.
6. **Le lore choisit son témoin.** En co-op, certains fragments ne s'adressent qu'à un seul personnage ; les deux autres regardent **[BRIEF]** ("certains monstres ou personnages interagissent avec un personnage en particulier et les autres regardent leurs choix et leurs décisions").
7. **L'Humanisme change ce qu'on apprend.** Un personnage à l'Humanisme bas voit et entend des choses que les autres ne perçoivent pas : certaines sont des vérités, d'autres des mensonges du Démon. Il doit les raconter aux autres joueurs, qui ne peuvent pas vérifier.

## 3. Les supports

| Support | Code | Ce qu'il porte | Fiabilité | Exemple (texte original du projet) |
|---|---|---|---|---|
| Objets | OBJ | Une ligne de description. Preuves matérielles | Forte | "Bougie d'anniversaire. Jamais allumée." |
| Journaux et lettres | JRN | Voix d'une personne, 80 à 300 mots | Sincère mais partielle | Journal du Scientifique, carnet de la Fille, rapport d'un envoyé précédent |
| Terminaux de Medusa | TRM | Consignes, horaires, registres | Exacte, sans émotion, trouée | "Consigne 19 h 02 : rester au poste. Motif : rendement." |
| PNJ | PNJ | Témoignages, rumeurs, mensonges | Variable | Un Fidèle, une vieille des bas-fonds, un Refait |
| Lieux | LIE | Ce que le décor montre sans texte | Forte | Une table mise pour deux, un seul couvert utilisé |
| Visions | VIS | Cuves, Humanisme bas, contact du Démon | Mise en scène par le Démon | Le royaume d'avant ; l'anniversaire tel que le Démon le raconte |
| Ennemis | ENN | Phrases en combat, apparence | Forte | Un pantin répète la dernière consigne reçue |
| Annonces | ANN | Voix de Medusa dans les haut-parleurs | Détournée par le Démon | Annonces d'horaires pour une ville morte |
| Compagnons | CMP | Ce que les envoyés savent ou croient | Rumeurs de l'autre royaume | Questions classées : personnes, lieux, termes |

## 4. Ordre de découverte

Le joueur remonte le temps : il voit d'abord les conséquences (an 50), puis les 50 ans, puis la nuit de l'an 0, et seulement à la fin son instant précis. Les zones sont celles de [STORYBOARD.md](STORYBOARD.md).

| Étape | Zone | Ce que le groupe doit avoir compris en sortant | Ce qui reste caché |
|---|---|---|---|
| 1 | Z0 Portes du château | Le royaume est mort depuis longtemps. D'autres sont venus avant et ne sont pas ressortis. Une voix parle encore | Qui parle |
| 2 | Z1 Ville haute | Une IA nommée Medusa dictait tout. Les habitants obéissent encore. Il y a un "en haut" et un "en bas" qui se haïssent | Que la voix n'est plus Medusa |
| 3 | Z2 Jardins des cuves | Le royaume florissait et se donnait du plaisir. Quelque chose se nourrit maintenant des dormeurs. Mot "Humanisme" entendu pour la première fois | Ce qu'est le Démon |
| 4 | Z3 Le passage | Une femme a été agressée ici, il y a cinquante ans, un soir d'anniversaire. Le haut royaume en a fait un prétexte de guerre | Qui elle était, qui était son père |
| 5 | Z4 Bas-fonds | La version d'en bas : Medusa retenait un père. Le Démon ne peut pas prendre ceux qui restent humains. Le transhumanisme a un prix | Ce que le père a fait ensuite |
| 6 | Z5 Maison du Scientifique | La Fille comme personne. L'anniversaire oublié. Une cachette vide, de la taille d'une clé | Ce que contenait la clé |
| 7 | Z6 Laboratoire | Le Scientifique voulait recréer la vie, par paresse. Ses essais. Le nom "Exodia" | Ce qui s'est passé au coeur |
| 8 | Z7 Coeur de Medusa | L'étreinte, vue de dos. Le Démon est né du voeu d'un père. Il a d'abord eu le visage de la Fille | - |

Règle : chaque zone donne une réponse et pose une question plus grave.

## 5. Catalogue des fragments clés

Fragments posés à endroit fixe. Identifiants à utiliser par le game design et le dev (`LORE_<zone>_<support>_<numéro>`). Les textes définitifs seront écrits zone par zone.

| ID | Zone | Support | Contenu | Révèle |
|---|---|---|---|---|
| LORE_Z0_LIE_01 | Z0 | Lieu | Portes barrées de l'intérieur ; restes d'un campement d'envoyés | D'autres sont venus |
| LORE_Z0_JRN_01 | Z0 | Journal | Dernière page d'un envoyé précédent : il entend la voix de quelqu'un qu'il a perdu | Le Démon prend la voix des disparus (sans le dire) |
| LORE_Z0_ANN_01 | Z0 | Annonce | "Bienvenue. Présentez-vous au contrôle." dans une cour vide | Quelque chose fonctionne encore |
| LORE_Z1_TRM_01 | Z1 | Terminal | Emploi du temps d'un citoyen, minute par minute | Medusa dictait tout |
| LORE_Z1_PNJ_01 | Z1 | PNJ | Un Fidèle attend sa prochaine consigne depuis des années | L'obéissance a survécu au royaume |
| LORE_Z1_OBJ_01 | Z1 | Objet | Affiche du haut royaume contre "les bêtes d'en bas", avec une silhouette de femme | La propagande née de l'agression |
| LORE_Z2_VIS_01 | Z2 | Vision | Cuve : le royaume florissant, puis le plaisir, puis le monstre | Les cuves, le Démon se nourrit |
| LORE_Z2_TRM_01 | Z2 | Terminal | Registre des cuves : durées de séjour qui passent d'heures à décennies | Les dormeurs ne sortent plus |
| LORE_Z2_PNJ_01 | Z2 | PNJ | Un dormeur réveillé supplie qu'on le replonge | Le plaisir comme emprise |
| LORE_Z3_LIE_01 | Z3 | Lieu | Le passage : lampe brisée, plaque commémorative martelée | Quelque chose de grave a eu lieu ici |
| LORE_Z3_OBJ_01 | Z3 | Objet | Un paquet cadeau écrasé, ruban intact | Elle portait quelque chose à quelqu'un |
| LORE_Z3_TRM_01 | Z3 | Terminal | Rapport de Medusa : heure, lieu, constat médical en termes froids | L'agression, sans ambiguïté |
| LORE_Z4_PNJ_01 | Z4 | PNJ | Une vieille des bas-fonds : elle a entendu, elle n'est pas sortie | Témoin ; honte des bas-fonds |
| LORE_Z4_PNJ_02 | Z4 | PNJ | Le Bandit, très vieux (si Q6 validée) | Aveu sans excuse |
| LORE_Z4_JRN_01 | Z4 | Journal | Tract des bas-fonds : "Elle a retenu le père" | Medusa a donné l'ordre |
| LORE_Z4_ENN_01 | Z4 | Ennemi | Un Refait complet : le Démon parle par lui | Machine complète = emprise |
| LORE_Z5_LIE_01 | Z5 | Lieu | Table d'anniversaire mise pour deux | L'attente |
| LORE_Z5_JRN_01 | Z5 | Journal | Carnet de la Fille, dernière entrée : "Je vais le chercher." | Elle est partie d'elle-même, par amour |
| LORE_Z5_OBJ_01 | Z5 | Objet | Cachette forcée, vide, empreinte d'un petit objet | La clé |
| LORE_Z6_JRN_01 | Z6 | Journal | Notes du Scientifique : recréer la vie "pour qu'elle travaille à ma place" | Sa paresse |
| LORE_Z6_TRM_01 | Z6 | Terminal | Consigne de Medusa du soir de l'anniversaire, puis son accusé de lecture | Il a obéi |
| LORE_Z6_JRN_02 | Z6 | Journal | Dernière note, écrite après : un seul mot souligné, "Exodia" | Le nom |
| LORE_Z7_VIS_01 | Z7 | Vision | L'implantation de la clé et la prière du père | "Quoi qu'il en coûte" |
| LORE_Z7_VIS_02 | Z7 | Vision | L'étreinte | La naissance du Démon |

## 6. Rendre l'agression explicite sans la montrer

Exigence du créateur : "l'agression de la fille est hors champ mais on doit EXPLICITEMENT le comprendre". Cadre : jamais montrée, jamais jouée, la Fille est adulte.

Moyens, du plus discret au plus net. Le mot exact doit être lisible au moins une fois sur le chemin obligatoire.

| Niveau | Fragment | Ce que le joueur lit ou voit |
|---|---|---|
| 1. Trace | LORE_Z3_LIE_01, LORE_Z3_OBJ_01 | Le lieu, le cadeau écrasé |
| 2. Constat | LORE_Z3_TRM_01 | Le rapport de Medusa : victime, heure, lieu, nature de l'agression nommée par le mot "viol", agresseur "non enregistré, origine bas-fonds" |
| 3. Témoin | LORE_Z4_PNJ_01 | Une voisine dit ce qu'elle a entendu et pourquoi elle n'a pas ouvert |
| 4. Aveu | LORE_Z4_PNJ_02 | Le coupable le dit lui-même |
| 5. Détournement | LORE_Z1_OBJ_01, visions | Le Démon et la propagande s'en servent : le joueur comprend que le crime a été exploité |

Interdits : aucune vision qui rejoue la scène, même par le Démon ; aucune mécanique de jeu liée ; aucun ennemi qui la mime. Si le Démon l'évoque, c'est par la parole seulement.

## 7. Fragments personnels et co-op

- **Fragment adressé.** Un PNJ, un ennemi ou une vision s'adresse à un seul personnage, choisi selon sa classe, son origine, son niveau d'Humanisme ou ses greffes. Lui seul répond ; les autres voient ses choix. Exemple : le Démon prend la voix d'un proche perdu de ce personnage ; un Refait reconnaît les greffes d'un autre.
- **Fragment partagé inégalement.** Un personnage à l'Humanisme bas lit un texte différent sur le même objet. Les joueurs doivent se le dire à voix haute.
- **Fragment à trois clés.** Certaines vérités demandent trois morceaux trouvés par trois personnages différents (par exemple un terminal qui ne répond qu'à un personnage greffé, un témoin qui ne parle qu'à un non-greffé).
- **En solo.** Le joueur dirige ses trois personnages ; les fragments adressés choisissent un des trois, et les deux autres réagissent par une réplique courte.
- **Questions aux compagnons.** À tout moment hors combat, on peut interroger un compagnon sur une personne, un lieu ou un terme déjà rencontré. Sa réponse dépend de son origine et de son Humanisme.

## 8. Fragments écho (aléatoires)

Tirés au sort dans les contenants. Ils ne sont jamais nécessaires, ils épaississent.

| Réserve | Contenu | Où |
|---|---|---|
| Courante | Consignes de Medusa, listes, mots d'habitants, graffitis | Partout |
| Rare | Pages du Scientifique, lettres entre haut royaume et bas-fonds, rapports d'envoyés | Coffres, cadavres d'envoyés |
| D'avant | Objets et textes du royaume florissant | Seulement dans les visions des cuves |
| Du Démon | Textes qui n'apparaissent qu'à Humanisme bas ; ils changent quand on les relit | Remplacent un fragment courant |

## 9. Ce qui se débloque avec la compréhension

**[PROPOSITION]** Savoir quelque chose doit servir en jeu, sinon personne ne lit :
- Connaître la limite du Démon (il ne prend que les brisés et les machines) ouvre des réponses de dialogue face à lui.
- Avoir trouvé le carnet de la Fille permet de reconnaître que la chose au coeur n'est pas elle.
- Avoir les trois versions de la nuit (Medusa, bas-fonds, Démon) ouvre la meilleure issue possible, quelle qu'elle soit (voir Q10 de la bible).

## 10. Questions ouvertes

| # | Question |
|---|---|
| D1 | Les joueurs peuvent-ils finir le jeu sans avoir compris l'histoire (comme la référence), ou certains fragments clés sont-ils obligatoires ? Hypothèse : les fragments clés sont sur le chemin, mais on peut passer sans les lire. |
| D2 | Le mot "viol" est-il écrit en clair dans le rapport de Medusa (niveau 2), ou préfères-tu une formule clinique sans le mot ? Hypothèse : en clair, une seule fois. |
| D3 | Le Bandit comme PNJ vivant à qui on peut parler (niveau 4) : oui ou non ? |
| D4 | Le Démon peut-il mentir franchement dans les visions, ou seulement arranger des faits vrais ? Hypothèse : il arrange. |
| D5 | Langue du jeu : français seul, ou français et anglais dès le départ ? Cela double l'écriture des fragments. |
| D6 | Les fragments "adressés" doivent-ils être visibles en clair par les deux autres joueurs, ou seulement les réactions du personnage visé ? Hypothèse : visibles. |
