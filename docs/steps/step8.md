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

| Plateforme | Requêtes | Ko envoyés | dont images | Étape 7 |
|---|---:|---:|---:|---:|
| Android | 20 | 23 | 20 | 25 · 21 932 |
| iOS | 19 | 22 | 19 | 18 · 13 856 |

Une vignette passe de 1 155 Ko (JPEG 2400×1600) à 0,3 Ko (WebP 160 px), l'image du détail à 12 Ko (WebP 1080 px). L'UF tombe sous 25 Ko : − 99,9 % par rapport à l'étape 0. Ces images de TP sont des dégradés, très compressibles ; sur des photos réelles, comptez plutôt 5 à 15 Ko par vignette et 80 à 200 Ko pour une image pleine largeur.
