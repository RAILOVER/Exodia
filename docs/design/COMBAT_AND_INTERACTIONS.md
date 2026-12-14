# Combat et interactions

> Rôle : Game design. Forme du jeu fixée par la correction du créateur : **RPG 2D comme Fear & Hunger** (cartes en tuiles vues de dessus, sprites, écran de combat séparé), pas de scène 3D ni de grille tactique. De Baldur's Gate 3 on garde la richesse des interactions : dés visibles, dialogues à jets, usage du décor et des objets, plusieurs solutions à chaque problème.
> Règle absolue du créateur : **si un des trois héros meurt, les deux autres perdent aussi.** Tout ce document est écrit autour de cette règle.
> Ce que j'ai tiré des fichiers de Fear & Hunger est résumé dans `REFERENCES.md`. Rien n'en est repris tel quel.

## 1. Les trois écrans de jeu

| Écran | Forme | Temps |
|-------|-------|-------|
| Carte (`map`) | Carte 2D en tuiles vue de dessus. Les personnages sont des sprites qui marchent case par case (1 tuile = 1 case) | temps réel, horloge du monde active |
| Affrontement (`battle`) | Écran fixe : les ennemis en grand face au joueur, les trois envoyés en bas avec leurs jauges, le décor du lieu derrière. Sert aux combats classiques et aux rencontres spéciales (`SPECIAL_ENCOUNTERS.md`) | tour par tour, horloge en pause |
| Dialogue (`dialogue`) | Portrait, texte, options, dé | horloge en pause |

- Horloge du monde : 1 **tic** = 60 secondes passées sur la carte. Satiété, torches, infection et obscurité avancent par tic.
- Il n'y a pas de déplacement tactique en affrontement : pas de cases, pas de portées en mètres, pas de hauteur. La position se réduit à deux **rangs** par camp (section 3.2).

## 2. Jets de dés

- Formule unique : `d20 + modificateur + maîtrise >= DD`. 20 naturel : réussite critique. 1 naturel : échec critique.
- **Avantage** : lancer 2d20, garder le meilleur. **Désavantage** : garder le pire. Ils s'annulent un pour un, sans se cumuler.
- Le dé est **montré à l'écran** (gros d20 en glyphes, bonus listés ligne par ligne, DD affiché) pour tout jet de dialogue, de rencontre spéciale, d'interaction sur la carte et de sauvegarde contre une mutilation ou la mort. Les jets d'attaque s'affichent dans le journal de combat.
- Pas de dés truqués en faveur du joueur.

| Difficulté | DD |
|------------|----|
| Très facile | 5 |
| Facile | 10 |
| Moyenne | 12 |
| Difficile | 15 |
| Très difficile | 18 |
| Presque impossible | 20 |
| Héroïque | 25 |

- **Jets passifs** : Perception passive contre le DD d'un piège, d'une cache ou d'un ennemi embusqué. Aucun dé lancé ; en cas de réussite, un glyphe « ! » apparaît au-dessus du personnage.
- **Oppositions** : chaque camp lance, le plus haut gagne, égalité au défenseur.
- **Aides au jet** : Élan (relance, voir fiche), Assistance (+1d4, Confesseur), Souffle d'un témoin (+1d4, voir `COOP.md`), action Aider (avantage).

## 3. Affrontement

### 3.1 Comment il commence

Sur la carte, les ennemis sont visibles (sprites) : immobiles, en patrouille, ou en chasse quand ils ont repéré l'équipe (ils vont alors aussi vite que le meneur qui marche, moins vite que le meneur qui court).

| Contact sur la carte | Début de l'affrontement |
|----------------------|-------------------------|
| De face | normal |
| L'équipe touche l'ennemi dans le dos, ou sans avoir été repérée (Discrétion du meneur contre Perception passive de l'ennemi) | **Embuscade** : l'équipe joue un round entier avant l'ennemi, et la première attaque de chaque envoyé a l'avantage |
| L'ennemi touche l'équipe dans le dos (le dernier de la file), ou surgit d'une cachette non repérée | **Surprise** : les ennemis jouent un round entier avant l'équipe |
| Interaction choisie (verbe Attaquer sur un PNJ, dialogue qui tourne mal) | normal ; avantage ou désavantage d'initiative selon le dialogue |

L'état du lieu au moment du contact est repris dans l'écran d'affrontement (section 7.3) : un brasero renversé avant le combat reste renversé, une flaque d'huile répandue sur la carte devient la surface du rang ennemi.

### 3.2 Rangs

Chaque camp a deux rangs : **avant** (`front`) et **arrière** (`back`). L'équipe choisit ses rangs hors combat (écran d'équipe) ; ils s'appliquent à chaque affrontement.

