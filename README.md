# TP · Éco-concevoir des applications mobiles

TP de la formation OCTO Academy « Éco-concevoir des applications mobiles » : le dojo « Focus BFF » de 30 minutes. On part d'un projet mobile avec un appel API simple, écrit en **Android (Jetpack Compose)** et en **iOS (SwiftUI)**, et de son backend Node.js. On mesure, on applique trois leviers (cache HTTP, compression, configuration du client), on remesure.

Repris du livecoding numresp d'adgeg (https://github.com/adgeg/numresp), dont il garde les étapes. Le code d'origine est conservé dans les branches `legacy/*`.

## L'UF mesurée

« Consulter une tâche » : ouvrir l'app, faire défiler la liste jusqu'à la 10e tâche, ouvrir la 3e, revenir à la liste.

Elle est automatisée par `maestro/uf-consulter-une-tache.yaml` (même flow sur Android et iOS). On la mesure de deux façons :

- **dans l'app** : le bandeau vert affiche `Requêtes app : X · Réseau : Y · Reçu : Z Ko · Cache : X−Y` (bouton « Remettre à zéro ») ;
- **côté serveur** : `GET /stats` donne les requêtes et les octets réellement envoyés (en-têtes et corps, après compression), par route. `POST /stats/reset` remet à zéro.

## Prérequis

- Node.js 22 ou plus récent
- Android : Android Studio Rabbit 2 (2026.2.2) ou plus récent (ou JDK 21 + SDK Android avec la plateforme `android-37.2`), un émulateur API 34 ou plus. L'image **Google APIs** (pas Google Play) est nécessaire pour installer le certificat Proxyman. En ligne de commande, hors d'Android Studio :

  ```bash
  export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"   # JDK fourni avec Android Studio
  export ANDROID_HOME="$HOME/Library/Android/sdk"
  export PATH="$ANDROID_HOME/platform-tools:$PATH"   # adb, utilisé par tools/measure.sh
  ```

  Le premier build télécharge Gradle, les dépendances et le JDK 21 s'il manque (1,6 Go en tout) : lancez-le avant la formation.
