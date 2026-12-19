# Captures de contrôle de l'interface — Block Miner

Captures réelles du jeu en portrait 1080 × 1920, générées hors écran par `scenes/capture.tscn` (SubViewport 1080 × 1920), sur un état de jeu représentatif (Aube profondeur 1, Empire actif, 5 sanctuaires débloqués, Faille scellée puis déverrouillée).

| Fichier | Écran contrôlé |
| --- | --- |
| `01_mine_hud.png` | HUD Mine : marque, 3 monnaies, Sanctuaires, Rituel du jour, recommandation contextuelle, cristal, combo, Ruée, Sentinelle, barre d'onglets |
| `01b_mine_point_faible.png` | Mine : gardien de l'Aube avec pastille de phase et label `✦ POINT FAIBLE · ×1,6 ✦` |
| `02_forge.png` | Onglet Forge et palier d'aurore |
| `02b_forge_toast.png` | Toast de découverte sur un panneau : bandeau opaque au-dessus des onglets, sans masquer le titre |
| `03_empire_machines.png` | Empire, sous-onglet Installations (modes et module d'optimisation) |
| `05_empire_techs.png` | Empire, sous-onglet Technologies |
| `05b_empire_eternite.png` | Empire, sous-onglet Éternité : Forge primordiale (puits de Noyaux et de Savoir) |
| `05c_empire_specialisations.png` | Empire, sous-onglet Éternité : spécialisations éternelles (4 branches) |
| `06b_empire_atelier.png` | Empire, sous-onglet Atelier : stock de minerais par catégorie et kits de modules |
| `06c_empire_atelier_recettes.png` | Empire, sous-onglet Atelier : recettes de raffinage (Fonte d'éclats, Concentration de savoir, Cristallisation) |
| `08_relics.png` | Reliques, sous-onglet Reliques |
| `09_relics_bas.png` | Reliques verrouillées et relique de la Faille |
| `10_collection.png` | Reliques, sous-onglet Collection (codex des minerais) |
| `12_collection_faille.png` | Codex : Cœur de Nova et Faille verrouillée |
| `13_stars.png` | Étoiles : Renaissance et Renaissance assistée (active, seuil 150 %) |
| `13b_stars_doctrines.png` | Étoiles : doctrines de l'Empire (4 doctrines, active/choisie, retour au cycle neutre) |
| `14_stars_sceaux.png` | Étoiles : sceaux d'éternité |
| `15_stars_sceaux_bas.png` | Étoiles : bas des sceaux et puits de poussière stellaire verrouillé |
| `15b_stars_puits.png` | Étoiles : puits de poussière stellaire ouvert (sceaux et constellations complets) |
| `15c_renaissance_assistee.png` | Mine : modale de confirmation de la Renaissance assistée au seuil atteint (Plus tard / Renaître) |
| `16_quests.png` | Défis : tableau de bord de progression, rituel du jour et quêtes |
| `16b_quests_rendement.png` | Défis : défi de rendement répétable (Moisson de l'ère, palier suivant Cadence hors-ligne) |
| `16c_quests_expeditions.png` | Défis : panneau Expéditions de la Faille déverrouillées (victoires, accès aux difficultés) |
| `16d_expedition_modale.png` | Modale d'expédition : choix de la difficulté et des récompenses |
| `16e_expedition_salle.png` | Expédition en cours : salle, action « Frapper la salle » et journal |
| `16f_quests_defis_eternels.png` | Défis : section Défis éternels à modificateurs (défi actif, rangs, modificateurs, récompenses) |
| `17_quests_chroniques.png` | Défis : chroniques de l'empire |
| `18_quests_exploits.png` | Défis : exploits |
| `19_biomes_haut.png` | Modale Sanctuaires & Profondeurs (haut) |
| `19b_biomes_maitrise.png` | Modale Sanctuaires : panneau de maîtrise de l'Aube (paliers, progression, bonus permanent, récompense) |
| `21_biomes_faille.png` | Modale Sanctuaires : Faille scellée, sceau requis |
| `22_mine_faille.png` | HUD Mine dans la Faille Primordiale (nom long) |
| `23_biomes_faille_debloquee.png` | Modale Sanctuaires : Faille déverrouillée et profondeurs |
| `24_safe_mine.png` | HUD Mine avec zones sûres simulées (encoche 84 px, barre de gestes 48 px) |
| `27_safe_biomes.png` | Modale Sanctuaires avec zones sûres simulées |
| `28_onboarding_1_frappe.png` | Onboarding HUD, étape 1 : première frappe (« Frapper le cristal ») |
| `29_onboarding_2_premiere_amelioration.png` | Onboarding HUD, étape 2 : première amélioration (« Ouvrir la Forge ») |
| `30_onboarding_3_sentinelle.png` | Onboarding HUD, étape 3 : Sentinelle |
| `31_onboarding_4_empire.png` | Onboarding HUD, étape 4 : Empire minier |
| `32_onboarding_5_renaissance.png` | Onboarding HUD, étape 5 : Renaissance |
| `33_guide_reglages.png` | Réglages : guide de démarrage dynamique avec états Validée / En cours / À venir |

## Régénérer toutes les captures

```bash
# Avec une fenêtre Godot (pas --headless) ; sortie par défaut : user://block_miner_captures
godot --path . res://scenes/capture.tscn

# Dossier de sortie personnalisé
BM_CAPTURE_DIR=/chemin/sortie godot --path . res://scenes/capture.tscn
```

Le script `scripts/tests/capture.gd` produit 47 images : les 41 ci-dessus, plus 6 autres vues de contrôle (bas des installations, branche Énergie, Ambre du codex, profondeurs de l'Aube, zones sûres sur Empire et Défis). Les 10 captures V3 (`01b`, `05c`, `06b`, `06c`, `13b`, `16c`, `16d`, `16e`, `16f`, `19b`) et les 6 captures d'onboarding (`28` à `33`) ont été ajoutées pour cette refonte ; elles supposent un écran de 1080 × 1920 et ne remplacent pas une vérification sur appareil réel.
