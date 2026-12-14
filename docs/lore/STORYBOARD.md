# Storyboard et découpage en zones

> Histoire : [LORE_BIBLE.md](LORE_BIBLE.md). Distribution des fragments : [DISCOVERY.md](DISCOVERY.md).
> Rendu : jeu 2D de type RPG (cartes en tuiles vues de dessus, sprites, écran de combat) habillé en glyphes ASCII colorés sur fond noir, avec une impression de relief sans vraie 3D (voir `docs/BRIEF.md` et `docs/references/REFERENCES.md`). Ce document décrit ce qu'on doit voir et entendre ; le choix des glyphes, des shaders et des sons appartient aux équipes rendu et audio.
> **[BRIEF]** = demandé par le créateur. Le reste est une proposition de mise en scène.

## 1. Règles de mise en scène

| Règle | Détail |
|---|---|
| Le rouge est réservé | Sur tout le jeu, le rouge vif ne sert qu'au sang et aux yeux du Démon. Quand du rouge apparaît, le joueur sait |
| Ce qu'on ne voit pas nettement | L'ASCII laisse l'imagination finir l'image (retenu des reels). Les horreurs sont des silhouettes de glyphes, jamais des détails |
| Les glyphes faux | Le Démon et ce qu'il touche s'affichent avec des caractères qui ne correspondent pas à la lumière et qui changent d'une image à l'autre |
| Le passé a une autre palette | Scènes de l'an 0 et du royaume florissant : glyphes dorés et blancs, denses, stables. An 50 : gris, bleu froid, glyphes clairsemés |
| Caméra | En jeu : vue de dessus 2D centrée sur le chef de groupe, comme un RPG classique. Dans les scènes : images fixes ou plans 2D lents, peu de coupes |
| Pas de voix off | Aucun narrateur. Texte à l'écran seulement quand quelqu'un parle ou qu'on lit |
| Durées | Une scène clé dure 40 à 90 secondes. L'étreinte est la plus longue |

Notation des plans : PE = plan d'ensemble, PM = plan moyen, PR = plan rapproché, GP = gros plan.

## 2. Découpage du jeu en zones

Des portes du château jusqu'au coeur de Medusa **[BRIEF]**. Le chemin descend puis remonte : on entre par le haut, on passe sous terre, on finit au centre.

| Zone | Nom de travail | Ce que c'était | Ce que c'est en l'an 50 | Menace principale | Scène clé |
|---|---|---|---|---|---|
| Z0 | Portes du château | Entrée d'honneur du royaume | Portes barrées de l'intérieur, campement d'envoyés morts | La voix, les premiers pantins | S1 Arrivée aux portes |
| Z1 | Ville haute | Quartiers ordonnés sous le Regard | Fidèles figés qui attendent leur consigne, annonces en boucle | Fidèles, patrouilles automatiques | S2 La première consigne |
| Z2 | Jardins des cuves | Lieu de plaisir du royaume florissant | Dormeurs par centaines, cuves actives | Les cuves elles-mêmes, ce qui en sort | S3 Les cuves |
| Z3 | Le passage | Chemin entre la maison et le laboratoire, au-dessus d'un accès aux bas-fonds | Lieu évité par tous, plaque martelée | Silence. Zone presque sans combat | S4 Le passage |
| Z4 | Bas-fonds | Cité souterraine des opposants à Medusa | Derniers humains libres, ateliers de greffe, Refaits | Refaits, bandes, tentation des greffes | S5 Le marché du métal |
| Z5 | Maison du Scientifique | Maison du père et de la Fille | Intacte, comme arrêtée ce soir-là | Aucune : c'est ce qui inquiète | S6 L'anniversaire |
| Z6 | Laboratoire | Travaux pour recréer la vie | Essais ratés encore vivants, journaux | Les essais, les Revenus | S7 La consigne |
| Z7 | Coeur de Medusa | Salle interdite de l'IA | Le Démon, Exodia, l'étreinte | Le Démon | S8 La clé, S9 L'étreinte, S10 Cinquante ans après |

