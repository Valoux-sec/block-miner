# Analyse de PickCrafter 6.0.47 et conception de Block Miner

> Note : le dossier local `analysis/` (XAPK décompressé et sources analysées) n'est pas versionné dans ce dépôt public ; les chemins ci-dessous décrivent le poste d'analyse.

## 1. Source analysée

Fichier : `PickCrafter_+Idle+Mine+Clicker_6.0.47_APKPure.xapk` (dans les téléchargements de l'utilisateur).

L'XAPK a été décompressé dans `analysis/xapk/` :

- `com.fiveamp.pickcrafterapp.apk` : APK de base ;
- `config.arm64_v8a.apk` : bibliothèques natives arm64 ;
- `manifest.json` : métadonnées XAPK.

Les APK ont ensuite été décompressés dans `analysis/base/` et `analysis/native/`.

## 2. Constats techniques

| Élément | Valeur observée |
|---|---|
| Moteur | Unity `6000.3.20f1` |
| Package | `com.fiveamp.pickcrafterapp` |
| Version | 6.0.47 (versionCode `1796762030`) |
| SDK | minSdk 32, targetSdk 36 |
| Scripting | IL2CPP (`libil2cpp.so` arm64, `global-metadata.dat` de 11,4 Mo) |
| Volume | environ 13 200 fichiers dans `assets/bin/Data` |
| Décompilation Java | via jadx 1.5.7 : 13 944 classes sur 13 945 traitées (99 %), 206 erreurs ; sources dans `analysis/java_src/`, surtout SDK, publicités et wrapper `com.fiveamp` |

Un balayage des chaînes de `global-metadata.dat` (`analysis/metadata_scan.txt`) a mis en évidence **1 152 scripts C#** couvrant notamment : `Ability`, `Ascension`, `Biome`, `Boss`, `Chest`, `Furnace`, `Artifact`, `Achievement`, `Prestige`, des événements, ainsi que des modules IAP, publicités et PlayFab.

Un balayage des assets (`analysis/asset_scan.txt`) a relevé les chaînes et tailles principales, sans extraction approfondie des bundles Unity.

### Limites de l'analyse

- La décompilation C# complète n'a pas été possible : Il2CppDumper nécessite .NET 7, absent de la machine (seul .NET 10 est installé, et `DOTNET_ROLL_FORWARD=Major` n'a pas suffi).
- La décompilation Java via jadx a traité 99 % des classes (13 944 / 13 945) mais s'est terminée avec 206 erreurs ; les sources obtenues concernent surtout le SDK, les publicités et le wrapper.
- Les bundles d'assets Unity n'ont pas été décortiqués.
- L'analyse est donc **structurelle et statique** : elle a servi à comprendre le genre, les systèmes et les boucles de jeu, pas à copier du contenu.

Aucun asset, texte, code, nom ou identifiant de PickCrafter n'est réutilisé dans le remake.

## 3. Boucle de jeu retenue

Le remake **Block Miner** reprend les grandes idées du genre (minage au toucher, progression par paliers, automatisation, reliques, Renaissance, défis quotidiens) avec un univers, des noms, des visuels et des règles propres. La refonte en fait un jeu idle/clicker minier complet :

- **6 sanctuaires et 18 profondeurs** : 3 profondeurs par biome (Aube, Jade, Saphir, Ambre, Nova, puis Faille Primordiale débloquée par sceau). Chaque profondeur durcit et enrichit les blocs, augmente les chances de filons rares et de grandes veines, et apporte un événement propre.
- **Minage** : frapper un cristal, gagner des éclats à chaque coup et à chaque fracture. Types de blocs : normal, doré (×1,5 PV / ×4 butin), minerai rare (×2,2 / ×4,5), grande veine (×4 / ×8), gardien (×8 / ×10), gardien légendaire (×1,6 / ×2,5 après une Renaissance). L'armure des profondeurs ne réduit que les frappes automatiques ; le pic du joueur l'ignore.
- **Combo et Ruée** : enchaîner les coups dans une fenêtre de temps ; la jauge de Ruée déclenche ×3 éclats pendant 8 s.
- **Forge** : 4 améliorations (Pic d'Aurore, Résonance, Sentinelle, Veine dorée).
- **Empire minier** : 6 installations (Foreuse sismique, Extracteur à pompe, Convoyeur orbital, Raffinerie de noyaux, Essaim de drones, Centrale énergétique). L'énergie produite par les centrales alimente les machines (efficacité de 35 à 100 %) ; chaque installation a un rôle propre (frappes, éclats, bonus de fracture/extracteur, Noyaux, Savoir).
- **Technologies** : 20 technologies sur 4 branches (Destruction, Extraction, Automatisation, Énergie), avec prérequis, coûts en Savoir et en Noyaux, et verrous de Renaissance. Elles persistent après la Renaissance.
- **Sentinelle et automatisation** : frappes automatiques, production d'éclats, de Savoir et de Noyaux. Les dégâts automatiques suivent l'échelle de résistance de la zone pour rester utiles en profondeur. Le hors-ligne est plafonné à 12 h (+1 h par niveau d'Autonomie complète), actif dès qu'une machine ou la Sentinelle produit, et crédite éclats, Savoir et Noyaux.
- **Reliques** : 6 reliques (dont l'Éclat Primordial de la Faille), affinage au niveau 5 avec des cristaux ; les doublons donnent des cristaux.
- **Codex** : 54 minerais (2 courants et 1 rare par profondeur, 3 par profondeur), découvertes durables, complétion par profondeur et par biome avec récompenses.
- **Renaissance** : seuil de 60 M d'éclats de l'ère, multiplié par 1,5 à chaque Renaissance ; convertit l'ère en poussière stellaire. 7 constellations permanentes (dont la Boucle maîtrisée, 6 poussières, qui débloque la Renaissance assistée) et 6 sceaux éternels (Cartes éternelles garde les profondeurs, Éveil de la Faille ouvre le biome ultime). Machines, technologies, Savoir, Noyaux, codex, sceaux, Forge primordiale, paliers de rendement, puits de poussière stellaire et Renaissance assistée sont conservés.
- **Éternité — Forge primordiale** : puits permanent de Noyaux et de Savoir (sous-onglet Éternité de l'Empire), débloqué avec le sceau de l'Éveil de la Faille. Coût initial 80 Noyaux et 600 Savoir, ×1,36 par niveau, plafonné à 1e18 et 200 niveaux ; chaque niveau donne +8 % d'éclats, de Savoir et de Noyaux produits.
- **Défis de rendement** : paliers répétables, toujours plus exigeants (plafond technique 9 999), ouverts par le sceau de l'Éveil de la Faille. Ils alternent **Moisson de l'ère** (éclats gagnés dans l'ère, base 5 M, ×2,4 par palier du même type) et **Cadence hors-ligne** (éclats/s automatiques, base 2 500, ×2,4). Récompense : 6 Noyaux et 120 Savoir, ×1,2 par palier ; affichage du palier suivant et de la progression dans l'onglet Défis.
- **Puits de poussière stellaire** : puits répétable de l'onglet Étoiles, ouvert quand les 7 constellations et les 6 sceaux sont au niveau maximum. Coût initial 8 poussières, ×1,32 par niveau, plafonné à 1e18 et 200 niveaux ; chaque niveau donne +10 % de poussière stellaire gagnée à la Renaissance. Conservé à la Renaissance.
- **Renaissance assistée** : option de confort de l'onglet Étoiles, débloquée par la constellation Boucle maîtrisée (6 poussières stellaires, 1 niveau). Seuil réglable de 100 à 500 % du seuil de Renaissance par paliers de 25 % (100 % par défaut, soit le seuil de base), cible plafonnée à 1e18 éclats ; confirmation demandée avant chaque relance par défaut, ou relance automatique dès que la cible est atteinte quand la confirmation est désactivée. La cible ne descend jamais sous le seuil de base et la relance appelle la même fonction `prestige()` : récompense et progression sont identiques à une Renaissance manuelle. Option et seuil conservés à la Renaissance, remis à zéro par la réinitialisation.
- **Gardiens à phases** : 2 ou 3 phases avec capacités propres (Voile d'aurore, Sève régénérante, Marée changeante, Armure de forge, Cœur stellaire, Écho primitif) ; gardiens légendaires après une Renaissance.
- **Événements miniers** : 9 événements temporaires non bloquants (filons riches, surcharge des machines, faille instable et événements par biome).
- **Défis et chroniques** : rituel du jour à série douce (une absence ne fait pas tout perdre), 3 quêtes quotidiennes déterministes, défis de rendement répétables (Éternité), 20 exploits, 11 chroniques de l'empire et statistiques de progression. Un tableau de bord synthétise la progression et une recommandation contextuelle discrète est affichée dans le HUD.

### Refonte V3 — systèmes interconnectés

- **Identités des sanctuaires** : chaque biome possède un passif mécanique propre (Aube : +15 % minerais, critiques renforcés en profondeur ; Jade : Savoir des fractures ×1,15+0,05×profondeur ; Saphir : oscillation périodique des machines ±8 à 12 % ; Ambre : machines ×1,12+0,04×profondeur mais énergie +8 % ; Nova : fenêtre de vulnérabilité de 3,5 s toutes les 10 s, ×1,15 à ×1,25 ; Faille : chaque frappe fait évoluer le filon jusqu'à +20 % de dégâts, minerais ×1,30). Ces effets sont visibles dans la carte des sanctuaires et dans les calculs de dégâts, de rendement et d'énergie.
- **Économie des minerais** : le Codex garde les découvertes ; le stock (`ore_stock`) et le total extrait (`ore_mined`) sont séparés et persistent. 6 catégories (communs, rares, énergétiques, industriels, primordiaux, exceptionnels) alimentent 5 recettes d'atelier : Fonte d'éclats (12 communs), Concentration de savoir (8 communs + 1 rare), Cristallisation (18 communs + 3 énergétiques), Module d'optimisation (16 communs + 4 énergétiques + 2 rares) et Distillation primordiale (6 rares + 4 primordiaux + 1 exceptionnel, donne de la poussière stellaire). Déblocages progressifs : départ, minerai rare découvert, montée en énergie, 3 niveaux de machines, Faille ouverte. Les coûts et rendements dépendent de la doctrine de l'Alchimiste et du mode Spécialisé de la Raffinerie.
- **Machines spécialisables** : 3 modes par installation (Foreuse : Perforation / Brise-armure / Surcharge ; Extracteur : Rendement / Prospection / Profondeur ; Convoyeur : Transport rapide / Tri / Optimisation ; Raffinerie : Noyaux / Rendement / Spécialisé ; Drones : Recherche / Prospection / Exploration ; Centrale : Capacité / Rendement / Surcharge), un module d'optimisation par machine (+15 % rendement, −10 % énergie) et un bilan énergétique détaillé (consommation par machine, part de capacité, efficacité réelle).
- **Gardiens** : point faible périodique (`fmod(now, 14) >= 10`, fenêtre de 4 s), multiplicateur ×1,6 au pic et en expédition, indicateur `✦ POINT FAIBLE · ×1,6 ✦` animé sur la Mine, +1 Noyau si le gardien est brisé pendant la fenêtre ; statistique `weak_points_hit` suivie. Les gardiens existants à phases et leurs mécaniques sont conservés.
- **Expéditions de la Faille** : ouvertes par le sceau de l'Éveil de la Faille et la découverte de la Faille. 5 difficultés (Exploration, Descente profonde, Instabilité, Cataclysme, Origine) débloquées par victoires, 5 à 10 salles (extraction, événement, gardien, récompense, boss final). Chaque expédition est déterministe depuis une graine, sauvegardée en cours (`expeditions.active`), avec 3 bonus temporaires proposés aux salles de récompense (Pic ×1,6, Critique +15 %/+50 %, Gardien ×1,35, Butin ×1,3, Soin gardiens −15 %, Élan +15 % cumulable). Les récompenses (Savoir, Noyaux, cristaux, poussière, kits, minerais) sont mises à l'échelle par la doctrine du Prospecteur, la spécialisation Exploration et le mode Exploration des drones.
- **Doctrines** : Destructeur (+25 % dégâts, +5 % critique, machines −15 %), Industriel (machines +25 %, capacité +15 %, hors-ligne +15 %, dégâts −15 %), Prospecteur (rare +5 %, veines +1,5 %, cristaux et expéditions +20 %, éclats −8 %), Alchimiste (rendement d'atelier +35 %, coûts −15 %, éclats +5 %, dégâts −10 %). Cycle neutre par défaut pour préserver les formules existantes ; la doctrine s'applique immédiatement avant la première Renaissance, sinon à la Renaissance suivante ; choix dans l'onglet Étoiles et dans les modales de Renaissance, avec statistiques `doctrines_chosen`.
- **Spécialisations éternelles** : 4 branches (Origine : éclats +6 %/niveau ; Destruction : dégâts +8 %, critique +0,01 et multiplicateur +0,10/niveau ; Industrie : machines +8 %, capacité +5 %, hors-ligne +6 %/niveau ; Exploration : rare +1,5 pt, veines +0,3 pt, cristaux +6 %, expéditions +8 %/niveau), 3 niveaux maximum par branche, débloquées par la Forge primordiale niveau 1, coût initial 20 Noyaux + 200 Savoir ×1,8 par niveau, réinitialisation à 25 Noyaux.
- **Maîtrise par biome** : chaque sanctuaire accumule des points permanents (`biome_mastery` : blocs brisés + 20 × gardiens vaincus), conservés à la Renaissance. Cinq paliers par sanctuaire (seuils 25, 90, 240, 600, 1 400) donnent des récompenses en Noyaux, cristaux et Savoir et un bonus permanent de +3 % d'éclats et de Savoir dans ce sanctuaire par palier validé (+15 % maximum). La carte des sanctuaires affiche la progression, le bonus actuel, la récompense suivante et le bouton de réclamation ; le tableau de bord totalise les paliers validés sur 30.
- **Défis éternels à modificateurs** : 5 défis séparés des défis de rendement (Marée de Ruée : déclencher N Ruées, jauge +50 % et Ruée −3 s ; Chasse aux gardiens : vaincre N gardiens, PV des gardiens +30 % ; Serment de disette : gagner N éclats, capacité énergétique −20 % et éclats ×1,25 ; Descente sans filet : briser N blocs en profondeur ≥ 1, armure +10 et butin ×1,20 ; Odyssée de la Faille : terminer N expéditions, PV des salles +20 % et récompenses ×1,30). Un seul défi actif à la fois, rangs 1 à 20 (objectif ×1,8 et récompenses ×1,55 par rang), récompenses en Noyaux, Savoir et cristaux, abandon sans perte de rang, défi actif conservé à la Renaissance et effacé au chargement si l'Éveil de la Faille manque. L'état `eternal_challenges` est assaini et sauvegardé en v3. La progression hors-ligne couvre uniquement Serment de disette (via les éclats crédités par `apply_offline` et `_add_shards`) ; les autres métriques (Ruées, gardiens, blocs profonds, expéditions) ne progressent qu'en session active, ce qui est indiqué dans l'interface et le README.
- **Hors-ligne cohérent** : `_auto_break_rates` modélise les poids réels des filons (veines, rares, dorés, gardiens), l'armure par type, les dégâts de chaque source (Sentinelle, Foreuse avec armure ignorée et pénalité gardien), le surplus des coups (overkill), le partage d'un filon entre les deux sources (y compris le cas où une source le brise en un coup), les phases de gardien où les machines sont bridées, la régénération de phase finale (`R = 2 %` des PV max/s ; facteur ajouté `(f/m)·R/(m·D−R)` avec `f` la part de PV de la phase finale, `m` son multiplicateur de dégâts automatiques et `D` le DPS automatique combiné : `1 + 0,5·R/(D−R)` pour Jade, phase finale de la Faille incluse), le mélange de récompenses réellement touché par les frappes et les fractures, la jauge de Ruée (le gain de fracture remplace le gain de frappe sur un coup qui brise), le convoyeur et les modes. Les tests comparent la production active réelle (10 graines × 600 s simulées, relique du biome déjà possédée, plus la production passive continue des machines Extracteur, Drones et Raffinerie que `tick_auto` ne crédite pas en session active) à l'estimation hors-ligne dans deux configurations : Aube (blocs 110,7 / 111,7 attendus, éclats ×0,92 dont frappes ×0,89, Savoir ×0,99, Noyaux ×0,88) et Jade (blocs 413,4 / 413,0 attendus, éclats ×0,99 dont frappes ×0,98, Savoir ×1,00, Noyaux ×0,97). Les bornes resserrées sont : éclats 0,90–1,08, éclats de frappes 0,86–1,06, Savoir 0,94–1,06, Noyaux 0,85–1,15 et blocs 0,94–1,06 ; le test vérifie aussi que la régénération de Jade dépend du DPS automatique, que celle de la Faille s'ajoute à son facteur de phases et que la récompense moyenne par frappe diffère de celle par fracture.

### Écarts assumés et limites de la V3

- **Tutoriel pas-à-pas** : pas de nouvelle séquence guidée ; la carte « Comment jouer » existante est enrichie, l'indice de frappe disparaît après 3 frappes et la recommandation contextuelle du HUD/tableau de bord guide les actions suivantes.
- **Audio/feedback** : les nouveaux moments (point faible, expédition, raffinage, déblocage, montée de palier) réutilisent les sons existants (`crit`, `unlock`, `claim`, `shatter`, etc.) et les vibrations ; aucun nouveau son synthétisé dédié.
- **Hors-ligne** : la Ruée est estimée en régime moyen, sans suivre la corrélation entre les fenêtres de Ruée et les types de filons ; sur la configuration Aube, l'écart résiduel est d'environ 8 % sur les éclats totaux (11 % sur les frappes seules), tandis que Jade est à moins de 2 %. La production passive de l'Extracteur, des Drones et de la Raffinerie est incluse dans l'estimation hors-ligne mais pas encore créditée par `tick_auto` en session active ; le test l'ajoute à la référence active pour comparer à périmètre égal.
- **Gardiens en expédition** : la fenêtre dorée est annoncée dans le texte de la salle et appliquée aux dégâts, mais aucun compteur en direct n'est affiché dans la modale.
- **Sauvegardes hostiles** : `sanitize_state` utilise des conversions sûres pour les champs scalaires et les sous-dictionnaires V3 ; un JSON valide mais hostile reste nettoyé sans exception (testé).

### Équilibrage simulé

`scripts/tests/sim_balance.gd` simule désormais 4 profils (actif 3 frappes/s, hybride, occasionnel, idle) sur 1 h, 24 h et 7 jours, plus des cycles jusqu'à 3 Renaissances. Les achats (améliorations, machines, technologies, sceaux, constellations, affinage des reliques, profondeurs, biomes, Forge primordiale, puits de poussière stellaire), les chroniques/exploits, les quêtes quotidiennes, les défis de rendement et le rituel du jour sont simulés selon des règles par profil ; les absences passent par `apply_offline` (vrai calcul hors-ligne). La simulation réclame aussi les paliers de maîtrise par biome, réclame le défi éternel prêt et lance le premier défi éternel non terminé ; elle achète la constellation Boucle maîtrisée en fin de priorité mais n'active jamais la Renaissance assistée : les relances simulées restent manuelles. Le tableau de résultats ci-dessous date du dernier passage complet avant l'ajout de la maîtrise et des défis éternels ; la simulation intègre désormais leurs récompenses, bonus et métriques (`mastery_tiers`, `eternal_challenges_done`).

Dernier passage (graines fixées, 16 exécutions ; les profils 24 h/7 j font des sessions puis laissent tourner le hors-ligne) :

| Profil | 1 h : Renaiss. / biome max / techs / codex | 24 h : Renaiss. / biome max / techs / codex | 7 j : Renaiss. / biome max / techs / codex | Faille (surface) débloquée | 3 Renaissances (cycles) |
|---|---|---|---|---|---|
| Actif (3 frappes/s) | 11 / Faille / 51 / 33 sur 54 | 25 / Faille / 94 / 41 sur 54 | 41 / Faille / 94 / 38 sur 54 | 12 h 00 | 26 min (sessions de 30 min toutes les 6 h) |
| Hybride (5 min puis repos) | 0 / Ambre / 4 / 20 sur 54 | 7 / Nova / 38 / 32 sur 54 | 38 / Faille / 94 / 40 sur 54 | 32 h 00 | 12 h |
| Occasionnel (4 min, 2×/jour) | 0 / Saphir / 4 / 18 sur 54 | 2 / Nova / 21 / 32 sur 54 | 26 / Faille / 94 / 39 sur 54 | 2 j 11 h 44 | 35,8 h |
| Idle (2 min puis 2 vérifications/jour) | 0 / Jade / 1 / 11 sur 54 | 1 / Nova / 5 / 18 sur 54 | 7 / Faille / 94 / 35 sur 54 | 6 j 21 h 18 | 70,9 h |

Éternité en 7 jours : Forge primordiale niveau 29 (actif), 30 (hybride), 26 (occasionnel), 11 (idle) ; paliers de rendement réclamés 33 / 35 / 32 / 17 (le compteur affiché dans le simulateur est le nombre de paliers terminés, l'UI montre le palier suivant). La Forge et les défis s'ouvrent tous deux avec le sceau de l'Éveil de la Faille ; sur 1 h, l'actif réclame 16 paliers (palier 17 affiché) et la Forge niveau 3 (bonus ×1,24) en fin de session, avec 51 niveaux de techs contre 47 avant l'ajout. Puits de poussière stellaire en 7 jours : les profils hybride et occasionnel terminent sceaux et constellations (Boucle maîtrisée comprise) et atteignent respectivement le niveau 6 (bonus ×1,60, coût suivant 42 poussières) et le niveau 8 (bonus ×1,80, coût suivant 74 poussières) ; l'actif et l'idle ont acheté la Boucle maîtrisée mais n'ont pas encore tout terminé et le puits reste verrouillé.

Première Renaissance : actif 975 s (16 min 15) ; hybride 14 402 s (4 h, après la première pause) ; occasionnel 42 962 s (11 h 56) ; idle 85 090 s (23 h 38). À 1 h, l'actif atteint la surface de la Faille (vers 59 min) ; les profondeurs de la Faille (50 Md puis 1 T d'éclats) demandent plusieurs jours : en 7 jours, l'actif, l'hybride, l'occasionnel et l'idle ouvrent les deux profondeurs. Le coût des machines suit la frontière atteinte, les dégâts automatiques suivent la résistance de la zone et le seuil de Renaissance croît de ×1,5 par cycle, ce qui évite les boucles de Renaissance instantanées et garde un avantage réel au jeu actif sans bloquer le jeu idle. Limites connues : les technologies et les sceaux sont souvent complets en une semaine, mais la Forge primordiale et les défis de rendement donnent désormais un usage permanent aux Noyaux et au Savoir excédentaires, et le puits de poussière stellaire donne un usage permanent à la poussière stellaire une fois les sceaux et constellations terminés ; la Renaissance assistée ne modifie pas ces chiffres, car elle appelle la même fonction `prestige()` et ne peut se déclencher qu'à une cible supérieure ou égale au seuil de base ; les tests restent headless et aucun appareil Android réel n'a été testé pour cette version.

### Résultats de la simulation V3

Simulation exécutée le 18/12/2026 avec Godot 4.8 : runs déterministes 1 h / 24 h / 7 j + cycles (3 Renaissances max), et couche Monte-Carlo sur **24 graines par profil et 4 h** (`SIM_SEEDS=24 SIM_MC_HOURS=4` ; les valeurs par défaut du script restent 50 graines et 6 h, qui demandent plus de 10 minutes sur ce poste). Les profils appliquent des modes de machine, modules, raffinage, spécialisations éternelles et expéditions ; la doctrine est Destructeur (actif), Alchimiste (hybride), Prospecteur (occasionnel), Industriel (idle).

| Profil / durée | Biome max / profondeur | Techs / machines | Forge / défis / puits | Renaissances (1re en s) | Expéditions / modules | Blocage max |
| --- | --- | --- | --- | --- | --- | --- |
| Actif 1 h | 5 / 2 | 62 / 114 | 3 / 20 / 0 | 14 (712) | 1 / 6 | 25 s |
| Actif 24 h | 5 / 2 | 94 / 223 | 25 / 36 / 16 | 33 (619) | 4 / 6 | 16 s |
| Actif 7 j | 5 / 2 | 94 / 314 | 35 / 39 / 18 | 45 (731) | 38 / 6 | 500 s |
| Hybride 24 h | 5 / 2 | 94 / 109 | 23 / 28 / 9 | 15 (14 402) | 3 / 6 | 15 s |
| Hybride 7 j | 5 / 2 | 94 / 305 | 35 / 39 / 20 | 43 (14 402) | 39 / 6 | 256 s |
| Occasionnel 24 h | 4 / 2 | 94 / 83 | 0 / 0 / 0 | 5 (42 963) | 0 / 6 | 12 s |
| Occasionnel 7 j | 5 / 2 | 94 / 185 | 33 / 37 / 18 | 29 (42 963) | 12 / 6 | 10 s |
| Idle 24 h | 4 / 2 | 94 / 15 | 0 / 0 / 0 | 1 (85 090) | 0 / 4 | 8 s |
| Idle 7 j | 5 / 2 | 94 / 58 | 30 / 27 / 17 | 13 (85 090) | 7 / 6 | 7 s |

Première Renaissance : actif 619–770 s, hybride 14 401 s, occasionnel 42 962 s, idle 85 090 s ; l'actif gagne donc du temps face aux 975 s de la version précédente (doctrine Destructeur et modes offensifs), les autres profils restent stables. En 7 jours, tous les profils atteignent la Faille et la Forge primordiale ; les expéditions ajoutent 38–39 victoires (actif/hybride) et 7–12 (idle/occasionnel).

Monte-Carlo 24 graines × 4 h (percentiles p10 / p50 / p90) : biome max actif 4 / 4 / 4, hybride 2 / 2 / 3, occasionnel 2 / 2 / 2, idle 1 / 1 / 1 ; profondeur max 2 / 2 / 2 (actif) et 1 / 1 / 1 (autres) ; technologies 29 / 30 / 31 (actif), 4 / 4 / 5 (hybride), 4 / 4 / 4 (occasionnel), 1 / 1 / 2 (idle) ; collection 30 / 31 / 32 (actif), 17 / 18 / 21 (hybride), 17 / 18 / 18 (occasionnel), 9 / 12 / 12 (idle) ; première Renaissance atteinte dans 100 % des tirages actifs (p50 731 s) et 0 % des autres en 4 h. Aucun mur long : blocage max p50 6–23 s et période sans achat p50 47 s (idle), 93 s (occasionnel), 100 s (hybride), 496 s (actif). Les expéditions restent à 0 en médiane sur 4 h (déblocage de la Faille plus tardif dans la plupart des tirages), ce qui confirme qu'elles sont un contenu de milieu/long terme.

Point d'équilibrage à surveiller : une fois l'empire mature, le profil actif enchaîne 14 Renaissances en 1 h et 33 en 24 h (le seuil croît de ×1,5 mais la production suit plus vite). Ce comportement existait déjà avant V3 pour les profils avancés ; il n'a pas été modifié pour ne pas casser les tests et les attentes de la boucle actuelle, mais un durcissement du seuil au-delà de ×1,5 (ou un plafond par heure) serait la prochaine piste d'équilibrage.

## 4. Différences et choix de conception

| Sujet | PickCrafter (observé) | Block Miner |
|---|---|---|
| Moteur | Unity IL2CPP | Godot 4.8 (GDScript, rendu GL Compatibility) |
| Identité | PickCrafter, `com.fiveamp.pickcrafterapp` | Block Miner, `craftminer.apk` |
| Contenus | Assets et textes PickCrafter | 100 % originaux : 6 biomes, 18 profondeurs, 54 minerais, 6 machines, 20 technologies, 6 sceaux, 9 événements, visuels vectoriels et procéduraux |
| Monétisation | Modules IAP, publicités, PlayFab détectés | Aucune publicité, aucun achat, aucun réseau ; permission Internet désactivée |
| Sauvegarde | Non auditée en détail | JSON atomique (`.tmp` → renommage) + `.bak`, sauvegarde à la pause et toutes les 5 s, format v3 avec migration testée depuis v1 et v2 au chargement |
| Hors-ligne | Non audité en détail | Calcul explicite par `apply_offline`, plafond 12 h (+1 h/niveau d'Autonomie complète), actif avec Sentinelle ou machine de production, crédite éclats, Savoir et Noyaux, aperçu au retour |
| Reliques en double | Non audité en détail | Converties en cristaux, jamais perdues (6 reliques) |
| Renaissance | Non auditée en détail | Seuil croissant (×1,5 par Renaissance), récompense affichée avant confirmation, conservation détaillée de l'empire, des techs, du codex, des sceaux, de la Forge primordiale, des paliers de rendement, du puits de poussière stellaire et de la Renaissance assistée (seuil 100–500 % par pas de 25 %, confirmation par défaut ou relance automatique au seuil choisi) |
| Quêtes quotidiennes | Non auditées en détail | Tirage déterministe par date, 3 quêtes, récompenses visibles, rituel à série adoucie, chroniques permanentes |
| Fin de partie | Non auditée en détail | Forge primordiale (puits Noyaux + Savoir, coûts croissants plafonnés, bonus permanent), défis de rendement répétables (Moisson de l'ère / Cadence hors-ligne) ouverts par le sceau de l'Éveil de la Faille, puits de poussière stellaire répétable (ouvert quand constellations et sceaux sont complets, coût croissant, +10 % de poussière à la Renaissance par niveau) et Renaissance assistée (débloquée par Boucle maîtrisée, cible ≥ seuil de base, même récompense qu'une Renaissance manuelle) ; champs absents des anciennes sauvegardes initialisés à zéro |
| Interface | Non auditée en détail | Français, portrait 1080 × 1920, navigation à 6 onglets (Mine, Forge, Empire, Reliques, Étoiles, Défis), sous-onglets, focus clavier, bouton retour Android |

### Points de robustesse intégrés

- **Sauvegarde atomique** : écriture dans un fichier temporaire puis renommage ; l'ancienne sauvegarde est conservée en `.bak` et restaurée si le fichier principal est illisible. Le `.bak` n'est remplacé que si l'ancienne sauvegarde principale est un JSON valide, pour ne jamais écraser un secours sain avec un fichier corrompu.
- **Migration v1/v2 → v3** : `sanitize_state()` accepte les sauvegardes v1 et v2 et les complète sans perte (monnaies, améliorations, machines, technologies, sceaux, reliques, Codex, statistiques, sanctuaires et profondeurs). Les champs V3 (doctrine, prochaine doctrine, stock miné, total extrait, kits, modes, modules, spécialisations, expédition en cours, maîtrise par biome, défis éternels, statistiques V3) sont initialisés par défaut ; les identifiants inconnus, valeurs négatives, chaînes invalides, nombres non finis, maîtrise et défis éternels corrompus et expéditions corrompues sont nettoyés sans exception. `SAVE_VERSION` vaut 3.
- **Horodatage réparé** : un `last_seen` absent ou invalide est fixé à l'heure courante avant le calcul hors-ligne, ce qui évite d'offrir 12 h de butin par erreur.
- **Horloge** : les dates de quêtes et de rituel sont recalculées avec le fuseau local ; un changement de jour est détecté pendant la session.
- **Hors-ligne** : minimum une minute, plafond 12 h (+1 h/niveau d'Autonomie complète), calcul sans boucle par seconde, appliqué seulement si l'automatisation est active ; retour enrichi (éclats, Savoir, Noyaux, taux, plafond).
- **Entrées** : le toucher est traité sans émulation souris ; les clics sur les boutons ne déclenchent pas de frappe ; Espace/Entrée frappent au clavier ; Échap et le bouton retour Android ferment les modales puis reviennent à la Mine.
- **Performance** : le HUD n'est mis à jour que lorsque les valeurs changent ; les panneaux ne sont reconstruits qu'après une action ; la simulation automatique regroupe les frappes par pas de temps borné (jamais de boucle par image pour le hors-ligne).

## 5. Vérifications effectuées

- `scripts/tests/test_logic.gd` : **619 réussis, 0 échoué** (règles, assainissement, sauvegarde atomique, rotation et restauration du `.bak`, `last_seen` et hors-ligne enrichi, cohérence active/hors-ligne (armure par type, overkill, régénération de Jade, mélange de récompenses, 10 graines), quêtes, Renaissance enrichie, Renaissance assistée, profondeurs, codex, gardiens à phases, empire, techs, sceaux, Forge primordiale et défis de rendement, puits de poussière stellaire, événements, chroniques, migration v1/v2 → v3, identités des sanctuaires, stock et recettes d'atelier, modes et modules de machines, points faibles, doctrines, spécialisations éternelles, expéditions déterministes et sauvegardées, maîtrise par biome (paliers, récompenses, bonus, conservation à la Renaissance, assainissement), défis éternels à modificateurs (5 défis, modificateurs, progression, rangs, récompenses, abandon, assainissement), aperçu des récompenses, sauvegarde hostile, recommandation contextuelle, aller-retour JSON).
- `scripts/tests/test_ui.gd` (scène `scenes/test_ui.tscn`) : **305 réussis, 0 échoué** (6 onglets, sous-onglets Empire Installations / Technologies / Atelier / Éternité, Reliques, techs, codex, sceaux, doctrines, atelier (3 recettes, stock, kits), modes et module de machine, spécialisations éternelles, expéditions (verrouillées, modale, partie complète, abandon), maîtrise par biome dans la carte des sanctuaires, défis éternels à modificateurs dans les Défis (verrou, lancement, progression, réclamation, abandon), passif de biome, point faible, recommandation contextuelle du HUD, chroniques, défis de rendement, Forge et puits stellaire, Renaissance assistée, profondeurs, hors-ligne enrichi, modales, accessibilité, audio, toucher simulé, défilement, toasts).
- `scripts/tests/test_startup.tscn` : **5 réussis, 0 échoué** (démarrage réel avec musique coupée puis réactivée, effets courts prêts, synthèse en arrière-plan, lecture).
- Contrôle visuel mobile portrait : **41 captures** 1080×1920 générées par `scenes/capture.tscn` (dont 10 captures V3, avec maîtrise par biome et défis éternels), avec zones sûres simulées (encoche 84 px, barre de gestes 48 px).
- `scripts/tests/sim_balance.gd` : simulation multi-profils enrichie V3 (actif, hybride, occasionnel, idle × 1 h, 24 h, 7 jours + cycles de Renaissance, avec modes, modules, atelier, spécialisations, doctrines, expéditions, maîtrise par biome et défis éternels) et couche Monte-Carlo reproductible (graines par profil, percentiles, détection des murs et des périodes sans achat, sortie JSON).
- Export Android : la refonte n'a pas été réexportée dans `build/craftminer.apk` ni `build/craftminer-release.aab` ; les commandes d'export du README restent valables. L'APK et l'AAB précédents (Godot 4.8) avaient été contrôlés par `aapt`, `apksigner`, `jarsigner`, `keytool` et `bundletool` (voir README).
- Aucun test sur un appareil physique ni sur la Play Console n'a été effectué pour cette refonte.
