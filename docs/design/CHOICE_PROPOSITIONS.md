# Textes proposés — choix et actes

Chaque texte ci-dessous est **[PROPOSITION]**. Les passages préexistants ne sont pas repris.
Les textes restent dans les données françaises ; les identifiants permettent de les retrouver.

## `z0_beauty_test` — [PROPOSITION]

`game/data/zones/z0_gates/dialogues.json`

- `z0_beauty_test.name` : La voix sous les arbres
- `z0_beauty_test.target.0` : lowest_humanism
- `z0_beauty_test.nodes.start.text` : La femme détourne la tête. Son ombre tarde à la suivre.
- `start.z0_beauty_test_choice.label` : Écouter le prénom qu’elle retient
- `nodes.choice.text` : « Tu peux t’approcher. » La voix semble venir de derrière toi, bien qu’elle ne bouge pas.
- `nodes.choice.options.z0_beauty_test_choice_check.label` : Comparer la voix à son souffle
- `nodes.choice.options.z0_beauty_test_choice_check.on_fail_fight.also_complete.0` : z0_lost_beauty_done
- `nodes.choice.options.z0_beauty_test_choice_check.failure.text` : Tu tournes la tête. Elle était déjà derrière toi.
- `nodes.choice.options.z0_beauty_test_choice_threat.label` : Donner le signal à la cordée
- `nodes.choice.options.z0_beauty_test_choice_threat.fight.also_complete.0` : z0_lost_beauty_done
- `nodes.choice.options.z0_beauty_test_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Elle se tait. Pour une seconde, elle ne sait plus à qui elle s’adresse.
- `nodes.choice_success.options.z0_beauty_test_choice_accept.label` : Retenir le décalage de la voix
- `nodes.choice_success.options.z0_beauty_test_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le sous-bois redevient immobile.
- `nodes.choice_failure.options.z0_beauty_test_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z0_beauty_test_choice_recover.label` : Revenir sans insister

## `z0_refugee` — [PROPOSITION]

`game/data/zones/z0_gates/dialogues.json`

- `n1.z0_refugee_route_open.label` : Demander par où passait la relève
- `n2.z0_refugee_choice.label` : Négocier sans prendre la clé de force
- `nodes.choice.text` : Il tient toujours la clé, mais il a cessé de regarder vos armes.
- `nodes.choice.options.z0_refugee_choice_check.label` : Lui promettre que sa plaie ne sera pas cachée
- `nodes.choice.options.z0_refugee_choice_alternate.label` : Guider sa respiration
- `nodes.choice.options.z0_refugee_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Prenez-la. Le mot qu’ils attendaient est le même que jadis. »
- `nodes.choice_success.options.z0_refugee_choice_accept.label` : Prendre la clé et retenir le mot
- `nodes.choice_success.options.z0_refugee_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Il ferme les doigts. « Les autres aussi promettaient. »
- `nodes.choice_failure.options.z0_refugee_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z0_refugee_choice_recover.label` : Revenir sans insister

## `z0_refugee_route` — [PROPOSITION]

`game/data/zones/z0_gates/dialogues.json`

- `z0_refugee_route.name` : La relève
- `z0_refugee_route.target.0` : class:huntsman
- `z0_refugee_route.target.1` : highest:wis
- `z0_refugee_route.nodes.start.text` : Le réfugié te montre dans la poussière un chemin qu’il efface du talon.
- `start.z0_refugee_route_choice.label` : Suivre les marques du doigt
- `nodes.choice.text` : Les marques du sol s’arrêtent là où la Sentinelle peut voir la poterne.
- `nodes.choice.options.z0_refugee_route_choice_check.label` : Lire le trajet à rebours
- `nodes.choice.options.z0_refugee_route_choice_alternate.label` : Reconstituer une ronde
- `nodes.choice.options.z0_refugee_route_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Une encoche sert de repère à la relève. Il te la fait recopier.
- `nodes.choice_success.options.z0_refugee_route_choice_accept.label` : Retenir l’encoche de la relève
- `nodes.choice_success.options.z0_refugee_route_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Les traces les plus fraîches ne vont nulle part : quelqu’un est revenu en arrière.
- `nodes.choice_failure.options.z0_refugee_route_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z0_refugee_route_choice_recover.label` : Revenir sans insister

## `z0_lost_beauty` — [PROPOSITION]

`game/data/zones/z0_gates/encounters.json`

- `verbs.z0_beauty_test_open.label` : Demander à qui elle parle

## `z0_mantis_bride_talk` — [PROPOSITION]

`game/data/zones/z0_gates/encounters.json`

- `z0_mantis_bride_talk.combat.reprisal.text` : Elle se rapproche d’un pas que tu n’as pas vu.
- `z0_mantis_bride_talk.combat.acts.listen.label` : Attendre la fin de l’écho
- `z0_mantis_bride_talk.combat.acts.listen.effects.text` : Elle s’arrête net, deux bras encore levés.
- `z0_mantis_bride_talk.combat.acts.name_echo.label` : Nommer la voix, pas la femme
- `z0_mantis_bride_talk.combat.acts.name_echo.effects.text` : Un tremblement lui remonte le long du cou.
- `z0_mantis_bride_talk.combat.acts.show_key.label` : Montrer la vieille clé
- `z0_mantis_bride_talk.combat.acts.show_key.effects.text` : La chose recule devant l’encoche.
- `z0_mantis_bride_talk.combat.acts.follow.label` : Lui dire que tu la suivras