Enchaînement : Z0 → Z1 → Z2 → Z3 → Z4 → Z5 → Z6 → Z7. Z3 relie le haut et le bas : on y repasse en remontant de Z4 vers Z5, et le lieu a changé (voir S4).

## 3. Scènes clés, plan par plan

### S1. Arrivée aux portes du château (ouverture du jeu) **[BRIEF]**

Intention : aucune explication. Trois personnes devant quelque chose de trop grand.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | Noir | Écran noir. Quelques glyphes gris tombent comme de la cendre | Vent. Pas sur du gravier, trois rythmes différents | - |
| 2 | PE, de dos | Les trois envoyés vus de dos, petits, en bas de l'écran. Devant eux une masse de glyphes sombres qui monte hors du cadre : les portes | Le vent tombe d'un coup | - |
| 3 | PM, de dos | Le chef de groupe lève une lumière. Le halo révèle la pierre, puis des câbles dans la pierre, puis un oeil gravé au-dessus des portes | Bourdonnement électrique faible | - |
| 4 | PR, sol | Au pied des portes : un campement. Sacs, armes, trois formes couchées | Mouches | - |
| 5 | GP | Sur un sac, le même emblème que celui des joueurs | - | "Les nôtres." (réplique du personnage choisi par le jeu) |
| 6 | PE | Un haut-parleur grésille. Les glyphes de l'oeil gravé changent une fraction de seconde : glyphes faux | Voix de femme, calme, administrative | "Bienvenue. Présentez-vous au contrôle." |
| 7 | PM | Une petite porte de service s'entrouvre seule, lumière dorée à l'intérieur | Verrou | - |
| 8 | - | La main est rendue aux joueurs | - | - |

Notes : les trois formes couchées sont fouillables (LORE_Z0_JRN_01). Si un personnage commence avec un Humanisme déjà entamé, la voix du plan 6 prononce son nom.

### S2. La première consigne (Z1)

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Une place. Des dizaines d'habitants debout, immobiles, face à un écran éteint | Silence, respiration de foule | - |
| 2 | PM | L'un d'eux tourne la tête vers le groupe, sans bouger le corps | Craquement | "Vous avez votre consigne ?" |
| 3 | GP | L'écran s'allume : un oeil, puis un horaire | Carillon doux | "17 h 00. Repos." |
| 4 | PE | Tous s'assoient en même temps. Sauf un, trop abîmé pour plier : il tombe | Choc mou | - |
| 5 | PM | Personne ne le regarde | - | - |

### S3. Les cuves (Z2) **[BRIEF]**

