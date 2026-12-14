# Système de personnage

> Rôle : Game design. Source de vérité : `docs/BRIEF.md`. Ce document est fait pour être implémenté tel quel.
> Convention : texte en français, identifiants de données en anglais (`snake_case`) entre accents graves.
> Les noms de peuples, de classes et d'objets sont **provisoires** et doivent être validés par l'agent Lore.

## 1. Principes

- Fiche de type Donjons & Dragons : six caractéristiques, points à distribuer, classes, compétences, dons, équipement, apparence. Base de règles : SRD 5.1 (licence CC-BY 4.0), adaptée comme l'a fait Baldur's Gate 3.
- Tout jet se résout par `d20 + modificateur + bonus de maîtrise (si maîtrisé) >= DD`. Un 20 naturel réussit toujours, un 1 naturel échoue toujours.
- Trois jauges propres à ce jeu complètent la fiche : **Humanisme** (`HUMANISME.md`), **Satiété** et **état des membres** (`COMBAT_AND_INTERACTIONS.md`).
- Niveau maximum du jeu complet : 10. La tranche verticale se joue au niveau 1 (`VERTICAL_SLICE.md`).

## 2. Étapes de création (ordre de l'écran)

| # | Étape | Choix | Identifiant |
|---|-------|-------|-------------|
| 1 | Lignée | 1 parmi 5 | `lineage` |
| 2 | Historique | 1 parmi 10 | `background` |
| 3 | Classe | 1 parmi 8 | `class_id` |
| 4 | Caractéristiques | 27 points + bonus +2 / +1 | `abilities` |
| 5 | Compétences | selon classe + historique | `skills` |
| 6 | Don de départ | 1 parmi 18 | `feats` |
| 7 | Équipement | kit de classe + 1 choix | `equipment` |
| 8 | Ancrage, Lien, Tempérament | 1 de chaque | `anchor`, `bond`, `temperament` |
| 9 | Apparence et nom | voir section 11 | `appearance`, `name` |

Un bouton « Envoyé prêt à jouer » propose 6 personnages pré-remplis (un par rôle : tank, tireur, soigneur, lanceur de rites, technicien, éclaireur) pour démarrer en moins d'une minute. Tout reste modifiable.

## 3. Caractéristiques

Six caractéristiques : Force (`str`), Dextérité (`dex`), Constitution (`con`), Intelligence (`int`), Sagesse (`wis`), Charisme (`cha`).

- Achat par points : **27 points**, chaque score part de 8, maximum 15 avant bonus.

| Score | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
|-------|---|---|----|----|----|----|----|----|
| Coût cumulé | 0 | 1 | 2 | 3 | 4 | 5 | 7 | 9 |

- Bonus libres : **+2** à une caractéristique et **+1** à une autre (au choix du joueur, non liés à la lignée). Maximum 17 à la création, 20 en jeu.
- Modificateur : `floor((score - 10) / 2)`.
- Bonus de maîtrise : +2 (niveaux 1 à 4), +3 (5 à 8), +4 (9 et 10).

Valeurs dérivées :

| Valeur | Formule |
|--------|---------|
| Points de vie max (`hp_max`) | niveau 1 : dé de vie max + mod CON ; niveaux suivants : moyenne du dé arrondie au supérieur + mod CON |
| Classe d'armure (`ac`) | 10 + mod DEX + armure + bouclier (plafond de DEX selon l'armure) |
| Initiative | d4 + mod DEX (comme BG3 ; égalité : DEX la plus haute, puis tirage) |
| Rang de départ | avant ou arrière, au choix du joueur (`rank`), modifiable hors combat |
| Perception passive | 10 + mod SAG + maîtrise éventuelle |
| Emplacements d'inventaire | 10 + mod FOR (minimum 6) |
| DD des rites / liturgies / gadgets | 8 + bonus de maîtrise + mod de la caractéristique de classe |
| Humanisme de départ | 100 (`humanism = 100`, `humanism_max = 100`) |
| Satiété de départ | 100 |