| Règle | |
|-------|---|
| Attaque de contact | L'attaquant doit être au rang avant. Il vise un ennemi du rang avant ; le rang arrière ennemi n'est accessible que si le rang avant ennemi est vide, ou avec une arme à allonge |
| Attaque à distance | Vise n'importe quel rang. Désavantage si le tireur est au rang avant et qu'un ennemi debout occupe le rang avant d'en face. Les armes à courte portée (arbalète de poing, pistolet, armes lancées) ont désavantage contre le rang arrière |
| Rang arrière | Ne peut pas être visé au contact tant qu'un allié debout tient le rang avant |
| Rang avant vide | Si plus aucun envoyé debout n'est au rang avant, le rang arrière devient le rang avant |
| Changer de rang | action bonus |

### 3.3 Tour

- Initiative : `d4 + mod DEX`. Les envoyés qui se suivent dans l'ordre jouent **en même temps** (ordre libre entre eux).
- À son tour, un personnage dispose de **1 action**, **1 action bonus**, et de **1 réaction** par round.
- Le menu d'un envoyé (mêmes entrées dans tous les affrontements) : **Attaquer**, **Capacités** (rites, liturgies, gadgets, capacités de classe), **Agir** (pousser, lancer, décor, aider, parler...), **Objets**, **Garde**, **Fuir**.

### 3.4 Actions communes

| Action | Coût | Règle |
|--------|------|-------|
| Attaquer | action | `d20 + mod + maîtrise` contre la CA. Dégâts de l'arme + mod. Vise le torse |
| Attaque visée | action | Comme Attaquer, sur une zone du corps (section 4) avec un malus au toucher |
| Garde | action | Les attaques contre lui ont désavantage, avantage à ses sauvegardes de DEX, jusqu'à son prochain tour |
| Aider | action | Relève un allié À terre (il revient à 1 PV), **ou** donne l'avantage au prochain jet d'un allié, **ou** retire Entravé ou En feu. Au contact : même rang, ou lui au rang avant |
| Stabiliser | action | Sur un allié mourant : Médecine DD 10, il est stabilisé (inconscient, 0 PV, plus de jets contre la mort) |
| Pousser | action | Rang avant contre rang avant. Opposition Athlétisme contre Athlétisme ou Acrobaties. Réussite, au choix : la cible est À terre ; **ou** elle recule au rang arrière ; **ou** elle est jetée dans un élément de décor dangereux de son côté (brasero, vide, surface) |
| Lancer | action | Objet de l'inventaire ou élément de décor mobile, sur une cible ou un rang : 1d4 + effet de l'objet. Lancer une créature plus légère (Athlétisme DD 15) : 1d4 aux deux et À terre |
| Arme improvisée | action | Chaise, bouteille, membre arraché : 1d4 + mod FOR |
| Utiliser le décor | action | Active un élément de décor de l'affrontement (section 7.3) : couper une corde, renverser un brasero, tirer un levier |
| Parler | action | Ouvre un échange court avec un ennemi doué de parole (section 8.4) |
| Fouiller | action | Prend 1 objet sur un corps ou un ennemi À terre |
| Changer de rang | action bonus | |
| Tremper | action bonus | Trempe l'arme dans la surface de son rang (feu, poison, acide) : +1d4 dégâts de ce type pendant 3 rounds |
| Se cacher | action bonus | Rang arrière seulement. Discrétion contre Perception passive des ennemis : il ne peut plus être ciblé seul jusqu'à sa prochaine attaque, qui a l'avantage |
| Objet de ceinture | action bonus | Boire une fiole, poser un bandage sur soi, allumer une torche |
| Changer d'arme | gratuit | 1 fois par tour |
| S'interposer | réaction | Quand un allié du même rang (ou un allié mourant, quel que soit son rang) est touché : il prend l'attaque à sa place, avec sa propre CA et ses propres sauvegardes |
| Fuir | tour de l'équipe | Section 3.7 |

Les capacités de classe écrites pour des distances se lisent ainsi : « contact » = règle du contact ci-dessus ; « à distance » = n'importe quel rang ; une zone vise **un rang** (petite zone) ou **un camp entier** (grande zone), comme indiqué dans la fiche.

### 3.5 Modificateurs de situation

| Situation | Effet |
|-----------|-------|
| Cible À terre | avantage au contact, désavantage à distance |
| Attaquant caché, ou cible Aveuglée | avantage |
| Affrontement dans l'obscurité (aucune lumière portée ou de décor) | désavantage aux attaques des envoyés sans vision nocturne ; les zones du corps de l'ennemi ne sont pas affichées, on ne peut viser que le torse |
| Abri (élément de décor `cover` sur son rang) | +2 à la CA contre les attaques à distance |
| Tir du rang avant face à un ennemi | désavantage |