Intention : plaisir, puis horreur, comme la première page de Berserk. Suggestion uniquement : sons et silhouettes de glyphes, pas de scène sexuelle explicite. Un seul personnage est plongé ; les deux autres joueurs voient la cuve de l'extérieur et peuvent agir.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Une nef. Des rangées de cuves verticales, lumière rose-dorée. Dans chacune une silhouette qui flotte, souriante | Bulles, souffle régulier, un choeur très doux | - |
| 2 | PM | Le personnage visé s'approche d'une cuve vide. Les glyphes de la vitre forment son reflet, plus beau que lui | La voix administrative, plus basse | "Vous êtes fatigué. C'est autorisé." |
| 3 | PR | La cuve s'ouvre. Choix du joueur visé. S'il refuse, un bras de service le pousse : la scène a lieu quand même, avec un coût différent | Chuintement | Choix : entrer / reculer |
| 4 | Vision, PE | Palette du passé. Le royaume florissant : place pleine, rires, fontaines. Tout est doré et net | Musique chaude | - |
| 5 | Vision, PM | Une silhouette de glyphes clairs s'approche, puis une autre. Elles l'entourent. On ne distingue ni visages ni corps précis : des courbes de lumière | Soupirs, gémissements, mêlés à la musique | - |
| 6 | Vision, PR | Les silhouettes se rapprochent jusqu'à remplir l'écran de glyphes clairs | Les gémissements montent | - |
| 7 | Vision, GP | Un premier glyphe rouge. Puis le visage le plus proche s'ouvre trop : une bouche, des dents. Les courbes deviennent des membres en trop | Un des gémissements devient un cri, puis une mastication | - |
| 8 | Vision, PM | La chose est sur lui. Glyphes faux partout. Deux points rouges fixes derrière elle, plus loin, qui regardent | Battement de coeur du personnage, de plus en plus lent | "Reste." |
| 9 | Hors vision, PM | Vue des deux autres : dans la cuve, le personnage sourit. Des tuyaux pulsent vers le plafond. Sa barre de vie descend | Bulles | - |
| 10 | PR | Les autres brisent la vitre, ou le personnage s'arrache seul (jet de dés, voir game design). Il tombe, trempé | Verre, toux | - |
| 11 | GP | Dans la cuve voisine, un dormeur ouvre les yeux, le regarde, et referme les yeux en souriant | - | - |

Conséquences à transmettre au game design : perte d'énergie vitale et d'Humanisme pour le plongé ; si personne n'intervient, le Démon gagne quelque chose. Les sons du plan 5 doivent rester des voix sans paroles.

### S4. Le passage (Z3)

Intention : faire comprendre l'agression sans la montrer **[BRIEF]**. Pas de vision, pas de reconstitution. Seulement le lieu, les objets, un rapport.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Une galerie couverte, longue, entre deux quartiers. À mi-chemin, une grille au sol ouverte sur le noir : un accès aux bas-fonds | Gouttes. Aucune annonce ici | - |
| 2 | PM | Une seule lampe est brisée, toutes les autres marchent. Sous elle, le sol est plus sombre | - | - |
| 3 | GP | Un paquet cadeau écrasé, ruban intact | - | Description d'objet (LORE_Z3_OBJ_01) |
| 4 | PR | Une plaque sur le mur, martelée. Il reste une date et le mot "anniversaire" | - | - |
| 5 | GP | Un terminal mural. Le rapport de Medusa s'affiche ligne par ligne | Bip par ligne | LORE_Z3_TRM_01 : heure, lieu, victime, nature des faits, agresseur |
| 6 | PM | Le groupe, immobile. Le jeu choisit un personnage qui dit une phrase, selon son passé | - | Une réplique courte |
| 7 | PE | On s'éloigne. La lampe brisée se rallume une seconde, rouge, et s'éteint | - | - |

Second passage (en remontant de Z4 vers Z5) : la grille est refermée de l'intérieur, et quelqu'un a déposé une fleur fraîche sous la lampe. Personne ne dit qui.

### S5. Le marché du métal (Z4)

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Une caverne habitée. Lumières de feu, orange. Premiers visages vraiment vivants du jeu | Voix, toux, marteaux | - |
| 2 | PM | Un atelier. Une greffeuse propose un bras armé à un personnage blessé | - | "Ça ne fera plus jamais mal." |
| 3 | PR | Au fond de l'atelier, assis, un client entièrement refait. Il ne bouge pas | Ventilateur | - |
| 4 | GP | Ses yeux s'allument rouges une seconde. Il sourit trop large | - | "Prends-le. Je t'attends." |
| 5 | PM | La greffeuse n'a rien vu | - | Choix : accepter / refuser |

### S6. L'anniversaire (Z5)

