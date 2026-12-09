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
curl -s -o /dev/null -w '%{size_download}\n' localhost:3000/tasks               # sans compression
curl -s -o /dev/null -w '%{size_download}\n' --compressed localhost:3000/tasks  # avec
tools/measure.sh android   # ou ios
```

## Mesure attendue

{{MESURES}}