## 4. Lignées (5)

| Lignée | Trait 1 | Trait 2 | Contrepartie |
|--------|---------|---------|--------------|
| Humain (`human`) | 1 maîtrise de compétence au choix | Réserve d'Élan max 4 au lieu de 3 | aucune |
| Elfe (`elf`) | Vision nocturne : voit à 4 cases dans le noir sur la carte, pas de désavantage dans un affrontement dans l'obscurité | Avantage aux jets de sauvegarde contre Charmé (cuves comprises) | Mémoire longue : chaque perte d'Humanisme par traumatisme est augmentée de 1 |
| Nain (`dwarf`) | +1 PV par niveau | Avantage aux sauvegardes contre le poison, maîtrise de Technologie | Jambes courtes : changer de rang coûte une action au lieu d'une action bonus |
| Sang-mêlé des Marches (`marcher`) | Acharnement : 1 fois par repos long, tombe à 1 PV au lieu de 0 | Maîtrise d'Intimidation | Désavantage aux jets de Persuasion face aux PNJ humains non corrompus |
| Menu-peuple (`smallfolk`) | Relance tout 1 naturel sur un d20 (garde le second résultat) | Se faufile : avantage aux jets pour Fuir et pour se libérer de l'état Entravé | Pas d'arme à deux mains « lourde » ; changer de rang coûte une action |

## 5. Historiques (10)

Chaque historique donne 2 maîtrises de compétence, 1 objet et une option de dialogue marquée `[Historique]`.

| Historique | Compétences | Objet de départ |
|------------|-------------|-----------------|
| Soldat (`soldier`) | Athlétisme, Intimidation | Insigne de régiment |
| Médecin de peste (`plague_doctor`) | Médecine, Investigation | 2 bandages |
| Clerc défroqué (`lapsed_cleric`) | Perspicacité, Histoire | Livre de prières annoté |
| Contrebandier (`smuggler`) | Tromperie, Escamotage | Outils de crochetage |
| Érudit (`scholar`) | Arcanes, Histoire | Carnet et encre |
| Noble déchu (`fallen_noble`) | Persuasion, Séduction | Chevalière (vaut 25 écus) |
| Chasseur (`hunter`) | Survie, Perception | Collet (1 piège) |
| Ferronnier (`tinker`) | Technologie, Investigation | 2 ferrailles |
| Bourreau (`executioner`) | Intimidation, Médecine | Cagoule |
| Saltimbanque (`performer`) | Représentation, Séduction | Flûte |

## 6. Compétences (17)

| Caractéristique | Compétences |
|-----------------|-------------|
| Force | Athlétisme (`athletics`) |
| Dextérité | Acrobaties (`acrobatics`), Discrétion (`stealth`), Escamotage (`sleight`) |
| Intelligence | Arcanes (`arcana`), Histoire (`history`), Investigation (`investigation`), Technologie (`technology`) |
| Sagesse | Médecine (`medicine`), Perception (`perception`), Perspicacité (`insight`), Survie (`survival`) |
| Charisme | Intimidation (`intimidation`), Persuasion (`persuasion`), Tromperie (`deception`), Représentation (`performance`), Séduction (`seduction`) |

Jet de compétence : `d20 + mod de caractéristique + bonus de maîtrise si maîtrisée`. « Expertise » double le bonus de maîtrise.
Si l'historique et la classe donnent la même compétence, le joueur en choisit une autre librement à la place.
**Séduction** est la compétence demandée par le créateur (« ses points de séduction ») : plaire, attirer, flatter, se faire désirer. Elle ouvre des options `[Séduction DD n]` dans les dialogues et les rencontres spéciales. Elle marche mieux que la Persuasion sur ceux qui se sentent seuls ou vaniteux, et c'est aussi l'appât préféré de ce qui vit dans le château : y réussir n'est pas toujours une bonne nouvelle (`SPECIAL_ENCOUNTERS.md`).
Technologie remplace les outils de D&D : serrures mécaniques, terminaux, machines, implants.