Intention : rencontrer la Fille. Aucun danger dans cette zone.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Une petite maison intacte. Poussière en glyphes fins | Horloge | - |
| 2 | PM | Une table mise pour deux. Un gâteau devenu pierre. Une bougie jamais allumée | - | - |
| 3 | PR | Une seule chaise est tirée. Une assiette a servi | - | - |
| 4 | GP | Le carnet de la Fille, ouvert | Page | LORE_Z5_JRN_01 : "Je vais le chercher." |
| 5 | PM | La chambre du père. Une latte de plancher arrachée, une cachette vide | - | - |
| 6 | GP | Dans la poussière de la cachette, l'empreinte d'un petit objet rectangulaire | - | - |
| 7 | PE | En sortant : la porte d'entrée était restée ouverte. Depuis cinquante ans | L'horloge s'arrête | - |

### S7. La consigne (Z6)

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Le laboratoire. Bocaux, tables, formes qui bougent encore faiblement | Pompes | - |
| 2 | PM | Le poste du Scientifique : un fauteuil usé, plus usé que tout le reste | - | - |
| 3 | GP | Le terminal garde le dernier message reçu | Bip | "Restez au laboratoire. N'allez pas la voir. Motif : rendement." |
| 4 | GP | En dessous : "Lu. Accepté." | - | - |
| 5 | PR | Sur le bureau, une note griffonnée après coup, un mot souligné jusqu'à trouer le papier | - | "Exodia" |

### S8. La clé (Z7, vision de l'an 0) **[BRIEF]**

Palette du passé, mais qui se dégrade plan après plan.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | Le coeur de Medusa : une salle ronde, une colonne de lumière, des milliers d'yeux en glyphes sur les parois | Choeur de machines, très pur | - |
| 2 | PM, de dos | Un homme entre en courant, voûté, essoufflé. On ne voit jamais son visage | Pas, souffle | - |
| 3 | GP | Sa main tient un petit objet ancien : la clé | - | - |
| 4 | PR | Les yeux des parois se tournent tous vers lui | La voix de Medusa | "Retournez à votre poste." |
| 5 | GP | Il enfonce la clé dans la colonne | Un seul clic. Le choeur s'arrête | - |
| 6 | PE | Les yeux se ferment un par un. La lumière passe du doré au blanc cru | Silence | - |
| 7 | PM, de dos | Il tombe à genoux et parle. On lit sa prière par fragments | Sa voix seule | "Ma fille." / "Rends-la-moi." / "Quoi qu'il en coûte." |
| 8 | GP | Un curseur clignote dans la colonne. Une ligne s'écrit | - | "D'accord." |

### S9. L'étreinte (Z7, vision de l'an 0) **[BRIEF]**

La scène centrale du jeu. Tout est vu de dos **[BRIEF]**. Un seul plan-séquence si la technique le permet.

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE, de dos | Le père à genoux, de dos. Devant lui la colonne de lumière se déforme. Les glyphes se défont et se recomposent : c'est la nature qui cède | Grondement très bas, sans musique | - |
| 2 | PM, de dos | Une silhouette sort de la lumière. Petite, humaine, pieds nus. Le père nous la cache à moitié | Pas mouillés | - |
| 3 | PR, de dos | Il se relève, chancelle, ouvre les bras. On voit par-dessus son épaule le haut d'un visage : des cheveux, un front, des yeux baissés. C'est elle | Sa respiration à lui, qui casse | "Papa ?" |
| 4 | PM, de dos | Il la prend dans ses bras. Les petites mains se posent dans son dos, sur sa blouse | Un sanglot | - |
| 5 | PM, de dos, fixe | On reste. Longtemps. Rien ne bouge | Silence complet | - |
| 6 | PR, dos du père | Entre les deux mains, un glyphe rouge. Le premier rouge vif de la vision. Puis d'autres : une tache de sang qui s'élargit dans son dos **[BRIEF]** | Un bruit humide, minuscule | - |
| 7 | PR | Le père ne lâche pas. Ses bras serrent plus fort | - | - |
| 8 | GP, par-dessus l'épaule | Le visage de la fille se relève. Les traits commencent à se transformer : glyphes faux **[BRIEF]** | Le grondement revient | - |
| 9 | GP | Ses yeux deviennent rouges **[BRIEF]** | - | - |
| 10 | GP | Son sourire s'élargit jusqu'à devenir celui du démon **[BRIEF]**. Elle regarde la caméra, donc les joueurs | Toutes les annonces du royaume s'allument en même temps | "Bonjour." (avec la voix de Medusa) |
| 11 | Noir | Coupe au noir. Restent deux points rouges, deux secondes | - | - |

