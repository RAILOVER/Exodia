# Références du game design

> Rôle : Game design. Pour chaque référence : ce que j'ai étudié, ce que j'en retiens pour nos règles, ce que j'écarte.
> Correction du créateur (`docs/BRIEF.md`) : le jeu est un **RPG 2D comme Fear & Hunger** (cartes en tuiles vues de dessus, sprites, écran de combat), pas de la 3D. Les premières versions de ces documents supposaient une grille tactique libre à la BG3 ; ce n'est plus une décision valable. De BG3 on garde les interactions, pas l'espace.
> Les références visuelles (reels, planches, image du démon) sont analysées par ailleurs dans `docs/references/REFERENCES.md` ; je ne note ici que ce qui touche aux règles.

## 1. Références du brief

### 1.1 Fear & Hunger (fichiers du jeu consultés)

- Page : https://store.steampowered.com/app/1002300/Fear__Hunger/
- Méthode : `python3 tools/fetch_fnh_reference.py`, copie dans `~/fnh-ref`, **hors du dépôt**. Consultation seule : aucun fichier, texte, image, son, carte ni nom propre du jeu n'a été repris. Les règles de nos documents sont réécrites avec nos propres chiffres et notre propre vocabulaire.
- Limite : le serveur a refusé une partie des images (erreurs « trop de requêtes ») ; un second passage a porté la copie à environ 986 Mo. Tous les fichiers de données (`www/data/*.json`) ont été obtenus, et c'est surtout sur eux que porte l'étude ; les dossiers d'images et de sons ont été parcourus.

Fichiers de données étudiés : acteurs, classes, états, système (liste des variables et interrupteurs), ennemis, groupes d'ennemis, compétences, événements communs, cartes (événements).

**Écran de combat et événements (étude refaite après la correction du créateur)**

| Ce que j'ai observé | Ce que nous en faisons |
|---------------------|------------------------|
| Réglage système : combat en vue de face (`sideView` désactivé). Les ennemis sont dessinés face au joueur sur un décor fixe ; l'équipe n'a pas de sprite ni de position à l'écran, seulement ses fenêtres d'état. Aucune case, aucun déplacement pendant le combat | Écran d'affrontement séparé et fixe (`COMBAT_AND_INTERACTIONS.md`, section 1). Nous ajoutons seulement deux rangs par camp (section 3.2), car l'équipe compte trois envoyés |
| Sur les 169 cartes, environ 2 300 pages d'événements lancent un combat, dont environ 2 100 au contact (le joueur touche l'événement ou l'événement touche le joueur) | Exploration en tuiles, combat déclenché par le contact avec un sprite visible ; l'état du lieu passe dans l'affrontement (section 3.1) |
| 220 groupes d'ennemis, environ 2 400 pages d'événements de combat, dont plus de la moitié conditionnelles (numéro du tour, PV d'un ennemi, interrupteur, état d'un personnage) | Les réactions des ennemis et des rencontres spéciales sont des pages conditionnelles : `reactions` avec `when` (`SPECIAL_ENCOUNTERS.md`, section 2.5) |
| Les événements de combat posent des questions et font parler pendant l'affrontement ; certains combats se terminent sans tuer | Base de nos rencontres spéciales, avec en plus les dés montrés de BG3 |

