# Étape 3 · Cache sur disque

## Objectif

Garder les réponses et les images d'un lancement à l'autre : quand l'utilisateur rouvre l'app, ce qui est encore frais ne repasse pas par le réseau.

## Levier

Le cache mémoire de l'étape 1 disparaît quand l'app est tuée. Un cache disque (dans le dossier de cache de l'app, que le système peut purger) survit au redémarrage, dans la limite de `max-age` : 60 s pour les données, 24 h pour les images.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | aucun | |
| Android | `android/app/src/main/java/fr/octo/ecotp/data/AppGraph.kt` | `install(HttpCache) { publicStorage(FileStorage(File(context.cacheDir, "http_cache"))) }` ; Coil : `diskCache { DiskCache.Builder()… }` et `CachePolicy.ENABLED` |
| iOS | `ios/EcoTP/Network/APIClient.swift` | `URLCache(memoryCapacity: 50 Mo, diskCapacity: 100 Mo, directory: Caches/http_cache)` |

## Mesurer

Le flow principal efface les données de l'app (`clearState: true`) : il part toujours d'un cache vide et ne voit pas la différence avec l'étape 2. On joue donc l'UF deux fois, la seconde fois avec l'app relancée sans effacer ses données :

```bash
tools/measure.sh android                              # 1er passage, cache vide
FLOW=maestro/uf-relance.yaml tools/measure.sh android # app relancée, caches conservés
```

## Mesure attendue

| Plateforme | Passage | Requêtes | Ko envoyés |
|---|---|---:|---:|
| Android | 1er passage (cache vide) | 32 | 17 424 |
| Android | app relancée | 17 | 113 |
| iOS | 1er passage (cache vide) | 29 | 13 965 |
| iOS | app relancée | 17 | 113 |

Au premier passage, rien ne change par rapport à l'étape 2 (l'écart de quelques vignettes vient du défilement). App relancée : aucune image ne repart, − 99 %. Les données JSON, elles, sont retéléchargées en entier dès que leurs 60 s de `max-age` sont écoulées : c'est l'objet de l'étape 4.
