# Tranche verticale : « Les Portes »

> Rôle : Game design. Contenu exact de la première tranche jouable. Tout ce qui n'est pas listé ici est hors périmètre.
> Les textes de dialogue et les noms sont des **textes de travail** : l'agent Lore les remplace sans toucher à la structure (nœuds, jets, conséquences).

## 1. Objectif et critères de réussite

Prouver en 20 à 30 minutes de jeu, à 3 joueurs en réseau ou en solo, que le cœur du jeu fonctionne : créer un personnage, explorer en suivant un meneur, être interpellé personnellement, se battre en démontant un ennemi, et vivre une cuve.

La tranche est validée si :

1. Trois joueurs sur trois machines rejoignent un salon, créent chacun un personnage et arrivent aux portes.
2. Un joueur seul fait le même parcours avec 3 personnages créés par lui.
3. Le dialogue ciblé vise le bon personnage selon la règle, et les deux témoins voient ses options, son curseur et son dé.
4. Le combat peut être gagné de trois façons différentes au moins (section 6.5).
5. Une cuve peut être vécue de l'intérieur par un joueur pendant que les deux autres choisissent de l'en tirer ou non.
6. L'Humanisme d'au moins un personnage change de palier pendant une partie type.
7. Aucune désynchronisation sur 10 parties complètes.

## 2. Périmètre

| Dans la tranche | Hors tranche |
|-----------------|--------------|
| Niveau 1 uniquement, pas de gain de niveau | Niveaux 2 à 10, Voies |
| 5 lignées, 10 historiques, 6 dons (section 3) | 12 autres dons |
| 4 classes : Lame-jurée, Ombre, Confesseur, Mécaniste | Forcené, Veneur, Occultiste, Chirurgien |
| 1 zone extérieure + 1 salle intérieure | Reste du château |
| 1 type d'ennemi, 1 rencontre | Autres monstres, alerte de zone, renforts |
| 1 dialogue ciblé, 1 Murmure isolé | Pactes longs, PNJ marchands |
| 1 cuve | Autres visions |
| 5 surfaces : eau, huile, feu, sang, liqueur de cuve | Glace, acide, poison, fumée, électrisée |
| Humanisme : paliers, pertes, gains, 1 implant | Emprise complète, Coquille, Séquelles (tirées mais sans effet au-delà du texte) |
| Satiété active, 1 feu de camp | Infection, repos court |
| Salon à 3 par code et par Steam, solo | Arrivée en cours de partie, vote d'équipe |

Les 4 classes retenues couvrent les quatre besoins : contact, discrétion et crochetage, soin et Humanisme, technologie et implant.

## 3. Création de personnage

- Écran complet en 9 étapes (`CHARACTER_SYSTEM.md`, section 2) avec les restrictions ci-dessus.
- Dons disponibles : Robuste, Vigilant, Volonté de fer, Secouriste, Beau parleur, Coriace.
- 4 personnages prêts à jouer (un par classe) accessibles en un clic.
- Co-op : salon de création partagé, les trois fiches visibles, bouton « Prêt » par joueur, l'hôte lance quand les trois sont prêts.
- Solo : 3 créations à la suite, puis écran de synthèse d'équipe et choix du meneur.
- Durée cible : 5 minutes par personnage en création libre, 30 secondes avec un prêt à jouer.

## 4. Plan des lieux

Deux scènes. Dimensions en cases (1 case = 1,5 m).

```
ZONE A : la chaussée et les portes (24 x 40)            N ^

  +------------------------+
  |########[ PORTES ]######|  y 38-40  mur d'enceinte, portes fermées (herse)
  |####[P]..........[T]####|  y 35-37  P = poterne (serrure), T = treuil de la herse (en hauteur, +2)
  |..b.....S.......B.......|  y 28-34  esplanade : S = sentinelle, B = brasero, b = barils (huile, eau)
  |.....~~~~......o........|  y 24-27  ~ = flaque d'eau, o = flaque d'huile
  |===|    PONT    |=======|  y 16-23  pont (4 de large), vide des deux côtés (douves)
  |......c.................|  y 10-15  c = charnier (scène d'horreur)
  |..F.......R.............|  y 4-9    F = feu de camp, R = réfugié (PNJ)
  |..........D.............|  y 0-3    D = départ
  +------------------------+

ZONE B : le corps de garde (12 x 14), derrière les portes

  +------------+
  |....[C].....|  C = cuve (2 x 2), câbles au sol
  |.t..........|  t = table d'opération, 1 implant dessus
  |......x.....|  x = corps d'un envoyé précédent (butin, journal)
  |....[  ]....|  entrée depuis la zone A
  +------------+
```

