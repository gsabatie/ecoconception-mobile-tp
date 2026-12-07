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

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 22 | 18 472 | 21 · 17 423 | 0,8 | 0,8 |
| iOS | 18 | 13 857 | 18 · 13 964 | 0,8 | 1,0 |

La liste passe de 109 Ko à 2,2 Ko : c'était la description de 4 Ko de chacune des 120 tâches, compressée. Le total reste dominé par les vignettes pleine taille (étape 8).
