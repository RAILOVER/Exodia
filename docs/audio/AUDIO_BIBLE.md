# Bible audio

> Direction sonore du jeu : ambiances, musique, bruitages, voix, et liste des sons de la première tranche jouable.
> Cadre : RPG 2D vu de dessus + écran de combat, trois héros, combats classiques et rencontres spéciales façon Undertale, la mort d'un héros fait perdre les trois ([BRIEF](../BRIEF.md), "Correction du créateur").
> Game design aligné sur [docs/design/](../design/) : dé montré à l'écran, attaques annoncées, état mourant, tranche verticale « Les Portes » (Sentinelle greffée, Belle égarée, cuve).
> Sources : écoute des fichiers audio de Fear & Hunger (hors dépôt, rien copié), Berserk, dark ambient, cyberpunk, reel 5 de Dokkaebi. Détails dans [REFERENCES.md](REFERENCES.md). Banque : [audio/](../../audio/), crédits : [audio/CREDITS.md](../../audio/CREDITS.md).

## 1. Identité sonore en six règles

| Règle | En pratique |
|---|---|
| Le silence d'abord | Peu de musique. La plupart du temps, on entend un lieu qui respire (vent, machines, gouttes). La musique arrive pour un événement |
| Le grave fait l'espace | Drones et grondements graves pour la taille du château. Les aigus sont rares et servent d'alerte |
| Futur ancien | Pierre, bois, cloches et voix (château, Berserk) mêlés à bourdonnements électriques, bips et glitchs (cyberpunk). Comme le reel 5 : un instrument ancien sur un battement froid |
| Le corps s'entend | Coups secs et forts, gore humide, os qui craquent, souffles. Le corps abîmé ne doit jamais sonner "propre" |
| Suggérer, ne pas montrer | Pour les cuves et la séduction : voix sans paroles, souffles, tissu, musique chaude. Aucun son sexuel explicite. L'horreur arrive par la coupure |
| Le Démon triche | Ses sons sont "presque justes" : voix douce mais trop proche, musique légèrement désaccordée, annonces qui s'allument seules |

## 2. Ce que l'écoute de Fear & Hunger m'a appris

Mesures et écoute détaillées dans [REFERENCES.md](REFERENCES.md), section 2.

- **Proportions** : environ 7 musiques pour 23 ambiances et 400 bruitages. On garde cette proportion : peu de musiques, beaucoup d'ambiances et de bruits.
- **Musique** : longues boucles (1 à 3 min), drones, notes aiguës répétées, pulsations mécaniques. Peu de mélodie.
- **Bruitages** : très courts (médiane 1,1 s) et poussés fort (crête proche de 0 dBFS). Chaque coup doit claquer.
- **Volumes inégaux** d'une piste à l'autre (de -35 à -9 LUFS). Nous, on normalise tout (section 16) pour que le mixage se fasse dans Godot et pas dans les fichiers.
- **Interface** très discrète : quelques clics secs. Le jeu ne "récompense" pas avec des sons joyeux.

## 3. Ce que je prends des autres références

| Référence | Ce qu'on prend | Où dans le jeu |
|---|---|---|
| Berserk (musiques de Susumu Hirasawa, films de Shiro Sagisu) | Synthés froids + voix et choeurs anciens ; cuivres et choeurs lents pour le destin | Thème du Démon, boss |
| Dark ambient (Lustmord, Cryo Chamber) | Drones longs, salles immenses par le grave | Ambiances du château et des bas-fonds |
| Cyberpunk (Blade Runner, Ghost in the Shell, Akira) | Nappes chaudes et réverbérées ; bourdonnements, néons, serveurs ; choeur sur machine | Cuves, marché du métal, laboratoire |
| Reel 5 de Dokkaebi | Vent, bois soufflé, cordes pincées sur beat électronique lent, mélancolique | Couleur générale de l'exploration ; idée de thème principal (à composer, voir Q-A3) |
| Undertale | Un bip de texte par personnage ; la musique change quand on choisit de ne pas tuer | Rencontres spéciales, dialogues |
| LISA, OMORI | Contraste : son doux juste avant l'horreur | Séduction, cuves |
| Silent Hill | Grésillement qui annonce le danger | Présence du Démon, Humanisme bas |

## 4. Organisation dans Godot

La banque est dans le projet, sous `game/audio/` (chargée en `res://audio/...`). Le montage de démonstration est dans `game/audio/demo/`, qui n'est pas importé par Godot.