- iOS : Xcode 26 ou plus récent, un simulateur iPhone. XcodeGen seulement si vous modifiez `ios/project.yml`.
- [Maestro](https://docs.maestro.dev) (`curl -fsSL "https://get.maestro.mobile.dev" | bash`), qui demande Java 17 ou plus récent : le `JAVA_HOME` ci-dessus sous Android ; sous iOS, `brew install openjdk@21` puis `export JAVA_HOME="$(brew --prefix openjdk@21)/libexec/openjdk.jdk/Contents/Home"`.
- [Proxyman](https://proxyman.com) (la version gratuite suffit) pour la capture réseau

Chacun choisit sa plateforme : tout le TP se fait sur Android **ou** sur iOS.

## Lancer le TP

```bash
# Backend
cd backend && npm install && npm start

# Android : ouvrir android/ dans Android Studio, ou
cd android && ./gradlew :app:installDebug

# iOS : ouvrir ios/EcoTP.xcodeproj dans Xcode et lancer sur un simulateur, ou
cd ios && xcodebuild build -scheme EcoTP -destination 'generic/platform=iOS Simulator' -derivedDataPath build \
  && xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/EcoTP.app
```

Après chaque modification du code d'une app, relancez sa commande (ou Run dans l'IDE) : `tools/measure.sh` mesure l'app installée. `booted` désigne le simulateur démarré : s'il y en a plusieurs, remplacez-le par l'identifiant de l'iPhone (`xcrun simctl list devices booted`).

L'app Android appelle `http://10.0.2.2:3000` (l'hôte vu depuis l'émulateur) et l'app iOS `http://localhost:3000` (clé `API_BASE_URL` de `Info.plist`). Sur un appareil physique, remplacez par l'adresse IP du Mac.

`minSdk` vaut 24 : c'est le plancher des bibliothèques AndroidX depuis juillet 2026. La cible iOS minimale est iOS 15 (NavigationView, `.task`, `.refreshable`).

## Mesurer

```bash
FLOW=maestro/uf-relance.yaml tools/measure.sh android   # app relancée sans effacer ses données (étape 3 : cache disque)
tools/measure.sh android   # ou ios : joue l'UF avec Maestro et affiche | branche | plateforme | requêtes | Ko envoyés |
tools/uf_http.sh           # rejoue les appels HTTP de l'UF en curl, sans appareil ni cache client (utilisé par la CI)
python3 tools/analyse_uf.py capture.har   # synthèse d'une capture Proxyman exportée en HAR (ou en CSV : capture.csv, corps seuls sans en-têtes)
```

La CI (`.github/workflows/measure.yml`) compile les deux apps, publie la taille de l'APK et du `.app`, puis rejoue l'UF en HTTP. Les résultats sont dans le résumé de chaque exécution.

## Capturer le réseau avec Proxyman

Le backend tourne sur le Mac : sans réglage, Proxyman ne voit pas ces requêtes. Une seule règle par plateforme, compatible avec la version gratuite.

- **Émulateur Android** (l'app appelle `10.0.2.2`, adresse que le Mac ne connaît pas) :
  1. Proxyman → menu Certificate → Install Certificate on Android → Emulators… → Override All Emulators, attendre la fin du script dans le Terminal ;
  2. Tools → Map Remote… : activer l'outil, puis une règle de `http://10.0.2.2:3000/*` vers `http://localhost:3000/*` (sans elle, Proxyman répond `502 Bad Gateway`) ;
  3. relancer l'app : `GET /tasks` apparaît sous `localhost:3000`, avec `Content-Encoding` dans l'onglet Response.
  4. Avant de fermer Proxyman, même écran Emulators… → Revert All Changes : sinon l'émulateur garde le proxy et l'app ne joint plus le backend (« Connect timeout has expired »).
- **Simulateur iOS** (`localhost` ne passe pas par le proxy) :
  1. Tools → Reverse Proxy… : une entrée du port local `3001` vers `localhost:3000` ;
  2. dans `ios/EcoTP/Info.plist`, `API_BASE_URL` = `http://localhost:3001`, puis réinstaller l'app ;
  3. remettre `http://localhost:3000` après l'atelier (`git checkout -- ios/EcoTP/Info.plist`).

Exporter la session en CSV (Export > CSV), puis `python3 tools/analyse_uf.py capture.csv`. Préférez le CSV au HAR : Proxyman écrit dans le HAR la taille décompressée des corps, si bien que la compression de l'étape 2 n'y apparaît pas ; le CSV donne la taille compressée. Sans les en-têtes HTTP, son total est un peu plus bas que celui de `tools/measure.sh` (216,9 Ko contre 217,7 Ko pour 3 requêtes).

## Les étapes

Chaque étape est une branche, construite sur la précédente. Les consignes des quatre étapes sont dans `docs/steps/` dès `step0-depart` : on part de `step0-depart` et on applique les étapes 1 à 3 sur son propre code. La PR de chaque étape montre la solution sur le backend, Android et iOS.

| Branche | Levier | Message à retenir |
|---|---|---|
| `step0-depart` (= `main`) | Projet de départ : un appel API simple, sans cache ni compression | On mesure avant d'optimiser |
| `step1-cache-http` | `Cache-Control: max-age` (20 min) côté serveur, cache mémoire côté app | Une configuration par défaut de 20 min est facile à mettre en place et efficace ; elle peut demander un pull-to-refresh |
| `step2-compression` | Compression gzip/Brotli côté serveur | Une façon simple de réduire la taille des payloads, plutôt réglée par les ops |
| `step3-setup-client` | ETag et `If-None-Match` (réponse `304`), cache sur disque côté app | Le client doit au moins gérer ETag et If-None-Match, avec un répertoire de cache sur disque |

Durée : 30 minutes. Les mesures de référence de chaque étape sont dans [`docs/mesures.md`](docs/mesures.md).

### Rattraper une étape

Un participant en retard repart de la branche de l'étape, qui contient sa solution :

```bash
git stash -u                    # met votre travail de côté (git stash pop pour le reprendre)
git switch step2-compression    # ou step1-cache-http, step3-setup-client
cd backend && npm install && npm start   # dès l'étape 2 : dépendance compression
```

Réinstallez ensuite l'app (commandes de « Lancer le TP ») avant de mesurer.

### Pour aller plus loin

Les branches `bonus/step0-depart` à `bonus/step9-report-analytics` contiennent une version plus riche de l'app (images, auteurs, analytics) et neuf étapes : cache, compression, cache disque, revalidation 304, BFF, payload utile, pagination, images adaptées, analytics reportés. Elles ne font pas partie du dojo. Le diff d'une étape bonus : `https://github.com/gsabatie/ecoconception-mobile-tp/compare/bonus/step4-revalidation-304...bonus/step5-bff-agregation`.

## Autres dossiers

- `ai/` : démos d'IA locale avec Ollama (prompts, `run_demo.sh`, sorties de référence) et agent qui rejoue l'UF via MCP (`run_agent_uf.sh` : omp + mobile-mcp + `qwen3:8b`, configuration dans `ai/agent/`)
- `benchmark/uf-tools.md` : trois façons de rejouer une UF comparées (Maestro, tests natifs, agent IA piloté par MCP), mesurées sur l'app de `bonus/step0-depart`

## Licence

En attente de l'accord de l'auteur du dépôt d'origine.