## `z0_sentinel_talk` — [PROPOSITION]

`game/data/zones/z0_gates/encounters.json`

- `z0_sentinel_talk.combat.reprisal.text` : La lame repart dans l’autre sens.
- `z0_sentinel_talk.combat.acts.lower_blade.label` : Baisser la lame
- `z0_sentinel_talk.combat.acts.lower_blade.effects.text` : La Sentinelle attend une consigne qui ne vient pas.
- `z0_sentinel_talk.combat.acts.trace_mark.label` : Montrer le signe de la relève
- `z0_sentinel_talk.combat.acts.trace_mark.effects.text` : Elle tourne la lame vers les douves.
- `z0_sentinel_talk.combat.acts.state_watch.label` : Se déclarer de garde
- `z0_sentinel_talk.combat.acts.state_watch.effects.text` : Elle cède un pas, encore à l’écoute.
- `z0_sentinel_talk.combat.acts.demand_steel.label` : Exiger qu’elle pose sa lame

## `z1_refugee` — [PROPOSITION]

`game/data/zones/z1_upper_city/dialogues.json`

- `z1_refugee_city.z1_refugee_choice.label` : Parler des patrouilles de l’arcade
- `nodes.choice.text` : « Elles ne changent pas de trajet. Elles changent parfois de signal. »
- `nodes.choice.options.z1_refugee_choice_check.label` : Recouper le signal avec celui de la relève
- `nodes.choice.options.z1_refugee_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Il te glisse un bout de fer et répète le signal, si bas que seuls les plus proches l’entendent.
- `nodes.choice_success.options.z1_refugee_choice_accept.label` : Retenir le signal sans le répéter
- `nodes.choice_success.options.z1_refugee_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : « Si tu le dis comme ça, ils te suivront jusqu’ici. »
- `nodes.choice_failure.options.z1_refugee_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z1_refugee_choice_recover.label` : Revenir sans insister

## `z1_waiting_faithful` — [PROPOSITION]

`game/data/zones/z1_upper_city/dialogues.json`

- `rest.z1_waiting_faithful_choice.label` : Faire préciser à qui s’adresse l’ordre
- `nodes.choice.text` : Il te regarde enfin. Sa main attend encore la fin de la consigne.
- `nodes.choice.options.z1_waiting_faithful_choice_check.label` : Répéter l’heure sur le même ton
- `nodes.choice.options.z1_waiting_faithful_choice_check.failure.text` : Le mot « repos » sort de l’écran. Il entend autre chose.
- `nodes.choice.options.z1_waiting_faithful_choice_alternate.label` : Lui parler comme à un voisin
- `nodes.choice.options.z1_waiting_faithful_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Une pause. Même pour ceux qui n’ont plus de poste ? » Ses doigts lâchent sa manche.
- `nodes.choice_success.options.z1_waiting_faithful_choice_accept.label` : Lui laisser sa pause
- `nodes.choice_success.options.z1_waiting_faithful_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Il ne répond plus qu’à l’écran.
- `nodes.choice_failure.options.z1_waiting_faithful_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z1_waiting_faithful_choice_recover.label` : Revenir sans insister

## `z1_watch_locker_dlg` — [PROPOSITION]

`game/data/zones/z1_upper_city/dialogues.json`

- `z1_locker_intro.z1_watch_locker_dlg_choice.label` : Examiner le registre d’entretien
- `nodes.choice.text` : Le même signe revient près des casiers ouverts de force. Il manque une encoche.
- `nodes.choice.options.z1_watch_locker_dlg_choice_check.label` : Déduire de quel côté libérer le ressort
- `nodes.choice.options.z1_watch_locker_dlg_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Le ressort tombe dans ta main sans que la tôle ne sonne.
- `nodes.choice_success.options.z1_watch_locker_dlg_choice_accept.label` : Vider le casier sans bruit
- `nodes.choice_success.options.z1_watch_locker_dlg_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le ressort s’est coincé. Quelqu’un a entendu la tôle vibrer.
- `nodes.choice_failure.options.z1_watch_locker_dlg_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z1_watch_locker_dlg_choice_recover.label` : Revenir sans insister

## `z1_obedient_enforcer_talk` — [PROPOSITION]

`game/data/zones/z1_upper_city/encounters.json`

- `z1_obedient_enforcer_talk.combat.reprisal.text` : Il te frappe avant la fin de la consigne.
- `z1_obedient_enforcer_talk.combat.acts.leave_pause.label` : Laisser un silence
- `z1_obedient_enforcer_talk.combat.acts.leave_pause.effects.text` : Il attend la prochaine syllabe.
- `z1_obedient_enforcer_talk.combat.acts.recite_rest.label` : Redonner la consigne de repos
- `z1_obedient_enforcer_talk.combat.acts.recite_rest.effects.text` : La matraque redescend le long de sa jambe.
- `z1_obedient_enforcer_talk.combat.acts.repeat_louder.label` : Crier l’ordre de marche

## `z2_caretaker_breath` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/dialogues.json`

