# Étape 8 · Images adaptées à l'écran

## Objectif

Envoyer des images à la taille où elles sont affichées. Une vignette de 64 dp/pt recevait une photo de 2400×1600 px et 1,1 Mo.

## Levier

Le serveur redimensionne et convertit les images à la demande (`?w=<px>&format=webp`) et garde les variantes en mémoire. L'app demande la largeur dont elle a besoin : 160 px pour une vignette de 64 dp à densité 2,5, 1080 px pour l'image pleine largeur du détail. WebP pèse moins que JPEG à qualité visuelle égale ; Android et iOS (depuis iOS 14) le décodent nativement.

## Consignes

| Où | Fichier | Changement |
|---|---|---|
| Backend | `backend/src/images.js`, `backend/src/server.js` | `imageVariant(id, width, format)` avec sharp (`resize`, `webp({ quality: 75 })`), `w` borné entre 64 et 2048, original si `w` absent ; `Cache-Control: max-age=86400` |
| Android | `data/Api.kt` | `thumbnailUrl` : `?w=160&format=webp` ; `imageUrl` : `?w=1080&format=webp` |
| iOS | `Network/APIClient.swift` | idem pour `thumbnailURL` et `imageURL` |

## Mesurer

```bash
curl -s -o /dev/null -w '%{size_download}\n' localhost:3000/images/1
curl -s -o /dev/null -w '%{size_download}\n' 'localhost:3000/images/1?w=160&format=webp'
tools/measure.sh android   # ou ios
```

## Mesure attendue

Médianes de `docs/mesures.md` (émulateur Pixel 8 API 36, simulateur iPhone 17 iOS 27.0, 7 décembre 2026).

| Plateforme | Requêtes | Ko envoyés | Étape précédente | App relancée (Ko) | Relancée, étape précédente |
|---|---:|---:|---:|---:|---:|
| Android | 23 | 23,8 | 21 · 17 315 | 0,8 | 1 156,2 |
| iOS | 19 | 21,7 | 18 · 13 856 | 0,8 | 0,8 |

Une vignette passe de 1 155 Ko (JPEG 2400×1600) à 0,3 Ko (WebP 160 px), l'image du détail à 12 Ko (WebP 1080 px). L'UF tombe à 23,8 Ko sur Android et 21,7 Ko sur iOS : − 99,93 % et − 99,93 % par rapport à l'étape 0. Les images du TP sont des dégradés très compressibles : sur de vraies photos, mesurez vos propres variantes.
