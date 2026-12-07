# Étape 6 · Payload utile

## Objectif

Ne transférer que ce que l'écran affiche. La liste renvoyait, pour chaque tâche, une description de 4 Ko jamais affichée dans la cellule.

## Levier

Le BFF de l'étape 5 connaît l'écran : il peut ne renvoyer que les champs utiles (`id`, `title`, `status`, `authorName`, `imageId`). La description reste servie par `GET /tasks/:id`, sur l'écran de détail.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `/bff/task-list` ne renvoie que `{id, title, status, authorName, imageId}` |
| Android | `data/Models.kt` | `TaskListItem` réduit à ces 5 champs |
| iOS | `Network/Models.swift` | `TaskListItem` réduit à ces 5 champs |

## Mesurer

```bash
curl -s --compressed -o /dev/null -w '%{size_download}\n' localhost:3000/bff/task-list
tools/measure.sh android   # ou ios
```

## Mesure attendue

| Plateforme | Requêtes | Ko envoyés | dont `/bff/task-list` | Étape 5 |
|---|---:|---:|---:|---:|
| Android | 24 | 20 779 | 2,2 | 21 · 17 423 (109 Ko de liste) |
| iOS | 18 | 13 857 | 2,2 | 18 · 13 964 (109 Ko de liste) |

La liste passe de 109 Ko à 2,2 Ko (− 98 %) : c'était la description de 4 Ko × 120 tâches, compressée. Le total reste dominé par les vignettes pleine taille (étape 8). Sur Android, l'écart de total avec l'étape 5 vient de 3 vignettes de plus chargées pendant le défilement.