Éclairage : nuit. Lumière au feu de camp (rayon 4), au brasero (rayon 3) et dans la cuve (lueur rayon 2). Le reste est en pénombre ; le pont et le corps de garde sont dans l'obscurité sans torche.

## 5. Déroulé pas à pas

| # | Lieu | Ce qui se passe | Systèmes prouvés |
|---|------|-----------------|------------------|
| 1 | Départ | Les trois envoyés arrivent. Carton de 3 lignes (texte Lore). Le meneur est le personnage de l'hôte | meneur, cordée, suivi automatique |
| 2 | Feu de camp | Point de sauvegarde. Tutoriel court : Satiété, torche, Ancrage | survie, lumière |
| 3 | Réfugié | **Dialogue ciblé** (section 7) | interpellation, jets, témoins |
| 4 | Charnier | Scène d'horreur `trauma_value` 4 : sauvegarde SAG DD 12, moitié si réussie. Investigation DD 12 : 1 ration et 1 fiole de soin | Humanisme, jet montré, fouille |
| 5 | Pont | Passage étroit dans l'obscurité. Perception passive 12 : on repère la sentinelle avant qu'elle ne repère l'équipe | lumière, discrétion, surprise |
| 6 | Esplanade | **Combat** contre la Sentinelle greffée (section 6), ou évitement | combat, zones, surfaces |
| 7 | Portes | Trois entrées : poterne (Escamotage DD 12, ou clé du réfugié), treuil (Athlétisme DD 15, avantage à deux, ou Technologie DD 12), ou mot de passe obtenu de la sentinelle | interactions, verbes |
| 8 | Corps de garde | Corps de l'envoyé : journal (texte Lore), 2 rations, 1 bandage. Table d'opération : 1 Bras armé posable | butin, implant |
| 9 | Cuve | **Séquence de cuve** (section 8) | Murmure isolé, vision, co-op |
| 10 | Fin | Écran de bilan : Humanisme et palier de chacun, membres perdus, choix faits, temps | bilan |

## 6. Le combat : la Sentinelle greffée

### 6.1 Fiche

Un ancien garde de la porte, à moitié machine. Un seul ennemi, pensé pour être démonté.

| Valeur | |
|--------|---|
| PV | 26 |
| CA | 13 |
| Déplacement | 5 cases |
| Initiative | d4 + 1 |
| Sauvegardes | FOR +2, DEX +1, CON +2, INT -1, SAG +0, CHA -2 |
| Étiquettes | `corrupted`, `can_talk` |
| Effroi à la première vue | 1d6 Humanisme (SAG DD 12 pour moitié) |
| XP | 100 (affichée, sans effet dans la tranche) |

| Zone | PV | Malus pour viser | Détruite |
|------|----|------------------|----------|
| Tête | 7 | -5 | Aveuglée ; ne tire plus |
| Bras droit (lame greffée) | 7 | -3 | Perd Lame et Guillotine |
| Bras gauche (lance-carreaux) | 7 | -3 | Perd Carreau |
| Jambe gauche, jambe droite | 8 chacune | -2 | Une : déplacement 2, CA 11. Deux : À terre en permanence |

| Attaque | Zone source | Toucher | Dégâts | Remarque |
|---------|-------------|---------|--------|----------|
| Lame | bras droit | +4 | 1d8 + 2 tranchant | |
| Carreau | bras gauche | +3, portée 12 | 1d8 perforant | désavantage si un envoyé est adjacent |
| Guillotine | bras droit | +4 | 2d8 + 2 tranchant | **annoncée** un tour avant ; vise un bras ; sauvegarde CON DD 13 ou le bras est Perdu ; au plus 1 fois tous les 3 rounds |
| Coup d'épaule | torse | opposition d'Athlétisme (+4) | pousse de 2 cases | l'utilise si une cible est à 2 cases ou moins du vide |

### 6.2 Comportement

