# Tranche verticale : « Les Portes »

> Rôle : Game design. Contenu exact de la première tranche jouable. Tout ce qui n'est pas listé ici est hors périmètre.
> Forme du jeu : RPG 2D comme Fear & Hunger. Cartes en tuiles vues de dessus, sprites convertis en glyphes, écran d'affrontement séparé (`COMBAT_AND_INTERACTIONS.md`, section 1). Pas de 3D, pas de grille tactique en combat.
> Règle du créateur : si un des trois envoyés meurt, les trois perdent ; retour à la dernière sauvegarde.
> Les textes de dialogue et les noms sont des **textes de travail** : l'agent Lore les remplace sans toucher à la structure (nœuds, jets, conséquences).

## 1. Objectif et critères de réussite

Prouver en 20 à 30 minutes de jeu, à 3 joueurs en réseau ou en solo, que le cœur du jeu fonctionne : créer un personnage, explorer en suivant un meneur, être interpellé personnellement, se battre en démontant un ennemi, traverser une rencontre spéciale où réussir un jet peut tuer, et vivre une cuve. Les trois envoyés doivent en sortir vivants.

La tranche est validée si :

1. Trois joueurs sur trois machines rejoignent un salon, créent chacun un personnage et arrivent aux portes.
2. Un joueur seul fait le même parcours avec 3 personnages créés par lui.
3. Le dialogue ciblé vise le bon personnage selon la règle, et les deux témoins voient ses options, son curseur et son dé.
4. Le combat classique peut être gagné de trois façons différentes au moins (section 6.5).
5. Une cuve peut être vécue de l'intérieur par un joueur pendant que les deux autres choisissent de l'en tirer ou non.
6. L'Humanisme d'au moins un personnage change de palier pendant une partie type.
7. La rencontre spéciale de la Belle égarée (section 7) peut finir de ses quatre façons (passer, épargner, combattre, piège), et son piège montre la scène suggérée puis la décapitation aux trois joueurs.
8. Toute mort d'un envoyé (piège, combat, faim) arrête la partie pour les trois, affiche l'écran de défaite commun et recharge le feu de camp, sans désynchronisation.
9. Aucune désynchronisation sur 10 parties complètes.

## 2. Périmètre

| Dans la tranche | Hors tranche |
|-----------------|--------------|
| Niveau 1 uniquement, pas de gain de niveau | Niveaux 2 à 10, Voies |
| 5 lignées, 10 historiques, 6 dons (section 3) | 12 autres dons |
| 4 classes : Lame-jurée, Ombre, Confesseur, Mécaniste | Forcené, Veneur, Occultiste, Chirurgien |
| 1 zone extérieure + 1 salle intérieure | Reste du château |
| 1 combat classique (Sentinelle greffée), 1 rencontre spéciale (Belle égarée), la cuve jouée en rencontre spéciale | Autres monstres et rencontres, alerte de zone, renforts |
| 1 dialogue ciblé, 1 Murmure isolé | Pactes longs, PNJ marchands |
| 1 cuve | Autres visions |
| 5 surfaces : eau, huile, feu, sang, liqueur de cuve | Glace, acide, poison, fumée, électrisée |
| Humanisme : paliers, pertes, gains, 1 implant | Emprise complète, Coquille, Séquelles (tirées mais sans effet au-delà du texte) |
| Défaite commune à la première mort, rechargement du feu de camp | |
| Satiété active, 1 feu de camp | Infection, repos court |
| Salon à 3 par code et par Steam, solo | Arrivée en cours de partie, vote d'équipe |

Les 4 classes retenues couvrent les quatre besoins : contact, discrétion et crochetage, soin et Humanisme, technologie et implant.

## 3. Création de personnage