| Ce que j'ai observé dans les données | Ce que nous en faisons |
|--------------------------------------|------------------------|
| Un ennemi est un **groupe de parties** (torse, tête, chaque bras, jambes), chacune étant une cible à part. Détruire une partie pose un état sur l'ensemble et retire des attaques ; la tête est difficile à toucher et peut finir le combat ou aveugler | Zones du corps avec PV propres, malus pour viser, attaques rattachées à une zone (`COMBAT_AND_INTERACTIONS.md`, section 4) |
| Les personnages du joueur perdent des **membres** pour de bon : états distincts pour bras coupé, jambe coupée, fracture, et des variables qui comptent les membres restants | États de zone `ok` / `injured` / `lost`, effets par membre, aucune repousse |
| **Infection** suivie par des compteurs séparés par membre, qui avancent avec le temps jusqu'à la mort ; l'amputation est le remède | Infection en 3 stades sur l'horloge du monde, amputation (section 6 du combat) |
| **Faim** en 5 niveaux d'état, pilotée par un événement commun à seuils ; **peur** en 5 niveaux de la même façon | Satiété 0 à 100 avec 5 paliers ; Humanisme avec 5 paliers |
| De nombreux états de **phobie** attribués au personnage, et des états de terreur, confusion, fascination | Table des Séquelles ; états Terreur et Charmé |
| Événements communs dédiés au **coup dans le dos** avant combat, à la **fuite**, à la **parole en combat** | Embuscade par le dos, action Fuir, action Parler |
| Événements « avant combat » et « après combat », jets de compétence centralisés dans un événement commun | Notre moteur expose des événements (`humanism_changed`, `tier_changed`...) et une formule de jet unique |
| Dans les groupes d'ennemis, les attaques les plus dangereuses sont précédées d'un message : la créature « se prépare » pendant un tour avant de frapper | Attaques annoncées, avec sauvegarde au d20 montré à l'écran (section 5 du combat) |
| Images d'ennemis (522 fichiers) : un même monstre est découpé en images séparées par partie (tête, bras gauche, bras droit, chaque jambe), superposées à l'écran | Le modèle d'un ennemi doit pouvoir cacher chaque zone détruite (demande pour l'agent Art) |
| Sons : 7 musiques seulement, mais 23 ambiances en boucle et plus de 400 bruitages | L'horreur passe par l'ambiance et le bruitage plus que par la musique (note pour l'agent Audio) |
| Plusieurs centaines de variables et d'interrupteurs globaux pour suivre l'état du monde, les relations, la taille de l'équipe | À ne pas imiter : nos données sont portées par la fiche de personnage et la fiche d'ennemi (formats JSON fournis) |
| Soins et nourriture rares, sauvegarde limitée, aucune mise à niveau des ennemis | Règles de rareté (section 9.3 du combat), sauvegarde au feu de camp |

Ce que j'écarte : les morts sans avertissement ni jet (nous annonçons toujours), l'opacité totale des règles (nous montrons les dés et les DD), et tout contenu sexuel explicite (cadre du brief).

### 1.2 Baldur's Gate 3

- Page : https://store.steampowered.com/app/1086940/Baldurs_Gate_3/
- Règles consultées :
  - Mécaniques générales : https://bg3.wiki/wiki/Gameplay_mechanics
  - Création de personnage : https://bg3.wiki/wiki/Character_creation
  - Jets de caractéristique : https://bg3.wiki/wiki/Ability_check
  - Avantage : https://bg3.wiki/wiki/Advantage
  - Initiative : https://bg3.wiki/wiki/Initiative
  - Pousser : https://bg3.wiki/wiki/Shove
  - Sauter : https://bg3.wiki/wiki/Jump
  - Surfaces : https://bg3.wiki/wiki/Surfaces
  - Dialogue : https://bg3.wiki/wiki/Dialogue
  - Multijoueur : https://bg3.wiki/wiki/Multiplayer
  - Dés karmiques : https://bg3.wiki/wiki/Karmic_Dice
  - Jets contre la mort : https://bg3.wiki/wiki/Death_saving_throw

| Ce que je retiens | Où |
|-------------------|----|
| Action, action bonus, réaction | Combat, sections 3.3 et 3.4 |
| Initiative au d4 et alliés consécutifs qui jouent ensemble | Combat, section 3.3 |
| Pousser, Tremper l'arme, Lancer objets et créatures, usage du décor | Combat, sections 3.4 et 7.3, ramenés aux rangs |
| Surfaces et réactions entre éléments | Combat, section 7, une surface par rang |
| Plusieurs solutions à chaque obstacle (parler, se faufiler, forcer, détourner) | Tranche verticale, sections 6.5 et 7 |
| Dé montré à l'écran en dialogue, DD affiché, bonus ajoutés avant le lancer | Combat, section 8.3 |
| Options de dialogue étiquetées par classe, lignée, historique | Combat, section 8.3 |
| Bonus de caractéristique +2 / +1 libres à la création | Fiche, section 3 |
| Les autres joueurs écoutent un dialogue et voient les choix | Co-op, section 3 |

Ce que j'écarte : le déplacement libre, la hauteur, les portées en mètres et le Saut (correction du créateur : pas de grille tactique), les dés karmiques (le jeu doit rester dur), la résurrection, le repos long gratuit, et le fait que le meilleur parleur du groupe puisse prendre tous les dialogues (chez nous, c'est le PNJ qui choisit à qui il parle).

### 1.3 Donjons & Dragons

