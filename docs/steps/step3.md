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

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 32 | 17 424 | 38 · 24 356 | 1 266,5 | — |
| iOS | 29 | 13 965 | 29 · 13 965 | 109,9 | — |

Au premier passage, rien ne change par rapport à l'étape 2 (l'écart vient du nombre de vignettes chargées pendant le défilement). App relancée : les images viennent du disque, l'UF tombe à 110 Ko sur iOS. Les données JSON sont retéléchargées en entier dès que leurs 60 s de `max-age` sont écoulées : c'est l'objet de l'étape 4. Sur Android, Coil peut retélécharger une image pleine taille qu'il n'avait pas fini d'écrire sur disque quand l'app a été tuée.
