# Block Miner

Jeu de minage clicker / idle original, développé avec **Godot 4.8** et exportable en application **Android**. L'interface est en français, pensée pour le mobile en portrait et en haute définition (1080 × 1920, mise à l'échelle `canvas_items`).

> Remake original inspiré du genre clicker/idle minier de PickCrafter. Aucun asset, texte, code ou donnée de PickCrafter n'est réutilisé.

## Le jeu

- **6 sanctuaires** : Sanctuaire de l'Aube, Canopée de Jade, Abîme Saphir, Forge d'Ambre, Cœur de Nova et **Faille Primordiale** (endgame, ouverte par le sceau Éveil de la Faille).
- **Profondeurs minières** : 3 profondeurs par sanctuaire (18 zones), avec blocs plus durs, blindés et plus riches, minerais rares, filons, nouveaux événements et **codex de 54 minerais** à compléter.
- **Minage** : touchez le cristal pour frapper, enchaînez les coups pour monter le combo, remplissez la jauge de **Ruée** (×3 éclats pendant 8 s). Les effets de combo gagnent en intensité avec la **Résonance**. Types de blocs : filon normal, doré, minerai rare, grande veine, gardien (et gardien légendaire après une Renaissance).
- **Forge** : 4 améliorations (Pic d'Aurore, Résonance, Sentinelle, Veine dorée).
- **Empire minier** : 6 installations (Foreuse sismique, Extracteur à pompe, Convoyeur orbital, Raffinerie de noyaux, Essaim de drones, Centrale énergétique) reliées par un réseau d'énergie, plus **20 technologies** réparties en 4 branches (Destruction, Extraction, Automatisation, Énergie) et 6 sceaux éternels. Machines, technologies et savoir/noyaux persistent après la Renaissance.
- **Éternité** : la **Forge primordiale** (sous-onglet Éternité de l'Empire, débloquée par le sceau de l'Éveil de la Faille) est un puits permanent de Noyaux et de Savoir ; chaque niveau coûte plus cher et renforce de 8 % les éclats, le Savoir et les Noyaux produits. Conservée à la Renaissance.
- **Sentinelle et automatisation** : frappes automatiques, production d'éclats, de Savoir et de Noyaux, gains hors-ligne (plafond 12 h, +1 h par niveau d'Autonomie complète) calculés sur les blocs brisés et l'empire.
- **Reliques** : 6 reliques de gardiens (dont l'Éclat Primordial de la Faille), affinables jusqu'au niveau 5 avec des cristaux.
- **Renaissance** : convertit les éclats de l'ère en poussière stellaire (seuil croissant de ×1,5 par Renaissance), dépensée dans 7 constellations et 6 sceaux ; Cartes éternelles conserve les profondeurs, Éveil de la Faille ouvre le biome ultime. La **Renaissance assistée**, débloquée par la constellation Boucle maîtrisée (6 poussières), offre un seuil réglable de 100 à 500 % du seuil de Renaissance par pas de 25 %, avec confirmation avant chaque relance (par défaut) ou relance automatique au seuil choisi ; la récompense reste celle d'une Renaissance manuelle. Une fois les constellations et les sceaux terminés, un **puits de poussière stellaire** répétable absorbe l'excès : coût croissant, +10 % de poussière gagnée à la Renaissance par niveau (200 niveaux maximum).
- **Gardiens et événements** : gardiens à 2 ou 3 phases avec capacités propres (Voile, Sève régénérante, Marée, Forge, Cœur stellaire, Écho primitif), 9 événements miniers temporaires non bloquants (filons riches, surcharges, failles instables…).
- **Défis et chroniques** : rituel du jour à série douce (7 jours), 3 quêtes quotidiennes, **défis de rendement répétables, toujours plus exigeants** (Moisson de l'ère puis Cadence hors-ligne, débloqués par l'Éveil de la Faille, récompensés en Noyaux et Savoir), 20 exploits, 11 chroniques de l'empire et statistiques de progression.
- **Sauvegarde v2** : JSON atomique avec fichier de secours, migration implicite des sauvegardes v1 sans perte d'acquis, sauvegarde automatique et à la mise en pause.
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
# 462 tests de règles, de sauvegarde atomique, de migration v1 → v2, d'Éternité, de puits stellaire, de Renaissance assistée et de rotation du fichier de secours
godot --headless --path . --script res://scripts/tests/test_logic.gd

# 255 vérifications de l'interface (6 onglets, Empire, techs, Éternité, défis de rendement, codex, sceaux, puits stellaire, Renaissance assistée, chroniques, modales, accessibilité, audio)
godot --headless --path . res://scenes/test_ui.tscn

# 5 vérifications du démarrage réel (musique coupée, puis réactivée)
godot --headless --path . res://scenes/test_startup.tscn

# Simulation d'équilibrage multi-profils (actif, hybride, occasionnel, idle × 1 h, 24 h, 7 j + cycles de Renaissance)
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

Vérifications effectuées : APK contrôlé par `aapt dump badging` et `apksigner verify` (signatures v2/v3, `craftminer.apk`, minSdk 24, targetSdk 36, arm64-v8a) ; AAB contrôlé par `jarsigner -verify`, `keytool -printcert` (empreinte SHA-1 du certificat identique à celle attendue par Play Console), `unzip -t` et `bundletool validate` (package `craftminer.apk`, versionCode 1, versionName 1.0.0, minSdk 24, targetSdk 36, arm64-v8a). Ces contrôles concernent les builds antérieurs à la refonte : `build/craftminer.apk` et `build/craftminer-release.aab` n'ont pas été réexportés après la refonte ; relancer les commandes ci-dessus pour les mettre à jour. Ni l'APK ni l'AAB n'ont été installés sur un téléphone réel ou envoyés sur la Play Console.

> Test TalkBack Android : voir `docs/TEST_TALKBACK_ANDROID.md`. L'APK est exporté avec Godot 4.8, qui embarque le pont d'accessibilité Android (AccessKit) ; le test reste à exécuter sur un téléphone réel.

## Structure

```
project.godot              Configuration Godot (1080×1920, portrait, autoloads Game/Sfx)
export_presets.cfg         Presets d'export : Android (APK debug), Android AAB (release signé) et Windows Desktop
scenes/main.tscn           Scène principale
scripts/game_data.gd       Contenus et équilibrage (biomes, profondeurs, codex, machines, techs, sceaux, événements, défis)
scripts/game_logic.gd      Règles pures (combat, empire, énergie, Renaissance, Éternité, hors-ligne, codex, défis)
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