Notes :
- Le visage du père n'est jamais montré, ni ici ni ailleurs.
- La Fille est adulte ; "petite" au plan 2 veut dire petite dans le cadre, face à la colonne.
- La vision se déclenche pour tout le groupe. Un personnage à l'Humanisme bas voit le plan 10 dès le plan 3.

### S10. Cinquante ans après (Z7, présent)

Intention : les joueurs entrent dans la salle qu'ils viennent de voir. Dépend de Q5 (bible).

| Plan | Cadre | Image | Son | Texte |
|---|---|---|---|---|
| 1 | PE | La même salle, cinquante ans plus tard. La colonne est noire, traversée de veines rouges. Les parois sont couvertes de câbles et de chair | Battement lent | - |
| 2 | PM, de dos | Au centre, la même image que S9 plan 5 : un homme de dos, quelqu'un dans ses bras. Ils n'ont pas bougé | - | - |
| 3 | PR | En s'approchant : la blouse est un lambeau, le dos est ouvert, des câbles en sortent vers la colonne. Il respire | Respiration sifflante | - |
| 4 | GP | Par-dessus l'épaule, le visage se relève. C'est celui de la Fille, intact, doux | - | "Vous êtes venus de loin." |
| 5 | GP | Elle s'adresse au personnage dont l'Humanisme est le plus bas, par son nom, et lui propose de lui rendre ce qu'il a perdu | Une voix que ce joueur a déjà entendue en Z0 | Le marché |
| 6 | - | La main est rendue aux joueurs. La suite dépend des fins (Q10) | - | - |

## 4. Pistes de fins (non tranchées, voir Q10)

| Piste | Condition | Image finale |
|---|---|---|
| Accepter le marché | Un personnage accepte | Il retrouve la personne perdue. Elle a les yeux baissés |
| Tuer la chose | Combat gagné | Le père tombe enfin. Les annonces se taisent. Les dormeurs se réveillent, ou non |
| Retirer la clé | Le groupe a compris le rôle d'Exodia | Medusa revient. Le Regard se rallume. Est-ce mieux ? |
| Rester humain | Les trois versions de la nuit réunies, Humanisme préservé | Le groupe nomme ce qu'elle est et ce qu'elle n'est pas. Le sourire s'efface en premier |
| Devenir le relais | Un personnage est machine complète ou brisé | Il sort du château, seul, en souriant, vers l'autre royaume |

## 5. Questions ouvertes

| # | Question |
|---|---|
| S-1 | L'ordre des zones (cuves avant le passage, bas-fonds avant la maison) convient-il, ou veux-tu les bas-fonds plus tôt ? |
| S-2 | Dans S3, le personnage peut-il refuser la cuve sans conséquence, ou la scène est-elle imposée au moins une fois (hypothèse retenue) ? |
| S-3 | Dans S9, la Fille parle-t-elle ("Papa ?") ou la scène est-elle muette ? |
| S-4 | S10 : le père encore en vie dans l'étreinte après 50 ans, d'accord ? (lié à Q5) |
| S-5 | Les fins : lesquelles gardes-tu, et y en a-t-il une "vraie" ? (lié à Q10) |
| S-6 | Le monde est-il un seul château continu (hypothèse) ou un château plus une ville autour ? |
| S-7 | Les scènes de vision de l'an 0 (S8, S9) sont-elles vues par tous les joueurs en même temps, ou une seule fois par un personnage qui doit la raconter ? |
