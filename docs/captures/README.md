# Captures de contrôle de l'interface — Block Miner

Captures réelles du jeu en portrait 1080 × 1920, générées hors écran par `scenes/capture.tscn` (SubViewport 1080 × 1920), sur un état de jeu représentatif (Aube profondeur 1, Empire actif, 5 sanctuaires débloqués, Faille scellée puis déverrouillée).

| Fichier | Écran contrôlé |
| --- | --- |
| `01_mine_hud.png` | HUD Mine : marque, 3 monnaies, Sanctuaires, Rituel du jour, cristal, combo, Ruée, Sentinelle, barre d'onglets |
| `02_forge.png` | Onglet Forge et palier d'aurore |
| `02b_forge_toast.png` | Toast de découverte sur un panneau : bandeau opaque au-dessus des onglets, sans masquer le titre |
| `03_empire_machines.png` | Empire, sous-onglet Installations |
| `05_empire_techs.png` | Empire, sous-onglet Technologies |
| `05b_empire_eternite.png` | Empire, sous-onglet Éternité : Forge primordiale (puits de Noyaux et de Savoir) |
| `08_relics.png` | Reliques, sous-onglet Reliques |
| `09_relics_bas.png` | Reliques verrouillées et relique de la Faille |
| `10_collection.png` | Reliques, sous-onglet Collection (codex des minerais) |
| `12_collection_faille.png` | Codex : Cœur de Nova et Faille verrouillée |
| `13_stars.png` | Étoiles : Renaissance et Renaissance assistée (active, seuil 150 %) |
| `14_stars_sceaux.png` | Étoiles : sceaux d'éternité |
| `15_stars_sceaux_bas.png` | Étoiles : bas des sceaux et puits de poussière stellaire verrouillé |
| `15b_stars_puits.png` | Étoiles : puits de poussière stellaire ouvert (sceaux et constellations complets) |
| `15c_renaissance_assistee.png` | Mine : modale de confirmation de la Renaissance assistée au seuil atteint (Plus tard / Renaître) |
| `16_quests.png` | Défis : rituel du jour et quêtes |
| `16b_quests_rendement.png` | Défis : défi de rendement répétable (Moisson de l'ère, palier suivant Cadence hors-ligne) |
| `17_quests_chroniques.png` | Défis : chroniques de l'empire |
| `18_quests_exploits.png` | Défis : exploits |
| `19_biomes_haut.png` | Modale Sanctuaires & Profondeurs (haut) |
| `21_biomes_faille.png` | Modale Sanctuaires : Faille scellée, sceau requis |
| `22_mine_faille.png` | HUD Mine dans la Faille Primordiale (nom long) |
| `23_biomes_faille_debloquee.png` | Modale Sanctuaires : Faille déverrouillée et profondeurs |
| `24_safe_mine.png` | HUD Mine avec zones sûres simulées (encoche 84 px, barre de gestes 48 px) |
| `27_safe_biomes.png` | Modale Sanctuaires avec zones sûres simulées |

## Régénérer toutes les captures

```bash
# Avec une fenêtre Godot (pas --headless) ; sortie par défaut : user://block_miner_captures
godot --path . res://scenes/capture.tscn

# Dossier de sortie personnalisé
BM_CAPTURE_DIR=/chemin/sortie godot --path . res://scenes/capture.tscn
```

Le script `scripts/tests/capture.gd` produit 31 images : les 25 ci-dessus, plus 6 autres vues (bas des installations, branche Énergie, Ambre du codex, profondeurs de l'Aube, zones sûres sur Empire et Défis).
