# Étape 5 · BFF et agrégation

## Objectif

Supprimer le N+1 : l'écran liste faisait un appel `GET /users/:id` par cellule affichée pour afficher le nom de l'auteur.

## Levier

Un **BFF** (Backend For Frontend) expose des routes taillées pour les écrans de l'app. Il agrège les données côté serveur, sur le réseau du datacenter, et l'app ne fait plus qu'un appel par écran. Les appels mobiles (4G/5G) sont les plus coûteux en énergie : on les réduit en nombre.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `GET /bff/task-list` : les tâches avec `authorName`, mêmes `Cache-Control: no-cache` et ETag que `/tasks` |
| Android | `data/Api.kt`, `data/Models.kt`, `ui/ListScreen.kt` | `taskList()` sur `/bff/task-list`, modèle `TaskListItem` avec `authorName` ; supprimer `user()` et le `LaunchedEffect` de `TaskRow` |
| iOS | `Network/APIClient.swift`, `Network/Models.swift`, `Views/TaskListView.swift` | idem : `taskList()`, `TaskListItem`, suppression de `user(id:)` et du `.task` de `TaskRow` |

## Mesurer

```bash
tools/measure.sh android   # ou ios : plus aucune ligne GET /users/:id
```

## Mesure attendue

| Plateforme | Passage | Requêtes | Ko envoyés | Étape 4 |
|---|---|---:|---:|---:|
| Android | 1er passage | 21 | 17 423 | 33 · 17 426 |
| Android | app relancée | 6 | 1 | 19 · 1 159 |
| iOS | 1er passage | 18 | 13 964 | 30 · 13 966 |
| iOS | app relancée | 6 | 1 | 18 · 3 |

Les 12 appels `GET /users/:id` disparaissent : − 36 % de requêtes sur Android, − 40 % sur iOS, chacune réveillant la radio. Les octets bougent peu (les noms ne pesaient que 4 Ko) : le gain du BFF est d'abord en nombre d'appels. Le BFF renvoie encore la description de chaque tâche, inutile dans la liste : c'est l'étape 6.