## 7. Classes (8)

Abréviations : DV = dé de vie, JS = jets de sauvegarde maîtrisés.

| Classe | DV | Carac. clé | JS | Armures | Armes | Compétences (au choix) |
|--------|----|-----------|----|---------|-------|------------------------|
| Lame-jurée (`sworn_blade`) | d10 | FOR ou DEX | FOR, CON | toutes, boucliers | toutes | 2 parmi Athlétisme, Acrobaties, Intimidation, Perception, Survie, Histoire, Séduction |
| Forcené (`berserker`) | d12 | FOR | FOR, CON | légères, intermédiaires, boucliers | toutes | 2 parmi Athlétisme, Intimidation, Perception, Survie |
| Ombre (`shade`) | d8 | DEX | DEX, INT | légères | simples, épée courte, rapière, arbalète de poing | 4 parmi Acrobaties, Discrétion, Escamotage, Tromperie, Perception, Investigation, Perspicacité, Persuasion, Séduction |
| Veneur (`huntsman`) | d10 | DEX, SAG | FOR, DEX | légères, intermédiaires, boucliers | toutes | 3 parmi Survie, Perception, Discrétion, Athlétisme, Médecine, Investigation |
| Confesseur (`confessor`) | d8 | SAG | SAG, CHA | légères, intermédiaires, boucliers | simples | 2 parmi Perspicacité, Médecine, Persuasion, Histoire, Intimidation, Séduction |
| Occultiste (`occultist`) | d6 | INT | INT, SAG | aucune | dague, bâton, arbalète légère | 2 parmi Arcanes, Histoire, Investigation, Perspicacité, Tromperie |
| Mécaniste (`mechanist`) | d8 | INT | CON, INT | légères, intermédiaires, boucliers | simples, arbalètes, armes à poudre | Technologie + 2 parmi Investigation, Arcanes, Perception, Escamotage, Histoire |
| Chirurgien (`surgeon`) | d8 | SAG | CON, SAG | légères | simples, scie d'os | Médecine + 2 parmi Investigation, Perspicacité, Survie, Intimidation, Persuasion |

### 7.1 Progression commune

| Niveau | XP d'équipe | Maîtrise | Gain commun |
|--------|-------------|----------|-------------|
| 1 | 0 | +2 | Don de départ |
| 2 | 300 | +2 | |
| 3 | 900 | +2 | Choix de la Voie (sous-classe) |
| 4 | 2 700 | +2 | Don **ou** +2 à une caractéristique |
| 5 | 6 500 | +3 | Palier de puissance de classe |
| 6 | 14 000 | +3 | Capacité de Voie |
| 7 | 23 000 | +3 | |
| 8 | 34 000 | +3 | Don **ou** +2 à une caractéristique |
| 9 | 48 000 | +4 | |
| 10 | 64 000 | +4 | Capacité de Voie finale |

L'XP est commune à l'équipe (combats, découvertes, dialogues résolus). Les niveaux 6 à 10 seront détaillés après la tranche verticale.

### 7.2 Capacités par classe, niveaux 1 à 5

**Lame-jurée**
- N1 : *Second souffle* (action bonus, soigne 1d10 + niveau, 1 par repos court). *Style de combat* au choix : Défense (+1 CA), Duel (+2 dégâts à une main), Arme lourde (relance les 1 et 2 des dés de dégâts), Protection (réaction : désavantage à une attaque contre un allié du même rang, bouclier requis).
- N2 : *Sursaut* (1 action supplémentaire ce tour, 1 par repos court).
- N3 : Voie. *Briseur* : le malus des attaques visées est réduit de 2 et les dégâts de zone sont +1d4. *Rempart* : tant qu'il tient le rang avant, les ennemis ont désavantage pour attaquer au contact un autre que lui.
- N5 : *Attaque supplémentaire* (2 attaques par action Attaquer).

