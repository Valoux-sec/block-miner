# Test TalkBack sur téléphone Android réel — Block Miner

Ce document prépare le test de TalkBack sur un téléphone Android réel : onglets, boutons icône, modales et ordre du focus.
Il indique aussi ce qui a déjà été vérifié sur le poste de développement et ce qui reste à faire sur l'appareil.

## 1. Prérequis moteur : Godot 4.8 et pont d'accessibilité Android

Le support des lecteurs d'écran Android (AccessKit) a été fusionné dans Godot master le 26/09/2026 (PR #117785)
et publié dans **Godot 4.8 stable (10/12/2026)**. Godot 4.7.2 n'a pas de code d'accessibilité côté Android :
`display_server_android.cpp` (4.7.2) n'en contient pas, et `libgodot_android.so` d'un APK 4.7.2 ne contient aucun
symbole du pont (`onAccessibilityHoverEvent` : 0, `AccessibilityServerAccessKit` : 0, mesuré sur l'ancien APK 4.7.2).
Le comportement exact de TalkBack avec cet ancien APK n'a pas été mesuré sur appareil.

**Le projet est passé à Godot 4.8** (`config/features` = `4.8` dans `project.godot`) et **l'APK livré
`build/craftminer.apk` est exporté avec Godot 4.8 stable**. Son `libgodot_android.so` contient bien le pont :
`onAccessibilityHoverEvent` : 1, `AccessibilityServerAccessKit` : 3, `accessibility_screen_reader_active` : 1.
Contrôle rapide sur l'APK livré :

```bash
unzip -p build/craftminer.apk lib/arm64-v8a/libgodot_android.so | grep -ac onAccessibilityHoverEvent   # → 1
```

L'APK est donc prêt pour le test TalkBack sur téléphone. Pour le reconstruire (Godot 4.8 et modèles d'export 4.8 installés) :

```bash
godot --headless --path . --export-debug "Android" build/craftminer.apk
```

Réglage d'accessibilité : `accessibility/general/accessibility_support` reste sur sa valeur par défaut **Auto**
(Godot met à jour l'arbre d'accessibilité quand TalkBack est actif). Pour inspecter l'arbre sur ordinateur sans
lecteur d'écran (outils UIA, inspecteurs), forcer temporairement `accessibility/general/accessibility_support=1`
(Always Active), par exemple avec un fichier `override.cfg` temporaire à supprimer ensuite.

> État du poste : Godot 4.8 est installé ; aucun téléphone Android n'est branché (`adb devices` vide).
> Le test sur appareil réel n'a donc pas pu être exécuté ici. L'arbre d'accessibilité a été vérifié sous Windows
> avec Godot 4.8 (même bibliothèque AccessKit que TalkBack, voir § 9). La procédure ci-dessous est prête à être suivie.

## 2. Préparer le téléphone et l'APK

