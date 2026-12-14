# Références audio

> Ce que j'ai écouté et ce que j'en retiens pour [AUDIO_BIBLE.md](AUDIO_BIBLE.md).
> Règle : on s'inspire des principes (textures, rythmes, mixage), on ne copie aucun son, aucune mélodie, aucun nom.

## 1. Références données par le créateur

| Référence | Consultée comment | Ce que j'en retiens |
|---|---|---|
| Texte du créateur, [docs/BRIEF.md](../BRIEF.md), section "Correction du créateur" | Lu en entier | RPG 2D vu de dessus + écran de combat, combats classiques + rencontres spéciales façon Undertale, la mort d'un héros fait perdre les trois. Il faut donc un son pour chaque couche : carte, combat, rencontre spéciale, défaite du groupe |
| Fear & Hunger ([page de l'oeuvre](https://en.wikipedia.org/wiki/Fear_%26_Hunger)) | Fichiers du jeu téléchargés **hors dépôt** avec `tools/fetch_fnh_reference.py`, dossier `www/audio` décodé dans un dossier temporaire et écouté | Voir section 2 |
| Reel 5 de Dokkaebi ([lien](https://www.instagram.com/reel/Dg5rKcuz56A/)) | Téléchargé avec `yt_dlp` hors dépôt, piste son extraite et écoutée | Vent, flûte ou bois soufflé, cordes pincées, beat électronique lent de type trap, ton mélancolique et mystérieux. Morceau non identifié (aucun crédit dans le reel). Retenu : mélanger un instrument ancien et une rythmique électronique froide |
| Reels 4 et 6 ([analyse](../references/REFERENCES.md)) | Revus hors dépôt | Coup d'épée avec halo (4) : attaque courte, brillante, suivie d'une traîne. Pluie de glyphes (6) : textures numériques, glitchs |
| Berserk ([page de l'oeuvre](https://en.wikipedia.org/wiki/Berserk_(manga))) | Connaissance de l'oeuvre et de ses musiques | Voir section 3 |
| Lore du dépôt ([STORYBOARD.md](../lore/STORYBOARD.md), [LORE_BIBLE.md](../lore/LORE_BIBLE.md)) | Lu en entier | La colonne "Son" du storyboard est reprise scène par scène dans l'inventaire de la bible (section 12) |

## 2. Fear & Hunger : ce que j'ai écouté

Consultation seule. Aucun fichier, son, nom de piste ou nom propre du jeu n'est dans le dépôt. Les fichiers décodés sont restés dans un dossier temporaire hors dépôt.

| Mesure (faite par script) | Résultat | Enseignement |
|---|---|---|
| Inventaire | 7 musiques, 23 ambiances, 3 jingles, environ 400 bruitages | Très peu de musique. Les ambiances et les bruits portent le jeu |
| Durée des musiques | 87 s à 198 s (médiane 125 s) | Boucles longues, sans début ni fin marqués |
| Durée des ambiances | 26 s à 299 s (médiane 111 s) | Boucles longues pour qu'on n'entende pas la répétition |
| Durée des bruitages | médiane 1,1 s | Sons courts, secs |
| Volume des bruitages | crête médiane à -0,7 dBFS | Bruitages poussés au maximum : chaque coup claque |
| Volume des musiques et ambiances | de -35 à -9 LUFS selon la piste | Très inégal : on normalise nos fichiers (section 16 de la bible) |
| Écoute des musiques | Drones graves, notes aiguës répétées, pulsation mécanique, coups industriels, longue réverbération | Peu de mélodie ; la tension vient de la répétition et du grave |
| Écoute des ambiances | Souffles, grondements, insectes, gouttes, machines lointaines | Chaque lieu a une "respiration" propre |
| Écoute des bruitages | Pas, portes, coups, armes, gore, souffles, cris, interface très simple | Gore très physique (humide, os), interface discrète |

## 3. Références trouvées par moi

### Berserk et dark fantasy

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Susumu Hirasawa, musiques de Berserk (1997) | [compositeur](https://en.wikipedia.org/wiki/Susumu_Hirasawa) | Synthétiseurs froids mêlés à des voix et des instruments anciens : le "futur ancien". Correspond à notre mélange cyberpunk + château |
| Shiro Sagisu, films Berserk : L'Âge d'or | [films](https://en.wikipedia.org/wiki/Berserk:_The_Golden_Age_Arc) | Choeurs lourds, cuivres lents pour les moments de destin (boss, Démon) |
| Darkest Dungeon (Stuart Chatwood) | [jeu](https://en.wikipedia.org/wiki/Darkest_Dungeon) | Le stress des héros s'entend (cris, crises). Modèle pour l'Humanisme |

### Dark ambient et horreur

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Lustmord | [artiste](https://en.wikipedia.org/wiki/Lustmord) | Le grave comme espace : un drone suffit pour faire une salle immense |
| Label Cryo Chamber (dark ambient narratif) | [label](https://cryochamber.bandcamp.com/) | Ambiances longues qui racontent un lieu |
| Silent Hill (Akira Yamaoka) | [jeu](https://en.wikipedia.org/wiki/Silent_Hill_(video_game)) | Bruits industriels, radio qui grésille quand le danger approche. Modèle pour le Démon |
| Ghost in the Shell (Kenji Kawai) | [film](https://en.wikipedia.org/wiki/Ghost_in_the_Shell_(1995_film)) | Choeur ancien sur machine : l'humain contre la machine, notre thème |

### Cyberpunk

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Blade Runner (Vangelis) | [film](https://en.wikipedia.org/wiki/Blade_Runner) | Nappes chaudes et réverbérées dans une ville morte. Modèle pour la musique "chaude" des cuves |
| Akira (Geinoh Yamashirogumi) | [film](https://en.wikipedia.org/wiki/Akira_(1988_film)) | Percussions et voix humaines dans un monde de machines |

### Rencontres spéciales et RPG proches

| Référence | Lien | Ce que j'en retiens |
|---|---|---|
| Undertale (Toby Fox) | [jeu](https://en.wikipedia.org/wiki/Undertale) | Chaque personnage "parle" avec un petit bip à lui ; la musique change selon le choix de ne pas tuer. Modèle pour nos rencontres spéciales |
| LISA: The Painful | [jeu](https://en.wikipedia.org/wiki/Lisa:_The_Painful) | Musique douce sur des scènes atroces : le contraste choque plus que le volume |
| OMORI | [jeu](https://en.wikipedia.org/wiki/Omori_(video_game)) | Passage brutal d'un son mignon à un son horrible. Modèle pour la séduction |

## 4. Sources de sons libres utilisées ou possibles

| Source | Lien | Licence | Usage |
|---|---|---|---|
| Freesound (filtre CC0) | [freesound.org](https://freesound.org/) | CC0 pour tous nos fichiers | La majorité des bruitages et ambiances |
| OpenGameArt (filtre CC0) | [opengameart.org](https://opengameart.org/) | CC0 pour tous nos fichiers | Musiques et ambiances |
| Kenney | [kenney.nl](https://kenney.nl/assets) | CC0 | Pas, portes, interface |
| Pixabay | [pixabay.com/sound-effects](https://pixabay.com/sound-effects/) | Licence Pixabay (gratuite, pas CC0) | Pas utilisé pour l'instant, possible plus tard |
| Sonniss GDC bundles | [sonniss.com/gameaudiogdc](https://sonniss.com/gameaudiogdc) | Libre de droits, gratuit, pas CC0 | Possible plus tard si on accepte sa licence |

Le détail fichier par fichier (source, auteur, licence) est dans [game/audio/CREDITS.md](../../game/audio/CREDITS.md).

## 5. Documentation technique

| Sujet | Lien |
|---|---|
| Godot 4 : bus audio | [docs.godotengine.org](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html) |
| Godot 4 : sons positionnés en 2D | [AudioStreamPlayer2D](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer2d.html) |
| Godot 4 : musique interactive (Godot 4.3+) | [AudioStreamInteractive](https://docs.godotengine.org/en/stable/classes/class_audiostreaminteractive.html) |
| Norme de volume EBU R128 (LUFS) | [EBU](https://tech.ebu.ch/publications/r128) |
