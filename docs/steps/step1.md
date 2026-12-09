# Étape 1 · Cache HTTP (max-age)

## Objectif

Ne plus retélécharger la liste au retour du détail : l'app réutilise la réponse qu'elle a déjà reçue.

## Levier

Le serveur indique combien de temps une réponse reste valable : `Cache-Control: max-age=1200` (20 minutes). Le client garde la réponse et la réutilise sans appel réseau tant qu'elle est fraîche. Une configuration par défaut de 20 minutes est facile à mettre en place et efficace ; si l'utilisateur doit voir une donnée plus récente, on lui offre un pull-to-refresh.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `Cache-Control: max-age=1200` sur `GET /tasks` et `GET /tasks/:id` |
| Android | `android/app/src/main/java/fr/octo/ecotp/data/AppGraph.kt` | `install(HttpCache)` dans le client Ktor (cache en mémoire) |
| iOS | `ios/EcoTP/Network/APIClient.swift` | `URLCache(memoryCapacity: 20 Mo, diskCapacity: 0)` et `requestCachePolicy = .useProtocolCachePolicy` |

## Mesurer

```bash
curl -sI localhost:3000/tasks | grep -i cache-control
tools/measure.sh android   # ou ios
```

Dans l'app : au retour sur la liste, la valeur `Cache` du bandeau passe à 1.

## Mesure attendue

| Plateforme | Requêtes | Ko envoyés | Étape 0 |
|---|---:|---:|---:|
| Android | 2 | 502,9 | 3 · 1 001,3 |
| iOS | 2 | 502,9 | 3 · 1 001,3 |

Le retour sur la liste est servi par le cache : − 50 %. Il reste un seul chargement de la liste, en clair (499 Ko) : c'est l'objet de l'étape 2.
