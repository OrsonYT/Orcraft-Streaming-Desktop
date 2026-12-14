# Orcraft Streaming — Desktop (Windows / macOS / Linux)

🌐 **Site officiel :** [https://streaming.orcraft.net](https://streaming.orcraft.net)

**Client PC de streaming faible latence basé sur [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt), conçu pour fonctionner avec [Orcraft Host](https://github.com/OrsonYT/Orcraft-Host).**

---

## 📦 Écosystème Orcraft

| Projet | Plateforme | Dépôt GitHub | Basé sur |
| :--- | :--- | :--- | :--- |
| **Orcraft Host** | Serveur hôte (Windows) | [`OrsonYT/Orcraft-Host`](https://github.com/OrsonYT/Orcraft-Host) | [LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) |
| **Orcraft Streaming Desktop** *(ce dépôt)* | Windows, macOS, Linux | [`OrsonYT/Orcraft-Streaming-Desktop`](https://github.com/OrsonYT/Orcraft-Streaming-Desktop) | [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt) |
| **Orcraft Streaming Android** | Android | [`OrsonYT/Orcraft-Streaming-Android`](https://github.com/OrsonYT/Orcraft-Streaming-Android) | [Moonlight Android](https://github.com/moonlight-stream/moonlight-android) |
| **Orcraft Streaming iOS** | iOS / iPadOS | [`OrsonYT/Orcraft-Streaming-iOS`](https://github.com/OrsonYT/Orcraft-Streaming-iOS) | [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios) |

---

## ✨ Nouveautés & Changements dans Orcraft Streaming Desktop

En plus de toutes les fonctionnalités natives de Moonlight PC (décodage matériel H.264/HEVC/AV1, HDR, YUV 4:4:4, audio 7.1, manettes, etc.), **Orcraft Streaming Desktop** ajoute :

### ⚡ Menu Rapide (Quick Menu) intégré
- **Bouton circulaire flottant** en haut de l'écran avec le **logo Moonlight** :
  - Affichable ou masquable à tout moment depuis la section *Général* (*Show Quick Menu icon*).
  - Cliquable directement même lorsque la souris est ancrée dans Windows (synchronisation précise sans décalage Retina ni accélération pointeur, avec retour visuel au survol).
- **Raccourci clavier global** :
  - **macOS** : `⌘ + ⌥ + O` (Command + Option + O)
  - **Windows** : `Win + Alt + O`
  - Fonctionne aussi bien en mode souris ancrée que désancrée, et ré-ancre proprement la souris à la fermeture du menu si elle était ancrée.
- **Barre d'actions rapide en haut du menu** :
  - **Plein écran** (activer / quitter)
  - **Ancrer / Désancrer la souris** : en mode désancré, tu peux utiliser Windows librement avec ton curseur système (macOS/Windows) sans qu'un clic sur le bureau Windows ne ré-ancre la souris automatiquement
  - **Redémarrer le streaming**
  - **Quitter le streaming**
  - **Éteindre l'ordinateur hôte**
- **Statistiques & graphiques en temps réel** : statut de connexion, FPS, bande passante, latence et perte de paquets en direct.
- **Réglage réseau / Bitrate en direct & Bitrate adaptatif** : modification instantanée du bitrate sans redémarrer le stream (`/orcraft/bitrate`) + mode **Bitrate adaptatif** qui ajuste automatiquement la bande passante selon la qualité du réseau.
- **Bulle réseau style Dynamic Island** : en cas de mauvaise connexion, remplace l'ancien avertissement en bas d'écran par une pilule noire centrée en haut de l'écran avec icône performance rouge et mention *Mauvaise connexion*.
- **Interface responsive & fond plein écran corrigé** : mise à l'échelle adaptative (`uiScale`), défilement fluide sur chaque onglet, couverture intégrale de l'écran en plein écran sur macOS (sans découpe au niveau de la barre de menus/encoche) et icônes SVG dédiées.
- **Déverrouillage de la souris sauvegardé** : l'état déverrouillé de la souris est mémorisé sur l'ordinateur pour ne pas avoir à le réactiver à chaque session.
- **Copier-coller bidirectionnel** : synchronisation automatique du presse-papiers entre ton Mac/PC et l'ordinateur Windows contrôlé.
- **Microphone vers PC (`Orcraft Streaming Microphone`)** & **Caméra vers PC (`Orcraft Streaming Camera`)** : disponibles dans les onglets *Audio* et *Vidéo* (Paramètres et Quick Menu) avec choix du périphérique source et indicateur de latence (*fonctionne mal au-delà de 50 ms*).
- **Onglet Controllers & USB enrichi** : réglages manettes en direct (inversion A/B–X/Y, manette #1 forcée, souris à la manette, entrées en arrière-plan, capture des raccourcis système) et raccourcis Windows rapides (`Ctrl+Alt+Suppr`, `Win+Tab`, `Alt+Tab`, `Win+D`, `Win+L`, `Alt+F4`, Gestionnaire des tâches).

### 🔄 Animations de démarrage et de redémarrage
- **Redémarrage du streaming** : capture la dernière image du bureau (sans le menu rapide), l'affiche figée avec un **effet de flou**, une **icône de redémarrage animée** et le texte *Redémarrage du streaming…*, puis relance proprement la session après nettoyage complet (sans quitter le plein écran et sans blocage *en attente de vidéo*).
- **Connexion au PC** : animation de chargement centrée sur fond sombre dès la sélection d'un PC.

### 🖥️ Résolution & Mise à l'échelle Windows (DPI) automatiques par appareil
- Nouveau réglage **Mise à l'échelle Windows (Orcraft Host)** dans les paramètres **et** dans le Menu Rapide (`Par défaut`, `100%` à `300%`).
- À chaque connexion au PC, envoie automatiquement la résolution choisie et le niveau de mise à l'échelle à **Orcraft Host** (`/orcraft/display`) pour adapter Windows instantanément à l'appareil utilisé, avec restauration automatique à la déconnexion.

### 🎨 Cartes PC modernes, Fonds d'écran & Spécifications matérielles
- **Cartes PC 16:10 inspirées de Windows App** : affichage avec fond d'écran arrondi, dégradé sombre lisible, badge d'état en haut à gauche, **barre lumineuse verte** en dessous lorsque le PC est connecté (ambre si non appairé, gris si hors ligne).
- **Fonds d'écran personnalisables** : 6 fonds d'écran intégrés + possibilité d'**importer votre propre image** par PC depuis le menu contextuel (*Personnaliser le fond d'écran*).
- **Nom du PC modifiable** & **spécifications matérielles en direct** (ex. `Intel Core Ultra 9 / NVIDIA RTX 5070`) envoyées automatiquement par **Orcraft Host** (`<OrcraftSpecs>`), en privilégiant la carte graphique dédiée.
- **Identité visuelle & Logo anneau Orcraft** : nouveau logo **anneau ambré Orcraft** appliqué partout (icône `.icns` macOS, `.ico` Windows, `.svg` et bouton circulaire du Menu Rapide).

---

## 🌐 Autres nouveautés de l'écosystème Orcraft (Host, Android, iOS)

- **Vrai Tactile natif Windows + 3 modes tactiles** (Android & iOS) : *Trackpad*, *Souris directe* et *Tactile natif Windows* (multitouch, zoom, gestes et indicateurs visuels Windows).
- **Clavier tactile Windows 11 automatique et instantané** (Orcraft Host + Android + iOS) : activation instantanée via notification WNF en mode tactile natif et restauration automatique en quittant.
- **Orcraft Host signé** (**Éditeur vérifié : Orcraft** via Azure Artifact Signing) et interface web/tray personnalisée.

---

## 🛠️ Compilation

### Prérequis
- **macOS** : Qt 6 (`qmake6`) + Xcode 15+
- **Windows** : Qt 6 (MSVC) + Visual Studio
- **Linux** : Qt 6 (`qt6-base-dev`, `qt6-declarative-dev`, `libqt6svg6-dev`), SDL2, FFmpeg, OpenSSL, Opus

### Étapes rapides
```bash
git clone --recursive https://github.com/OrsonYT/Orcraft-Streaming-Desktop.git
cd Orcraft-Streaming-Desktop
python3 setup-deps.py   # macOS (ou setup-deps.ps1 sur Windows)
qmake6 moonlight-qt.pro
make -j$(sysctl -n hw.ncpu)
```

---

## 🙏 Remerciements & Crédits

Un immense merci aux créateurs originaux et à toute la communauté open-source sans qui **Orcraft Streaming** n'existerait pas :

- **[Moonlight Game Streaming](https://moonlight-stream.org/) et tous les [contributeurs de `moonlight-qt`](https://github.com/moonlight-stream/moonlight-qt/graphs/contributors)** (notamment Cameron Gutman et l'ensemble de la communauté Moonlight).
- **[LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) et ses [contributeurs](https://github.com/LizardByte/Sunshine/graphs/contributors)** pour le serveur de streaming open-source.
- Tous les contributeurs des bibliothèques open-source (Qt, SDL2, FFmpeg, Opus, OpenSSL, ENet).

## 📄 Licence

Ce projet est distribué sous licence **GPL-3.0**, conformément à Moonlight PC. Voir [LICENSE](LICENSE).