1. Round 1 : Carreau sur la cible la plus éclairée (le porteur de torche).
2. Dès qu'un envoyé est adjacent : annonce Guillotine (« Elle lève sa lame au-dessus de ton bras. ») sur le personnage **au plus de Chrome**, sinon sur celui qui a le moins de PV.
3. Tour suivant : Guillotine si elle est encore légale, sinon Lame.
4. Coup d'épaule dès que la condition est remplie, en priorité sur Lame.
5. Sous 8 PV, elle parle seule : l'action Parler gagne +2 (section 6.4).

### 6.3 Terrain

- Brasero : renversable (Pousser ou Lancer), crée du feu sur 1 case de rayon dans la direction choisie.
- Baril d'huile (1) et flaque d'huile (2 x 2) : inflammables. Baril touché par le feu : 3d6, rayon 2.
- Baril d'eau (1) et flaque d'eau (4 x 1) : éteignent le feu, donnent Trempé.
- Pont : 4 cases de large, vide des deux côtés. Y pousser la sentinelle la tue, mais son butin est perdu.
- Plate-forme du treuil : hauteur +2, donne +2 au toucher à distance.

### 6.4 Lui parler

Action Parler, à 6 cases ou moins, une fois par option :

| Option | Jet | Réussite | Échec |
|--------|-----|----------|-------|
| « Qui t'a postée ici ? » | Persuasion DD 15 | Elle hésite : perd son prochain tour, donne le mot de passe des portes | Rien |
| « Recule. » | Intimidation DD 15 | Elle recule de 3 cases et n'annonce pas de Guillotine ce round | Elle cible celui qui a parlé |
| `[Confesseur]` « Tu as un nom. Dis-le. » | Perspicacité DD 12 | Elle se rend : combat terminé, elle ouvre la herse. Acte humain : +5 Humanisme et +1 Élan pour celui qui parle | Rien |
| `[Mécaniste]` ou `[Machine]` « Arrêt de service. » | Technologie DD 12 | Étourdie 1 round | Rien |

### 6.5 Les façons d'en finir

1. La tuer par les PV (26).
2. La désarmer : les deux bras détruits, elle n'a plus que le Coup d'épaule ; elle se rend au round suivant.
3. La pousser dans le vide depuis le pont.
4. La brûler : huile puis feu (baril : 3d6, moyenne 10,5).
5. La convaincre (option du Confesseur, ou mot de passe).
6. L'éviter : Discrétion de groupe DD 12 par la pénombre de l'ouest, puis crocheter la poterne.

Butin si le corps est accessible : 6 carreaux, 1 ferraille, 8 écus, la clé de la poterne.

### 6.6 Repères d'équilibrage

Équipe type de niveau 1 : 9 à 12 PV chacun, +4 ou +5 au toucher, 1d8 + 3 de dégâts. Contre CA 13, environ 60 % de touche : environ 4,5 dégâts par attaque en moyenne, soit 6 attaques pour tuer par les PV (2 rounds à trois). La sentinelle touche une CA de 15 à 50 % : environ 3,25 dégâts par round avec la Lame. Une Guillotine non évitée fait 11 en moyenne et peut coûter un bras. Cible : le combat dure 3 à 4 rounds ; 1 personnage sur 3 tombe à 0 PV dans une partie sur trois ; un bras est perdu dans une partie sur quatre si l'annonce est ignorée.

## 7. Le dialogue ciblé : le réfugié

Un homme blessé près du feu de camp, qui a fui le château. Il tient une clé.

- **Ciblage** : `class:confessor`, sinon `highest_humanism`, sinon (égalité) le personnage le moins interpellé, sinon `random`. Dans une partie type, tous sont à 100 : la règle d'équité puis le tirage décident, ce qui montre bien que ce n'est pas forcément le meneur.
- **Appel** : il ignore le meneur, pointe l'interpellé du doigt. Texte de travail : « Pas toi. Elle. Toi, tu as encore un visage. »
- DD d'interposition : 12.