- Téléphone Android 8.0+ (minSdk 24), TalkBack disponible dans Paramètres → Accessibilité (sur certains constructeurs :
  « Assistant d'accessibilité » → TalkBack).
- Activer les options de développeur et le débogage USB, brancher le téléphone, autoriser le débogage sur l'appareil.
- Depuis la racine du projet :

```bash
# 1. Vérifier la connexion (l'appareil doit apparaître avec l'état « device »)
adb devices -l

# 2. Installer l'APK livré (exporté avec Godot 4.8, voir § 1)
adb install -r build/craftminer.apk

# 3. Repartir d'une sauvegarde propre (facultatif)
adb shell pm clear craftminer.apk

# 4. Lancer Block Miner
adb shell monkey -p craftminer.apk -c android.intent.category.LAUNCHER 1
```

Activer TalkBack :

- **Manuel (recommandé)** : Paramètres → Accessibilité → TalkBack → Activé. Le raccourci « Volume + et − maintenus »
  peut aussi être proposé par Android.
- **Par adb (facultatif, selon l'appareil)** :

```bash
adb shell settings put secure enabled_accessibility_services com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService
adb shell settings put secure accessibility_enabled 1
# Désactiver ensuite :
adb shell settings put secure accessibility_enabled 0
adb shell settings put secure enabled_accessibility_services ""
```

Pendant le test, collecter les journaux et des captures :

```bash
adb logcat -c
adb logcat -s godot:V GodotEngine:V TalkBack:V AccessibilityManager:V > talkback_logcat.txt
adb exec-out screencap -p > talkshot.png
```

## 3. Comportement attendu (après les corrections de cette session)

- **Parcours TalkBack** : balayer à droite = élément suivant, à gauche = précédent, double-tap = activer.
- **Ordre de lecture de l'arbre** (identique à l'ordre visuel, de haut en bas) :
  1. HUD : titre « Block Miner », bouton « Réglages », ÉCLATS/valeur, CRISTAUX/valeur, POUSSIÈRE/valeur,
     bouton « Sanctuaire, <nom du sanctuaire> », bouton « Rituel du jour » ;
  2. contenu de l'onglet actif (Forge, Empire, Reliques, Étoiles ou Défis) — rien sur Mine (le cristal est dessiné, voir § 10) ;
  3. barre d'onglets : Mine, Forge, Empire, Reliques, Étoiles, Défis ;
  4. toasts (messages passagers).
- **Groupes techniques masqués** : les autoloads `Game` et `Sfx` (et ses lecteurs audio) n'apparaissent plus dans l'arbre.
- **Modales** : quand une modale est ouverte, le HUD, les panneaux et la barre d'onglets sont retirés de l'arbre
  d'accessibilité (pas seulement du focus clavier). TalkBack ne parcourt que le contenu de la modale.
- **Onglet actif** : annoncé par la description « Onglet actif » (ou « Onglet actif, action disponible » s'il porte une pastille).
  Les onglets avec une action possible annoncent « Action disponible » (dont l'onglet Empire quand une machine ou une technologie est achetable). Le bouton Sanctuaire annonce « Nouveau sanctuaire abordable » ;
  le bouton Rituel du jour annonce « Récompense prête » ou « Revenez demain ».
- **Boutons récurrents nommés par leur contexte** : « Pic d'Aurore: Améliorer », « Plume de Phénix: Affiner »,
  « Clarté: Éveiller », « <titre de la quête>: Réclamer », « Rituel du jour: Réclamer », « Canopée de Jade: Débloquer »,
  « Forge d'Ambre: Voyager », « Contrat <nom du contrat> : Réclamer / En cours / Maîtrisé », « Définir <nom du contrat> comme contrat principal », « Contrat principal : <nom> » (désactivé), etc. ; les interrupteurs des options s'annoncent « Effets sonores: Activé »,
  « Musique: Activé », « Vibrations: Activé » (puis « Désactivé »). Le libellé et la description de chaque option restent
  des textes séparés, lus juste avant le bouton (pas de description dupliquée sur le bouton).

## 4. Fiche de test — Onglets

| ID | Action | Attendu | OK/KO |
|----|--------|---------|-------|
| T1 | Lancer l'app, sauvegarde neuve, balayer vers la droite depuis le début | « Block Miner » (texte), « Réglages, bouton », « ÉCLATS », valeur, « CRISTAUX », valeur, « POUSSIÈRE », valeur, « Sanctuaire, Sanctuaire de l'Aube, bouton », « Rituel du jour, bouton » puis les 6 onglets dans l'ordre Mine, Forge, Empire, Reliques, Étoiles, Défis | |
| T2 | Double-taper sur l'onglet « Forge » | L'onglet devient actif (annonce « Onglet actif » au prochain passage) ; le contenu Forge est lu **après** le HUD et **avant** la barre d'onglets (« FORGE CÉLESTE », stats, palier d'Aurore, améliorations, « Pic d'Aurore: Améliorer, bouton », etc.) | |
| T3 | Double-taper sur « Empire », « Reliques », « Étoiles », « Défis » | Même comportement : chaque contenu est lu entre le HUD et la barre d'onglets, sans reste de l'onglet précédent ; Empire expose les sous-onglets « Installations » et « Technologies », Reliques « Reliques » et « Codex » | |
| T4 | Rendre une action possible (ex. 25 éclats pour la Forge) puis balayer sur la barre d'onglets | L'onglet concerné annonce « Action disponible » (Empire quand une installation ou une technologie est achetable) ; quand un sanctuaire est achetable, le bouton HUD annonce « Nouveau sanctuaire abordable » ; si le rituel est prêt, le bouton Rituel annonce « Récompense prête » | |
| T5 | Double-taper sur « Mine » | Retour à la Mine ; l'onglet Mine annonce « Onglet actif » | |

## 5. Fiche de test — Boutons icône

| ID | Action | Attendu | OK/KO |
|----|--------|---------|-------|
| I1 | Balayer jusqu'à l'engrenage en haut à droite, double-taper | « Réglages, bouton » (aide : « Ouvrir les options ») ; la modale Options s'ouvre | |
| I2 | Dans une modale, balayer jusqu'à la croix en haut à droite | « Fermer, bouton » (aide : « Fermer la fenêtre ») ; c'est le premier bouton de la modale et le focus clavier s'y trouve à l'ouverture (le focus TalkBack à l'ouverture est à confirmer sur l'appareil) ; double-tap = fermeture | |
| I3 | Double-taper sur « Sanctuaire, Sanctuaire de l'Aube » dans le HUD | Ouvre la modale Sanctuaires | |
| I4 | Double-taper sur « Rituel du jour » dans le HUD | Ouvre l'onglet Défis | |
| I5 | Tester les icônes des onglets et des pastilles | Chaque onglet est nommé (Mine, Forge, Empire, Reliques, Étoiles, Défis) et sa pastille est signalée par « Action disponible » ; aucune icône n'est annoncée comme un élément sans nom | |

## 6. Fiche de test — Modales

| ID | Action | Attendu | OK/KO |
|----|--------|---------|-------|
| M1 | Ouvrir Options (bouton « Réglages ») puis balayer | Seul le contenu de la modale est parcouru : « RÉGLAGES », « Options », « Fermer », « Effets sonores », sa description, « Effets sonores: Activé, bouton », « Musique »…, « Vibrations »…, « Guide de démarrage » (statut et 5 étapes avec Validée / En cours / À venir), « Reprendre le guide, bouton » si le guide a été passé, « Réinitialiser la partie, bouton », pied de page. Aucun élément du HUD ni des onglets. Le focus clavier démarre sur « Fermer » (le focus TalkBack à l'ouverture est à confirmer sur l'appareil) | |
| M2 | Double-taper sur « Effets sonores: Activé » | Devient « Effets sonores: Désactivé » ; le son se coupe ; le focus reste sur ce bouton (même après reconstruction de la modale) | |
| M3 | Double-taper sur « Réinitialiser la partie » | Ouvre la confirmation : seuls « RÉINITIALISATION », « Tout effacer ? », « Fermer », le texte d'avertissement, « Annuler » et « Tout effacer » sont parcourus | |
| M4 | Taper sur « Annuler » ou « Fermer » de la confirmation | Ferme la modale ; le HUD, les panneaux et les onglets redeviennent parcourables ; le focus revient sur l'onglet actif | |
| M5 | Ouvrir Sanctuaires (bouton HUD « Sanctuaire… ») puis balayer et faire défiler la liste | Seul le contenu de la modale est parcouru : « CARTE CÉLESTE », « Sanctuaires & Profondeurs », « Fermer », texte d'intro, cartes des sanctuaires (titre, pastille Verrouillé/Débloqué/Actuel, description, stats), lignes de profondeurs avec leurs boutons « Profondeur <nom>: Débloquer » / « Voyager » et la mention « Sceau requis » pour la Faille, puis les boutons de sanctuaire nommés : « Sanctuaire de l'Aube: Ici » (désactivé), « Canopée de Jade: Débloquer », etc. | |
| M6 | Onglet Étoiles → « Renaître » | Seuls « BOUCLE ÉTERNELLE », « Renaître ? », « Fermer », « Récompense », « Poussière stellaire +N », les deux textes « Tu conserves / Tu perds », « Annuler » et « Renaître » sont parcourus | |
| M7 | Relancer l'app après une absence (butin hors-ligne) | Seuls « BUTIN HORS-LIGNE », le titre, « Fermer », « Éclats récoltés », le montant, « Savoir +N », « Noyaux +N », « Limite : 12 h » (ou plus avec Autonomie complète), le détail « Détail des éclats : Extracteur +N • Frappes auto +N », les lignes Savoir (Drones / Fractures) et Noyaux (Raffinerie / Fractures), la note sur les ressources non créditées hors-ligne, les textes et « Récupérer » sont parcourus ; le bouton reste sans action tant que la modale n'est pas fermée | |
| M8 | Fermer chaque modale par la croix | Retour au jeu ; plus aucun élément de la modale ; le parcours de l'arrière-plan reprend dans l'ordre HUD → contenu → onglets | |

## 7. Fiche de test — Ordre du focus

| ID | Action | Attendu | OK/KO |
|----|--------|---------|-------|
| F1 | Sur l'onglet Forge, balayer de haut en bas | Ordre : HUD (Réglages, montants, Sanctuaire, Rituel) → contenu Forge → onglets. Jamais de contenu avant le HUD | |
| F2 | Clavier externe (ou TalkBack avec clavier) : Tab / Maj+Tab depuis le jeu | Ordre des contrôles focalisables : « Réglages » → « Sanctuaire » → « Rituel du jour » → boutons du panneau (onglet actif) → onglets Mine → Forge → Empire → Reliques → Étoiles → Défis, avec bouclage | |
| F3 | Ouvrir Options : Tab, Maj+Tab, flèches | Le focus démarre sur « Fermer » ; Tab parcourt les interrupteurs puis « Réinitialiser la partie » puis revient à « Fermer » ; Maj+Tab fait l'inverse ; les flèches ne sortent pas de la modale | |
| F4 | Fermer la modale | Le focus clavier revient sur l'onglet actif ; le HUD et les onglets sont de nouveau focalisables | |
| F5 | Ouvrir puis fermer une modale depuis l'onglet Forge | Même comportement ; le contenu Forge reste intact et redevient parcourable | |

## 8. Fiche de résultats à remplir sur l'appareil

- Appareil : ______________________  Android : ________  TalkBack : ________  Build : 4.8 stable
- Date : ____________  Testeur : ______________________

| ID | OK | KO | Remarque / annonce réellement entendue |
|----|----|----|----------------------------------------|
| T1 | | | |
| … | | | |

Joindre : `talkback_logcat.txt` et les captures `talkshot-*.png` des écrans en échec.

## 9. Ce qui a déjà été vérifié sur le poste (sans téléphone)

- Tests exécutés avec **Godot 4.8** (`4.8.stable.official.6b1d9928d`) :
  - `scripts/tests/test_logic.gd` : **722 réussis, 0 échoué** (règles, onboarding progressif et migration, profondeurs, empire, techs, sceaux, Éternité et défis de rendement, puits de poussière stellaire, Renaissance assistée, codex, événements, chroniques, migration v1/v2/v3 → v4, identités des sanctuaires, atelier, modes/modules, doctrines, spécialisations éternelles, expéditions, maîtrise par biome, défis éternels à modificateurs, contrats d'exploitation, plafonds économiques, production continue active et ventilation hors-ligne, sauvegarde, sauvegarde hostile) ;
  - `scripts/tests/test_ui.tscn` : **359 réussis, 0 échoué**, dont les vérifications TalkBack ajoutées, l'onboarding progressif (carte HUD, CTA, Passer/Reprendre, guide dynamique des Réglages), la Renaissance assistée, le défilement tactile depuis les boutons et les cartes des panneaux et des modales, et les écrans V3/V4 (atelier, doctrines, spécialisations, modes et modules, expéditions, maîtrise par biome, défis éternels, contrats d'exploitation, ventilation hors-ligne, recommandation contextuelle du HUD, point faible)
    (ordre de l'arbre HUD → panneaux → onglets → modales → toasts, `z_index` d'origine, `a11y_hidden` de l'arrière-plan
    pendant/après une modale, noms des interrupteurs, noms accessibles des boutons visibles de chaque onglet), les
    4 vérifications du fond hors onglet Mine (calques animés masqués, voile de bas conservé, temps du shader figé,
    puis calques réaffichés et temps relancé au retour sur Mine), les vérifications de l'optimisation MineView
    (ordre des calques fixe/animé/texte/cristal/effets, facettes du cristal précalculées, calques fixes non repeints au repos)
    et celles du shader du ciel (bruit à deux octaves sans boucle, onde de chaleur de la Ruée à un seul échantillon de bruit) ;
  - `scenes/test_startup.tscn` : **5 réussis, 0 échoué** (musique coupée au démarrage, réactivation).
- Arbre d'accessibilité réel inspecté sous Windows via UI Automation avec **Godot 4.8** (même bibliothèque AccessKit
  que celle embarquée dans l'APK Android 4.8 ; accessibilité forcée en mode « Always Active » le temps de l'inspection) :
  - onglet Mine : titre, « Réglages », montants, Sanctuaire, Rituel, puis les onglets (inspection antérieure à la refonte : 5 onglets ; la version refondue à 6 onglets est couverte par `test_ui` headless, l'inspection UIA réelle après refonte reste à refaire) ; aucun groupe technique (`Game`, lecteurs audio) et aucun élément sans nom ;
  - onglet Forge : HUD → contenu Forge → onglets ; boutons « Pic d'Aurore: Améliorer », « Résonance: Améliorer », etc. ;
  - modale Options : uniquement le contenu de la modale, « Fermer » focalisé, interrupteurs « Effets sonores: Activé », etc. ;
  - modale Sanctuaires : uniquement la modale, boutons « Sanctuaire de l'Aube: Ici », « Canopée de Jade: Débloquer », etc. ;
  - confirmation de réinitialisation : uniquement la modale (« Fermer » focalisé).
- Optimisation n°3 (shader du ciel) : bruit fractal du ciel passé de 4 à 2 octaves (les deux grandes échelles
  gardent entrées et poids, moyenne et étendue d'origine conservées) et branche de chaleur de la Ruée réduite à un
  seul échantillon de bruit. Captures déterministes du shader seul avant/après : écart maximum 0,023 à 0,051 selon
  l'état (moyenne ~0,006 à 0,010), écart non perceptible à l'œil ; `perf_probe` aux frappes et en Ruée sans gain
  de temps d'image fiable au-delà du bruit de charge (appels de dessin inchangés), la mesure A/B temporaire du
  shader seul donne ~0,03 à 0,045 ms gagnés par trame sur ce poste.
- Builds reconstruits avec Godot 4.8 (fichiers locaux non versionnés, générés dans `build/`) :
  - `build/craftminer.apk` (28 821 220 octets, 19/12/2026 15:33, versionCode 4) : signatures v2 et v3 valides,
    `craftminer.apk`, libellé « Block Miner », pont d'accessibilité Android présent dans
    `lib/arm64-v8a/libgodot_android.so` (`onAccessibilityHoverEvent` : 1), scripts V4 (contrats, ventilation hors-ligne)
    inclus dans les scripts compilés `.gdc` (chaînes `CONTRATS D'EXPLOITATION`, `Seul le contrat principal progresse`,
    `Contrat %s : %s`, `Contrat principal : %s`, `Moisson de veines`, `Détail des éclats` vérifiées après décompression zstd),
    aucun script de test ni sonde dans l'APK, SHA-256 `30ef83f1cf09030745d52458028126f1a348f49ee8a5f170452e4ccdd67f5d3b` ;
  - `build/craftminer-release.aab` (27 217 882 octets, 19/12/2026 15:35, versionCode 4) : signature d'upload
    valide (empreinte SHA-1 `72:E7:30:C7:68:04:A8:C4:42:F6:21:42:2D:13:BB:E6:2E:09:54:C3`, vérifiée avec
    `keytool -J-Duser.language=en -printcert -jarfile`), `jarsigner -verify` et `unzip -t` réussis,
    SHA-256 `3527c8affc99efa1dfe001038bb89514e9ba763868d59b0f988099bafa35eb09` ;
  - `build/block-miner.exe` (105 353 784 octets, 18/12/2026 10:06) : démarrage `--headless --quit` sans erreur.
- **Refonte V3** : les tests ci-dessus portent sur les sources et les scènes headless après la refonte V3 (6 onglets, sous-onglets Empire Installations / Technologies / Atelier / Éternité, doctrines, spécialisations éternelles, modes et modules de machines, expéditions, recommandation contextuelle dans le HUD). Les nouveaux boutons sont nommés pour TalkBack (sous-onglets, modes de machine « Mode … », « Installer un module … », recettes « Raffiner … », doctrines « Choisir/Doc… », expéditions « Lancer l'expédition … », « Frapper la salle d'expédition », « Abandonner l'expédition », spécialisations « Améliorer … », maîtrise « Maîtrise <sanctuaire> », défis éternels « Lancer le défi éternel … », « Défi éternel … », « Abandonner le défi éternel … ») et la recommandation du HUD est un texte non focalisable. L'APK (`build/craftminer.apk`, versionCode 3) et l'AAB (`build/craftminer-release.aab`, versionCode 3) présents dans
  `build/` ont été réexportés le 19/12/2026 avec Godot 4.8 après la refonte et le correctif de défilement tactile ;
  ils sont prêts pour un test TalkBack sur téléphone.
- **Non vérifié** : installation et parcours sur un téléphone Android réel (aucun appareil connecté), donc les annonces
  vocales exactes de TalkBack, son focus d'accessibilité à l'ouverture des modales et le comportement du pont Android
  en conditions réelles restent à confirmer avec les fiches ci-dessus.

## 10. Limites connues

- **Godot 4.7.2** : les APK exportés avec cette version n'exposent pas les contrôles à TalkBack (voir § 1) ; utiliser l'APK 4.8 livré.
- **Cristal de minage** : la zone de frappe est dessinée (`MineView`), elle n'est pas exposée comme bouton dans l'arbre
  d'accessibilité ; TalkBack ne peut donc pas frapper le cristal. Ce point est hors du périmètre de ce test
  (onglets, boutons icône, modales, ordre du focus).
- **Toasts** : les messages passagers sont des textes simples (pas de région « live ») ; TalkBack ne les annonce pas
  automatiquement à leur apparition.
- **Appareil réel** : aucun test sur téléphone n'a pu être exécuté sur ce poste (aucun appareil connecté).

## 11. Checklist de tests physiques (à cocher sur téléphone)

- [ ] **Installation** : `adb install -r build/craftminer.apk` sur Android 8.0+ (arm64), lancement depuis l'icône, nom « Block Miner ».
- [ ] **Toucher** : frappe du cristal, combo et Ruée, boutons d'onglets et de sous-onglets, cartes défilantes (défilement qui commence sur un bouton sans déclencher l'action, zone morte 16 px), appui long sans effet parasite.
- [ ] **Zones sûres** : encoche/poinçon et barre de gestes (HUD non masqué, bas des onglets et de la Mine accessible en portrait).
- [ ] **Retour Android** : depuis un sous-onglet, depuis une modale (ferme la modale), depuis chaque onglet (revient à la Mine), puis depuis la Mine (quitte proprement sans sauvegarde perdue).
- [ ] **Veille et reprise** : écran verrouillé 1 min puis retour ; mise en arrière-plan puis retour après plusieurs heures ; l'horloge hors-ligne est créditée une seule fois et la modale « BUTIN HORS-LIGNE » affiche sa ventilation.
- [ ] **Sauvegarde** : progression conservée après arrêt forcé (`adb shell am force-stop craftminer.apk`), restauration si le fichier principal est corrompu (copie `.bak`), migration d'une sauvegarde v3 réelle déjà présente sur l'appareil.
- [ ] **Production hors ligne** : taux affiché, plafond 12 h (+1 h/niveau d'Autonomie complète), ventilation (Extracteur / frappes, Drones / fractures, Raffinerie / fractures), absence de double crédit au retour.
- [ ] **Contrats** : onglet Défis → section « CONTRATS D'EXPLOITATION » → choisir un contrat principal, observer la progression, réclamer un palier, vérifier le badge « Principal » et le toast.
- [ ] **Fluidité** : minage actif avec Ruée et effets (pas de saccade visible), défilement des panneaux longs (Défis, Empire, Atelier), ouverture/fermeture de modales, retour d'arrière-plan.
- [ ] **Mémoire** : `adb shell dumpsys meminfo craftminer.apk` avant/après 10 min de jeu et plusieurs allers-retours en arrière-plan (pas de croissance continue anormale).
- [ ] **TalkBack** : fiches T1 à F5 de ce document, noms des boutons de contrats, ordre HUD → contenu → onglets, modale hors-ligne détaillée, toasts non annoncés (limite connue).