- SRD 5.1, sous licence CC-BY 4.0 : https://www.dndbeyond.com/srd et https://media.wizards.com/2023/downloads/dnd/SRD_CC_v5.1.pdf
- Retenu : six caractéristiques, achat à 27 points, modificateurs, bonus de maîtrise, compétences, dés de vie, jets de sauvegarde, avantage et désavantage, structure des classes et des dons.
- Point de licence : si des textes du SRD sont repris tels quels dans le jeu, la mention d'attribution CC-BY est à ajouter dans `CREDITS.md` (voir Questions ouvertes). Nos classes et nos dons sont renommés et réécrits.

### 1.4 Poppy Playtime

- Page : https://store.steampowered.com/app/1721470/Poppy_Playtime/
- Citée dans le brief pour l'origine du mal (un adulte qui veut sauver un proche et crée un monstre). Retenu côté règles : les lieux racontent l'histoire par des journaux et des enregistrements trouvés ; un antagoniste qui parle au joueur. Utilisé pour les scènes d'horreur marquées (`trauma_value`) et les Murmures.

### 1.5 Undertale (rencontres spéciales)

- Page : https://store.steampowered.com/app/391540/Undertale/
- Citée par le créateur : « des combats "speciaux" un peu comme dans undertale ou faut pas forcement tuer le monstre ».
- Retenu : un menu d'actions propre à chaque monstre à côté de l'attaque ; épargner devient possible quand on a trouvé ce qui calme ou satisfait le monstre ; les indices sont dans ses répliques et son dessin. Modèle des verbes, des pistes et des indices (`SPECIAL_ENCOUNTERS.md`, section 2).
- Changé : chez nous, épargner rapporte autant d'XP que tuer, les rencontres se jouent à trois avec témoins, et **réussir peut être le piège** (la Belle égarée), ce qui est la marque de l'horreur voulue par le créateur.

### 1.6 Reels du brief (rendu ASCII)

Liens : https://www.instagram.com/reel/DdcO6OMzC2E/ , https://www.instagram.com/reel/Df_JH2FhK_G/ , https://www.instagram.com/reel/Dfv8tyuSaig/ , https://www.instagram.com/reel/Dg5rKcuz56A/ , https://www.instagram.com/reel/DgI-KB2zWoT/ , https://www.instagram.com/reel/DgKlpeizP9L/

Je me suis appuyé sur les planches et l'analyse déjà présentes dans `docs/references/` (je n'ai pas eu besoin de retélécharger les vidéos). Conséquences pour les règles :

| Constat visuel | Décision de design |
|----------------|--------------------|
| Un visage fin est illisible en glyphes ; la silhouette, la couleur et le mouvement se lisent | L'apparence se règle sur carrure, coiffe, cape, couleurs et glyphe signature (fiche, section 11) |
| Le contour bleu froid sur la main du premier reel | Les implants s'affichent en glyphes bleus ; l'Humanisme perdu en rouge |
| Les glyphes peuvent se brouiller, tomber, se recomposer | Hallucinations, texte brouillé des Murmures pour les témoins, vision de cuve |
| Le feu, l'eau et la lumière se lisent très bien en glyphes colorés | Surfaces et niveaux de lumière comme systèmes de jeu centraux |
| Ce qu'on ne voit qu'à moitié laisse imaginer le pire | Obscurité qui ne montre que les glyphes à 1 case ; cuves et scène de la Belle égarée suggérées par silhouettes et sons |
| Les scènes en perspective et isométriques des reels | Traitement d'image seulement, pas une forme de jeu. Le jeu reste en tuiles vues de dessus ; la profondeur vient des couches de glyphes, des ombres et des lumières 2D (correction du créateur) |

## 2. Références que j'ai cherchées

### 2.1 Pour la jauge Humanisme

