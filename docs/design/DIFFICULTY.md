# Difficulté (alpha)

Cible du créateur : aussi dure que Fear & Hunger. Aucun fichier ni contenu de ce jeu n'est utilisé.

## Combats

Taux de victoire de face, 100 combats par ennemi, groupe des trois fiches prêtes à jouer, sans soin ni parole (`godot --headless --path game --script res://systems/balance.gd`). « Fuite réussie » : mêmes combats en ne tentant que la fuite.

| Ennemi | Rang | Cible | Victoires | Rounds moyens | Fuite réussie |
|---|---|---|---|---|---|
| z0_sentinel | normal | 55–70 % | 68 % | 3,5 | 99 % |
| z0_mantis_bride | élite | 30–45 % | 44 % | 4,5 | 98 % |
| z1_clockwork_patrol | normal | 55–70 % | 59 % | 5,3 | 100 % |
| z1_obedient_enforcer | normal | 55–70 % | 62 % | 4,6 | 100 % |
| z1_tollkeeper | élite | 30–45 % | 31 % | 6,5 | 100 % |
| z2_vat_emergent | normal | 55–70 % | 67 % | 5,5 | 99 % |
| z2_mire_leech | normal | 55–70 % | 65 % | 5,4 | 100 % |
| z2_vat_warden | élite | 30–45 % | 43 % | 28,2 | 100 % |
| z3_mist_crawler | normal | 55–70 % | 60 % | 4,0 | 100 % |
| z4_grafted_hound | normal | 55–70 % | 64 % | 3,7 | 100 % |
| z4_complete_refait | élite | 30–45 % | 33 % | 6,1 | 100 % |
| z4_gang_enforcer | normal | 55–70 % | 66 % | 5,7 | 100 % |
| z5_reflection | normal | 55–70 % | 59 % | 5,4 | 100 % |
| z6_failed_trial | normal | 55–70 % | 64 % | 6,2 | 100 % |
| z6_returned | normal | 55–70 % | 65 % | 16,3 | 100 % |
| z6_pump_patrol | normal | 55–70 % | 58 % | 6,8 | 100 % |
| z7_wire_vessel | normal | 55–70 % | 62 % | 5,1 | 100 % |
| z7_hollow_chorus | non létal | — | 0 % sans Parler | 49,9 | 100 % |
| z7_demon, sans préparation | boss final | 15–30 % | 22 % | 8,8 | 100 % |
| z7_demon, avec préparation | boss final | 45–60 % | 52 % | 6,5 | 100 % |

Réglages : la plupart des ennemis agissent deux fois par tour (trois pour le Rampant de la brume et le Vaisseau de fils). Un round de surprise ne donne qu'une action, et un ennemi s'arrête après une annonce pour laisser le temps de réagir. Le Reflet a 2,5 fois les PV de l'original.

Le Chœur creux ne peut plus être tué : il faut utiliser **Parler** pour remplir sa jauge de Pitié, puis l’épargner. Le banc d’essai sans Parler ne mesure pas les chances de le résoudre ; les 0 % ne sont pas comparables aux cibles des combats ordinaires.

Ces chiffres remplacent le critère « mort face à la Sentinelle sous 5 % » de `VERTICAL_SLICE.md` § 6.6.

## Préparer le Démon

| Préparation | Effet |
|---|---|
| Réunir les trois versions de la nuit (dont la vision du miroir, zone Z5) | −24 PV |
| Faire taire l'Écho de la Fille sans le combattre | −20 PV |

## Ressources

- **Lumière** : une lanterne, une fiole d'huile et une torche par envoyé au départ, trois torches sur le chemin, une fiole d'huile possible par troc dans les bas-fonds. Soit 120 à 150 pas éclairés pour environ 220 pas de chemin principal (55 à 70 %) : la brume doit être traversée.
- **Soins** : un bandage pour le groupe au départ, puis quelques rares caches.
- **Feux de camp** : un par zone, aucun autre. Le repos ne guérit pas les blessures : un membre perdu le reste tant qu'un implant ne le remplace pas.
- **Brume et obscurité** : pénalités inchangées.

Contre beaucoup d'ennemis, fuir ou résoudre une rencontre sans violence est le choix le plus sûr.
