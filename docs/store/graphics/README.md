# Graphismes de la fiche Google Play — Block Miner

Ce dossier contient les visuels prêts à importer dans Play Console, dans **Grow users > Store presence > Main store listing > Graphics**. Les formats et dimensions suivent les règles Google Play (vérifiées sur l'aide officielle « Add preview assets to showcase your app »).

## Fichiers

| Fichier | Emplacement Play Console | Format | Poids |
| --- | --- | --- | --- |
| `icon_512.png` | App icon | 512 × 512 px, PNG 32 bits RGBA (canal alpha, fond opaque plein cadre, sans coins arrondis ni ombre) | 190 Ko (max 1 024 Ko) |
| `feature_graphic_1024x500.png` | Feature graphic | 1024 × 500 px, PNG 24 bits RGB sans alpha | 602 Ko |
| `screenshots/01_mine_coeur_de_nova.png` | Phone screenshot 1 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 544 Ko |
| `screenshots/02_coup_cristal.png` | Phone screenshot 2 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 594 Ko |
| `screenshots/03_gardien_ruee.png` | Phone screenshot 3 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 579 Ko |
| `screenshots/04_forge.png` | Phone screenshot 4 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 405 Ko |
| `screenshots/05_reliques.png` | Phone screenshot 5 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 402 Ko |
| `screenshots/06_constellation.png` | Phone screenshot 6 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 371 Ko |
| `screenshots/07_defis.png` | Phone screenshot 7 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 392 Ko |
| `screenshots/08_sanctuaires.png` | Phone screenshot 8 | 1080 × 1920 px, PNG 24 bits RGB sans alpha, 9:16 | 252 Ko |
| `logo_block_miner.svg` | Source vectorielle du logo (512 × 512) | SVG | 6 Ko |

- `icon_512.png` est le logo Block Miner adapté pour la fiche Play Store : fond bleu nuit plein cadre, cristal cyan/violet, éclat doré, anneau et étincelles. Google Play applique lui-même le masque arrondi (rayon de 30 %) et l'ombre.
- `feature_graphic_1024x500.png` est la bannière : illustration de la pioche dorée frappant un cristal sous une aurore, titre « Block Miner », slogan « Creusez. Enchaînez. Brillez. » et deux repères « 5 sanctuaires » / « Gardiens & reliques ». Les éléments importants restent au centre, loin des zones de coupe.
- Les 8 captures sont de **vraies captures du jeu** en 1080 × 1920 (interface en français), sans cadre de téléphone ni texte ajouté. À importer dans l'ordre 01 → 08.
- Les captures couvrent : le minage dans le Cœur de Nova, un coup sur le cristal, le Gardien de l'Aube pendant la Ruée d'Aurore, la Forge céleste, les Reliques, la Constellation, les Défis et les Sanctuaires.

## Import dans Play Console

1. Ouvrir **Grow users > Store presence > Main store listing > Graphics**.
2. **App icon** : importer `icon_512.png`.
3. **Feature graphic** : importer `feature_graphic_1024x500.png`.
4. **Phone screenshots** : importer les 8 PNG de `screenshots/` dans l'ordre `01` → `08`.
5. Coller les textes alternatifs ci-dessous (140 caractères maximum chacun), puis enregistrer.

## Textes alternatifs (alt text)

- **Icône** : Logo Block Miner : un grand cristal bleu et violet avec un éclat doré, entouré d'un anneau lumineux sur fond bleu nuit.
- **Bannière** : Bannière Block Miner : une pioche dorée frappe un cristal lumineux sous une aurore, slogan Creusez. Enchaînez. Brillez.
- **01** : Écran de minage du Cœur de Nova : cristal à 30 PV, pioche stellaire et jauge de Ruée.
- **02** : Minage dans le Sanctuaire de l'Aube : coup sur le cristal, +29 éclats et combo ×1,03.
- **03** : Combat contre le Gardien de l'Aube avec la Ruée d'Aurore active et les éclats multipliés par 3.
- **04** : Forge céleste : améliorations Pic d'Aurore, Résonance, Sentinelle et Veine dorée au palier 5 sur 5.
- **05** : Reliques : cinq trésors de gardiens à affiner avec des cristaux.
- **06** : Constellation : Renaissance et bénédictions éternelles pour progresser plus vite.
- **07** : Défis : rituel du jour, trois quêtes quotidiennes et exploits à réclamer.
- **08** : Sanctuaires : la carte céleste des cinq mondes de Block Miner.
