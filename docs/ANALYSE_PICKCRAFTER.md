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
- **Défis et chroniques** : rituel du jour à série douce (une absence ne fait pas tout perdre), 3 quêtes quotidiennes déterministes, défis de rendement répétables (Éternité), 20 exploits, 11 chroniques de l'empire et statistiques de progression.

### Équilibrage simulé

`scripts/tests/sim_balance.gd` simule désormais 4 profils (actif 3 frappes/s, hybride, occasionnel, idle) sur 1 h, 24 h et 7 jours, plus des cycles jusqu'à 3 Renaissances. Les achats (améliorations, machines, technologies, sceaux, constellations, affinage des reliques, profondeurs, biomes, Forge primordiale, puits de poussière stellaire), les chroniques/exploits, les quêtes quotidiennes, les défis de rendement et le rituel du jour sont simulés selon des règles par profil ; les absences passent par `apply_offline` (vrai calcul hors-ligne). La simulation achète la constellation Boucle maîtrisée en fin de priorité mais n'active jamais la Renaissance assistée : les relances simulées restent manuelles.

Dernier passage (graines fixées, 16 exécutions ; les profils 24 h/7 j font des sessions puis laissent tourner le hors-ligne) :

| Profil | 1 h : Renaiss. / biome max / techs / codex | 24 h : Renaiss. / biome max / techs / codex | 7 j : Renaiss. / biome max / techs / codex | Faille (surface) débloquée | 3 Renaissances (cycles) |
|---|---|---|---|---|---|
| Actif (3 frappes/s) | 11 / Faille / 51 / 33 sur 54 | 25 / Faille / 94 / 41 sur 54 | 41 / Faille / 94 / 38 sur 54 | 12 h 00 | 26 min (sessions de 30 min toutes les 6 h) |
| Hybride (5 min puis repos) | 0 / Ambre / 4 / 20 sur 54 | 7 / Nova / 38 / 32 sur 54 | 38 / Faille / 94 / 40 sur 54 | 32 h 00 | 12 h |
| Occasionnel (4 min, 2×/jour) | 0 / Saphir / 4 / 18 sur 54 | 2 / Nova / 21 / 32 sur 54 | 26 / Faille / 94 / 39 sur 54 | 2 j 11 h 44 | 35,8 h |
| Idle (2 min puis 2 vérifications/jour) | 0 / Jade / 1 / 11 sur 54 | 1 / Nova / 5 / 18 sur 54 | 7 / Faille / 94 / 35 sur 54 | 6 j 21 h 18 | 70,9 h |

Éternité en 7 jours : Forge primordiale niveau 29 (actif), 30 (hybride), 26 (occasionnel), 11 (idle) ; paliers de rendement réclamés 33 / 35 / 32 / 17 (le compteur affiché dans le simulateur est le nombre de paliers terminés, l'UI montre le palier suivant). La Forge et les défis s'ouvrent tous deux avec le sceau de l'Éveil de la Faille ; sur 1 h, l'actif réclame 16 paliers (palier 17 affiché) et la Forge niveau 3 (bonus ×1,24) en fin de session, avec 51 niveaux de techs contre 47 avant l'ajout. Puits de poussière stellaire en 7 jours : les profils hybride et occasionnel terminent sceaux et constellations (Boucle maîtrisée comprise) et atteignent respectivement le niveau 6 (bonus ×1,60, coût suivant 42 poussières) et le niveau 8 (bonus ×1,80, coût suivant 74 poussières) ; l'actif et l'idle ont acheté la Boucle maîtrisée mais n'ont pas encore tout terminé et le puits reste verrouillé.

Première Renaissance : actif 975 s (16 min 15) ; hybride 14 402 s (4 h, après la première pause) ; occasionnel 42 962 s (11 h 56) ; idle 85 090 s (23 h 38). À 1 h, l'actif atteint la surface de la Faille (vers 59 min) ; les profondeurs de la Faille (50 Md puis 1 T d'éclats) demandent plusieurs jours : en 7 jours, l'actif, l'hybride, l'occasionnel et l'idle ouvrent les deux profondeurs. Le coût des machines suit la frontière atteinte, les dégâts automatiques suivent la résistance de la zone et le seuil de Renaissance croît de ×1,5 par cycle, ce qui évite les boucles de Renaissance instantanées et garde un avantage réel au jeu actif sans bloquer le jeu idle. Limites connues : les technologies et les sceaux sont souvent complets en une semaine, mais la Forge primordiale et les défis de rendement donnent désormais un usage permanent aux Noyaux et au Savoir excédentaires, et le puits de poussière stellaire donne un usage permanent à la poussière stellaire une fois les sceaux et constellations terminés ; la Renaissance assistée ne modifie pas ces chiffres, car elle appelle la même fonction `prestige()` et ne peut se déclencher qu'à une cible supérieure ou égale au seuil de base ; les tests restent headless et aucun appareil Android réel n'a été testé pour cette version.

