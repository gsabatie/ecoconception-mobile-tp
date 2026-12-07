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

| Plateforme | Requêtes | Ko envoyés | dont `/bff/task-list` | Étape 6 |
|---|---:|---:|---:|---:|
| Android | 25 | 21 932 | 1,2 | 24 · 20 779 (2,2 Ko de liste) |
| iOS | 18 | 13 856 | 1,2 | 18 · 13 857 (2,2 Ko de liste) |

La liste passe de 2,2 Ko à 1,2 Ko : 20 tâches au lieu de 120. Après l'étape 6, le gain est faible ici parce que la liste est déjà légère ; sur une vraie liste (historique, flux), la pagination est ce qui borne le poids de l'écran quelle que soit la taille des données. Les totaux varient avec le nombre de vignettes chargées pendant le défilement.