| Nœud | Option de l'interpellé | Jet | Résultat |
|------|------------------------|-----|----------|
| N1 | « Que s'est-il passé ici ? » | aucun | Il décrit la sentinelle et son bras-lame (indice : « elle prévient toujours avant de couper »). Vers N2 |
| N1 | `[Médecine DD 10]` Regarder sa plaie | Médecine DD 10 | Réussite : on voit que la plaie est infectée, option de soin débloquée en N2. Échec : il se dérobe. Vers N2 |
| N2 | `[Humain]` Lui donner une ration | aucun, coûte 1 ration | Acte humain : +5 Humanisme, +1 Élan. Il donne la **clé de la poterne** et l'indice du mot de passe (+2 au jet de Persuasion face à la sentinelle) |
| N2 | Le soigner (si débloqué) | 1 bandage | +3 Humanisme. Il donne la clé |
| N2 | `[Persuasion DD 12]` « Donne-nous la clé, tu n'en feras plus rien. » | Persuasion DD 12 | Réussite : clé. Échec : il la serre contre lui, reste l'intimidation ou le départ |
| N2 | `[Intimidation DD 10]` La lui prendre | Intimidation DD 10 | Réussite : clé, -3 Humanisme pour l'interpellé. Échec : il jette la clé dans le feu (perdue) |
| N2 | `[Murmure]` (si palier Fêlé ou pire) « Il est déjà mort. Prends. » | aucun | Clé + ses 2 rations, -8 Humanisme pour l'interpellé, -2 pour chaque témoin |
| N2 | Partir (`default`) | aucun | Rien. Si on l'abandonne alors qu'il a demandé à manger : -5 Humanisme pour l'interpellé |

Les témoins peuvent : donner leur Avis sur une option, Souffler avant le jet de Persuasion ou d'Intimidation, S'interposer (DD 12) pour prendre la main.

## 8. La cuve

### 8.1 Ce qu'on voit de dehors

Une cuve de verre de 2 x 2 cases, pleine d'un liquide lumineux, reliée au mur par des câbles. Une silhouette en glyphes y flotte, immobile, le visage tourné vers le haut ; ses glyphes défilent lentement comme si elle rêvait. Son : respiration lente, bourdonnement. Rien d'explicite n'est montré ni décrit (cadre du brief).

Examiner (Investigation DD 10) : la silhouette porte le même insigne que les envoyés. Elle vit. Elle sourit.

### 8.2 L'appel (Murmure isolé)

