# Rencontres spéciales

> Rôle : Game design. Demande du créateur : « je veux qui ai les combats classique mais aussi des combats "speciaux" un peu comme dans undertale ou faut pas forcement tuer le monstre ».
> Son exemple, à respecter mot pour mot : « une femme super jolie qui est perdu y'a un des joueurs qui se lancent dans le dialogue avec ses points de seduction et essaye de la draguer, si il y arrive ils commecent a copuler devant les deux autres joueurs et se fait trancher la tete devant eux, ils perdent ».
> Cadre : à l'écran la scène est suggérée (silhouettes en glyphes, sons, coupe), la décapitation est montrée. Tous les personnages concernés sont adultes.
> Les noms et les répliques sont des textes de travail pour l'agent Lore.

## 1. Ce qu'est une rencontre spéciale

| | Combat classique | Rencontre spéciale |
|---|------------------|--------------------|
| But | Mettre l'ennemi hors de combat | Trouver **l'issue** : tuer n'est qu'une issue parmi d'autres, et rarement la meilleure |
| Écran | Affrontement (`COMBAT_AND_INTERACTIONS.md`) | Le même, avec le menu **Agir** en premier et des verbes propres à la rencontre |
| Ce qu'on mesure | PV et zones du corps | Des **pistes** : des jauges courtes qui montent selon ce que font les envoyés |
| Jets | Attaques contre la CA | Jets de compétence contre un DD, d20 montré à tous |
| Défaite | Un envoyé meurt | Un envoyé meurt, ou une piste **piège** arrive au bout |

La leçon que la rencontre du créateur enseigne, et que tout le système reprend : **réussir un jet n'est pas forcément gagner.** Le dé dit si l'on obtient ce qu'on a demandé, pas si on a bien fait de le demander.

## 2. Règles

### 2.1 Pistes et issues

- Une rencontre a de 2 à 5 **pistes** (`tracks`), chacune avec une longueur de 2 à 4 crans. Exemples : confiance, désir, colère, pitié, conformité.
- Chaque **verbe** du menu Agir fait avancer une piste d'un cran s'il réussit, et peut en faire avancer une autre s'il échoue.
- Quand une piste est pleine, son **issue** se déclenche. Types d'issue :

| Issue | Identifiant | Effet |
|-------|-------------|-------|
| Épargnée | `spared` | La créature s'en va, se rend ou laisse passer. XP entière |
| Alliée | `befriended` | Elle aide : objet, information, passage, présence pendant un temps. XP entière |
| Marché | `bargain` | Échange conclu, prix payé |
| Combat | `fight` | La rencontre devient un combat classique contre sa fiche d'ennemi, avec l'état indiqué (avantage, surprise, forme révélée) |
| Tuée | `killed` | Morte au combat. XP entière, butin, coût en Humanisme si la rencontre le dit |
| Piège | `trap` | La pire fin. Elle est toujours écrite : mutilation, implant imposé, perte d'Humanisme massive, ou **mort d'un envoyé, donc défaite des trois** |

- Les pistes sont affichées comme des jauges de glyphes **sans nom**. Un indice trouvé donne son nom à une piste ; rien n'indique d'avance laquelle est un piège.
- L'XP est la même quelle que soit l'issue non piégée : le jeu ne pousse pas à tuer. Épargner ou aider rapporte de l'Humanisme et de l'Élan ; tuer rapporte du butin.

### 2.2 Tour

- Ordre d'initiative normal. À son tour, un envoyé fait **un verbe** (action) et garde son action bonus.
- **S'engager** : certains verbes sont marqués `engage`. Le premier envoyé qui en réussit un devient l'**engagé** de cette piste : lui seul peut la poursuivre. Les deux autres sont ses témoins (`COOP.md`).
- **Lire** (action bonus, 1 par envoyé et par round) : un jet de Perspicacité, Perception, Investigation, Médecine, Arcanes ou Technologie, selon ce que la rencontre propose, pour obtenir un **indice**. Un indice est montré aux trois joueurs.
- À la fin de chaque round, la créature **réagit** selon l'état des pistes (ligne de texte, changement de pose, attaque, interpellation d'un envoyé précis).
- À tout moment, Attaquer déclenche l'issue Combat, sauf mention contraire.