- `z2_caretaker_breath.name` : La veille des cuves
- `z2_caretaker_breath.target.0` : class:surgeon
- `z2_caretaker_breath.target.1` : highest:wis
- `z2_caretaker_breath.nodes.start.text` : La Gardienne suit du doigt une buée qui revient par petits à-coups.
- `start.z2_caretaker_breath_choice.label` : Demander ce qu’elle attend de la pompe
- `nodes.choice.text` : La Gardienne vous fait signe de compter les pauses, pas les battements.
- `nodes.choice.options.z2_caretaker_breath_choice_check.label` : Marquer la pause ensemble
- `nodes.choice.options.z2_caretaker_breath_choice_check.on_fail_fight.also_complete.0` : z2_vat_caretaker_done
- `nodes.choice.options.z2_caretaker_breath_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « C’est ça. Ils ne vous entendent plus. Vous pouvez passer. »
- `nodes.choice_success.options.z2_caretaker_breath_choice_accept.label` : Respecter le silence des dormeurs
- `nodes.choice_success.options.z2_caretaker_breath_choice_accept.effects.flags.0` : z2_vat_caretaker_done
- `nodes.choice_success.options.z2_caretaker_breath_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Elle serre le rebord ; la buée tremble.
- `nodes.choice_failure.options.z2_caretaker_breath_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z2_caretaker_breath_choice_recover.label` : Revenir sans insister

## `z2_drain_cache_dlg` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/dialogues.json`

- `z2_cache_open.z2_drain_cache_dlg_choice.label` : Écouter avant de déplier le papier
- `nodes.choice.text` : Quelque chose bat dans le drain. Les vivres sont à portée, mais le papier est pris dans la grille.
- `nodes.choice.options.z2_drain_cache_dlg_choice_check.label` : Retirer le papier sans faire vibrer le métal
- `nodes.choice.options.z2_drain_cache_dlg_choice_check.on_fail_fight.also_complete.0` : z2_basin_stalker_done
- `nodes.choice.options.z2_drain_cache_dlg_choice_check.failure.text` : La grille se soulève avant que tu relâches le papier.
- `nodes.choice.options.z2_drain_cache_dlg_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Le paquet se défait dans tes mains. La grille reste muette.
- `nodes.choice_success.options.z2_drain_cache_dlg_choice_accept.label` : Emporter le paquet intact
- `nodes.choice_success.options.z2_drain_cache_dlg_choice_accept.effects.flags.0` : z2_drain_quiet
- `nodes.choice_success.options.z2_drain_cache_dlg_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le battement cesse. L’eau remonte entre les fentes.
- `nodes.choice_failure.options.z2_drain_cache_dlg_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z2_drain_cache_dlg_choice_recover.label` : Revenir sans insister

## `z2_sleeper_dialogue` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/dialogues.json`

- `z2_sleeper_answer.z2_sleeper_dialogue_choice.label` : Le faire parler de son réveil
- `nodes.choice.text` : Chaque fois que tu nommes la cuve, il cherche un verre qui n’est plus là.
- `nodes.choice.options.z2_sleeper_dialogue_choice_check.label` : L’aider à distinguer le souffle du bruit des pompes
- `nodes.choice.options.z2_sleeper_dialogue_choice_alternate.label` : Veiller à ses côtés sans répondre
- `nodes.choice.options.z2_sleeper_dialogue_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Il compte ses propres respirations. À la quatrième, il ouvre la main.
- `nodes.choice_success.options.z2_sleeper_dialogue_choice_accept.label` : Battre le rythme une dernière fois
- `nodes.choice_success.options.z2_sleeper_dialogue_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Son regard se fixe de nouveau sur le verre.
- `nodes.choice_failure.options.z2_sleeper_dialogue_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z2_sleeper_dialogue_choice_recover.label` : Revenir sans insister

## `z2_vat_caretaker` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/encounters.json`

- `verbs.z2_caretaker_breath_open.label` : Demander qui veille sur les dormeurs

## `z2_vat_warden_talk` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/encounters.json`

- `z2_vat_warden_talk.combat.reprisal.text` : Le métal heurte le bord de la cuve.
- `z2_vat_warden_talk.combat.acts.lower_breath.label` : Accorder son souffle aux pompes
- `z2_vat_warden_talk.combat.acts.lower_breath.effects.text` : La Gardienne attend le battement suivant.
- `z2_vat_warden_talk.combat.acts.measure_breath.label` : Battre la mesure du dormeur
- `z2_vat_warden_talk.combat.acts.measure_breath.effects.text` : Le mouvement dans le verre cesse.
- `z2_vat_warden_talk.combat.acts.threaten_glass.label` : Menacer de briser le verre

## `z3_drain_cache` — [PROPOSITION]

`game/data/zones/z3_passage/dialogues.json`

- `z3_cache_open.z3_drain_cache_choice.label` : Remonter la boîte sans toucher la paroi
- `nodes.choice.text` : Une sangle retient la boîte. Tout mouvement contre la pierre résonne sous le passage.
- `nodes.choice.options.z3_drain_cache_choice_check.label` : Soulever la boîte dans le silence
- `nodes.choice.options.z3_drain_cache_choice_check.on_fail_fight.also_complete.0` : z3_drain_crawler_done
- `nodes.choice.options.z3_drain_cache_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : La boîte se dégage. Sous le couvercle, la mèche est sèche.
- `nodes.choice_success.options.z3_drain_cache_choice_accept.label` : Prendre la mèche
- `nodes.choice_success.options.z3_drain_cache_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : La boîte retombe. Un frottement remonte du drain.
- `nodes.choice_failure.options.z3_drain_cache_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z3_drain_cache_choice_recover.label` : Revenir sans insister