- En entrant dans le corps de garde, interpellation `isolated`, ciblage : `lowest_humanism`, sinon `most_chrome`, sinon `random`. `no_interrupt`.
- L'interpellé entend le démon (texte Lore ; intention : une promesse faite sur mesure à partir de son Ancrage, par exemple revoir la personne du médaillon). Les témoins le voient s'arrêter et fixer la cuve ; son texte est brouillé.
- Sauvegarde SAG DD 13 (avantage pour un Elfe, trait de lignée).
  - Réussite : il reste libre. Option : toucher la cuve volontairement.
  - Échec : Charmé. À chacun de ses tours, il avance de 3 cases vers la cuve. Un allié peut le retenir (opposition d'Athlétisme, une action par tour). Nouvelle sauvegarde à la fin de chaque tour.

### 8.3 Dedans

Si un personnage touche la cuve (de force ou de son plein gré), il y est aspiré.

- **Pour lui** : l'écran change. Les glyphes deviennent chauds et dorés, la musique devient douce. Il voit une scène de bonheur construite sur son Ancrage (un lieu calme, une présence aimée en silhouette, une voix). Aucune menace. Une seule interface : deux options, « Rester » et « Se réveiller ».
  - « Se réveiller » : sauvegarde SAG DD 14, +2 par tentative précédente ratée. Il a droit à 1 tentative par tour.
  - « Rester » : passe le tour. La scène s'embellit.
- **Pour les deux autres** (ce qu'ils voient de dehors) : leur compagnon flotte dans la cuve, souriant. Autour de lui, des silhouettes de glyphes sombres se pressent contre le verre de l'intérieur ; le son est étouffé et malsain. Tout reste suggéré : silhouettes, sons, glyphes, sans rien de montré.
- **Compteur** : à chaque tour passé dedans, le personnage perd **3 Humanisme** et 2 PV. Le compteur est visible des témoins seulement (une barre au-dessus de la cuve).

### 8.4 En sortir

| Moyen | Qui | Règle | Conséquence |
|-------|-----|-------|-------------|
| Se réveiller | celui qui est dedans | SAG DD 14 | Sort. Perte totale : 3 par tour passé dedans, minimum 5 |
| Briser le verre | un allié | CA 10, 15 PV | Sort, 1d4 dégâts d'éclats, liqueur de cuve rayon 2 au sol |
| Couper les câbles | un allié | Technologie DD 12 ou 2 attaques (CA 12, 4 PV chacune) | Sort au tour suivant, sans liqueur au sol |
| L'appeler par son Ancrage | un allié au contact du verre | Persuasion DD 12 (avantage si Lien) | Donne l'avantage à son prochain jet pour se réveiller |
| Le laisser | les alliés | aucun | À 5 tours : il sort seul, hébété, -15 Humanisme au total, Séquelle tirée |

À la sortie, celui qui était dedans garde un **souvenir de cuve** : une option `[Murmure]` supplémentaire dans le bilan (« Y retourner »), sans effet dans la tranche mais affichée, pour annoncer la suite.

En solo : le joueur vit la vision avec le personnage aspiré, puis la caméra revient dehors et il joue les deux autres ; les deux vues alternent à chaque tour.

### 8.5 L'implant

Avant ou après la cuve, la table d'opération permet de poser le **Bras armé** trouvé sur place (Médecine ou Technologie DD 13). Obligatoire pour personne ; proposé avec insistance par l'interface si un personnage a perdu un bras contre la sentinelle. Effet : `humanism_max` 85, arme intégrée 1d10. C'est la démonstration du choix central : retrouver son bras, perdre un peu de soi.

## 9. Contenu à produire

| Élément | Quantité |
|---------|----------|
| Scènes | 2 (chaussée et portes, corps de garde) |
| Personnages jouables | 4 classes, 5 lignées, pièces d'apparence de `CHARACTER_SYSTEM.md` section 11 |
| Ennemi | 1 (Sentinelle greffée), 5 zones destructibles visibles sur le modèle |
| PNJ | 1 (réfugié) + 1 silhouette de cuve + 1 corps |
| Dialogues | 1 ciblé (2 nœuds, 8 options), 1 échange de combat (4 options), 1 Murmure isolé |
| Objets | épée longue, bouclier, épée courte, dague, arbalète de poing, masse, arbalète légère, gourdin, cuir, chemise de mailles, ration, torche, bandage, fiole de soin, ferraille, outils de crochetage, clé, Bras armé, 8 Ancrages |
| Surfaces | 5 |
| Objets de décor interactifs | brasero, baril d'huile, baril d'eau, poterne, treuil, herse, feu de camp, charnier, table d'opération, cuve, câbles |
| Écrans | menu, salon, création, synthèse d'équipe, jeu, dialogue avec dé, inventaire, fiche, bilan |
| Sons clés (pour l'agent Audio) | appel du démon, cuve vue de dehors, cuve vue de dedans, annonce de la Guillotine, dé |

## 10. Ordre de construction conseillé

1. Déplacement sur grille, meneur, cordée, suivi automatique, en réseau à 3.
2. Création de personnage (prêts à jouer d'abord, création libre ensuite).
3. Tour par tour, actions communes, sentinelle avec zones.
4. Surfaces et objets de décor de l'esplanade.
5. Système de dialogue avec interpellation, dé montré, gestes des témoins.
6. Humanisme (paliers, pertes, gains) et Satiété.
7. Cuve et table d'opération.
8. Solo : changement de personnage, témoins pilotés par le Tempérament.
9. Bilan et passes d'équilibrage.

## Questions ouvertes

1. La tranche doit-elle montrer le démon lui-même (apparition brève à la fin) ou seulement sa voix ?
2. La vision de cuve promet un bonheur lié à l'Ancrage du personnage. Le créateur veut-il plutôt une vision unique, la même pour tous, liée à l'histoire du scientifique et de sa fille ?
3. Quatre classes sur huit dans la tranche : est-ce le bon choix, ou faut-il l'Occultiste (rites, surfaces) à la place du Mécaniste ?
4. La sentinelle peut couper un bras dès le premier combat. Trop tôt, ou exactement le ton voulu ?
5. Le réfugié peut être dépouillé sur un Murmure. Jusqu'où le joueur peut-il aller envers lui (le tuer) ?
6. Durée visée : 20 à 30 minutes conviennent-elles pour une démo itch.io ?