### 2.3 Les témoins

Les gestes de `COOP.md` s'appliquent, avec un geste de plus, né de la règle « réussir peut être le piège » :

| Geste | Coût | Effet |
|-------|------|-------|
| Avis | gratuit | Pose son glyphe sur un verbe |
| Souffle | 1 par témoin et par rencontre | +1d4 au jet de l'engagé |
| **Retenue** | 1 par témoin et par rencontre | **-1d4** au jet de l'engagé. Il le voit, et il sait qui l'a retenu |
| S'interposer | 1 par personnage et par repos long | Jet contre le DD d'interposition de la rencontre. Réussite : l'engagement est rompu, le témoin prend la main |

### 2.4 Règles d'équité des pièges

Une défaite commune sur un piège doit pouvoir se lire après coup comme une erreur, jamais comme un tirage.

1. Tout piège a **au moins 3 indices**, dont un visible sans jet (un détail du sprite, un son, un objet sur la carte avant la rencontre).
2. Une issue Piège mortelle demande **au moins 2 réussites successives** du même envoyé : il y a donc toujours un round où les deux autres peuvent Lire, Retenir, S'interposer ou attaquer.
3. Après le premier cran d'une piste piège mortelle, la créature fait un geste qui la trahit (un indice gratuit donné aux témoins, pas à l'engagé).
4. Un piège déjà subi n'est pas déplacé ni changé au rechargement : la leçon apprise sert.

### 2.5 Format de données

```json
{
  "id": "lost_beauty", "name_fr": "La Belle égarée", "tags": ["special", "can_talk"],
  "interpose_dc": 13, "fight_enemy": "mantis_bride",
  "tracks": {
    "desire": {"length": 2, "outcome": "trap", "engage": true},
    "doubt":  {"length": 2, "outcome": "fight", "fight_state": "revealed"},
    "pity":   {"length": 2, "outcome": "spared"}
  },
  "verbs": [
    {"id": "approach", "label_fr": "L'aborder", "skill": "seduction", "dc": 10, "on_success": {"desire": 1}, "engage": true},
    {"id": "charm", "label_fr": "La charmer", "skill": "seduction", "dc": 13, "requires": {"desire": 1},
     "on_success": {"desire": 1}, "on_failure": {"doubt": 1}}
  ],
  "clues": [
    {"id": "no_shadow", "free": true},
    {"id": "nails", "skill": "perception", "dc": 13, "names_track": "desire"}
  ],
  "reactions": [{"when": {"desire": 1}, "do": "betray_gesture"}],
  "trap_scene": "lost_beauty_death"
}
```

## 3. Rencontre 1 : la Belle égarée (exemple du créateur)

**Où** : sur un chemin, seule, à l'écart de toute lumière sauf la sienne. **Ce qu'on voit** : une femme très belle, adulte, perdue, en robe de voyage déchirée, qui pleure doucement et demande son chemin. Son sprite est le plus net et le plus coloré de la zone.

**Ce qu'elle est** : un appât. Sous la robe, des bras-lames. Elle se nourrit de ceux qui la désirent.

### 3.1 Indices

| Indice | Comment | Ce qu'il dit |
|--------|---------|--------------|
| Les corps | Sur la carte, sur le chemin, 6 cases avant elle : trois cadavres sans tête, ceinture défaite. Visibles sans jet avec une torche | « Ils sont morts sans se défendre. » |
| L'ombre | Visible sans jet par les témoins dès le premier cran de désir : les glyphes de son ombre ont trop de bras | geste qui la trahit (règle 3) |
| Les ongles | Lire : Perception DD 13 | Du sang séché sous les ongles, jusqu'aux coudes. Nomme la piste « Désir » |
| Le regard | Lire : Perspicacité DD 14 | Elle ne demande pas vraiment son chemin. Elle ne regarde qu'un seul de vous, et elle a choisi avant de pleurer |
| La coupe | Médecine DD 12 sur les corps | Tête tranchée net, de face, de très près |
| Les traces | Survie DD 12 | Aucune trace de pas n'arrive jusqu'à elle. Elle n'est pas perdue : elle attend |