## `z3_warden_intercom` — [PROPOSITION]

`game/data/zones/z3_passage/dialogues.json`

- `z3_intercom_gallery.z3_warden_intercom_choice.label` : Lui faire répéter l’avertissement
- `nodes.choice.text` : « Près du drain, ne réponds pas au premier bruit. Écoute ce qui vient après. »
- `nodes.choice.options.z3_warden_intercom_choice_check.label` : Reprendre la suite des échos
- `nodes.choice.options.z3_warden_intercom_choice_alternate.label` : Lire les vibrations du boîtier
- `nodes.choice.options.z3_warden_intercom_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : À travers le grésillement, tu distingues une pause assez longue pour traverser.
- `nodes.choice_success.options.z3_warden_intercom_choice_accept.label` : Retenir où commence le silence
- `nodes.choice_success.options.z3_warden_intercom_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : L’écran coupe avant la fin du signal.
- `nodes.choice_failure.options.z3_warden_intercom_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z3_warden_intercom_choice_recover.label` : Revenir sans insister

## `z3_witness_words` — [PROPOSITION]

`game/data/zones/z3_passage/dialogues.json`

- `z3_witness_words.name` : Le geste du veilleur
- `z3_witness_words.target.0` : highest:wis
- `z3_witness_words.nodes.start.text` : La main ouverte reste levée. Le veilleur regarde au-delà de ton épaule.
- `start.z3_witness_words_choice.label` : Lui demander de refaire le geste
- `nodes.choice.text` : Il lève la paume, puis la baisse quand tu ne fais plus un pas.
- `nodes.choice.options.z3_witness_words_choice_check.label` : Distinguer l’avertissement de la menace
- `nodes.choice.options.z3_witness_words_choice_alternate.label` : Faire le signe de la relève
- `nodes.choice.options.z3_witness_words_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Le crochet ne bouge pas. Il désigne l’autre bord du passage.
- `nodes.choice_success.options.z3_witness_words_choice_accept.label` : Traverser sans approcher davantage
- `nodes.choice_success.options.z3_witness_words_choice_accept.effects.flags.0` : z3_echo_witness_done
- `nodes.choice_success.options.z3_witness_words_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le veilleur recule. Le crochet racle le sol.
- `nodes.choice_failure.options.z3_witness_words_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z3_witness_words_choice_recover.label` : Revenir sans insister

## `z3_echo_witness` — [PROPOSITION]

`game/data/zones/z3_passage/encounters.json`

- `verbs.z3_witness_words_open.label` : Regarder ce que montre sa main

## `z3_mist_crawler_talk` — [PROPOSITION]

`game/data/zones/z3_passage/encounters.json`

- `z3_mist_crawler_talk.combat.reprisal.text` : Il vient droit sur le bruit.
- `z3_mist_crawler_talk.combat.acts.hold_still.label` : Cesser tout mouvement
- `z3_mist_crawler_talk.combat.acts.hold_still.effects.text` : Le crochet n’avance plus.
- `z3_mist_crawler_talk.combat.acts.wait_pause.label` : Laisser l’écho se perdre
- `z3_mist_crawler_talk.combat.acts.wait_pause.effects.text` : Le frottement repart vers le drain.
- `z3_mist_crawler_talk.combat.acts.tap_wall.label` : Taper contre la paroi

## `z4_merchant` — [PROPOSITION]

`game/data/zones/z4_undercity/dialogues.json`

- `z4_merchant_refaits.z4_merchant_choice.label` : Parler d’un prix qui ne soit pas du métal
- `nodes.choice.text` : Il compte ce que laisse un client avant et après la greffe. À la fin, il retourne le linge.
- `nodes.choice.options.z4_merchant_choice_check.label` : Lui montrer ce qui manque au compte
- `nodes.choice.options.z4_merchant_choice_alternate.label` : Lire les marques d’assemblage
- `nodes.choice.options.z4_merchant_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Quelqu’un paie le reste. C’est rarement celui qui porte le bras. »
- `nodes.choice_success.options.z4_merchant_choice_accept.label` : Accepter l’huile et son avertissement
- `nodes.choice_success.options.z4_merchant_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Il remet les boulons dans sa poche. « On règle en fer. »
- `nodes.choice_failure.options.z4_merchant_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z4_merchant_choice_recover.label` : Revenir sans insister

## `z4_old_bandit` — [PROPOSITION]

`game/data/zones/z4_undercity/dialogues.json`

- `z4_bandit_testimony.z4_old_bandit_choice.label` : Refuser qu’il transforme l’aveu en marché
- `nodes.choice.text` : Au seuil, une ombre change de pied. Le vieil homme ne lève pas les yeux.
- `nodes.choice.options.z4_old_bandit_choice_check.label` : Le laisser parler sans le couvrir
- `nodes.choice.options.z4_old_bandit_choice_threat.label` : Préparer la cordée au pas qui vient
- `nodes.choice.options.z4_old_bandit_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Tu n’as rien à me devoir. » Le pas au seuil s’éloigne.
- `nodes.choice_success.options.z4_old_bandit_choice_accept.label` : Retenir l’aveu, rien de plus
- `nodes.choice_success.options.z4_old_bandit_choice_accept.effects.flags.0` : z4_bandit_unshielded
- `nodes.choice_success.options.z4_old_bandit_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le tabouret racle la pierre.
- `nodes.choice_failure.options.z4_old_bandit_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z4_old_bandit_choice_recover.label` : Revenir sans insister