**Forcené**
- N1 : *Rage* (action bonus, 2 par repos long, 10 rounds) : +2 aux dégâts de mêlée, résistance aux dégâts contondants, perforants et tranchants, avantage aux jets de Force, impossible de lancer un rite ou de parler en combat. *Défense sans armure* : CA = 10 + mod DEX + mod CON.
- N2 : *Témérité* : avantage à ses attaques de mêlée ce tour, les attaques contre lui ont l'avantage jusqu'à son prochain tour.
- N3 : Voie. *Écorché* : ignore les malus de zones blessées pendant la Rage. *Fléau* : pendant la Rage, Pousser devient gratuit une fois par tour.
- N5 : *Attaque supplémentaire* ; changer de rang devient gratuit une fois par tour.
- Coût humain : terminer une Rage pendant laquelle il a tué un humanoïde non corrompu coûte 2 Humanisme.

**Ombre**
- N1 : *Attaque sournoise* +1d6 une fois par tour (avec avantage, ou si un allié au rang avant menace la même cible ; +2d6 au N3, +3d6 au N5). *Expertise* dans 2 compétences.
- N2 : *Ruse* : une seconde action bonus par tour, réservée à Changer de rang ou Se cacher ; il peut Se cacher depuis le rang avant.
- N3 : Voie. *Assassin* : coup critique automatique pendant un round d'Embuscade. *Monte-en-l'air* : Escamotage et crochetage en action bonus, avantage pour escalader et sauter sur la carte.
- N5 : *Esquive instinctive* (réaction : divise par 2 les dégâts d'une attaque vue).

**Veneur**
- N1 : *Proie* (action bonus, utilisations = bonus de maîtrise par repos long) : +1d6 dégâts contre la cible marquée, avantage en Perception et Survie pour la pister. *Pisteur* : l'équipe ne peut pas subir de Surprise tant qu'il est conscient.
- N2 : *Style* : Archerie (+2 au toucher à distance) ou Deux armes (ajoute le mod aux dégâts de la seconde arme). *Collets* : pose 2 pièges par repos long (1d8 perforant + Entravé, sauvegarde DEX DD 13).
- N3 : Voie. *Traqueur de monstres* : voit les PV de zone des ennemis et a l'avantage aux sauvegardes contre les attaques annoncées (voir combat). *Maître-chien* : compagnon animal (CA 13, 11 PV, morsure +4, 1d6+2).
- N5 : *Attaque supplémentaire*.

**Confesseur** (liturgies, caractéristique SAG)
- Emplacements : N1 : 2 de rang 1 ; N2 : 3 ; N3 : 4 + 2 de rang 2 ; N4 : 4 + 3 ; N5 : 4 + 3 + 2 de rang 3. Liturgies préparées = mod SAG + niveau. Récupération au repos long.
- N1 : *Absolution* (au feu de camp, 1 par repos long) : un allié regagne 1d8 + mod SAG Humanisme.
- N2 : *Renvoi des corrompus* (1 par repos court) : tous les ennemis corrompus font une sauvegarde SAG ou perdent leur action pendant 3 rounds (ils fuient si l'affrontement le permet).
- N3 : Voie. *Miséricorde* : ses soins rendent aussi 1 Humanisme (1 fois par cible et par repos long). *Inquisition* : +1d8 dégâts radiants une fois par tour contre une cible Possédée ou corrompue.
- N5 : *Renvoi* détruit les corrompus de 15 PV max ou moins.
- Liturgies mineures (à volonté) : Flamme sacrée (sauvegarde DEX, 1d8 radiant, à distance), Assistance (+1d4 à un jet de compétence), Lumière (objet lumineux, 4 cases sur la carte, 60 tics).
- Rang 1 : Soin des plaies (1d8 + SAG, contact), Parole de réconfort (action bonus, à distance, 1d4 + SAG), Bénédiction (3 alliés, +1d4 attaques et sauvegardes, concentration 10 rounds), Injonction (sauvegarde SAG ou obéit à un mot : Fuis, Lâche, À terre), Sanctuaire (action bonus : pour attaquer la cible il faut réussir une sauvegarde SAG).
- Rang 2 : Arme spirituelle, Restauration partielle (retire Aveuglé, Empoisonné ou Paralysé), Immobilisation de personne, Aide (+5 PV max à 3 alliés jusqu'au repos long).

**Occultiste** (rites, caractéristique INT)
- Mêmes emplacements que le Confesseur. Rites connus : 4 au N1, +2 par niveau.
- N1 : *Saignée* : lance un rite sans emplacement en payant `3 x rang` PV et 1 Humanisme (2 à partir du rang 3). *Restauration occulte* (1 par jour, repos court) : récupère des emplacements pour un total de rangs = niveau / 2 arrondi au supérieur.
- N2 : *Façonnage* : ses rites de zone épargnent jusqu'à 2 alliés.
- N3 : Voie. *Hémomancien* : Saignée coûte `2 x rang` PV ; +1 dégât par dé sur une cible qui saigne. *Parle-machine* : peut cibler les machines et les implants avec Injonction (DD de rite), avantage en Technologie sur les terminaux.
- N5 : rites de rang 3.
- Rites mineurs : Trait de feu (1d10 feu, à distance, enflamme les surfaces), Poigne électrique (contact, 1d8 foudre, avantage contre armure métallique, électrise l'eau), Main spectrale (utilise à distance un élément de décor ou un objet de la carte à 6 cases).
- Rang 1 : Échardes (3 projectiles, 1d4+1 chacun, touche toujours), Nappe d'huile (huile sur un rang, sauvegarde DEX ou À terre), Sommeil (endort 5d8 PV de créatures, les plus faibles d'abord), Brume (fumée sur un rang), Bouclier (réaction, +5 CA jusqu'au prochain tour), Onde de choc (rang avant ennemi, 2d8 tonnerre, repousse au rang arrière, sauvegarde CON pour moitié).
- Rang 2 : Fracassement (3d8 tonnerre, un rang), Pas brumeux (action bonus : change de rang et se libère d'Entravé), Nuée de lames (un rang, 4d4 au début du tour de chaque créature, 3 rounds), Immobilisation de personne.

**Mécaniste** (gadgets, caractéristique INT)
- N1 : *Bricolage* : à chaque repos long, fabrique `mod INT + 1` gadgets (1 ferraille chacun). *Diagnostic* : identifie machines et implants, expertise en Technologie sur les machines.
- N2 : *Réglage* : améliore 2 objets jusqu'au prochain repos long (arme +1 au toucher et aux dégâts, armure +1 CA, lanterne qui ne s'éteint pas).
- N3 : Voie. *Artilleur* : pose une tourelle (CA 14, 10 PV, tir +5, 1d8, 10 rounds, 1 par repos court). *Greffeur* : peut poser un implant hors table d'opération ; les implants qu'il pose coûtent 20 % d'Humanisme en moins (arrondi au supérieur pour le coût).
- N5 : les dés de dégâts de ses gadgets sont doublés.
- Gadgets : Fumigène (fumée sur un rang, 3 rounds), Bombe à huile (huile sur un rang), Fiole incendiaire (1d6 feu, feu sur un rang), Pile voltaïque (1d8 foudre, électrise), Fusée éclairante (éclaire l'affrontement 10 rounds ; lumière 8 cases sur la carte), Mâchoire (piège, 1d8 + Entravé DD 13).

**Chirurgien**
- N1 : *Trousse* (`3 + mod SAG` utilisations par repos long, action) : arrête une Hémorragie et soigne 1d6 + mod SAG. *Anatomie* : malus des attaques visées réduit de 2 ; +1d4 dégâts sur les attaques visées contre des créatures de chair. *Amputation propre* : ampute sans jet ; la cible perd 1d4 PV au lieu de 2d6 et 4 Humanisme au lieu de 8.
- N2 : *Stimulant* (action bonus, 2 par repos court) : un allié gagne +1d4 aux attaques pendant 3 rounds ou perd l'état Terreur ; il perd 5 Satiété.
- N3 : Voie. *Veilleur* : au repos long, chaque allié sous 50 d'Humanisme regagne 5 de plus. *Vivisecteur* : prélève sur un monstre vaincu (Médecine DD 12) un organe transformable en consommable.
- N5 : *Trousse* soigne 2d6 + mod SAG et retire Infection au premier stade.

## 8. Dons (18)

| Don | Effet |
|-----|-------|
| Robuste (`tough`) | +2 PV par niveau |
| Vigilant (`alert`) | +2 à l'initiative ; il joue normalement pendant un round de Surprise |
| Maître des armes lourdes (`great_weapon_master`) | Option par attaque : -5 au toucher, +10 dégâts (armes à deux mains) |
| Tireur d'élite (`sharpshooter`) | Ignore l'abri partiel ; malus des attaques visées à distance réduit de 2 |
| Bagarreur (`brawler`) | Poings et armes improvisées : 1d4 + FOR ; Lancer un objet en action bonus |
| Mobile (`mobile`) | Changer de rang est gratuit une fois par tour ; +2 aux jets pour Fuir |
| Sentinelle (`sentinel`) | S'interposer ne consomme pas sa réaction une fois par round ; l'ennemi dont il a pris le coup a désavantage à sa prochaine attaque |
| Ambidextre (`dual_wielder`) | Ajoute le mod aux dégâts de la seconde arme ; +1 CA avec deux armes |
| Volonté de fer (`iron_will`) | Chaque perte d'Humanisme par traumatisme est réduite de 2 (minimum 1) |
| Chair avant tout (`flesh_first`) | Regagne 50 % d'Humanisme en plus au repos. Perdu définitivement au premier implant |
| Tolérance au chrome (`chrome_tolerance`) | Chaque implant coûte 2 Humanisme max de moins (minimum 1) |
| Estomac de fer (`iron_stomach`) | Satiété perdue 25 % moins vite ; immunisé à l'intoxication alimentaire |
| Secouriste (`field_medic`) | Relever un allié lui rend 1d6 + 2 PV au lieu de 1 ; Stabiliser en action bonus |
| Coriace (`hardy`) | Avantage aux sauvegardes CON contre mutilation, Hémorragie et Infection |
| Œil de lynx (`keen_eye`) | Pas de désavantage dans un affrontement dans l'obscurité ; voit à 4 cases dans le noir sur la carte |
| Chanceux (`lucky`) | 2 relances de d20 par repos long |
| Beau parleur (`silver_tongue`) | +1 CHA ; son « Souffle » en dialogue donne 1d6 au lieu de 1d4 (voir `COOP.md`) |
| Lecteur des Anciens (`ancient_reader`) | Lit la langue des machines : textes de terminaux lisibles, +2 en Technologie et Histoire sur les vestiges |

## 9. Équipement

Emplacements : main principale, main secondaire, armure, tête, dos, 2 talismans, ceinture (2 objets rapides utilisables en action bonus), plus les 8 emplacements d'implants (`HUMANISME.md`). Un bras perdu désactive la main correspondante.

| Arme | Dégâts | Propriétés |
|------|--------|-----------|
| Dague | 1d4 perforant | simple, finesse, légère, lancer |
| Gourdin | 1d4 contondant | simple, légère |
| Hachette | 1d6 tranchant | simple, légère, lancer |
| Lance | 1d6 perforant (1d8 à deux mains) | simple, lancer, allonge (atteint le rang arrière) |
| Masse | 1d6 contondant | simple |
| Épée courte | 1d6 perforant | finesse, légère |
| Rapière | 1d8 perforant | finesse |
| Épée longue | 1d8 tranchant (1d10 à deux mains) | polyvalente |
| Hache de bataille | 1d12 tranchant | deux mains, lourde |
| Maillet | 2d6 contondant | deux mains, lourde |
| Scie d'os | 1d6 tranchant | simple ; +2 aux attaques visées sur un bras ou une jambe ; sert à amputer |
| Arc court | 1d6 perforant | distance, deux mains |
| Arbalète légère | 1d8 perforant | distance, rechargement (1 tir par tour) |
| Arbalète de poing | 1d6 perforant | distance courte, légère |
| Pistolet à mèche | 1d10 perforant | distance courte, rechargement (action), bruit : alerte la zone |

| Armure | CA | Plafond DEX | Remarque |
|--------|----|-------------|----------|
| Vêtements | 10 | aucun | |
| Cuir | 11 | aucun | légère |
| Cuir clouté | 12 | aucun | légère |
| Chemise de mailles | 13 | +2 | intermédiaire |
| Cuirasse | 14 | +2 | intermédiaire |
| Cotte de mailles | 16 | 0 | lourde, FOR 13, désavantage en Discrétion |
| Bouclier | +2 | | occupe la main secondaire |

Kits de départ (en plus de l'objet d'historique) : chaque personnage reçoit 2 rations, 1 torche, 1 bandage, 10 écus.

| Classe | Kit |
|--------|-----|
| Lame-jurée | Épée longue + bouclier **ou** hache de bataille ; chemise de mailles |
| Forcené | Hache de bataille **ou** 2 hachettes ; cuir |
| Ombre | Épée courte, dague, arbalète de poing + 10 carreaux ; cuir |
| Veneur | Arc court + 20 flèches, épée courte ; cuir clouté |
| Confesseur | Masse, bouclier ; chemise de mailles |
| Occultiste | Bâton (gourdin), dague ; vêtements ; 1 fiole d'huile |
| Mécaniste | Arbalète légère + 10 carreaux, gourdin ; cuir ; 3 ferrailles |
| Chirurgien | Scie d'os, dague ; cuir ; 2 bandages supplémentaires |

## 10. Ancrage, Lien, Tempérament

- **Ancrage** (`anchor`) : un objet personnel choisi à la création (lettre, médaillon, jouet d'enfant, mèche de cheveux, instrument, portrait, alliance, carnet). Au feu de camp, le contempler rend 5 Humanisme (1 fois par repos long). S'il est perdu, donné ou détruit : -10 Humanisme et plus de bonus.
- **Lien** (`bond`) : un autre membre de l'équipe. Au même rang que lui en affrontement, ou à 2 cases de lui sur la carte : +1 aux sauvegardes de Sagesse. Le voir tomber à 0 PV coûte 4 Humanisme au lieu de 2.
- **Tempérament** (`temperament`) : Protecteur, Cynique, Dévot, Curieux, Brutal, Craintif. Sert (a) aux répliques automatiques des compagnons en solo et (b) à gagner de l'Élan : agir selon son tempérament dans un choix marqué rend 1 point d'Élan (1 fois par repos long).
- **Élan** (`resolve`, 0 à 3) : 1 point = relancer un d20 de compétence ou de sauvegarde. Se gagne par les actes humains (voir `HUMANISME.md`).

## 11. Apparence

Le jeu est en 2D : chaque personnage est un sprite converti en glyphes colorés, assemblé par couches (corps, coiffe, dos, arme). L'apparence se règle sur la silhouette, la couleur et les glyphes, pas sur les traits fins du visage.

| Réglage | Options | Identifiant |
|---------|---------|-------------|
| Carrure | 3 (mince, moyenne, massive) | `body` |
| Taille | 3 | `height` |
| Coiffe | 8 (tête nue, capuche, chapeau large, heaume, voile, bandeau, masque à bec, couronne brisée) | `headgear` |
| Dos | 4 (rien, cape courte, cape longue, havresac) | `back` |
| Couleur principale des glyphes | 12 teintes | `color_primary` |
| Couleur secondaire | 12 teintes | `color_secondary` |
| Glyphe signature | 1 caractère parmi 40 (affiché au-dessus de la tête, dans l'interface et sur le curseur en co-op) | `sigil` |
| Marques | 6 (aucune, cicatrice, brûlure, tatouage, œil voilé, mèche blanche) | `mark` |
| Voix | 4 timbres | `voice` |
| Nom, pronom | texte libre (20 caractères), elle / il / iel | `name`, `pronoun` |

L'état du personnage se lit sur son apparence : chaque implant remplace la zone du corps par des glyphes bleu froid (référence : contour bleu du reel 1) ; sous 50 d'Humanisme les glyphes du personnage se teintent de rouge et se mettent à trembler ; un membre perdu disparaît du sprite (carte et écran d'affrontement).

## 12. Équipe de 3 en solo

- Le joueur solo crée **3 personnages complets** (ou choisit parmi les 6 prêts à jouer) et désigne le meneur.
- Un écran de synthèse d'équipe signale sans bloquer : aucun soigneur (Confesseur ou Chirurgien), aucune maîtrise de Technologie, aucune maîtrise de Persuasion ou Tromperie, moins de 2 personnages capables d'attaquer à distance.
- En co-op, chaque joueur crée 1 personnage ; les trois fiches sont visibles de tous pendant la création.
- Les liens se choisissent une fois les trois personnages nommés.

## 13. Format de données

```json
{
  "name": "Ysolde", "pronoun": "she", "lineage": "elf", "background": "plague_doctor",
  "class_id": "surgeon", "level": 1, "path": null,
  "abilities": {"str": 8, "dex": 14, "con": 14, "int": 12, "wis": 17, "cha": 10},
  "skills": ["medicine", "investigation", "insight", "survival", "perception"],
  "feats": ["field_medic"],
  "hp": 10, "hp_max": 10, "ac": 13, "rank": "back",
  "humanism": 100, "humanism_max": 100, "satiety": 100, "resolve": 0,
  "body": {"head": "ok", "torso": "ok", "arm_l": "ok", "arm_r": "ok", "leg_l": "ok", "leg_r": "ok"},
  "implants": {},
  "anchor": "locket", "bond": 2, "temperament": "protector",
  "equipment": {"main_hand": "bone_saw", "off_hand": "dagger", "armor": "leather"},
  "inventory": ["ration", "ration", "torch", "bandage", "bandage", "bandage", "bandage", "bandage"],
  "appearance": {"body": 0, "height": 1, "headgear": "beak_mask", "back": "short_cape",
                 "color_primary": 3, "color_secondary": 7, "sigil": "&", "mark": "scar", "voice": 2}
}
```

Dans cet exemple : scores de base 8, 14, 13, 12, 15, 10 (27 points), +2 en Sagesse, +1 en Constitution.

États de zone possibles : `ok`, `injured`, `lost`, `implant`.

## Questions ouvertes

1. Les cinq lignées proposées conviennent-elles à l'univers (le brief cite les humains et les elfes) ? Faut-il en ajouter ou en retirer ?
2. Les noms de classes sont provisoires. Le créateur veut-il des classes plus proches des noms classiques de D&D (guerrier, voleur, clerc) ?
3. Niveau maximum 10 : suffisant pour la durée de jeu visée ?
4. Un personnage peut-il changer de classe en cours de partie (multiclassage façon D&D) ? Non prévu ici.
5. Le don « Lecteur des Anciens » rend lisibles des textes de lore : accord de l'agent Lore nécessaire sur ce qui est caché derrière.
