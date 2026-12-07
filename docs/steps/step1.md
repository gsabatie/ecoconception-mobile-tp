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

| Plateforme | Requêtes | Ko envoyés | Étape 0 |
|---|---:|---:|---:|
| Android | 34 | 20 129 | 66 · 36 796 |
| iOS | 30 | 15 513 | 59 · 32 182 |

Au retour sur la liste, `GET /tasks` et les `GET /users/:id` ne repartent plus et les vignettes viennent du cache : − 45 % sur Android, − 52 % sur iOS. Il reste les vignettes pleine taille, chargées une fois chacune.
