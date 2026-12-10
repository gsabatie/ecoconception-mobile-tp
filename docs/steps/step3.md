# Étape 3 · Configurer le client : ETag, 304 et cache sur disque

## Objectif

Garder les réponses d'un lancement à l'autre, et quand elles ont expiré, demander au serveur « est-ce que ça a changé ? » plutôt que tout retélécharger.

## Levier

- **ETag et `If-None-Match`** : le serveur joint à chaque réponse une empreinte de son contenu (`ETag`). Quand la copie du client a expiré, le client renvoie cette empreinte (`If-None-Match`). Si rien n'a changé, le serveur répond `304 Not Modified`, sans corps : quelques centaines d'octets au lieu de 500 Ko.
- **Cache sur disque** : le cache mémoire de l'étape 1 disparaît quand l'app est tuée. Un répertoire de cache sur disque survit au redémarrage, dans la limite de `max-age`.

Les clients HTTP des deux plateformes gèrent ETag et If-None-Match tout seuls, à condition d'avoir un cache configuré.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/server.js` | `app.set('etag', 'strong')` ; lire la durée de `max-age` dans `process.env.MAX_AGE` (1200 par défaut), pour voir les `304` sans attendre 20 minutes |
| Android | `data/AppGraph.kt`, `EcoTpApplication.kt` | `install(HttpCache) { publicStorage(FileStorage(File(context.cacheDir, "http_cache"))) }` ; passer le `Context` à `AppGraph` |
| iOS | `Network/APIClient.swift` | `URLCache(memoryCapacity: 20 Mo, diskCapacity: 100 Mo, directory: Caches/http_cache)` |

## Mesurer

```bash
# Le serveur répond 304 quand l'ETag correspond
ETAG=$(curl -sI localhost:3000/tasks | awk -F': ' 'tolower($1) == "etag" { print $2 }' | tr -d '\r')
curl -s -o /dev/null -w '%{http_code}\n' -H "If-None-Match: $ETAG" localhost:3000/tasks   # 304

tools/measure.sh android                              # 1er passage, cache vide
FLOW=maestro/uf-relance.yaml tools/measure.sh android # app relancée : le cache disque est conservé
```

Pour voir les `304` dans l'app sans attendre 20 minutes, redémarrez le backend avec `MAX_AGE=10 npm start`, jouez l'UF, attendez 15 secondes, puis relancez avec `FLOW=maestro/uf-relance.yaml`.

## Mesure attendue

| Plateforme | Passage | Requêtes | Ko envoyés |
|---|---|---:|---:|
| Android | 1er passage (cache vide) | 2 | 109,7 |
| Android | app relancée | 0 | 0 |
| Android | app relancée, `MAX_AGE=10`, après 15 s | 2 (toutes en 304) | 0,4 |
| iOS | 1er passage (cache vide) | 2 | 109,7 |
| iOS | app relancée | 0 | 0 |
| iOS | app relancée, `MAX_AGE=10`, après 15 s | 3 (toutes en 304) | 0,6 |

Au premier passage, rien ne change par rapport à l'étape 2. App relancée dans les 20 minutes : les réponses viennent du disque, aucune requête (à l'étape 2 : 110 à 218 Ko). Une fois les réponses périmées, le client revalide avec l'ETag : le serveur répond `304` sans corps, environ 200 octets par requête au lieu de 110 Ko.