- Écran complet en 9 étapes (`CHARACTER_SYSTEM.md`, section 2) avec les restrictions ci-dessus.
- Les 17 compétences sont disponibles, dont Séduction : la rencontre de la section 7 doit pouvoir être tentée par n'importe quel personnage.
- Dons disponibles : Robuste, Vigilant, Volonté de fer, Secouriste, Beau parleur, Coriace.
- 4 personnages prêts à jouer (un par classe) accessibles en un clic.
- Co-op : salon de création partagé, les trois fiches visibles, bouton « Prêt » par joueur, l'hôte lance quand les trois sont prêts.
- Solo : 3 créations à la suite, puis écran de synthèse d'équipe et choix du meneur.
- Durée cible : 5 minutes par personnage en création libre, 30 secondes avec un prêt à jouer.

## 4. Plan des lieux

Deux cartes en tuiles vues de dessus. Une case est une tuile, un pas de sprite. Les cartes servent à l'exploration ; un contact avec un ennemi ou une rencontre ouvre l'écran d'affrontement, dont le décor reprend le lieu du contact (section 6.3).

```
ZONE A : la chaussée et les portes (24 x 40)            N ^

  +------------------------+
  |########[ PORTES ]######|  y 38-40  mur d'enceinte, portes fermées (herse)
  |####[P]..........[T]####|  y 35-37  P = poterne (serrure), T = treuil de la herse sur une plate-forme
  |..b.....S.......B.......|  y 28-34  esplanade : S = sentinelle, B = brasero, b = barils (huile, eau)
  |.....~~~~......o........|  y 24-27  ~ = flaque d'eau, o = flaque d'huile
  |===|    PONT    |=======|  y 16-23  pont (4 de large), vide des deux côtés (douves)
  |......c..........k.....L|  y 10-15  c = charnier ; sentier est : k = trois corps sans tête, L = la Belle égarée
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

Éclairage : nuit. Lumière au feu de camp (rayon 4), au brasero (rayon 3), autour de la Belle égarée (rayon 2, la seule lumière du sentier est) et dans la cuve (lueur rayon 2). Lumières 2D, ombres portées par couches de glyphes. Le reste est en pénombre ; le pont et le corps de garde sont dans l'obscurité sans torche.

## 5. Déroulé pas à pas

| # | Lieu | Ce qui se passe | Systèmes prouvés |
|---|------|-----------------|------------------|
| 1 | Départ | Les trois envoyés arrivent. Carton de 3 lignes (texte Lore). Le meneur est le personnage de l'hôte | meneur, cordée, suivi automatique |
| 2 | Feu de camp | Point de sauvegarde. Tutoriel court : Satiété, torche, Ancrage | survie, lumière |
| 3 | Réfugié | **Dialogue ciblé** (section 8) | interpellation, jets, témoins |
| 4 | Charnier | Scène d'horreur `trauma_value` 4 : sauvegarde SAG DD 12, moitié si réussie. Investigation DD 12 : 1 ration et 1 fiole de soin | Humanisme, jet montré, fouille |
| 5 | Sentier est (facultatif, signalé par sa lumière et des pleurs audibles depuis le charnier) | **Rencontre spéciale** : la Belle égarée (section 7). Le feu de camp est à moins d'une minute de marche | rencontre spéciale, Séduction, témoins, défaite commune |
| 6 | Pont | Passage étroit dans l'obscurité. Perception passive 12 : on repère la sentinelle avant qu'elle ne repère l'équipe | lumière, discrétion, surprise |
| 7 | Esplanade | **Combat classique** contre la Sentinelle greffée (section 6), ou évitement | écran d'affrontement, rangs, zones, surfaces |
| 8 | Portes | Trois entrées : poterne (Escamotage DD 12, ou clé du réfugié), treuil (Athlétisme DD 15, avantage à deux, ou Technologie DD 12), ou mot de passe obtenu de la sentinelle | interactions, verbes |
| 9 | Corps de garde | Corps de l'envoyé : journal (texte Lore), 2 rations, 1 bandage. Table d'opération : 1 Bras armé posable | butin, implant |
| 10 | Cuve | **Séquence de cuve**, jouée comme une rencontre spéciale (section 9) | Murmure isolé, vision, co-op |
| 11 | Fin | Écran de bilan : Humanisme et palier de chacun, membres perdus, choix faits, temps | bilan |

## 6. Le combat : la Sentinelle greffée

### 6.1 Fiche

Un ancien garde de la porte, à moitié machine. Un seul ennemi, pensé pour être démonté.

| Valeur | |
|--------|---|
| PV | 26 |
| CA | 13 |
| Rang | avant |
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
| Jambe gauche, jambe droite | 8 chacune | -2 | Une : CA 11, ne peut plus changer de rang ni poursuivre une équipe qui fuit. Deux : À terre en permanence |

| Attaque | Zone source | Toucher | Dégâts | Remarque |
|---------|-------------|---------|--------|----------|
| Lame | bras droit | +4 | 1d8 + 2 tranchant | |
| Carreau | bras gauche | +3, n'importe quel rang | 1d8 perforant | désavantage si un envoyé debout tient le rang avant face à elle |
| Guillotine | bras droit | +4 | 2d8 + 2 tranchant | **annoncée** un tour avant ; vise un bras ; sauvegarde CON DD 13 ou le bras est Perdu ; au plus 1 fois tous les 3 rounds |
| Coup d'épaule | torse | opposition d'Athlétisme (+4) | la cible passe au rang arrière et tombe À terre | sur le pont seulement : la cible glisse au bord, sauvegarde DEX DD 12 ou elle pend au-dessus du vide (Entravée, 1d6 contondant) jusqu'à ce qu'un allié l'Aide ; jamais de chute mortelle |

### 6.2 Comportement

1. Round 1 : Carreau sur la cible la plus éclairée (le porteur de torche).
2. Dès qu'un envoyé tient le rang avant : annonce Guillotine (« Elle lève sa lame au-dessus de ton bras. ») sur le personnage **au plus de Chrome**, sinon sur celui qui a le moins de PV.
3. Tour suivant : Guillotine si elle est encore légale, sinon Lame.
4. Sur le pont, Coup d'épaule une fois tous les 2 rounds, en priorité sur Lame.
5. Elle ne frappe jamais un envoyé À terre tant qu'un autre est debout : dans la tranche, une mort au premier combat doit rester rare (cible : moins de 5 % des parties).
6. Sous 8 PV, elle parle seule : l'action Parler gagne +2 (section 6.4).

### 6.3 Décor de l'affrontement

L'écran d'affrontement reprend le lieu où le contact a eu lieu sur la carte, et l'état de ce lieu (`COMBAT_AND_INTERACTIONS.md`, sections 3.1 et 7.3). Deux décors :

**Esplanade** (contact sur l'esplanade, cas normal)

- Brasero, côté ennemi : renversable (Pousser ou Lancer) ; pose du feu sur le rang ennemi.
- Baril d'huile, côté équipe : Lancer pose de l'huile sur un rang ; touché par le feu, il explose : 3d6 au rang visé (sauvegarde DEX DD 13 pour moitié).
- Flaque d'huile sur le rang de la Sentinelle si l'équipe a renversé le baril d'huile **sur la carte** avant le contact.
- Baril d'eau, côté équipe : éteint le feu d'un rang, donne Trempé.
- Plate-forme du treuil : un envoyé monté dessus **sur la carte** avant le contact commence au rang arrière avec +2 au toucher à distance.

**Pont** (contact sur le pont)

- Vide des deux côtés. Pousser réussi au rang avant, option « élément de décor dangereux » : la Sentinelle tombe et meurt, son butin est perdu.
- Pas de brasero, pas de baril. L'obscurité y est totale sans torche (`COMBAT_AND_INTERACTIONS.md`, section 7.4).

### 6.4 Lui parler

Agir > Parler, depuis n'importe quel rang, une fois par option (`COMBAT_AND_INTERACTIONS.md`, section 8.4) :

| Option | Jet | Réussite | Échec |
|--------|-----|----------|-------|
| « Qui t'a postée ici ? » | Persuasion DD 15 | Elle hésite : perd son prochain tour, donne le mot de passe des portes | Rien |
| « Recule. » | Intimidation DD 15 | Elle passe au rang arrière : plus d'attaque au contact, et pas d'annonce de Guillotine ce round | Elle cible celui qui a parlé |
| `[Confesseur]` « Tu as un nom. Dis-le. » | Perspicacité DD 12 | Elle se rend : combat terminé, elle ouvre la herse. Acte humain : +5 Humanisme et +1 Élan pour celui qui parle | Rien |
| `[Mécaniste]` ou `[Machine]` « Arrêt de service. » | Technologie DD 12 | Étourdie 1 round | Rien |

### 6.5 Les façons d'en finir

1. La tuer par les PV (26).
2. La désarmer : les deux bras détruits, elle n'a plus que le Coup d'épaule ; elle se rend au round suivant.
3. La pousser dans le vide, si l'affrontement a lieu sur le pont.
4. La brûler : huile puis feu (baril : 3d6, moyenne 10,5).
5. La convaincre (option du Confesseur, ou mot de passe).
6. L'éviter : Discrétion de groupe DD 12 par la pénombre de l'ouest, puis crocheter la poterne.

Butin si le corps est accessible : 6 carreaux, 1 ferraille, 8 écus, la clé de la poterne.

### 6.6 Repères d'équilibrage

Équipe type de niveau 1 : 9 à 12 PV chacun, +4 ou +5 au toucher, 1d8 + 3 de dégâts. Contre CA 13, environ 60 % de touche : environ 4,5 dégâts par attaque en moyenne, soit 6 attaques pour tuer par les PV (2 rounds à trois). La sentinelle touche une CA de 15 à 50 % : environ 3,25 dégâts par round avec la Lame. Une Guillotine non évitée fait 11 en moyenne et peut coûter un bras. Cible : le combat dure 3 à 4 rounds ; 1 personnage sur 3 tombe à 0 PV dans une partie sur trois ; un bras est perdu dans une partie sur quatre si l'annonce est ignorée ; une mort (donc une défaite commune) dans moins de 5 % des parties.

## 7. La rencontre spéciale : la Belle égarée

Règles complètes : `SPECIAL_ENCOUNTERS.md`, section 3 (pistes, verbes, indices, piège, fiche de la Mariée-mante). C'est l'exemple du créateur, mot pour mot : « une femme super jolie qui est perdu y'a un des joueurs qui se lancent dans le dialogue avec ses points de seduction et essaye de la draguer, si il y arrive ils commecent a copuler devant les deux autres joueurs et se fait trancher la tete devant eux, ils perdent ».

- **Placement** : au bout du sentier est (L sur le plan), un cul-de-sac. Sa lumière se voit et ses pleurs s'entendent depuis le charnier. Les trois corps sans tête (k) sont sur le sentier, 6 cases avant elle, visibles avec une torche : c'est l'indice sans jet.
- **Appel** : quand un envoyé arrive à 2 cases d'elle, l'écran d'affrontement s'ouvre en mode rencontre spéciale (décor : arbres morts, son halo). Elle lève les yeux vers un seul envoyé (ciblage `highest:cha`, sinon `random`) et lui demande son chemin. Tout envoyé peut ensuite choisir L'aborder ; le premier qui réussit devient l'engagé, les deux autres sont ses témoins.
- **Écran** : menu Agir en premier, trois jauges de glyphes sans nom (Désir, Doute, Pitié), dé montré à tous, gestes des témoins (Avis, Souffle, Retenue, S'interposer).
- **Piège** : deux jets de Séduction réussis (L'aborder DD 10, La charmer DD 13). Scène suggérée (silhouettes de glyphes qui se rejoignent, sons, coupe au noir), puis décapitation montrée devant les deux témoins, puis écran de défaite commun et retour au feu de camp (étape 2), à moins d'une minute de marche. Les corps et les indices sont au même endroit au deuxième essai.
- **Autres fins** : passer son chemin ; Pitié (2 rations données) ; Doute, puis combat contre la Mariée-mante sur l'écran d'affrontement ; la tuer.
- **Équilibrage** : avec Séduction +5, les deux jets réussissent dans environ 50 % des cas (0,8 x 0,65). Une équipe qui drague sans regarder meurt donc une fois sur deux : c'est voulu. Cible de test : au moins 3 équipes sur 4 qui y sont mortes trouvent une autre issue au deuxième essai.

## 8. Le dialogue ciblé : le réfugié

Un homme blessé près du feu de camp, qui a fui le château. Il tient une clé.

- **Ciblage** : `class:confessor`, sinon `highest_humanism`, sinon (égalité) le personnage le moins interpellé, sinon `random`. Dans une partie type, tous sont à 100 : la règle d'équité puis le tirage décident, ce qui montre bien que ce n'est pas forcément le meneur.
- **Appel** : il ignore le meneur, pointe l'interpellé du doigt. Texte de travail : « Pas toi. Elle. Toi, tu as encore un visage. »
- DD d'interposition : 12.

| Nœud | Option de l'interpellé | Jet | Résultat |
|------|------------------------|-----|----------|
| N1 | « Que s'est-il passé ici ? » | aucun | Il décrit la sentinelle et son bras-lame (indice : « elle prévient toujours avant de couper »), puis ajoute : « Si tu entends pleurer sur le sentier, n'y va pas. » Vers N2 |
| N1 | `[Médecine DD 10]` Regarder sa plaie | Médecine DD 10 | Réussite : on voit que la plaie est infectée, option de soin débloquée en N2. Échec : il se dérobe. Vers N2 |
| N2 | `[Humain]` Lui donner une ration | aucun, coûte 1 ration | Acte humain : +5 Humanisme, +1 Élan. Il donne la **clé de la poterne** et l'indice du mot de passe (+2 au jet de Persuasion face à la sentinelle) |
| N2 | Le soigner (si débloqué) | 1 bandage | +3 Humanisme. Il donne la clé |
| N2 | `[Persuasion DD 12]` « Donne-nous la clé, tu n'en feras plus rien. » | Persuasion DD 12 | Réussite : clé. Échec : il la serre contre lui, reste l'intimidation ou le départ |
| N2 | `[Intimidation DD 10]` La lui prendre | Intimidation DD 10 | Réussite : clé, -3 Humanisme pour l'interpellé. Échec : il jette la clé dans le feu (perdue) |
| N2 | `[Murmure]` (si palier Fêlé ou pire) « Il est déjà mort. Prends. » | aucun | Clé + ses 2 rations, -8 Humanisme pour l'interpellé, -2 pour chaque témoin |
| N2 | Partir (`default`) | aucun | Rien. Si on l'abandonne alors qu'il a demandé à manger : -5 Humanisme pour l'interpellé |

Les témoins peuvent : donner leur Avis sur une option, Souffler avant le jet de Persuasion ou d'Intimidation, S'interposer (DD 12) pour prendre la main.

## 9. La cuve

### 9.1 Ce qu'on voit de dehors

Une cuve de verre de 2 x 2 cases, pleine d'un liquide lumineux, reliée au mur par des câbles. Une silhouette en glyphes y flotte, immobile, le visage tourné vers le haut ; ses glyphes défilent lentement comme si elle rêvait. Son : respiration lente, bourdonnement. Rien d'explicite n'est montré ni décrit (cadre du brief).

Examiner (Investigation DD 10) : la silhouette porte le même insigne que les envoyés. Elle vit. Elle sourit.

### 9.2 L'appel (Murmure isolé)

- En entrant dans le corps de garde, interpellation `isolated`, ciblage : `lowest_humanism`, sinon `most_chrome`, sinon `random`. `no_interrupt`.
- L'interpellé entend le démon (texte Lore ; intention : une promesse faite sur mesure à partir de son Ancrage, par exemple revoir la personne du médaillon). Les témoins le voient s'arrêter et fixer la cuve ; son texte est brouillé.
- Sauvegarde SAG DD 13 (avantage pour un Elfe, trait de lignée).
  - Réussite : il reste libre. Option : toucher la cuve volontairement.
  - Échec : Charmé. La rencontre spéciale de la cuve s'ouvre (`SPECIAL_ENCOUNTERS.md`, section 4). Il marche vers le verre et le touche à la fin du round 2, sauf si un allié le retient (opposition d'Athlétisme, une action par round). Nouvelle sauvegarde à la fin de chacun de ses tours.

### 9.3 Dedans

Si un personnage touche la cuve (de force ou de son plein gré), il y est aspiré.

- **Pour lui** : l'écran change. Les glyphes deviennent chauds et dorés, la musique devient douce. Il voit une scène de bonheur construite sur son Ancrage (un lieu calme, une présence aimée en silhouette, une voix). Aucune menace. Une seule interface : deux options, « Rester » et « Se réveiller ».
  - « Se réveiller » : sauvegarde SAG DD 14, +2 par tentative précédente ratée. Il a droit à 1 tentative par round.
  - « Rester » : passe le round. La scène s'embellit, il regagne 2 PV qui seront repris à la sortie.
- **Pour les deux autres** (ce qu'ils voient de dehors) : leur compagnon flotte dans la cuve, souriant. Autour de lui, des silhouettes de glyphes sombres se pressent contre le verre de l'intérieur ; le son est étouffé et malsain. Tout reste suggéré : silhouettes, sons, glyphes, sans rien de montré.
- **Compteur** : à chaque round passé dedans, le personnage perd **3 Humanisme** et 2 PV. C'est la piste Sommeil, visible des témoins seulement (une jauge au-dessus de la cuve). La cuve ne tue pas : à 1 PV, elle cesse de prendre des PV.

### 9.4 En sortir

| Moyen | Qui | Règle | Conséquence |
|-------|-----|-------|-------------|
| Se réveiller | celui qui est dedans | SAG DD 14 | Sort. Perte totale : 3 par round passé dedans, minimum 5 |
| Briser le verre | un allié | CA 10, 15 PV | Sort, 1d4 dégâts d'éclats, liqueur de cuve au sol, sur le rang de l'équipe |
| Couper les câbles | un allié | Technologie DD 12 ou 2 attaques (CA 12, 4 PV chacune) | Sort au tour suivant, sans liqueur au sol |
| L'appeler par son Ancrage | un allié au contact du verre | Persuasion DD 12 (avantage si Lien) | Donne l'avantage à son prochain jet pour se réveiller |
| Le laisser | les alliés | aucun | À 5 rounds : il sort seul, PV à 1, hébété, -15 Humanisme au total, Séquelle tirée |

À la sortie, celui qui était dedans garde un **souvenir de cuve** : une option `[Murmure]` supplémentaire dans le bilan (« Y retourner »), sans effet dans la tranche mais affichée, pour annoncer la suite.

En solo : le joueur vit la vision avec le personnage aspiré, puis la caméra revient dehors et il joue les deux autres ; les deux vues alternent à chaque round.

### 9.5 L'implant

Avant ou après la cuve, la table d'opération permet de poser le **Bras armé** trouvé sur place (Médecine ou Technologie DD 13). Obligatoire pour personne ; proposé avec insistance par l'interface si un personnage a perdu un bras contre la sentinelle. Effet : `humanism_max` 85, arme intégrée 1d10. C'est la démonstration du choix central : retrouver son bras, perdre un peu de soi.

## 10. Contenu à produire

| Élément | Quantité |
|---------|----------|
| Cartes en tuiles | 2 (chaussée et portes avec le sentier est, corps de garde) |
| Décors d'affrontement | 4 (esplanade, pont, sentier, corps de garde pour la cuve) |
| Personnages jouables | 4 classes, 5 lignées, pièces d'apparence de `CHARACTER_SYSTEM.md` section 11 |
| Ennemis | Sentinelle greffée et Mariée-mante, chacune en 5 parties de sprite séparées (une par zone destructible) |
| PNJ | réfugié, Belle égarée, silhouette de cuve, corps de l'envoyé, 3 corps sans tête |
| Dialogues | 1 ciblé (2 nœuds, 8 options), 1 échange de combat (4 options), 1 Murmure isolé, 1 rencontre spéciale (8 verbes, 6 indices) |
| Objets | épée longue, bouclier, épée courte, dague, arbalète de poing, masse, arbalète légère, gourdin, cuir, chemise de mailles, ration, torche, bandage, fiole de soin, ferraille, outils de crochetage, clé, Bras armé, 8 Ancrages |
| Surfaces | 5 |
| Objets de décor interactifs | brasero, baril d'huile, baril d'eau, poterne, treuil, herse, feu de camp, charnier, table d'opération, cuve, câbles |
| Écrans | menu, salon, création, synthèse d'équipe, carte, affrontement (combat classique et rencontre spéciale), dialogue avec dé, inventaire, fiche, défaite commune, bilan |
| Sons clés (pour l'agent Audio) | appel du démon, cuve vue de dehors, cuve vue de dedans, annonce de la Guillotine, dé, pleurs et rire de la Belle égarée, scène suggérée (sons étouffés), décapitation |

## 11. Ordre de construction conseillé

1. Carte en tuiles vue de dessus, sprites en glyphes, meneur, cordée, suivi automatique, en réseau à 3.
2. Création de personnage (prêts à jouer d'abord, création libre ensuite).
3. Écran d'affrontement au tour par tour : rangs, actions communes, sentinelle en parties séparées, défaite commune et rechargement.
4. Surfaces et objets de décor de l'esplanade.
5. Système de dialogue avec interpellation, dé montré, gestes des témoins.
6. Humanisme (paliers, pertes, gains) et Satiété.
7. Rencontres spéciales (pistes, verbes, indices, témoins) : la Belle égarée, puis la cuve. Table d'opération.
8. Solo : changement de personnage, témoins pilotés par le Tempérament.
9. Bilan et passes d'équilibrage.

## Questions ouvertes

1. La tranche doit-elle montrer le démon lui-même (apparition brève à la fin) ou seulement sa voix ?
2. La vision de cuve promet un bonheur lié à l'Ancrage du personnage. Le créateur veut-il plutôt une vision unique, la même pour tous, liée à l'histoire du scientifique et de sa fille ?
3. Quatre classes sur huit dans la tranche : est-ce le bon choix, ou faut-il l'Occultiste (rites, surfaces) à la place du Mécaniste ?
4. La sentinelle peut couper un bras dès le premier combat. Trop tôt, ou exactement le ton voulu ?
5. Le réfugié peut être dépouillé sur un Murmure. Jusqu'où le joueur peut-il aller envers lui (le tuer) ?
6. Durée visée : 20 à 30 minutes conviennent-elles pour une démo itch.io ?
7. La Belle égarée est dans la démo publique : faut-il un avertissement de contenu au lancement (sexualité suggérée, décapitation montrée) pour itch.io et Steam ?
8. La Belle égarée est facultative (cul-de-sac). Le créateur veut-il qu'elle soit sur le chemin obligé, pour que toutes les équipes la rencontrent ?
