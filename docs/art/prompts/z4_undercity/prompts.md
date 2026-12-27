# Prompts — Z4 Bas-fonds (`z4_undercity`)

Tous les visuels sources sous `game/art_source/zones/z4_undercity/` ont été générés selon le modèle de prompt de `docs/ROADMAP.md` (peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, palette gris-brun / beige / rouille / violet sombre / rouge sang discret, sans texte ni logo) puis convertis en ASCII avec `tools/ascii_bake/bake.py` (`--kind map` pour les salles et fonds de combat, `--kind sprite --style lit` pour les ennemis et PNJ).

## Cartes et fond de combat (`1536x1024`)
- `z4_room.png` — Seuil des bas-fonds : chambre de pierre humide, grille métallique rouillée et échelle descendant du plafond à gauche, brasero allumé, câbles muraux, passage voûté à droite. Vue de dessus 3/4.
- `z4_market.png` — Le marché du métal : caverne souterraine habitée, étals de ferraille, grand brasero central et feu de camp, câbles suspendus, arches de pierre. Vue de dessus 3/4.
- `z4_workshop.png` — L'atelier de greffe : table d'opération en fer, outils chirurgicaux, bras prothétiques suspendus, câbles, lampe chaude au centre, recoin sombre avec chaise de fer. Vue de dessus 3/4.
- `z4_alley.png` — Ruelle des chiens : ruelle souterraine étroite et sombre, tuyaux rouillés, brasero éteint, ossements rongés sur les dalles, brume froide. Vue de dessus 3/4.
- `z4_den.png` — Repaire de la bande : piliers de pierre, caisses empilées, chaînes rouillées, brasero fumant, coffre bardé de fer dans l'ombre. Vue de dessus 3/4.
- `z4_room_battle.png` — Arène de combat souterraine des bas-fonds : galerie de pierre sombre, tuyaux rouillés, arches voûtées, braises lointaines, dalles humides. Vue frontale.

## Ennemis et PNJ (`1024x1024`, fond noir uni `#000000`)
- `z4_grafted_hound.png` — Chien greffé de la Meute : chien décharné et pelé, mâchoire inférieure en fer rouillé boulonnée, câbles au flanc, patte avant mécanique.
- `z4_complete_refait.png` — Refait complet : grande silhouette humaine presque entièrement remplacée par des prothèses rouillées, cage thoracique en fer, bras hydrauliques, deux yeux rouge vif et sourire trop large.
- `z4_gang_enforcer.png` — Cogneur des bas-fonds : homme adulte massif et balafré en manteau de cuir élimé, épaulière de fer boulonnée, pied-de-biche en fer rouillé.
- `z4_grafter.png` — La greffeuse : femme adulte en tablier de cuir taché, lunettes de laiton, tenant un bras prothétique rouillé et des pinces chirurgicales.
- `z4_pack.png` — La Meute : trois chiens décharnés à moitié greffés, groupés en arc tendu et affamé.