## `z4_witness` — [PROPOSITION]

`game/data/zones/z4_undercity/dialogues.json`

- `z4_witness_testimony.z4_witness_choice.label` : L’écouter jusqu’au bout, sans la relancer
- `nodes.choice.text` : Elle pose les mains à plat et attend de savoir ce que vous ferez de sa parole.
- `nodes.choice.options.z4_witness_choice_check.label` : Lui promettre de transmettre ses mots sans les changer
- `nodes.choice.options.z4_witness_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Alors ne dis pas que le passage était vide. Dis que j’étais là et que j’ai entendu. »
- `nodes.choice_success.options.z4_witness_choice_accept.label` : Promettre de garder son témoignage
- `nodes.choice_success.options.z4_witness_choice_accept.effects.flags.0` : z4_witness_trust
- `nodes.choice_success.options.z4_witness_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Elle retire ses mains. Ce silence-là lui appartient.
- `nodes.choice_failure.options.z4_witness_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z4_witness_choice_recover.label` : Revenir sans insister

## `z4_grafted_hound_talk` — [PROPOSITION]

`game/data/zones/z4_undercity/encounters.json`

- `z4_grafted_hound_talk.combat.reprisal.text` : Les mâchoires se referment sur le bruit de ton pas.
- `z4_grafted_hound_talk.combat.acts.look_away.label` : Détourner le regard
- `z4_grafted_hound_talk.combat.acts.look_away.effects.text` : La Meute cesse d’avancer en cercle.
- `z4_grafted_hound_talk.combat.acts.share_meat.label` : Lancer une ration derrière la Meute
- `z4_grafted_hound_talk.combat.acts.share_meat.effects.text` : Les chiens laissent l’espace se rouvrir.
- `z4_grafted_hound_talk.combat.acts.back_away.label` : Reculer de côté
- `z4_grafted_hound_talk.combat.acts.back_away.effects.text` : Le premier museau se baisse.
- `z4_grafted_hound_talk.combat.acts.meet_eyes.label` : Fixer le premier chien

## `z5_mirror_vision` — [PROPOSITION]

`game/data/zones/z5_scientist_home/dialogues.json`

- `z5_vision_two.z5_mirror_vision_choice.label` : Mettre à l’épreuve la soirée promise
- `nodes.choice.text` : Les deux assiettes sont là. La voix ne dit jamais ce qui se passe après le gâteau.
- `nodes.choice.options.z5_mirror_vision_choice_check.label` : Nommer le détail que la voix n’a pas changé
- `nodes.choice.options.z5_mirror_vision_choice_check.on_fail_fight.also_complete.0` : z5_reflection_done
- `nodes.choice.options.z5_mirror_vision_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : L’image revient. Cette fois, la seconde place reste vide.
- `nodes.choice_success.options.z5_mirror_vision_choice_accept.label` : Garder l’image sans la croire
- `nodes.choice_success.options.z5_mirror_vision_choice_accept.effects.flags.0` : z5_mirror_doubt
- `nodes.choice_success.options.z5_mirror_vision_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Les assiettes bougent sans bruit.
- `nodes.choice_failure.options.z5_mirror_vision_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z5_mirror_vision_choice_recover.label` : Revenir sans insister

## `z5_notebook` — [PROPOSITION]

`game/data/zones/z5_scientist_home/dialogues.json`

- `z5_page_two.z5_notebook_choice.label` : Mettre les deux heures de la page en regard
- `nodes.choice.text` : Tu repères la même pression dans les deux traits. Elle a attendu avant d’ajouter la dernière ligne.
- `nodes.choice.options.z5_notebook_choice_check.label` : Distinguer la note d’heure du souvenir
- `nodes.choice.options.z5_notebook_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Rien sur cette page ne dit qu’il est rentré. La marge ne corrige pas cette absence.
- `nodes.choice_success.options.z5_notebook_choice_accept.label` : Garder la page telle qu’elle est
- `nodes.choice_success.options.z5_notebook_choice_accept.effects.flags.0` : z5_notebook_hour
- `nodes.choice_success.options.z5_notebook_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Tu ne retrouves plus l’ordre des traits. La page te revient néanmoins en mémoire.
- `nodes.choice_failure.options.z5_notebook_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z5_notebook_choice_recover.label` : Revenir sans insister

## `z5_pantry` — [PROPOSITION]

`game/data/zones/z5_scientist_home/dialogues.json`

- `z5_pantry_open.z5_pantry_choice.label` : Éprouver le bouchon du dernier bocal
- `nodes.choice.text` : Le verre tient, la cire non. Le bocal peut être ouvert sans répandre ce qu’il contient.
- `nodes.choice.options.z5_pantry_choice_check.label` : Le faire pivoter au creux d’un linge
- `nodes.choice.options.z5_pantry_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Sous la cire se trouvent deux provisions encore sèches.
- `nodes.choice_success.options.z5_pantry_choice_accept.label` : Prendre les provisions intactes
- `nodes.choice_success.options.z5_pantry_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : La cire tombe en miettes sur les autres bocaux. Mieux vaut ne pas les ouvrir.
- `nodes.choice_failure.options.z5_pantry_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z5_pantry_choice_recover.label` : Revenir sans insister

