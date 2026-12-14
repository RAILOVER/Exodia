# Brief du créateur (Ismael) — texte original, à ne pas reformuler

> Source de vérité du projet. En cas de doute, ce texte prime sur toute bible.

## Demande initiale

Je voudrais faire un jeu RPG en CO-op, fais une team d'agents dediee qui vont se former A PARTIR DES REFERENCES que j'envoie et chercher des references similaire pour build l'entierete du jeu, sound effect, sound track, animation, story board, vraiment tout :

Je voudrais faire un jeu avec une esthetique ascii comme ces liens la :
- https://www.instagram.com/reel/DdcO6OMzC2E/
- https://www.instagram.com/reel/Dfv8tyuSaig/
- https://www.instagram.com/reel/DgKlpeizP9L/
- https://www.instagram.com/reel/Df_JH2FhK_G/
- https://www.instagram.com/reel/Dg5rKcuz56A/
- https://www.instagram.com/reel/DgI-KB2zWoT/

et l'histoire, l'ambiance du jeu doit etre calquee sur des jeux comme Fear and hunger essaye de chercher des references similaires je te met l'entierete du jeu fear and hunger ici comme ca tu t'en inspire. https://www.swisstransfer.com/dl/01a27589-faf0-7ac4-910c-0f41f1cd0ea8

Ce qui differencie mon jeu de fear and hunger, avoir un gameplay encore plus pousse avec des interactions de gameplay calquee sur baldurs gate 3. Pour le monde faut qu'on soit des aventuriers qui ont entendu parler d'un royaume habitee par le demon et on commence au porte du chateau. Avoir une grille de personnage vraiment comme donjon et dragons ou on peut personnaliser enormement enormement de choses, avoir des points de caracteristiques a distribuer et des classes selectionnable. Et ce qui rend le jeu style c'est que ca doit etre joue a 3 personnes, que les deux autres suivent le "group leader" mais interviennent car certains monstres ou personnages interagissent avec un personnage en particulier et les autres regardent leurs choix et leurs decisions. Le jeu est jouable solo aussi mais tu dois personnaliser du coup ta team de 3.

Pour le lore je veux que tout parte d'un demon comme celui de black clover que je t'ai mis en pieces jointes (voir docs/references/demon_reference.png), regarde ce qu'il a fait dans black clover il a manipule les humains et les elfes je veux que ce soit la meme chose pour le grand mechant du jeu il a corrompu l'entierete du royaume et a fait des choses abominables cependant j'aimerais ajouter une touche de cyberpunk et futurisme dans l'univers ou en gros tout est parti d'un scientifique dans ce royaume qui a voulu recreer la vie car il a ete feignant toute sa vie, un jour il a oublie l'anniversaire de sa fille et par son oubli elle est alle le chercher au royaume, sur le passage elle s'est faite vio*er par un bandit des bas fonds, une cite souterraine au royaume. Gissent la bas tout ceux qui etait contre Medusa l'IA toute puissante de quand le royaume florissait. Ils voyaient ca comme un probleme car medusa dictait absolument tout dans le royaume y compris le scientifique et l'IA lui avait dit de rester au laboratoire et ne pas aller voir sa fille. Emplis de rage, il courra chez lui chercher une cle usb des temps anciens (qu'on appelera juste cle) et se rendit dans le coeur de l'IA medusa pour l'implementer dedans, dedans s'y trouvait un modele obliterer sans aucune gard rails appele exodia, il expliqua son chagrin a exodia et qu'il voulait retrouver sa fille quoi qu'il en coute. Exodia s'executa et voulant recreer la vie il enfrit les regles de base de la nature creant justement ce demon qui avait l'apparence de sa fille au debut. puis quand il l'a pris dans ses bras (on le voit de dos) il lui fait un calin et une grosse tache de sang apparait dans son dos, le visage de la fille commence a se transformer ses yeux deviennent rouge et son sourire devient celui du demon et en gros c'est ca le lore du royaume qui devra etre decouvert au fur et a mesure par les joueurs un peu comme le lore de fear and hunger qu'on decouvre petit a petit. Faut le pauffiner et le structurer mais en gros c'est ca envoi ca a celui qui s'occupe du story board et du lore du jeu.

