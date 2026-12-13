# Orcraft Streaming — Desktop (Windows / macOS / Linux)

**Client PC de streaming faible latence basé sur [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt), conçu pour fonctionner avec [Orcraft Host](https://github.com/OrsonYT/Sunshine).**

---

## 📦 Écosystème Orcraft

| Projet | Plateforme | Dépôt GitHub | Basé sur |
| :--- | :--- | :--- | :--- |
| **Orcraft Host** | Serveur hôte (Windows) | [`OrsonYT/Sunshine`](https://github.com/OrsonYT/Sunshine) | [LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) |
| **Orcraft Streaming Desktop** | Windows, macOS, Linux | [`OrsonYT/moonlight-qt`](https://github.com/OrsonYT/moonlight-qt) | [Moonlight PC (`moonlight-qt`)](https://github.com/moonlight-stream/moonlight-qt) |
| **Orcraft Streaming Android** | Android | [`OrsonYT/moonlight-android`](https://github.com/OrsonYT/moonlight-android) | [Moonlight Android](https://github.com/moonlight-stream/moonlight-android) |
| **Orcraft Streaming iOS** | iOS / iPadOS | [`OrsonYT/moonlight-ios`](https://github.com/OrsonYT/moonlight-ios) | [Moonlight iOS](https://github.com/moonlight-stream/moonlight-ios) |

---

## ✨ Nouveautés & Changements dans Orcraft Streaming Desktop

En plus de toutes les fonctionnalités natives de Moonlight PC (décodage matériel H.264/HEVC/AV1, HDR, YUV 4:4:4, audio 7.1, manettes, etc.), **Orcraft Streaming Desktop** ajoute :

### ⚡ Menu Rapide (Quick Menu) intégré
- **Bouton circulaire flottant** en haut de l'écran avec le logo Moonlight (affichable/masquable depuis le menu rapide via *Show Quick Menu icon*).
- **Raccourci clavier global** : `⌘ + ⌥ + O` sur macOS et `Win + Alt + O` sur Windows (fonctionne aussi bien en mode souris ancrée que désancrée).
- **Actions rapides en haut du menu** :
  - Quitter / activer le **Plein écran**
  - **Ancrer / Désancrer la souris** (en mode désancré, tu gardes le contrôle libre de Windows avec ton curseur système sans ré-ancrage forcé au clic)
  - **Redémarrer le streaming**
  - **Quitter le streaming**
  - **Éteindre le PC hôte**
- **Statistiques réseau & performance en temps réel** avec graphiques live (statut de connexion, FPS, bande passante, latence, perte de paquets).
- **Réglage rapide du bitrate** directement depuis le menu, interface responsive (`uiScale`) et icônes SVG dédiées.
- Clic sur le bouton circulaire fiable même lorsque la souris est ancrée (correction du drift Retina / accélération pointeur).

### 🔄 Animations fluides de démarrage et de redémarrage
- **Redémarrage du streaming** : capture proprement la dernière image du bureau (sans le menu), applique un **effet de flou** avec une icône animée (*Redémarrage du streaming…*) puis relance proprement la session après nettoyage complet.
- **Connexion au PC** : écran de chargement centré avec la même animation moderne lors de la sélection d'un PC.

---

## 🛠️ Compilation

### Prérequis
- **macOS** : Qt 6 (`qmake6`) + Xcode 15+
- **Windows** : Qt 6 (MSVC) + Visual Studio
- **Linux** : Qt 6 (`qt6-base-dev`, `qt6-declarative-dev`, `libqt6svg6-dev`), SDL2, FFmpeg, OpenSSL, Opus

### Étapes rapides
```bash
git clone --recursive https://github.com/OrsonYT/moonlight-qt.git
cd moonlight-qt
python3 setup-deps.py   # macOS (ou setup-deps.ps1 sur Windows)
qmake6 moonlight-qt.pro
make -j$(sysctl -n hw.ncpu)
```

---

## 🙏 Remerciements & Crédits

Un immense merci aux projets open-source et à leurs communautés sans qui **Orcraft Streaming** n'existerait pas :

- **[Moonlight Game Streaming](https://moonlight-stream.org/) et tous les [contributeurs de `moonlight-qt`](https://github.com/moonlight-stream/moonlight-qt/graphs/contributors)** (notamment Cameron Gutman et toute la communauté Moonlight).
- **[LizardByte / Sunshine](https://github.com/LizardByte/Sunshine) et ses [contributeurs](https://github.com/LizardByte/Sunshine/graphs/contributors)** pour le serveur de streaming open-source.
- Tous les contributeurs des dépendances open-source (Qt, SDL2, FFmpeg, Opus, OpenSSL, ENet).

## 📄 Licence

Ce projet est distribué sous licence **GPL-3.0**, conformément à Moonlight PC. Voir [LICENSE](LICENSE).