## `z5_reflection_talk` — [PROPOSITION]

`game/data/zones/z5_scientist_home/encounters.json`

- `z5_reflection_talk.combat.reprisal.text` : Le verre te rend le geste avant que tu le termines.
- `z5_reflection_talk.combat.acts.recognize.label` : Reconnaître la blessure qu’il copie
- `z5_reflection_talk.combat.acts.recognize.effects.text` : Il cesse d’imiter ton geste à mi-course.
- `z5_reflection_talk.combat.acts.break_rhythm.label` : Laisser sa main retomber
- `z5_reflection_talk.combat.acts.break_rhythm.effects.text` : La main d’en face ne se relève plus.
- `z5_reflection_talk.combat.acts.deny_face.label` : Prétendre que ce visage n’est pas le tien

## `z6_returned_testimony` — [PROPOSITION]

`game/data/zones/z6_laboratory/dialogues.json`

- `z6_other_night.z6_returned_testimony_choice.label` : Comparer le mot entendu avant les noms
- `nodes.choice.text` : Il connaît le ton de l’ordre, mais sa bouche hésite dès que tu demandes qui le donnait.
- `nodes.choice.options.z6_returned_testimony_choice_check.label` : Séparer le timbre de la tournure
- `nodes.choice.options.z6_returned_testimony_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : « Je suis certain du mot. Pas de la personne. » Il ne plie plus son manteau.
- `nodes.choice_success.options.z6_returned_testimony_choice_accept.label` : Conserver les deux versions du souvenir
- `nodes.choice_success.options.z6_returned_testimony_choice_accept.effects.flags.0` : z6_voice_split
- `nodes.choice_success.options.z6_returned_testimony_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Il répète mot pour mot la première version. Son regard ne revient pas.
- `nodes.choice_failure.options.z6_returned_testimony_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z6_returned_testimony_choice_recover.label` : Revenir sans insister

## `z6_supplicie_bargain` — [PROPOSITION]

`game/data/zones/z6_laboratory/dialogues.json`

- `z6_supplicie_bargain.name` : Le rythme de la pompe
- `z6_supplicie_bargain.target.0` : class:surgeon
- `z6_supplicie_bargain.target.1` : highest:int
- `z6_supplicie_bargain.nodes.start.text` : Le Supplicié regarde la courroie, puis déplace sa main à chaque tour.
- `start.z6_supplicie_bargain_choice.label` : Chercher l’arrêt d’urgence avec lui
- `nodes.choice.text` : Il ne peut pas l’atteindre. Il peut encore vous dire à quel tour le levier n’est plus sous tension.
- `nodes.choice.options.z6_supplicie_bargain_choice_check.label` : Compter avec la pulsation de la pompe
- `nodes.choice.options.z6_supplicie_bargain_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Au quatrième tour, le fer cesse de tirer. Il te fait signe de ne pas lâcher.
- `nodes.choice_success.options.z6_supplicie_bargain_choice_accept.label` : Bloquer le levier et l’aider à sortir
- `nodes.choice_success.options.z6_supplicie_bargain_choice_accept.effects.flags.0` : z6_supplicie_done
- `nodes.choice_success.options.z6_supplicie_bargain_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Il retire ses doigts de justesse. Le bâti se met à vibrer.
- `nodes.choice_failure.options.z6_supplicie_bargain_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z6_supplicie_bargain_choice_recover.label` : Revenir sans insister

## `z6_supplies` — [PROPOSITION]

`game/data/zones/z6_laboratory/dialogues.json`

- `z6_open_box.z6_supplies_choice.label` : Palper le double fond sans casser l’ampoule
- `nodes.choice.text` : Une pièce fine remue sous la toile. Le cliquet est du côté de l’ampoule.
- `nodes.choice.options.z6_supplies_choice_check.label` : Libérer le cliquet du bout du doigt
- `nodes.choice.options.z6_supplies_choice_alternate.label` : Ouvrir le cliquet par-dessous
- `nodes.choice.options.z6_supplies_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : La clé tombe sur le bandage : pas un bruit de verre.
- `nodes.choice_success.options.z6_supplies_choice_accept.label` : Prendre la clé de réserve et le nécessaire
- `nodes.choice_success.options.z6_supplies_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Le mécanisme se coince. L’ampoule est encore entière.
- `nodes.choice_failure.options.z6_supplies_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z6_supplies_choice_recover.label` : Revenir sans insister

## `z6_returned_talk` — [PROPOSITION]

`game/data/zones/z6_laboratory/encounters.json`

- `z6_returned_talk.combat.reprisal.text` : Il te frappe comme si tu venais de donner l’ordre.
- `z6_returned_talk.combat.acts.show_cloth.label` : Montrer ses mains vides
- `z6_returned_talk.combat.acts.show_cloth.effects.text` : L’homme serre le manteau au lieu d’avancer.
- `z6_returned_talk.combat.acts.name_order.label` : Nommer l’ordre, sans imiter la voix
- `z6_returned_talk.combat.acts.name_order.effects.text` : Il laisse tomber le manteau.
- `z6_returned_talk.combat.acts.repeat_order.label` : Lui redonner la consigne

## `z6_supplicie` — [PROPOSITION]

`game/data/zones/z6_laboratory/encounters.json`

- `verbs.z6_supplicie_bargain_open.label` : Demander où la courroie l’emporte

## `z7_medusa_fragment` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/dialogues.json`

