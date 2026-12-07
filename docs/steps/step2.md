# Étape 2 · Compression

## Objectif

Réduire le poids des réponses JSON sur le réseau sans toucher au code des apps.

## Levier

Le serveur compresse les réponses texte (gzip ou Brotli) quand le client l'annonce dans `Accept-Encoding`. OkHttp (Android) envoie `Accept-Encoding: gzip` et décompresse seul ; URLSession (iOS) annonce `gzip, deflate, br` et décompresse seul. Les JPEG ne sont pas recompressés : ils le sont déjà.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/package.json`, `backend/src/server.js` | `npm install compression`, puis `app.use(compression())` **après** le middleware de comptage, pour qu'il mesure les octets compressés |
| Android | aucun | vérifier l'en-tête `Content-Encoding` dans Proxyman ou le Network Inspector |
| iOS | aucun | idem, dans Proxyman ou Instruments (Network) |

`backend/test/stats.test.js` vérifie qu'avec gzip le compteur voit moins d'octets que la taille décompressée.

## Mesurer

```bash
curl -s -o /dev/null -w '%{size_download}\n' localhost:3000/tasks               # sans compression
curl -s -o /dev/null -w '%{size_download}\n' --compressed localhost:3000/tasks  # avec
tools/measure.sh android   # ou ios
```

## Mesure attendue

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente |
|---|---:|---:|---:|
| Android | 38 | 24 356 | 38 · 24 750 |
| iOS | 29 | 13 965 | 29 · 14 359 |

`GET /tasks` passe de 499 Ko à 107 Ko et `GET /tasks/:id` de 4,4 Ko à 1,6 Ko. Le total bouge peu : les images JPEG, déjà compressées, font l'essentiel des octets.
