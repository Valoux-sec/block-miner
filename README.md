# Block Miner

Jeu de minage clicker / idle original, développé avec **Godot 4.8** et exportable en application **Android**. L'interface est en français, pensée pour le mobile en portrait et en haute définition (1080 × 1920, mise à l'échelle `canvas_items`).

> Remake original inspiré du genre clicker/idle minier de PickCrafter. Aucun asset, texte, code ou donnée de PickCrafter n'est réutilisé.

## Le jeu

- **6 sanctuaires** : Sanctuaire de l'Aube, Canopée de Jade, Abîme Saphir, Forge d'Ambre, Cœur de Nova et **Faille Primordiale** (endgame, ouverte par le sceau Éveil de la Faille). Chaque sanctuaire a un **passif mécanique propre** (Résonance solaire, Sève de jade, Marée céleste, Chaleur de forge, Vulnérabilité stellaire, Évolution primordiale) qui interagit avec le pic, les machines, l'énergie ou les fractures, et se renforce en profondeur.
- **Profondeurs minières** : 3 profondeurs par sanctuaire (18 zones), avec blocs plus durs, blindés et plus riches, minerais rares, filons, nouveaux événements et **codex de 54 minerais** à compléter.
- **Onboarding progressif** : un guide de démarrage en 5 étapes s'affiche dans le HUD (première frappe, première amélioration, Sentinelle, Empire, Renaissance), avec un bouton d'action vers l'onglet utile, un bouton Passer, des toasts de validation et une progression sauvegardée (`onboarding_step`, `onboarding_skipped`). La carte des Réglages montre les états Validée / En cours / À venir et permet de Reprendre le guide ; les anciennes sauvegardes (`tutorial_seen`) sont migrées sans rejouer le guide. Sous forte contrainte verticale, la carte se replie pour préserver la zone de minage.
- **Minage** : touchez le cristal pour frapper, enchaînez les coups pour monter le combo, remplissez la jauge de **Ruée** (×3 éclats pendant 8 s). Les effets de combo gagnent en intensité avec la **Résonance**. Types de blocs : filon normal, doré, minerai rare, grande veine, gardien (et gardien légendaire après une Renaissance). Les gardiens exposent un **point faible périodique** (fenêtre dorée de 4 s toutes les 14 s) qui inflige ×1,6 dégâts au pic et en expédition.
- **Économie des minerais** : chaque minerai découvert reste dans le Codex ; les minerais extraits s'accumulent dans un **stock distinct** (6 catégories : communs, rares, énergétiques, industriels, primordiaux, exceptionnels). L'**atelier** de l'Empire les transforme en éclats, Savoir, cristaux, kits de module ou poussière stellaire, avec des recettes qui se débloquent progressivement.
- **Empire spécialisable** : chaque installation possède **3 modes** (coût d'opportunité : rendement, énergie, rareté, surface/profondeur, expéditions) et peut recevoir un **module d'optimisation** (+15 % rendement, −10 % énergie). Le **bilan énergétique** détaille la consommation, la part de capacité et l'efficacité réelle de chaque machine.
- **Forge** : 4 améliorations (Pic d'Aurore, Résonance, Sentinelle, Veine dorée).
- **Empire minier** : 6 installations (Foreuse sismique, Extracteur à pompe, Convoyeur orbital, Raffinerie de noyaux, Essaim de drones, Centrale énergétique) reliées par un réseau d'énergie, plus **20 technologies** réparties en 4 branches (Destruction, Extraction, Automatisation, Énergie) et 6 sceaux éternels. Machines, technologies et savoir/noyaux persistent après la Renaissance.
- **Éternité** : la **Forge primordiale** (sous-onglet Éternité de l'Empire, débloquée par le sceau de l'Éveil de la Faille) est un puits permanent de Noyaux et de Savoir ; chaque niveau coûte plus cher et renforce de 8 % les éclats, le Savoir et les Noyaux produits. Quatre **spécialisations éternelles** (Origine, Destruction, Industrie, Exploration, 3 niveaux chacune, débloquées par la Forge niveau 1, réinitialisables contre 25 Noyaux) permettent de construire un profil durable. Conservées à la Renaissance.
- **Expéditions de la Faille** : mode actif en salles (5 à 10 selon 5 difficultés), ouvert par l'Éveil de la Faille. Chaque expédition est déterministe depuis une graine, se sauvegarde à chaque salle et propose des bonus temporaires (dégâts, butin, gardiens, soin, critique, élan) ; les récompenses (Savoir, Noyaux, cristaux, poussière, kits, minerais) servent l'empire principal. Accessible depuis le sous-onglet Activités des Défis.
- **Sentinelle et automatisation** : frappes automatiques, production d'éclats, de Savoir et de Noyaux. La production continue de l'Extracteur, des Drones et de la Raffinerie est créditée en session active par `tick_auto` (accumulateurs fractionnaires, sans événement de frappe) comme hors-ligne : les deux modes reposent sur le même modèle de blocs brisés et de récompenses de fracture. Gains hors-ligne plafonnés à 12 h (+1 h par niveau d'Autonomie complète) ; la modale de retour ventile le butin (éclats Extracteur / frappes, Savoir Drones / fractures, Noyaux Raffinerie / fractures) et rappelle ce qui n'est pas crédité hors-ligne (cristaux, reliques, Codex, minerais, événements).
- **Reliques** : 6 reliques de gardiens (dont l'Éclat Primordial de la Faille), affinables jusqu'au niveau 5 avec des cristaux.
- **Renaissance et doctrines** : convertit les éclats de l'ère en poussière stellaire (seuil croissant de ×2 par Renaissance), dépensée dans 7 constellations et 6 sceaux ; Cartes éternelles conserve les profondeurs, Éveil de la Faille ouvre le biome ultime. Quatre **doctrines** (Destructeur, Industriel, Prospecteur, Alchimiste) chacune avec un bonus et une contrepartie orientent le cycle ; elles se choisissent dans l'onglet Étoiles ou au moment de la Renaissance (appliquées immédiatement avant la première Renaissance, sinon au cycle suivant). La **Renaissance assistée**, débloquée par la constellation Boucle maîtrisée (6 poussières), offre un seuil réglable de 100 à 500 % du seuil de Renaissance par pas de 25 %, avec confirmation avant chaque relance (par défaut) ou relance automatique au seuil choisi ; la récompense reste celle d'une Renaissance manuelle. Une fois les constellations et les sceaux terminés, un **puits de poussière stellaire** répétable absorbe l'excès : coût croissant, +10 % de poussière gagnée à la Renaissance par niveau (200 niveaux maximum).
- **Gardiens et événements** : gardiens à 2 ou 3 phases avec capacités propres (Voile, Sève régénérante, Marée, Forge, Cœur stellaire, Écho primitif), 9 événements miniers temporaires non bloquants (filons riches, surcharges, failles instables…).
- **Maîtrise par biome** : chaque sanctuaire accumule des **points permanents** en brisant des blocs (+1) et en vainquant son gardien (+20), conservés à la Renaissance. Cinq paliers par sanctuaire (25, 90, 240, 600 et 1 400 points) donnent des **récompenses** en Noyaux, cristaux et Savoir, et un **bonus permanent de +3 % d'éclats et de Savoir dans ce sanctuaire** par palier validé (+15 % au maximum). La progression, le bonus actuel et le bouton de réclamation sont dans la carte des sanctuaires (onglet Sanctuaires) ; le tableau de bord affiche les paliers de maîtrise validés sur 30.
- **Défis éternels à modificateurs** : 5 défis (Marée de Ruée, Chasse aux gardiens, Serment de disette, Descente sans filet, Odyssée de la Faille), débloqués par le sceau de l'Éveil de la Faille, dans la section dédiée de l'onglet Défis. Un seul défi est actif à la fois ; chacun applique un **modificateur** pendant sa durée (jauge de Ruée +50 % mais Ruée −3 s ; gardiens +30 % de PV ; capacité énergétique −20 % mais éclats ×1,25 ; armure +10 points et butin ×1,20 en profondeur ; PV des salles +20 % et récompenses d'expédition ×1,30), se termine par un objectif à atteindre puis se réclame en Noyaux, Savoir et cristaux. Chaque défi monte jusqu'au **rang 20** (objectif ×1,8 et récompenses ×1,55 par rang) ; l'abandon vide le défi actif sans perdre le rang, et le défi en cours est conservé à la Renaissance. Hors-ligne, seul Serment de disette progresse (éclats gagnés) ; les autres objectifs demandent une session active.
- **Défis et chroniques** : rituel du jour à série douce (7 jours), 3 quêtes quotidiennes, **défis de rendement répétables, toujours plus exigeants** (Moisson de l'ère puis Cadence hors-ligne, débloqués par l'Éveil de la Faille, récompensés en Noyaux et Savoir), un **tableau de bord** (sanctuaires, profondeurs, Codex, techs, machines, expéditions, maîtrise, défis éternels) sans recommandation dupliquée, 20 exploits, 11 chroniques de l'empire et statistiques de progression. Une **recommandation contextuelle discrète** s'affiche dans le HUD sous forme de bouton cliquable (texte + flèche, cible tactile 48 dp) qui ouvre directement l'onglet, le sous-onglet ou la modale Sanctuaires visée ; elle reste masquée tant que le guide de démarrage est visible.
- **Contrats d'exploitation** (sous-onglet Objectifs des Défis) : 7 contrats permanents à **8 paliers** — Moisson de veines (veines brisées), Chasse aux gardiens (gardiens vaincus), Fonderie de l'atelier (raffinages), Grands fonds (filons brisés en profondeur ≥ 1), Tri sélectif (filons précieux brisés avec le Convoyeur en mode Tri), Expéditions exigeantes (expéditions en difficulté Descente ou plus) et Éclats de la Faille (filons brisés dans la Faille Primordiale). Les contrats s'ouvrent avec la première installation de l'Empire ; Tri sélectif demande le Convoyeur orbital, les deux derniers demandent la Faille Primordiale. Seul le contrat **principal** progresse (badge Principal) : choisir un contrat est un arbitrage, et changer de contrat principal conserve la progression de chacun. Les objectifs croissent par palier (×1,8 ; ×1,85 pour Gardien et Expédition). Chaque palier se réclame contre cristaux, Noyaux, Savoir, poussière stellaire, minerais par catégorie et, tous les 3 ou 4 paliers, un kit de module ; les récompenses suivent ×1,30 par palier (minerais ×1,20), plafonnées à 8 paliers. Les contrats progressent uniquement en session active ; le tableau de bord et `recommended_action` signalent un contrat prêt à réclamer ou l'absence de contrat principal.
- **Refonte UX/UI V5** : le HUD n'affiche les pastilles Cristaux et Poussière qu'à leur première utilité ; la recommandation contextuelle devient un bouton discret qui ouvre directement l'onglet, le sous-onglet ou la modale visée, et reste masquée tant que la carte d'onboarding est visible. La Forge est compactée (palier d'aurore sur une ligne, aperçus sur une ligne, descriptions masquées après le premier niveau). Les Reliques séparent Reliques et Codex. L'Empire révèle Atelier et Éternité à leur déblocage et n'affiche Mode, module et bilan énergétique que lorsqu'ils sont utiles ; les boutons d'installation indiquent Construire puis Améliorer. Les Étoiles sont organisées en Renaissance / Doctrines / Constellations / Sceaux (Renaissance assistée et puits stellaire masqués tant qu'ils sont verrouillés) et les Défis en Aujourd'hui / Objectifs / Activités / Bilan (contrats et expéditions seulement une fois débloqués, chroniques et exploits triés par état). Les identifiants de sauvegarde et toutes les mécaniques sont conservés.
- **Sauvegarde v4** : JSON atomique avec fichier de secours, migration testée des sauvegardes v1, v2 et v3 vers v4 sans perte d'acquis (stock de minerais, doctrines, modes, modules, spécialisations, expédition en cours, maîtrise par biome, défis éternels, contrats et accumulateurs de production continue initialisés ou relus), sauvegarde automatique et à la mise en pause. Les valeurs économiques (monnaies, statistiques, récompenses, coûts, gains hors-ligne) sont centralisées et plafonnées à `MAX_ECONOMY_VALUE` (1e18) avec ajout saturant ; les champs scalaires corrompus (objet/liste à la place d'un nombre, texte numérique hors plage 64 bits) et les sous-dictionnaires hostiles sont réparés sans exception. Un contrat corrompu (palier hors bornes, progression négative ou inconnue, contrat principal invalide) est nettoyé au chargement.
- **Limites connues (V4/V5)** : les nouveaux sons réutilisent les effets existants ; le hors-ligne ne crédite ni les cristaux, ni les reliques, ni les découvertes du Codex, ni les minerais, ni les événements, et ne fait pas progresser les contrats (session active requise). Les Noyaux issus des fractures sont des gains discrets : sur une courte absence, l'arrondi entier peut expliquer un petit écart avec l'estimation (visible dans le test de cohérence).
- **Audio** : tous les sons et la musique d'ambiance sont synthétisés par le jeu (aucun fichier audio externe) ; la musique et le son de Renaissance sont préparés en arrière-plan seulement si la musique est activée, sinon à la demande.
- **Visuels** : 100 % procéduraux et vectoriels (shader d'aurore, cristaux, particules, icônes dessinées) ; polices Google Fonts OFL embarquées.

## Lancer le projet

Prérequis : Godot **4.8** (version standard, pas .NET).

```bash
godot --path .
```

Ou ouvrez `project.godot` dans l'éditeur Godot et lancez la scène `res://scenes/main.tscn`.

Commandes de test (avec la console Godot) :

```bash
# 729 tests de règles (V3 et V4 comprises, onboarding progressif, maîtrise par biome, défis éternels à modificateurs, contrats d'exploitation, plafonds économiques, production continue active et source unique des sous-onglets), de sauvegarde atomique, de migration v1/v2/v3 → v4, d'Éternité, de puits stellaire, de Renaissance assistée, de cohérence actif/hors-ligne et de rotation du fichier de secours
godot --headless --path . --script res://scripts/tests/test_logic.gd

# 397 vérifications de l'interface (6 onglets, onboarding progressif, refonte UX V5 : HUD à monnaies progressives, recommandation cliquable et ses destinations directes (Forge, Sanctuaires, Renaissance, Objectifs, Atelier, Activités), sous-onglets progressifs Étoiles / Défis / Empire, Forge compacte et aperçus exacts, Codex, boutons Construire / Améliorer, atelier, modes/modules, doctrines, expéditions, spécialisations éternelles, maîtrise par biome, défis éternels, contrats d'exploitation, ventilation hors-ligne, Renaissance assistée, modales, accessibilité, audio, défilement tactile depuis boutons et cartes)
godot --headless --path . res://scenes/test_ui.tscn

# 5 vérifications du démarrage réel (musique coupée, puis réactivée)
godot --headless --path . res://scenes/test_startup.tscn

# Simulation d'équilibrage multi-profils (actif, hybride, occasionnel, idle × 1 h, 24 h, 7 j + cycles de Renaissance
# + couche Monte-Carlo reproductible : 50 graines par profil sur 6 h, contrats, percentiles et détection des blocages)
godot --headless --path . --script res://scripts/tests/sim_balance.gd

# Captures visuelles 1080×1920 (avec fenêtre, sans --headless) dans user://block_miner_captures
godot --path . res://scenes/capture.tscn
```

Une sélection de captures de contrôle est rangée dans `docs/captures/`.

## Exporter sur Android

Prérequis : Godot 4.8, modèle Gradle Android 4.8, SDK Android (plateforme 36, build-tools 36.1.0) et JDK 21 configurés dans les réglages de l'éditeur.

Nom de package Android (applicationId) : **`craftminer.apk`**, pour l'APK et l'AAB.

### APK de test (debug)

```bash
mkdir -p build
godot --headless --path . --export-debug "Android" build/craftminer.apk
```

- APK généré : `build/craftminer.apk` (signé en debug, arm64-v8a, minSdk 24, targetSdk 36, version 1.0.0).
- Nom affiché : **Block Miner**.
- Icônes : `icon_192.png`, `icon_432.png`, `icon_512.png`, `icon_fg_432.png`, `icon_bg_432.png` (générées depuis `icon.svg` par `scripts/tools/make_icons.gd`).

### Android App Bundle signé (Play Store)

Le preset **Android AAB** produit `build/craftminer-release.aab`, signé avec la clé d'upload attendue par Play Console (certificat d'empreinte SHA-1 `72:E7:30:C7:68:04:A8:C4:42:F6:21:42:2D:13:BB:E6:2E:09:54:C3`).

```bash
mkdir -p build
godot --headless --path . --install-android-build-template --export-release "Android AAB" build/craftminer-release.aab
```

- Le keystore de release et ses mots de passe restent **locaux et ignorés par Git** : ils sont lus dans `.godot/export_credentials.cfg` ou dans les variables d'environnement `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` et `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` (prioritaires). Ne les committez jamais et sauvegardez le keystore et son mot de passe hors du dépôt : sans cette clé d'upload, Play Console refuse les mises à jour.
- `--install-android-build-template` n'est nécessaire que si `android/build/` n'existe pas encore ; ce dossier généré est ignoré par Git.

Vérifications effectuées le 19/12/2026 sur les builds réexportés en code de version 5 (Godot 4.8, refonte UX/UI V5 et source unique des sous-onglets incluses) : APK contrôlé par `aapt dump badging` et `apksigner verify` (signatures v2/v3, `craftminer.apk`, versionCode 5, versionName 1.0.0, minSdk 24, targetSdk 36, arm64-v8a, libellé « Block Miner », pont d'accessibilité AccessKit présent dans `libgodot_android.so`, certificat de debug Godot SHA-1 `A2:14:F2:A9:81:A8:1A:FB:51:B7:BA:85:32:1B:DB:CA:34:E3:B8:AE`, 28 825 316 octets, SHA-256 `69f238c487a4137be1abc10747a7b71dedcfc4540ff91f0e6640993fb23ce585`) ; AAB contrôlé par `jarsigner -verify` (« jar verified », certificat d'upload auto-signé attendu), `keytool -J-Duser.language=en -printcert -jarfile` (empreinte SHA-1 `72:E7:30:C7:68:04:A8:C4:42:F6:21:42:2D:13:BB:E6:2E:09:54:C3`, identique à celle attendue par Play Console ; sous locale française, `keytool -printcert -jarfile` échoue sur un bug de formatage interne, d'où l'option `-J-Duser.language=en`) et `unzip -t` (27 221 880 octets, SHA-256 `d8a0a8a675c9d02be41ae1bc8d00cb42ed7542df9cdc73a97346637feb4510d9`). Les scripts compilés `.gdc` (17 par paquet, en-tête `GDSC` puis zstd) décompressés confirment la présence du contenu V5 dans l'APK et l'AAB : `Constellations`, `Codex`, `Améliorer`, `BILAN ÉNERGÉTIQUE` et `Filon doré` dans `panel_builders.gdc`, `Un palier de maîtrise de sanctuaire est prêt à être réclamé.` et `Choisis un contrat principal dans l'onglet Défis.` dans `game_logic.gdc`, `Recommandation` et `Ouvrir la carte des sanctuaires` dans `main.gdc` ; aucun script de test n'est embarqué. `bundletool validate` n'a pas été relancé (outil absent du poste lors de ce passage). Ni l'APK ni l'AAB n'ont été installés sur un téléphone réel ou envoyés sur la Play Console.

> Test TalkBack Android : voir `docs/TEST_TALKBACK_ANDROID.md`. L'APK est exporté avec Godot 4.8, qui embarque le pont d'accessibilité Android (AccessKit) ; le test reste à exécuter sur un téléphone réel.

## Structure

```
project.godot              Configuration Godot (1080×1920, portrait, autoloads Game/Sfx)
export_presets.cfg         Presets d'export : Android (APK debug), Android AAB (release signé) et Windows Desktop
scenes/main.tscn           Scène principale
scripts/game_data.gd       Contenus et équilibrage (biomes, profondeurs, codex, machines, techs, sceaux, événements, défis)
scripts/game_logic.gd      Règles pures (combat, empire, énergie, Renaissance, Éternité, hors-ligne, codex, défis, contrats)
scripts/game.gd            Autoload Game : état, sauvegarde atomique, horloge, actions
scripts/sfx.gd             Autoload Sfx : synthèse des sons et de la musique
scripts/ui/                Interface : HUD, onglets, panneaux, modales, effets, décor
scripts/tests/             Tests logiques, test UI, test de démarrage, simulation d'équilibrage, capture
scripts/tools/             Génération des icônes PNG
assets/fonts/              Polices OFL (Cinzel Decorative, Barlow, Barlow Condensed) et licences
assets/shaders/            Shaders d'aurore et de dégradé
docs/ANALYSE_PICKCRAFTER.md  Analyse de l'APK source et choix du remake
docs/TEST_TALKBACK_ANDROID.md  Procédure et fiches de test TalkBack sur téléphone Android réel
analysis/                  Matériel d'analyse de l'XAPK (local, non versionné, non embarqué dans l'APK)
build/                     Sorties d'export (non versionnées)
```

## Crédits

- Polices : Cinzel Decorative, Barlow et Barlow Condensed (SIL Open Font License ; textes dans `assets/fonts/licenses/`, embarqués dans l'APK).
- Graphismes, icônes, effets et sons : générés par le code du projet.
- Jeu, textes et équilibrage : originaux.