- `z7_demon_vision.z7_medusa_fragment_choice.label` : Comparer précisément les trois récits
- `nodes.choice.text` : L’écart entre les récits ne porte pas sur le clic. Il porte sur qui a parlé après lui.
- `nodes.choice.options.z7_medusa_fragment_choice_check.label` : Rapprocher les heures et les voix
- `nodes.choice.options.z7_medusa_fragment_choice_alternate.label` : Opposer l’aveu à la vision
- `nodes.choice.options.z7_medusa_fragment_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : L’aveu, le registre et la vision ne répondent pas à la même question. Le Démon compte sur cette confusion.
- `nodes.choice_success.options.z7_medusa_fragment_choice_accept.label` : Garder les trois versions distinctes
- `nodes.choice_success.options.z7_medusa_fragment_choice_accept.effects.flags.0` : z7_testimony_weighed
- `nodes.choice_success.options.z7_medusa_fragment_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Une version semble avaler les deux autres. Il faut pouvoir les séparer de nouveau.
- `nodes.choice_failure.options.z7_medusa_fragment_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z7_medusa_fragment_choice_recover.label` : Revenir sans insister

## `z7_scene_s10_fifty_years` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/dialogues.json`

- `z7_bargain_offer.z7_scene_s10_fifty_years_choice.label` : Faire préciser qui parle pour la Fille
- `nodes.choice.text` : La voix répète le dernier mot. Elle ne donne jamais le même poids à la dernière syllabe.
- `nodes.choice.options.z7_scene_s10_fifty_years_choice_check.label` : Rompre le rythme de l’imitation
- `nodes.choice.options.z7_scene_s10_fifty_years_choice_check.on_fail_fight.also_complete.0` : z7_demon_done
- `nodes.choice.options.z7_scene_s10_fifty_years_choice_threat.label` : Donner le signal avant sa réponse
- `nodes.choice.options.z7_scene_s10_fifty_years_choice_threat.fight.also_complete.0` : z7_demon_done
- `nodes.choice.options.z7_scene_s10_fifty_years_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Le sourire se défait. Pendant une seconde, plus rien ne répond à sa place.
- `nodes.choice_success.options.z7_scene_s10_fifty_years_choice_accept.label` : Refuser qu’elle réponde pour vous
- `nodes.choice_success.options.z7_scene_s10_fifty_years_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Les câbles se tendent d’un seul coup.
- `nodes.choice_failure.options.z7_scene_s10_fifty_years_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z7_scene_s10_fifty_years_choice_recover.label` : Revenir sans insister

## `z7_scene_s8_key` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/dialogues.json`

- `z7_key_prayer.z7_scene_s8_key_choice.label` : Distinguer le refus de la réponse
- `nodes.choice.text` : La réponse vient après le clic. Ce n’est qu’alors que les yeux s’éteignent.
- `nodes.choice.options.z7_scene_s8_key_choice_check.label` : Reconstituer l’ordre des signaux
- `nodes.choice.options.z7_scene_s8_key_choice_alternate.label` : Lire la coupure dans la colonne
- `nodes.choice.options.z7_scene_s8_key_choice_withdraw.label` : Renoncer et revenir
- `nodes.choice_success.text` : Tu reconnais deux signaux, non un ordre répété : la colonne n’écoute plus de la même manière.
- `nodes.choice_success.options.z7_scene_s8_key_choice_accept.label` : Retenir quand la clé a pris le relais
- `nodes.choice_success.options.z7_scene_s8_key_choice_accept.effects.flags.0` : z7_signal_split
- `nodes.choice_success.options.z7_scene_s8_key_choice_refuse.label` : Ne rien accepter
- `nodes.choice_failure.text` : Tu retiens le clic, pas ce qui lui succède.
- `nodes.choice_failure.options.z7_scene_s8_key_choice_accept_failure.label` : En rester là
- `nodes.choice_failure.options.z7_scene_s8_key_choice_recover.label` : Revenir sans insister

## `z7_hollow_chorus_talk` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/encounters.json`

- `z7_hollow_chorus_talk.combat.reprisal.text` : Le chœur te répond d’un seul coup.
- `z7_hollow_chorus_talk.combat.acts.do_not_answer.label` : Ne pas répondre au prénom
- `z7_hollow_chorus_talk.combat.acts.do_not_answer.effects.text` : La voix attend une réponse et n’en reçoit aucune.
- `z7_hollow_chorus_talk.combat.acts.let_pass.label` : Laisser la voix passer sans la suivre
- `z7_hollow_chorus_talk.combat.acts.let_pass.effects.text` : La brume parle une dernière fois, ailleurs.
- `z7_hollow_chorus_talk.combat.acts.imitate.label` : Imiter la réponse du père

## Retours aux échanges précédents — [PROPOSITION]

- `nodes.start.options` de `z0_refugee_route`, `z0_beauty_test`, `z2_caretaker_breath`, `z3_witness_words`, `z6_supplicie_bargain` : Revenir à l’échange précédent.

## `z1_clockwork_patrol_talk` — [PROPOSITION]

`game/data/zones/z1_upper_city/encounters.json`

- `combat.acts.hesitate.label` : Couper le reflet de sa lampe
- `combat.acts.hesitate.effects.text` : Le faisceau cherche votre contour.
- `combat.acts.reassure.label` : Présenter le signal de ronde
- `combat.acts.reassure.effects.text` : La patrouille reprend son trajet.
- `combat.acts.provoke.label` : Faire briller une lame
- `combat.reprisal.text` : Le faisceau s’éteint juste avant le choc.

