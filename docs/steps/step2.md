# Étape 2 · Compression

## Objectif

Réduire le poids des réponses JSON sur le réseau, sans toucher au code des apps.

## Levier

Le serveur compresse les réponses (gzip ou Brotli) quand le client l'annonce dans `Accept-Encoding`. OkHttp (Android) envoie `Accept-Encoding: gzip` et décompresse seul ; URLSession (iOS) annonce `gzip, deflate, br` et décompresse seul. C'est une façon simple de réduire la taille des payloads ; en production, elle se règle souvent au niveau du serveur web ou du CDN, côté ops.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/package.json`, `backend/src/server.js` | `npm install compression`, puis `app.use(compression())` **après** le middleware de comptage, pour qu'il mesure les octets compressés |
| Android | aucun | vérifier l'en-tête `Content-Encoding` dans Proxyman ou le Network Inspector |
| iOS | aucun | idem, dans Proxyman ou Instruments (Network) |

## Mesurer

```bash
curl -s -o /dev/null -w '%{size_download}\n' localhost:3000/tasks                               # sans compression
curl -s -o /dev/null -w '%{size_download}\n' -H 'Accept-Encoding: gzip' localhost:3000/tasks  # avec gzip, comme les apps
tools/measure.sh android   # ou ios
```

`curl --compressed` annonce aussi Brotli : le serveur choisit alors `br`, qui donne ici 125 Ko, plus que gzip, car le middleware `compression` règle Brotli sur la qualité 4 par défaut.

## Mesure attendue

| Plateforme | Requêtes | Ko envoyés | Étape 1 |
|---|---:|---:|---:|
| Android | 2 | 109,7 | 2 · 502,9 |
| iOS | 2 | 109,7 | 2 · 502,9 |

`GET /tasks` passe de 499 Ko à 108 Ko et `GET /tasks/:id` de 4,4 Ko à 1,6 Ko : − 78 % sur l'UF, − 89 % depuis l'étape 0. Mais le cache est en mémoire : si l'app est tuée puis relancée, la liste repart du réseau (110 Ko sur iOS, 218 Ko sur Android, qui la charge deux fois). C'est l'objet de l'étape 3.