| Bus | Contenu | Remarque |
|---|---|---|
| `Master` | Tout | Limiteur en fin de chaîne (à ajouter) |
| `Music` | `game/audio/music/` | Fondu enchaîné de 2 s entre deux musiques |
| `Ambience` | `game/audio/ambience/` et détails ponctuels | Fondu enchaîné de 2 s ; une réverbération par zone reste à régler |
| `SFX` | `game/audio/sfx/`, interface comprise | Non positionné pour l'instant ; les sons de carte passeront en `AudioStreamPlayer2D` |
| `Voice` | Bips de dialogue, rires, cris, murmures | Prévu pour les voix enregistrées (Q-A1) |
| `Humanism` (envoi, plus tard) | Effets de folie (section 12) | Appliqués seulement sur la machine du joueur concerné |

### Branchement dans le jeu

- `game/audio/audio_director.gd` est un autoload (`AudioDirector`). Les sessions directes appellent `AudioDirector.bind_session(session)`. Dans la scène de lobby, l'autoload repère le `CoopSession` de présentation et écoute ses signaux filtrés `event_received` et `state_updated`, pour l'hôte comme pour les invités ; quitter la partie réinitialise les boucles et les séquences. `game/net` ne connaît toujours pas l'audio.
- `game/audio/sound_map.json` est la seule table à modifier pour changer un son. Elle contient :
  - `cues` : les sons, avec leurs variations au hasard (fichier, hauteur, volume) ;
  - `events` : le son de chaque événement, avec des cas selon un champ (par exemple `phase` pour la cuve) ;
  - `music`, `ambience`, `ambience_details` : la musique et l'ambiance selon le mode et la zone ;
  - `footsteps`, `map_transitions`, `enter`, `tracks` : les pas, les portes, l'entrée dans une rencontre et la montée des jauges ;
  - `sequences` : les scènes réglées à la seconde (les 6 phases de la Belle égarée, l'horreur de la cuve, la défaite).
- Une séquence bloquante retient les sons suivants jusqu'à sa fin : la cloche de la défaite sonne après le rire, pas pendant la décapitation.
- Les volumes de Musique, Ambiance, Effets et Voix se règlent avec `AudioDirector.set_bus_volume()` et sont gardés dans `user://audio_settings.cfg`.
- Test sans écran : `godot --headless --path game --script res://audio/test_audio.gd`. Il vérifie que chaque événement émis par la tranche « Les Portes » a un son et que chaque fichier référencé existe.

Co-op à trois : chaque joueur entend la carte depuis **son** héros. Les effets d'Humanisme sont locaux (un joueur fou entend des choses que les deux autres n'entendent pas). Les sons de combat et les événements importants sont les mêmes pour tous.

## 5. Exploration vue de dessus

| Couche | Rôle | Fichiers de la banque |
|---|---|---|
| Ambiance de zone (boucle) | Le lieu respire, toujours présent | `ambience/castle_dungeon_loop.ogg`, `ambience/dungeon_air.ogg`, `ambience/cavern_loop.ogg`, `ambience/factory_loop.ogg`, `ambience/wasteland_loop.ogg` |
| Détails ponctuels | Rendre le lieu vivant, au hasard toutes les 5 à 20 s | `ambience/crows.ogg`, `ambience/thunder.ogg`, `ambience/cave_water_drip.ogg`, `sfx/doors/creak_0x.ogg`, `sfx/demon/distant_screams.ogg` |
| Sources fixes (positionnées) | Un objet qui fait du bruit sur la carte | `ambience/torch_fire.ogg`, `ambience/neon_hum.ogg`, `ambience/flies.ogg`, `ambience/water_pump.ogg`, `ambience/extractor_fan.ogg`, `ambience/server_room.ogg`, `ambience/clock_ticking.ogg`, `ambience/anvil_hammering.ogg`, `ambience/crowd_murmur.ogg` |
| Musique d'exploration | Rare, faible, pour certaines zones seulement | `music/explore_castle.ogg`, `music/explore_tanks.ogg`, `music/explore_metal_market.ogg`, `music/explore_city.ogg` |
| Pas | Un son par pas, selon le sol | `sfx/footsteps/step_stone_0x`, `step_wood_0x`, `step_gravel_0x`, `step_carpet_0x`, `step_wet_puddle`, `step_armor_knight` |