| Référence | Lien | Ce que j'en retiens |
|-----------|------|---------------------|
| Cyberpunk RED, perte d'Humanité | https://theroleplayersguild.com/articles/cyberpunk-red/cyberware-guides/cpr-humanity-loss-guide | Chaque implant coûte de l'Humanité ; une part de la perte est définitive (baisse du maximum) et l'autre se soigne. C'est le modèle de nos deux valeurs `humanism` et `humanism_max` ; à zéro, le personnage n'est plus jouable |
| Caves of Qud, cybernétique | https://wiki.cavesofqud.com/wiki/Cybernetics et https://store.steampowered.com/app/333640/Caves_of_Qud/ | Implants par emplacement du corps, posés dans un lieu dédié, avec un budget limité. Modèle de nos 8 emplacements et de la table d'opération |
| Darkest Dungeon | https://store.steampowered.com/app/262060/Darkest_Dungeon/ | Combat de face avec des rangs, sans grille : modèle de nos rangs avant et arrière. Le stress monte par l'obscurité, les coups et la vue des alliés qui tombent ; au seuil, le personnage craque et gagne un travers durable ; le repos au camp le fait redescendre. Modèle des Séquelles, de la lumière et de la Veillée |
| Disco Elysium | https://store.steampowered.com/app/632470/Disco_Elysium__The_Final_Cut/ | Des voix intérieures proposent des options de dialogue, utiles et dangereuses. Modèle des options `[Murmure]` |
| World of Horror | https://store.steampowered.com/app/913740/WORLD_OF_HORROR/ | Deux jauges (corps et raison) qui s'usent à chaque événement, choix courts à conséquences. Modèle des scènes d'horreur à valeur fixe |

### 2.2 Pour le combat et la survie

| Référence | Lien | Ce que j'en retiens |
|-----------|------|---------------------|
| Divinity: Original Sin 2 | https://store.steampowered.com/app/435150/Divinity_Original_Sin_2__Definitive_Edition/ | Surfaces combinables et barils ; en co-op, celui qui ouvre une conversation la mène et les autres peuvent l'écouter. Point de départ de nos surfaces et de nos témoins |
| Look Outside | https://store.steampowered.com/app/3373660/Look_Outside/ | Horreur de survie au tour par tour dans la lignée de Fear & Hunger, plus lisible : ressources comptées, rencontres qu'on peut souvent résoudre en parlant. Modèle pour les issues sans combat |
| LISA: The Painful | https://store.steampowered.com/app/335670/LISA_The_Painful/ | Choix qui coûtent un membre ou un compagnon, pertes définitives, dépendance à une drogue. Modèle du coût des consommables qui remontent l'Humanisme |
| Darkwood | https://store.steampowered.com/app/274520/Darkwood/ | La lumière est la ressource ; ce qui est hors du cône de vue n'existe pas à l'écran. Modèle de nos règles de lumière et de torche |
| SKALD: Against the Black Priory | https://store.steampowered.com/app/1069160/SKALD_Against_the_Black_Priory/ | RPG d'horreur en équipe, règles proches de D&D, rendu rétro volontairement pauvre. Preuve qu'une fiche complète tient dans une interface minimale |

### 2.3 Pour le co-op et le réseau

| Référence | Lien | Ce que j'en retiens |
|-----------|------|---------------------|
| Baldur's Gate 3, multijoueur | https://bg3.wiki/wiki/Multiplayer | Écoute des dialogues à plusieurs, vote indicatif des autres joueurs. Modèle du geste Avis |
| Multijoueur haut niveau de Godot | https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html | Modèle hôte autoritaire et appels distants : nos tableaux de messages (`COOP.md`, section 9) sont écrits pour s'y brancher |
| GodotSteam | https://godotsteam.com/ | Salons et invitations Steam, prévu par le cadre du chef d'équipe |

## 3. Ce qui nous distingue des références

1. **Le PNJ choisit à qui il parle.** Ni BG3 ni Fear & Hunger ne le font de façon systématique. C'est la demande du brief et le pilier du co-op.
2. **L'Humanisme a deux pentes** : se briser (rattrapable par les autres) ou devenir machine (définitif). Les jeux étudiés n'ont qu'une des deux.
3. **La mutilation mène à l'implant, l'implant mène au démon.** Les trois systèmes (membres, implants, Humanisme) forment une seule boucle.
4. **Dureté lisible.** La violence de Fear & Hunger, mais avec les dés et les DD montrés comme dans BG3 : on sait toujours pourquoi on a perdu.
5. **Réussir peut être le piège.** Les rencontres spéciales empruntent la forme d'Undertale, mais un jet réussi peut tuer.
6. **Les trois vivent ou perdent ensemble.** Une seule mort est la défaite de toute l'équipe : ni Fear & Hunger ni BG3 n'imposent cela, et c'est ce qui rend chaque choix d'un joueur important pour les deux autres.

## Questions ouvertes

1. Souhaite-t-on citer le SRD 5.1 (CC-BY 4.0) dans `CREDITS.md` par précaution, même si nos textes sont réécrits ?
2. Y a-t-il d'autres jeux que le créateur veut voir étudiés pour le co-op à 3 (par exemple des jeux d'horreur coopératifs en temps réel) ?
