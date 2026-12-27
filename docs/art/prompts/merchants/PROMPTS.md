# Prompts — Marchands transhumanistes & Implants

Tous les assets suivent le modèle de prompt de `docs/ROADMAP.md` : peinture numérique semi-réaliste, dark fantasy cyberpunk médiéval, style RPG d’horreur 2D. Proportions réalistes, ni cartoon ni chibi. Palette gris-brun, beige, rouille, violet sombre, rouge sang, vert toxique pour les cuves et les écrans de Medusa. Éclairage chaud de torche, ombres profondes, silhouette nette sur fond noir uni. Aucun texte, aucun logo.

Cuisson : `tools/ascii_bake/bake.py --kind sprite --style lit --cell 5x8 --fs 7 --ring 1`, avec `--height 640` pour les portraits et `--height 160` pour les icônes.

## Portraits de marchands (`game/art_source/npcs/merchant_*.png` -> `game/assets/baked/npcs/merchant_*.png`)

- `merchant_z1_grafter` : Portrait buste de face d'un chirurgien clandestin du marché noir, adulte maigre vêtu d'un tablier de cuir taché de rouille et de câbles chirurgicaux, lunettes de soudure asymétriques en laiton, un bras mécanique fin tenant une pince.
- `merchant_z2_harvester` : Portrait buste de face d'un vidangeur des cuves, adulte massif portant un masque respirateur en laiton oxydé et un manteau ciré trempé, tubes translucides vert toxique reliés à son col.
- `merchant_z4_broker` : Portrait buste de face d'une ferrailleuse du Marché de Métal, femme adulte au visage marqué de sutures chromées, manteau lourd garni de chaînes et de pièces mécaniques, un œil de verre luisant faiblement.
- `merchant_z6_renegade` : Portrait buste de face d'un ancien assistant de laboratoire renégat, homme adulte âgé au crâne relié par des fils de cuivre à un collier mécanique, blouse déchirée sur une cuirasse de câbles.

## Icônes d'implants (`game/art_source/implants/*.png` -> `game/assets/baked/implants/*.png`)

4 planches 2×2, composées de quatre objets isolés sur fond noir sans jonction entre cases, découpées en 16 icônes de 512×512 :
- `sheet_1.png` : `medusa_optic`, `piston_arm`, `vat_siphon`, `exodia_relay`
- `sheet_2.png` : `brass_larynx`, `chrome_ribs`, `nerve_overclock`, `blood_capacitor`
- `sheet_3.png` : `memory_spike`, `rust_tendons`, `toxic_gland`, `clockwork_heart`
- `sheet_4.png` : `silver_tongue`, `hollow_spine`, `jester_lens`, `key_splinter`