### 3.2 Pistes et verbes

| Piste | Crans | Issue |
|-------|-------|-------|
| Désir | 2 | **Piège : mort de l'engagé, défaite des trois** |
| Doute | 2 | Combat, forme révélée |
| Pitié | 2 | Épargnée |

| Verbe | Jet | Réussite | Échec |
|-------|-----|----------|-------|
| L'aborder (`engage`) | Séduction DD 10 | Désir +1. Elle sourit, prend sa main. L'ombre se trahit pour les témoins | Elle baisse les yeux ; rien |
| La charmer (engagé seulement) | Séduction DD 13 | Désir +1 : **piège** | Doute +1 : « Tu ne me veux pas vraiment. » |
| La questionner | Perspicacité DD 14 ou présenter un indice (automatique) | Doute +1 | Elle pleure plus fort ; l'engagé a +2 à son prochain jet de Séduction |
| La menacer | Intimidation DD 13 | Doute +1 | Désir +1 si quelqu'un est engagé (elle se réfugie contre lui) |
| `[Humain]` Lui tendre à manger, sans s'approcher | aucun, coûte 1 ration par cran | Pitié +1 | |
| `[Confesseur]` Prier pour elle | Perspicacité DD 12 | Pitié +1 | Doute +1 |
| Passer son chemin | aucun | L'équipe retourne sur la carte. Elle reste là | |
| Attaquer | | Combat, sans forme révélée : elle a la Surprise | |

DD d'interposition : 13 (Athlétisme pour l'arracher à elle, Intimidation, ou Persuasion).

### 3.3 Le piège

Si le Désir atteint 2 :

1. Elle entraîne l'engagé de deux pas. Les deux témoins sont Charmés : ils ne peuvent plus agir, seulement regarder (« devant les deux autres joueurs »).
2. **Suggéré** : deux silhouettes de glyphes qui se rejoignent dans le halo, les glyphes qui se mêlent, des sons, puis une coupe au noir d'une seconde. Rien d'explicite à l'écran.
3. **Montré** : retour de l'image. Un bras-lame sort de son dos. La tête de l'engagé est tranchée ; elle roule jusqu'aux pieds des témoins. Les glyphes de la femme passent au rouge, son sourire s'élargit.
4. Écran de défaite commun. Retour à la dernière sauvegarde.

Ce que voit l'engagé pendant l'étape 2 : la même scène que les autres, mais dorée et douce, comme une vision de cuve. C'est le même mécanisme du démon : le plaisir comme appât.

### 3.4 Les autres fins

| Issue | Résultat |
|-------|----------|
| Passer son chemin | Rien. Si un envoyé était engagé (Désir 1) : il perd 3 Humanisme (il y pense encore) |
| Pitié 2 | Elle mange, cesse de jouer la comédie, s'écarte du chemin. +5 Humanisme et +1 Élan pour celui qui a donné. Elle indique une cache (butin de ses victimes : 12 écus, 1 fiole de soin, 1 objet de zone) |
| Doute 2 | Elle se révèle. Combat contre la Mariée-mante, sans surprise |
| Tuée | Butin ci-dessus. Pas de coût en Humanisme : c'est une créature corrompue |

