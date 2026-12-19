# Captures de contrôle de l'interface — Block Miner

Captures réelles du jeu en portrait 1080 × 1920, générées hors écran par `scenes/capture.tscn` (SubViewport 1080 × 1920), sur un état de jeu représentatif (Aube profondeur 1, Empire actif, 5 sanctuaires débloqués, Faille scellée puis déverrouillée).

Refonte UX/UI V5 : HUD à monnaies progressives, bandeau de recommandation cliquable (masqué pendant le guide), Forge compacte, sous-onglets progressifs dans Étoiles (Renaissance / Doctrines / Constellations / Sceaux) et Défis (Aujourd'hui / Objectifs / Activités / Bilan), sous-onglets dynamiques dans l'Empire (Atelier et Éternité révélés à leur déblocage), Codex dans Reliques, actions nommées par leur effet (`Construire` / `Améliorer`).

| Fichier | Écran contrôlé |
| --- | --- |
| `01_mine_hud.png` | HUD Mine : marque, 3 monnaies, Sanctuaires, Rituel du jour, recommandation cliquable, cristal, combo, Ruée, Sentinelle, barre d'onglets |
| `01b_mine_point_faible.png` | Mine : gardien de l'Aube avec pastille de phase et label `✦ POINT FAIBLE · ×1,6 ✦` |
| `02_forge.png` | Forge compacte : palier d'aurore sur une ligne, aperçus d'amélioration sur une ligne, descriptions masquées une fois le premier niveau acheté |
| `02b_forge_toast.png` | Toast de découverte sur un panneau : bandeau opaque au-dessus des onglets, sans masquer le titre |
| `03_empire_machines.png` | Empire, sous-onglet Installations : sous-onglets dynamiques, boutons `Améliorer`, mode et module contextuels |
| `04_empire_machines_bas.png` | Empire, bas des installations |
| `05_empire_techs.png` | Empire, sous-onglet Technologies |
| `05b_empire_eternite.png` | Empire, sous-onglet Éternité : Forge primordiale (puits de Noyaux et de Savoir) |
| `05c_empire_specialisations.png` | Empire, sous-onglet Éternité : spécialisations éternelles (4 branches) |
| `06_empire_techs_energie.png` | Empire, branche Technologies Énergie |
| `06b_empire_atelier.png` | Empire, sous-onglet Atelier : stock de minerais par catégorie et kits de modules |
| `06c_empire_atelier_recettes.png` | Empire, sous-onglet Atelier : recettes de raffinage (Fonte d'éclats, Concentration de savoir, Cristallisation) |
| `08_relics.png` | Reliques, sous-onglet Reliques (résumé allégé, reliques verrouillées sans description) |
| `09_relics_bas.png` | Reliques verrouillées et relique de la Faille |
| `10_collection.png` | Reliques, sous-onglet Codex (minerais) |
| `11_collection_ambre.png` | Codex : minerais de la Forge d'Ambre |
| `12_collection_faille.png` | Codex : Cœur de Nova et Faille verrouillée |
| `13_stars.png` | Étoiles, sous-onglet Renaissance : carte Renaissance et Renaissance assistée (active, seuil 150 %) |
| `13b_stars_doctrines.png` | Étoiles, sous-onglet Doctrines : 4 doctrines (active, disponible, choisie) |
| `13c_stars_constellations.png` | Étoiles, sous-onglet Constellations : bénédictions éternelles |
| `14_stars_sceaux.png` | Étoiles, sous-onglet Sceaux : sceaux d'éternité |
| `15_stars_sceaux_bas.png` | Étoiles, bas des sceaux et puits de poussière stellaire |
| `15b_stars_puits.png` | Étoiles : puits de poussière stellaire ouvert (sceaux et constellations complets) |
| `15c_renaissance_assistee.png` | Mine : modale de confirmation de la Renaissance assistée au seuil atteint (Plus tard / Renaître) |
| `16_quests.png` | Défis, sous-onglet Aujourd'hui : rituel du jour et quêtes du jour seules |
| `16b_quests_rendement.png` | Défis, Objectifs : défi de rendement répétable (Moisson de l'ère) |
| `16c_quests_expeditions.png` | Défis, Activités : expéditions de la Faille déverrouillées et défis éternels |
| `16d_expedition_modale.png` | Modale d'expédition : choix de la difficulté et des récompenses |
| `16e_expedition_salle.png` | Expédition en cours : salle, action « Frapper la salle » et journal |
| `16f_quests_defis_eternels.png` | Défis, Activités : défis éternels à modificateurs (défi actif, rangs, modificateurs, récompenses) |
| `16g_quests_bilan.png` | Défis, sous-onglet Bilan : tableau de bord seul, sans recommandation dupliquée |
| `17_quests_chroniques.png` | Défis, Objectifs : chroniques triées (réclamables, en cours, obtenues) |
| `18_quests_exploits.png` | Défis, Objectifs : exploits triés |
| `19_biomes_haut.png` | Modale Sanctuaires & Profondeurs (haut) |
| `19b_biomes_maitrise.png` | Modale Sanctuaires : panneau de maîtrise de l'Aube (paliers, progression, bonus permanent, récompense) |
| `20_biomes_profondeurs.png` | Modale Sanctuaires : liste des profondeurs |
| `21_biomes_faille.png` | Modale Sanctuaires : Faille scellée, sceau requis |
| `22_mine_faille.png` | HUD Mine dans la Faille Primordiale (nom long) |
| `23_biomes_faille_debloquee.png` | Modale Sanctuaires : Faille déverrouillée et profondeurs |
| `24_safe_mine.png` | HUD Mine avec zones sûres simulées (encoche 84 px, barre de gestes 48 px) |
| `25_safe_empire.png` | Empire avec zones sûres simulées |
| `26_safe_quests.png` | Défis avec zones sûres simulées |
| `27_safe_biomes.png` | Modale Sanctuaires avec zones sûres simulées |
| `28_onboarding_1_frappe.png` | Onboarding HUD, étape 1 : première frappe, HUD à une seule monnaie, recommandation masquée |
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

Le script `scripts/tests/capture.gd` produit 49 images, toutes listées ci-dessus. Les captures supposent un écran de 1080 × 1920 et ne remplacent pas une vérification sur appareil réel.
