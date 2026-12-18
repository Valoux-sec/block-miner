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

Le remake **Block Miner** reprend les grandes idées du genre (minage au toucher, progression par paliers, automatisation, reliques, Renaissance, défis quotidiens) avec un univers, des noms, des visuels et des règles propres :

- **Minage** : frapper un cristal, gagner des éclats à chaque coup et à chaque filon brisé.
- **Combo** : enchaîner les coups dans une fenêtre de temps pour augmenter le multiplicateur.
- **Ruée d'Aurore** : jauge remplie par les coups et les filons ; une fois pleine, multiplicateur ×3 pendant 8 s.
- **Gardiens** : tous les 10 filons, un gardien à PV ×8 et butin ×10 ; le premier gardien de chaque sanctuaire offre sa relique.
- **Forge** : 4 améliorations (dégâts, combo, Sentinelle, chance/butin).
- **Sentinelle** : frappes automatiques et butin hors-ligne plafonné à 8 h.
- **Reliques** : 5 reliques, affinage au niveau 5 avec des cristaux ; les doublons donnent des cristaux au lieu d'être perdus.
- **Renaissance** : accessible à 15 M d'éclats gagnés dans l'ère ; convertit la progression en poussière stellaire, dépensée dans 6 constellations permanentes.
- **Défis** : rituel du jour à série sur 7 jours, 3 quêtes quotidiennes déterministes, 10 exploits.

### Équilibrage simulé

D'après `scripts/tests/sim_balance.gd` (simulation de 70 min, 3 frappes/s, achats automatiques, première Renaissance déclenchée dès qu'elle est possible, constellations achetées avec la poussière obtenue) :

| Étape | Temps simulé |
|---|---|
| Déblocage Canopée de Jade (5 000 éclats) | 1 min 16 |
| Déblocage Abîme Saphir (120 000 éclats) | 4 min 44 |
| Déblocage Forge d'Ambre (1 500 000 éclats) | 21 min 10 |
| Première Renaissance (15 000 000 éclats) | 22 min 55 |
| Déblocage Cœur de Nova (40 000 000 éclats) | 62 min 04 au total, soit 39 min 09 après la première Renaissance |

## 4. Différences et choix de conception

| Sujet | PickCrafter (observé) | Block Miner |
|---|---|---|
| Moteur | Unity IL2CPP | Godot 4.7.2 (GDScript, rendu GL Compatibility) |
| Identité | PickCrafter, `com.fiveamp.pickcrafterapp` | Block Miner, `com.auraforge.blockminer` |
| Contenus | Assets et textes PickCrafter | 100 % originaux, visuels vectoriels et procéduraux |
| Monétisation | Modules IAP, publicités, PlayFab détectés | Aucune publicité, aucun achat, aucun réseau ; permission Internet désactivée |
| Sauvegarde | Non auditée en détail | JSON atomique (`.tmp` → renommage) + `.bak`, sauvegarde à la pause et toutes les 5 s |
| Hors-ligne | Non audité en détail | Calcul explicite, plafond 8 h, aperçu au retour, aucun gain silencieux |
| Reliques en double | Non audité en détail | Converties en cristaux, jamais perdues |
| Renaissance | Non auditée en détail | Seuil et récompense affichés avant confirmation, conservation détaillée |
| Quêtes quotidiennes | Non auditées en détail | Tirage déterministe par date, 3 quêtes, récompenses visibles |
| Interface | Non auditée en détail | Français, portrait 1080 × 1920, navigation à 5 onglets, focus clavier, bouton retour Android |

### Points de robustesse intégrés

- **Sauvegarde atomique** : écriture dans un fichier temporaire puis renommage ; l'ancienne sauvegarde est conservée en `.bak` et restaurée si le fichier principal est illisible. Le `.bak` n'est remplacé que si l'ancienne sauvegarde principale est un JSON valide, pour ne jamais écraser un secours sain avec un fichier corrompu.
- **Horodatage réparé** : un `last_seen` absent ou invalide est fixé à l'heure courante avant le calcul hors-ligne, ce qui évite d'offrir 8 h de butin par erreur.
- **Assainissement de l'état** : `sanitize_state()` répare les champs manquants ou invalides au chargement.
- **Horloge** : les dates de quêtes et de rituel sont recalculées avec le fuseau local ; un changement de jour est détecté pendant la session.
- **Hors-ligne** : les gains ne sont appliqués que si la Sentinelle est débloquée, avec un minimum d'une minute et un plafond de 8 h.
- **Entrées** : le toucher est traité sans émulation souris ; les clics sur les boutons ne déclenchent pas de frappe ; Espace/Entrée frappent au clavier ; Échap et le bouton retour Android ferment les modales puis reviennent à la Mine.
- **Performance** : le HUD n'est mis à jour que lorsque les valeurs changent ; les panneaux ne sont reconstruits qu'après une action.

## 5. Vérifications effectuées

- `scripts/tests/test_logic.gd` : **231 réussis, 0 échoué** (règles, assainissement, sauvegarde atomique, rotation et restauration du `.bak`, `last_seen` et hors-ligne, quêtes, Renaissance).
- `scripts/tests/test_ui.gd` (scène `scenes/test_ui.tscn`) : **35 réussis, 0 échoué** (chargement de la scène, note de restauration, 5 onglets, achats, reliques, constellations, quêtes, rituel, exploits, modales, Renaissance, réinitialisation, toucher simulé).
- `scripts/tests/sim_balance.gd` : simulation d'équilibrage de 70 min avec première Renaissance et déblocage de Nova, conforme au tableau ci-dessus.
- Captures réelles des écrans (Mine, Forge, Reliques, Étoiles, Défis, modales, gardien, Ruée) inspectées visuellement.
- Export Android : `build/block-miner.apk` (29,3 Mo), `aapt dump badging` conforme (`com.auraforge.blockminer`, version 1.0.0, minSdk 24, targetSdk 36, arm64-v8a), signature debug vérifiée par `apksigner` (v2/v3).
- L'APK n'a pas été testé sur un appareil physique.
