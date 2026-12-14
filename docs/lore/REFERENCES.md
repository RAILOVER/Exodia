# Références du rôle lore et storyboard

> Ce que j'ai consulté et ce que j'en retiens pour [LORE_BIBLE.md](LORE_BIBLE.md), [DISCOVERY.md](DISCOVERY.md) et [STORYBOARD.md](STORYBOARD.md).
> Règle : on s'inspire des principes, on ne copie aucun texte, nom, image ou scène.

## 1. Références données par le créateur

| Référence | Consultée comment | Ce que j'en retiens |
|---|---|---|
| Texte du créateur, [docs/BRIEF.md](../BRIEF.md) | Lu en entier | Source de vérité. Tout ce qui est marqué [BRIEF] dans mes documents en vient mot pour mot |
| Les 6 reels ASCII, [docs/references/REFERENCES.md](../references/REFERENCES.md) et les deux planches d'images | Analyse et planches du dépôt | Personnage vu de dos avec un halo ; monde sombre où la lumière porte l'émotion ; rouge et vert en pluie de glyphes ; "l'imagination est le jeu" : ce qu'on ne voit pas nettement fait plus peur. D'où les scènes vues de dos, le rouge réservé et les "glyphes faux" du Démon |
| Image du démon, `docs/references/demon_reference.png` | Regardée | Silhouette longue et pâle, peau craquelée, yeux rouges, grande ombre noire. On garde : pâleur, fissures, yeux rouges, ombre qui déborde. On ne reprend pas les cornes ni les ailes |
| Black Clover, le démon manipulateur : [fiche du personnage](https://blackclover.fandom.com/wiki/Zagred), [page de l'oeuvre](https://en.wikipedia.org/wiki/Black_Clover) | Lecture des résumés | Il ne se bat pas, il fait agir les autres : il prend possession d'un proche du pouvoir, dresse deux peuples l'un contre l'autre, fait porter le crime à un innocent, attend le désespoir d'une victime pour prendre son corps, et patiente des siècles. Sa magie rend réel ce qu'il dit. Transposé dans la section 5.3 de la bible |
| Fear & Hunger : [page de l'oeuvre](https://en.wikipedia.org/wiki/Fear_%26_Hunger) | Fichiers du jeu, téléchargés hors dépôt avec `tools/fetch_fnh_reference.py` (4 935 fichiers) | Voir section 2 |
| Berserk : [page de l'oeuvre](https://en.wikipedia.org/wiki/Berserk_(manga)) | Connaissance de l'oeuvre, résumé | Le plaisir qui se retourne en monstre dès la première page ; le marché avec des puissances qui tiennent parole de la pire façon ; le traumatisme qui marque à vie ; personne ne vient sauver personne. Utilisé pour les cuves (S3) et le ton |
| Matrix : [page de l'oeuvre](https://en.wikipedia.org/wiki/The_Matrix) | Connaissance de l'oeuvre | Les cuves : des corps branchés qui rêvent pendant qu'on les vide. Utilisé pour les Dormeurs |
| Baldur's Gate 3 : [page de l'oeuvre](https://en.wikipedia.org/wiki/Baldur%27s_Gate_3) | Connaissance de l'oeuvre | En co-op, un dialogue appartient à un joueur et les autres regardent ; le monde réagit à la classe et à l'origine. Utilisé pour les "fragments adressés" |

## 2. Fear & Hunger : ce que j'ai regardé dans les fichiers

Consultation seule. Rien n'a été copié dans le dépôt : ni fichier, ni texte, ni image, ni son, ni carte, ni nom propre.

| Fichiers | Ce que j'ai fait | Enseignement |
|---|---|---|
| `www/data/Map*.json` (169 cartes) | Comptage par script des commandes d'événements : textes, choix, conditions, tirages aléatoires | Le lore est dans les lieux : environ 512 000 mots dans les cartes. Répliques de 7 mots en médiane. Variantes de cartes tirées au sort. Tableau complet dans DISCOVERY, section 1 |
| `www/data/CommonEvents.json` | Repérage des événements les plus chargés en texte | Les plus gros blocs sont : parler aux compagnons, les interroger par thème (personnes, lieux, termes), et leurs crises de peur |
| `www/data/Items.json` | Types d'objets, longueur des descriptions, objets qui déclenchent une lecture | 35 textes longs seulement ; descriptions de 12 mots en moyenne ; livres distribués par tirage (courant, rare) ou posés à endroit fixe |
| `www/data/Troops.json` | Présence de texte et de choix en combat | 182 groupes d'ennemis sur 220 ont du texte, 167 ont des choix : on parle pendant le combat |
| `www/data/System.json` | Nombre d'interrupteurs et de variables, noms par familles | 3 443 interrupteurs : le monde se souvient de chaque rencontre ; 6 interrupteurs de fin |
| `www/data/MapInfos.json` | Organisation des cartes | Descente par niveaux, mêmes lieux en version présente et ancienne, cartes de rêve |
| `www/img` | Inventaire des dossiers et des noms de fichiers. Les images sont dans le format empaqueté du moteur ; je ne les ai pas ouvertes | Des portraits existent en de nombreuses variantes d'état du corps : le corps abîmé se voit en permanence. À rapprocher des greffes et de l'Humanisme |
| `www/audio` | Inventaire : 7 musiques, 23 ambiances, 411 bruitages | Très peu de musique, beaucoup d'ambiances et de bruits : le silence et les sons portent le récit. Noté dans le storyboard (colonne Son) |

## 3. Références trouvées par moi

### Lore par fragments

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Dark Souls | [page de l'oeuvre](https://en.wikipedia.org/wiki/Dark_Souls_(video_game)), [étude sur le récit par l'environnement](https://www.intechopen.com/chapters/1225186) | Le joueur pressé reçoit une histoire de surface, celui qui recoupe objets, lieux et PNJ cryptiques trouve la vraie. D'où nos trois couches |
| Fear & Hunger vu par la critique | [article CBR](https://www.cbr.com/fear-hunger-dark-souls-storytelling-indie-game/) | Les salles sont des pièces de puzzle, pas du décor ; le jeu donne autant que le joueur y met |
| SOMA | [page de l'oeuvre](https://en.wikipedia.org/wiki/Soma_(video_game)), [article sur son récit par les décors](https://80.lv/articles/soma-telling-the-story-through-environemnts) | Récit actif (ce qui arrive au joueur) et récit passif (notes, terminaux, lieux), le passif étant facultatif ; rien n'est posé au hasard. Aussi : des machines qui se croient humaines, proche de nos Refaits et Revenus |
| Bloodborne | [page de l'oeuvre](https://en.wikipedia.org/wiki/Bloodborne) | Plus on comprend, plus on voit de choses, et plus on est vulnérable. Inspire le lien entre Humanisme bas et fragments visibles |
| Darkwood | [page de l'oeuvre](https://en.wikipedia.org/wiki/Darkwood) | Horreur vue de haut sans sursauts ; des PNJ dont on ne sait jamais s'ils mentent |
| Disco Elysium | [page de l'oeuvre](https://en.wikipedia.org/wiki/Disco_Elysium) | Les caractéristiques du personnage lui parlent et lui donnent des informations que d'autres n'ont pas : modèle pour les fragments adressés selon la fiche |

### IA, création contre nature, cyberpunk

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| I Have No Mouth, and I Must Scream | [page de l'oeuvre](https://en.wikipedia.org/wiki/I_Have_No_Mouth,_and_I_Must_Scream_(video_game)) | Une IA toute-puissante qui tourmente chacun avec sa propre faute. Modèle pour le Démon qui s'adresse à chaque personnage par sa perte |
| System Shock 2 | [page de l'oeuvre](https://en.wikipedia.org/wiki/System_Shock_2) | Une IA dont on a retiré les limites ; une voix dans les haut-parleurs qui guide et qui ment. Modèle pour la voix de Medusa détournée |
| Signalis | [page de l'oeuvre](https://en.wikipedia.org/wiki/Signalis) | Horreur rétro-futuriste, souvenirs qui se répètent et se dégradent, documents courts et froids d'un régime qui dicte tout |
| Blame! | [page de l'oeuvre](https://en.wikipedia.org/wiki/Blame!) | Une architecture trop grande, construite par des machines qui continuent sans personne. Pour l'échelle du château et les annonces qui tournent à vide |
| Frankenstein | [page de l'oeuvre](https://en.wikipedia.org/wiki/Frankenstein) | Le savant qui recrée la vie et refuse d'en porter la responsabilité |
| La Patte de singe | [page de l'oeuvre](https://en.wikipedia.org/wiki/The_Monkey%27s_Paw) | Le voeu de ramener son enfant, exaucé au mot. C'est exactement la logique d'Exodia |
| Simetierre | [page de l'oeuvre](https://en.wikipedia.org/wiki/Pet_Sematary) | Un père ramène son enfant mort ; ce qui revient a son visage et n'est pas lui |
| Fullmetal Alchemist | [page de l'oeuvre](https://en.wikipedia.org/wiki/Fullmetal_Alchemist) | Recréer un proche en enfreignant la règle de base du monde, et le prix payé en chair et en métal. Proche de notre Humanisme et des greffes |
| Cyberpunk 2077 | [page de l'oeuvre](https://en.wikipedia.org/wiki/Cyberpunk_2077) | Trop d'implants fait perdre l'humanité : principe voisin de notre pente "métal" |

### Folie, traumatisme, ton

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Darkest Dungeon | [page de l'oeuvre](https://en.wikipedia.org/wiki/Darkest_Dungeon) | Le stress des personnages se joue entre eux, par des répliques et des comportements, pas seulement par une barre |
| Hellblade: Senua's Sacrifice | [page de l'oeuvre](https://en.wikipedia.org/wiki/Hellblade:_Senua%27s_Sacrifice) | Des voix que seul le personnage entend, tantôt utiles, tantôt trompeuses |
| Lisa: The Painful | [page de l'oeuvre](https://en.wikipedia.org/wiki/Lisa:_The_Painful) | Violences sexuelles traitées hors champ mais sans ambiguïté ; choix qui coûtent définitivement des membres. Référence pour le traitement de l'agression |
| Pathologic 2 | [page de l'oeuvre](https://en.wikipedia.org/wiki/Pathologic_2) | Une ville qui meurt selon un calendrier ; des factions qui ont chacune une vérité partielle |

## 4. Ce que je n'ai pas fait

- Je n'ai pas ouvert les images ni les sons de Fear & Hunger (format empaqueté du moteur) : mon rôle porte sur la structure du récit. Les rôles rendu et audio en auront plus besoin.
- Je n'ai pas revu les reels en vidéo : l'analyse et les planches du dépôt suffisaient pour le storyboard.