Règles :
- **Pas** : tirer au hasard parmi les 5 variantes, varier la hauteur de ±5 % et le volume de ±2 dB. Les trois héros ont **trois rythmes différents** (storyboard S1) : cadence et lourdeur différentes par héros.
- **Musique** : fondu d'entrée de 4 s, de sortie de 6 s. Jamais deux musiques en même temps sauf pendant un fondu.
- **Danger proche** : quand un ennemi approche sur la carte, l'ambiance baisse de 3 dB et un drone grave monte (`ambience/low_hum.ogg`).

## 6. Écran de combat (combats classiques)

| Moment | Son | Fichiers |
|---|---|---|
| Entrée en combat | Coupure de l'ambiance + coup grave, puis musique | `sfx/combat/encounter_start.ogg`, `sfx/combat/enemy_appears.ogg`, `sfx/combat/encounter_stinger.ogg` |
| Musique | Pulsation industrielle, peu de mélodie | `music/combat_regular.ogg` ; boss et Démon : `music/combat_boss.ogg` |
| Navigation du menu | Clics secs, discrets | `sfx/ui/select.ogg`, `sfx/ui/confirm.ogg`, `sfx/ui/back.ogg`, `sfx/ui/error.ogg` |
| Attaque à l'arme | Élan + impact, comme le coup avec halo du reel 4 | `sfx/combat/sword_swing_0x.ogg`, `slash_01.ogg`, `slash_deep.ogg`, `sword_hit.ogg`, `knife_slice.ogg`, `crossbow_shot.ogg`, `arrow_impact.ogg` |
| Coup qui touche la chair | Humide, os | `sfx/combat/flesh_hit.ogg`, `gore_splat.ogg`, `gore_splat_small.ogg`, `gore_impact.ogg`, `bone_crunch.ogg` |
| Coup bloqué | Métal | `sfx/combat/attack_blocked.ogg`, `impact_metal_heavy.ogg` |
| Coup à mains nues | Sourd | `sfx/combat/punch_heavy.ogg`, `impact_punch_heavy.ogg` |
| Magie, soin | Court, pas joyeux | `sfx/combat/fire_magic.ogg`, `dark_spell.ogg`, `heal.ogg` |
| Héros blessé | Grognement, gémissement de douleur | `sfx/combat/pain_grunt.ogg`, `pain_whimper_female.ogg` |
| Ennemi qui meurt | Râle + chute | `sfx/combat/death_grunt_0x.ogg`, `body_fall.ogg` |
| Jet de dé montré à l'écran (dialogue, rencontre, interaction) | Dé qui roule, puis un clic sec quand le résultat s'affiche (réussite et échec ont le même clic : c'est le texte qui juge) | `sfx/ui/dice_roll_01..03.ogg`, `sfx/ui/tick.ogg` |
| Attaque annoncée (glyphe d'avertissement sur une zone du corps) | Son grave et court, le même à chaque fois, pour que les trois joueurs apprennent à le reconnaître | `sfx/combat/encounter_stinger.ogg` (début), `sfx/demon/sub_bass_hit.ogg` |
| Surfaces et décor (huile qui prend feu, baril qui explose) | Souffle de feu, explosion sourde | `sfx/combat/fire_magic.ogg`, `sfx/combat/explosion.ogg`, `sfx/combat/fire_burst.ogg` |
| Sentinelle greffée (tranche verticale) | Coups métal + chair, mouvements mécaniques | `sfx/combat/impact_metal_heavy.ogg`, `sfx/footsteps/step_armor_knight.ogg` ; servo : à trouver |
| **Héros mourant (0 PV)** | Battement de coeur pour **les trois joueurs**, la musique baisse et se filtre | `sfx/tanks/heartbeat_slow.ogg` (accéléré en jeu) |

Pourquoi ce point : comme la mort d'un seul héros fait perdre le groupe, les trois joueurs doivent **entendre** qu'un allié va mourir, même s'ils regardent leur propre menu.

## 7. Rencontres spéciales (façon Undertale)

Principe : on ne gagne pas forcément en tuant. L'audio doit faire sentir qu'on est **sorti du combat normal** dès la première seconde.

| Moment | Son | Fichiers |
|---|---|---|
| Entrée | Pas de coup grave : un son doux et étrange à la place | `sfx/special/harp_glissando.ogg` ou `sfx/special/flashback.ogg` |
| Musique | Tension calme, sans percussion | `music/special_encounter_tension.ogg` |
| Dialogue | Un bip de texte par personnage (hauteur différente pour chacun) | `sfx/dialogue/text_blip_typewriter_0x.ogg`, `text_blip_soft.ogg` |
| Choix d'une action non violente | Clic doux | `sfx/ui/tick.ogg`, `sfx/ui/confirm.ogg` |
| Jauge qui monte (exemple : points de séduction) | Petit son montant, de plus en plus chaud | `sfx/special/harp_glissando.ogg` raccourci, `sfx/ui/select.ogg` monté en hauteur |
| Jauge qui baisse | Son sec, désaccordé | `sfx/ui/error.ogg`, `sfx/ui/glitch.ogg` |
| Issue | Selon le résultat : libération (`sfx/special/gong.ogg` doux) ou piège (section 8) | |

## 8. La scène de séduction suggérée qui finit en décapitation

Cadre du brief : suggérée (silhouettes en glyphes, sons, coupe), **pas d'acte sexuel explicite**, la décapitation est montrée. Un héros parle, les deux autres regardent.

| Phase | Ce qu'on entend | Fichiers |
|---|---|---|
| 1. Rencontre | La femme perdue : musique douce, boîte à musique, souffle léger | `sfx/special/music_box_melody.ogg`, `music/special_encounter_tension.ogg` (bas) |
| 2. Dialogue de séduction | Bips de texte, glissandos de harpe quand la jauge monte | `sfx/dialogue/text_blip_*`, `sfx/special/harp_glissando.ogg` |
| 3. Réussite | La musique devient chaude, un baiser, du tissu, un soupir. **On coupe l'image** (fondu au noir des glyphes) ; seuls restent tissu et souffles, très courts | `sfx/special/kiss.ogg`, `sfx/special/cloth_rustle_0x.ogg`, `sfx/tanks/sigh_female_0x.ogg` |
| 4. Bascule | Le battement de coeur du héros, puis **0,5 s de silence total** | `sfx/tanks/heartbeat_slow.ogg` |
| 5. Décapitation | Le bras-lame sort du dos, jet de sang, la tête tombe et roule jusqu'aux témoins, le corps tombe | `sfx/special/blade_guillotine_slam.ogg`, `sfx/special/throat_cut.ogg`, `sfx/special/blood_squirt.ogg`, `sfx/special/head_fall_thud.ogg`, `sfx/special/neck_snap_thud.ogg`, `sfx/combat/body_fall.ogg` |
| 6. Après | Rire moqueur, puis la défaite du groupe (section 10) | `sfx/demon/laugh_mocking.ogg` |

Règle de mixage : la phase 3 dure le moins possible et reste plus faible que la musique. La phase 5 est la plus forte de toute la scène : c'est elle qui doit marquer.

## 9. Les cuves : du plaisir suggéré à l'horreur

Repris du storyboard S3 (plans 1 à 11). Un héros est plongé, les deux autres entendent la cuve de l'extérieur, plus étouffée.

| Plans | Ce qu'on entend | Fichiers |
|---|---|---|
| 1 | Bulles, souffle régulier, choeur très doux | `sfx/tanks/bubbles_loop.ogg`, `sfx/tanks/breath_female.ogg`, `ambience/tanks_dream_loop.ogg` ; choeur : à trouver |
| 2 | Voix administrative, plus basse | à créer (section 13, voix) |
| 3 | Chuintement (la cuve s'ouvre) | `sfx/tanks/water_trickle.ogg`, `sfx/tanks/generator_loop.ogg` |
| 4 | Musique chaude | `music/explore_tanks.ogg` filtrée et réverbérée, `sfx/special/music_box_melody.ogg` |
| 5-6 | Soupirs et voix **sans paroles** mêlés à la musique, qui montent | `sfx/tanks/sigh_female_01..03.ogg`, `sfx/tanks/breath_female.ogg` |
| 7 | Un soupir devient un cri, puis une mastication | `sfx/tanks/turn_reverse_swell.ogg`, `sfx/tanks/scream_female.ogg`, `sfx/tanks/chewing_wet.ogg`, `sfx/tanks/slime.ogg` |
| 8 | Battement de coeur de plus en plus lent, acouphène | `sfx/tanks/heartbeat_slow.ogg`, `sfx/tanks/tinnitus.ogg` |
| 9 | Vue des autres : bulles, tuyaux qui pulsent | `sfx/tanks/bubbles_loop.ogg`, `sfx/tanks/underwater.ogg`, `sfx/tanks/electric_zap.ogg` |
| 10 | Verre brisé, toux | `sfx/tanks/glass_break.ogg`, `sfx/dialogue/cough.ogg` |

Pour le héros plongé, le monde extérieur passe sous l'eau (filtre passe-bas). Pour les deux autres, c'est la cuve qui est étouffée.

## 10. Défaite du groupe

La mort d'un héros fait perdre les trois. Le son doit dire : "c'est fini pour tout le monde".

| Moment | Son | Fichiers |
|---|---|---|
| Mort du héros | Râle, chute, puis la musique s'arrête net | `sfx/combat/death_grunt_0x.ogg`, `sfx/combat/body_fall.ogg` |
| Silence | 1 s de silence total, même l'ambiance | - |
| Glas | Cloche funèbre, chuchotements du Démon très faibles | `sfx/defeat/funeral_bell.ogg`, `sfx/defeat/church_bell.ogg`, `sfx/demon/whispers_ghostly.ogg` |
| Écran de défaite | Musique lente et désolée | `music/party_defeat.ogg` |

## 11. Le Démon

| Élément | Son | Fichiers |
|---|---|---|
| Présence | Grave sous le seuil, chuchotements, respiration de bête | `sfx/demon/sub_bass_hit.ogg`, `sfx/demon/whispers_four_voices.ogg`, `sfx/demon/whispers_ghostly.ogg`, `sfx/demon/breathing_monster_0x.ogg` |
| Apparition (yeux rouges, sourire) | Choc grave + surprise | `sfx/demon/horror_surprise.ogg`, `sfx/combat/encounter_stinger.ogg` |
| Colère, forme monstre | Grondements, rugissements | `sfx/demon/growl_0x.ogg`, `sfx/demon/roar_lion.ogg`, `sfx/demon/roar_monster.ogg` |
| Moquerie | Rires | `sfx/demon/laugh_evil.ogg`, `sfx/demon/laugh_mocking.ogg` |
| Thème et lieu | Lent, lugubre, choeur | `music/demon_theme.ogg`, `ambience/demon_temple_loop.ogg` |
| Sous l'apparence de la Fille | Voix d'enfant normale, puis doublée d'une voix grave à -12 demi-tons | à créer (voix) |
| Les annonces du royaume | Toutes les annonces s'allument en même temps (S9, plan 10) | `sfx/dialogue/announcement_chime.ogg` multiplié + voix à créer |

## 12. Humanisme (jauge de folie)

L'Humanisme bas change ce que le personnage entend (lore, section 6). Effets **sur la machine du joueur concerné seulement** :

| Humanisme | Effet |
|---|---|
| Haut | Mixage normal |
| Moyen | Chuchotements rares (`sfx/demon/whispers_*`), musique légèrement désaccordée (±20 cents) |
| Bas | Acouphène (`sfx/tanks/tinnitus.ogg`), filtre passe-bas sur le monde, glitchs (`sfx/ui/terminal_glitch*.ogg`), le Démon dit son nom |
| Pente du métal (greffes) | Les pas et mouvements du héros prennent un son mécanique (servo, métal) ; sa voix est filtrée. Sons de greffes : à trouver |

## 13. Dialogue et voix

- **Pas de doublage complet** (comme Fear & Hunger) : texte à l'écran + bip par personnage, et quelques sons non verbaux (souffle, toux, cri, rire).
- **Voix à créer** (non trouvées en libre, à enregistrer ou synthétiser) : voix administrative calme du royaume (S1, S2, S3), voix de Medusa (S9), voix de la Fille (S9), répliques courtes des trois héros. Voir Q-A1.
- **Bip de texte** : `sfx/dialogue/text_blip_typewriter_0x.ogg` et `text_blip_soft.ogg`, hauteur différente par personnage, joué toutes les 2 lettres.

## 14. Interface

Discrète, sèche, un peu numérique (château + machine).

| Action | Fichier |
|---|---|
| Survol, sélection | `sfx/ui/select.ogg`, `sfx/ui/tick.ogg` |
| Valider, annuler, impossible | `sfx/ui/confirm.ogg`, `sfx/ui/back.ogg`, `sfx/ui/error.ogg` |
| Ouvrir, fermer un menu | `sfx/ui/menu_open.ogg`, `sfx/ui/menu_close.ogg` |
| Faire défiler | `sfx/ui/scroll.ogg` |
| Inventaire, livres, notes | `sfx/ui/book_open.ogg`, `sfx/ui/book_close.ogg`, `sfx/ui/page_turn.ogg` |
| Argent, objet | `sfx/ui/coins.ogg` |
| Jet de dé | `sfx/ui/dice_roll_01..03.ogg` |
| Terminal (S4 : un bip par ligne) | `sfx/ui/terminal_beep.ogg`, `sfx/ui/terminal_hint.ogg`, `sfx/ui/terminal_glitch*.ogg` |
| Clic simple | `sfx/ui/click.ogg` |

## 15. Liste complète des sons de la première tranche jouable

État : **OK** = présent dans la banque ; **à trouver** = existe sûrement en libre ; **à créer** = enregistrement, synthèse ou montage.

| # | Scène / système | Son | Fichier(s) | État |
|---|---|---|---|---|
| 1 | S1 portes | Vent, puis vent qui tombe d'un coup | `ambience/wind_howl.ogg`, `ambience/wind_howling_long.ogg` | OK |
| 2 | S1 portes | Pas sur gravier, trois rythmes | `sfx/footsteps/step_gravel_00..04.ogg` | OK |
| 3 | S1 portes | Bourdonnement électrique faible | `ambience/neon_hum.ogg`, `ambience/low_hum.ogg` | OK |
| 4 | S1 portes | Mouches | `ambience/flies.ogg` | OK |
| 5 | S1 portes | Grande porte du château | `sfx/doors/castle_gate_heavy.ogg`, `sfx/doors/door_squeak_heavy.ogg`, `sfx/doors/chains.ogg` | OK |
| 6 | S1 portes | Coup à la porte | `sfx/doors/door_knock_heavy.ogg` | OK |
| 7 | S1 portes | Voix de femme administrative | - | à créer |
| 8 | S1 portes | Verrou | `sfx/doors/lock_latch.ogg`, `sfx/doors/lock_click.ogg` | OK |
| 9 | S1 portes | Fouiller un corps | `sfx/special/cloth_rustle_0x.ogg`, `sfx/ui/coins.ogg` | OK |
| 10 | S2 consigne | Respiration de foule | `ambience/crowd_murmur.ogg` (très bas) | OK, à affiner |
| 11 | S2 consigne | Craquement | `sfx/doors/creak_01..03.ogg` | OK |
| 12 | S2 consigne | Carillon doux | `sfx/dialogue/announcement_chime.ogg` | OK |
| 13 | S2 consigne | Choc mou | `sfx/special/head_fall_thud.ogg` | OK |
| 14 | Portes intérieures | Portes bois et fer, ouvrir/fermer | `sfx/doors/door_open_0x.ogg`, `door_close_0x.ogg`, `wooden_door_open_close.ogg`, `iron_wood_slam.ogg` | OK |
| 15 | S3 cuves | Bulles, souffle, choeur doux | `sfx/tanks/bubbles_loop.ogg`, `sfx/tanks/breath_female.ogg` ; choeur | OK ; choeur à trouver |
| 16 | S3 cuves | Voix administrative basse | - | à créer |
| 17 | S3 cuves | Chuintement | `sfx/tanks/water_trickle.ogg`, `sfx/tanks/generator_loop.ogg` | OK |
| 18 | S3 cuves | Musique chaude | `music/explore_tanks.ogg`, `sfx/special/music_box_melody.ogg` | OK, thème dédié à composer |
| 19 | S3 cuves | Soupirs, voix sans paroles | `sfx/tanks/sigh_female_01..03.ogg` | OK |
| 20 | S3 cuves | Soupir qui devient cri, mastication | `sfx/tanks/turn_reverse_swell.ogg`, `scream_female.ogg`, `chewing_wet.ogg`, `slime.ogg` | OK |
| 21 | S3 cuves | Battement de coeur qui ralentit | `sfx/tanks/heartbeat_slow.ogg` | OK |
| 22 | S3 cuves | Tuyaux qui pulsent, vu de l'extérieur | `sfx/tanks/underwater.ogg`, `sfx/tanks/electric_zap.ogg` | OK |
| 23 | S3 cuves | Verre brisé, toux | `sfx/tanks/glass_break.ogg`, `sfx/dialogue/cough.ogg` | OK |
| 24 | S3 cuves | Ambiance de la salle des cuves | `ambience/tanks_dream_loop.ogg`, `ambience/server_room.ogg` | OK |
| 25 | S4 passage | Gouttes | `ambience/cave_water_drip.ogg` | OK |
| 26 | S4 passage | Bip par ligne de terminal | `sfx/ui/terminal_beep.ogg` | OK |
| 27 | S5 marché | Voix, toux, marteaux, ventilateur | `ambience/crowd_murmur.ogg`, `sfx/dialogue/cough.ogg`, `ambience/anvil_hammering.ogg`, `ambience/extractor_fan.ogg` | OK |
| 28 | S5 marché | Musique du marché | `music/explore_metal_market.ogg` | OK |
| 29 | S5 marché | Greffe (bras armé posé) | - | à trouver (servo, perceuse, chair) |
| 30 | S6 anniversaire | Horloge, puis arrêt de l'horloge | `ambience/clock_ticking.ogg` (coupée) | OK |
| 31 | S6 anniversaire | Page | `sfx/ui/page_turn.ogg` | OK |
| 32 | S7 laboratoire | Pompes, bips | `ambience/water_pump.ogg`, `sfx/ui/terminal_beep.ogg` | OK |
| 33 | S8 clé | Choeur de machines | `ambience/factory_loop.ogg` + `ambience/server_room.ogg` | OK, à affiner |
| 34 | S8 clé | Pas, souffle d'un homme qui court | `sfx/footsteps/step_stone_0x.ogg` ; souffle d'homme | souffle à trouver |
| 35 | S8 clé | Voix de Medusa, clic | voix ; `sfx/doors/lock_click.ogg` | voix à créer |
| 36 | S9 étreinte | Grondement grave, pas mouillés | `sfx/demon/sub_bass_hit.ogg`, `sfx/footsteps/step_wet_puddle.ogg` | OK |
| 37 | S9 étreinte | Respiration qui casse, sanglot | - | à trouver |
| 38 | S9 étreinte | Bruit humide minuscule | `sfx/combat/gore_splat_small.ogg` (très bas) | OK |
| 39 | S9 étreinte | Toutes les annonces en même temps | `sfx/dialogue/announcement_chime.ogg` + voix | voix à créer |
| 40 | S10 présent | Battement lent, voix du Démon | `sfx/tanks/heartbeat_slow.ogg` ; voix | voix à créer |
| 41 | Exploration | Ambiances de zone | `ambience/castle_dungeon_loop.ogg`, `dungeon_air.ogg`, `cavern_loop.ogg`, `wasteland_loop.ogg`, `torch_fire.ogg`, `crows.ogg`, `thunder.ogg` | OK |
| 42 | Exploration | Pas pierre, bois, tapis, eau, armure | `sfx/footsteps/*` | OK |
| 43 | Exploration | Musiques d'exploration | `music/explore_castle.ogg`, `music/explore_city.ogg` | OK |
| 44 | Exploration | Ramasser un objet | `sfx/ui/coins.ogg`, `sfx/combat/knife_draw.ogg` | OK, son "objet" générique à trouver |
| 45 | Combat | Entrée en combat | `sfx/combat/encounter_start.ogg`, `enemy_appears.ogg`, `encounter_stinger.ogg` | OK |
| 46 | Combat | Musiques normal / boss | `music/combat_regular.ogg`, `music/combat_boss.ogg` | OK |
| 47 | Combat | Armes, impacts, gore, blocage | `sfx/combat/*` | OK |
| 48 | Combat | Magie, soin | `sfx/combat/fire_magic.ogg`, `dark_spell.ogg`, `heal.ogg` | OK |
| 49 | Combat | Douleur et mort (héros, ennemis) | `sfx/combat/pain_*`, `death_grunt_0x.ogg`, `body_fall.ogg` | OK ; voix des 3 héros à créer |
| 50 | Combat | Membre arraché / coupé | `sfx/combat/gore_impact.ogg` + `bone_crunch.ogg` | OK, à affiner |
| 51 | Combat | Allié en danger de mort (alerte aux trois) | `sfx/tanks/heartbeat_slow.ogg` | OK |
| 52 | Combat | Victoire (sobre) | `sfx/special/gong.ogg` | OK |
| 52b | Système | Dé qui roule (tout jet montré) | `sfx/ui/dice_roll_01..03.ogg` | OK |
| 52c | Combat | Attaque annoncée | `sfx/combat/encounter_stinger.ogg` | OK |
| 52d | Combat | Explosion de baril, feu sur un rang | `sfx/combat/explosion.ogg`, `sfx/combat/fire_burst.ogg` | OK |
| 52e | Combat | Servo de la Sentinelle greffée | - | à trouver |
| 52f | Carte | Feu de camp (sauvegarde) | `ambience/torch_fire.ogg` | OK, vrai feu de camp à trouver |
| 53 | Rencontre spéciale | Entrée, musique, bips, jauge | section 7 | OK |
| 54 | Séduction | Phases 1 à 6 | section 8 | OK |
| 55 | Démon | Présence, apparition, rires, thème | section 11 | OK ; voix à créer |
| 56 | Humanisme | Chuchotements, acouphène, glitch | section 12 | OK ; sons de greffe à trouver |
| 57 | Défaite du groupe | Silence, glas, musique | section 10 | OK |
| 58 | Interface | Menus, terminal, livres | section 14 | OK |
| 59 | Dialogue | Bips de texte | `sfx/dialogue/text_blip_*` | OK |
| 60 | Écran titre | Thème principal | - | à créer (voir Q-A3) |

Bilan : la banque couvre presque tout. Manquent surtout **les voix** (annonces, Medusa, la Fille, héros), un **choeur doux**, des **sons de greffe** et un **thème principal composé**.

## 16. Normes techniques de la banque

| Point | Règle |
|---|---|
| Format | OGG Vorbis, 44,1 kHz, métadonnées retirées |
| Musique | Stéréo, -16 LUFS intégrés, crête max -1,5 dBTP |
| Ambiances | Stéréo, -23 LUFS intégrés, crête max -2 dBTP |
| Bruitages | Mono si court ou mono à la source, silence de début retiré, crête normalisée à -1 dBFS. Le volume relatif se règle dans Godot |
| Boucles | `loop` est activé à l'import des fichiers `music/` et `ambience/` (à faire aussi pour `sfx/tanks/*_loop.ogg` s'ils deviennent des boucles). Les points de boucle sont à vérifier à l'oreille ; certaines pistes ont une fin non bouclable (à corriger par fondu en jeu ou par recoupe) |
| Noms | Anglais, minuscules, `catégorie/objet_variante_00.ogg` |
| Dossiers | `game/audio/music`, `game/audio/ambience`, `game/audio/sfx/{doors,footsteps,combat,ui,dialogue,tanks,demon,special,defeat}`, `game/audio/demo` |
| Licences | CC0 uniquement pour l'instant. Toute nouvelle source doit être ajoutée à `game/audio/CREDITS.md` |
| Interdit | Aucun son tiré de Fear & Hunger, rien de payant |

Démo : `game/audio/demo/vertical_slice_demo.ogg`, montage d'environ 1 min 20 fait uniquement avec la banque (portes du château, cuves, combat, rencontre de séduction et décapitation, défaite du groupe).

## 17. Questions ouvertes (décisions du créateur)

| # | Question |
|---|---|
| Q-A1 | Voix : on garde "texte + bips + sons non verbaux" (comme Fear & Hunger), ou veux-tu des voix enregistrées pour certaines répliques (annonces, Démon) ? Si oui : enregistrées par l'équipe, ou voix de synthèse ? |
| Q-A2 | Cuves et séduction : le storyboard parle de "gémissements". J'ai retenu uniquement des soupirs et souffles, sans gémissement sexuel. Est-ce que ça te va, ou veux-tu aller un peu plus loin (toujours sans rien d'explicite) ? |
| Q-A3 | Faut-il un thème principal composé exprès (dans l'esprit du reel 5 : bois soufflé + cordes pincées + beat lent), ou la banque libre suffit pour la première version ? Qui le compose ? |
| Q-A4 | Musique de combat : une seule pour tous les combats normaux, ou une par zone ? |
| Q-A5 | Défaite du groupe : faut-il un son différent selon la façon dont le héros est mort (combat, cuve, séduction), ou toujours le même glas ? |
| Q-A6 | Humanisme bas : les effets sonores doivent-ils aussi être entendus (plus faibles) par les deux autres joueurs, pour qu'ils sachent qu'un ami craque ? |
| Q-A7 | Accepte-t-on plus tard des sources gratuites mais non CC0 (licence Pixabay, Sonniss), avec crédit ? |
