# Humanisme

> Rôle : Game design. La jauge de folie du brief s'appelle **Humanisme**. Morale du jeu : il faut rester humain. Celui qui devient une machine complète, ou qui est brisé par ce qu'il a vécu, tombe sous l'emprise du démon.

## 1. Modèle

Chaque personnage a deux valeurs :

| Valeur | Identifiant | Plage | Ce qui la fait bouger |
|--------|-------------|-------|-----------------------|
| Humanisme courant | `humanism` | 0 à `humanism_max` | baisse avec les traumatismes, remonte avec les actes humains et le repos |
| Humanisme maximum | `humanism_max` | 0 à 100 | baisse **définitivement** avec les implants (Chrome) et les Cicatrices |

`humanism_max = 100 - chrome - 5 x scars`

- `chrome` = somme des coûts des implants posés.
- `scars` = nombre de Cicatrices (une par sortie d'Emprise, voir section 6).

Deux chemins mènent au démon, exactement comme dans le brief :

1. **Brisé** : `humanism` tombe à 0 (traumatismes). Rattrapable par les alliés.
2. **Machine** : `humanism_max` tombe à 0 (trop d'implants). Définitif.

## 2. Paliers

Le palier dépend de `humanism` courant. Comme le maximum plafonne le courant, un personnage très implanté ne peut plus remonter dans les paliers hauts.

| Palier | Humanisme | Effets de jeu | Rendu |
|--------|-----------|---------------|-------|
| Entier (`whole`) | 75 à 100 | +1 aux sauvegardes de Sagesse. Options de dialogue `[Humain]` disponibles | glyphes stables |
| Ébranlé (`shaken`) | 50 à 74 | Aucun malus chiffré. Hallucinations légères : 1 faux bruit ou faux glyphe toutes les 3 minutes, visible de lui seul. Options `[Humain]` disponibles | léger tremblement des glyphes du personnage |
| Fêlé (`cracked`) | 25 à 49 | Gagne 1 Séquelle au premier passage. Désavantage aux sauvegardes contre Charmé et Terreur. Les options `[Murmure]` apparaissent dans ses dialogues. Les options `[Humain]` disparaissent. Faux ennemis : 1 silhouette illusoire par combat, visible de lui seul | teinte rouge, glyphes parasites dans son interface |
| Au bord (`brink`) | 1 à 24 | Gagne 1 seconde Séquelle au premier passage. Au début de chaque combat : sauvegarde SAG DD 13 ou Terreur pendant 1 round (perd son action). 1 dialogue sur 2 lui impose une option `[Murmure]` présélectionnée (il a 10 secondes pour en changer). Les cuves l'attirent (section 7) | rouge franc, interface déformée, voix du démon |
| Emprise (`grip`) | 0 | Voir section 6 | glyphes rouges, yeux rouges, sourire du démon |

Les paliers sont réévalués à chaque changement. Les Séquelles ne se gagnent qu'une fois par palier et par personnage (deux au maximum par ce biais).

## 3. Traumatismes (pertes d'Humanisme courant)

Chaque perte est réduite par *Volonté de fer* (-2, minimum 1) et augmentée de 1 pour un Elfe.

| Événement | Perte | Jet pour réduire |
|-----------|-------|------------------|
| Première rencontre d'un type de monstre (Effroi) | 1d6 | Sauvegarde SAG DD 12 : moitié (arrondi inférieur) |
| Découvrir une scène d'horreur marquée (charnier, salle de torture, journal clé) | 2 à 6 selon la scène (`trauma_value`) | Sauvegarde SAG DD 12 : moitié |
| Tomber à 0 PV | 5 | aucun |
| Voir un allié tomber à 0 PV (même affrontement, ou à 8 cases ou moins sur la carte) | 2 | aucun |
| Voir un allié perdre un membre | 8 (12 si c'est son Lien) | aucun |
| Membre blessé | 3 | aucun |
| Membre perdu ou amputé | 8 (4 si Amputation propre) | aucun |
| Tuer un humain non corrompu | 10 | aucun |
| Abandonner un PNJ qui suppliait de l'aide | 5 | aucun |
| Manger de la chair humaine | 10 la première fois, 5 ensuite | aucun |
| Obscurité totale (aucune lumière à 4 cases) | 1 par 2 minutes d'exploration | aucun |
| État Famélique (Satiété 15 ou moins) | 1 par 5 minutes | aucun |
| Vision de cuve | 3 par tour passé dans la cuve, minimum 5, maximum 15 (5 tours) | Se réveiller : sauvegarde SAG DD 14 à chaque tour |
| Rite par Saignée (Occultiste) | 1 (2 à partir du rang 3) | aucun |
| Pose d'un implant (choc opératoire) | 1d4, en plus de la baisse du maximum | aucun |
| Choisir une option `[Murmure]` | 3 à 10 selon l'option | aucun |
| Attaque psychique d'un monstre | valeur de l'attaque | Sauvegarde SAG contre le DD du monstre |

Règle de rythme : hors événements marqués, un personnage ne peut pas perdre plus de **20 Humanisme en 60 secondes** (le surplus est ignoré), pour éviter les chutes instantanées de 100 à 0.

## 4. Remonter

| Moyen | Gain | Limite |
|-------|------|--------|
| Repos long au feu de camp, avec repas | 10 | 1 par repos long ; 0 si le personnage n'a pas mangé |
| Contempler son Ancrage au feu de camp | 5 | 1 par repos long |
| Veillée : un allié lui parle au feu de camp (jet de Persuasion ou de Perspicacité DD 12 par l'allié) | 1d8 (1d8 + 2 si c'est son Lien) | chaque personnage peut en donner 1 et en recevoir 1 par repos long |
| Musique au camp (Représentation DD 12) | 1d6 pour toute l'équipe | 1 par repos long |
| Absolution du Confesseur | 1d8 + mod SAG | 1 par repos long |
| Acte humain marqué : épargner, enterrer un mort, nourrir un PNJ, tenir une promesse, refuser un pacte | 3 à 10 selon l'acte (`humane_value`) + 1 point d'Élan | à chaque occurrence |
| Sauver un allié de l'Emprise (Rappel réussi) | 5 pour celui qui rappelle | à chaque occurrence |
| Eau-de-vie | 5 immédiatement, puis -5 au prochain repos long | consommable |
| Opium | 15 immédiatement ; état Dépendant : -2 par repos long sans dose | consommable |
| Retirer un implant | rend la moitié du coût à `humanism_max` (arrondi inférieur) | à une table d'opération |

L'Humanisme courant ne dépasse jamais `humanism_max`. Aucun moyen ne remonte le maximum, sauf retirer un implant.

## 5. Implants (transhumanisme)

### 5.1 Emplacements et catalogue

8 emplacements : `arm_l`, `arm_r`, `legs`, `eyes`, `skin`, `heart`, `nerves`, `cortex`.

| Implant | Emplacement | Chrome | Effet |
|---------|-------------|--------|-------|
| Prothèse de bras (`basic_arm`) | bras | 5 | Remplace un bras perdu, sans bonus |
| Bras armé (`weapon_arm`) | bras | 15 | Arme intégrée au choix à la pose : lame (1d10 tranchant) ou lance-carreaux (1d8, à distance). Ne peut pas être désarmée. +2 aux jets de Force faits avec ce bras |
| Poigne hydraulique (`hydraulic_grip`) | bras | 10 | +2 en Athlétisme, avantage pour Pousser, coup de poing 1d8 |
| Prothèses de jambes (`basic_legs`) | jambes | 5 | Remplace une ou deux jambes perdues, sans bonus |
| Jambes à pistons (`piston_legs`) | jambes | 12 | +2 à l'initiative, avantage pour Fuir, sur la carte franchit les trous d'une case, aucun dégât de chute |
| Yeux de verre (`glass_eyes`) | yeux | 10 | Voit sans lumière (rayon de 8 cases sur la carte, aucun malus d'obscurité en affrontement), +2 en Perception, affiche les PV de zone des ennemis |
| Derme tressé (`woven_skin`) | peau | 12 | +1 CA, résistance au feu. Désavantage en Persuasion face aux humains |
| Filtre sanguin (`blood_filter`) | cœur | 8 | Immunité au poison, Satiété perdue 25 % moins vite |
| Cœur-pompe (`pump_heart`) | cœur | 15 | Immunité à l'Hémorragie, +1 PV par niveau, avantage aux jets contre la mort |
| Nerfs câblés (`wired_nerves`) | nerfs | 12 | +2 à l'initiative, 1 réaction supplémentaire par round |
| Cortex auxiliaire (`aux_cortex`) | crâne | 20 | +2 aux jets d'Intelligence, immunité à Terreur, lit la langue des machines. Entend les Murmures quel que soit son palier |

Total si tout est rempli au plus cher : 15 + 15 + 12 + 10 + 12 + 15 + 12 + 20 = **111**. Il est donc possible de devenir « machine complète ». Le bras armé du brief coûte 15 : on peut en porter un sans danger immédiat, mais chaque implant ferme une part de l'échelle.

Repères : 26 de Chrome ou plus (2 à 3 implants moyens) interdit le palier Entier ; 51 de Chrome ou plus interdit de remonter au-dessus de Fêlé ; 76 ou plus enferme dans Au bord.

### 5.2 Pose et retrait

- Il faut : l'implant (objet), une **table d'opération** (ou un Mécaniste de la voie Greffeur), un opérateur.
- Jet de l'opérateur : Médecine **ou** Technologie DD 13.
  - Réussite : implant posé, `chrome += coût`, le patient perd 1d4 Humanisme courant et 1d6 PV.
  - Échec : implant posé, `chrome += coût + 3`, le patient perd 2d6 PV.
  - 1 naturel : implant détruit, le patient perd 2d6 PV et gagne Hémorragie.
- Réductions de coût (voir fiche) : don *Tolérance au chrome* : -2 par implant ; voie *Greffeur* : -20 % (coût arrondi au supérieur). Les deux se cumulent, la réduction en pourcentage d'abord ; minimum 1.
- Réactions du monde : à 40 de Chrome ou plus, désavantage en Persuasion face aux humains non corrompus, avantage aux jets de Technologie pour parler aux machines.
- Retrait : Médecine DD 15 à une table. Rend la moitié du coût. Le membre retiré est `lost`.
- Un implant de bras ou de jambes ne peut pas être Blessé ; s'il doit être Perdu, il est « hors service » jusqu'à réparation (1 ferraille, Technologie DD 12).

### 5.3 Seuil machine

- `humanism_max <= 25` : avertissement permanent « Seuil machine » sur la fiche, visible de toute l'équipe.
- `humanism_max <= 0` : le personnage devient une **Coquille** : il est Perdu sans jet ni Rappel possible, ce qui est la défaite des trois (section 6.3). L'écran de pose d'implant affiche un avertissement rouge et demande la confirmation des trois joueurs quand la pose ferait tomber `humanism_max` à 0 ou moins.
- L'écran de pose affiche toujours le maximum avant et après, et bloque derrière une double confirmation toute pose qui ferait passer sous 25.

## 6. Emprise du démon

### 6.1 Entrée

Quand `humanism` atteint 0 : état Emprise, compteur de crises `grip_count += 1` (commence à 0).

### 6.2 Pendant l'Emprise

- En combat, au début de chacun de ses tours, jet d'emprise 1d20 :
  - 1 à 10 : le démon joue le tour (IA : passe au rang avant et attaque l'allié le plus proche, de préférence au même rang, avec sa meilleure attaque).
  - 11 à 20 : le joueur joue normalement.
- Hors combat, toutes les 5 minutes, une crise de 3 rounds : tirage 1d6. 1-2 : attaque l'allié le plus proche ; 3-4 : fuit vers la cuve ou la zone corrompue la plus proche ; 5-6 : reste figé et parle avec la voix du démon (révèle un fragment de lore fourni par l'agent Lore).
- Si le personnage sous Emprise tue un allié, c'est la défaite des trois comme toute autre mort (`COMBAT_AND_INTERACTIONS.md`, section 3.6). Ses attaques sur un allié À terre ne sont jamais des coups critiques automatiques : les jets contre la mort normaux s'appliquent, ce qui laisse un tour pour le maîtriser.
- Un allié peut le maîtriser : opposition d'Athlétisme, le personnage sous Emprise est Entravé tant que l'allié maintient la prise (action à chaque tour).
- Tous ses dialogues n'offrent que des options `[Murmure]`.
- Il ne regagne pas d'Humanisme par le repos.

### 6.3 Sortie

| Issue | Condition | Résultat |
|-------|-----------|----------|
| Rappel | Un allié au contact dépense une action et réussit Persuasion ou Perspicacité DD 15. Avantage si c'est son Lien. +2 si l'Ancrage du possédé est présenté. Réussite automatique avec Absolution | `humanism = 10`, +1 Cicatrice (`humanism_max -= 5`), +1 Séquelle |
| Perdu | `grip_count` atteint 3, ou aucun Rappel réussi après 3 tentatives dans la même Emprise, ou `humanism_max <= 0` | Le personnage devient une **Coquille** : ses glyphes se figent en métal, il se tourne vers ses compagnons avec la voix du démon. Scène montrée aux trois joueurs, puis **défaite des trois** et retour à la dernière sauvegarde, exactement comme une mort |

Être Perdu compte comme une mort : il n'y a ni remplacement ni partie qui continue à deux (`COOP.md`, section 6). Le compteur `grip_count` et les tentatives de Rappel sont donc des alarmes pour toute l'équipe : la troisième Emprise d'un personnage est une menace de défaite commune.

## 7. Interaction avec les cuves

- Palier Fêlé ou pire : en passant à 2 cases d'une cuve active, sauvegarde SAG DD 13 (DD 15 au palier Au bord) ou le personnage marche vers la cuve et y entre au tic suivant, sauf si un allié le retient (opposition d'Athlétisme).
- Une fois dedans, la cuve se joue comme une rencontre spéciale (`SPECIAL_ENCOUNTERS.md`, section 4) : coût de 3 Humanisme par round, minimum 5, maximum 15 (5 rounds). La cuve ne tue pas : elle laisse à 1 PV au minimum.
- La version de la tranche jouable est décrite dans `VERTICAL_SLICE.md`.

## 8. Séquelles

Tirage 1d8 (relancer si déjà possédée). Une Séquelle est permanente.

| d8 | Séquelle | Effet |
|----|----------|-------|
| 1 | Peur du noir | Dans l'obscurité : désavantage aux attaques et pertes d'Humanisme doublées |
| 2 | Peur de la chair | Désavantage aux attaques contre un type de monstre (celui qui a causé le traumatisme) pendant le premier round |
| 3 | Mutisme | Ne peut plus être meneur dans un dialogue ; -2 en Persuasion |
| 4 | Faim nerveuse | Satiété perdue 50 % plus vite |
| 5 | Paranoïa | Ne peut plus recevoir l'action Aider ni le Souffle des alliés |
| 6 | Tremblements | -2 aux attaques à distance et en Escamotage |
| 7 | Insomnie | Le repos long ne rend que 5 Humanisme au lieu de 10 |
| 8 | Voix | Entend les Murmures en permanence : 1 option `[Murmure]` dans chaque dialogue, quel que soit le palier |

## 9. Options de dialogue liées

- `[Humain]` : demande `humanism >= 50`. Ouvre les issues de compassion, souvent les seules sans combat.
- `[Murmure]` : soufflée par le démon. Toujours efficace à court terme (réussite automatique, objet, raccourci), toujours payée en Humanisme (3 à 10) et parfois par une conséquence différée.
- `[Machine]` : demande `chrome >= 40` ou l'implant Cortex auxiliaire. Permet de parler aux machines et aux vestiges de l'ancienne IA.

## 10. Interface

- Jauge sous les PV : 10 glyphes. Glyphe plein = 10 points. Les cases perdues par le Chrome sont remplacées par un glyphe bleu barré (elles ne reviendront pas) ; les cases perdues par traumatisme sont vides.
- En co-op, chaque joueur voit le palier des deux autres (nom du palier), pas la valeur exacte.
- Événements à émettre : `humanism_changed(character, old, new, cause)`, `tier_changed(character, tier)`, `sequela_gained(character, id)`, `grip_started(character)`, `grip_ended(character, outcome)`.

## 11. Exemple chiffré

Départ 100. Portes du château : découverte du charnier, sauvegarde ratée : -4 (96). Premier monstre, Effroi 1d6 = 3 (93). Tombe à 0 PV : -5 (88). Cuve, 5 tours sans se réveiller : -15 (73, palier Ébranlé). Repos long avec repas, Ancrage et Veillée (1d8 = 4) : +19 (92). Il accepte ensuite un Bras armé : maximum 85, le courant est ramené de 92 à 85, puis choc 1d4 = 2 (83). Le maximum de 85 lui laisse le palier Entier, mais un deuxième implant de 12 ou plus le lui fermerait (85 - 12 = 73).

## Questions ouvertes

1. Être Perdu (Coquille) est traité ici comme une mort, donc comme une défaite des trois. Le créateur le confirme-t-il, ou veut-il que la Coquille devienne un affrontement final que les deux autres doivent gagner (sans le tuer) pour éviter la défaite ?
2. Sous Emprise en co-op, veut-on que le joueur garde parfois la main sur son personnage hostile (trahison jouée par le joueur) plutôt qu'une IA ?
3. L'alcool et l'opium comme moyens de remonter : acceptable pour le classement d'âge visé sur Steam et itch.io ?
4. Le cannibalisme comme source de nourriture et de traumatisme : à garder ?
5. Les valeurs exactes des scènes d'horreur (`trauma_value`) et des actes humains (`humane_value`) sont à fixer scène par scène avec l'agent Lore.
6. Faut-il une fin différente selon l'Humanisme moyen de l'équipe à la fin du jeu ?