## 4. Différences et choix de conception

| Sujet | PickCrafter (observé) | Block Miner |
|---|---|---|
| Moteur | Unity IL2CPP | Godot 4.8 (GDScript, rendu GL Compatibility) |
| Identité | PickCrafter, `com.fiveamp.pickcrafterapp` | Block Miner, `craftminer.apk` |
| Contenus | Assets et textes PickCrafter | 100 % originaux : 6 biomes, 18 profondeurs, 54 minerais, 6 machines, 20 technologies, 6 sceaux, 9 événements, visuels vectoriels et procéduraux |
| Monétisation | Modules IAP, publicités, PlayFab détectés | Aucune publicité, aucun achat, aucun réseau ; permission Internet désactivée |
| Sauvegarde | Non auditée en détail | JSON atomique (`.tmp` → renommage) + `.bak`, sauvegarde à la pause et toutes les 5 s, format v2 migré depuis v1 au chargement |
| Hors-ligne | Non audité en détail | Calcul explicite par `apply_offline`, plafond 12 h (+1 h/niveau d'Autonomie complète), actif avec Sentinelle ou machine de production, crédite éclats, Savoir et Noyaux, aperçu au retour |
| Reliques en double | Non audité en détail | Converties en cristaux, jamais perdues (6 reliques) |
| Renaissance | Non auditée en détail | Seuil croissant (×1,5 par Renaissance), récompense affichée avant confirmation, conservation détaillée de l'empire, des techs, du codex, des sceaux, de la Forge primordiale, des paliers de rendement, du puits de poussière stellaire et de la Renaissance assistée (seuil 100–500 % par pas de 25 %, confirmation par défaut ou relance automatique au seuil choisi) |
| Quêtes quotidiennes | Non auditées en détail | Tirage déterministe par date, 3 quêtes, récompenses visibles, rituel à série adoucie, chroniques permanentes |
| Fin de partie | Non auditée en détail | Forge primordiale (puits Noyaux + Savoir, coûts croissants plafonnés, bonus permanent), défis de rendement répétables (Moisson de l'ère / Cadence hors-ligne) ouverts par le sceau de l'Éveil de la Faille, puits de poussière stellaire répétable (ouvert quand constellations et sceaux sont complets, coût croissant, +10 % de poussière à la Renaissance par niveau) et Renaissance assistée (débloquée par Boucle maîtrisée, cible ≥ seuil de base, même récompense qu'une Renaissance manuelle) ; champs absents des anciennes sauvegardes initialisés à zéro |
| Interface | Non auditée en détail | Français, portrait 1080 × 1920, navigation à 6 onglets (Mine, Forge, Empire, Reliques, Étoiles, Défis), sous-onglets, focus clavier, bouton retour Android |

### Points de robustesse intégrés

- **Sauvegarde atomique** : écriture dans un fichier temporaire puis renommage ; l'ancienne sauvegarde est conservée en `.bak` et restaurée si le fichier principal est illisible. Le `.bak` n'est remplacé que si l'ancienne sauvegarde principale est un JSON valide, pour ne jamais écraser un secours sain avec un fichier corrompu.
- **Migration v1 → v2** : `sanitize_state()` complète les anciennes sauvegardes (profondeurs, empire, techs, sceaux, codex, événements, Éternité, puits de poussière stellaire, Renaissance assistée) avec des valeurs par défaut sans toucher aux acquis ; les champs invalides sont réparés et bornés, et l'option Renaissance assistée est désactivée si sa constellation manque ou si le seuil sort des bornes 100–500 %. Une sauvegarde d'avant la Renaissance assistée qui avait terminé les 6 constellations historiques et les sceaux (ou déjà ouvert le puits) reçoit automatiquement Boucle maîtrisée au niveau 1 pour garder le puits ouvert et son bonus.
- **Horodatage réparé** : un `last_seen` absent ou invalide est fixé à l'heure courante avant le calcul hors-ligne, ce qui évite d'offrir 12 h de butin par erreur.
- **Horloge** : les dates de quêtes et de rituel sont recalculées avec le fuseau local ; un changement de jour est détecté pendant la session.
- **Hors-ligne** : minimum une minute, plafond 12 h (+1 h/niveau d'Autonomie complète), calcul sans boucle par seconde, appliqué seulement si l'automatisation est active ; retour enrichi (éclats, Savoir, Noyaux, taux, plafond).
- **Entrées** : le toucher est traité sans émulation souris ; les clics sur les boutons ne déclenchent pas de frappe ; Espace/Entrée frappent au clavier ; Échap et le bouton retour Android ferment les modales puis reviennent à la Mine.
- **Performance** : le HUD n'est mis à jour que lorsque les valeurs changent ; les panneaux ne sont reconstruits qu'après une action ; la simulation automatique regroupe les frappes par pas de temps borné (jamais de boucle par image pour le hors-ligne).

## 5. Vérifications effectuées

- `scripts/tests/test_logic.gd` : **462 réussis, 0 échoué** (règles, assainissement, sauvegarde atomique, rotation et restauration du `.bak`, `last_seen` et hors-ligne enrichi, quêtes, Renaissance enrichie, Renaissance assistée (déblocage, seuil, bornes, confirmation, relance automatique, équilibrage, migration des sauvegardes de fin de partie), profondeurs, codex, gardiens à phases, empire, techs, sceaux, Forge primordiale et défis de rendement, puits de poussière stellaire, événements, chroniques, migration v1 → v2, aller-retour JSON).
- `scripts/tests/test_ui.gd` (scène `scenes/test_ui.tscn`) : **255 vérifications** (6 onglets, sous-onglets Empire (Installations, Technologies, Éternité) et Reliques, techs, codex, sceaux, chroniques, défis de rendement, Forge verrouillée/achetable/max, puits stellaire verrouillé/achetable/max, Renaissance assistée verrouillée/débloquée/seuil réglable/focus conservé/confirmation/relance automatique hors modale, défis verrouillés/max, profondeurs, hors-ligne enrichi, modales, accessibilité, audio, toucher simulé, défilement remis en haut au changement d'onglet/sous-onglet, position, bandeau et disparition des toasts).
- Contrôle visuel mobile portrait : captures 1080×1920 générées par `scenes/capture.tscn` (sélection dans `docs/captures/`), avec zones sûres simulées (encoche 84 px, barre de gestes 48 px).
- `scripts/tests/sim_balance.gd` : simulation multi-profils (actif, hybride, occasionnel, idle × 1 h, 24 h, 7 jours + cycles de Renaissance).
- Export Android : la refonte n'a pas été réexportée dans `build/craftminer.apk` ni `build/craftminer-release.aab` ; les commandes d'export du README restent valables. L'APK et l'AAB précédents (Godot 4.8) avaient été contrôlés par `aapt`, `apksigner`, `jarsigner`, `keytool` et `bundletool` (voir README).
- Aucun test sur un appareil physique ni sur la Play Console n'a été effectué pour cette refonte.
