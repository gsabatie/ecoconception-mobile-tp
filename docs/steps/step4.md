# Étape 4 · Revalidation et 304

## Objectif

Garder la liste à jour sans la retélécharger : quand elle n'a pas changé, le serveur répond `304 Not Modified`, sans corps.

## Levier

Avec `max-age`, le client fait confiance à sa copie pendant une durée fixe, puis la retélécharge en entier. Avec un **ETag** (empreinte du contenu) et `Cache-Control: no-cache`, le client garde sa copie mais la revalide à chaque usage : il envoie `If-None-Match: <ETag>` et reçoit soit `304` (quelques centaines d'octets), soit la nouvelle version. On choisit la fraîcheur de la donnée sans payer son poids.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `app.set('etag', 'strong')` ; `Cache-Control: no-cache` sur `GET /tasks` (les autres routes gardent leur `max-age`) |
| Android | aucun | `HttpCache` de Ktor envoie `If-None-Match` et réutilise sa copie sur `304` |
| iOS | aucun | `URLCache` fait de même |

`backend/test/stats.test.js` vérifie qu'une requête avec le bon ETag reçoit une `304` vide. `tools/uf_http.sh` revalide la liste avec son ETag.

## Mesurer

```bash
curl -sI localhost:3000/tasks | grep -i etag
curl -s -o /dev/null -w '%{http_code}\n' -H 'If-None-Match: "<etag>"' localhost:3000/tasks   # 304
tools/measure.sh android                               # la colonne « 304 » du détail par route
FLOW=maestro/uf-relance.yaml tools/measure.sh android  # app relancée
```

## Mesure attendue

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 35 | 18 581 | 32 · 17 424 | 0,8 | 1 266,5 |
| iOS | 30 | 13 966 | 29 · 13 965 | 3,4 | 109,9 |

Premier passage : le retour sur la liste coûte une `304` de quelques centaines d'octets au lieu d'un cache aveugle : la liste est toujours fraîche. App relancée : les données expirées sont revalidées (15 réponses `304` sur iOS) et l'UF passe de 110 Ko à 3,4 Ko sur iOS.