**Mariée-mante** (fiche de combat) : PV 38, CA 14, rang avant, initiative d4 + 3. Zones : tête 10 (-5), bras-lame gauche 10 (-3), bras-lame droit 10 (-3), jambes 12 chacune (-2). Attaques : Lame (+5, 1d10 + 3 tranchant) ; Étreinte (annoncée, vise l'engagé sinon l'envoyé à la Sagesse la plus basse : sauvegarde SAG DD 13 ou Charmé) ; Décollation (`instant_death`, annoncée, seulement sur une cible Charmée, jamais avant le round 3 : sauvegarde CON DD 13 ; un allié peut S'interposer). Détruire les deux bras-lames met fin au combat : elle fuit.

### 3.5 En solo

Le joueur choisit lui-même d'engager l'un de ses trois personnages. Les deux autres parlent : dès le premier cran de Désir, un compagnon dont la Perspicacité passive atteint 14 dit ce qu'il voit (l'ombre), et un compagnon Protecteur ou Craintif demande à partir. Le joueur peut déclencher Retenue et S'interposer pour eux.

## 4. Rencontre 2 : la cuve

**Où** : toute salle de cuves. La cuve n'est pas un monstre, mais elle se joue comme une rencontre spéciale : un envoyé dedans, deux dehors.

**Entrée** : interpellation isolée du démon (`COOP.md`), ciblage `lowest_humanism`, sinon `most_chrome`. Sauvegarde SAG DD 13 (DD 15 au palier Au bord ; avantage pour un Elfe). Échec, ou choix volontaire de toucher le verre : l'envoyé est aspiré, la rencontre commence.

| Piste | Crans | Issue |
|-------|-------|-------|
| Sommeil | 5 (1 par round passé dedans, automatique) | Piège : il sort seul, vidé. -15 Humanisme, 1 Séquelle, PV à 1 |
| Éveil | 1 | Épargné : il sort |

**Celui qui est dedans** voit un écran doré et doux, une scène de bonheur construite sur son Ancrage (un lieu calme, une présence aimée en silhouette, une voix). Aucune menace. Deux verbes seulement :

| Verbe | Jet | Effet |
|-------|-----|-------|
| Se réveiller | SAG DD 14, +2 au jet par échec précédent | Éveil +1 |
| Rester | aucun | La scène s'embellit. Il regagne 2 PV (ils seront repris à la sortie) |

**Ceux qui sont dehors** voient leur compagnon flotter, souriant, et autour de lui des silhouettes de glyphes sombres pressées contre le verre ; le son est étouffé et malsain. Tout est suggéré. Eux seuls voient la piste Sommeil.

| Verbe | Jet | Effet |
|-------|-----|-------|
| Briser le verre | attaque, CA 10, 15 PV | Il sort ; 1d4 dégâts d'éclats ; liqueur de cuve au sol |
| Couper les câbles | Technologie DD 12, ou 2 attaques (CA 12, 4 PV chacune) | Il sort au round suivant, sans liqueur |
| L'appeler | Persuasion DD 12 au contact du verre (avantage si Lien, +2 en montrant son Ancrage) | Avantage à son prochain jet pour se réveiller |
| Le laisser | | Sommeil continue |

Coût : **3 Humanisme et 2 PV par round passé dedans**, minimum 5 Humanisme au total. La cuve ne tue pas : à 1 PV elle cesse de prendre des PV.

Pourquoi c'est une rencontre spéciale : celui qui est dedans ne veut pas sortir, et le joueur qui le contrôle voit quelque chose de beau. Le conflit est entre les joueurs.

## 5. Rencontre 3 : le Péager

**Où** : devant une porte intérieure. Une vieille machine de contrôle, soudée au chambranle, qui applique encore les règles d'avant. Elle parle poliment et demande un laissez-passer que personne n'a plus.

| Piste | Crans | Issue |
|-------|-------|-------|
| Conformité | 2 | **Piège** : « mise en conformité » de l'engagé. Un implant lui est posé de force (Yeux de verre, Chrome 10 + 3), sans jet. La porte s'ouvre |
| Autorisation | 2 | Épargné : la porte s'ouvre |
| Panne | 3 | Épargné : la machine s'éteint, la porte se force (Athlétisme DD 12) |
| Alarme | 2 | Combat : PV 45, CA 16, bras-presse (+5, 2d6 + 3), renfort au round 4 |

