# Étape 7 · Pagination

## Objectif

Ne charger que les tâches que l'utilisateur va voir. L'UF n'affiche que les 10 premières tâches : en télécharger 120 est inutile.

## Levier

Le BFF renvoie la liste par pages (`?page=1&size=20`) avec `nextPage` (`null` en fin de liste). L'app charge la page suivante seulement quand l'utilisateur atteint la dernière cellule chargée.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `/bff/task-list?page=&size=` (défaut `page=1`, `size=20`, au plus 100), réponse `{items, nextPage}` |
| Android | `data/Api.kt`, `data/Models.kt`, `ui/ListScreen.kt` | `taskList(page)` renvoie `TaskPage` ; quand la dernière cellule de la `LazyColumn` est composée et que `nextPage` n'est pas nul, charger la page suivante |
| iOS | `Network/APIClient.swift`, `Network/Models.swift`, `Views/TaskListView.swift` | `taskList(page:)` renvoie `TaskPage` ; `.onAppear` de la dernière cellule charge la page suivante |

## Mesurer

```bash
curl -s --compressed -o /dev/null -w '%{size_download}\n' 'localhost:3000/bff/task-list?page=1'
tools/measure.sh android   # ou ios
```

## Mesure attendue

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 21 | 17 315 | 22 · 18 472 | 1 156,2 | 0,8 |
| iOS | 18 | 13 856 | 18 · 13 857 | 0,8 | 0,8 |

La liste passe de 2,2 Ko à 1,2 Ko : 20 tâches au lieu de 120. Après l'étape 6, le gain est faible parce que la liste est déjà légère ; sur une vraie liste (historique, flux), la pagination est ce qui borne le poids de l'écran quelle que soit la taille des données.