La du coup le jeu se passe 50 ans apres quand le demon a corrompu l'entierete du royaume. Nos heros sont des envoyes d'un autre royaume. Y'a une jauge de folie pour chaque personnage, et faut faire une experience vraiment traumatique, avec une histoire et un lore aussi horrible que berserk. Je veux par exemple qui ai encore des cuves styles matrix ou ca plonge le joueur dedans et il commence a avoir des visions de plaisir limite pornographique avec des gemissement etc et que ensuite ca se transforme en monstre comme dans berserk la premiere page du manga, car a la base c'etait des cuves de plaisir quand le royaume florissait mais le demon a l'emprise sur tout et s'en sert pour tourmenter les gens qui s'aventurent ici en leur aspirant de l'energie vitale. Et appelle le truc de folie, "Humanisme" comme ca peut y'avoir des objets ou on peut faire du transhumanisme genre bras arme etc mais le but et la morale c'est qu'il faut toujours rester humain et que si tu deviens une machine complete ou si tu t'es fait traumatiser le demon peut avoir son emprise sur toi.

Fais le jeu en 2d fausse 3d avec l'esthetique ascii comme les references.

## Précisions données ensuite

- Plateforme : "Fais le plus optimise pour que le jeu puissent etre telecharge sur pc, itch io ou steam et que les gens puissent se rejoindre et s'ajouter."
- "l'agression de la fille est hors champ mais on doit EXPLICITEMENT le comprendre"
- Fear & Hunger : "les agents doivent les CONSULTER et regarder dedans pas les remettre litteralement mais les consulter au moins pas la doc publique."
- Le nom "Exodia" du dépôt est provisoire.

## Correction du créateur (prioritaire sur tout ce qui précède)

"mais non t'as pas capte je veux un JEU 2D comme fear and hunger, avec un rendu 3D mais c'est pas vraiment de la 3D sinon ca va etre trop dur faut vraiment faire un jeu style rpg et je veux qui ai les combats classique mais aussi des combats "speciaux" un peu comme dans undertale ou faut pas forcement tuer le monstre, par exemple une femme super jolie qui est perdu y'a un des joueurs qui se lancent dans le dialogue avec ses points de seduction et essaye de la draguer, si il y arrive ils commecent a copuler devant les deux autres joueurs et se fait trancher la tete devant eux, ils perdent. D'ailleurs si un des heros meurent les deux autres perdent aussi. il faut que les 3 restent toujours en vie"

## Cadre fixé par le chef d'équipe (Devin)

- Moteur : Godot 4 (dernière version stable), GDScript, export Windows/Linux. Réseau : hôte + 2 invités, compatible Steam (GodotSteam, lobbies et invitations d'amis) et hors Steam (code de salon) pour itch.io.
- Rendu : jeu 2D de type RPG comme Fear & Hunger (cartes en tuiles vues de dessus, sprites, écran de combat), PAS de scène 3D. L'esthétique ASCII des références et l'impression de relief ("fausse 3D") viennent de l'habillage : sprites et tuiles convertis en glyphes colorés, ombrage, lumières dynamiques 2D, profondeur par couches. Voir docs/references/REFERENCES.md.
- Combats : combats classiques + rencontres "spéciales" façon Undertale où il ne faut pas forcément tuer. La mort d'un seul héros fait perdre les trois.
- Scène de séduction de l'exemple : suggérée (silhouettes en glyphes, sons, coupe), pas d'acte sexuel explicite à l'écran ; la décapitation, elle, est montrée.
- Assets : partir de ressources gratuites / open source existantes (licences CC0, CC-BY, MIT...) et les assembler ; noter chaque source et licence dans CREDITS.md. Ne rien générer ni fabriquer à la main quand un asset libre convient. Aucun pack payant.
- Fear & Hunger : consultation seulement. Aucun fichier, texte, image, son, carte ou nom du jeu ne doit entrer dans ce dépôt.
- Contenu : la fille du scientifique est adulte. L'agression n'est jamais montrée ni jouée, mais les indices (témoignages, journaux, lieux) doivent la rendre sans ambiguïté. Les cuves : suggestion (sons, silhouettes en glyphes) qui bascule dans l'horreur, pas de scène sexuelle explicite. Aucun contenu sexuel impliquant des mineurs, sous aucune forme.
- Langue des documents : français. Code et noms de fichiers : anglais.