| Verbe | Jet | Réussite | Échec |
|-------|-----|----------|-------|
| Répondre à ses questions (`engage`) | Persuasion DD 10 | Conformité +1 : « Sujet coopératif. Veuillez avancer. » | Alarme +1 |
| Accepter l'examen (engagé) | aucun | Conformité +1 | |
| Présenter un faux laissez-passer | Tromperie DD 14, ou Technologie DD 13 avec 1 ferraille | Autorisation +1 | Alarme +1 |
| `[Machine]` Parler sa langue | aucun (Chrome 40 ou plus, ou Cortex auxiliaire) | Autorisation +2 | |
| Citer le règlement | Histoire DD 13 | Autorisation +1 | rien |
| Débrancher | Technologie DD 13 ou Escamotage DD 15 | Panne +1 | Alarme +1 |
| Lui donner de la ferraille | 1 ferraille par cran | Panne +1 (elle se « répare » de travers) | |

Indices : la table d'opération repliée dans son socle (visible sans jet) ; Technologie DD 12 : « conformité » veut dire greffe ; Investigation DD 12 : les corps près de la porte ont tous les mêmes yeux de verre. Le piège n'est pas mortel : un seul cran d'avertissement suffit, et ici c'est **céder** qui est le piège, pas un jet réussi.

## 6. Rencontre 4 : la Meute

**Où** : une cour, de nuit. Trois chiens du château, pelés, à moitié greffés, qui tournent autour de l'équipe sans attaquer. Ils ont faim.

| Piste | Crans | Issue |
|-------|-------|-------|
| Faim apaisée | 3 | Alliée : la meute suit l'équipe pendant 30 tics. Aucune Surprise possible tant qu'elle est là ; elle fuit au premier affrontement |
| Respect | 2 | Épargnée : elle s'écarte |
| Frénésie | 2 | Combat : 3 chiens (PV 11, CA 12, morsure +4, 1d6 + 2, Hémorragie sur un critique), ils ont l'initiative |

| Verbe | Jet | Réussite | Échec |
|-------|-----|----------|-------|
| Jeter de la nourriture | 1 ration, ou 1 viande, par cran | Faim apaisée +1 | |
| Se tenir droit, sans les fixer | Survie DD 12 | Respect +1 | Frénésie +1 |
| Les repousser à la torche | Intimidation DD 13 (avantage avec une torche allumée) | Respect +1 | Frénésie +1 |
| Tendre la main | Perspicacité DD 15 | Faim apaisée +1 sans nourriture | Morsure : 1d6, Hémorragie, Frénésie +1 |
| Fuir en courant | | **Piège** : Frénésie pleine, et la meute a la Surprise | |

Règle propre : un envoyé qui saigne ajoute Frénésie +1 à la fin de chaque round. Soigner l'Hémorragie d'abord est donc une vraie solution. Indices : Survie DD 10 (« ils attendent que quelqu'un tombe ») ; les os rongés mais les corps armés laissés intacts (ils ne s'attaquent qu'à ce qui fuit ou saigne).

## 7. Rencontre 5 : le Supplicié

**Où** : une salle de machines. Un homme encore vivant, pris jusqu'à la taille dans un mécanisme qui tourne. Il s'adresse à **un** envoyé (ciblage : `class:surgeon`, sinon `highest:medicine`) : il demande qu'on l'achève.

| Piste | Crans | Issue |
|-------|-------|-------|
| Délivrance | 3 | Alliée : il est sorti vivant, amputé. Il donne une clé et un récit (Lore). +8 Humanisme pour chacun, +1 Élan |
| Miséricorde | 1 | Tué à sa demande. -3 Humanisme pour celui qui frappe (au lieu de 10), +1 Élan. Il donne le récit, pas la clé |
| Bruit | 3 (monte de 1 à la fin de chaque round où il crie) | Combat : une patrouille entre, l'homme meurt dans la mêlée. -5 Humanisme pour chacun |

| Verbe | Jet | Réussite | Échec |
|-------|-----|----------|-------|
| Arrêter le mécanisme | Technologie DD 13 | Délivrance +1 | Le mécanisme accélère : il crie (Bruit +1) |
| Le dégager | Athlétisme DD 14 (avantage à deux) | Délivrance +1 | Il crie |
| L'amputer | Médecine DD 12 (scie d'os : avantage) | Délivrance +1 | Hémorragie : il mourra dans 2 rounds sans soin |
| Le calmer | Persuasion DD 12, ou 1 opium | Il ne crie pas ce round | |
| L'achever | aucun | Miséricorde | |
| `[Murmure]` Le laisser et prendre ce qu'il porte | aucun | 20 écus. -8 Humanisme pour l'interpellé, -2 pour les témoins. Il crie jusqu'à ce que la patrouille vienne | |