### 3.6 Coups critiques, 0 PV et mort

- **Critique (20 naturel)** : les dés de dégâts sont doublés. Si la cible est un envoyé, jet de mutilation (section 4.3).
- **À 0 PV** : l'envoyé est À terre et **mourant**. Il perd 5 Humanisme et une zone de son corps tirée au d6 passe à Blessée (section 4.3). Les PV ne descendent pas sous 0 : aucun coup, même énorme, ne tue directement un envoyé debout (seule exception : les attaques `instant_death`, section 5).
- **Jets contre la mort** au début de chacun de ses tours, dé montré à tous : 10 ou plus = 1 succès, 9 ou moins = 1 échec, 1 naturel = 2 échecs, 20 naturel = il revient à 1 PV. 3 succès : stabilisé. 3 échecs : mort.
- Tout dégât subi à 0 PV = 1 échec (2 si critique). Les ennemis ne visent un mourant que s'ils portent l'étiquette `cruel`.
- Un allié peut : le relever (Aider), le stabiliser, le soigner, ou prendre les coups à sa place (S'interposer).

**La mort d'un seul envoyé est la défaite des trois.**

- Dès qu'un envoyé meurt, où que ce soit (affrontement, piège, faim, infection, rencontre spéciale), le jeu s'arrête : scène de mort montrée aux trois joueurs, puis écran de défaite commun.
- L'équipe reprend à la **dernière sauvegarde** (feu de camp). Tout ce qui a été fait depuis est perdu. Il n'y a ni résurrection, ni personnage de remplacement, ni partie qui continue à deux.
- Conséquence voulue : l'ennemi n'a pas besoin de battre l'équipe, il lui suffit d'en finir un. Protéger le plus faible est le cœur de chaque affrontement.
- Fin d'un affrontement gagné : les mourants sont stabilisés d'office et se relèvent à 1 PV.

### 3.7 Fuir

Personne n'est laissé derrière : on fuit à trois ou on ne fuit pas.

- N'importe quel envoyé debout peut proposer la fuite à son tour ; elle part si un deuxième envoyé debout l'accepte (en solo : immédiatement). Elle consomme le tour de toute l'équipe.
- Chaque envoyé debout lance Acrobaties ou Athlétisme, DD = **10 + nombre d'ennemis encore capables de poursuivre** (debout, au moins une jambe intacte). Un envoyé À terre ou mourant est porté par un allié, qui lance avec désavantage. Une jambe Perdue : désavantage.
- Tous réussissent : l'équipe retourne sur la carte, 3 cases en arrière. Au moins un échec : la fuite échoue, et chaque envoyé qui a raté subit une attaque gratuite.
- Si aucun ennemi ne peut poursuivre, la fuite réussit sans jet.
- Impossible dans les affrontements marqués `no_escape` (annoncé par un glyphe de chaîne à l'ouverture).
- Les ennemis non détruits gardent leurs PV et leurs zones détruites, et chassent l'équipe sur la carte pendant 10 tics.

## 4. Membres et zones du corps

On ne tape pas dans un sac de PV, on démonte un corps. À l'écran, un ennemi est fait de **plusieurs sprites superposés** (torse, tête, chaque bras, chaque jambe) : chaque sprite est une cible sélectionnable, et il disparaît ou pend quand la zone est détruite.

### 4.1 Modèle

| Zone | Identifiant | PV de zone (en % des PV max, arrondi supérieur) | Malus pour la viser |
|------|-------------|--------------------------------------------------|---------------------|
| Torse | `torso` | pas de PV propres : ce sont les PV globaux | 0 |
| Tête | `head` | 25 % | -5 |
| Bras gauche / droit | `arm_l`, `arm_r` | 25 % chacun | -3 |
| Jambe gauche / droite | `leg_l`, `leg_r` | 30 % chacune | -2 |

- Une Attaque visée qui touche inflige ses dégâts **aux PV globaux et aux PV de la zone**.
- Une zone à 0 PV est **Détruite**. Les monstres peuvent avoir d'autres zones (queue, dard, tentacule, œil, module greffé) définies dans leur fiche.

### 4.2 Effets d'une zone détruite sur un ennemi

| Zone | Effet |
|------|-------|
| Bras | Les attaques liées à ce bras sont retirées. Il lâche l'arme tenue (elle peut être ramassée avec Fouiller) |
| Jambe | -2 à la CA, ne peut plus changer de rang, compte comme incapable de poursuivre si les deux sont détruites |
| Deux jambes | À terre en permanence |
| Tête | Créature vivante : mort. Créature corrompue ou machine : Aveuglée en permanence, perd les attaques liées à la tête (morsure, cri), sauf mention contraire |
| Zone spéciale | Retire l'attaque ou la capacité indiquée dans la fiche |

Chaque attaque d'un ennemi est rattachée à une zone (`source_zone`). Détruire la zone avant son tour annule l'attaque, y compris une attaque annoncée (section 5).

### 4.3 Mutilation des envoyés

États d'une zone d'envoyé : `ok` → `injured` (Blessée) → `lost` (Perdue). Une mutilation ne tue jamais par elle-même : elle abîme pour toujours un personnage que l'équipe est obligée de garder en vie.

- **Jet de mutilation** (sur un critique ennemi, ou quand une attaque porte l'étiquette `maiming`) : d6 pour la zone (1 tête, 2 torse, 3 bras gauche, 4 bras droit, 5 jambe gauche, 6 jambe droite), sauf si l'attaque désigne sa zone. Sauvegarde CON, DD = 10 ou la moitié des dégâts subis, le plus haut des deux. Échec : la zone descend d'un état.
- **Attaque mutilante annoncée** (étiquette `severing`, toujours annoncée un tour avant) : sur un échec, la zone passe directement à Perdue.

| Zone | Blessée | Perdue |
|------|---------|--------|
| Bras | Désavantage aux attaques faites avec ce bras | Main inutilisable : plus d'arme à deux mains, plus de bouclier avec arme. Désavantage en Escamotage et en Athlétisme |
| Jambe | Changer de rang coûte une action. Sur la carte : ne peut plus courir | Ne peut plus changer de rang ; désavantage pour Fuir. Sur la carte : toute l'équipe marche. Deux jambes perdues : À terre en permanence, il doit être porté (le porteur a une main prise) |
| Tête | Commotion : désavantage en Perception et aux jets d'Intelligence | Œil crevé (au lieu de Perdue) : -2 aux attaques à distance, Perception passive -5, permanent |
| Torse | Hémorragie interne : PV max -25 % | Reste Blessé ; chaque nouvel échec inflige 1d6 dégâts supplémentaires |

- Toute zone qui devient Blessée ou Perdue par une arme tranchante ou perforante donne **Hémorragie**. Toute zone Perdue donne **Infection** (stade 1) si elle n'est pas soignée dans les 5 tics.
- Soigner une zone Blessée : repos long + jet de Médecine DD 13 (un essai par zone et par repos), ou liturgie de rang 2 ou plus.
- **Amputer** (bras ou jambe, scie d'os ou arme tranchante, hors affrontement) : Médecine DD 12. Réussite : la zone passe à Perdue, l'Infection de cette zone est retirée, le patient perd 2d6 PV et gagne Hémorragie. Échec : mêmes effets, et 2d6 PV de plus. Perte d'Humanisme : voir `HUMANISME.md`.
- Une zone Perdue ne revient jamais. Seule une prothèse (implant) rend la fonction, au prix de l'Humanisme maximum. C'est voulu : la mutilation pousse vers la machine, et la règle des trois en vie interdit d'abandonner le mutilé.

## 5. Attaques annoncées

Les attaques les plus graves (mutilation, mort, capture, attaque sur tout un camp) ne partent jamais sans prévenir.

- Au tour N, l'ennemi consomme son action pour **annoncer** : une ligne de texte et un glyphe d'avertissement sur la zone du corps de l'envoyé visé (par exemple : « Elle lève sa lame au-dessus de ton bras. »).
- Au tour N+1, l'attaque part, sauf si entre-temps : la zone source a été détruite ; l'ennemi est À terre, Étourdi, Entravé ou Aveuglé ; la cible est passée au rang arrière alors que l'attaque est de contact et qu'un allié tient le rang avant (l'attaque se reporte alors sur cet allié, avec désavantage). Si la cible a pris Garde : l'attaque a désavantage et la sauvegarde l'avantage.
- Les attaques `instant_death` existent sur quelques ennemis majeurs. Comme une mort est la défaite des trois, elles obéissent à trois règles : toujours annoncées, toujours une sauvegarde au d20 montré, et jamais au premier round.

## 6. États

| État | Identifiant | Effet | Fin |
|------|-------------|-------|-----|
| À terre | `prone` | Voir modificateurs. Se relever coûte l'action bonus | se relever |
| Hémorragie | `bleeding` | 1d4 dégâts au début de son tour ; sur la carte 1 dégât par tic. Laisse du sang sur son rang | bandage, Trousse, Médecine DD 12, feu (cautériser : 1d6 feu) |
| Infection | `infection` | Stade 1 (tics 0 à 9) : rien. Stade 2 (tics 10 à 19) : désavantage aux jets de CON, PV max -10 %. Stade 3 (tic 20 et après) : 1d6 dégâts par tic jusqu'à la mort (donc la défaite) | herbes rares (stade 1 ou 2), amputation de la zone (tout stade, bras ou jambe seulement) |
| Empoisonné | `poisoned` | Désavantage aux attaques et aux jets de caractéristique ; 1d4 par tour | 3 rounds, antidote |
| En feu | `burning` | 1d6 feu par tour ; éclaire l'affrontement | action pour éteindre, eau |
| Trempé | `wet` | Résistance au feu ; vulnérable à la foudre et au froid | 3 rounds |
| Entravé | `restrained` | Ne peut ni changer de rang ni fuir, désavantage aux attaques et aux sauvegardes DEX, avantage contre lui | Athlétisme contre le DD, ou allié qui Aide |
| Étourdi | `stunned` | Perd son tour, rate les sauvegardes FOR et DEX | 1 round |
| Paralysé | `paralyzed` | Perd son tour, rate les sauvegardes FOR et DEX, toute attaque de contact qui le touche est critique | sauvegarde SAG à chaque fin de tour |
| Aveuglé | `blinded` | Désavantage aux attaques, avantage contre lui, ne peut pas viser une zone | selon la source |
| Terreur | `terror` | Perd son action ; passe au rang arrière s'il le peut | 1 round, Stimulant |
| Charmé | `charmed` | Ne peut pas attaquer la source ; passe au rang avant face à elle | sauvegarde SAG à chaque fin de tour |
| Possédé | `possessed` | Voir Emprise dans `HUMANISME.md` | Rappel |
| Affamé, Famélique, Inanition | `hungry`, `starving`, `famished` | Voir section 9 | manger |
| Fracture | `fracture` | Zone Blessée par un coup contondant : même malus, pas d'Hémorragie | attelle (Médecine DD 12) puis repos long |

## 7. Surfaces et décor

Le décor sert deux fois : sur la carte, avant l'affrontement, et dans l'écran d'affrontement.

### 7.1 Surfaces

- **Sur la carte**, une surface occupe des cases et agit sur qui marche dessus.
- **En affrontement**, chaque rang de chaque camp a un **sol** qui porte au plus une surface. Elle agit sur toute créature de ce rang au début de son tour. Une attaque de zone ou un objet lancé peut poser une surface sur un rang.

| Surface | Identifiant | Effet | Durée en affrontement |
|---------|-------------|-------|-----------------------|
| Eau | `water` | Donne Trempé. Éteint le feu | permanente |
| Huile | `oil` | Sauvegarde DEX DD 10 ou À terre. Inflammable | permanente |
| Feu | `fire` | 1d4 feu, donne En feu. Éclaire l'affrontement | 3 rounds (6 sur l'huile) |
| Sang | `blood` | Aucun effet direct. Conduit la foudre. Attire les charognards sur la carte (étiquette `blood_scent`) | permanente |
| Glace | `ice` | Sauvegarde DEX DD 12 ou À terre | 5 rounds |
| Acide | `acid` | -2 à la CA tant qu'on y est | 3 rounds |
| Nuage de poison | `poison_cloud` | Sauvegarde CON DD 12 ou Empoisonné | 3 rounds |
| Fumée ou brume | `smoke` | Les créatures de ce rang ne peuvent ni viser à distance ni être visées à distance | 3 rounds |
| Électrisée | `electrified` | 1d6 foudre, sauvegarde CON DD 12 ou Étourdi | 2 rounds |
| Liqueur de cuve | `vat_fluid` | Sauvegarde SAG DD 12 ou Charmé 1 round et -2 Humanisme. Inflammable | permanente |

### 7.2 Réactions entre surfaces

| Élément appliqué | Sur | Résultat |
|------------------|-----|----------|
| Feu | huile, liqueur de cuve | Feu sur toute la surface, immédiatement |
| Feu | eau | Brume 2 rounds ; le feu s'éteint |
| Feu | glace | Eau |
| Feu | nuage de poison | Explosion : 2d6 feu à tout le rang, le nuage disparaît |
| Foudre | eau, sang | Surface Électrisée |
| Froid | eau, sang | Glace |
| Eau | feu, acide | Retire la surface |
| Eau | créature En feu | Retire En feu, donne Trempé |

### 7.3 Éléments de décor

Chaque lieu d'affrontement de la carte (`battle_area`) déclare ses éléments de décor : de 0 à 4, chacun rattaché à un rang (ou neutre). Ils apparaissent comme des sprites sélectionnables dans l'écran d'affrontement, et comme des objets manipulables sur la carte **avant** le contact. Leur état est partagé entre les deux écrans.

| Élément | CA / PV | Sur la carte, avant le contact | En affrontement |
|---------|---------|--------------------------------|-----------------|
| Baril d'huile | 10 / 5 | Le pousser, le percer (huile sur 3 x 3 cases) | Détruit : huile sur son rang. Touché par le feu : 3d6 feu à tout le rang (DEX DD 12 pour moitié), puis feu |
| Baril de poudre | 10 / 5 | Le pousser, poser une mèche | Feu ou foudre : 4d6 à tout le camp (DEX DD 13 pour moitié). Bruit : alerte la zone |
| Baril d'eau, abreuvoir | 10 / 5 | Le renverser | Détruit : eau sur son rang |
| Brasero, torchère | 12 / 8 | L'allumer, l'éteindre, le renverser | Utiliser ou Pousser un ennemi dedans : feu sur le rang visé. Tant qu'il brûle : l'affrontement est éclairé |
| Lustre, charge suspendue | corde 10 / 3 | Repérer la corde (Perception DD 10) | Corde coupée : 3d6 contondant au rang en dessous (DEX DD 13 pour moitié). Une seule fois |
| Vide, puits, douves | | Bord visible | Pousser un ennemi dedans : il est retiré de l'affrontement (mort, butin perdu). Un envoyé poussé dedans : sauvegarde DEX DD 12 pour se rattraper (À terre) ; échec : il pend au bord, Entravé, et tombe au bout de 2 rounds si personne ne l'Aide. Une chute est une mort |
| Abri (muret, pilier, charrette) | 15 / 20 | | `cover` pour le rang où il se trouve |
| Levier, treuil, herse | | L'actionner | Selon le lieu : ferme une issue (plus de renforts), fait tomber la herse sur le rang avant ennemi (2d10, Entravé) |
| Source de lumière | | Allumer, éteindre | Règle l'éclairage de l'affrontement |
| Cuve | 10 / 15 | Voir `SPECIAL_ENCOUNTERS.md` | Brisée : liqueur de cuve sur le rang le plus proche |

Sur la carte, tout objet marqué `movable` peut être poussé d'une case, ce qui permet de préparer un lieu (barils alignés, passage bouché, brasero déplacé) avant d'y attirer un ennemi en chasse.

### 7.4 Lumière

La carte est éclairée par des lumières 2D ; ce qui n'est pas éclairé n'est pas affiché.

| Niveau | Effet |
|--------|-------|
| Éclairé | normal |
| Pénombre | Avantage en Discrétion ; désavantage en Perception à vue |
| Obscurité | Sur la carte : on ne voit que les cases voisines, les ennemis ne sont pas affichés avant le contact (donc Surprise), perte d'Humanisme (1 par 2 tics). En affrontement : voir section 3.5 |

- Torche : lumière 4 cases, pénombre 2 de plus, dure **15 tics**, occupe une main, peut servir d'arme (1d4 + 1 feu). Elle éclaire l'affrontement.
- Lanterne : lumière 5 cases, 30 tics par fiole d'huile, se pose au sol (libère la main).
- En affrontement, l'horloge est en pause : une torche ne s'éteint pas pendant un combat.

## 8. Interactions sur la carte et dialogues

### 8.1 Verbes d'interaction

Face à un objet ou un PNJ, la touche d'action ouvre la liste des verbes possibles : Examiner, Prendre, Utiliser, Pousser, Crocheter, Désamorcer, Fouiller, Parler, Attaquer, Voler, Brûler, Combiner (deux objets de l'inventaire, ou un objet de l'inventaire sur l'objet visé). Un verbe grisé indique la compétence ou l'objet manquant. La règle de conception : **tout obstacle a au moins trois solutions**, dont une sans jet mais coûteuse (objet, temps, bruit, Humanisme).

| Interaction | Jet | Échec |
|-------------|-----|-------|
| Crocheter | Escamotage contre le DD de la serrure, 1 outil requis | L'outil casse sur un 1 à 5 au dé |
| Désamorcer | Technologie (mécanisme) ou Escamotage (fil, plaque) | Le piège se déclenche sur un échec de 5 ou plus |
| Fouiller un corps | aucun ; Investigation DD 12 pour la cache | Certains corps portent un piège ou un parasite |
| Voler | Escamotage contre Perception passive | Le PNJ devient hostile ou appelle la garde |
| Escalader, sauter un trou | Athlétisme ou Acrobaties DD 10 à 15 | Chute : 1d6 à 2d6, À terre |
| Forcer | Athlétisme contre le DD ; deux personnages : avantage | Bruit : alerte la zone |
| Pister | Survie DD 10 à 15 | |
| Lire une machine | Technologie DD 12 à 18 ; don ou implant requis pour le texte clair | Alarme possible |

Les pièges de la carte se résolvent sur place par une sauvegarde montrée à l'écran. Un piège ne tue jamais d'un coup un envoyé qui n'était pas déjà mourant : au pire il le met à 0 PV.

### 8.2 Bruit et alerte

Chaque zone a un niveau d'alerte 0 à 3. +1 pour : explosion, coup de feu, porte enfoncée, affrontement de plus de 5 rounds. À 2 : les patrouilles passent en chasse. À 3 : un renfort nommé entre dans la zone. L'alerte baisse de 1 toutes les 10 tics de calme.

### 8.3 Dialogues à jets

- Un dialogue est un graphe de nœuds. Chaque option peut porter une **étiquette** et un **jet**.
- Étiquettes : `[Lignée]`, `[Classe]`, `[Historique]`, `[Compétence DD n]`, `[Humain]`, `[Murmure]`, `[Machine]`, `[Objet]`, `[Lien]`. Une option dont la condition n'est pas remplie n'est pas affichée, sauf les options à jet, toujours visibles.
- Jet de dialogue : le d20 est lancé à l'écran avec le DD affiché avant de confirmer. Avant le lancer : Assistance, Souffle ou Retenue d'un témoin (`COOP.md`). Après le lancer : Élan (relance, 1 fois).
- Un échec n'arrête jamais le dialogue : il mène à un autre nœud (prix plus élevé, affrontement, perte d'un objet, traumatisme).
- **Réussir n'est pas toujours bon.** Certaines options à jet sont des pièges : c'est la réussite qui déclenche le pire (voir `SPECIAL_ENCOUNTERS.md`). Le jeu ne le signale pas ; ce sont les indices et les témoins qui le font.
- Issues typiques : passage libre, marché, information, affrontement avec avantage ou désavantage d'initiative, fuite de l'adversaire, aide temporaire.
- Les PNJ s'adressent souvent à **un personnage précis**, pas au meneur : voir `COOP.md`.

### 8.4 Parler en combat

L'action Parler vise un ennemi doué de parole (étiquette `can_talk`). Elle ouvre 2 à 4 options courtes définies dans la fiche de l'ennemi, avec jet (Persuasion, Intimidation, Tromperie, Séduction, ou une étiquette). Effets possibles : l'ennemi perd son prochain tour, se rend, fuit, change de cible, ou révèle sa faiblesse. Une même option ne marche qu'une fois par affrontement. Quand parler est la voie principale et non un appoint, l'affrontement est une **rencontre spéciale** et suit `SPECIAL_ENCOUNTERS.md`.

## 9. Survie

### 9.1 Satiété

Chaque personnage a une Satiété de 0 à 100. Elle baisse de **1 par tic** sur la carte (pas en affrontement, pas en dialogue, pas dans les menus en solo).

| Palier | Satiété | Effet |
|--------|---------|-------|
| Rassasié | 51 à 100 | aucun |
| Faim | 31 à 50 | Message ; le repos long ne rend pas d'Humanisme sans repas |
| Affamé | 16 à 30 | PV max -10 %, désavantage aux jets de Force |
| Famélique | 1 à 15 | PV max -25 %, désavantage aux attaques, -1 Humanisme par 5 tics |
| Inanition | 0 | 1d4 dégâts par tic, aucun soin possible. À 0 PV : mourant, puis mort (défaite) |

| Nourriture | Satiété | Remarque |
|------------|---------|----------|
| Ration | +40 | |
| Pain rassis, légume | +15 | |
| Viande crue | +25 | CON DD 12 ou Empoisonné 10 tics ; +35 sans risque si cuite au feu |
| Viande avariée | +20 | CON DD 15 ou Empoisonné |
| Chair humaine | +60 | Perte d'Humanisme (`HUMANISME.md`) |

Rythme visé : chaque personnage perd 60 de Satiété par heure passée sur la carte, soit 4 à 5 rations par heure pour l'équipe. La nourriture trouvée doit couvrir 70 à 80 % de ce besoin. Comme la faim d'un seul peut faire perdre les trois, le partage des rations est une décision d'équipe permanente.

### 9.2 Repos et sauvegarde

| Repos | Condition | Effet |
|-------|-----------|-------|
| Court | 2 par repos long, 10 tics, hors alerte | Chaque personnage peut dépenser ses dés de vie (1 par niveau) : `dé + mod CON` PV chacun. Capacités « par repos court » rechargées |
| Long | Feu de camp sûr uniquement (lieux fixes), 1 ration par personnage | PV au maximum (dans la limite des malus), emplacements et capacités rechargés, Humanisme selon `HUMANISME.md`, **sauvegarde de la partie** |

- Sans ration, le repos long ne rend que la moitié des PV et aucun Humanisme.
- La sauvegarde ne se fait qu'au feu de camp (allumer le feu sans se reposer sauvegarde aussi, une fois par visite). C'est le point de retour après une défaite.
- Repère de placement : un feu de camp toutes les 15 à 20 minutes de jeu, et toujours un avant une rencontre majeure, pour qu'une défaite ne coûte jamais plus de 20 minutes.

### 9.3 Butin et rareté

- Pas de niveau adapté au joueur : chaque zone a une difficulté fixe.
- Les contenants tirent leur contenu dans des tables par zone au premier chargement de la partie (graine de partie), pas à l'ouverture : recharger ne change rien.
- Les soins par objet sont rares : viser 1 bandage pour 2 affrontements et 1 fiole de soin (2d4 + 2) pour 4.

## 10. Fiche d'ennemi (format)

```json
{
  "id": "grafted_sentry", "name_fr": "Sentinelle greffée",
  "hp": 26, "ac": 13, "rank": "front", "initiative_mod": 1,
  "saves": {"str": 2, "dex": 1, "con": 2, "int": -1, "wis": 0, "cha": -2},
  "tags": ["corrupted", "can_talk"],
  "zones": {
    "head":  {"hp": 7, "aim_penalty": -5, "sprite": "sentry_head", "on_destroyed": "blinded"},
    "arm_r": {"hp": 7, "aim_penalty": -3, "sprite": "sentry_arm_r", "on_destroyed": "remove_attacks"},
    "arm_l": {"hp": 7, "aim_penalty": -3, "sprite": "sentry_arm_l", "on_destroyed": "remove_attacks"},
    "leg_l": {"hp": 8, "aim_penalty": -2, "sprite": "sentry_leg_l", "on_destroyed": "hobbled"},
    "leg_r": {"hp": 8, "aim_penalty": -2, "sprite": "sentry_leg_r", "on_destroyed": "hobbled"}
  },
  "attacks": [
    {"id": "blade", "source_zone": "arm_r", "reach": "melee", "to_hit": 4, "damage": "1d8+2", "type": "slashing"},
    {"id": "guillotine", "source_zone": "arm_r", "reach": "melee", "telegraph": true, "to_hit": 4,
     "damage": "2d8+2", "tags": ["severing"], "target_zone": "arm", "save": {"ability": "con", "dc": 13}},
    {"id": "bolt", "source_zone": "arm_l", "reach": "ranged", "to_hit": 3, "damage": "1d8"}
  ],
  "talk": ["sentry_talk_01"],
  "trauma_on_first_sight": "1d6", "xp": 100
}
```

Un affrontement se décrit ainsi : liste d'ennemis avec leur rang, éléments de décor, éclairage, étiquettes (`no_escape`, `special`), et une liste de **déclencheurs** évalués à chaque round (« au round 3 », « quand l'ennemi passe sous 50 % de PV », « quand la tête est détruite ») qui lancent une ligne de texte, un changement de comportement ou une interpellation.

Règles d'IA minimales : (1) si une attaque annoncée est prête et légale, la lancer ; (2) sinon, annoncer l'attaque spéciale si elle n'a pas servi depuis 3 rounds ; (3) sinon attaquer : un ennemi ordinaire vise l'envoyé debout qui lui a fait le plus de dégâts, un ennemi `cruel` vise celui qui a le moins de PV, mourants compris ; (4) un ennemi à moins de 25 % de PV avec l'étiquette `coward` fuit.

## Questions ouvertes

1. Rangs avant et arrière : ajout de ma part pour donner un sens aux armes à distance et à la protection du plus faible, sans grille. Le créateur préfère-t-il un écran de combat sans aucune position, strictement comme Fear & Hunger ?
2. Après une défaite, retour au dernier feu de camp. Le créateur veut-il plus dur (retour au début de la zone, ou partie effacée) ou plus doux (reprise juste avant l'affrontement) ?
3. Attaques à mort instantanée : avec la règle des trois en vie, une seule sauvegarde ratée renvoie toute l'équipe à la sauvegarde. Les garder (annoncées, jamais au premier round) ou les supprimer ?
4. Les ennemis ordinaires n'achèvent pas un envoyé mourant (seuls les `cruel` le font). Est-ce assez dur ?
5. Le rythme de la faim (100 minutes sur la carte pour vider la jauge) doit être confirmé en test.
6. Faut-il un seul niveau de difficulté, ou deux ?
