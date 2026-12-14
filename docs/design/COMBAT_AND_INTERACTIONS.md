# Combat et interactions

> Rôle : Game design. Objectif du brief : des interactions de gameplay calquées sur Baldur's Gate 3 (actions, surfaces, environnement, jets de dés, dialogues à jets), avec la dureté de Fear & Hunger (membres, faim, états, ressources rares, mort définitive).
> Ce que j'ai tiré de la consultation des données de Fear & Hunger est résumé dans `REFERENCES.md`. Rien n'en est repris tel quel : les règles ci-dessous sont les nôtres.

## 1. Les deux modes de jeu

| Mode | Temps | Déclencheur |
|------|-------|-------------|
| Exploration | temps réel, horloge du monde active | par défaut |
| Tour par tour | rounds de 6 secondes de fiction, horloge du monde en pause | combat, piège déclenché, ou bascule manuelle par le meneur |

- Le monde est une scène 3D découpée en **cases de 1,5 m** (grille carrée, diagonales au coût de 1). Les distances de ce document sont en cases.
- Horloge du monde : 1 **tic** = 60 secondes d'exploration. Les jauges de survie (Satiété, torche, infection, obscurité) avancent par tic.

## 2. Jets de dés

- Formule unique : `d20 + modificateur + maîtrise >= DD`. 20 naturel : réussite critique. 1 naturel : échec critique.
- **Avantage** : lancer 2d20, garder le meilleur. **Désavantage** : garder le pire. Ils s'annulent un pour un, sans se cumuler.
- Le dé est **montré à l'écran** (gros d20 en glyphes, bonus listés ligne par ligne) pour tout jet de dialogue, de crochetage, de désamorçage et de sauvegarde contre une mutilation. Les jets d'attaque s'affichent dans le journal de combat.
- Pas de dés truqués en faveur du joueur (pas d'équivalent aux « dés karmiques » de BG3).

| Difficulté | DD |
|------------|----|
| Très facile | 5 |
| Facile | 10 |
| Moyenne | 12 |
| Difficile | 15 |
| Très difficile | 18 |
| Presque impossible | 20 |
| Héroïque | 25 |

- **Jets passifs** : Perception passive contre le DD de discrétion d'un piège, d'une cache ou d'un ennemi embusqué. Aucun dé lancé ; en cas de réussite, un glyphe « ! » apparaît au-dessus du personnage.
- **Oppositions** : chaque camp lance, le plus haut gagne, égalité au défenseur.
- **Aides au jet** : Élan (relance, voir fiche), Assistance (+1d4, Confesseur), Souffle d'un témoin en co-op (+1d4, voir `COOP.md`), action Aider (avantage).

## 3. Tour de combat

### 3.1 Initiative et surprise

- Initiative : `d4 + mod DEX`. Les alliés qui se suivent dans l'ordre jouent **en même temps** (ordre libre entre eux), comme dans BG3.
- Surprise : si un camp attaque sans avoir été repéré (Discrétion contre Perception passive), l'autre camp est Surpris et ne joue pas au premier round.
- Embuscade par le dos : attaquer un ennemi non alerté par derrière en exploration ouvre le combat avec un round de surprise et un coup critique automatique sur cette première attaque.

### 3.2 Ressources d'un tour

| Ressource | Quantité | Exemples |
|-----------|----------|----------|
| Déplacement | 6 cases (voir fiche) | fractionnable avant et après les actions |
| Action | 1 | Attaquer, Lancer un rite, Foncer, Aider, Parler |
| Action bonus | 1 | Pousser, Sauter, Tremper, objet de ceinture |
| Réaction | 1 par round | Attaque d'opportunité, Bouclier, S'interposer |

### 3.3 Actions communes à tous les personnages

| Action | Coût | Règle |
|--------|------|-------|
| Attaquer | action | `d20 + mod + maîtrise` contre la CA. Dégâts de l'arme + mod |
| Attaque visée | action | Comme Attaquer, sur une zone du corps (section 4) avec un malus au toucher |
| Foncer | action | Double le déplacement du tour |
| Se désengager | action | Aucune attaque d'opportunité ce tour |
| Esquiver | action | Les attaques contre lui ont désavantage, avantage aux sauvegardes DEX, jusqu'à son prochain tour |
| Aider | action | Au contact : relève un allié À terre (il revient à 1 PV), **ou** donne l'avantage au prochain jet d'un allié, **ou** retire Entravé / En feu |
| Lancer | action | Objet ou créature plus légère : portée `3 + mod FOR` cases. Objet : 1d4 + effet de l'objet. Créature : 1d4 aux deux et À terre |
| Arme improvisée | action | Chaise, bouteille, membre arraché : 1d4 + mod FOR |
| Parler | action | Ouvre un échange court avec un ennemi doué de parole (section 8.4) |
| Stabiliser | action | Au contact d'un allié mourant : Médecine DD 10, il est stabilisé (inconscient, 0 PV, plus de jets contre la mort) |
| Utiliser | action | Levier, porte, mécanisme, fouille d'un corps |
| Pousser | action bonus | Opposition Athlétisme contre Athlétisme ou Acrobaties de la cible. Réussite : repousse de `1 + mod FOR` cases (minimum 1) |
| Sauter | action bonus | `2 + mod FOR` cases (minimum 2), consomme 2 cases de déplacement |
| Se cacher | action bonus | Discrétion contre Perception passive des ennemis ; impossible en pleine lumière à vue |
| Tremper | action bonus | Trempe l'arme dans une surface adjacente (feu, poison, acide) : +1d4 dégâts de ce type pendant 3 rounds |
| Objet de ceinture | action bonus | Boire une fiole, poser un bandage sur soi, allumer une torche |
| Changer d'arme | gratuit | 1 fois par tour, entre le jeu de mêlée et le jeu de distance |
| Attaque d'opportunité | réaction | Quand un ennemi quitte une case adjacente sans se désengager |
| Fuir le combat | action | Voir section 3.6 |

### 3.4 Modificateurs de situation

| Situation | Effet |
|-----------|-------|
| Hauteur : attaquant au moins 2 cases plus haut, à distance | +2 au toucher |
| Hauteur : attaquant au moins 2 cases plus bas, à distance | -2 au toucher |
| Cible À terre | avantage au contact, désavantage à distance |
| Attaquant non vu (caché, obscurité) | avantage |
| Cible dans l'obscurité et attaquant sans vision nocturne | désavantage |
| Tir avec un ennemi adjacent | désavantage |
| Abri partiel (muret, pilier) | +2 à la CA de la cible |
| Prise en tenaille (deux alliés de part et d'autre) | pas de bonus (règle non retenue, comme BG3) |

### 3.5 Coups critiques, 0 PV et mort

- **Critique (20 naturel)** : les dés de dégâts sont doublés. Si la cible est un personnage joueur, jet de mutilation (section 4.3).
- **À 0 PV** : le personnage est À terre et mourant. Il perd 5 Humanisme et gagne une Blessure grave : une zone du corps tirée au d6 passe à Blessée (section 4.3).
- **Jets contre la mort** au début de chacun de ses tours : d20, 10 ou plus = 1 succès, 9 ou moins = 1 échec, 1 naturel = 2 échecs, 20 naturel = revient à 1 PV. 3 succès : stabilisé (inconscient, 0 PV). 3 échecs : mort.
- Tout dégât subi à 0 PV = 1 échec (2 si critique). Des dégâts supérieurs ou égaux aux PV max en un seul coup tuent net.
- **La mort est définitive.** Pas de résurrection. Le corps et son équipement restent sur place. Les alliés à 8 cases perdent de l'Humanisme (`HUMANISME.md`).

### 3.6 Fuir

- Action Fuir quand le personnage est à 4 cases ou plus de tout ennemi, ou sur une case de sortie de zone.
- Si toute l'équipe encore debout a fui, le combat s'arrête. Les ennemis non détruits gardent leurs PV et leurs zones détruites, et patrouillent en état d'alerte pendant 10 tics.
- Les alliés À terre laissés derrière sont morts (ou capturés si la rencontre porte l'étiquette `captures`).

## 4. Membres et zones du corps

C'est le croisement central avec Fear & Hunger : on ne tape pas dans un sac de PV, on démonte un corps.

### 4.1 Modèle

Toute créature a des PV globaux et des **zones**. Les zones standard d'un humanoïde :

| Zone | Identifiant | PV de zone (en % des PV max, arrondi supérieur) | Malus pour la viser |
|------|-------------|--------------------------------------------------|---------------------|
| Torse | `torso` | pas de PV propres : ce sont les PV globaux | 0 |
| Tête | `head` | 25 % | -5 |
| Bras gauche / droit | `arm_l`, `arm_r` | 25 % chacun | -3 |
| Jambe gauche / droite | `leg_l`, `leg_r` | 30 % chacune | -2 |

- Une Attaque normale vise le torse.
- Une Attaque visée qui touche inflige ses dégâts **aux PV globaux et aux PV de la zone**.
- Une zone à 0 PV est **Détruite**. Les monstres peuvent avoir d'autres zones (queue, dard, tentacule, œil, module greffé) définies dans leur fiche avec leurs propres PV et leur propre malus.

### 4.2 Effets d'une zone détruite sur un ennemi

| Zone | Effet |
|------|-------|
| Bras | Les attaques liées à ce bras sont retirées de la liste de l'ennemi. Il lâche l'arme tenue |
| Jambe | Déplacement divisé par 2, -2 à la CA |
| Deux jambes | À terre en permanence, déplacement 1, les attaques au contact contre lui ont l'avantage |
| Tête | Créature vivante : mort. Créature corrompue ou machine : Aveuglé en permanence, et retire les attaques liées à la tête (morsure, cri), sauf mention contraire dans sa fiche |
| Zone spéciale | Retire l'attaque ou la capacité indiquée dans la fiche |

Chaque attaque d'un ennemi est rattachée à une zone (`source_zone`). Détruire la zone avant le tour de l'ennemi annule l'attaque, y compris une attaque annoncée (section 5).

### 4.3 Mutilation des personnages joueurs

États d'une zone de personnage : `ok` → `injured` (Blessée) → `lost` (Perdue).

- **Jet de mutilation** (sur un critique ennemi, ou quand une attaque porte l'étiquette `maiming`) : d6 pour la zone (1 tête, 2 torse, 3 bras gauche, 4 bras droit, 5 jambe gauche, 6 jambe droite), sauf si l'attaque désigne sa zone. Sauvegarde CON, DD = 10 ou la moitié des dégâts subis, le plus haut des deux. Échec : la zone descend d'un état.
- **Attaque mutilante annoncée** (étiquette `severing`, toujours annoncée un tour avant) : sur un échec, la zone passe directement à Perdue.
- La tête et le torse ne peuvent pas être Perdus : à la place, voir tableau.

| Zone | Blessée | Perdue |
|------|---------|--------|
| Bras | Désavantage aux attaques faites avec ce bras | Main inutilisable : plus d'arme à deux mains, plus de bouclier avec arme. Désavantage en Escamotage et en Athlétisme |
| Jambe | -2 cases de déplacement | Déplacement divisé par 2, plus de Saut ni de Foncer. Deux jambes perdues : déplacement 1, À terre en permanence |
| Tête | Commotion : désavantage en Perception et aux jets d'Intelligence | Œil crevé (au lieu de Perdue) : -2 aux attaques à distance, Perception passive -5, permanent |
| Torse | Hémorragie interne : PV max -25 % | Reste Blessé ; chaque nouvel échec inflige 1d6 dégâts supplémentaires |

- Toute zone qui devient Blessée ou Perdue par une arme tranchante ou perforante donne **Hémorragie**. Toute zone Perdue donne **Infection** (stade 1) si elle n'est pas soignée dans les 5 tics.
- Soigner une zone Blessée : repos long + jet de Médecine DD 13 (un essai par zone et par repos), ou liturgie de rang 2 ou plus.
- **Amputer** (bras ou jambe, scie d'os ou arme tranchante, hors combat) : Médecine DD 12. Réussite : la zone passe à Perdue, l'Infection de cette zone est retirée, le patient perd 2d6 PV et gagne Hémorragie. Échec : mêmes effets, et 2d6 PV de plus. Perte d'Humanisme : voir `HUMANISME.md`.
- Une zone Perdue ne revient jamais. Seule une prothèse (implant) rend la fonction, au prix de l'Humanisme maximum (`HUMANISME.md`). C'est voulu : la mutilation pousse vers la machine.

## 5. Attaques annoncées

Les attaques les plus graves des ennemis (mutilation, mort instantanée, capture, attaque de zone) ne partent jamais sans prévenir.

- Au tour N, l'ennemi consomme son action pour **annoncer** : une ligne de texte dans le journal et un glyphe d'avertissement au-dessus de la zone du corps concernée (par exemple : « Elle lève sa lame-guillotine. »).
- Au tour N+1, l'attaque part, sauf si entre-temps : la zone source a été détruite ; la cible est hors de portée ou hors de vue ; l'ennemi est À terre, Étourdi ou Entravé ; la cible a pris l'action Esquiver (l'attaque a alors désavantage et la sauvegarde l'avantage).
- Les attaques `instant_death` existent. Elles sont toujours annoncées et permettent toujours une sauvegarde. Pile ou face façon Fear & Hunger : remplacé chez nous par un d20 montré à l'écran.

## 6. États

| État | Identifiant | Effet | Fin |
|------|-------------|-------|-----|
| À terre | `prone` | Se relever coûte 3 cases. Voir modificateurs | se relever |
| Hémorragie | `bleeding` | 1d4 dégâts au début de son tour ; hors combat 1 dégât par tic. Laisse une surface de sang sur ses cases | bandage, Trousse, Médecine DD 12, feu (cautériser : 1d6 feu) |
| Infection | `infection` | Stade 1 (tics 0 à 9) : rien. Stade 2 (tics 10 à 19) : désavantage aux jets de CON, PV max -10 %. Stade 3 (tic 20 et après) : 1d6 dégâts par tic jusqu'à la mort | herbes rares (stade 1 ou 2), amputation de la zone (tout stade, bras ou jambe seulement) |
| Empoisonné | `poisoned` | Désavantage aux attaques et aux jets de caractéristique ; 1d4 par tour | 3 rounds, antidote |
| En feu | `burning` | 1d6 feu par tour ; éclaire 2 cases | action pour éteindre, eau |
| Trempé | `wet` | Résistance au feu ; vulnérable à la foudre et au froid | 3 rounds |
| Entravé | `restrained` | Déplacement 0, désavantage aux attaques et aux sauvegardes DEX, avantage contre lui | Athlétisme contre le DD, ou allié qui Aide |
| Étourdi | `stunned` | Perd son tour, rate les sauvegardes FOR et DEX | 1 round |
| Paralysé | `paralyzed` | Perd son tour, rate les sauvegardes FOR et DEX, toute attaque au contact qui le touche est critique | sauvegarde SAG à chaque fin de tour |
| Aveuglé | `blinded` | Désavantage aux attaques, avantage contre lui, portée de vue 1 case | selon la source |
| Terreur | `terror` | Perd son action ; doit s'éloigner de la source | 1 round, Stimulant |
| Charmé | `charmed` | Ne peut pas attaquer la source ; avance vers elle | sauvegarde SAG à chaque fin de tour |
| Possédé | `possessed` | Voir Emprise dans `HUMANISME.md` | Rappel |
| Affamé, Famélique, Inanition | `hungry`, `starving`, `famished` | Voir section 9 | manger |
| Fracture | `fracture` | Zone Blessée par un coup contondant : même malus, pas d'Hémorragie | attelle (Médecine DD 12) puis repos long |

## 7. Surfaces et environnement

### 7.1 Surfaces

Une surface occupe des cases. Elle agit sur toute créature qui y entre ou y commence son tour.

| Surface | Identifiant | Effet | Durée |
|---------|-------------|-------|-------|
| Eau | `water` | Donne Trempé. Éteint le feu | permanente |
| Huile | `oil` | Sauvegarde DEX DD 10 ou À terre. Inflammable | permanente |
| Feu | `fire` | 1d4 feu à l'entrée et en début de tour, donne En feu. Éclaire 3 cases | 3 rounds (6 sur l'huile) |
| Sang | `blood` | Aucun effet direct. Conduit la foudre. Attire les charognards (étiquette `blood_scent`) | permanente |
| Glace | `ice` | Sauvegarde DEX DD 12 ou À terre | 5 rounds |
| Acide | `acid` | -2 à la CA tant qu'on y est ; ronge les objets (1 dégât par round) | 3 rounds |
| Poison (nuage) | `poison_cloud` | Sauvegarde CON DD 12 ou Empoisonné | 3 rounds |
| Fumée ou brume | `smoke` | Bloque la vue. Tout ce qui est dedans est non vu | 3 rounds |
| Électrisée | `electrified` | 1d6 foudre à l'entrée et en début de tour, sauvegarde CON DD 12 ou Étourdi | 2 rounds |
| Liqueur de cuve | `vat_fluid` | Sauvegarde SAG DD 12 ou Charmé 1 round (avance vers la cuve la plus proche) et -2 Humanisme. Inflammable | permanente |

### 7.2 Réactions entre surfaces

| Élément appliqué | Sur | Résultat |
|------------------|-----|----------|
| Feu | huile, liqueur de cuve | Feu sur toute la surface, immédiatement |
| Feu | eau | Brume 2 rounds ; le feu s'éteint |
| Feu | glace | Eau |
| Feu | nuage de poison | Explosion : 2d6 feu dans le nuage, le nuage disparaît |
| Foudre | eau, sang | Surface Électrisée sur toutes les cases connectées |
| Froid | eau, sang | Glace |
| Eau | feu, acide | Retire la surface |
| Eau | créature En feu | Retire En feu, donne Trempé |

### 7.3 Objets de décor

| Objet | CA / PV | Interaction |
|-------|---------|-------------|
| Baril d'huile | 10 / 5 | Détruit : huile rayon 2. Touché par le feu : explosion 3d6 feu rayon 2 (DEX DD 12 pour moitié), puis surface de feu |
| Baril de poudre | 10 / 5 | Feu ou foudre : explosion 4d6 rayon 3, détruit les murs fragiles. Bruit : alerte la zone |
| Baril d'eau, abreuvoir | 10 / 5 | Détruit : eau rayon 2 |
| Brasero, torchère | 12 / 8 | Renversé (Pousser ou Lancer) : feu rayon 1 dans la direction de la poussée |
| Lustre, charge suspendue | corde 10 / 3 | Corde coupée : 3d6 contondant sous la charge (DEX DD 13 pour moitié), cases encombrées |
| Porte en bois | 12 / 15 | Crochetage DD 12, enfoncer : Athlétisme DD 15, brûle |
| Porte ferrée | 16 / 40 | Crochetage DD 15, enfoncer DD 20 |
| Levier, treuil | | Action Utiliser. Certains demandent 2 personnages ou un jet de Force |
| Vide, puits, douves | | Y pousser une créature la tue (corps et butin perdus). Chute : 1d6 par tranche de 2 cases de hauteur, À terre |
| Source de lumière | | Peut être éteinte (eau, action) ou allumée (feu) |
| Cuve | 10 / 15 | Voir `VERTICAL_SLICE.md`. Brisée : liqueur de cuve rayon 2 |

Tout objet marqué `movable` peut être poussé, lancé ou empilé pour grimper.

### 7.4 Lumière

| Niveau | Effet |
|--------|-------|
| Éclairé | normal |
| Pénombre | Avantage en Discrétion ; désavantage en Perception à vue |
| Obscurité | Désavantage aux attaques sans vision nocturne ; perte d'Humanisme (1 par 2 tics) ; le rendu ne montre que les glyphes à 1 case |

- Torche : lumière 4 cases, pénombre 2 de plus, dure **15 tics**, occupe une main, peut servir d'arme (1d4 + 1 feu).
- Lanterne : lumière 5 cases, 30 tics par fiole d'huile, se pose au sol.
- En combat, l'horloge est en pause : une torche ne s'éteint pas pendant un combat.

## 8. Interactions hors combat et dialogues

### 8.1 Verbes d'interaction

Tout objet ou PNJ ciblé affiche la liste des verbes possibles : Examiner, Prendre, Utiliser, Pousser, Lancer, Crocheter, Désamorcer, Fouiller, Parler, Attaquer, Voler, Brûler, Combiner (deux objets de l'inventaire). Un verbe grisé indique la compétence ou l'objet manquant.

| Interaction | Jet | Échec |
|-------------|-----|-------|
| Crocheter | Escamotage contre le DD de la serrure, 1 outil requis | L'outil casse sur un 1 à 5 au dé |
| Désamorcer | Technologie (mécanisme) ou Escamotage (fil, plaque) | Le piège se déclenche sur un échec de 5 ou plus |
| Fouiller un corps | aucun ; Investigation DD 12 pour la cache | Certains corps portent un piège ou un parasite |
| Voler | Escamotage contre Perception passive | Le PNJ devient hostile ou appelle la garde |
| Escalader | Athlétisme DD 10 à 15 | Chute depuis la mi-hauteur |
| Forcer | Athlétisme contre le DD ; deux personnages : avantage | Bruit : alerte la zone |
| Pister | Survie DD 10 à 15 | |
| Lire une machine | Technologie DD 12 à 18 ; don ou implant requis pour le texte clair | Alarme possible |

### 8.2 Bruit et alerte

Chaque zone a un niveau d'alerte 0 à 3. +1 pour : explosion, coup de feu, porte enfoncée, combat de plus de 5 rounds. À 2 : les patrouilles convergent. À 3 : un renfort nommé entre dans la zone. L'alerte baisse de 1 toutes les 10 tics de calme.

### 8.3 Dialogues à jets

- Un dialogue est un graphe de nœuds. Chaque option peut porter une **étiquette** et un **jet**.
- Étiquettes : `[Lignée]`, `[Classe]`, `[Historique]`, `[Compétence DD n]`, `[Humain]`, `[Murmure]`, `[Machine]`, `[Objet]`, `[Lien]`. Une option dont la condition n'est pas remplie n'est pas affichée, sauf les options à jet, toujours visibles.
- Jet de dialogue : le d20 est lancé à l'écran avec le DD affiché avant de confirmer. Bonus ajoutables avant le lancer : Assistance, Souffle d'un témoin. Après le lancer : Élan (relance, 1 fois).
- Un échec n'arrête jamais le dialogue : il mène à un autre nœud (prix plus élevé, combat, perte d'un objet, traumatisme).
- Issues typiques d'une rencontre parlée : passage libre, marché, information, combat avec avantage ou désavantage d'initiative, fuite de l'adversaire, recrutement temporaire.
- Les PNJ s'adressent souvent à **un personnage précis**, pas au meneur : voir `COOP.md`.

### 8.4 Parler en combat

L'action Parler vise un ennemi doué de parole (étiquette `can_talk`) à 6 cases ou moins. Elle ouvre 2 ou 3 options courtes définies dans la fiche de l'ennemi, avec jet (Persuasion, Intimidation, Tromperie, ou une étiquette). Effets possibles : l'ennemi perd son prochain tour, se rend, fuit, change de cible, ou révèle sa faiblesse. Une même option ne marche qu'une fois par combat.

## 9. Survie

### 9.1 Satiété

Chaque personnage a une Satiété de 0 à 100. Elle baisse de **1 par tic** d'exploration (pas en combat, pas dans les menus en solo).

| Palier | Satiété | Effet |
|--------|---------|-------|
| Rassasié | 51 à 100 | aucun |
| Faim | 31 à 50 | Message ; le repos long ne rend pas d'Humanisme sans repas |
| Affamé | 16 à 30 | PV max -10 %, désavantage aux jets de Force |
| Famélique | 1 à 15 | PV max -25 %, désavantage aux attaques, -1 Humanisme par 5 tics |
| Inanition | 0 | 1d4 dégâts par tic, aucun soin possible |

| Nourriture | Satiété | Remarque |
|------------|---------|----------|
| Ration | +40 | |
| Pain rassis, légume | +15 | |
| Viande crue | +25 | CON DD 12 ou Empoisonné 10 tics ; +35 sans risque si cuite au feu |
| Viande avariée | +20 | CON DD 15 ou Empoisonné |
| Chair humaine | +60 | Perte d'Humanisme (`HUMANISME.md`) |

Rythme visé : chaque personnage perd 60 de Satiété par heure d'exploration, soit 4 à 5 rations par heure pour l'équipe (la ration du repos long compte comme un repas, +40). La nourriture trouvée doit couvrir 70 à 80 % de ce besoin : le manque est voulu.

### 9.2 Repos

| Repos | Condition | Effet |
|-------|-----------|-------|
| Court | 2 par repos long, 10 tics, hors alerte | Chaque personnage peut dépenser ses dés de vie (1 par niveau) : `dé + mod CON` PV chacun. Capacités « par repos court » rechargées |
| Long | Feu de camp sûr uniquement (lieux fixes), 1 ration par personnage | PV au maximum (dans la limite des malus), emplacements et capacités rechargés, Humanisme selon `HUMANISME.md`, sauvegarde de la partie |

Sans ration, le repos long ne rend que la moitié des PV et aucun Humanisme. Il n'y a pas de soin gratuit ailleurs.

### 9.3 Butin et rareté

- Pas de niveau adapté au joueur : chaque zone a une difficulté fixe.
- Les contenants tirent leur contenu dans des tables par zone au premier chargement de la partie (graine de partie), pas à l'ouverture : recharger ne change rien.
- Les soins par objet sont rares : viser 1 bandage pour 2 combats et 1 fiole de soin (2d4 + 2) pour 4 combats.

## 10. Fiche d'ennemi (format)

```json
{
  "id": "grafted_sentry", "name_fr": "Sentinelle greffée",
  "hp": 26, "ac": 13, "speed": 5, "initiative_mod": 1,
  "saves": {"str": 2, "dex": 1, "con": 2, "int": -1, "wis": 0, "cha": -2},
  "tags": ["corrupted", "can_talk"],
  "zones": {
    "head":  {"hp": 7, "aim_penalty": -5, "on_destroyed": "blinded"},
    "arm_r": {"hp": 7, "aim_penalty": -3, "on_destroyed": "remove_attacks"},
    "arm_l": {"hp": 7, "aim_penalty": -3, "on_destroyed": "remove_attacks"},
    "leg_l": {"hp": 8, "aim_penalty": -2, "on_destroyed": "half_speed"},
    "leg_r": {"hp": 8, "aim_penalty": -2, "on_destroyed": "half_speed"}
  },
  "attacks": [
    {"id": "blade", "source_zone": "arm_r", "to_hit": 4, "damage": "1d8+2", "type": "slashing"},
    {"id": "guillotine", "source_zone": "arm_r", "telegraph": true, "to_hit": 4,
     "damage": "2d8+2", "tags": ["severing"], "target_zone": "arm", "save": {"ability": "con", "dc": 13}},
    {"id": "bolt", "source_zone": "arm_l", "to_hit": 3, "damage": "1d8", "range": 12}
  ],
  "talk": ["sentry_talk_01"],
  "trauma_on_first_sight": "1d6", "xp": 100
}
```

Règles d'IA minimales : (1) si une attaque annoncée est prête et légale, la lancer ; (2) sinon, annoncer l'attaque spéciale si elle n'a pas servi depuis 3 rounds et qu'une cible est à portée ; (3) sinon attaquer la cible la plus proche, en préférant une cible À terre seulement si l'ennemi porte l'étiquette `cruel` ; (4) un ennemi à moins de 25 % de PV avec l'étiquette `coward` fuit.

## Questions ouvertes

1. Grille de cases (retenue ici, plus simple à synchroniser en réseau et lisible en ASCII) ou déplacement libre au mètre comme BG3 ?
2. Mort définitive des personnages : confirmée pour tous les modes, ou faut-il un mode plus doux ?
3. Sauvegarde uniquement au feu de camp (dureté façon Fear & Hunger) : confirmée ? Faut-il une sauvegarde de sortie pour quitter en cours de route ?
4. Les ennemis peuvent-ils capturer un personnage au lieu de le tuer (scènes de captivité) ? Jusqu'où va-t-on dans ce qui arrive au captif ?
5. Le rythme de la faim (100 minutes d'exploration pour vider la jauge) doit être confirmé en test.
6. Faut-il un mode de difficulté unique, ou deux (« Histoire » et « Envoyé ») ?