Ici il n'y a pas de piège caché : la tension vient du temps (le Bruit) et du fait que la solution la plus humaine est la plus lente et la plus sanglante.

## 8. Rencontre 6 : le Reflet

**Où** : une galerie de miroirs. Le reflet de l'envoyé dont l'Humanisme est le plus bas sort du verre : même sprite en glyphes inversés, même fiche, mêmes PV actuels.

| Piste | Crans | Issue |
|-------|-------|-------|
| Reconnaissance | 2 | Épargné : le Reflet rentre dans le verre. L'original regagne 5 Humanisme |
| Rupture | 1 | Le miroir est brisé : le Reflet disparaît, l'original perd 5 Humanisme |
| Blessure | sans fin | **Piège** : chaque dégât infligé au Reflet est aussi infligé, pour moitié, à l'original. Tuer le Reflet met l'original à 0 PV avec 2 échecs contre la mort |

| Verbe | Jet | Réussite | Échec |
|-------|-----|----------|-------|
| Se regarder en face (original seulement) | SAG DD 13 (avantage en tenant son Ancrage) | Reconnaissance +1 | -2 Humanisme |
| Lui parler de lui (allié) | Persuasion ou Perspicacité DD 12 (avantage si Lien) | L'original a +2 à son prochain jet | |
| Briser le miroir | attaque, CA 12, 15 PV | Rupture | |
| Attaquer le Reflet | attaque | Blessure | |

Le Reflet attaque à chaque round un allié de l'original, jamais l'original. Indices : visible sans jet, la jauge de PV de l'original clignote à chaque coup porté au Reflet ; Arcanes DD 12 : « ce n'est pas un autre, c'est lui » ; Perception DD 12 : le Reflet porte l'Ancrage du mauvais côté.

## 9. Répartition dans le jeu

- Repère : **1 rencontre spéciale pour 2 combats classiques**.
- Chaque zone du château a au moins une rencontre dont le piège est une réussite (comme la Belle égarée) et une dont la bonne issue coûte une ressource rare (ration, temps, sang).
- Une rencontre spéciale mortelle est toujours placée à moins de 5 minutes d'un feu de camp.
- Les compétences sociales doivent toutes servir : Séduction, Persuasion, Tromperie, Intimidation, Perspicacité ont chacune au moins une rencontre où elles sont la clé et une où elles sont le piège.

## Questions ouvertes

1. La Belle égarée demande **deux** jets de Séduction réussis (aborder, puis charmer) avant la mort, pour laisser un round aux deux autres. L'exemple du créateur peut se lire comme un seul jet. Un seul jet, sans aucun recours pour les témoins ?
2. Pendant la scène suggérée, les deux témoins sont figés et regardent. Le créateur veut-il qu'ils puissent encore tenter quelque chose à ce moment-là (un dernier jet pour l'arracher), ou est-ce trop tard par principe ?
3. Faut-il une variante masculine ou autre de l'appât selon le personnage engagé, ou la femme reste-t-elle la même pour tous ?
4. Les rencontres spéciales peuvent-elles toutes finir par un combat, ou certaines doivent-elles être impossibles à tuer ?
5. Tuer en rencontre spéciale ne coûte de l'Humanisme que si la créature est humaine et non corrompue. Le créateur veut-il un coût plus large, pour pousser à épargner ?