## `z1_tollkeeper_talk` — [PROPOSITION]

`game/data/zones/z1_upper_city/encounters.json`

- `combat.acts.hesitate.label` : Garder les mains au-dessus du guichet
- `combat.acts.hesitate.effects.text` : Il attend encore le paiement.
- `combat.acts.reassure.label` : Montrer une pièce de ferraille
- `combat.acts.reassure.effects.text` : Il rouvre le passage d’un cran.
- `combat.acts.provoke.label` : Donner un faux ordre de passage
- `combat.reprisal.text` : Le guichet claque contre le battant.

## `z2_vat_emergent_talk` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/encounters.json`

- `combat.acts.hesitate.label` : Imiter la pause des pompes
- `combat.acts.hesitate.effects.text` : La silhouette s’arrête lorsque les pompes s’arrêtent.
- `combat.acts.reassure.label` : Laisser la silhouette reprendre son souffle
- `combat.acts.reassure.effects.text` : Elle se retire dans la buée.
- `combat.acts.provoke.label` : Lui ordonner de replonger
- `combat.reprisal.text` : Le verre sonne dans ton dos.

## `z2_mire_leech_talk` — [PROPOSITION]

`game/data/zones/z2_vat_gardens/encounters.json`

- `combat.acts.hesitate.label` : Cesser de remuer l’eau
- `combat.acts.hesitate.effects.text` : Les rides de l’eau s’aplatissent.
- `combat.acts.reassure.label` : Se retirer hors du courant
- `combat.acts.reassure.effects.text` : La grille se referme derrière elle.
- `combat.acts.provoke.label` : Battre l’eau pour l’éloigner
- `combat.reprisal.text` : Elle remonte le courant d’un seul coup.

## `z4_complete_refait_talk` — [PROPOSITION]

`game/data/zones/z4_undercity/encounters.json`

- `combat.acts.hesitate.label` : Faire taire le cliquetis des lames
- `combat.acts.hesitate.effects.text` : Il penche la tête du côté de l’atelier.
- `combat.acts.reassure.label` : Évoquer ce que coûte une greffe
- `combat.acts.reassure.effects.text` : Il s’écarte sans baisser les yeux.
- `combat.acts.provoke.label` : Lui promettre une nouvelle pièce
- `combat.reprisal.text` : Son bras se détend d’un coup sec.

## `z4_gang_enforcer_talk` — [PROPOSITION]

`game/data/zones/z4_undercity/encounters.json`

- `combat.acts.hesitate.label` : Garder le seuil libre
- `combat.acts.hesitate.effects.text` : Il reste du côté du passage.
- `combat.acts.reassure.label` : Dire qu’aucun marché n’a été conclu
- `combat.acts.reassure.effects.text` : Il vous laisse de quoi vous retirer.
- `combat.acts.provoke.label` : Prétendre que le vieux vous doit de l’argent
- `combat.reprisal.text` : Il ne te laisse pas finir la phrase.

## `z6_failed_trial_talk` — [PROPOSITION]

`game/data/zones/z6_laboratory/encounters.json`

- `combat.acts.hesitate.label` : Déplier lentement le linge
- `combat.acts.hesitate.effects.text` : La créature cesse de reculer.
- `combat.acts.reassure.label` : Laisser la lumière à terre entre vous
- `combat.acts.reassure.effects.text` : Elle suit la lumière, pas vos pas.
- `combat.acts.provoke.label` : Lui tendre le poing fermé
- `combat.reprisal.text` : L’éprouvette se brise derrière toi.

## `z6_pump_patrol_talk` — [PROPOSITION]

`game/data/zones/z6_laboratory/encounters.json`

- `combat.acts.hesitate.label` : Se taire pendant le battement de la pompe
- `combat.acts.hesitate.effects.text` : L’automate suspend un geste.
- `combat.acts.reassure.label` : Faire signe pendant le creux du battement
- `combat.acts.reassure.effects.text` : Le battant cesse de battre contre la butée.
- `combat.acts.provoke.label` : Marteler le bâti
- `combat.reprisal.text` : L’automate tourne avant la courroie.

## `z7_wire_vessel_talk` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/encounters.json`

- `combat.acts.hesitate.label` : Faire un pas hors du faisceau
- `combat.acts.hesitate.effects.text` : Les fils perdent un point d’appui.
- `combat.acts.reassure.label` : Interrompre la réponse par un silence
- `combat.acts.reassure.effects.text` : Les fils retombent vers la paroi.
- `combat.acts.provoke.label` : Répondre au signal à voix haute
- `combat.reprisal.text` : Les fils se tendent à la place de la voix.

## `z7_demon_talk` — [PROPOSITION]

`game/data/zones/z7_medusa_heart/encounters.json`

- `combat.acts.hesitate.label` : Écouter sans prononcer le prénom
- `combat.acts.hesitate.effects.text` : La voix se brise au milieu du mot.
- `combat.acts.reassure.label` : Opposer le silence aux trois récits
- `combat.acts.reassure.effects.text` : Le Démon hésite. Il ne renonce pas.
- `combat.acts.provoke.label` : Demander à la Fille de répondre
- `combat.reprisal.text` : Le sourire change avant le coup.
