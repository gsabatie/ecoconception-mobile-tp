# TP · Éco-concevoir des applications mobiles

TP de la formation OCTO Academy « Éco-concevoir des applications mobiles ». Une app de gestion de tâches, écrite en **Android (Jetpack Compose)** et en **iOS (SwiftUI)**, et son backend Node.js. L'app de départ est volontairement naïve. Chaque étape applique un levier d'éco-conception et se mesure sur la même unité fonctionnelle (UF).

Inspiré du livecoding numresp d'adgeg (https://github.com/adgeg/numresp). Le code d'origine est conservé dans les branches `legacy/*`.

## L'UF mesurée

« Consulter la liste des tâches puis le détail de la troisième tâche » : ouvrir l'app, faire défiler jusqu'à la 10e tâche, ouvrir la 3e, revenir à la liste.

Elle est automatisée par `maestro/uf-liste-detail.yaml` (même flow sur Android et iOS). On la mesure de deux façons :

- **dans l'app** : le bandeau vert affiche `Requêtes app : X · Réseau : Y · Reçu : Z Ko · Cache : X−Y` (bouton « Remettre à zéro ») ;
- **côté serveur** : `GET /stats` donne les requêtes et les octets réellement envoyés (en-têtes et corps, après compression), par route. `POST /stats/reset` remet à zéro.

## Prérequis

- Node.js 22 ou plus récent
- Android : Android Studio (ou JDK 21 + SDK Android avec la plateforme `android-37.2`), un émulateur API 34 ou plus. L'image **Google APIs** (pas Google Play) est nécessaire pour installer le certificat Proxyman.
- iOS : Xcode 26 ou plus récent, un simulateur iPhone. XcodeGen seulement si vous modifiez `ios/project.yml`.
- [Maestro](https://docs.maestro.dev) (`curl -fsSL "https://get.maestro.mobile.dev" | bash`), qui demande Java 17 ou plus récent
- [Proxyman](https://proxyman.com) (la version gratuite suffit) pour la capture réseau

Chacun choisit sa plateforme : tout le TP se fait sur Android **ou** sur iOS.

## Lancer le TP

```bash
# Backend (génère 30 images de ~1 Mo au premier démarrage)
cd backend && npm install && npm start

# Android : ouvrir android/ dans Android Studio, ou
cd android && ./gradlew :app:installDebug

# iOS : ouvrir ios/EcoTP.xcodeproj dans Xcode, ou
cd ios && xcodebuild build -scheme EcoTP -destination 'platform=iOS Simulator,name=iPhone 17'
```

L'app Android appelle `http://10.0.2.2:3000` (l'hôte vu depuis l'émulateur) et l'app iOS `http://localhost:3000` (clé `API_BASE_URL` de `Info.plist`). Sur un appareil physique, remplacez par l'adresse IP du Mac.

`minSdk` vaut 24 : c'est le plancher des bibliothèques AndroidX depuis juillet 2026. La cible iOS minimale est iOS 15 (NavigationView, `.task`, `.refreshable`).

## Mesurer

```bash
tools/measure.sh android   # ou ios : joue l'UF avec Maestro et affiche | branche | plateforme | requêtes | Ko envoyés |
tools/uf_http.sh           # rejoue les appels HTTP de l'UF en curl, sans appareil ni cache client (utilisé par la CI)
python3 tools/analyse_uf.py capture.har   # synthèse d'une capture Proxyman exportée en HAR
```

La CI (`.github/workflows/measure.yml`) compile les deux apps, publie la taille de l'APK et du `.app`, puis rejoue l'UF en HTTP. Les résultats sont dans le résumé de chaque exécution.

## Les étapes

Chaque étape est une branche, construite sur la précédente, avec sa consigne dans `docs/steps/`. La PR de chaque étape montre la solution sur le backend, Android et iOS.

| Branche | Levier |
|---|---|
| `step0-depart` (= `main`) | App naïve : pas de cache, pas de compression, N+1, images pleine taille, analytics immédiats |
| `step1-cache-http` | Cache HTTP (`Cache-Control: max-age`) et cache mémoire côté app |
| `step2-compression` | Compression gzip/Brotli côté serveur |
| `step3-cache-disque` | Cache HTTP et images sur disque |
| `step4-revalidation-304` | ETag et revalidation (`304 Not Modified`) |
| `step5-bff-agregation` | BFF : une route par écran, fin du N+1 |
| `step6-payload-utile` | Ne renvoyer que les champs affichés |
| `step7-pagination` | Pagination de la liste |
| `step8-images` | Images redimensionnées et en WebP |
| `step9-report-analytics` | Analytics groupés, envoyés en Wi-Fi et en charge |

Parcours conseillé en 60 minutes : **1 → 2 → 5 → 6 → 8**. En bonus : 3, 4, 7, 9.

Les mesures de référence de chaque étape sont dans [`docs/mesures.md`](docs/mesures.md).

## Autres dossiers

- `ai/` : démos d'IA locale avec Ollama (prompts, `run_demo.sh`, sorties de référence) et agent qui rejoue l'UF via MCP (`run_agent_uf.sh` : omp + mobile-mcp + `qwen3:8b`, configuration dans `ai/agent/`)
- `benchmark/uf-tools.md` : trois façons de rejouer une UF comparées (Maestro, tests natifs, agent IA piloté par MCP)

## Licence

En attente de l'accord de l'auteur du dépôt d'origine.
