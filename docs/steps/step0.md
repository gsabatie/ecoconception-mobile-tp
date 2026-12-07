# Étape 0 · L'app de départ

## Objectif

Mesurer l'UF « liste puis détail » sur l'app naïve, avant toute optimisation. Cette mesure sert de référence à toutes les étapes suivantes.

## Ce que fait l'app (et pourquoi c'est coûteux)

| Comportement | Android | iOS | Backend |
|---|---|---|---|
| Aucun cache HTTP | `data/AppGraph.kt` : OkHttp sans `Cache`, Ktor sans `HttpCache` | `Network/APIClient.swift` : `urlCache = nil`, `.reloadIgnoringLocalCacheData` | ni `Cache-Control` ni ETag (`src/server.js`) |
| Images pleine taille (2400×1600, ~1,1 Mo) pour des vignettes de 64 dp/pt | `ui/ListScreen.kt`, Coil sans cache | `Views/TaskListView.swift`, `RemoteImage` | `GET /images/:id` |
| Liste complète (120 tâches avec description de 4 Ko) rechargée à chaque affichage | `ListScreen` : `LaunchedEffect(Unit)` | `TaskListView` : `.onAppear` | `GET /tasks` |
| Un appel `GET /users/:id` par cellule affichée (N+1) | `TaskRow` | `TaskRow` | |
| Un `POST /analytics` par écran affiché | `data/Analytics.kt` | `Network/Analytics.swift` | |
| Aucune compression | | | pas de middleware `compression` |

## Consignes

1. Démarrer le backend : `cd backend && npm install && npm start`.
2. Lancer l'app sur sa plateforme, jouer l'UF à la main et observer le bandeau.
3. Jouer l'UF avec Maestro : `tools/measure.sh android` ou `tools/measure.sh ios`.
4. Noter le nombre de requêtes et les Ko : c'est votre référence.

## Mesure attendue

Mesures de référence (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, backend local) :

| Plateforme | Requêtes | Ko envoyés par le serveur |
|---|---:|---:|
| Android | 46 | 26 373 |
| iOS | 59 | 33 678 |

Les images représentent plus de 95 % des octets. iOS en charge davantage : `List` prépare des cellules en avance.
