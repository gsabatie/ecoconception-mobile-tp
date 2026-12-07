# Étape 1 · Cache HTTP

## Objectif

Ne plus retélécharger ce que l'app a déjà reçu : au retour sur la liste, les tâches, les auteurs et les vignettes viennent du cache.

## Levier

Le serveur indique combien de temps une réponse reste valable (`Cache-Control: max-age`). Le client garde les réponses en mémoire et les réutilise sans appel réseau tant qu'elles sont fraîches.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `Cache-Control: max-age=60` sur `/tasks`, `/tasks/:id`, `/users/:id` ; `max-age=86400` sur `/images/:id` |
| Android | `android/app/src/main/java/fr/octo/ecotp/data/AppGraph.kt` | `install(HttpCache)` dans le client Ktor (cache mémoire) ; cache mémoire de Coil activé (`memoryCache { … }`, `CachePolicy.ENABLED`) |
| iOS | `ios/EcoTP/Network/APIClient.swift` | `URLCache(memoryCapacity: 50 Mo, diskCapacity: 0)` et `requestCachePolicy = .useProtocolCachePolicy` |

`URLCache` refuse une réponse plus grosse qu'environ 5 % de sa capacité : avec 20 Mo, les images de 1,1 Mo ne seraient jamais gardées.

## Mesurer

```bash
tools/measure.sh android   # ou ios
```

Dans l'app : après le retour sur la liste, la valeur `Cache` du bandeau augmente.

## Mesure attendue

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente |
|---|---:|---:|---:|
| Android | 38 | 24 750 | 64 · 34 485 |
| iOS | 29 | 14 359 | 57 · 31 026 |

Au retour sur la liste, `GET /tasks` et les `GET /users/:id` ne repartent plus et les vignettes viennent du cache : − 28 % d'octets sur Android, − 54 % sur iOS. Il reste les vignettes pleine taille, chargées une fois chacune.
