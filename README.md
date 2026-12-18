# Block Miner

Jeu de minage clicker / idle original, développé avec **Godot 4.8** et exportable en application **Android**. L'interface est en français, pensée pour le mobile en portrait et en haute définition (1080 × 1920, mise à l'échelle `canvas_items`).

> Remake original inspiré du genre clicker/idle minier de PickCrafter. Aucun asset, texte, code ou donnée de PickCrafter n'est réutilisé.

## Le jeu

- **5 sanctuaires** : Sanctuaire de l'Aube, Canopée de Jade, Abîme Saphir, Forge d'Ambre, Cœur de Nova.
- **Minage** : touchez le cristal pour frapper, enchaînez les coups pour monter le combo, remplissez la jauge de **Ruée** (×3 éclats pendant 8 s). Les effets de combo (anneaux, éclats, « COMBO MAX ») gagnent en intensité à chaque palier de **Résonance**.
- **Forge** : 4 améliorations (Pic d'Aurore, Résonance, Sentinelle, Veine dorée).
- **Sentinelle** : frappe automatiquement le filon et récolte des éclats hors-ligne (jusqu'à 8 h).
- **Reliques** : 5 reliques de gardiens, affinables jusqu'au niveau 5 avec des cristaux.
- **Constellation** : la Renaissance convertit les éclats de l'ère en poussière stellaire, dépensée dans 6 bénédictions éternelles.
- **Défis** : rituel du jour à série (7 jours), 3 quêtes quotidiennes, 10 exploits.
- **Gardiens** : tous les 10 filons, PV ×8 et butin ×10 ; filons dorés aléatoires.
- **Sauvegarde** : JSON atomique avec fichier de secours, sauvegarde automatique et à la mise en pause.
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
# 257 tests de règles, de sauvegarde atomique et de rotation du fichier de secours
godot --headless --path . --script res://scripts/tests/test_logic.gd

# 197 vérifications de l'interface (onglets, achats, modales, accessibilité, toucher simulé, effets hors onglet, audio)
godot --headless --path . res://scenes/test_ui.tscn

# 5 vérifications du démarrage réel (musique coupée, puis réactivée)
godot --headless --path . res://scenes/test_startup.tscn

# Simulation d'équilibrage (pacing)
godot --headless --path . --script res://scripts/tests/sim_balance.gd
```

## Exporter l'APK Android

Prérequis : modèles d'export Godot 4.8, SDK Android (plateforme 36, build-tools 36.1.0) et JDK 21 configurés dans les réglages de l'éditeur.

```bash
mkdir -p build
godot --headless --path . --export-debug "Android" build/block-miner.apk
```

- APK généré : `build/block-miner.apk` (signé en debug, arm64-v8a, minSdk 24, targetSdk 36).
- Identifiant : `com.auraforge.blockminer`.
- Nom affiché : **Block Miner**.
- Icônes : `icon_192.png`, `icon_432.png`, `icon_512.png`, `icon_fg_432.png`, `icon_bg_432.png` (générées depuis `icon.svg` par `scripts/tools/make_icons.gd`).
- Pour une publication Play Store, créez un keystore de release, renseignez-le dans les options du preset Android et exportez en release (ou AAB via Gradle).

L'APK a été vérifié par `aapt dump badging` et `apksigner verify` (signatures v2/v3 valides). Il n'a pas été installé sur un appareil physique.

> Test TalkBack Android : voir `docs/TEST_TALKBACK_ANDROID.md`. L'APK est exporté avec Godot 4.8, qui embarque le pont d'accessibilité Android (AccessKit) ; le test reste à exécuter sur un téléphone réel.

## Structure

```
project.godot              Configuration Godot (1080×1920, portrait, autoloads Game/Sfx)
export_presets.cfg         Preset d'export Android
scenes/main.tscn           Scène principale
scripts/game_data.gd       Contenus et équilibrage (biomes, reliques, quêtes, exploits)
scripts/game_logic.gd      Règles pures (combat, économie, Renaissance, hors-ligne, défis)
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
